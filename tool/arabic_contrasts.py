"""Measure contextual lemma and POS selection on Arabic homographs or classical prose."""
import argparse
import csv
from hashlib import sha256
import json
import os
import re
from pathlib import Path
import subprocess
from unicodedata import normalize

PANEL = Path(__file__).with_name("data") / "arabic_contrasts.tsv"
DIGEST = "edcffa6b9a8ff06fb18ce2b4322e460241885646cd5c03064712a720bdc579de"
MODEL = "3414ccf4096f33f4ea9bc0c35de0274734c7c9c2e1d7bc9341bb28493582babd"
MANIFEST = "357540af897af5dd2a0f7fc84518cc875c4481e3e566c30ca0a5043a52290f71"
MODES = ("isolated", "base", "classical")
PARTS = {"NOUN": "noun", "VERB": "verb", "ADJ": "adj"}


def panel():
    data = PANEL.read_bytes()
    if sha256(data).hexdigest() != DIGEST:
        raise ValueError("Unexpected contrast panel")
    return list(csv.DictReader(data.decode().splitlines(), delimiter="\t"))


PROSE = PANEL.with_name("arabic_prose.tsv")
TRANSFER = PANEL.with_name("arabic_transfer.tsv")
TRANSFER_DIGEST = "794d38f2c595ca801c04512289b4d681a9e4bd50420e1af42ce287cc54710534"
PROSE_DIGEST = "2da6e6c719a85a51ad655936c4a48b9c1370734cc297bb93d6be5352e33d2042"


def sampled_clauses(text):
    """Select unique 9–14 word clauses in edition order at five fixed quantiles."""
    from collections import Counter
    text = re.sub(r"[ـً-ْٰ]", "", nfc(text))
    parts = [s.strip() for s in re.split(r"[.،:؛؟!\n]", text)]
    counts = Counter(parts)
    eligible = [s for s in parts if counts[s] == 1 and
                re.fullmatch(r"[ء-غف-ي]+( [ء-غف-ي]+){8,13}", s)]
    if len(eligible) < 5:
        raise ValueError("Too few unique clauses")
    return [eligible[len(eligible) * n // 10] for n in (1, 3, 5, 7, 9)]


def verify_sources(rows, directory):
    for work in {r["work"] for r in rows}:
        text = (directory / (work + ".txt")).read_text(encoding="utf-8")
        selected = sampled_clauses(text)
        expected = {int(r["clause"]): r["sentence"] for r in rows if r["work"] == work}
        if dict(enumerate(selected)) != expected:
            raise ValueError(f"Different prose selection for {work}")


def prose_panel(*, transfer=False):
    path, digest = (TRANSFER, TRANSFER_DIGEST) if transfer else (PROSE, PROSE_DIGEST)
    data = path.read_bytes()
    if sha256(data).hexdigest() != digest:
        raise ValueError("Unexpected prose panel")
    return expand_prose(csv.DictReader(data.decode().splitlines(), delimiter="\t"))


def expand_prose(clauses):
    rows = []
    seen = set()
    for clause in clauses:
        sentence = clause["sentence"]
        ref = (clause["work"], clause["clause"])
        if ref in seen or not clause["targets"].strip():
            raise ValueError(f"Duplicate or empty clause {ref}")
        seen.add(ref)
        words = sentence.split()
        last = -1
        for label in clause["targets"].split():
            match = re.fullmatch(r"([0-9]+)([NVA])([ء-غف-يٱ][ء-غف-يً-ْٱ]*)", label)
            if not match or not last < int(match[1]) < len(words):
                raise ValueError(f"Invalid target {label} at {ref}")
            last = int(match[1])
            rows.append(dict(work=ref[0], clause=ref[1], sentence=sentence, index=last,
                             word=words[last], lemma=match[3],
                             pos={"V": "VERB", "N": "NOUN", "A": "ADJ"}[match[2]]))
    return rows


def identity(row):
    # A clause may contain repeated occurrences of the same word.
    if "work" in row:
        return row["work"], row["clause"], int(row["index"])
    return row["sentence"]


def modes_for(diacritizer):
    return (*MODES, "vowels") if diacritizer else MODES


def predict(rows, helper, model, manifest, diacritizer=None):
    if diacritizer and sha256(diacritizer.read_bytes()).hexdigest() != (
        "58512cdcb82777174786fee001cf03a6c81e527369ae2a4328e32a01070f19fd"
    ):
        raise ValueError("Unexpected Ichkil digest")
    for path, digest in [(model, MODEL), (manifest, MANIFEST)]:
        if sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Unexpected digest for {path}")
    command = [helper.resolve(), "--language", "ar", "--threads", "1",
               "--model", model, "--manifest", manifest, "--sha256", MANIFEST]
    env = dict(os.environ, CRISPEMBED_AR_MORPH="1", CRISPEMBED_ARABIC_NLP="1",
               CRISPEMBED_DIACRITIZER="1")
    cache = {}
    for row in rows:
        for mode in modes_for(diacritizer):
            isolated = mode == "isolated"
            text = row["word"] if isolated else row["sentence"]
            args = ["--classical"] if mode in ("classical", "vowels") else []
            if mode == "vowels":
                args.extend(["--diacritizer", diacritizer])
            key = mode, text
            if key not in cache:
                raw = subprocess.check_output([*command, *args, text], env=env, timeout=90)
                cache[key] = aligned_tokens(json.loads(raw), text)
            yield identity(row), mode, cache[key][0 if isolated else int(row["index"])]


def aligned_tokens(doc, text):
    if doc["text"] != text or [t["text"] for t in doc["tokens"]] != text.split():
        raise ValueError(f"Unaligned helper output for {text}")
    return doc["tokens"]


def nfc(text):
    return normalize("NFC", text)


# Introduction and notes in the Hindawi edition of al-Jahiz. Keep these
# frozen targets in the volume total but separate them from the main text.
EDITORIAL = {("73505194", n) for n in ("0", "3", "4")}


def transfer_layers(audit, modes):
    def layer(row):
        return "editorial" if (row["work"], row["clause"]) in EDITORIAL else "main_text"

    return {name: summarize([r for r in audit if layer(r) == name], modes)
            for name in ("main_text", "editorial")}


def wasla_variant(left, right):
    """Diagnose only initial wasla vs bare alif with identical remaining marks."""
    left, right = nfc(left), nfc(right)
    return {left[:1], right[:1]} == {"ٱ", "ا"} and left[1:] == right[1:]


def prose_diagnostics(audit, modes):
    """Partition strict joint misses without changing any score."""
    diagnostics = {}
    for mode in modes:
        counts = dict(pos_only=0, wasla_only=0, lemma_only=0, both=0)
        for row in audit:
            result = row[mode]
            if result["joint"]:
                continue
            if result["lemma"]:
                key = "pos_only"
            elif not result["pos"]:
                key = "both"
            elif wasla_variant(result["output"][0], row["target"][0]):
                key = "wasla_only"
            else:
                key = "lemma_only"
            counts[key] += 1
        diagnostics[mode] = counts
    return diagnostics


def score(rows, predictions, modes=MODES):
    """Report document POS separately from the POS of the selected analysis."""
    expected = {(identity(r), m) for r in rows for m in modes}
    if not rows or len(expected) != len(rows) * len(modes):
        raise ValueError("Empty or duplicate panel")
    actual = {}
    for sentence, mode, token in predictions:
        key = sentence, mode
        if key not in expected or key in actual:
            raise ValueError(f"Unexpected or duplicate prediction {key}")
        actual[key] = token
    if actual.keys() != expected:
        raise ValueError("Incomplete predictions")
    audit = []
    groups = {}
    for row in rows:
        sentence, word = row["sentence"], row["word"]
        index = int(row["index"])
        words = sentence.split()
        if not 0 <= index < len(words) or words[index] != word:
            raise ValueError(f"Wrong target in {sentence}")
        label = nfc(row["lemma"]), row["pos"]
        groups.setdefault(word, set()).add(label)
        record = {"word": word, "sentence": sentence, "target": label}
        if "work" in row:
            record.update(work=row["work"], clause=row["clause"], index=index)
        for mode in modes:
            t = actual[identity(row), mode]
            prefix = "" if mode == "isolated" or index == 0 else " ".join(words[:index]) + " "
            start = len(prefix.encode())
            if (t["text"], t["start"], t["end"]) != (word, start, start + len(word.encode())):
                raise ValueError(f"Wrong token span in {sentence}")
            analyses, i = t["analyses"], t["selected"]
            if type(i) is not int or not -1 <= i < len(analyses):
                raise ValueError("Invalid selected index")
            chosen = analyses[i] if i >= 0 else {}
            lemma = nfc(chosen.get("lex", ""))
            if lemma != nfc(t["lemma"]):
                raise ValueError("Selected lemma does not match document")
            correct = lemma == label[0]
            category = PARTS[label[1]]
            pos = t["pos"] == label[1]
            record[mode] = dict(
                output=[lemma, t["pos"], chosen.get("pos", "")],
                lemma=correct, pos=pos, joint=correct and pos,
                selected_joint=correct and chosen.get("pos") == category,
                available=any(nfc(a.get("lex", "")) == label[0] and a.get("pos") == category
                              for a in analyses))
        audit.append(record)
    if "work" in rows[0]:
        report = summarize(audit, modes)
        report["works"] = {work: summarize([r for r in audit if r["work"] == work], modes)
                           for work in sorted({r["work"] for r in audit})}
        return report, audit
    if len(groups) * 2 != len(rows) or any(len(labels) != 2 for labels in groups.values()):
        raise ValueError("Each word needs exactly two contrasting labels")
    return summarize(audit, modes, groups), audit


def summarize(audit, modes, groups=None):
    report = {"tokens": len(audit)}
    if groups:
        report["pairs"] = len(groups)
    for mode in modes:
        counts = {field: sum(r[mode][field] for r in audit)
                  for field in ("lemma", "pos", "joint", "selected_joint", "available")}
        if groups:
            counts["both"] = sum(all(r[mode]["joint"] for r in audit if r["word"] == word)
                                 for word in groups)
        report[mode] = counts
    for before, after in zip(modes, modes[1:]):
        report[before + "_to_" + after] = {
            "gains": sum(not r[before]["joint"] and r[after]["joint"] for r in audit),
            "losses": sum(r[before]["joint"] and not r[after]["joint"] for r in audit),
        }
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("helper", "model", "manifest"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--diacritizer", type=Path)
    parser.add_argument("--audit", type=Path)
    panels = parser.add_mutually_exclusive_group()
    panels.add_argument("--transfer", action="store_true", help="Score three additional volumes")
    panels.add_argument("--prose", action="store_true", help="Score the fixed three-work panel")
    parser.add_argument("--source-dir", type=Path, help="Verify prose clauses against WORK.txt files")
    args = parser.parse_args()
    prose = args.prose or args.transfer
    rows = prose_panel(transfer=args.transfer) if prose else panel()
    if args.source_dir:
        if not prose:
            parser.error("--source-dir requires --prose or --transfer")
        verify_sources(rows, args.source_dir)
    report, audit = score(rows, predict(rows, args.helper, args.model, args.manifest, args.diacritizer),
                          modes_for(args.diacritizer))
    if prose:
        report["strict_misses"] = prose_diagnostics(audit, modes_for(args.diacritizer))
    if args.transfer:
        report["layers"] = transfer_layers(audit, modes_for(args.diacritizer))
    if args.audit:
        args.audit.write_text(json.dumps(audit, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))
