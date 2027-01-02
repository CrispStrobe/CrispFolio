#!/usr/bin/env python3
"""Reproducible Cross-Tradition Reception & Anti-Parallelomania Benchmark.

Evaluates retrieval quality (Recall@1, Recall@5, MRR) on 12 held-out attested
cross-tradition parallels AND false-positive rate (FPR) on 10 hard generic
monotheistic-trope decoys.

Supports:
  1. Baseline raw bag-of-words cosine (demonstrating parallelomania vulnerability)
  2. CrispFolio Layer 1+2 anti-parallelomania scorer (distinctive IDF + narrative
     motifs + Semitic liturgical cognates)
  3. Optional dense SentenceTransformer / Hugging Face encoder (`--model <id>`)
     for evaluating `multilingual-e5-base`, `BAAI/bge-m3`, or a Colab fine-tuned
     CrispEmbed Semitic aligner checkpoint before ONNX/GGUF promotion.
"""

from __future__ import annotations

import argparse
import json
import math
import re
from collections import Counter
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_GOLD = ROOT / "tool" / "intertext_benchmark_gold.json"

MONOTHEISTIC_STOPWORDS = {
    "the", "and", "that", "have", "for", "not", "with", "you", "this", "but", "his", "from",
    "they", "say", "said", "she", "will", "one", "all", "would", "there", "their", "what",
    "out", "about", "who", "when", "make", "can", "him", "into", "your", "them", "then",
    "unto", "thee", "thou", "thy", "shall", "hath", "upon", "were", "was", "are", "which",
    "verily", "indeed", "behold", "over", "after", "before", "where", "while", "through",
    # Ubiquitous monotheistic baseline tropes
    "god", "lord", "allah", "mercy", "merciful", "compassionate", "compassion", "praise",
    "praised", "glory", "heaven", "heavens", "earth", "day", "days", "judgment", "judge",
    "believe", "believed", "believers", "righteous", "righteousness", "wicked", "people",
    "man", "men", "mankind", "hand", "hands", "heart", "hearts", "truth", "evil", "good",
    "great", "king", "servant", "servants", "word", "words", "way", "light", "darkness",
    "fire", "water", "soul", "gracious", "forgiving", "thanks", "forever", "eternal",
    "created", "made", "rain", "obey", "hear", "walk", "stand", "sends", "down", "true",
}

DISTINCTIVE_MOTIFS = [
    ("camel-needle", ["camel", "needle"]),
    ("saving-one-life", ["single soul", "one life", "entire world", "all humankind", "all mankind"]),
    ("seven-sleepers", ["cave", "sleepers", "slumber", "ephesus"]),
    ("alexander-barrier", ["gog", "magog", "iron", "copper", "barrier", "two-horned"]),
    ("clay-birds", ["clay", "bird", "birds", "sparrows", "breathe"]),
    ("abraham-idols-fire", ["idols", "smashed", "fragments", "furnace", "abraham"]),
    ("sinai-canopy", ["mountain", "sinai", "canopy"]),
    ("righteous-inherit-earth", ["psalms", "zabur", "inherit"]),
    ("jonah-fish-gourd", ["jonah", "fish", "swallowed", "gourd"]),
    ("burning-bush-tuwa", ["sandals", "burning bush", "sacred valley", "holy ground", "moses"]),
    ("anti-nicene-unity", ["begets", "begotten", "equal"]),
]

SEMITIC_DISTINCTIVE_PAIRS = [
    ("قرآن", "ܩܪܝܢܐ"),
    ("فرقان", "ܦܘܪܩܢܐ"),
    ("صلاة", "ܨܠܘܬܐ"),
    ("زكاة", "ܙܟܘܬܐ"),
    ("ملكوت", "ܡܠܟܘܬܐ"),
    ("سكينة", "ܫܟܝܢܬܐ"),
]

_WORD_RE = re.compile(r"[a-zA-Z]{3,}")
_AR_MARK_RE = re.compile(r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")


def strip_marks(s: str) -> str:
    return _AR_MARK_RE.sub("", s)


def raw_bow_cosine(a: str, b: str) -> float:
    ta = Counter(_WORD_RE.findall(a.lower()))
    tb = Counter(_WORD_RE.findall(b.lower()))
    if not ta or not tb:
        return 0.0
    dot = sum(ta[k] * tb[k] for k in ta.keys() & tb.keys())
    na = math.sqrt(sum(v * v for v in ta.values()))
    nb = math.sqrt(sum(v * v for v in tb.values()))
    return dot / (na * nb) if na and nb else 0.0


def crispfolio_score(a: str, b: str, idf: dict[str, float]) -> float:
    al, bl = a.lower(), b.lower()
    # 1. Distinctive motif overlap
    motif_hit = 0.0
    for _, cues in DISTINCTIVE_MOTIFS:
        ca = sum(1 for c in cues if c in al)
        cb = sum(1 for c in cues if c in bl)
        if ca >= 2 and cb >= 2:
            motif_hit = 0.75
            break

    # 2. Distinctive Semitic cognate cluster
    a_clean, b_clean = strip_marks(a), strip_marks(b)
    cog_hits = sum(1 for ar, syr in SEMITIC_DISTINCTIVE_PAIRS if ar in a_clean and syr in b_clean)
    cog_score = 0.0 if cog_hits == 0 else min(1.0, 0.35 * cog_hits)

    # 3. Anti-parallelomania distinctive IDF term overlap
    ta = {w for w in _WORD_RE.findall(al) if w not in MONOTHEISTIC_STOPWORDS}
    tb = {w for w in _WORD_RE.findall(bl) if w not in MONOTHEISTIC_STOPWORDS}
    shared = ta & tb
    idf_sum = sum(idf.get(w, 2.0) for w in shared)
    idf_score = 0.0 if not shared else idf_sum / (idf_sum + 4.0)

    return min(1.0, 0.55 * idf_score + 0.55 * motif_hit + 0.65 * cog_score)


def evaluate_scorer(
    gold: dict[str, Any],
    score_fn,
    threshold: float = 0.30,
) -> dict[str, Any]:
    positives = gold["positives"]
    negatives = gold["hard_negatives"]
    corpus = [p["target"] for p in positives] + [n["candidate"] for n in negatives]

    r1 = 0
    r5 = 0
    mrr_sum = 0.0
    for i, pos in enumerate(positives):
        scored = [(score_fn(pos["query"], doc), idx) for idx, doc in enumerate(corpus)]
        scored.sort(key=lambda x: x[0], reverse=True)
        ranks = [idx for _, idx in scored]
        rank = ranks.index(i) + 1
        if rank == 1:
            r1 += 1
        if rank <= 5:
            r5 += 1
        mrr_sum += 1.0 / rank

    fp = 0
    neg_scores = []
    for neg in negatives:
        sc = score_fn(neg["query"], neg["candidate"])
        neg_scores.append({"id": neg["id"], "score": round(sc, 4)})
        if sc >= threshold:
            fp += 1

    n_pos = len(positives)
    n_neg = len(negatives)
    return {
        "positives": n_pos,
        "hardNegatives": n_neg,
        "threshold": threshold,
        "recallAt1": round(r1 / n_pos, 4),
        "recallAt5": round(r5 / n_pos, 4),
        "mrr": round(mrr_sum / n_pos, 4),
        "decoyFalsePositiveCount": fp,
        "decoyFpr": round(fp / n_neg, 4),
        "negativeScores": neg_scores,
    }


def run_benchmark(gold_path: Path = DEFAULT_GOLD, model_name: str | None = None) -> dict[str, Any]:
    gold = json.loads(gold_path.read_text(encoding="utf-8"))
    docs = [p["target"] for p in gold["positives"]] + [n["candidate"] for n in gold["hard_negatives"]]
    df: Counter[str] = Counter()
    for d in docs:
        for w in set(_WORD_RE.findall(d.lower())):
            if w not in MONOTHEISTIC_STOPWORDS:
                df[w] += 1
    idf = {w: math.log((len(docs) + 1) / (c + 1)) + 1.0 for w, c in df.items()}

    report: dict[str, Any] = {
        "schema": "crispfolio-intertext-eval-report-v1",
        "goldFile": str(gold_path.name),
        "rawBagOfWordsBaseline": evaluate_scorer(gold, raw_bow_cosine, threshold=0.30),
        "crispfolioLayer1And2": evaluate_scorer(
            gold, lambda a, b: crispfolio_score(a, b, idf), threshold=0.30
        ),
    }

    if model_name:
        from sentence_transformers import SentenceTransformer
        import numpy as np

        st = SentenceTransformer(model_name)

        def dense_cos(a: str, b: str) -> float:
            embs = st.encode([f"query: {a}", f"passage: {b}"], normalize_embeddings=True)
            return float(np.dot(embs[0], embs[1]))

        report["denseEncoder"] = {
            "model": model_name,
            **evaluate_scorer(gold, dense_cos, threshold=0.78),
        }
    return report


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--gold", type=Path, default=DEFAULT_GOLD)
    ap.add_argument("--model", type=str, default=None, help="Optional SentenceTransformer HF/local checkpoint")
    ap.add_argument("--out", type=Path, default=None)
    args = ap.parse_args()

    report = run_benchmark(args.gold, args.model)
    text = json.dumps(report, indent=2, ensure_ascii=False)
    print(text)
    if args.out:
        args.out.write_text(text + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
