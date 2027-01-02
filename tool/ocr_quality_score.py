#!/usr/bin/env python3
"""Cheap per-file OCR quality indicators without a model download.

Scores text for surface scan noise (junk tokens, impossible word shapes,
unexpected characters) and character 4-gram cross-entropy (bits/char) against
one or more clean reference texts in the same language. No external packages
are needed. Use the same clean reference set when comparing files.

Example:
  python3 tool/ocr_quality_score.py \
    --reference build/hf-crispfolio-sources/lasciva-roma/data \
    build/hf-crispfolio-sources/authors/**/scta-reading/la-tei.xml
"""
from __future__ import annotations

import argparse
import collections
import gzip
import html
import math
import re
import sys
import unicodedata
from pathlib import Path

TEXT_SUFFIXES = (".txt", ".xml", ".tei", ".txt.gz", ".xml.gz", ".tei.gz")
PUNCT = ".,;:!?()[]{}<>\"“”‘’'`—–-…·*"
WEIRD = set("|~^_¬¦¶§†‡•\ufffd")
VOWELS = set(
    "aeiouyàáâäãåèéêëìíîïòóôöõùúûüýÿæœ"
    "αεηιουωάέήίόύώϊϋΐΰ"
)
ALPHA_TOKEN = re.compile(r"[^\W\d_]+(?:['’-][^\W\d_]+)*", re.UNICODE)
WORD = re.compile(r"[^\W\d_]+", re.UNICODE)
QUOTED = re.compile(r'"((?:[^"\\]|\\.){20,})"')


def expand_inputs(paths: list[str]) -> list[Path]:
    out: list[Path] = []
    seen: set[Path] = set()
    for raw in paths:
        p = Path(raw)
        if p.is_dir():
            candidates = sorted(p.rglob("*"))
        else:
            candidates = [p]
        for f in candidates:
            if not f.is_file() or f in seen:
                continue
            if not f.name.endswith(TEXT_SUFFIXES):
                continue
            seen.add(f)
            out.append(f)
    return out


def opener(path: Path):
    return gzip.open(path, "rt", encoding="utf-8", errors="replace") if path.suffix == ".gz" else open(path, "r", encoding="utf-8", errors="replace")


def read_sample(path: Path, chars: int) -> str:
    with opener(path) as fh:
        raw = fh.read(max(chars * 8, chars + 4096))
    name = path.name.lower()
    if name.endswith((".xml", ".xml.gz", ".tei", ".tei.gz")):
        raw = re.sub(r"<teiHeader.*?</teiHeader>", " ", raw, flags=re.S | re.I)
        raw = re.sub(r"<[^>]+>", " ", raw)
        raw = html.unescape(raw)
    elif name.endswith((".json", ".json.gz")):
        values = QUOTED.findall(raw)
        if values:
            raw = " ".join(values)
    raw = re.sub(r"[ \t\r\f\v]+", " ", raw)
    raw = re.sub(r"\n+", "\n", raw)
    return raw[:chars]


def strip_marks(text: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFC", text) if not unicodedata.category(c).startswith("M"))


def normalize_for_char_model(text: str) -> str:
    text = strip_marks(text).lower()
    text = re.sub(r"[^\w\s]", " ", text, flags=re.UNICODE)
    text = re.sub(r"\s+", " ", text)
    return text.strip()


def train_char_model(files: list[Path], max_chars: int, per_file: int):
    counts = [collections.Counter() for _ in range(5)]  # 1..4 grams
    ctx = [collections.Counter() for _ in range(4)]  # 0..3 char contexts
    total = 0
    used = 0
    for f in files:
        if total >= max_chars:
            break
        try:
            t = normalize_for_char_model(read_sample(f, per_file))
        except OSError:
            continue
        if len(t) < 200:
            continue
        pad = " " + t
        for i in range(1, len(pad)):
            c = pad[i]
            for k in range(0, min(3, i) + 1):
                context = pad[i - k : i]
                ctx[k][context] += 1
                counts[k + 1][context + c] += 1
        total += len(t)
        used += 1
    if total < 1000:
        raise SystemExit("Not enough reference text; add clean reference files in the same language.")
    return counts, ctx, total, used


def char_bpc(model, text: str) -> float:
    counts, ctx, _, _ = model
    t = normalize_for_char_model(text)
    if not t:
        return math.nan
    pad = " " + t
    weights = (0.04, 0.12, 0.24, 0.60)
    bits = 0.0
    n = 0
    for i in range(1, len(pad)):
        c = pad[i]
        p = 0.0
        for k in range(0, min(3, i) + 1):
            context = pad[i - k : i]
            cc = ctx[k].get(context, 0)
            if cc:
                p += weights[k] * (counts[k + 1].get(context + c, 0) / cc)
        p = max(p, 1e-9)
        bits += -math.log2(p)
        n += 1
    return bits / n


def surface_metrics(text: str) -> dict[str, float]:
    nonspace = sum(not c.isspace() for c in text) or 1
    weird = sum(c in WEIRD for c in text) / nonspace * 1000
    words = [w.strip(PUNCT) for w in strip_marks(text).split()]
    words = [w for w in words if w]
    if not words:
        return {"junk": math.nan, "vowelless": math.nan, "weird": math.nan}
    alpha = [w for w in words if WORD.fullmatch(w)]
    junk = sum(
        1
        for w in words
        if (not ALPHA_TOKEN.fullmatch(w)) and any(c.isalpha() for c in w)
    ) / len(words) * 100
    vowelless = sum(
        1
        for w in alpha
        if len(w) >= 4 and not any(c.lower() in VOWELS for c in w)
    ) / max(1, len(alpha)) * 100
    return {"junk": junk, "vowelless": vowelless, "weird": weird}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument(
        "--reference",
        action="append",
        nargs="+",
        required=True,
        help="clean same-language text files or directories (repeatable)",
    )
    ap.add_argument("--chars", type=int, default=60000, help="target sample characters per file (default 60000)")
    ap.add_argument("--ref-chars", type=int, default=1500000, help="total reference training characters (default 1500000)")
    ap.add_argument("--per-ref", type=int, default=100000, help="sample per reference file (default 100000)")
    ap.add_argument("targets", nargs="+", help="text/XML files or directories to score")
    args = ap.parse_args()
    refs = expand_inputs([item for group in args.reference for item in group])
    targets = expand_inputs(args.targets)
    if not targets:
        print("No target text/XML files found", file=sys.stderr)
        return 2
    model = train_char_model(refs, args.ref_chars, args.per_ref)
    print(f"# reference: {len(refs)} files, {model[2]} chars trained\n")
    print("file\tchars\tbpc\tjunk%\tvowelless%\tweird‰")
    for f in targets:
        try:
            text = read_sample(f, args.chars)
        except OSError as e:
            print(f"{f}\tERROR\t{e}", file=sys.stderr)
            continue
        m = surface_metrics(text)
        bpc = char_bpc(model, text)
        print(f"{f}\t{len(text)}\t{bpc:.2f}\t{m['junk']:.2f}\t{m['vowelless']:.2f}\t{m['weird']:.2f}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
