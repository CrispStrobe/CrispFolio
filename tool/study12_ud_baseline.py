"""Reproduce the STUDY-12 pretokenized cross-treebank grammar pilot.

Run from the repository root with Stanza, CPU PyTorch and Dart installed.
Gold annotations are never given to the model. The official CoNLL-2018
evaluator and independent feature-pair counts are compared with folio eval-ud.
The receipt is written even when the comparison disagrees.
"""

import argparse
import hashlib
import importlib.util
import io
import json
import math
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import urllib.request

from research_stanza import annotate


ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "docs/research/study12-ud.json"


def digest(path, algorithm="sha256"):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, algorithm).hexdigest()


def download(url, path, *, sha256=None, md5=None, size=None):
    """Fetch immutable public inputs only, and fail closed on changed bytes."""
    path.parent.mkdir(parents=True, exist_ok=True)
    if not path.exists():
        temporary = path.with_suffix(path.suffix + ".partial")
        try:
            request = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-STUDY-12"})
            with urllib.request.urlopen(request, timeout=120) as source, temporary.open("wb") as out:
                shutil.copyfileobj(source, out)
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)
    if size is not None and path.stat().st_size != size:
        raise ValueError(f"{path}: byte count differs from pin")
    for algorithm, expected in (("sha256", sha256), ("md5", md5)):
        if expected is not None and digest(path, algorithm) != expected:
            raise ValueError(f"{path}: {algorithm} differs from pin")
    return digest(path)


def github_input(spec, path):
    url = f"https://raw.githubusercontent.com/{spec['repository']}/{spec['revision']}/{spec['path']}"
    return download(url, path, sha256=spec["sha256"])


def blocks(text):
    """Yield lines, basic rows and the explicit sentence ID, in source order."""
    for block in re.split(r"\n[ \t]*\n", text.replace("\r\n", "\n").strip()):
        lines = block.split("\n")
        ids = [line[12:] for line in lines if line.startswith("# sent_id = ")]
        rows = [line.split("\t") for line in lines if line.strip() and not line.startswith("#")]
        yield block, ids[0] if len(ids) == 1 else None, rows


def exclusion(sentence_id, rows):
    if not sentence_id:
        return "no_id"
    if not 1 <= len(rows) <= 80:
        return "size"
    if any(len(row) != 10 or row[0] != str(i) for i, row in enumerate(rows, 1)):
        return "nonbasic_rows"
    if any(
        not row[1] or re.search(r"\s", row[1])
        or any(row[i] in ("", "_") for i in (2, 3, 6, 7))
        for row in rows
    ):
        return "missing_or_space"
    return None


def freeze_sample(source, spec):
    if hashlib.sha256(source).hexdigest() != spec["source_sha256"]:
        raise ValueError("Released source digest differs from manifest")
    eligible, excluded = [], {}
    seen = set()
    total = 0
    for block, sentence_id, rows in blocks(source.decode("utf-8")):
        total += 1
        if sentence_id in seen:
            raise ValueError(f"Duplicate sentence ID: {sentence_id}")
        if sentence_id:
            seen.add(sentence_id)
        reason = exclusion(sentence_id, rows)
        if reason:
            excluded[reason] = excluded.get(reason, 0) + 1
        else:
            eligible.append((block, sentence_id, len(rows)))
    selected = eligible[:len(spec["sentence_ids"])]
    if [row[1] for row in selected] != spec["sentence_ids"]:
        raise ValueError("Deterministic sample sentence IDs differ from manifest")
    if sum(row[2] for row in selected) != spec["tokens"]:
        raise ValueError("Sample token count differs from manifest")
    if (total, len(eligible), excluded) != (
        spec["source_sentences"], spec["eligible_sentences"], spec["excluded_sentences"]
    ):
        raise ValueError("Sample eligibility counts differ from manifest")
    sample = ("\n\n".join(row[0] for row in selected) + "\n\n").encode("utf-8")
    if hashlib.sha256(sample).hexdigest() != spec["sample_sha256"]:
        raise ValueError("Sample digest differs from manifest")
    return sample


def mask_gold(text):
    """Supply only sentence IDs, token IDs and token forms to Stanza."""
    result = []
    for _, sentence_id, rows in blocks(text):
        if exclusion(sentence_id, rows):
            raise ValueError(f"Unexpected ineligible sample sentence {sentence_id}")
        lines = [f"# sent_id = {sentence_id}"]
        lines.extend("\t".join(row[:2] + ["_"] * 8) for row in rows)
        result.append("\n".join(lines))
    return "\n\n".join(result) + "\n\n"


def aligned_rows(gold, predicted):
    """Independent alignment guard; never compare only a matching prefix."""
    g, p = list(blocks(gold)), list(blocks(predicted))
    if len(g) != len(p):
        raise ValueError(f"Sentence count differs: {len(g)} vs {len(p)}")
    for (_, gid, grows), (_, pid, prows) in zip(g, p):
        if gid != pid or len(grows) != len(prows):
            raise ValueError(f"Sentence ID or token count differs: {gid} vs {pid}")
        for a, b in zip(grows, prows):
            if len(a) != 10 or len(b) != 10 or a[:2] != b[:2]:
                raise ValueError(f"Token ID or form differs at {gid}: {a[:2]} vs {b[:2]}")
            yield a, b


def feature_counts(gold, predicted):
    """Independent micro-F1 over the complete feature=value pairs."""
    correct = n_gold = n_predicted = 0
    for g, p in aligned_rows(gold, predicted):
        gf, pf = (
            {part.strip() for part in row[5].split("|") if part.strip() not in ("", "_")}
            for row in (g, p)
        )
        n_gold += len(gf)
        n_predicted += len(pf)
        correct += len(gf & pf)
    denominator = n_gold + n_predicted
    return {
        "gold": n_gold, "predicted": n_predicted, "correct": correct,
        "f1_pct": 200 * correct / denominator if denominator else None,
    }


def official_scores(scorer, gold, predicted):
    spec = importlib.util.spec_from_file_location("pinned_conll18", scorer)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    result = module.evaluate(
        module.load_conllu(io.StringIO(gold)), module.load_conllu(io.StringIO(predicted))
    )
    return {
        key: {
            "correct": score.correct,
            "gold": score.gold_total,
            "predicted": score.system_total,
            "aligned": score.aligned_total,
            "f1_pct": score.f1 * 100,
            "aligned_accuracy_pct": (
                score.aligned_accuracy * 100 if score.aligned_accuracy is not None else None
            ),
        }
        for key, score in result.items()
    }


def compare(folio, official, morph, tolerance):
    """Compare like-for-like counts and numeric values, not just row totals."""
    checks = []

    def check(name, expected, observed, tol=0):
        passed = expected == observed
        if isinstance(expected, (int, float)) and isinstance(observed, (int, float)):
            passed = math.isfinite(observed) and abs(observed - expected) <= tol
        checks.append({
            "metric": name, "expected": expected, "observed": observed,
            "abs_tolerance": tol, "passed": passed,
        })

    words = official["Words"]
    counts = folio["scored_counts"]
    alignment = folio["alignment"]
    metrics = folio["metrics_pct"]
    check("gold_words", words["gold"], folio["gold_tokens"])
    check("predicted_words", words["predicted"], folio["predicted_tokens"])
    check("aligned_words", words["correct"], folio["evaluated_tokens"])
    check("aligned_words_report", words["correct"], alignment["aligned_tokens"])
    check("same_character_stream", True, alignment["text_matches"])
    check("alignment_mode", "pretokenized", alignment["mode"])
    sentences = official["Sentences"]
    for key in ("gold", "predicted"):
        check(f"{key}_sentences", sentences[key], alignment[f"{key}_sentences"])
    check("aligned_sentences", sentences["correct"], alignment["aligned_sentences"])
    check("sentence_f1_pct", sentences["f1_pct"], alignment["sentence_f1_pct"], tolerance)
    check("tokenization_f1_pct", official["Tokens"]["f1_pct"], alignment["tokenization_f1_pct"], tolerance)
    for name, key in (("UPOS", "upos"), ("Lemmas", "lemma"), ("UAS", "uas"), ("LAS", "las")):
        score = official[name]
        check(f"{key}_denominator", score["aligned"], counts[key])
        check(f"{key}_pct", score["aligned_accuracy_pct"], metrics[key], tolerance)
    for key in ("gold", "predicted", "correct"):
        check(f"morph_{key}_features", morph[key], counts[f"morph_{key}_features"])
    check("morph_f1_pct", morph["f1_pct"], metrics["morph_f1"], tolerance)
    return checks


def write_json(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def run(manifest, language, out):
    import stanza
    import torch

    if stanza.__version__ != manifest["stanza_version"]:
        raise ValueError(f"Unexpected Stanza version: {stanza.__version__}")
    if torch.__version__.split("+")[0] != manifest["torch_version"]:
        raise ValueError(f"Unexpected PyTorch version: {torch.__version__}")
    if platform.python_version() != manifest["python_version"]:
        raise ValueError(f"Unexpected Python version: {platform.python_version()}")
    spec = next(dataset for dataset in manifest["datasets"] if dataset["language"] == language)
    out.mkdir(parents=True, exist_ok=True)
    cache = out / "inputs"
    source = cache / spec["path"]
    url = f"https://raw.githubusercontent.com/{spec['repository']}/{spec['revision']}/{spec['path']}"
    download(url, source, sha256=spec["source_sha256"], size=spec["source_bytes"])
    gold_path = out / "gold.conllu"
    gold_path.write_bytes(freeze_sample(source.read_bytes(), spec))
    gold = gold_path.read_text(encoding="utf-8")
    model_dir = cache / "models"
    github_input(manifest["resources"], model_dir / "resources.json")
    scorer = cache / "official_conll18_ud_eval.py"
    github_input(manifest["official_scorer"], scorer)
    model = spec["model"]
    model_hashes = {}
    for file in model["files"]:
        path = model_dir / language / file["path"].removeprefix("models/")
        url = f"https://huggingface.co/{model['repository']}/resolve/{model['revision']}/{file['path']}"
        model_hashes[file["path"]] = download(url, path, md5=file["md5"], size=file["bytes"])
    torch.manual_seed(0)
    torch.set_num_threads(1)
    pipeline = stanza.Pipeline(
        lang=language, dir=str(model_dir), package=model["package"],
        processors="tokenize,pos,lemma,depparse", tokenize_pretokenized=True,
        download_method=None, use_gpu=False, verbose=False,
    )
    masked = mask_gold(gold)
    (out / "model-input.conllu").write_text(masked, encoding="utf-8")
    predictions = io.StringIO()
    annotate(io.StringIO(masked), predictions, pipeline)
    predicted = predictions.getvalue()
    predicted_path = out / "predicted.conllu"
    predicted_path.write_text(predicted, encoding="utf-8")
    morph = feature_counts(gold, predicted)
    official = official_scores(scorer, gold, predicted)
    write_json(out / "official.json", official)
    env = {**os.environ, "FOLIO_HOME": str(out / "folio-home")}
    command = [
        "dart", "run", "packages/folio_tools/bin/folio.dart", "eval-ud",
        f"--predicted_conllu=@{predicted_path}", f"--gold_conllu=@{gold_path}",
        "--alignment=pretokenized", "--max_mismatches=200", "--json",
    ]
    result = subprocess.run(command, cwd=ROOT, env=env, check=True, text=True, capture_output=True)
    folio = json.loads(result.stdout)
    write_json(out / "folio.json", folio)
    checks = compare(folio, official, morph, manifest["percentage_point_tolerance"])
    receipt = {
        "schema_version": 1, "study": "STUDY-12",
        "protocol": manifest["protocol"],
        "dataset": spec, "model_sha256": model_hashes,
        "source_sha256": digest(source), "gold_sha256": digest(gold_path),
        "prediction_sha256": digest(predicted_path),
        "masked_input_sha256": digest(out / "model-input.conllu"),
        "folio_commit": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
        "folio_report_sha256": digest(out / "folio.json"),
        "official_report_sha256": digest(out / "official.json"),
        "manifest_sha256": digest(MANIFEST),
        "official_scorer": manifest["official_scorer"],
        "resources": manifest["resources"],
        "environment": {
            "python": platform.python_version(), "stanza": stanza.__version__,
            "torch": torch.__version__, "platform": platform.platform(),
            "dart": subprocess.check_output(["dart", "--version"], text=True, stderr=subprocess.STDOUT).strip(),
        },
        "preprocessing": "Gold sentence/token boundaries and forms only; labels masked before inference.",
        "independence": "Different named training and gold treebanks; training corpus overlap not independently audited.",
        "scope": "Small deterministic cross-treebank pilot; not representative, no raw-tokenizer or MWT claim.",
        "official_ufeats_note": "Official UFeats bundle accuracy is not feature-pair micro-F1.",
        "official": official, "morphology_feature_pairs": morph,
        "folio_metrics_pct": folio["metrics_pct"], "folio_scored_counts": folio["scored_counts"],
        "checks": checks, "all_passed": all(check["passed"] for check in checks),
    }
    write_json(out / "receipt.json", receipt)
    for check in checks:
        print(f"{'PASS' if check['passed'] else 'FAIL'} {check['metric']}: "
              f"expected={check['expected']} observed={check['observed']}")
    print(f"Receipt: {out / 'receipt.json'}")
    return receipt["all_passed"]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--language", choices=["la", "sa"], required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    raise SystemExit(0 if run(manifest, args.language, args.output.resolve()) else 1)
