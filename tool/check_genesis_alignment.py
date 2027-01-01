"""Blind paragraph and sentence checks on three pinned eBible Genesis editions."""
import hashlib
import json
from pathlib import Path
import re
import sys
import zipfile

from align_pair import DenseEncoder, TerminologyIndex, align_packs

HASH = {
    "latVUC": "ae12bacfab45884bde5a5583a6da07d2403b85d5d5ae22277150e332003af907",
    "deu1912": "997fd53b2730a873d13f441730784bbac8d70d49ef4acf75d4c1cbefa613668b",
    "deuelo": "220fb1aa8b1ce2801999d0d16853d25978be63f7d417a9872d4738239238d3a4",
}


def chapter(folder, edition):
    path = folder / (edition + "_usfm.zip")
    if hashlib.sha256(path.read_bytes()).hexdigest() != HASH[edition]:
        raise ValueError(f"Unexpected {edition} revision")
    with zipfile.ZipFile(path) as archive:
        raw = archive.read(f"02-GEN{edition}.usfm").decode("utf8")
    first = raw.split(r"\c 2", 1)[0]
    verses = {}
    for number, line in re.findall(r"^\\v (\d+) (.+)$", first, re.M):
        line = re.sub(r"\\f .*?\\f\*", "", line)
        line = re.sub(r"\\w ([^|]+)\|.*?\\w\*", r"\1", line)
        line = re.sub(r"\\[a-z]+\*?", "", line)
        verses[int(number)] = line.split()
    if set(verses) != set(range(1, 32)) or not all(verses.values()):
        raise ValueError("Incomplete Genesis 1")
    return verses


def make_pack(edition, verses, altered=False):
    passages, gold = [], {}
    for i, words in verses.items():
        if altered and i in (3, 17):
            continue
        if altered and i in (9, 24):
            p = passages[-1]
        else:
            p = dict(ref=str(len(passages) + 1), tokens=[], after=[])
            passages.append(p)
            gold[p["ref"]] = []
        p["tokens"].extend(words)
        p["after"].extend([" "] * len(words))
        gold[p["ref"]].extend([i] * len(words))
    info = dict(id=edition, language="la" if edition == "latVUC" else "de",
                revision=HASH[edition], tokenCount=sum(map(len, gold.values())))
    return dict(info=info, passages=passages), gold


def score(doc, source, target, level):
    # Verse IDs are used only after alignment. A sentence can cover multiple
    # verses, so this measures verse consistency, not exact clause boundaries.
    def ids(spans, gold):
        return {v for s in spans for v in gold[s["ref"]][s.get("startToken", 0):s.get("endToken")]}
    links = set()
    for u in doc["units"]:
        if u["granularity"] == level:
            a = ids(u["source"], source)
            b = ids(u["target"], target)
            links.update((i, j) for i in a for j in b)
    expected = {(i, i) for vs in target.values() for i in vs}
    return dict(correct=len(links & expected), extra=len(links - expected),
                missing=len(expected - links))


def run(folder):
    src, left = make_pack("latVUC", chapter(folder, "latVUC"))
    results = {}
    for edition in ("deu1912", "deuelo"):
        for altered in (False, True):
            tgt, right = make_pack(edition, chapter(folder, edition), altered)
            doc, _ = align_packs(src, tgt, TerminologyIndex(None), DenseEncoder("none"))
            key = edition + ("-altered" if altered else "")
            results[key] = {level: score(doc, left, right, level)
                            for level in ("paragraph", "sentence")}
    return results


if __name__ == "__main__":
    print(json.dumps(run(Path(sys.argv[1])), indent=2))
