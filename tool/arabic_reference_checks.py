"""Offline developer comparisons. No automatic edits or model downloads."""
import argparse
import csv
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
from unicodedata import normalize

from build_arabic_forms import OUTPUT
from study12_ud_baseline import aligned_rows, blocks

CASES = Path(__file__).with_name("data") / "arabic_verb_checks.txt"
RUBY_SHA = "cc7793f845c08a7d5cdab8dc7bf999ec920fdbcebada5e5aeea376e363c83b19"
RUBY = """
require 'json'
require File.expand_path('lib/arabic_conjugator.rb')
JSON.parse(STDIN.read).each do |root, form|
  ['past','present'].each do |tense|
    unless BaseFactory::FORM_MAPPING.key?(form + tense)
      puts JSON.generate(nil)
      next
    end
    # Upstream mutates the form string with concat during initialization.
    puts JSON.generate(Verb.new(root1: root[0], root2: root[1], root3: root[2],
                                form: form.dup, tense: tense, pronoun: :he).conjugate)
  end
end
"""


def nfc(text):
    return normalize("NFC", text)


def consonants(text):
    """Keep written hamza, weak letters and gemination in unvocalized checks."""
    return re.sub(r"[ً-ِْ]", "", nfc(text))


def ruby_predictions(repo, cases):
    h = sha256()
    for path in sorted((repo / "lib").rglob("*.rb")):
        name = path.relative_to(repo).as_posix()
        h.update(name.encode() + b"\0" + sha256(path.read_bytes()).digest())
    if h.hexdigest() != RUBY_SHA:
        raise ValueError("Expected Arabic-Conjugator 862e6964 lib sources")
    run = subprocess.run(["ruby", "-e", RUBY], cwd=repo, check=True, timeout=30,
                         input=json.dumps([row[:2] for row in cases]), text=True,
                         stdout=subprocess.PIPE)
    return [json.loads(line) for line in run.stdout.splitlines()]


def verb_checks(forms, repo):
    if sha256(forms.read_bytes()).hexdigest() != OUTPUT["forms.tsv"][1]:
        raise ValueError("Expected the pinned ChainBank/CrispEmbed forms.tsv")
    cases = [line.split() for line in CASES.read_text(encoding="utf-8").splitlines()]
    predictions = ruby_predictions(repo, cases)
    if len(predictions) != len(cases) * 2:
        raise ValueError("Unexpected conjugator output length")
    predictions = iter(predictions)
    # Identify the intended reading by the pointed source headword, never by
    # the expected generated surface. Pool senses sharing a pointed lemma.
    candidates = {}
    changed = total = 0
    with forms.open(encoding="utf-8") as source:
        for row in csv.DictReader(source, delimiter="\t"):
            for col in ("past", "present", "imperative", "plural"):
                for form in filter(None, row[col].split("|")):
                    changed += form != nfc(form)
                    total += 1
            if row["past"] or row["present"]:
                key = nfc(re.sub(r"_\d+$", "", row["lemma"]).replace("ٱ", "ا"))
                candidates.setdefault(key, []).append(row)
    result = {"variants": total, "non_nfc": changed, "slots": 2 * len(cases)}
    for system in ("native", "ruby"):
        result[system] = {"correct": 0, "missing": [], "different": []}
    for root, number, past, present in cases:
        rows = candidates.get(nfc(past.removesuffix("َ")), [])
        for col, expected in (("past", past), ("present", present)):
            forms_seen = {nfc(f) for row in rows for f in row[col].split("|") if f}
            ruby = next(predictions)
            for system, target, observed in (
                ("native", nfc(expected), forms_seen),
                ("ruby", consonants(expected), {consonants(ruby)} if ruby else set()),
            ):
                if target in observed:
                    result[system]["correct"] += 1
                else:
                    key = "different" if observed else "missing"
                    result[system][key].append([root, number, col, expected, sorted(observed)])
    return result


def joint_scores(gold, predicted):
    """Token-aligned CoNLL-U. Missing predictions count as errors on scored words."""
    ids = set()
    for _, sid, rows in blocks(gold):
        if not sid or sid in ids or not rows:
            raise ValueError("Expected unique nonempty sentence IDs and tokens")
        ids.add(sid)
        position = 1
        for row in rows:
            if row[0] == str(position):
                position += 1
            elif not re.fullmatch(r"[1-9][0-9]*-[1-9][0-9]*|(?:0|[1-9][0-9]*)\.[1-9][0-9]*", row[0]):
                raise ValueError(f"Unexpected token ID at {sid}")
    scores = dict(words=0, lemma=0, upos=0, joint=0, unlabelled=0)
    for a, b in aligned_rows(gold, predicted):
        if not a[0].isdigit():  # Skip multiword ranges and empty nodes.
            continue
        if a[2] in ("", "_") or a[3] in ("", "_"):
            scores["unlabelled"] += 1
            continue
        lemma = nfc(a[2]) == nfc(b[2])
        pos = a[3] == b[3]
        scores["words"] += 1
        scores["lemma"] += lemma
        scores["upos"] += pos
        scores["joint"] += lemma and pos
    if not scores["words"]:
        raise ValueError("No jointly labelled words")
    return scores


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="mode", required=True)
    verbs = sub.add_parser("verbs")
    verbs.add_argument("forms", type=Path)
    verbs.add_argument("repo", type=Path)
    joint = sub.add_parser("joint")
    joint.add_argument("gold", type=Path)
    joint.add_argument("prediction", type=Path)
    args = parser.parse_args()
    if args.mode == "verbs":
        report = verb_checks(args.forms, args.repo)
    else:
        report = joint_scores(args.gold.read_text(encoding="utf-8"),
                              args.prediction.read_text(encoding="utf-8"))
    print(json.dumps(report, ensure_ascii=False))
