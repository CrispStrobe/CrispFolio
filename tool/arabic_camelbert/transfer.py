"""Paired live CrispNLP evaluation on previously unsampled collections."""
import argparse
import hashlib
import json
import os
import subprocess
from collections import Counter
import re
import unicodedata
from pathlib import Path
from zipfile import ZipFile

from prepare_references import MARKS, SOURCES, WORD
from reading import reading_key

COLLECTIONS = ("muslim", "tirmidhi", "abudawud")


def quotes(path):
    if hashlib.sha256(path.read_bytes()).hexdigest() != SOURCES["malik"]["sha256"]:
        raise ValueError("Unexpected CTAN archive")
    seen = set()
    with ZipFile(path) as archive:
        for group in COLLECTIONS:
            rows = []
            for ch in (2, 3, 4, 5, 6):
                file = f"hadith/tex/{group}/hadithtext-{group}-ch{ch:02d}.def"
                for line in archive.read(file).decode().splitlines():
                    m = re.match(r"\\hadithdefcmd\{\w+\}\{(\d+)\}", line)
                    if not m:
                        continue
                    for n, text in enumerate(line.split('"')[1:-1:2]):
                        text = unicodedata.normalize("NFC", text.replace("ـ", "").replace("ٱ", "ا").replace("\u200f", ""))
                        text = " ".join(text.split())
                        words = WORD.findall(text)
                        if (8 <= len(words) <= 16 and all(MARKS.search(w) for w in words)
                                and not re.search(r"[^ ،.؟!]", WORD.sub("", text))):
                            key = f"{group}/{ch}/{m[1]}/{n}"
                            rows.append((hashlib.sha256(key.encode()).digest(), key, text))
            count = 0
            for _, key, text in sorted(rows):
                plain = tuple(MARKS.sub("", w) for w in WORD.findall(text))
                grams = set(zip(plain, plain[1:], plain[2:], plain[3:]))
                if seen & grams:
                    continue
                seen.update(grams)
                yield key, text
                count += 1
                if count == 12:
                    break
            if count != 12:
                raise ValueError(f"Too few distinct quotes for {group}")


MODEL = "3414ccf4096f33f4ea9bc0c35de0274734c7c9c2e1d7bc9341bb28493582babd"
MANIFEST = "357540af897af5dd2a0f7fc84518cc875c4481e3e566c30ca0a5043a52290f71"


def key(word):
    # CTAN often attaches the lam's marks to the following alif in لا.
    # Preserve the vowel and any shadda when undoing the ligature convention.
    return re.sub(r"لا(َ[ّ]?)", r"ل\1ا", reading_key(word))


def predict(command, text):
    plain = MARKS.sub("", text)
    raw = subprocess.check_output(
        [*command, plain], timeout=90,
        env=dict(os.environ, CRISPEMBED_AR_MORPH="1", CRISPEMBED_ARABIC_NLP="1"))
    doc = json.loads(raw)
    tokens = [t for t in doc["tokens"] if WORD.search(t["text"])]
    if doc["text"] != plain or [t["text"] for t in tokens] != WORD.findall(plain):
        raise ValueError(f"Unaligned helper output for {plain}")
    return tokens


def chosen(token):
    i = token["selected"]
    if i == -1:
        return ""
    if not 0 <= i < len(token["analyses"]):
        raise ValueError("Invalid selected index")
    return token["analyses"][i]["diac"]


def score(text, base, ranked):
    for i, (gold, a, b) in enumerate(zip(WORD.findall(text), base, ranked, strict=True)):
        if a["analyses"] != b["analyses"]:
            raise ValueError("Candidate sets differ")
        native, classical = chosen(a), chosen(b)
        available = any(key(c["diac"]) == key(gold) for c in b["analyses"])
        before, after = key(native) == key(gold), key(classical) == key(gold)
        yield dict(token=i, gold=gold, base=native, ranked=classical,
                   rule=b.get("classical_rule", ""), available=available,
                   before=before, after=after, win=after and not before, loss=before and not after)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("archive", "helper", "model", "manifest"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--collection", choices=COLLECTIONS)
    parser.add_argument("--details", type=Path)
    args = parser.parse_args()
    for path, digest in [(args.model, MODEL), (args.manifest, MANIFEST)]:
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            parser.error(f"Unexpected digest for {path}")
    command = [args.helper.resolve(), "--language", "ar", "--threads", "1",
               "--model", args.model, "--manifest", args.manifest, "--sha256", MANIFEST]
    details, totals = [], {}
    for ref, text in quotes(args.archive):
        group = ref.split("/")[0]
        if args.collection and group != args.collection:
            continue
        base = predict(command, text)
        ranked = predict([*command, "--classical"], text)
        counts = totals.setdefault(group, Counter())
        counts["quotes"] += 1
        for row in score(text, base, ranked):
            details.append(dict(ref=ref, **row))
            counts["tokens"] += 1
            counts.update({k: int(row[k]) for k in ("before", "after", "available", "win", "loss")})
            counts["rules"] += bool(row["rule"])
    if args.details:
        args.details.write_text(json.dumps(details, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(totals, sort_keys=True, indent=2))


if __name__ == "__main__":
    main()
