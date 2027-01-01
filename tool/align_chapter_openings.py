#!/usr/bin/env python3
"""Propose monotonic chapter correspondences from edition-local opening vectors."""
import argparse
import hashlib
import json
from pathlib import Path

import numpy as np


def section_vectors(corpus, vectors):
    offset = 0
    editions = {}
    for language, books in corpus.items():
        editions[language] = {}
        for book, rows in books.items():
            references = [row["ref"] for row in rows]
            if len(set(references)) != len(references):
                raise ValueError(
                    f"{language} book {book} has non-unique chapter references"
                )
            stop = offset + len(rows)
            editions[language][book] = (rows, vectors[offset:stop])
            offset = stop
    if offset != len(vectors):
        raise ValueError(f"Chapter records cover {offset} of {len(vectors)} vectors")
    return editions


def ordered_pairs(scores):
    """Best additive path with explicit source and target gaps."""
    n, m = scores.shape
    values = np.zeros((n + 1, m + 1), dtype=np.float64)
    steps = np.zeros((n + 1, m + 1), dtype=np.int8)
    steps[0, 1:] = 2
    steps[1:, 0] = 1
    for i in range(1, n + 1):
        for j in range(1, m + 1):
            values[i, j], steps[i, j] = max(
                (values[i - 1, j], 1),
                (values[i, j - 1], 2),
                (values[i - 1, j - 1] + scores[i - 1, j - 1], 0),
            )
    i, j = n, m
    pairs = []
    while i or j:
        step = steps[i, j]
        if step == 0:
            pairs.append((i - 1, j - 1))
            i -= 1
            j -= 1
        elif step == 1:
            i -= 1
        else:
            j -= 1
    return list(reversed(pairs))


def cosine_scores(left, right):
    def unit(vectors):
        lengths = np.linalg.norm(vectors, axis=1)
        if not np.all(np.isfinite(lengths)) or np.any(lengths == 0):
            raise ValueError("Nonfinite or empty chapter vector")
        return vectors / lengths[:, None]

    return unit(left) @ unit(right).T


def contrast(raw):
    # Downweight openings that look similar to many chapters in either edition.
    return raw - (np.median(raw, axis=1)[:, None] + np.median(raw, axis=0)[None, :]) / 2


def inferred_number_bonus(evidence, source, target, width=5):
    """Infer local numbering offsets from reciprocal semantic opening matches."""
    source_ord = np.array([row["n"] for row in source])
    target_ord = np.array([row["n"] for row in target])
    differences = target_ord[None, :] - source_ord[:, None]
    window = np.where(np.abs(differences) <= width, evidence, -np.inf)
    seeds = []
    for i, j in enumerate(np.argmax(window, axis=1)):
        value = window[i, j]
        competing = max(
            np.delete(window[i, :], j).max(initial=-1.0),
            np.delete(window[:, j], i).max(initial=-1.0),
        )
        if value > 0.015 and value - competing > 0.007:
            seeds.append((source_ord[i], differences[i, j], value - competing))
    offsets = np.arange(-width, width + 1)
    if not seeds:
        return np.zeros_like(evidence), seeds
    loc, shifts, weights = (np.array(x) for x in zip(*seeds))
    proximity = np.exp(-np.abs(source_ord[:, None] - loc[None, :]) / 9)
    votes = proximity @ (weights[:, None] * (shifts[:, None] == offsets[None, :]))
    strength = votes.sum(axis=1)
    posterior = votes / np.maximum(strength[:, None], 0.025)
    bonus = np.zeros_like(evidence)
    for k, offset in enumerate(offsets):
        bonus += 0.035 * posterior[:, k : k + 1] * (differences == offset)
    return bonus, seeds


def align(left, right, *, threshold, ordinal_band, pivot_vectors=(), numbering=False):
    source, a = left
    target, b = right
    raw = cosine_scores(a, b)
    evidence = (
        np.mean(
            [contrast(cosine_scores(a, vectors)) for vectors in pivot_vectors], axis=0
        )
        if pivot_vectors
        else contrast(raw)
    )
    score = evidence.copy()
    bonus, seeds = (
        inferred_number_bonus(evidence, source, target, ordinal_band or 5)
        if numbering
        else (0, [])
    )
    score += bonus

    if ordinal_band is not None:
        source_ord = np.array([x["n"] for x in source])
        target_ord = np.array([x["n"] for x in target])
        score[np.abs(source_ord[:, None] - target_ord[None, :]) > ordinal_band] = (
            -np.inf
        )
    inferred = ordered_pairs(score - threshold)
    taken_source = {i for i, j in inferred}
    taken_target = {j for i, j in inferred}
    rows = []
    for i, j in inferred:
        row_alternatives = np.delete(score[i, :], j)
        col_alternatives = np.delete(score[:, j], i)
        other = max(
            row_alternatives.max(initial=-1.0), col_alternatives.max(initial=-1.0)
        )
        candidate = {
            "source": source[i]["ref"],
            "source_label": source[i].get("label", source[i]["ref"]),
            "source_passage": source[i].get("first"),
            "source_rubric": source[i].get("rubric"),
            "target": target[j]["ref"],
            "cosine": round(float(raw[i, j]), 6),
            "contrast": round(float(evidence[i, j]), 6),
            "reciprocal_margin": round(float(score[i, j] - other), 6),
        }
        candidate["status"] = (
            "candidate" if candidate["reciprocal_margin"] >= 0.015 else "review"
        )
        rows.append(candidate)
    return {
        "pairs": rows,
        "automatic_offset_seeds": [
            [int(n), int(k), float(weight)] for n, k, weight in seeds
        ],
        "unmatched_source": [
            x["ref"] for i, x in enumerate(source) if i not in taken_source
        ],
        "unmatched_target": [
            x["ref"] for j, x in enumerate(target) if j not in taken_target
        ],
    }


def evaluate(books, gold):
    observed = {
        row["source"]: row["target"] for book in books.values() for row in book["pairs"]
    }
    cases = [
        dict(source=source, expected=target, predicted=observed.get(source))
        for source, target in gold.items()
    ]
    return dict(
        correct=sum(x["expected"] == x["predicted"] for x in cases),
        total=len(cases),
        cases=cases,
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("openings", type=Path)
    parser.add_argument("vectors", type=Path)
    parser.add_argument("--dimensions", type=int, default=384)
    parser.add_argument(
        "--source", default="la", help="Key of the source edition in the openings file"
    )
    parser.add_argument(
        "--reference",
        type=Path,
        help="Optional reviewed source-to-target chapter references for scoring only",
    )
    parser.add_argument("--threshold", type=float, default=0.025)
    parser.add_argument("--ordinal-band", type=int)
    parser.add_argument("--numbering", action="store_true")
    parser.add_argument(
        "--pivots", help="Comma-separated editions in the same chapter numbering"
    )
    args = parser.parse_args()
    corpus = json.loads(args.openings.read_bytes())
    flat = np.fromfile(args.vectors, dtype="<f4")
    if args.dimensions <= 0 or flat.size % args.dimensions:
        raise ValueError("Invalid chapter vector width")
    data = section_vectors(corpus, flat.reshape(-1, args.dimensions))
    gold = json.loads(args.reference.read_bytes()) if args.reference else None
    source_books = data[args.source]
    report = {}
    for lang in data:
        if lang == args.source:
            continue
        books = {}
        for book in source_books:
            books[book] = align(
                source_books[book],
                data[lang][book],
                threshold=args.threshold,
                ordinal_band=args.ordinal_band,
                numbering=args.numbering,
            )
        report[lang] = {"books": books}
        if gold is not None:
            report[lang]["evaluation"] = evaluate(books, gold)
    if args.pivots:
        names = args.pivots.split(",")
        books = {}
        for book in source_books:
            pivot_books = [data[name][book] for name in names]
            pivot_refs = [[x["ref"] for x in rows] for rows, _ in pivot_books]
            if any(refs != pivot_refs[0] for refs in pivot_refs[1:]):
                raise ValueError(
                    f"Pivot editions have different chapter numbering in book {book}"
                )
            books[book] = align(
                source_books[book],
                pivot_books[0],
                threshold=args.threshold,
                ordinal_band=args.ordinal_band,
                pivot_vectors=[v for _, v in pivot_books],
                numbering=args.numbering,
            )
        report["consensus"] = {"pivots": names, "books": books}
        if gold is not None:
            report["consensus"]["evaluation"] = evaluate(books, gold)
    print(
        json.dumps(
            {
                "method": "cross-lingual opening similarity and monotonic alignment with gaps",
                "source": args.source,
                "threshold": args.threshold,
                "ordinal_band": args.ordinal_band,
                "inferred_numbering": args.numbering,
                "vectors_sha256": hashlib.sha256(args.vectors.read_bytes()).hexdigest(),
                "status": "candidates-only",
                "targets": report,
            },
            ensure_ascii=False,
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
