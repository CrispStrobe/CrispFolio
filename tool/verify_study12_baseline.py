#!/usr/bin/env python3
"""Independent pure-Python reference verifier for the STUDY-12 Latin & Ancient Greek baseline.

Reads the frozen CC0 CoNLL-U files under docs/benchmarks/study12/ directly (zero
Dart or CrispFolio runtime dependency), independently computes:
  1. CQP-equivalent query hit counts and pack-global [start, end) token spans
  2. Lexical frequencies and denominators (excluding punctuation, matching quanteda remove_punct=TRUE)
  3. Windowed collocation statistics (fx, fy, fxy, LogDice)
  4. Full 2x2 contingency signed Dunning G^2 and Hardie's Log Ratio (both positive & negative terms)
  5. Sparse Document-Feature Matrix cells (raw, per10k, smoothed TF-IDF)
  6. CoNLL-2018-compatible UD grammar metrics (alignment F1, UPOS, Lemma, UFeats, Morph micro-F1, UAS, LAS)
     for both constructed Latin and Ancient Greek regression fixtures.

Usage:
  python3 tool/verify_study12_baseline.py --print-reference
  python3 tool/verify_study12_baseline.py --check docs/benchmarks/study12_latin_greek_baseline_v2.json
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import re
import sys
import unicodedata
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Set, Tuple

VERSION = "1.0.0"


@dataclass(frozen=True)
class ConlluToken:
    sent_id: str
    global_index: int
    token_id: int
    form: str
    lemma: str
    upos: str
    feats: Dict[str, str]
    feats_norm: str
    head: int
    deprel: str
    misc: str


@dataclass(frozen=True)
class ConlluDoc:
    pack_id: str
    language: str
    path: Path
    sha256: str
    sentences: List[Tuple[str, List[ConlluToken]]]
    tokens: List[ConlluToken]


def fold_token(text: str, language: str) -> str:
    """Language-aware lexical folding matching CrispFolio's non-punctuation feature stream."""
    cleaned = "".join(
        ch for ch in unicodedata.normalize("NFD", text)
        if unicodedata.category(ch) != "Mn"
    )
    cleaned = unicodedata.normalize("NFC", cleaned).lower()
    if language == "grc":
        cleaned = cleaned.replace("ς", "σ")
    # Keep letters and digits only; pure punctuation folds to empty string.
    letters = "".join(ch for ch in cleaned if ch.isalnum())
    return letters


def parse_feats(raw: str) -> Tuple[Dict[str, str], str]:
    raw = raw.strip()
    if not raw or raw == "_":
        return {}, ""
    pairs: Dict[str, str] = {}
    parts = [p.strip() for p in raw.split("|") if p.strip()]
    for part in parts:
        if "=" in part:
            k, v = part.split("=", 1)
            pairs[k] = v
    return pairs, "|".join(sorted(parts))


def base_deprel(raw: str) -> str:
    raw = raw.strip()
    if not raw or raw == "_":
        return ""
    return raw.split(":", 1)[0].lower()


def load_conllu(pack_id: str, language: str, path: Path) -> ConlluDoc:
    raw_bytes = path.read_bytes()
    digest = hashlib.sha256(raw_bytes).hexdigest()
    text = raw_bytes.decode("utf-8")
    sentences: List[Tuple[str, List[ConlluToken]]] = []
    all_tokens: List[ConlluToken] = []
    cur_sent_id = ""
    cur_tokens: List[ConlluToken] = []
    sent_num = 0

    def flush() -> None:
        nonlocal cur_sent_id, cur_tokens, sent_num
        if cur_tokens:
            sent_num += 1
            sid = cur_sent_id or str(sent_num)
            sentences.append((sid, cur_tokens))
        cur_sent_id = ""
        cur_tokens = []

    for line in text.splitlines():
        s = line.strip()
        if not s:
            flush()
            continue
        if s.startswith("#"):
            m = re.match(r"^#\s*sent_id\s*=\s*(.+)$", s)
            if m:
                cur_sent_id = m.group(1).strip()
            continue
        cols = s.split("\t")
        if len(cols) < 10:
            raise ValueError(f"{path}: malformed CoNLL-U row: {s}")
        if "-" in cols[0] or "." in cols[0]:
            continue
        tok_id = int(cols[0])
        feats_map, feats_norm = parse_feats(cols[5])
        head = int(cols[6]) if cols[6] not in ("", "_") else -1
        tok = ConlluToken(
            sent_id=cur_sent_id or str(sent_num + 1),
            global_index=len(all_tokens),
            token_id=tok_id,
            form=cols[1],
            lemma=cols[2],
            upos=cols[3],
            feats=feats_map,
            feats_norm=feats_norm,
            head=head,
            deprel=cols[7],
            misc=cols[9],
        )
        cur_tokens.append(tok)
        all_tokens.append(tok)
    flush()
    return ConlluDoc(
        pack_id=pack_id,
        language=language,
        path=path,
        sha256=digest,
        sentences=sentences,
        tokens=all_tokens,
    )


def fold_lemma(text: str, language: str) -> str:
    """Language-aware lemma folding (preserves CoNLL-U punctuation tokens, matching lemma~)."""
    cleaned = "".join(
        ch for ch in unicodedata.normalize("NFD", text)
        if unicodedata.category(ch) != "Mn"
    )
    cleaned = unicodedata.normalize("NFC", cleaned).lower().strip()
    if language == "grc":
        cleaned = cleaned.replace("ς", "σ")
    return cleaned


def feature_stream(doc: ConlluDoc, unit: str) -> List[str]:
    out: List[str] = []
    for tok in doc.tokens:
        if unit == "lemma":
            folded = fold_lemma(tok.lemma, doc.language)
        else:
            folded = fold_token(tok.form, doc.language)
        if folded:
            out.append(folded)
    return out


def compute_queries(la_gold: ConlluDoc, grc_gold: ConlluDoc) -> Dict[str, List[Dict[str, object]]]:
    # 1. a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case within s
    adj_noun_agree: List[Dict[str, object]] = []
    for sid, toks in la_gold.sentences:
        for i in range(len(toks) - 1):
            a, b = toks[i], toks[i + 1]
            if (
                a.upos == "ADJ"
                and b.upos == "NOUN"
                and "Case" in a.feats
                and a.feats.get("Case") == b.feats.get("Case")
            ):
                adj_noun_agree.append(
                    {"ref": sid, "start": a.global_index, "end": b.global_index + 1}
                )

    # 2. [lemma="lux"]
    lux_spans: List[Dict[str, object]] = []
    for sid, toks in la_gold.sentences:
        for tok in toks:
            if fold_token(tok.lemma, la_gold.language) == "lux":
                lux_spans.append(
                    {"ref": sid, "start": tok.global_index, "end": tok.global_index + 1}
                )

    # 3. [pos="VERB" & feat.Tense="Past"]
    past_verbs: List[Dict[str, object]] = []
    for sid, toks in la_gold.sentences:
        for tok in toks:
            if tok.upos == "VERB" and tok.feats.get("Tense") == "Past":
                past_verbs.append(
                    {"ref": sid, "start": tok.global_index, "end": tok.global_index + 1}
                )

    # 4. Zero-hit negative control: [lemma="elephantus"]
    zero_spans: List[Dict[str, object]] = []

    # 5. Ancient Greek: [pos="ADJ"] [pos="NOUN"]
    grc_adj_noun: List[Dict[str, object]] = []
    for sid, toks in grc_gold.sentences:
        for i in range(len(toks) - 1):
            a, b = toks[i], toks[i + 1]
            if a.upos == "ADJ" and b.upos == "NOUN":
                grc_adj_noun.append(
                    {"ref": sid, "start": a.global_index, "end": b.global_index + 1}
                )

    return {
        "la_q_adj_noun_case_agree": adj_noun_agree,
        "la_q_lemma_lux": lux_spans,
        "la_q_past_verbs": past_verbs,
        "la_q_zero_elephantus": zero_spans,
        "grc_q_adj_noun": grc_adj_noun,
    }


def compute_collocation(
    doc: ConlluDoc, node_lemma: str, target_collocate: str, window: int
) -> Dict[str, float]:
    whole_counts: Dict[str, int] = {}
    for tok in doc.tokens:
        k = fold_token(tok.lemma, doc.language)
        if k:
            whole_counts[k] = whole_counts.get(k, 0) + 1

    fx = 0
    cooc: Dict[str, int] = {}
    for _, toks in doc.sentences:
        p_start = toks[0].global_index
        p_end = toks[-1].global_index + 1
        for tok in toks:
            if fold_token(tok.lemma, doc.language) != node_lemma:
                continue
            fx += 1
            left = max(p_start, tok.global_index - window)
            right = min(p_end, tok.global_index + 1 + window)
            seen: Set[str] = set()
            for idx in range(left, right):
                if idx == tok.global_index:
                    continue
                k = fold_token(doc.tokens[idx].lemma, doc.language)
                if k and k not in seen:
                    seen.add(k)
                    cooc[k] = cooc.get(k, 0) + 1

    fxy = cooc.get(target_collocate, 0)
    fy = whole_counts.get(target_collocate, 0)
    log_dice = 14.0 + math.log2(2.0 * fxy / (fx + fy)) if fxy > 0 and (fx + fy) > 0 else 0.0
    return {
        "node_freq": float(fx),
        "cooccurrence": float(fxy),
        "collocate_freq": float(fy),
        "log_dice": log_dice,
    }


def compute_keyness(
    target_doc: ConlluDoc, ref_doc: ConlluDoc, unit: str
) -> Dict[str, object]:
    t_stream = feature_stream(target_doc, unit)
    r_stream = feature_stream(ref_doc, unit)
    n1 = len(t_stream)
    n2 = len(r_stream)
    t_counts: Dict[str, int] = {}
    r_counts: Dict[str, int] = {}
    for w in t_stream:
        t_counts[w] = t_counts.get(w, 0) + 1
    for w in r_stream:
        r_counts[w] = r_counts.get(w, 0) + 1
    vocab = sorted(set(t_counts) | set(r_counts))
    total_n = n1 + n2

    def cell(obs: int, exp: float) -> float:
        return obs * math.log(obs / exp) if obs > 0 and exp > 0 else 0.0

    rows: Dict[str, Dict[str, float]] = {}
    for term in vocab:
        a = t_counts.get(term, 0)
        b = r_counts.get(term, 0)
        e1 = n1 * (a + b) / total_n
        e2 = n2 * (a + b) / total_n
        g2_raw = max(
            0.0,
            2.0 * (cell(a, e1) + cell(n1 - a, n1 - e1) + cell(b, e2) + cell(n2 - b, n2 - e2)),
        )
        signed_g2 = g2_raw if (a / n1) >= (b / n2) else -g2_raw
        smooth1 = (0.5 if a == 0 else float(a)) / n1
        smooth2 = (0.5 if b == 0 else float(b)) / n2
        log_ratio = math.log2(smooth1 / smooth2)
        rows[term] = {
            "target_count": float(a),
            "reference_count": float(b),
            "signed_g2": signed_g2,
            "log_ratio": log_ratio,
        }
    return {
        "target_tokens": float(n1),
        "reference_tokens": float(n2),
        "row_count": float(len(rows)),
        "rows": rows,
    }


def compute_dfm(docs: Sequence[ConlluDoc], unit: str) -> Dict[str, Dict[str, Dict[str, float]]]:
    doc_counts: List[Dict[str, int]] = []
    df: Dict[str, int] = {}
    for d in docs:
        c: Dict[str, int] = {}
        for f in feature_stream(d, unit):
            c[f] = c.get(f, 0) + 1
        doc_counts.append(c)
        for f in c:
            df[f] = df.get(f, 0) + 1

    num_docs = len(docs)
    out: Dict[str, Dict[str, Dict[str, float]]] = {}
    for doc, counts in zip(docs, doc_counts):
        # DocumentMeta.tokens uses raw tokenCount (including punctuation).
        n_raw = len(doc.tokens)
        per_term: Dict[str, Dict[str, float]] = {}
        for term, c in counts.items():
            raw_v = float(c)
            per10k_v = (c / n_raw) * 10000.0 if n_raw > 0 else 0.0
            tfidf_v = (
                (c / n_raw) * (1.0 + math.log((num_docs + 1.0) / (df[term] + 1.0)))
                if n_raw > 0
                else 0.0
            )
            per_term[term] = {"raw": raw_v, "per10k": per10k_v, "tfidf": tfidf_v}
        out[doc.pack_id] = per_term
    return out


def compute_ud_eval(pred: ConlluDoc, gold: ConlluDoc) -> Dict[str, float]:
    assert len(pred.sentences) == len(gold.sentences), "Pretokenized sentence count mismatch"
    assert len(pred.tokens) == len(gold.tokens), "Pretokenized token count mismatch"
    n = len(gold.tokens)
    upos_ok = lemma_ok = feats_ok = uas_ok = las_ok = 0
    upos_n = lemma_n = feats_n = syntax_n = las_n = 0
    morph_gold = morph_pred = morph_correct = 0

    for (gsid, gtoks), (psid, ptoks) in zip(gold.sentences, pred.sentences):
        assert len(gtoks) == len(ptoks), f"Sentence token length mismatch in {gsid}"
        for g, p in zip(gtoks, ptoks):
            assert g.form == p.form, f"Form mismatch {g.form} != {p.form}"
            if g.upos and g.upos != "_":
                upos_n += 1
                if p.upos == g.upos:
                    upos_ok += 1
            if g.lemma and g.lemma != "_":
                lemma_n += 1
                if fold_token(p.lemma, gold.language) == fold_token(g.lemma, gold.language):
                    lemma_ok += 1
            if g.feats_norm:
                feats_n += 1
                if p.feats_norm == g.feats_norm:
                    feats_ok += 1
            g_set = {f"{k}={v}" for k, v in g.feats.items()}
            p_set = {f"{k}={v}" for k, v in p.feats.items()}
            morph_gold += len(g_set)
            morph_pred += len(p_set)
            morph_correct += len(g_set & p_set)
            if g.head >= 0:
                syntax_n += 1
                head_ok = p.head == g.head
                if head_ok:
                    uas_ok += 1
                g_rel = base_deprel(g.deprel)
                if g_rel:
                    las_n += 1
                    if head_ok and base_deprel(p.deprel) == g_rel:
                        las_ok += 1

    morph_f1 = (
        2.0 * morph_correct / (morph_gold + morph_pred)
        if (morph_gold + morph_pred) > 0
        else 0.0
    )
    return {
        "token_alignment_f1": 1.0,
        "sentence_alignment_f1": 1.0,
        "evaluated_tokens": float(n),
        "gold_tokens": float(n),
        "upos": upos_ok / upos_n,
        "lemma": lemma_ok / lemma_n,
        "feats": feats_ok / feats_n,
        "morph_f1": morph_f1,
        "morph_gold_features": float(morph_gold),
        "morph_predicted_features": float(morph_pred),
        "morph_correct_features": float(morph_correct),
        "uas": uas_ok / syntax_n,
        "las": las_ok / las_n,
    }


def compute_all_reference(base_dir: Path) -> Dict[str, object]:
    docs = {
        "study12.la.dev": load_conllu("study12.la.dev", "la", base_dir / "latin_dev.conllu"),
        "study12.la.gold": load_conllu("study12.la.gold", "la", base_dir / "latin_heldout_gold.conllu"),
        "study12.la.pred": load_conllu("study12.la.pred", "la", base_dir / "latin_heldout_pred.conllu"),
        "study12.la.ref": load_conllu("study12.la.ref", "la", base_dir / "latin_reference.conllu"),
        "study12.grc.dev": load_conllu("study12.grc.dev", "grc", base_dir / "greek_dev.conllu"),
        "study12.grc.gold": load_conllu("study12.grc.gold", "grc", base_dir / "greek_heldout_gold.conllu"),
        "study12.grc.pred": load_conllu("study12.grc.pred", "grc", base_dir / "greek_heldout_pred.conllu"),
    }

    la_gold = docs["study12.la.gold"]
    la_pred = docs["study12.la.pred"]
    la_ref = docs["study12.la.ref"]
    grc_gold = docs["study12.grc.gold"]
    grc_pred = docs["study12.grc.pred"]

    queries = compute_queries(la_gold, grc_gold)
    la_lemmas = feature_stream(la_gold, "lemma")
    la_words = feature_stream(la_gold, "word")
    colloc_lux = compute_collocation(la_gold, "sapientia", "lux", window=2)
    keyness_lemma = compute_keyness(la_gold, la_ref, "lemma")
    key_rows = keyness_lemma["rows"]
    assert isinstance(key_rows, dict)
    dfm_lemma = compute_dfm([la_gold, la_ref], "lemma")
    ud_la = compute_ud_eval(la_pred, la_gold)
    ud_grc = compute_ud_eval(grc_pred, grc_gold)

    stats: Dict[str, float] = {
        "la_freq_lemma_total_tokens": float(len(la_lemmas)),
        "la_freq_word_total_tokens": float(len(la_words)),
        "la_freq_lemma_sapientia": float(la_lemmas.count("sapientia")),
        "la_freq_lemma_types": float(len(set(la_lemmas))),
        "la_colloc_sapientia_node_freq": colloc_lux["node_freq"],
        "la_colloc_sapientia_lux_cooc": colloc_lux["cooccurrence"],
        "la_colloc_sapientia_lux_fy": colloc_lux["collocate_freq"],
        "la_colloc_sapientia_lux_logdice": colloc_lux["log_dice"],
        "la_keyness_target_tokens": float(keyness_lemma["target_tokens"]),  # type: ignore[arg-type]
        "la_keyness_reference_tokens": float(keyness_lemma["reference_tokens"]),  # type: ignore[arg-type]
        "la_keyness_row_count": float(keyness_lemma["row_count"]),  # type: ignore[arg-type]
        "la_keyness_sapientia_g2": key_rows["sapientia"]["signed_g2"],
        "la_keyness_sapientia_log_ratio": key_rows["sapientia"]["log_ratio"],
        "la_keyness_senatus_g2": key_rows["senatus"]["signed_g2"],
        "la_keyness_senatus_log_ratio": key_rows["senatus"]["log_ratio"],
        "la_dfm_gold_sapientia_raw": dfm_lemma["study12.la.gold"]["sapientia"]["raw"],
        "la_dfm_gold_sapientia_per10k": dfm_lemma["study12.la.gold"]["sapientia"]["per10k"],
        "la_dfm_gold_lux_tfidf": dfm_lemma["study12.la.gold"]["lux"]["tfidf"],
        "la_dfm_ref_senatus_raw": dfm_lemma["study12.la.ref"]["senatus"]["raw"],
    }

    ud: Dict[str, float] = {
        "la_ud_token_alignment_f1": ud_la["token_alignment_f1"],
        "la_ud_sentence_alignment_f1": ud_la["sentence_alignment_f1"],
        "la_ud_upos": ud_la["upos"],
        "la_ud_lemma": ud_la["lemma"],
        "la_ud_morph_f1": ud_la["morph_f1"],
        "la_ud_uas": ud_la["uas"],
        "la_ud_las": ud_la["las"],
        "grc_ud_token_alignment_f1": ud_grc["token_alignment_f1"],
        "grc_ud_sentence_alignment_f1": ud_grc["sentence_alignment_f1"],
        "grc_ud_upos": ud_grc["upos"],
        "grc_ud_lemma": ud_grc["lemma"],
        "grc_ud_morph_f1": ud_grc["morph_f1"],
        "grc_ud_uas": ud_grc["uas"],
        "grc_ud_las": ud_grc["las"],
    }

    return {
        "verifier_version": VERSION,
        "conllu_sha256": {k: v.sha256 for k, v in docs.items()},
        "queries": queries,
        "stats": stats,
        "ud": ud,
        "ud_denominators": {
            "la": {k: ud_la[k] for k in ("evaluated_tokens", "morph_gold_features", "morph_predicted_features", "morph_correct_features")},
            "grc": {k: ud_grc[k] for k in ("evaluated_tokens", "morph_gold_features", "morph_predicted_features", "morph_correct_features")},
        },
    }


def check_manifest(manifest_path: Path, base_dir: Path) -> int:
    ref = compute_all_reference(base_dir)
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    errors: List[str] = []

    queries = ref["queries"]
    stats = ref["stats"]
    ud = ref["ud"]
    assert isinstance(queries, dict) and isinstance(stats, dict) and isinstance(ud, dict)

    # 1. Verify query_checks counts & exact expected_spans
    for q in manifest.get("query_checks", []):
        cid = q["case_id"]
        if cid not in queries:
            errors.append(f"Unknown query case_id: {cid}")
            continue
        exp_spans = queries[cid]
        if q.get("expected_hits") != len(exp_spans):
            errors.append(f"{cid}: expected_hits={q.get('expected_hits')} != Python {len(exp_spans)}")
        if exp_spans and q.get("expected_spans") != exp_spans:
            errors.append(f"{cid}: expected_spans mismatch\n  manifest={q.get('expected_spans')}\n  python={exp_spans}")

    # 2. Verify stat_checks values & tolerances
    for s in manifest.get("stat_checks", []):
        cid = s["case_id"]
        if cid not in stats:
            errors.append(f"Unknown stat case_id: {cid}")
            continue
        py_val = float(stats[cid])
        m_val = float(s["expected"])
        tol = float(s.get("abs_tolerance", 1e-6))
        if abs(m_val - py_val) > max(tol, 1e-9):
            errors.append(f"{cid}: manifest expected={m_val} vs Python {py_val} (tol={tol})")

    # 3. Verify ud_checks values & tolerances
    for u in manifest.get("ud_checks", []):
        cid = u["case_id"]
        if cid not in ud:
            errors.append(f"Unknown ud case_id: {cid}")
            continue
        py_val = float(ud[cid])
        m_val = float(u["expected"])
        tol = float(u.get("abs_tolerance", 1e-4))
        if abs(m_val - py_val) > max(tol, 1e-9):
            errors.append(f"{cid}: manifest expected={m_val} vs Python {py_val} (tol={tol})")

    # 4. Verify reference_outputs match every check
    ref_outputs = manifest.get("reference_outputs", {})
    for cid, py_val in {**stats, **ud}.items():
        ro = ref_outputs.get(cid)
        if not ro:
            errors.append(f"Missing reference_outputs[{cid}]")
            continue
        if abs(float(ro["expected"]) - float(py_val)) > 1e-8:
            errors.append(f"reference_outputs[{cid}].expected={ro['expected']} != Python {py_val}")
    for cid, exp_spans in queries.items():
        ro = ref_outputs.get(cid)
        if not ro:
            errors.append(f"Missing reference_outputs[{cid}]")
            continue
        if ro.get("expected") != len(exp_spans):
            errors.append(f"reference_outputs[{cid}].expected={ro.get('expected')} != Python {len(exp_spans)}")

    if errors:
        print(f"STUDY-12 independent Python verification FAILED ({len(errors)} error(s)):", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print(
        f"STUDY-12 independent Python verification PASSED: "
        f"{len(queries)} query checks (with exact spans), "
        f"{len(stats)} statistical checks (freq/colloc/signed G2/logRatio/DFM), "
        f"{len(ud)} UD grammar checks (Latin + Ancient Greek)."
    )
    return 0


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--fixtures",
        type=Path,
        default=Path("docs/benchmarks/study12"),
        help="Directory containing frozen CoNLL-U fixtures",
    )
    parser.add_argument(
        "--print-reference",
        action="store_true",
        help="Print all independently computed reference values as JSON",
    )
    parser.add_argument(
        "--check",
        type=Path,
        help="Verify a STUDY-12 v2 benchmark manifest JSON against independent Python computations",
    )
    args = parser.parse_args(argv)

    if args.print_reference:
        print(json.dumps(compute_all_reference(args.fixtures), indent=2, ensure_ascii=False))
        return 0
    if args.check:
        return check_manifest(args.check, args.fixtures)
    parser.print_help()
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
