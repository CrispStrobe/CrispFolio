#!/usr/bin/env python3
"""Screen exact Internet Archive OCR layers for four independently audited editions.

This is a non-publishing acquisition/quality pass: OCR page order and source
scan leaf identities are preserved; a pass is not proofread or a CER score.
No PDF is added to the dataset. Report page-level holds instead of filling gaps.
"""
import argparse
import hashlib
import json
from pathlib import Path
from urllib.parse import quote

from lxml import etree

from close_etext_gaps import quality_gate, script_stats, viable
from publish_arabico_latin_round4 import get, rights, sha

REGISTRY = Path(__file__).with_name("arabico_latin_round4.json")
TARGETS = {
    "abhandlungdermus00frbduoft",
    "dermusterstaat00frbduoft_ocr",
    "berdenursprung00farauoft_ocr",
    "dasbuchderringst00frb_ocr",
}
MAX_BYTES = 150_000_000


def parse(raw):
    if b"<!ENTITY" in raw.upper():
        raise ValueError("XML entity declaration not admitted")
    return etree.fromstring(raw, etree.XMLParser(
        resolve_entities=False, no_network=True, load_dtd=False,
        huge_tree=False, recover=False,
    ))


def exact_download(item, inventory, name):
    f = inventory.get(name)
    if not f or not f.get("md5") or not 0 < int(f.get("size", 0)) <= MAX_BYTES:
        raise ValueError("Unpinned or excessive provider file: " + name)
    raw = get("https://archive.org/download/" + quote(item, safe="") + "/" + quote(name, safe=""))
    if len(raw) != int(f["size"]) or hashlib.md5(raw).hexdigest() != f["md5"]:
        raise ValueError("Provider size or digest changed: " + name)
    return raw


def scan_leaves(scan, object_count):
    pages = scan.xpath("//*[local-name()='pageData']/*[local-name()='page']")
    if not pages:
        raise ValueError("Missing scan leaf inventory")
    leaves = [int(p.get("leafNum")) for p in pages]
    if leaves != sorted(set(leaves)):
        raise ValueError("Nonunique or unordered scan leaves")
    included = [n for n, p in zip(leaves, pages)
                if str(p.xpath("string(./*[local-name()='addToAccessFormats'])")).strip().lower() != "false"]
    if object_count == len(leaves):
        return leaves, []
    if object_count == len(included):
        return included, sorted(set(leaves) - set(included))
    raise ValueError(f"OCR page count {object_count} does not match all/access scan leaves {len(leaves)}/{len(included)}")


def page_records(xml, scan, language):
    objects = xml.xpath("//*[local-name()='OBJECT']")
    if not objects:
        raise ValueError("No DjVu OCR page objects")
    leaves, excluded = scan_leaves(scan, len(objects))
    records = []
    for i, (leaf, obj) in enumerate(zip(leaves, objects), start=1):
        lines = []
        all_words = obj.xpath(".//*[local-name()='WORD']")
        emitted = 0
        for line in obj.xpath(".//*[local-name()='LINE']"):
            words = line.xpath(".//*[local-name()='WORD']")
            emitted += len(words)
            lines.append(" ".join("".join(w.itertext()).strip() for w in words))
        if emitted != len(all_words):
            raise ValueError(f"Unmapped OCR word(s) at leaf {leaf}")
        text = "\n".join(lines)
        stats = script_stats(text, language)
        records.append(dict(page=i, leaf=leaf, text=text, words=emitted,
                            status="candidate" if viable(stats, language) else "review",
                            **stats))
    return records, excluded


def screen(d, out):
    # Revalidate historical edition metadata and contributor rights evidence.
    rights(d)
    item = d["item"]
    meta = json.loads(get("https://archive.org/metadata/" + quote(item, safe="")))
    inventory = {f["name"]: f for f in meta["files"]}
    expected = d["url"].rsplit("/", 1)[-1]
    declared = inventory.get(expected)
    if not declared or int(declared.get("size", 0)) != d["bytes"] or (
            d.get("md5") and declared.get("md5") != d["md5"]):
        raise ValueError("Audited historical source inventory changed")
    files = {suffix: exact_download(item, inventory, item + suffix)
             for suffix in ("_djvu.xml", "_scandata.xml", "_djvu.txt")}
    if d["format"] == "txt" and (len(files["_djvu.txt"]) != d["bytes"]
                              or sha(files["_djvu.txt"]) != d["sha256"]):
        raise ValueError("Audited OCR text digest changed")
    records, excluded = page_records(parse(files["_djvu.xml"]),
                                     parse(files["_scandata.xml"]), d["language"])
    quality = quality_gate(records, d["language"])
    raw = files["_djvu.txt"].decode("utf-8-sig")
    raw_letters = script_stats(raw, d["language"])["letters"]
    ratio = quality["letters"] / max(1, raw_letters)
    quality.update(provider_text_letters=raw_letters, xml_to_text_letter_ratio=ratio)
    quality["pass_gate"] = quality["pass_gate"] and .90 <= ratio <= 1.10
    output = "\n\n".join(
        f"[OCR page {p['page']}; scan leaf {p['leaf']}" +
        ("; needs review]" if p["status"] != "candidate" else "]") +
        "\n" + (p["text"] or "[No text recognised — check scan]") for p in records
    ) + "\n"
    target = out / (item + "-page-ocr.txt")
    target.write_text(output, encoding="utf-8")
    (out / (item + "-pages.json")).write_text(json.dumps(
        [{k:v for k,v in p.items() if k != "text"} for p in records],
        ensure_ascii=False, indent=2))
    return dict(item=item, title=d["title"], edition=d["edition"], language=d["language"],
                source=d["meta_url"], status="screened" if quality["pass_gate"] else "needs-ocr-review",
                quality=quality, excluded_access_leaves=excluded,
                provider_sha256={k:sha(v) for k,v in files.items()},
                reading_sha256=sha(target.read_bytes()), reading_bytes=target.stat().st_size,
                rights_evidence=d.get("rights_evidence"), store_eligible=False,
                note="Automated script/coverage screening only; not proofread, no CER or printed pagination assertion.")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--out", type=Path, default=Path("provider-ocr-report"))
    args = ap.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    records = [d for d in json.loads(REGISTRY.read_text()) if d["id"] in TARGETS]
    if len(records) != len(TARGETS):
        raise ValueError("Audited source registry changed")
    report = []
    for d in records:
        try:
            row = screen(d, args.out)
        except Exception as exc:
            row = dict(item=d["item"], title=d["title"], status="held", reason=str(exc)[:500])
        report.append(row)
        print(json.dumps(row, ensure_ascii=False), flush=True)
        (args.out / "summary.json").write_text(json.dumps(report, ensure_ascii=False, indent=2))
    if not any(r["status"] in {"screened", "needs-ocr-review"} for r in report):
        raise RuntimeError("No provider OCR layer could be screened")


if __name__ == "__main__":
    main()
