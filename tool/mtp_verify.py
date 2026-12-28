#!/usr/bin/env python3
"""Compare two blind local translations and a cleared historical witness."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import shlex
import subprocess
import unicodedata as ud
from urllib.parse import urlsplit

# Deliberately narrow subset of catalogue licences. Expand only after review.
LICENCES = {
    "A": {"PD", "Public Domain", "CC0-1.0", "CC-BY-3.0", "CC-BY-4.0"},
    "B": {"CC-BY-SA-3.0", "CC-BY-SA-4.0", "CC-BY-NC-4.0", "CC-BY-NC-SA-4.0"},
}
ADAPTER = Path(__file__).with_name("mtp_marian.dart")


def check(ok, message):
    if not ok:
        raise ValueError(message)


def string(value):
    check(isinstance(value, str) and value.strip(), "Expected nonempty text")
    return value


def digest(data):
    return hashlib.sha256(data).hexdigest()


def edition(meta, kind):
    check(meta["kind"] == kind and meta["cleared"] is True, "Unreviewed witness")
    for field in ("id", "work", "language", "credit", "source_url"):
        string(meta[field])
    link = urlsplit(meta["source_url"])
    check(link.scheme == "https" and link.hostname and
          not link.hostname.lower().rstrip(".").endswith("moderntranslationproject.com"),
          "Use the independent edition URL")
    check(meta["licence"] in LICENCES.get(meta["tier"], set()),
          "Unsupported licence or incorrect distribution tier")
    check(re.fullmatch(r"[a-f0-9]{64}", meta["sha256"]), "Missing edition digest")


def words(value):
    # Keep combining marks in words, including Indic vowel signs.
    value = ud.normalize("NFC", value.casefold())
    return "".join(c if c.isalnum() or ud.category(c).startswith("M")
                   else " " for c in value).split()


def contains(tokens, term):
    seq = words(term)
    return bool(seq) and any(tokens[i:i+len(seq)] == seq for i in range(len(tokens)))


def validate(batch):
    check(batch["schema"] == 1, "Unsupported input version")
    source, target = batch["source"], string(batch["target"])
    edition(source, "original")
    check(source["language"].casefold() != target.casefold(), "Same source and target")
    ref = batch.get("reference")
    if ref is not None:
        edition(ref, "historical-translation")
        check(ref["work"] == source["work"] and ref["id"] != source["id"]
              and ref["language"] == target and ref["sha256"] != source["sha256"],
              "Reference work, language or identity mismatch")
    rows = batch["sentences"]
    check(isinstance(rows, list) and rows, "Empty input")
    seen = set()
    for row in rows:
        key = string(row["anchor"])
        check(key not in seen, "Duplicate anchor")
        seen.add(key)
        check(words(string(row["text"])), "No source words")
        if "historical" in row:
            check(ref is not None and row["alignment"] == "reviewed",
                  "Historical parallel must be cleared and manually aligned")
            string(row["historical"])
        for term in row.get("terms", []):
            check(contains(words(row["text"]), string(term["source"])),
                  "Term absent from original")
            choices = term["targets"]
            check(isinstance(choices, list) and choices and
                  all(words(string(c)) for c in choices), "Missing approved term choices")


def infer(model, command, batch, timeout):
    # Deliberately omit the anchor, reference, glossary, other translation and metadata.
    requests = [{"id": i, "source": batch["source"]["language"],
                 "target": batch["target"], "text": row["text"]}
                for i, row in enumerate(batch["sentences"])]
    payload = "".join(json.dumps(obj, ensure_ascii=False) + "\n" for obj in requests)
    proc = subprocess.run([*command, str(model)], input=payload, encoding="utf-8",
                          capture_output=True, timeout=timeout, check=True)
    answers = {}
    for line in proc.stdout.splitlines():
        obj = json.loads(line)
        key = obj["id"]
        check(type(key) is int and 0 <= key < len(requests) and key not in answers,
              "Invalid or duplicate model response")
        check(words(string(obj["text"])), "Empty translation")
        scores = obj.get("scores", [])
        check(isinstance(scores, list) and all(
            v is None or (type(v) in (float, int) and 0 <= v <= 1) for v in scores),
            "Expected word scores between zero and one")
        known = [s for s in scores if s is not None]
        answers[key] = dict(text=obj["text"], word_scores=scores,
                            mean_word_score=round(sum(known) / len(known), 5) if known else None)
    check(len(answers) == len(requests), "Missing model response")
    return answers


def overlap(a, b):
    # Symmetric multiset token F1, intentionally uncalibrated.
    left, right = Counter(words(a)), Counter(words(b))
    return round(2 * sum((left & right).values()) / (sum(left.values()) + sum(right.values())), 4)


def numbers(value):
    return Counter(re.findall(r"\d+", ud.normalize("NFKC", value)))


def compare(row, first, second):
    candidate, independent = first["text"], second["text"]
    agreement = overlap(candidate, independent)
    errors, terms = [], []
    if words(candidate) != words(independent):
        errors.append("wording_differs")
    for name, value in (("candidate", candidate), ("verifier", independent)):
        if numbers(value) != numbers(row["text"]):
            errors.append(name + "_numbers_differ")
        if words(value) == words(row["text"]):
            errors.append(name + "_copies_source")
    for term in row.get("terms", []):
        hits = [[c for c in term["targets"] if contains(words(t), c)]
                for t in (candidate, independent)]
        count = sum(bool(h) for h in hits)
        terms.append(dict(source=term["source"], accepted=term["targets"],
                          candidate=hits[0], verifier=hits[1], support=count / 2))
        if count < 2:
            errors.append("term_missing")
    result = dict(anchor=row["anchor"], source_sha256=digest(row["text"].encode()),
                  candidate=first, verifier=second, sentence_token_f1=agreement,
                  terms=terms, flags=sorted(set(errors)), review="pending")
    if "historical" in row:
        result["historical_sha256"] = digest(row["historical"].encode())
        result["candidate_historical_f1"] = overlap(candidate, row["historical"])
        result["verifier_historical_f1"] = overlap(independent, row["historical"])
    return result


def verify(raw, models, timeout):
    batch = json.loads(raw)
    validate(batch)
    records, paths = {}, []
    for role, (family, filename, runner) in zip(("translator", "verifier"), models):
        path = Path(filename).resolve(strict=True)
        check(path.is_file() and path.stat().st_size, "Expected local model file")
        with path.open("rb") as model:
            fingerprint = hashlib.file_digest(model, "sha256").hexdigest()
        command = shlex.split(runner) if runner else ["dart", str(ADAPTER)]
        check(command, "Missing local adapter")
        records[role] = dict(family=string(family).strip(), sha256=fingerprint,
                             adapter=Path(command[0]).name if runner else ADAPTER.name)
        paths.append((path, command))
    a, b = records["translator"], records["verifier"]
    check(a["sha256"] != b["sha256"] and a["family"].casefold() != b["family"].casefold(),
          "Use independent model families and distinct model files")
    primary, secondary = [infer(path, command, batch, timeout) for path, command in paths]
    rows = [compare(row, primary[i], secondary[i]) for i, row in enumerate(batch["sentences"])]
    return dict(schema=1, batch_sha256=digest(raw), source=batch["source"],
                target=batch["target"], reference=batch.get("reference"),
                models=records, sentences=rows, flagged=sum(bool(x["flags"]) for x in rows),
                review="pending", confidence_basis="token F1 and glossary support, uncalibrated")


def main(argv=None):
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("batch", type=Path)
    cli.add_argument("--timeout", type=int, default=600, help="Seconds per batch per model")
    for role in ("translator", "verifier"):
        cli.add_argument("--"+role, nargs=2, metavar=("FAMILY", "LOCAL_MODEL"), required=True)
        cli.add_argument("--"+role+"-adapter", help="Trusted local command, defaults to Dart Marian")
    args = cli.parse_args(argv)
    try:
        check(args.timeout > 0, "Invalid timeout")
        report = verify(args.batch.read_bytes(), [
            (*args.translator, args.translator_adapter),
            (*args.verifier, args.verifier_adapter)], args.timeout)
    except (ValueError, KeyError, TypeError, OSError, subprocess.SubprocessError) as error:
        cli.error(str(error))
    print(json.dumps(report, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
