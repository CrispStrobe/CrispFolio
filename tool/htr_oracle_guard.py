#!/usr/bin/env python3
"""EC-04 Wave 3: 2-pass oracle-guarded medieval HTR triage & audit pipeline.

Safely connects Pass-1 blind HTR transcripts (from tool/manuscript_htr.py or
CrispEmbed PyLaia/TrOCR-medieval) to a critical/historical edition oracle:

  1. Aligns Pass-1 HTR lines against the oracle using medieval-Latin/MHG
     orthography-aware local window matching (u/v, i/j, ae/e, ti/ci, long-s).
  2. Triages every line into one of four philologically honest buckets:
       - clean_training_seed: high confidence, engine agreement, and low CER
         against the oracle -> safe to use as manuscript-adapted training data
         (always using the manuscript's own reading, never copying the oracle).
       - paleographical_variant_candidate: high confidence AND engine agreement,
         yet substantive textual divergence from the oracle -> genuine witness
         variant candidate; NEVER overwritten by the oracle.
       - ocr_error_candidate: low confidence or engine disagreement -> hold out
         from Pass-2 fine-tuning and re-read after adaptation.
       - unaligned_or_marginalia: no reliable match in oracle (rubrics, marginal
         glosses, folio headers, or witness-only passages).
  3. Compares Pass-1 vs Pass-2 transcripts to verify CER improvement on held-out
     OCR-error lines while auditing that high-confidence witness variants were
     not silently overwritten toward the printed edition.
"""
from __future__ import annotations

import argparse
import json
import re
import unicodedata
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Any

_SPACE_RE = re.compile(r"\s+")
_PUNCT_RE = re.compile(r"[^\w\s]", re.UNICODE)


def normalize_medieval(text: str, lang: str = "la") -> str:
    """Normalize orthographic conventions without erasing lexical identity."""
    s = unicodedata.normalize("NFKD", text)
    s = "".join(ch for ch in s if unicodedata.category(ch) != "Mn")
    s = s.lower().replace("ſ", "s")
    if lang == "la":
        s = s.replace("æ", "ae").replace("œ", "oe")
        s = s.replace("ae", "e").replace("oe", "e")
        s = s.replace("v", "u").replace("j", "i").replace("y", "i")
        s = re.sub(r"ci([aeiou])", r"ti\1", s)
        s = s.replace("mich", "nih").replace("nich", "nih")
    elif lang in ("gmh", "de"):
        s = s.replace("v", "f").replace("uo", "u").replace("iu", "u")
    s = _PUNCT_RE.sub(" ", s)
    return _SPACE_RE.sub(" ", s).strip()


def levenshtein_distance(a: str, b: str) -> int:
    if a == b:
        return 0
    if not a:
        return len(b)
    if not b:
        return len(a)
    if len(a) < len(b):
        a, b = b, a
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, 1):
        curr = [i] + [0] * len(b)
        for j, cb in enumerate(b, 1):
            cost = 0 if ca == cb else 1
            curr[j] = min(prev[j] + 1, curr[j - 1] + 1, prev[j - 1] + cost)
        prev = curr
    return prev[-1]


def normalized_cer(hyp: str, ref: str, lang: str = "la") -> float:
    nh = normalize_medieval(hyp, lang)
    nr = normalize_medieval(ref, lang)
    if not nh and not nr:
        return 0.0
    if not nr:
        return 1.0
    return levenshtein_distance(nh, nr) / max(1, len(nr))


def find_best_oracle_window(
    line_text: str,
    oracle_tokens: list[str],
    oracle_norm_tokens: list[str],
    *,
    lang: str = "la",
    search_start: int = 0,
    search_window: int = 250,
) -> tuple[str, int, int, float]:
    """Locate the closest local token span in the oracle for one HTR line."""
    hyp_norm = normalize_medieval(line_text, lang)
    hyp_words = hyp_norm.split()
    if not hyp_words or not oracle_tokens:
        return "", search_start, search_start, 1.0

    n_hyp = len(hyp_words)
    hi = min(len(oracle_tokens), search_start + search_window)
    lo = max(0, search_start - 30)
    hyp_set = set(hyp_words)

    # Coarse word-overlap scan to pick top candidate start offsets
    candidates: list[tuple[int, int]] = []
    min_len = max(1, int(round(n_hyp * 0.6)))
    max_len = max(min_len, int(round(n_hyp * 1.5)) + 2)
    for start in range(lo, hi):
        end = min(len(oracle_tokens), start + max_len)
        window_set = set(oracle_norm_tokens[start:end])
        overlap = len(hyp_set & window_set)
        if overlap > 0:
            candidates.append((overlap, start))
    if not candidates:
        return "", search_start, search_start, 1.0

    candidates.sort(key=lambda x: (-x[0], abs(x[1] - search_start)))
    best_cer = 1.0
    best_span = ("", search_start, search_start)
    for _, start in candidates[:12]:
        for span_len in range(min_len, min(max_len + 1, len(oracle_tokens) - start + 1)):
            end = start + span_len
            ref_norm = " ".join(oracle_norm_tokens[start:end])
            cer = levenshtein_distance(hyp_norm, ref_norm) / max(1, len(ref_norm))
            if cer < best_cer:
                best_cer = cer
                best_span = (" ".join(oracle_tokens[start:end]), start, end)
    return best_span[0], best_span[1], best_span[2], round(best_cer, 4)


@dataclass(frozen=True)
class TriageRecord:
    line_id: str
    page_id: str
    ms_text: str
    alternative_text: str | None
    min_confidence: float | None
    oracle_span: str
    oracle_start_tok: int
    oracle_end_tok: int
    norm_cer_vs_oracle: float
    engines_agree: bool
    bucket: str
    training_target: str | None


def triage_line(
    line: dict[str, Any],
    *,
    page_id: str,
    oracle_span: str,
    oracle_start: int,
    oracle_end: int,
    cer: float,
    lang: str = "la",
    high_conf: float = 0.80,
    seed_max_cer: float = 0.08,
    variant_min_cer: float = 0.12,
    unaligned_min_cer: float = 0.55,
) -> TriageRecord:
    """Classify one Pass-1 HTR line with strict anti-hallucination guarantees."""
    ms_text = str(line.get("text", "")).strip()
    alt = line.get("alternative")
    alt_text = str(alt).strip() if alt is not None else None
    conf = line.get("min_confidence")
    if conf is None:
        conf = line.get("min_character_confidence")
    conf_val = float(conf) if conf is not None else None

    if alt_text is not None:
        engines_agree = normalize_medieval(ms_text, lang) == normalize_medieval(alt_text, lang)
    else:
        engines_agree = True

    high_visual_support = (conf_val is not None and conf_val >= high_conf) and engines_agree

    if not ms_text or not oracle_span or cer >= unaligned_min_cer:
        bucket = "unaligned_or_marginalia"
        training_target = None
    elif high_visual_support and cer <= seed_max_cer:
        # Always train on the manuscript's own reading, never overwrite with oracle text.
        bucket = "clean_training_seed"
        training_target = ms_text
    elif high_visual_support and cer > seed_max_cer:
        bucket = "paleographical_variant_candidate"
        training_target = None
    else:
        bucket = "ocr_error_candidate"
        training_target = None

    return TriageRecord(
        line_id=str(line.get("id", "")),
        page_id=page_id,
        ms_text=ms_text,
        alternative_text=alt_text,
        min_confidence=conf_val,
        oracle_span=oracle_span,
        oracle_start_tok=oracle_start,
        oracle_end_tok=oracle_end,
        norm_cer_vs_oracle=cer,
        engines_agree=engines_agree,
        bucket=bucket,
        training_target=training_target,
    )


def triage_pass1(
    pass1_pages: list[dict[str, Any]],
    oracle_text: str,
    *,
    lang: str = "la",
) -> dict[str, Any]:
    """Triage all Pass-1 HTR lines against a reference edition oracle."""
    oracle_tokens = oracle_text.split()
    oracle_norm_tokens = [normalize_medieval(tok, lang) for tok in oracle_tokens]
    cursor = 0
    records: list[TriageRecord] = []
    counts: dict[str, int] = {
        "clean_training_seed": 0,
        "paleographical_variant_candidate": 0,
        "ocr_error_candidate": 0,
        "unaligned_or_marginalia": 0,
    }
    for page in pass1_pages:
        page_id = str(page.get("id") or page.get("page_id") or "page")
        for line in page.get("lines", []):
            span, st, en, cer = find_best_oracle_window(
                str(line.get("text", "")),
                oracle_tokens,
                oracle_norm_tokens,
                lang=lang,
                search_start=cursor,
            )
            if cer < 0.45 and en > cursor:
                cursor = en
            rec = triage_line(
                line,
                page_id=page_id,
                oracle_span=span,
                oracle_start=st,
                oracle_end=en,
                cer=cer,
                lang=lang,
            )
            records.append(rec)
            counts[rec.bucket] += 1

    return {
        "schema": "crispfolio.htr-oracle-triage.v1",
        "language": lang,
        "counts": counts,
        "total_lines": len(records),
        "records": [asdict(r) for r in records],
    }


def compare_passes(
    pass1_triage: dict[str, Any],
    pass2_pages: list[dict[str, Any]],
    *,
    lang: str = "la",
) -> dict[str, Any]:
    """Audit Pass-2 HTR outputs against Pass-1 triage buckets.

    Verifies:
      - Mean CER change on held-out ocr_error_candidate lines.
      - Whether any paleographical_variant_candidate line shifted toward the
        oracle (flagged explicitly as potential oracle over-fitting / erasure).
    """
    p2_by_key: dict[tuple[str, str], str] = {}
    for page in pass2_pages:
        pid = str(page.get("id") or page.get("page_id") or "page")
        for line in page.get("lines", []):
            p2_by_key[(pid, str(line.get("id", "")))] = str(line.get("text", "")).strip()

    ocr_p1_cers: list[float] = []
    ocr_p2_cers: list[float] = []
    variant_shifts: list[dict[str, Any]] = []
    variants_preserved = 0

    for rec in pass1_triage.get("records", []):
        key = (rec["page_id"], rec["line_id"])
        if key not in p2_by_key:
            continue
        p2_text = p2_by_key[key]
        oracle_span = rec["oracle_span"]
        p2_cer = normalized_cer(p2_text, oracle_span, lang) if oracle_span else 1.0
        if rec["bucket"] == "ocr_error_candidate" and oracle_span:
            ocr_p1_cers.append(float(rec["norm_cer_vs_oracle"]))
            ocr_p2_cers.append(p2_cer)
        elif rec["bucket"] == "paleographical_variant_candidate":
            same_as_p1 = normalize_medieval(p2_text, lang) == normalize_medieval(rec["ms_text"], lang)
            if same_as_p1:
                variants_preserved += 1
            elif p2_cer < float(rec["norm_cer_vs_oracle"]) - 0.05:
                variant_shifts.append({
                    "page_id": rec["page_id"],
                    "line_id": rec["line_id"],
                    "pass1": rec["ms_text"],
                    "pass2": p2_text,
                    "oracle": oracle_span,
                    "pass1_cer": rec["norm_cer_vs_oracle"],
                    "pass2_cer": round(p2_cer, 4),
                })

    mean_p1 = round(sum(ocr_p1_cers) / len(ocr_p1_cers), 4) if ocr_p1_cers else None
    mean_p2 = round(sum(ocr_p2_cers) / len(ocr_p2_cers), 4) if ocr_p2_cers else None
    return {
        "schema": "crispfolio.htr-pass-audit.v1",
        "language": lang,
        "heldout_ocr_lines_evaluated": len(ocr_p1_cers),
        "heldout_pass1_mean_cer": mean_p1,
        "heldout_pass2_mean_cer": mean_p2,
        "variants_preserved": variants_preserved,
        "variants_shifted_toward_oracle": variant_shifts,
        "anti_hallucination_passed": len(variant_shifts) == 0,
    }


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    sub = ap.add_subparsers(dest="cmd", required=True)

    t = sub.add_parser("triage", help="Triage Pass-1 HTR JSON against a reference edition oracle")
    t.add_argument("--pass1", type=Path, required=True)
    t.add_argument("--oracle", type=Path, required=True)
    t.add_argument("--lang", default="la")
    t.add_argument("--out", type=Path, required=True)
    t.add_argument("--seed-jsonl", type=Path, help="Optional JSONL of clean_training_seed lines for Pass-2 adaptation")

    c = sub.add_parser("audit", help="Compare Pass-2 HTR JSON against Pass-1 triage audit")
    c.add_argument("--triage", type=Path, required=True)
    c.add_argument("--pass2", type=Path, required=True)
    c.add_argument("--lang", default="la")
    c.add_argument("--out", type=Path, required=True)

    args = ap.parse_args()
    if args.cmd == "triage":
        p1 = json.loads(args.pass1.read_text(encoding="utf-8"))
        pages = p1["pages"] if isinstance(p1, dict) and "pages" in p1 else p1
        oracle_text = args.oracle.read_text(encoding="utf-8")
        res = triage_pass1(pages, oracle_text, lang=args.lang)
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(json.dumps(res, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        if args.seed_jsonl:
            seeds = [r for r in res["records"] if r["bucket"] == "clean_training_seed"]
            args.seed_jsonl.parent.mkdir(parents=True, exist_ok=True)
            args.seed_jsonl.write_text(
                "\n".join(json.dumps(r, ensure_ascii=False) for r in seeds) + ("\n" if seeds else ""),
                encoding="utf-8",
            )
        print(json.dumps(res["counts"], ensure_ascii=False))
    elif args.cmd == "audit":
        tri = json.loads(args.triage.read_text(encoding="utf-8"))
        p2 = json.loads(args.pass2.read_text(encoding="utf-8"))
        pages2 = p2["pages"] if isinstance(p2, dict) and "pages" in p2 else p2
        res = compare_passes(tri, pages2, lang=args.lang)
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(json.dumps(res, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(json.dumps(res, ensure_ascii=False))


if __name__ == "__main__":
    main()
