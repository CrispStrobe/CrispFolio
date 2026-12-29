"""Verify PUD text and prepare a document-disjoint local retrieval diagnostic.

Only aggregate evidence and provenance belong in the repository. The local
output contains CC BY-SA 3.0 source text; it is not a reader edition.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re

LANGUAGES = {
    "ar": ("Arabic", "c606299bc9eb8baa6c61c8dd3efc9a0fbf73aa87",
           (2401101, "befc6dd18b5b8803644ae8208e2e5f52c0957a36437627c05110914ec42281a3"),
           (6022, "f7cf6304cd0f2e829558ec04dbcdfd3ce8c60a2b5df2b3d2dc42143e6f42fa9c")),
    "de": ("German", "d9c3dfb73758c7ee35f2a6184dee7a74acb7b714",
           (1718019, "ddb5869a9ea750fffcc1f8f4ce1fbddc4ab51d5c200443b7be066b984db43338"),
           (5904, "34f2708e3efb935e5cf37c74c82c0dda9c3a417ca3ead0ba612673a7de2a36d5")),
    "en": ("English", "a697bab43d4111073356de0df5802488bca3de7e",
           (1415384, "befc5e901b58732f2308b1aac5cdd804d938362ab31c9fe400c61c28e8e155d8"),
           (6986, "9558eb70a6565a40e2ecf06d0f38c9f6117de0f0f8bc5021805bdce51ee0d67f")),
}
LICENSE = (19556, "b278eb53fe50b8bb7fa0d90fb8536c35fdcaa80f9d63812cb51db539555d2a89")
ID = re.compile(r"[nw]0[1-5]\d{6}")
SEED = "crispfolio-pud-20261229-v1"


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def verified(path, spec):
    raw = path.read_bytes()
    if (len(raw), digest(raw)) != spec:
        raise ValueError(f"Unverified input: {path.name}")
    return raw.decode("utf-8")


def parse_pud(data):
    out = {}
    document = None
    for block in re.split(r"\n\s*\n", data.strip()):
        lines = block.splitlines()
        ids = [line.removeprefix("# sent_id = ") for line in lines if line.startswith("# sent_id = ")]
        texts = [line.removeprefix("# text = ") for line in lines if line.startswith("# text = ")]
        if len(ids) != 1 or len(texts) != 1 or not ID.fullmatch(ids[0]) or ids[0] in out:
            raise ValueError("Invalid/duplicate PUD segment ID or text")
        markers = [line.removeprefix("# newdoc id = ") for line in lines if line.startswith("# newdoc id = ")]
        if len(markers) > 1:
            raise ValueError("Multiple document markers")
        if markers:
            document = markers[0]
        if document != ids[0][:-3]:
            raise ValueError("Unverified document boundary")
        text = " ".join(texts[0].split())
        if not text or not any(line and not line.startswith("#") for line in lines):
            raise ValueError("Missing PUD segment text or tokens")
        out[ids[0]] = text
    return out


def key(kind, value):
    return digest(f"{SEED}:{kind}:{value}".encode())


def prepare(tables, per_genre_dev=30, per_genre_test=60):
    langs = sorted(tables)
    if len(langs) < 2:
        raise ValueError("Need parallel languages")
    ids = set(tables[langs[0]])
    if any(set(table) != ids for table in tables.values()):
        raise ValueError("PUD editions disagree on segment IDs")
    docs = {}
    for ref in sorted(ids):
        docs.setdefault(ref[:-3], []).append(ref)
    partitions = {"development": [], "test": []}
    candidates = {}
    for genre in "nw":
        genre_docs = sorted((doc for doc in docs if doc[0] == genre), key=lambda d: key("split", d))
        for i, doc in enumerate(genre_docs):
            candidates[doc] = "development" if i % 3 == 0 else "test"
    # Hold *all* occurrences of any exact repeated text across splits in any
    # language. Prevent a shared Arabic/English/German sentence leaking labels.
    duplicates = set()
    for lang in langs:
        seen = {}
        for ref in sorted(ids):
            seen.setdefault(tables[lang][ref], []).append(ref)
        for group in seen.values():
            if len({candidates[ref[:-3]] for ref in group}) > 1:
                duplicates.update(group)
    for split, n in (("development", per_genre_dev), ("test", per_genre_test)):
        for genre in "nw":
            eligible = [doc for doc in docs if doc[0] == genre and candidates[doc] == split
                        and any(ref not in duplicates for ref in docs[doc])]
            selected = sorted(eligible, key=lambda d: key("sample-document", d))[:n]
            if len(selected) != n:
                raise ValueError("Insufficient independent document groups")
            for doc in selected:
                ref = min((r for r in docs[doc] if r not in duplicates), key=lambda r: key("sample-row", r))
                partitions[split].append({"ref": ref, "texts": {lang: tables[lang][ref] for lang in langs}})
    return {
        "availableRows": len(ids), "availableDocumentGroups": len(docs),
        "partitionDocumentGroups": {split: sum(v == split for v in candidates.values()) for split in partitions},
        "heldCrossSplitDuplicates": sorted(duplicates),
        "sampleRule": "hash-ordered document IDs by genre, every third to development; one hash-selected row per sampled document",
        "seed": SEED, "licence": "CC-BY-SA-3.0", "tier": "B",
        **partitions,
    }



def prepare_validation(tables, per_genre_dev=30, per_genre_pilot=60, per_genre_validation=50):
    """Reuse the frozen development sample; never reuse an examined document.

    Keep validation inside the original non-development partition. Reject all
    normalized text repeats with either prior sample, in every language, and
    among newly sampled documents. No embedding scores enter sampling.
    """
    pilot = prepare(tables, per_genre_dev, per_genre_pilot)
    langs = sorted(tables)
    docs = {}
    for ref in sorted(tables[langs[0]]):
        docs.setdefault(ref[:-3], []).append(ref)
    prior = pilot["development"] + pilot["test"]
    prior_docs = {r["ref"][:-3] for r in prior}
    seen = {lang: {r["texts"][lang] for r in prior} for lang in langs}
    held = set(pilot["heldCrossSplitDuplicates"])
    selected = []
    eligible_counts = {}
    for genre in "nw":
        genre_docs = sorted((doc for doc in docs if doc[0] == genre),
                            key=lambda d: key("split", d))
        eligible = [doc for i, doc in enumerate(genre_docs)
                    if i % 3 != 0 and doc not in prior_docs]
        eligible_counts[genre] = len(eligible)
        for doc in sorted(eligible, key=lambda d: key("validation-document", d)):
            choices = [ref for ref in docs[doc] if ref not in held
                       and all(tables[lang][ref] not in seen[lang] for lang in langs)]
            if not choices:
                continue
            ref = min(choices, key=lambda r: key("validation-row", r))
            texts = {lang: tables[lang][ref] for lang in langs}
            selected.append({"ref": ref, "texts": texts})
            for lang in langs:
                seen[lang].add(texts[lang])
            if sum(r["ref"][0] == genre for r in selected) == per_genre_validation:
                break
        if sum(r["ref"][0] == genre for r in selected) != per_genre_validation:
            raise ValueError("Insufficient untouched document groups")
    return {
        **pilot, "test": selected,
        "pilotTestRefs": [r["ref"] for r in pilot["test"]],
        "remainingTestDocumentsByGenre": eligible_counts,
        "sampleRule": "original development sample; hash-ordered untouched original test documents by genre; one novel row per document",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--validation", action="store_true")
    args = parser.parse_args()
    tables, inputs = {}, []
    for lang, (name, revision, corpus, readme) in LANGUAGES.items():
        details = verified(args.directory / f"{lang}.README.md", readme)
        licence = verified(args.directory / f"{lang}.LICENSE.txt", LICENSE)
        if ("License: CC BY-SA 3.0" not in details or "Includes text: yes" not in details
                or "Parallel: pud" not in details or "https://creativecommons.org/licenses/by-sa/3.0/" not in licence):
            raise ValueError("Edition and text grant mismatch")
        tables[lang] = parse_pud(verified(args.directory / f"{lang}.conllu", corpus))
        if len(tables[lang]) != 1000:
            raise ValueError("Unexpected PUD census")
        inputs.append({"language": lang, "repository": f"https://github.com/UniversalDependencies/UD_{name}-PUD",
                       "revision": revision, "files": [
                           {"name": file, "bytes": n, "sha256": sha}
                           for file, (n, sha) in ((f"{lang}_pud-ud-test.conllu", corpus),
                                                   ("README.md", readme), ("LICENSE.txt", LICENSE))]})
    result = {"inputs": inputs, **(prepare_validation(tables) if args.validation else prepare(tables))}
    raw = json.dumps(result, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode()
    args.output.write_bytes(raw)
    audit = {k: v for k, v in result.items() if k not in ("development", "test")}
    audit.update(convertedBytes=len(raw), convertedSha256=digest(raw),
                 sampleRefs={split: [r["ref"] for r in result[split]] for split in ("development", "test")})
    print(json.dumps(audit, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
