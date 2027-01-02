"""Measure contextual lemma and POS selection on paired Arabic homographs."""
import argparse
import csv
from hashlib import sha256
import json
import os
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
    for row in rows:
        for mode in modes_for(diacritizer):
            isolated = mode == "isolated"
            text = row["word"] if isolated else row["sentence"]
            args = ["--classical"] if mode in ("classical", "vowels") else []
            if mode == "vowels":
                args.extend(["--diacritizer", diacritizer])
            doc = json.loads(subprocess.check_output([*command, *args, text], env=env, timeout=90))
            if doc["text"] != text or [t["text"] for t in doc["tokens"]] != text.split():
                raise ValueError(f"Unaligned helper output for {text}")
            yield row["sentence"], mode, doc["tokens"][0 if isolated else int(row["index"])]


def nfc(text):
    return normalize("NFC", text)


def score(rows, predictions, modes=MODES):
    """Report document POS separately from the POS of the selected analysis."""
    expected = {(r["sentence"], m) for r in rows for m in modes}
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
        for mode in modes:
            t = actual[sentence, mode]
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
    if len(groups) * 2 != len(rows) or any(len(labels) != 2 for labels in groups.values()):
        raise ValueError("Each word needs exactly two contrasting labels")
    report = {"tokens": len(rows), "pairs": len(groups)}
    for mode in modes:
        counts = {field: sum(r[mode][field] for r in audit)
                  for field in ("lemma", "pos", "joint", "selected_joint", "available")}
        counts["both"] = sum(all(r[mode]["joint"] for r in audit if r["word"] == word)
                             for word in groups)
        report[mode] = counts
    for before, after in zip(modes, modes[1:]):
        report[before + "_to_" + after] = {
            "gains": sum(not r[before]["joint"] and r[after]["joint"] for r in audit),
            "losses": sum(r[before]["joint"] and not r[after]["joint"] for r in audit),
        }
    return report, audit


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("helper", "model", "manifest"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--diacritizer", type=Path)
    parser.add_argument("--audit", type=Path)
    args = parser.parse_args()
    rows = panel()
    report, audit = score(rows, predict(rows, args.helper, args.model, args.manifest, args.diacritizer),
                          modes_for(args.diacritizer))
    if args.audit:
        args.audit.write_text(json.dumps(audit, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))
