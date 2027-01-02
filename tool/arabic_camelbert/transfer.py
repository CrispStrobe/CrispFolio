"""Paired live CrispNLP evaluation on previously unsampled collections."""
import argparse
import csv
import hashlib
import json
import os
import subprocess
import re
import unicodedata
from collections import Counter
from pathlib import Path
from zipfile import ZipFile

from prepare_references import MARKS, SOURCES, WORD
from reading import reading_key

SAMPLE = "c0135c1f95bdf77fa59a3a37a81b9718d64f035d88625348a68e3f6cc0202630"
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


def diagnostic_key(word, following=""):
    """Possible spelling/liaison variants only. Never used to award credit."""
    form = key(word).replace("ٰ", "")
    form = re.sub(r"^اِ(?=[^َُِ])", "ا", form)
    form = re.sub("واْ$", "وا", form)
    form = re.sub("(كُم|ه[ُِ]م)ْ$", r"\1", form)
    if following.startswith("ا"):
        if form in ("عَنِ", "لَقَدِ", "مِنَ"):
            form = form[:-1] + "ْ"
        form = re.sub("(كُم|ه[ُِ]م)ُ$", r"\1", form)
    return form


def inventory(gold, token, following):
    target = diagnostic_key(gold, following)
    if diagnostic_key(chosen(token), following) == target:
        return "variant-selected"
    if any(diagnostic_key(a["diac"], following) == target for a in token["analyses"]):
        return "variant-available"
    return "unresolved"


def prose(check=False):
    name, digest = (
        ("prose_check.tsv", "ed8e79a1b6edacff614e6a40af397c338b4d186cf7ebeb54addb14d8019238f9")
        if check else
        ("prose.tsv", "e0698c6ed388c198e6a91db0228511edd3e94b30b36d98d7f9bd8399cd942076")
    )
    data = Path(__file__).with_name(name).read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError("Prose references changed")
    for line in data.decode().splitlines():
        work, text = line.split("\t")
        yield "hindawi-" + work + ("/1" if check else "/0"), text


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
    if type(i) is int and i == -1:
        return ""
    if type(i) is not int or not 0 <= i < len(token["analyses"]):
        raise ValueError("Invalid selected index")
    return token["analyses"][i]["diac"]


def score(text, base, ranked):
    words = list(WORD.finditer(text))
    for i, (match, a, b) in enumerate(zip(words, base, ranked, strict=True)):
        gold = match.group()
        following = text[match.end():].lstrip()[:1]
        if a["analyses"] != b["analyses"]:
            raise ValueError("Candidate sets differ")
        native, classical = chosen(a), chosen(b)
        available = any(key(c["diac"]) == key(gold) for c in b["analyses"])
        before, after = key(native) == key(gold), key(classical) == key(gold)
        yield dict(token=i, gold=gold, base=native, ranked=classical,
                   rule=b.get("classical_rule", ""), available=available,
                   inventory="exact" if available else inventory(gold, b, following),
                   before=before, after=after, win=after and not before, loss=before and not after)


def audit(rows, output):
    writer = csv.writer(output, delimiter="\t", lineterminator="\n")
    writer.writerow(["ref", "token", "edition", "previous", "revised", "rule", "result"])
    for row in rows:
        result = ("gain" if row["win"] else "loss" if row["loss"] else "match" if row["after"]
                  else "ranking" if row["available"] else "coverage")
        writer.writerow([row[k] for k in ("ref", "token", "gold", "base", "ranked", "rule")] + [result])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("archive", "helper", "model", "manifest"):
        parser.add_argument(name, type=Path)
    samples = parser.add_mutually_exclusive_group()
    samples.add_argument("--include-prose", action="store_true")
    samples.add_argument("--prose-check-only", action="store_true")
    parser.add_argument("--collection", choices=COLLECTIONS)
    parser.add_argument("--details", type=Path)
    parser.add_argument("--audit", type=Path, help="Write token-level TSV for review")
    parser.add_argument("--previous", type=Path,
                        help="Use this older helper with --classical as the baseline")
    args = parser.parse_args()
    for path, digest in [(args.model, MODEL), (args.manifest, MANIFEST)]:
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            parser.error(f"Unexpected digest for {path}")
    command = [args.helper.resolve(), "--language", "ar", "--threads", "1",
               "--model", args.model, "--manifest", args.manifest, "--sha256", MANIFEST]
    details, totals = [], {}
    sample = list(quotes(args.archive))
    encoded = "\n".join(ref + " " + text for ref, text in sample).encode()
    if hashlib.sha256(encoded).hexdigest() != SAMPLE:
        parser.error("Reference texts or sample order changed")
    if args.collection and (args.include_prose or args.prose_check_only):
        parser.error("Prose options cannot filter by collection")
    if args.prose_check_only:
        sample = list(prose(check=True))
    elif args.include_prose:
        sample.extend(prose())
    baseline = command if not args.previous else [args.previous.resolve(), *command[1:], "--classical"]
    for ref, text in sample:
        group = ref.split("/")[0]
        if args.collection and group != args.collection:
            continue
        base = predict(baseline, text)
        ranked = predict([*command, "--classical"], text)
        counts = totals.setdefault(group, Counter())
        counts["quotes"] += 1
        for row in score(text, base, ranked):
            details.append(dict(ref=ref, **row))
            counts["tokens"] += 1
            counts.update({k: int(row[k]) for k in ("before", "after", "available", "win", "loss")})
            if not row["available"]:
                counts[row["inventory"]] += 1
            counts["rules"] += bool(row["rule"])
    if args.audit:
        with args.audit.open("x", encoding="utf-8", newline="") as output:
            audit(details, output)
    if args.details:
        with args.details.open("x", encoding="utf-8") as output:
            json.dump(details, output, ensure_ascii=False, indent=2)
            output.write("\n")
    print(json.dumps(totals, sort_keys=True, indent=2))


if __name__ == "__main__":
    main()
