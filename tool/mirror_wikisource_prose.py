#!/usr/bin/env python3
"""Mirror revision-pinned Arabic Wikisource prose, including partial pointing."""
import argparse
import html
import json
from pathlib import Path
import re
import unicodedata
from urllib.parse import quote

from mirror_arabic_vocalized import WORD, edition, publish, sha, stats
from mirror_tashkeela import lines
from mirror_wikisource_maqamat import api, RIGHTS, TERMS

REGISTRY = Path(__file__).with_name("wikisource_prose.json")


def dump(obj):
    return json.dumps(obj, ensure_ascii=False, indent=2).encode() + b"\n"


def extract(raw):
    # The reviewed standalone prose page uses heading, line-break and
    # category syntax only. Fail if a later registry adds other markup.
    text = re.sub(r"\[\[تصنيف:[^\]]+\]\]", "", raw)
    text = re.sub(r"<br\s*/?>", "\n", text, flags=re.I)
    text = re.sub(r"(?m)^==\s*(.*?)\s*==$", r"\1", text)
    text = html.unescape(text)
    if any(x in text for x in ("{{", "}}", "[[", "]]", "<", ">", "\0", "==")):
        raise ValueError("unreviewed markup")
    return text


def acquire(registry, pages):
    if registry["schema"] != 1:
        raise ValueError("unknown prose registry")
    by_revision = {}
    for page in pages:
        revision, = page["revisions"]
        rid = revision["revid"]
        if rid in by_revision:
            raise ValueError("duplicate revision")
        by_revision[rid] = (page["title"], revision)
    if set(by_revision) != {p["revid"] for p in registry["works"]}:
        raise ValueError("missing or unexpected revision")
    payloads, records, supplementary = {}, [], {}
    for work in registry["works"]:
        rid = work["revid"]
        title, revision = by_revision[rid]
        raw = revision["slots"]["main"]["content"]
        if title != work["title"] or sha(raw.encode()) != work["sha256"]:
            raise ValueError("source revision or title mismatch")
        if work["licence"] != "CC-BY-SA-4.0":
            raise ValueError("unreviewed licence")
        rows = list(lines(extract(raw).encode()))
        tokens = WORD.findall(unicodedata.normalize("NFC", " ".join(t for _, t in rows)))
        coverage = stats(rows)
        if (sha(" ".join(tokens).encode()) != work["rendered_token_sha256"]
                or any(coverage[key] != work[key]
                       for key in ("words", "marked_words", "final_mark_words"))):
            raise ValueError("source coverage or rendered token mismatch")
        url = "https://ar.wikisource.org/w/index.php?oldid=" + str(rid)
        history = "https://ar.wikisource.org/w/index.php?title=" + quote(title) + "&action=history"
        credit = (work["work"]["author"] + "; Arabic Wikisource contributors, CC BY-SA 4.0. "
                  + "Exact revision " + url + "; contributor history " + history
                  + ". Heading, category and line-break layout converted to reading records; no added marks.")
        note = work["scope"] + " Tier B; source marks retained, not for commercial training."
        data, record = edition(work["work"], "arabic-wikisource", "ar-etext", rows,
                               url, credit, work["licence"], note,
                               dict(vocalization_origin="source-supplied-unverified", split="unassigned",
                                    rights_evidence=TERMS, source_revision=str(rid),
                                    source_sha256=work["sha256"], rendered_token_sha256=work["rendered_token_sha256"]),
                               tier_b=True, require_marks=False)
        v = record["variants"]
        root = v["path"].rsplit("/", 1)[0]
        original = dump(dict(title=title, revid=rid, timestamp=revision["timestamp"], wikitext=raw))
        attribution = dump(dict(revision_url=url, contributors=history, licence=RIGHTS,
                                source_sha256=work["sha256"], coverage=coverage))
        supplementary[root + "/source-wikitext.json"] = original
        supplementary[root + "/wiki-source-pages.json"] = attribution
        supplementary[root + "/LICENCE.txt"] = ("CC BY-SA 4.0\n" + RIGHTS + "\n" + credit + "\n").encode()
        v.update(source_wikitext_sha256=sha(original),
                 source_pages_path=root + "/wiki-source-pages.json",
                 source_pages_sha256=sha(attribution))
        payloads[v["path"]] = data
        records.append(record)
    return payloads, records, dump(dict(registry=registry, records=records)), supplementary


def fetch(registry):
    rights = api(action="query", meta="siteinfo", siprop="rightsinfo")["query"]["rightsinfo"]
    if not rights["url"].startswith(RIGHTS):
        raise ValueError("Wikisource rights changed")
    pages = []
    for work in registry["works"]:
        pages.extend(api(action="query", revids=str(work["revid"]), prop="revisions",
                         rvprop="ids|timestamp|content", rvslots="main")["query"]["pages"])
    return pages


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--snapshot", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    registry = json.loads(REGISTRY.read_text())
    pages = json.loads(args.snapshot.read_text()) if args.snapshot else fetch(registry)
    payloads, records, audit, auxiliary = acquire(registry, pages)
    for path, data in {**payloads, **auxiliary, "audit/arabic-vocalized.json": audit}.items():
        target = args.output / path
        if target.exists() and target.read_bytes() != data:
            raise ValueError("local collision")
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
    if args.publish:
        publish(payloads, records, audit, tier_metadata=True, auxiliary=auxiliary)
    for record in records:
        print(record["variants"]["id"], record["variants"]["coverage"])


if __name__ == "__main__":
    main()
