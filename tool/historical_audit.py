"""Offline cross-page checks and optional diplomatic reference scoring."""
import argparse
import json
from pathlib import Path
import re
import unicodedata

from historical_ocr import diplomatic_page_text


def distance(a, b):
    """Myers bit-vector Levenshtein distance over characters or word tokens."""
    if not a:
        return len(b)
    masks = {}
    for i, c in enumerate(a):
        masks[c] = masks.get(c, 0) | (1 << i)
    plus, minus, score, top = -1, 0, len(a), 1 << (len(a) - 1)
    for c in b:
        eq = masks.get(c, 0)
        x = eq | minus
        h = (((eq & plus) + plus) ^ plus) | eq
        p = minus | ~(h | plus)
        m = plus & h
        score += bool(p & top) - bool(m & top)
        p = (p << 1) | 1
        plus = (m << 1) | ~(x | p)
        minus = p & x
    return score


def norm(s):
    s = re.sub(r"[⸗=¬-][ \t]*$", "-", unicodedata.normalize("NFC", s), flags=re.M)
    return " ".join(s.split())


def metrics(a, b):
    a, b = norm(a), norm(b)
    if not a:
        raise ValueError("Empty reference")
    return dict(chars=len(a), words=len(a.split()), edits=distance(a, b),
                word_edits=distance(a.split(), b.split()),
                folded_edits=distance(a.replace("ſ", "s"), b.replace("ſ", "s")))


def score(pairs):
    pages = {k: metrics(a, b) for k, (a, b) in pairs.items()}
    if not pages:
        raise ValueError("No reference pages")
    t = {k: sum(p[k] for p in pages.values()) for k in next(iter(pages.values()))}
    return dict(pages=pages, total=t, CER=t["edits"] / t["chars"],
                WER=t["word_edits"] / t["words"], folded_CER=t["folded_edits"] / t["chars"])


def sequence_flags(rows):
    """Check a page map before inference, or saved records after inference."""
    seen = {}
    last = None
    for index, row in enumerate(rows, 1):
        source = row.get("source") or row
        page = row.get("page")
        label = str(page.get("printed_page") if isinstance(page, dict)
                    else source.get("printed_page", page))
        here = dict(id=row.get("id") or source.get("image") or str(index), printed_page=label)
        n = int(label) if label.isdecimal() else None
        if n is not None and last is not None and n != last + 1:
            yield dict(here, reason="pagination discontinuity", previous=last)
        last = n
        for field, value in (("image", source.get("image_sha256") or source.get("sha256")),
                             ("leaf", source.get("leaf")), ("printed page", label)):
            if not value or value == "None":
                continue
            key = (field, str(value).lower() if field == "image" else str(value),
                   source.get("witness") if field == "leaf" else None)
            if key in seen:
                yield dict(here, reason="repeated " + field, first_id=seen[key])
            else:
                seen[key] = here["id"]
        draft = row.get("provenance", {}).get("draft_validation") or {}
        for error in draft.get("errors", []):
            if "printed_page" in error:
                yield dict(here, reason="draft pagination disagreement", detail=error)


def compare_drafts(records, references, raw):
    """Compare the same pages by record ID even if the draft misread its number."""
    pairs = {}
    for record in records:
        n = str(record["page"].get("printed_page"))
        if n not in references:
            continue
        key = record["id"]
        if not key or Path(key).name != key or "\\" in key:
            raise ValueError("Invalid page ID")
        draft = json.loads((raw / f"{key}.pass1.json").read_bytes())
        pairs[n] = (references[n][0], diplomatic_page_text(draft))
    if pairs.keys() != references.keys():
        raise ValueError("Draft and reviewed samples differ")
    return score(pairs)


def flags(records):
    """Candidates for visual review. Never silently emend a printed anomaly."""
    last = None
    for record in records:
        page = record["page"]
        for i, block in enumerate(page["blocks"], 1):
            lines = block["lines"]
            for j, line in enumerate(lines, 1):
                at = dict(id=record["id"], block=i, line=j, text=line)
                if len(line) > 95:
                    yield dict(at, reason="possible fused lines")
                if re.search(r"[-=⸗¬]$", line) and j == len(lines):
                    yield dict(at, reason="split across blocks")
                if j == len(lines) and re.fullmatch(r"\w{1,8}[=⸗¬-]?", line):
                    yield dict(at, reason="possible catchword")
                if i == 1 and j == 1 and last == "footnote" and block["type"] == "paragraph":
                    yield dict(at, reason="possible continuing note")
                if re.fullmatch(r"S[.]\s*\d+[.:]?", line):
                    yield dict(at, reason="possible section sign")
                if re.match(r"^(?:Drey, Einl[.]|\d+\s*[*]$)", line):
                    yield dict(at, reason="possible signature")
            last = block["type"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="pages directory or GUI JSON export")
    parser.add_argument("--refs", type=Path, help="directory of <printed number>.txt files")
    parser.add_argument("--map", action="store_true", help="preflight a JSON page map without OCR")
    parser.add_argument("--drafts", type=Path, help="Python raw directory for paired draft scores")
    args = parser.parse_args()
    if args.map:
        if args.refs or args.drafts:
            parser.error("--map only checks the page inventory")
        rows = json.loads(args.input.read_bytes())
        if isinstance(rows, dict):
            rows = rows["pages"]
        if not rows:
            parser.error("Empty page inventory")
        print(json.dumps(dict(count=len(rows), flags=list(sequence_flags(rows))), indent=2))
        return
    if args.drafts and not args.refs:
        parser.error("--drafts requires --refs")
    if args.input.is_dir():
        records = [json.loads(p.read_bytes()) for p in args.input.glob("*.json")]
        records.sort(key=lambda r: [int(s) if s.isdigit() else s
                                    for s in re.split(r"(\d+)", r["id"])])
    else:
        records = json.loads(args.input.read_bytes())["records"]
    if not records:
        parser.error("No page records")
    result = dict(count=len(records), flags=[*sequence_flags(records), *flags(records)])
    if args.refs:
        pages = {}
        for record in records:
            n = str(record["page"].get("printed_page"))
            if n in pages:
                parser.error(f"Ambiguous printed page {n}")
            pages[n] = diplomatic_page_text(record)
        pairs = {}
        for f in sorted(args.refs.glob("*.txt")):
            if f.stem not in pages:
                parser.error(f"Missing printed page {f.stem}")
            pairs[f.stem] = (f.read_text(encoding="utf-8"), pages[f.stem])
        result["benchmark"] = score(pairs)
        if args.drafts:
            draft = compare_drafts(records, pairs, args.drafts)
            result["draft"] = draft
            result["regressions"] = [
                n for n, p in draft["pages"].items()
                if any(result["benchmark"]["pages"][n][k] > p[k] for k in ("edits", "word_edits"))
            ]
    print(json.dumps(result, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
