"""EC-05: Concordance-anchored section matching for Meister Eckhart & Nicholas of Cusa stand-off alignments.

Maps non-monotonic medieval sermon collections (Paradisus anime intelligentis,
Pfeiffer 1857/1906, Claud Field 1909) onto canonical EC-01 concordance spans
before running PAIR-04 paragraph/sentence/word alignment inside each matched
sermon or treatise, leaving non-shared sermons honestly unaligned (1:0 / 0:1).
"""
from __future__ import annotations

import json
import re
from pathlib import Path
from typing import Any

CONCORDANCE_PATH = Path(__file__).with_name("eckhart_concordance.json")

_PARADISUS_HDR = re.compile(r"\bParadisus\s+(\d+)\s*\|\s*eckhart\.", re.I)
_ROMAN_RE = re.compile(r"^\s*(?:\d+\s+)?([IVXLC]+)\.?\s*(?:\d+\s*)?$")

_ROMAN_VALS = {"I": 1, "V": 5, "X": 10, "L": 50, "C": 100}


def roman_to_int(raw: str) -> int | None:
    s = raw.strip().upper()
    if not s or any(ch not in _ROMAN_VALS for ch in s):
        return None
    if s == "IIII":
        return 4
    total = 0
    prev = 0
    for ch in reversed(s):
        v = _ROMAN_VALS[ch]
        if v < prev:
            total -= v
        else:
            total += v
            prev = v
    return total if 1 <= total <= 120 else None


def _passage_text(p: dict[str, Any]) -> str:
    tokens = p.get("tokens", [])
    after = p.get("after", [])
    if len(after) == len(tokens):
        return "".join(t + a for t, a in zip(tokens, after))
    return " ".join(tokens)


def extract_paradisus_sections(passages: list[dict[str, Any]]) -> dict[int, list[int]]:
    """Return {paradisus_num: [passage_indices]} from segmented Paradisus pack passages."""
    sections: dict[int, list[int]] = {}
    current: int | None = None
    for idx, p in enumerate(passages):
        text = _passage_text(p)
        m = _PARADISUS_HDR.search(text)
        if m:
            current = int(m.group(1))
            sections.setdefault(current, []).append(idx)
        elif current is not None:
            sections[current].append(idx)
    return sections


def _strictly_increasing_headers(cands: list[tuple[int, int]]) -> list[tuple[int, int]]:
    """Return longest strictly increasing subsequence by sermon number (breaking ties by earliest idx)."""
    if not cands:
        return []
    n = len(cands)
    dp = [1] * n
    prev = [-1] * n
    for i in range(n):
        num_i = cands[i][0]
        for j in range(i):
            if cands[j][0] < num_i and dp[j] + 1 > dp[i]:
                dp[i] = dp[j] + 1
                prev[i] = j
    best = max(range(n), key=lambda k: dp[k])
    out: list[tuple[int, int]] = []
    cur = best
    while cur != -1:
        out.append(cands[cur])
        cur = prev[cur]
    out.reverse()
    return out


def extract_pfeiffer_predigten_sections(passages: list[dict[str, Any]]) -> dict[int, list[int]]:
    """Return {pfeiffer_num: [passage_indices]} using LIS over standalone Roman headers I..CX."""
    cands: list[tuple[int, int]] = []
    for idx, p in enumerate(passages):
        toks = p.get("tokens", [])
        if not toks or len(toks) > 4:
            continue
        text = _passage_text(p).strip()
        first_line = text.splitlines()[0].strip() if text else ""
        m = _ROMAN_RE.match(first_line)
        if not m:
            continue
        num = roman_to_int(m.group(1))
        if num is not None and 1 <= num <= 110:
            cands.append((num, idx))

    starts = _strictly_increasing_headers(cands)
    sections: dict[int, list[int]] = {}
    for pos, (num, start_idx) in enumerate(starts):
        end_idx = starts[pos + 1][1] if pos + 1 < len(starts) else len(passages)
        sections[num] = list(range(start_idx, end_idx))
    return sections


_FIELD_HEADING_PATTERNS: list[tuple[str, re.Pattern[str]]] = [
    ("pf:68", re.compile(r"ST\.?\s*JOHN\s+vi\.\s*44", re.I)),
    ("pf:69", re.compile(r"ST\.?\s*LUKE\s+xxi[.,]\s*31", re.I)),
    ("field:cor15", re.compile(r"I\s+Cor\.\s*xv\.\s*10", re.I)),
    ("pf:96", re.compile(r"ECCLESIASTICUS\s+xxiv\.\s*30", re.I)),
    ("dw5:vab", re.compile(r"ST\.?\s*Luke\s+x\.\s*42", re.I)),
    ("pf:88", re.compile(r"ST\.?\s*LUKE\s+i\.\s*28", re.I)),
    ("field:joh14", re.compile(r"ST\.?\s*JOHN\s+xiv\.\s*23", re.I)),
]


def extract_field_1909_sections(passages: list[dict[str, Any]]) -> dict[str, list[int]]:
    """Return {canonical_key: [passage_indices]} for Claud Field 1909 sermons/treatise."""
    starts: list[tuple[str, int]] = []
    seen: set[str] = set()
    for idx, p in enumerate(passages):
        text = _passage_text(p)
        head = text[:160]
        for key, pat in _FIELD_HEADING_PATTERNS:
            if key not in seen and pat.search(head):
                starts.append((key, idx))
                seen.add(key)
                break
    sections: dict[str, list[int]] = {}
    for pos, (key, start_idx) in enumerate(starts):
        end_idx = starts[pos + 1][1] if pos + 1 < len(starts) else len(passages)
        sections[key] = list(range(start_idx, end_idx))
    return sections


def build_concordance_anchors(
    src_data: dict[str, Any],
    tgt_data: dict[str, Any],
    anchor_mode: str,
    concordance_path: Path = CONCORDANCE_PATH,
) -> list[tuple[list[int], list[int]]]:
    """Return concordance-matched (src_passage_indices, tgt_passage_indices) pairs."""
    src_passages = [p for p in src_data["passages"] if p["tokens"]]
    tgt_passages = [p for p in tgt_data["passages"] if p["tokens"]]
    conc = json.loads(concordance_path.read_text(encoding="utf-8"))
    sermons = conc.get("sermons", [])

    if anchor_mode == "eckhart-paradisus-pfeiffer":
        par_map = extract_paradisus_sections(src_passages)
        pf_map = extract_pfeiffer_predigten_sections(tgt_passages)
        pairs: list[tuple[list[int], list[int]]] = []
        for entry in sermons:
            par_raw = entry.get("paradisus")
            pf_raw = entry.get("pfeiffer")
            if not par_raw or not pf_raw:
                continue
            try:
                par_n = int(str(par_raw).strip())
                pf_n = int(str(pf_raw).strip())
            except ValueError:
                continue
            if par_n in par_map and pf_n in pf_map:
                pairs.append((par_map[par_n], pf_map[pf_n]))
        return pairs

    if anchor_mode == "eckhart-pfeiffer-field":
        pf_map = extract_pfeiffer_predigten_sections(src_passages)
        field_map = extract_field_1909_sections(tgt_passages)
        pairs = []
        for entry in sermons:
            if not entry.get("field_1909") or not entry.get("pfeiffer"):
                continue
            try:
                pf_n = int(str(entry["pfeiffer"]).strip())
            except ValueError:
                continue
            fkey = f"pf:{pf_n}"
            if pf_n in pf_map and fkey in field_map:
                pairs.append((pf_map[pf_n], field_map[fkey]))
        return pairs

    if anchor_mode == "eckhart-abegescheidenheit-field":
        field_map = extract_field_1909_sections(tgt_passages)
        if "dw5:vab" not in field_map:
            return []
        return [(list(range(len(src_passages))), field_map["dw5:vab"])]

    raise ValueError(f"Unknown Eckhart/Cusa anchor_mode: {anchor_mode!r}")
