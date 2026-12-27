"""Compare CAMeLBERT-CA candidate ranking against the existing CAMeL ordering."""

import argparse
import csv
import hashlib
import json
import math
import os
import re
import unicodedata
from collections import Counter
from pathlib import Path

import numpy as np
import torch
from torch.nn.functional import softplus
from transformers import AutoConfig, AutoTokenizer, BertModel, __version__ as transformers_version

from reading import reading_key


_ARABIC_END = re.compile(r"[.!?؟؛۔]")
_FIRST_MARKS = re.compile(r"^.[\u064b-\u0652]+")
_LAST_MARKS = re.compile(r"[\u064b-\u0652]+$")


def unpointed(word):
    # NFC preserves hamza carriers as letters.
    return "".join(
        char for char in unicodedata.normalize("NFC", word)
        if not unicodedata.category(char).startswith("M")
    )


def sentences(tokens):
    """Keep punctuation as context while mapping embeddings to source tokens."""
    words, source = [], []
    for index, token in enumerate(tokens):
        source.append((index, len(words)))
        words.append(unpointed(token["word"]))
        after = token["after"]
        words.extend(char for char in after if char in "،؛:؟!.۔")
        if _ARABIC_END.search(after):
            yield words, source
            words, source = [], []
    if words:
        yield words, source


def encode_passages(passages, model_dir):
    torch.set_num_threads(int(os.environ.get("FOLIO_CA_THREADS", "4")))
    tokenizer = AutoTokenizer.from_pretrained(model_dir, local_files_only=True)
    config = AutoConfig.from_pretrained(model_dir, local_files_only=True)
    model = BertModel(config, add_pooling_layer=False)
    state = torch.load(model_dir / "pytorch_model.bin", map_location="cpu", weights_only=True)
    weights = {key.removeprefix("bert."): value for key, value in state.items() if key.startswith("bert.")}
    model.load_state_dict(
        {key: value for key, value in weights.items()
         if key != "embeddings.position_ids" and not key.startswith("pooler.")}
    )
    model.eval()
    embeddings, encoded_sentences = {}, {}
    with torch.inference_mode():
        for ref, passage in passages.items():
            for words, source in sentences(passage["tokens"]):
                sentence = tuple(words)
                if sentence not in encoded_sentences:
                    # Long unpunctuated passages need multiple windows. Word ids
                    # refer to the original input even across a split WordPiece.
                    batch = tokenizer(
                        words, is_split_into_words=True, return_tensors="pt",
                        truncation=True, max_length=config.max_position_embeddings,
                        return_overflowing_tokens=True, padding=True,
                    )
                    groups = {}
                    for i in range(len(batch.encodings)):
                        inputs = {k: v[i:i+1] for k, v in batch.items() if k in tokenizer.model_input_names}
                        vector = model(**inputs).last_hidden_state[0]
                        for piece, word in enumerate(batch.word_ids(batch_index=i)):
                            if word is not None:
                                groups.setdefault(word, []).append(vector[piece])
                    encoded_sentences[sentence] = {
                        word: torch.stack(vectors).mean(0).numpy()
                        for word, vectors in groups.items()
                    }
                for index, word in source:
                    if word not in encoded_sentences[sentence]:
                        raise ValueError(f"No encoder pieces for token {index} in {ref}")
                    embeddings[ref, index] = encoded_sentences[sentence][word]
    return embeddings


def candidate_features(passage, index, candidate, rank, context=None, *, native=False):
    tokens = passage["tokens"]
    surface = unpointed(tokens[index]["word"])
    diac = candidate.get("diac", "")
    spelling = unpointed(diac)
    prefixes = ("ال", "وال", "فال", "بال", "كال", "لل")
    previous = unpointed(tokens[index - 1]["word"]) if index else ""
    following = unpointed(tokens[index + 1]["word"]) if index + 1 < len(tokens) else ""
    categories = {
        name: candidate.get(name, "") for name in ("pos", "cas", "gen", "num", "vox", "mod")
    }
    beginning = _FIRST_MARKS.match(diac)
    end = _LAST_MARKS.search(diac)
    categories.update({
        "first_marks": beginning[0][1:] if beginning else "",
        "last_marks": end[0] if end else "",
        "has_article": spelling.startswith(prefixes),
        "exact_spelling": surface == spelling,
    })
    features = {f"{key}={value}": 1.0 for key, value in categories.items()}
    features["baseline_rank"] = 1.0 / (rank + 1)
    if native:
        features["native_group_rank"] = 1.0 / (candidate["nativeRank"] + 1)
        score = candidate["contextScore"]
        if math.isfinite(score):
            features["native_context_score"] = score
        for key in ("prc0", "prc1", "prc1.5", "prc2", "prc3", "enc0", "enc1", "enc2", "stt"):
            if key in candidate:
                features[f"{key}={candidate[key]}"] = 1.0
    for key in ("pos", "cas", "last_marks", "has_article"):
        value = categories[key]
        for side, neighbor in (("before", previous), ("after", following)):
            features[f"{side}={neighbor}/{key}={value}"] = 1.0
        if context is not None:
            for i, component in enumerate(context):
                features[f"ca{i}/{key}={value}"] = float(component)
    return features


def load_passages(path, prefix=""):
    passages = {}
    for row in json.loads(path.read_text(encoding="utf-8")):
        ref = prefix + row["ref"]
        if ref in passages:
            raise ValueError(f"Duplicate passage reference: {ref}")
        passages[ref] = row
    return passages


def load_examples(path, passages, *, transfer=False, reference=None, reviewed=False):
    examples = []
    seen = set()
    reference_type = "reviewed" if reviewed else "reference"
    prefix = f"{reference_type}/{reference}/" if reference else "transfer/" if transfer else ""
    evaluation_only = transfer or reference is not None
    with path.open(encoding="utf-8", newline="") as stream:
        for label in csv.DictReader(stream, delimiter="\t"):
            ref = prefix + label["ref"]
            key = ref, int(label["token"])
            split = label["split"]
            if key in seen or split not in ({"test"} if evaluation_only else {"train", "test"}):
                raise ValueError(f"Duplicate token or invalid split: {key}")
            seen.add(key)
            if ref not in passages or not 0 <= key[1] < len(passages[ref]["tokens"]):
                raise ValueError(f"Unknown passage or token offset: {key}")
            token = passages[ref]["tokens"][key[1]]
            if token["word"] != label["word"]:
                raise ValueError(f"Source token mismatch at {key}: {token['word']}")
            wanted = {reading_key(form.strip()) for form in label["reading"].split("|")}
            if "" in wanted:
                raise ValueError(f"Empty accepted reading at {key}")
            candidates = token["candidates"]
            good = [
                i for i, candidate in enumerate(candidates)
                if reading_key(candidate.get("diac", "")) in wanted
            ]
            examples.append((prefix.rstrip("/") if evaluation_only else split, key, label["word"], good, candidates))
    if evaluation_only:
        return examples
    train = {key[0] for split, key, *_ in examples if split == "train"}
    test = {key[0] for split, key, *_ in examples if split == "test"}
    if not train or not test or train & test:
        raise ValueError("Training and test must use separate passages")
    return examples


def fit_and_rank(passages, examples, embeddings=None, *, native=False):
    train = [row for row in examples if row[0] == "train" and row[3]]
    if not train:
        raise ValueError("No training tokens have an accepted candidate")
    contexts = {}
    if embeddings is not None:
        # Learn the projection from training rows alone, never from test passages.
        matrix = np.stack([embeddings[key] for _, key, *_ in train])
        center = matrix.mean(axis=0)
        _, scales, axes = np.linalg.svd(matrix - center, full_matrices=False)
        dims = min(8, len(train) - 1)
        if dims < 1:
            raise ValueError("At least two covered training tokens are required for projection")
        keys = [key for _, key, *_ in examples]
        reduced = (np.stack([embeddings[key] for key in keys]) - center) @ axes[:dims].T
        reduced /= np.maximum(scales[:dims] / np.sqrt(len(train) - 1), 1e-6)
        contexts = dict(zip(keys, np.clip(reduced, -3, 3)))

    def features(row):
        _, (ref, index), _, _, candidates = row
        return [
            candidate_features(
                passages[ref], index, candidate, rank, contexts.get((ref, index)), native=native
            )
            for rank, candidate in enumerate(candidates)
        ]

    vocabulary = {
        feature: index for index, feature in enumerate(
            sorted({key for row in train for item in features(row) for key in item})
        )
    }

    def encode(items):
        matrix = np.zeros((len(items), len(vocabulary)), dtype=np.float64)
        for i, item in enumerate(items):
            for key, value in item.items():
                if key in vocabulary:
                    matrix[i, vocabulary[key]] = value
        return matrix

    differences, weights = [], []
    for row in train:
        matrix = encode(features(row))
        good = row[3]
        bad = [i for i in range(matrix.shape[0]) if i not in good]
        if not bad:
            continue
        weight = 1.0 / (len(good) * len(bad))
        for correct in good:
            for incorrect in bad:
                differences.append(matrix[correct] - matrix[incorrect])
                weights.append(weight)
    if not differences:
        raise ValueError("No distinguishable positive and negative training candidates")

    torch.set_num_threads(int(os.environ.get("FOLIO_CA_THREADS", "4")))
    pairs = torch.from_numpy(np.stack(differences))
    pair_weights = torch.tensor(weights, dtype=pairs.dtype)
    coefficients = torch.zeros(pairs.shape[1], dtype=pairs.dtype, requires_grad=True)
    optimizer = torch.optim.LBFGS([coefficients], max_iter=100, line_search_fn="strong_wolfe")

    def loss_and_gradient():
        optimizer.zero_grad()
        loss = (softplus(-(pairs @ coefficients)) * pair_weights).sum()
        loss = loss + 0.5 * coefficients.square().sum()
        loss.backward()
        return loss

    optimizer.step(loss_and_gradient)
    fitted = coefficients.detach().numpy()
    predictions = {}
    for row in examples:
        items = features(row)
        if items:
            predictions[row[1]] = np.argsort(-(encode(items) @ fitted), kind="stable").tolist()
    return predictions


def metrics(rows, ranking):
    ranks, reading_ranks = [], []
    for _, key, _, good, candidates in rows:
        order = ranking.get(key, list(range(len(candidates))))
        ranks.append(next((i for i, a in enumerate(order, 1) if a in good), None))
        seen = set()
        matched = None
        for index in order:
            value = reading_key(candidates[index].get("diac", ""))
            seen.add(value)
            if index in good:
                matched = len(seen)
                break
        reading_ranks.append(matched)
    count = len(rows)
    covered = sum(rank is not None for rank in ranks)
    return {
        "tokens": count,
        "candidate_coverage": covered,
        "top1": ranks.count(1),
        "top1_on_covered": ranks.count(1) / covered if covered else None,
        "analysis_mrr": sum(1 / rank for rank in ranks if rank is not None) / count,
        "reading_mrr": sum(1 / rank for rank in reading_ranks if rank is not None) / count,
    }


def cap_candidates(examples, limit, splits):
    return [
        (split, key, word, [i for i in good if i < limit], candidates[:limit])
        if split in splits else (split, key, word, good, candidates)
        for split, key, word, good, candidates in examples
    ]


def evaluate(passages, examples, embeddings):
    rankings = {
        "current": {},
        "linear": fit_and_rank(passages, examples),
        "linear_plus_camelbert_ca": fit_and_rank(passages, examples, embeddings),
    }
    candidate_sets = [items for _, _, _, _, items in examples if items]
    if candidate_sets and all("nativeRank" in c and "contextScore" in c for items in candidate_sets for c in items):
        rankings["linear_plus_native"] = fit_and_rank(passages, examples, native=True)
        rankings["linear_plus_native_and_camelbert_ca"] = fit_and_rank(
            passages, examples, embeddings, native=True,
        )
    checks = {
        name: [row for row in examples if row[0] == split]
        for name, split in (("held_out", "test"), ("transfer", "transfer"))
    }
    reference_results = {}
    for prefix, section in (("reference/", "imported_reference"), ("reviewed/", "reviewed_reference")):
        groups = {}
        for split in sorted({row[0] for row in examples if row[0].startswith(prefix)}):
            rows = [row for row in examples if row[0] == split]
            groups[split.removeprefix(prefix)] = {name: metrics(rows, ranking) for name, ranking in rankings.items()}
        if groups:
            reference_results[section] = groups
    return {
        "training_labels": dict(Counter(
            "covered" if row[3] else "missing" for row in examples if row[0] == "train"
        )),
        **{
            split: {name: metrics(rows, ranking) for name, ranking in rankings.items()}
            for split, rows in checks.items() if rows
        },
        **reference_results,
        "predictions": [
            {
                "split": split, "ref": ref, "token": i, "word": word, "accepted": good,
                **{
                    name: candidates[ordering.get((ref, i), [0])[0]].get("diac") if candidates else None
                    for name, ordering in rankings.items()
                },
            }
            for split, (ref, i), word, good, candidates in examples if split != "train"
        ],
    }


def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("passages", type=Path)
    parser.add_argument("labels", type=Path)
    parser.add_argument("model", type=Path, help="Local CAMeLBERT-CA base checkpoint")
    parser.add_argument("--transfer", nargs=2, type=Path, metavar=("PASSAGES", "LABELS"))
    parser.add_argument(
        "--reference", action="append", nargs=3, default=[], metavar=("GROUP", "PASSAGES", "LABELS"),
        help="Evaluate a named imported reference set, without adding it to training",
    )
    parser.add_argument(
        "--reviewed-reference", action="append", nargs=3, default=[], metavar=("GROUP", "PASSAGES", "LABELS"),
        help="Evaluate a separate context-reviewed reference set",
    )
    parser.add_argument("--compare-cutoff", type=int, help="Also compare training and evaluation at this cap")
    args = parser.parse_args()
    if args.compare_cutoff is not None and args.compare_cutoff < 1:
        parser.error("--compare-cutoff must be positive")

    passages = load_passages(args.passages)
    examples = load_examples(args.labels, passages)
    sources = {"passages": sha(args.passages), "labels": sha(args.labels)}
    if args.transfer:
        transfer_passages, transfer_labels = args.transfer
        passages.update(load_passages(transfer_passages, prefix="transfer/"))
        examples.extend(load_examples(transfer_labels, passages, transfer=True))
        sources.update({
            "transfer_passages": sha(transfer_passages),
            "transfer_labels": sha(transfer_labels),
        })
    loaded_references = {}
    for kind, references in (("reference", args.reference), ("reviewed", args.reviewed_reference)):
        for group, candidate_path, label_path in references:
            source_key = f"{kind}_{group}"
            if not re.fullmatch(r"[a-z0-9][a-z0-9_-]*", group) or f"{source_key}_labels" in sources:
                parser.error("Reference names must be distinct lowercase identifiers within each type")
            candidate_path, label_path = Path(candidate_path), Path(label_path)
            if candidate_path not in loaded_references:
                loaded_references[candidate_path] = load_passages(candidate_path), sha(candidate_path)
            reference_passages, reference_digest = loaded_references[candidate_path]
            passages.update({f"{kind}/{group}/{ref}": passage for ref, passage in reference_passages.items()})
            examples.extend(load_examples(label_path, passages, reference=group, reviewed=kind == "reviewed"))
            sources.update({f"{source_key}_passages": reference_digest, f"{source_key}_labels": sha(label_path)})

    embeddings = encode_passages(passages, args.model)
    report = {
        "metadata": {
            "sha256": {**sources, **{
                name: sha(args.model / name) for name in (
                    "pytorch_model.bin", "config.json", "vocab.txt", "tokenizer_config.json",
                    "special_tokens_map.json",
                ) if (args.model / name).is_file()
            }},
            "versions": {"torch": torch.__version__, "transformers": transformers_version, "numpy": np.__version__},
            "input_max_candidates": max(len(row[4]) for row in examples),
            "compare_cutoff": args.compare_cutoff,
        },
        "as_supplied": evaluate(passages, examples, embeddings),
    }
    if args.compare_cutoff is not None:
        cap = args.compare_cutoff
        report["capped_train_and_test"] = evaluate(
            passages, cap_candidates(examples, cap, {row[0] for row in examples}), embeddings
        )
        report["capped_train_uncapped_test"] = evaluate(
            passages, cap_candidates(examples, cap, {"train"}), embeddings
        )
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
