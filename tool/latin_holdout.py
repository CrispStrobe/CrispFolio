"""Screen the pinned Latin samples before running local diagnostics."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory
import unicodedata
import zipfile

from web_crispnlp import FILES

VUC = "9be91c7f2adb3e3d82ded5aaf4d2b6f3f410645f743ea26610c71f531a476606"
BOOKS = "GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH".split()
PIN = "6c3d7028a921bf4e1e38a0e0fda94976ed12bd30"
SOURCE = "https://github.com/annachiaraclementelli/6th-century-gold-standard-UD/tree/" + PIN


def checked(path, digest):
    if sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f"Unexpected input digest for {path}")
    return path


def normalize(text):
    folded = unicodedata.normalize("NFD", text.casefold())
    folded = folded.translate(str.maketrans({"æ": "ae", "œ": "oe", "v": "u", "j": "i"}))
    return "".join(c for c in folded if c.isalpha())


def sentences(lines):
    words = []
    for line in lines:
        if not line.strip():
            if words:
                yield tuple(words)
                words = []
        elif not line.startswith("#"):
            fields = line.rstrip("\r\n").split("\t")
            if len(fields) != 10:
                raise ValueError("Expected ten CoNLL-U columns")
            if fields[0].isdigit():
                word = normalize(fields[1])
                if word:
                    words.append(word)
    if words:
        yield tuple(words)


def verses(archive):
    with zipfile.ZipFile(checked(archive, VUC)) as source:
        for i, book in enumerate(BOOKS, 2):
            raw = source.read(f"{i:02}-{book}latVUC.usfm").decode()
            raw = re.sub(r"\\[fx] .*?\\[fx]\*", "", raw, flags=re.S)
            for verse in re.split(r"\\v \d+\s+", raw)[1:]:
                verse = re.sub(r"\\\w+\*?", " ", verse)
                yield tuple(filter(None, map(normalize, verse.split())))


def windows(words):
    return (words[i:i + 8] for i in range(len(words) - 7))


def overlaps(sample, references):
    spans = {span for s in sample for span in windows(s)}
    whole = set(sample)
    if not spans:
        raise ValueError("Insufficient sample")
    hits = set()
    for sentence in references:
        if sentence in whole:
            hits.add(sentence)
        hits.update(spans.intersection(windows(sentence)))
    return {s for s in sample if s in hits or hits.intersection(windows(s))}


def syntax(blocks, documents):
    if len(documents) != len(blocks):
        raise ValueError("Missing predictions")
    scores = dict(sentences=len(blocks), skipped=0, tokens=0, pos=0, uas=0, las=0)
    for block, doc in zip(blocks, documents):
        rows = [line.split("\t") for line in block.splitlines() if re.match(r"^\d+\t", line)]
        words = [row[1] for row in rows]
        if doc["text"] != " ".join(words):
            raise ValueError("Prediction text mismatch")
        if words != [t["text"] for t in doc["tokens"]]:
            scores["skipped"] += 1
            continue
        for i, (row, token) in enumerate(zip(rows, doc["tokens"])):
            if row[3] in ("PUNCT", "_") or row[6] == "_" or row[7] == "_":
                continue
            head = 0 if token["head"] == i else token["head"] + 1
            scores["tokens"] += 1
            scores["pos"] += token["pos"] == row[3]
            scores["uas"] += head == int(row[6])
            scores["las"] += head == int(row[6]) and token["dep"] == row[7]
    return scores


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("gold", "ud", "circse", "vulgate", "model", "circse218"):
        parser.add_argument(key, type=Path)
    args = parser.parse_args()
    for name, digest in FILES.items():
        checked(Path("build/crispnlp") / name, digest)
    files, references = [], []
    for line in Path(__file__).with_suffix(".sha256").read_text().splitlines():
        digest, name = line.split()
        if name.endswith(".done.conllu"):
            files.append(checked(args.gold / name, digest))
        else:
            path = args.circse if name == "circse.conllu" else args.ud / name
            references.append(checked(path, digest))
    digest = "51be34d895fcc372c04a44bba20fbec9463c76fc1e3297b0a7acd4262cbfe4b5"
    test = checked(args.circse218, digest).read_text(encoding="utf-8").strip().split("\n\n")
    groups = {path.name: path.read_text(encoding="utf-8").strip().split("\n\n")
              for path in files}
    for name, prefix in [("Oedipus", "Latin_SenecaYounger_Oedip_poetry-"),
                         ("Phoenissae", "SenPhoen-")]:
        groups[name] = [block for block in test if "# sent_id = " + prefix in block]
    sample = []
    for blocks in groups.values():
        current = [tuple(sentences(block.splitlines())) for block in blocks]
        if any(len(entry) != 1 for entry in current):
            raise ValueError("Expected one sentence per block")
        if not current:
            raise ValueError("Missing evaluation work")
        sample.extend(entry[0] for entry in current)
    excluded = set()
    for path in references:
        with path.open(encoding="utf-8") as source:
            excluded.update(overlaps(sample, sentences(source)))
    excluded.update(overlaps(sample, verses(args.vulgate)))
    with TemporaryDirectory() as tmp:
        records = []
        removed = {}
        plays = []
        for name, blocks in groups.items():
            kept = []
            for block in blocks:
                (sentence,) = sentences(block.splitlines())
                if sentence not in excluded:
                    kept.append(block)
            if not kept:
                raise ValueError(f"No eligible sentences for {name}")
            removed[name] = len(blocks) - len(kept)
            target = Path(tmp) / name
            target.write_bytes(("\n\n".join(kept) + "\n\n").encode())
            if not name.endswith(".conllu"):
                plays.append(target)
                continue
            out = subprocess.check_output(
                ["node", "tool/latin_predict.mjs", target, args.model], text=True)
            scores = syntax(kept, [json.loads(line) for line in out.splitlines()])
            records.append(dict(file=name, **scores))
        out = subprocess.check_output(["dart", "tool/latin_diagnostic.dart", *plays], text=True)
        morphology = []
        for line in out.splitlines():
            item = json.loads(line)
            morphology.append(dict(work=item["file"], sha256=item["sha256"],
                                   strict=item["scores"]["strict/all"],
                                   mapped=item["scores"]["mapped/all"]))
    print(json.dumps(dict(source=SOURCE, runtime=FILES, model=sha256(args.model.read_bytes()).hexdigest(),
                          sentences=len(sample), excluded=removed, syntax=records,
                          circse218=digest, morphology=morphology), indent=2))


if __name__ == "__main__":
    main()
