#!/usr/bin/env python3
"""Deterministic reading-layer cleanup for German Internet Archive OCR.

The raw OCR files stay the primary witness. This module makes a conservative
derived reading text for Schleiermacher/Dialektik/Glaubenslehre OCR editions:

- normalises historical combining umlauts (a/o/u + U+0364) to ä/ö/ü;
- maps long s and the Fraktur ligatures to modern s/st;
- maps the Fraktur hyphenation mark U+2E17 to an ordinary hyphen;
- removes digitisation boilerplate, standalone page numbers and repeated short
  running headers;
- collapses whitespace without rewriting words or guessing corrections.

It does not proofread or silently repair OCR errors. The mirror tool stores the
original source URL and hashes this derived reading layer separately.
"""
from __future__ import annotations

import re
from collections import Counter

_UMlaut = {
    "a": "ä", "A": "Ä",
    "o": "ö", "O": "Ö",
    "u": "ü", "U": "Ü",
}

# The same conservative block-level noise the Dart OCR importer recognises,
# plus standalone scan stamps. These are lines, not substrings, so body text is
# not discarded.
_NOISE_LINE = [
    re.compile(r"^Google$", re.I),
    re.compile(r"^This is (?:a reproduction|a digital copy) of (?:a library )?(?:a )?book\b", re.I),
    re.compile(r"^Digitized by (?:Google|the Internet Archive)\b", re.I),
    re.compile(r"^Usage guidelines$", re.I),
    re.compile(r"^Google is proud\b", re.I),
    re.compile(r"^Original from\b", re.I),
    re.compile(r"^https?://(?:www\.)?archive\.org/details/", re.I),
    re.compile(r"^https?://books\.google\.com/?$", re.I),
    re.compile(r"^[\s\d*•·—–_|]+$"),
    re.compile(r"^[IVXLC]{1,6}$"),
]


def _normalise_characters(text: str) -> str:
    text = (
        text.replace("\ufeff", "")
        .replace("\r\n", "\n")
        .replace("\r", "\n")
        .replace("\u00a0", " ")
        .replace("\u200b", "")
    )
    text = re.sub(r"([AaOoUu])\u0364", lambda m: _UMlaut[m.group(1)], text)
    text = (
        text.replace("ſ", "s")
        .replace("ﬅ", "st")
        .replace("ﬆ", "st")
        .replace("⸗", "-")
    )
    return text


def clean_ocr_text(text: str) -> str:
    """Return a dehyphenation-ready reading layer without guessing VOCABULARY."""
    text = _normalise_characters(text)
    lines = text.split("\n")

    nonempty = [line.strip() for line in lines if line.strip()]
    counts = Counter(nonempty)
    # Running headers and library stamps recur many times. Be conservative:
    # only remove short lines that occur at least 20 times and in >1% of the
    # lines (or 20 times in short books).
    repeated_limit = max(20, int(len(nonempty) * 0.01))
    repeated = {
        line for line, n in counts.items()
        if n >= repeated_limit and len(line) <= 80
    }

    out: list[str] = []
    for raw in lines:
        line = re.sub(r"[ \t]+", " ", raw).strip()
        if not line:
            out.append("")
            continue
        if any(pattern.search(line) for pattern in _NOISE_LINE):
            continue
        if line in repeated:
            continue
        # Remove spaces before ordinary punctuation left by some OCR engines.
        line = re.sub(r"[ \t]+([,.;:!?])", r"\1", line)
        out.append(line)

    cleaned = "\n".join(out)
    cleaned = re.sub(r"\n{3,}", "\n\n", cleaned).strip()
    return cleaned + "\n"
