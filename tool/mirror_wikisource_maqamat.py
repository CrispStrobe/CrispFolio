#!/usr/bin/env python3
"""Mirror revision-pinned Arabic Wikisource maqāmāt (Tier B, CC BY-SA)."""
import argparse
import html
import json
from pathlib import Path
import re
from urllib.parse import urlencode, quote
from urllib.request import Request, urlopen

from mirror_arabic_vocalized import WORD, edition, publish, sha
from mirror_tashkeela import lines

API = "https://ar.wikisource.org/w/api.php"
SOURCE = "https://ar.wikisource.org/wiki/" + quote("مقامات الحريري")
RIGHTS = "https://creativecommons.org/licenses/by-sa/4.0/"
TERMS = "https://foundation.wikimedia.org/wiki/Policy:Terms_of_Use"
REGISTRIES = [Path(__file__).with_name(name) for name in
              ("wikisource_maqamat.json", "wikisource_hamadhani.json")]
UA = "CrispFolio source-acquisition/1.0 (https://github.com/CrispStrobe/CrispFolio)"
TEMPLATE = re.compile(r"\{\{([^{}]*)\}\}", re.S)


def api(**query):
    query.update(format="json", formatversion=2)
    with urlopen(Request(API + "?" + urlencode(query), headers={"User-Agent": UA}), timeout=90) as response:
        payload = json.load(response)
    if "error" in payload:
        raise ValueError(payload["error"])
    return payload


def extract(raw):
    """Only expand the exact template vocabulary reviewed in this snapshot."""
    def template(m):
        name, sep, body = m[1].partition("|")
        name = name.strip()
        if name in ("مقامات الحريري", "مقامات_الهمذاني", "ترويسة", "نثر"):
            return ""
        if name == "أبيات" and sep and "|" not in body:
            return "\n" + body.replace("\\\\", " ") + "\n"
        if name == "ص" and not sep:
            return "صلى الله عليه وسلم"
        raise ValueError("unreviewed template: " + name)
    text = TEMPLATE.sub(template, raw)
    text = re.sub(r"\[\[تصنيف:[^\]]+\]\]", "", text)
    text = re.sub(r"</?(?:div|center|font)(?:\s+[^<>]*?)?\s*>", "\n", text, flags=re.I)
    text = re.sub(r"<br\s*/?>", "\n", text, flags=re.I)
    text = html.unescape(text)
    text = text.replace("'''", "").replace("''", "")
    if any(x in text for x in ("{{", "}}", "[[", "]]", "<", ">", "\0", "\\")):
        raise ValueError("unreviewed markup left in source")
    return text


def fetch_snapshot(registry):
    rights = api(action="query", meta="siteinfo", siprop="rightsinfo")["query"]["rightsinfo"]
    if not rights["url"].startswith(RIGHTS):
        raise ValueError("Wikisource rights changed")
    records = registry["pages"]
    pages = []
    for i in range(0, len(records), 15):
        result = api(action="query", revids="|".join(str(p["revid"]) for p in records[i:i+15]),
                     prop="revisions", rvprop="ids|timestamp|content", rvslots="main")
        pages.extend(result["query"]["pages"])
    return pages


def acquire(pages, registry):
    by_rev = {}
    for page in pages:
        revision, = page["revisions"]
        if revision["revid"] in by_rev:
            raise ValueError("duplicate revision")
        by_rev[revision["revid"]] = (page["title"], revision)
    if set(by_rev) != {p["revid"] for p in registry["pages"]}:
        raise ValueError("missing or unexpected source revisions")
    rows, originals, attribution = [], [], []
    for p in registry["pages"]:
        title, revision = by_rev[p["revid"]]
        raw = revision["slots"]["main"]["content"]
        if title != p["title"] or sha(raw.encode()) != p["sha256"]:
            raise ValueError("source title or wikitext mismatch")
        n = p["chapter"]
        chapter_rows = [(f"{n}.{ref}", text) for ref, text in lines(extract(raw).encode())]
        if not chapter_rows:
            raise ValueError("empty chapter")
        rows.extend(chapter_rows)
        oldid = "https://ar.wikisource.org/w/index.php?oldid=" + str(p["revid"])
        history = "https://ar.wikisource.org/w/index.php?title=" + quote(title) + "&action=history"
        originals.append(dict(chapter=n, title=title, revid=p["revid"], wikitext=raw))
        attribution.append(dict(chapter=n, title=title, revision_url=oldid, contributors=history,
                                sha256=p["sha256"], passages=len(chapter_rows)))
    credit = (registry["work"]["author"] + "; Arabic Wikisource contributors, CC BY-SA 4.0 "
              "(https://creativecommons.org/licenses/by-sa/4.0/). "
              "Attribution per page/revision and contributor history: wiki-source-pages.json. "
              "Navigation removed, verse/salutation templates expanded, whitespace segmented; "
              "no inferred diacritics. CC BY-SA 4.0 applies to the adaptation.")
    note = (registry["scope"] + " Original classical prose with verse; partial source marking, "
            "editorial witness unidentified; no independent proof of human vocalization or "
            "completeness within individual chapters. Tier B, separately downloadable; unassigned split.")
    data, record = edition(registry["work"], "arabic-wikisource", "ar-vocalized", rows,
                           "https://ar.wikisource.org/wiki/" + quote(registry["source_title"]), credit,
                           "CC-BY-SA-4.0", note, dict(
                               vocalization_origin="source-supplied-unverified", split="unassigned",
                               rights_evidence=TERMS, source_revision=f"{len(registry['pages'])}-revision-pinned-pages",
                               source_scope=registry["scope"], source_registry_sha256=sha(
                                   json.dumps(registry, ensure_ascii=False, sort_keys=True).encode())),
                           tier_b=True)
    path = record["variants"]["path"]
    root = path.rsplit("/", 1)[0]
    def dump(obj):
        return json.dumps(obj, ensure_ascii=False, indent=2).encode() + b"\n"
    supplemental = {root + "/wiki-source-pages.json": dump(attribution),
                    root + "/source-wikitext.json": dump(originals),
                    root + "/LICENCE.txt": ("CC BY-SA 4.0\n" + RIGHTS + "\n" + credit + "\n").encode()}
    record["variants"]["source_pages_path"] = root + "/wiki-source-pages.json"
    record["variants"]["source_pages_sha256"] = sha(supplemental[root + "/wiki-source-pages.json"])
    record["variants"]["source_wikitext_sha256"] = sha(supplemental[root + "/source-wikitext.json"])
    audit = dump(dict(registry=registry, records=[record]))
    return {path: data}, [record], audit, supplemental


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--snapshot-dir", type=Path, help="directory with saved API snapshots")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    payloads, records, auxiliary, registries = {}, [], {}, []
    for path in REGISTRIES:
        registry = json.loads(path.read_text())
        pages = (json.loads((args.snapshot_dir / registry["snapshot"]).read_text())["query"]["pages"]
                 if args.snapshot_dir else fetch_snapshot(registry))
        data, entries, _, extra = acquire(pages, registry)
        payloads.update(data)
        records.extend(entries)
        auxiliary.update(extra)
        registries.append(registry)
    audit = json.dumps(dict(registry=registries, records=records), ensure_ascii=False, indent=2).encode()+b"\n"
    if args.output:
        for path, data in {**payloads, **auxiliary, "audit/arabic-vocalized.json": audit}.items():
            dest = args.output / path
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
    if args.publish:
        publish(payloads, records, audit, tier_metadata=True, auxiliary=auxiliary)
    for record in records:
        print(record["variants"]["id"], record["variants"]["passages"], record["variants"]["coverage"])


if __name__ == "__main__":
    main()
