"""Pinned LASER Tatoeba references; local inference inputs, not redistributed."""
import argparse
import hashlib
import json
from pathlib import Path
import unicodedata
from collections import Counter

REVISION = "d7e2544234c1d2a7076280944bdc2637f98ef3c2"
SOURCE = "facebookresearch/LASER"
SEED = "crispfolio-tatoeba-independent-v1"
SPECS = {
    "README.md": (None, "5fbce42e75e8f2200dd36ed90279aa10a06ed6db2e34a7fef7f55e99c53af467"),
    "tatoeba.lat-eng.lat": (33861, "dc8bf14fe0dbe88b9e1d57f524c42750d2e57ff63197975848d3834d6277ac57"),
    "tatoeba.lat-eng.eng": (35993, "5d9982f67de2c230f98582dc86568478ff2a38757b0fdd7acb375fdda9945ca9"),
    "tatoeba.ara-eng.ara": (43582, "e67a0ae072b79cd9e8eb09f166c3bc0b23488d39f5720f2ee0a8350ae17b719f"),
    "tatoeba.ara-eng.eng": (29068, "3c11838c963f598a52dcf2f452b666353538257001db5c59c3a5f54a999b336b"),
}
SIZES = {"development": 48, "qualification": 96, "confirmation": 64, "encoder-qualification": 48}


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def norm(text):
    # Conservative duplicate check; punctuation/case and vocalization
    # variants share a key. Original reading strings are not modified.
    return " ".join("".join(c if c.isalnum() else " " if not unicodedata.category(c).startswith("M") else ""
                            for c in unicodedata.normalize("NFKD", text).casefold()).split())


def prepare(root):
    files = {}
    for name, (size, sha) in SPECS.items():
        raw = (root / name).read_bytes()
        if (size is not None and len(raw) != size) or digest(raw) != sha:
            raise ValueError(f"Unverified {name}")
        files[name] = raw.decode("utf8")
    pairs = {}
    for lang in ("lat", "ara"):
        a, b = [files[f"tatoeba.{lang}-eng.{l}"].splitlines() for l in (lang, "eng")]
        if len(a) != 1000 or len(b) != 1000 or any(not norm(s) for s in a+b):
            raise ValueError("Invalid Tatoeba census")
        pairs[lang] = list(zip(a, b))
    english = Counter(norm(b) for rows in pairs.values() for _, b in rows)
    out = {"source": SOURCE, "revision": REVISION, "licence": "CC-BY-2.0-FR",
           "seed": SEED, "snapshot": "2018-11-17", "pairs": {}}
    all_text = set()
    for lang, rows in pairs.items():
        counts = Counter(norm(a) for a, _ in rows)
        candidates = [i for i, (a, b) in enumerate(rows) if counts[norm(a)] == english[norm(b)] == 1]
        candidates.sort(key=lambda i: digest(f"{SEED}:{lang}:{i}".encode()))
        samples = {}
        position = 0
        for split, size in SIZES.items():
            samples[split] = []
            while len(samples[split]) < size:
                i = candidates[position]
                position += 1
                a, b = rows[i]
                if {norm(a), norm(b)} & all_text:
                    continue
                all_text.update((norm(a), norm(b)))
                samples[split].append({"id": i+1, "source": " ".join(a.split()), "target": " ".join(b.split())})
        out["pairs"][lang] = {"original": 1000, "eligibleUnique": len(candidates), **samples}
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("root", type=Path)
    p.add_argument("output", type=Path)
    args = p.parse_args()
    result = prepare(args.root)
    args.output.mkdir(parents=True, exist_ok=True)
    for split in SIZES:
        data = {k: v for k, v in result.items() if k != "pairs"}
        data.update(split=split, pairs={l: {"original": rows["original"], "eligibleUnique": rows["eligibleUnique"],
                                           "rows": rows[split]} for l, rows in result["pairs"].items()})
        raw = json.dumps(data, ensure_ascii=False, separators=(",", ":")).encode()
        (args.output / f"{split}.json").write_bytes(raw)
        print(split, digest(raw), {l: len(v["rows"]) for l, v in data["pairs"].items()})


if __name__ == "__main__":
    main()
