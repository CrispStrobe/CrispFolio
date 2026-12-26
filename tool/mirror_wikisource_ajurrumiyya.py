#!/usr/bin/env python3
"""Acquire the scan-backed 1324 AH Ajurrumiyya witness; no inferred diacritics."""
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

REGISTRY = Path(__file__).with_name("wikisource_ajurrumiyya.json")
NOINCLUDE = re.compile(r"<noinclude\b[^>]*>(.*?)</noinclude\s*>", re.I | re.S)
QUALITY = re.compile(r'<pagequality\b[^>]*\blevel\s*=\s*["\']([134])["\']', re.I)
COLOPHON = "تم بحمد الله طبع متن الآجرومية"


def dump(obj):
    return json.dumps(obj, ensure_ascii=False, indent=2).encode() + b"\n"


def extract(raw, *, last=False, witness=None):
    """Strip only reviewed layout markup; reject anything ambiguous."""
    quality = QUALITY.findall(raw)
    if len(quality) != 1 or (quality == ["1"] and witness != (4, 600831)):
        raise ValueError("unexpected page quality")
    text = NOINCLUDE.sub("", raw)
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    text = text.replace("{{nop}}", "\n")
    if witness == (2, 604420):
        text = text.removeprefix("{{بسملة}}")
    text = re.sub(r"\{\{ع3\|([^{}|]+)\}\}", r"\n\1\n", text)
    # A piped internal link carries its display text; plain link its title.
    text = re.sub(r"\[\[([^][|]+)\|([^][|]+)\]\]", r"\2", text)
    text = re.sub(r"\[\[([^][|:]+)\]\]", r"\1", text)
    # Do not silently drop unknown templates/references/HTML.
    text = re.sub(r"</?(?:div|center|span|font|big|small|b|i)(?:\s+[^<>]*?)?\s*>", "", text, flags=re.I)
    text = re.sub(r"<br\s*/?>", "\n", text, flags=re.I)
    text = re.sub(r"(?m)^\s*[-]{4,}\s*$", "\n", text)
    text = re.sub(r"(?m)^={2,6}\s*(.*?)\s*={2,6}\s*$", r"\1", text)
    text = html.unescape(text).replace("'''", "").replace("''", "")
    if last:
        # Colophon in the scan is a distinct, unvocalized printer's note.
        index = text.find(COLOPHON)
        if index < 0 and witness == (21, 600833) and text.rstrip().endswith("حَدِيدٍ."):
            # This revision puts the colophon outside the transcluded body.
            index = len(text)
        if index < 0:
            raise ValueError("expected colophon missing or marked differently")
        text = text[:index].rstrip().rstrip("﴿(").rstrip()
    if any(x in text for x in ("{{", "}}", "[[", "]]", "<", ">", "\0")):
        raise ValueError("unreviewed markup left in text")
    return text, int(quality[0])


def check_page(p, page_rows, quality):
    text = " ".join(t for _, t in page_rows)
    tokens = WORD.findall(unicodedata.normalize("NFC", text))
    coverage = stats(page_rows)
    if (quality != p["quality"] or len(tokens) != p["rendered_words"]
            or coverage["marked_words"] != p["rendered_marked_words"]
            or sha(" ".join(tokens).encode()) != p["rendered_tokens_sha256"]):
        raise ValueError(f"page {p['page']}: review markup against pinned rendered transcription")


def acquire(registry, pages):
    """Require every exact source page revision, store raw and attribution."""
    by_rev = {}
    for page in pages:
        revision, = page["revisions"]
        rid = revision["revid"]
        if rid in by_rev:
            raise ValueError(f"duplicate revision {rid}")
        by_rev[rid] = (page["title"], revision)
    if set(by_rev) != {p["revid"] for p in registry["pages"]}:
        raise ValueError("missing or unexpected source revisions")
    rows, originals, attribution = [], [], []
    for p in registry["pages"]:
        n, rid = p["page"], p["revid"]
        title, revision = by_rev[rid]
        if title != registry["source_page_prefix"] + str(n):
            raise ValueError(f"source title mismatch at page {n}")
        raw = revision["slots"]["main"]["content"]
        if sha(raw.encode()) != p["sha256"]:
            raise ValueError(f"wikitext changed at page {n}")
        cleaned, quality = extract(raw, witness=(n, rid), last=n == registry["pages"][-1]["page"])
        page_rows = [(f"{n}.{ref}", text) for ref, text in lines(cleaned.encode())]
        if not page_rows:
            raise ValueError(f"empty page {n}")
        check_page(p, page_rows, quality)
        rows.extend(page_rows)
        oldid = "https://ar.wikisource.org/w/index.php?oldid=" + str(rid)
        history = "https://ar.wikisource.org/w/index.php?title=" + quote(title) + "&action=history"
        originals.append(dict(page=n, title=title, revid=rid,
                              timestamp=revision["timestamp"], wikitext=raw))
        attribution.append(dict(page=n, title=title, revision_url=oldid, contributors=history,
                                sha256=sha(raw.encode()), proofread_level=quality,
                                passages=len(page_rows), coverage=stats(page_rows)))
    # Transclusion stops 25 words before the printed ending on scan page 21.
    full = WORD.findall(unicodedata.normalize("NFC", " ".join(t for _, t in rows)))
    if len(full) != 1751 or sha(" ".join(full).encode()) != "e2c7586a44a440830803303073887f961125a87744151e6a26004b384f3b49f4":
        raise ValueError("grammar incomplete or out of sequence")
    credit = ("Ibn Āǧurrūm; Arabic Wikisource contributors, CC BY-SA 4.0 "
              "(https://creativecommons.org/licenses/by-sa/4.0/). "
              "Attribution per page/revision and contributor history: wiki-source-pages.json. "
              "Layout, basmala template and printer's colophon removed; whitespace segmented; "
              "no inferred diacritics. CC BY-SA 4.0 applies to the adaptation.")
    note = (registry["scope"] + " Edition dated " + registry["edition_date"] +
            "; 2 pages validated, 17 proofread, 1 awaiting correction. "
            "Tier B, separately downloadable; unassigned split.")
    data, record = edition(registry["work"], "arabic-wikisource", "ar-vocalized", rows,
                           "https://ar.wikisource.org/wiki/" + quote(registry["source_title"]),
                           credit, registry["licence"], note, dict(
                               vocalization_origin="source-supplied-unverified", split="unassigned",
                               rights_evidence=TERMS, source_revision=f"{len(registry['pages'])}-revision-pinned-pages",
                               source_scope=registry["scope"], source_registry_sha256=sha(dump(registry))),
                           tier_b=True)
    root = record["variants"]["path"].rsplit("/", 1)[0]
    supplementary = {root + "/wiki-source-pages.json": dump(attribution),
                     root + "/source-wikitext.json": dump(originals),
                     root + "/LICENCE.txt": ("CC BY-SA 4.0\n" + RIGHTS + "\n" + credit + "\n").encode()}
    record["variants"].update(
        source_pages_path=root + "/wiki-source-pages.json",
        source_pages_sha256=sha(supplementary[root + "/wiki-source-pages.json"]),
        source_wikitext_sha256=sha(supplementary[root + "/source-wikitext.json"]))
    audit = dump(dict(registry=registry, records=[record]))
    return {record["variants"]["path"]: data}, [record], audit, supplementary


def fetch(registry):
    rights = api(action="query", meta="siteinfo", siprop="rightsinfo")["query"]["rightsinfo"]
    if not rights["url"].startswith(RIGHTS):
        raise ValueError("Wikisource rights changed")
    pages = []
    for start in range(0, len(registry["pages"]), 10):
        ids = "|".join(str(p["revid"]) for p in registry["pages"][start:start+10])
        pages.extend(api(action="query", revids=ids, prop="revisions",
                         rvprop="ids|timestamp|content", rvslots="main")["query"]["pages"])
    return pages


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--snapshot", type=Path, help="saved list of MediaWiki API pages")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    registry = json.loads(REGISTRY.read_text())
    pages = json.loads(args.snapshot.read_text()) if args.snapshot else fetch(registry)
    args.output.mkdir(parents=True, exist_ok=True)
    # Save the source even if markup validation fails; retry offline.
    (args.output / "api-snapshot.json").write_bytes(dump(pages))
    payload, records, audit, auxiliary = acquire(registry, pages)
    for path, data in {**payload, **auxiliary, "audit/arabic-vocalized.json": audit}.items():
        target = args.output / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
    if args.publish:
        publish(payload, records, audit, tier_metadata=True, auxiliary=auxiliary)
    print(records[0]["variants"]["id"], records[0]["variants"]["coverage"])


if __name__ == "__main__":
    main()
