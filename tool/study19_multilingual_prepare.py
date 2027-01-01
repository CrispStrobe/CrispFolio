"""Materialize immutable licensed UD FORM inputs; raw text stays in CI scratch."""
import argparse
import hashlib
import json
from pathlib import Path
import unicodedata

from study12_ud_baseline import blocks, download, exclusion

MANIFEST = Path(__file__).resolve().parents[1] / "docs/research/study19-multilingual.json"


def lexical_form(word):
    categories = [unicodedata.category(c)[0] for c in word]
    return (all(c in "LM" for c in categories) and
            any(cat == "L" and ch not in "ـʼʾʿ᾽᾿" for ch, cat in zip(word, categories, strict=True)))


def freeze(raw, spec):
    if (len(raw) != spec["source_bytes"] or
            hashlib.sha256(raw).hexdigest() != spec["source_sha256"]):
        raise ValueError(f"{spec['language']}: source bytes differ")
    eligible = [(b, ref, rows) for b, ref, rows in blocks(raw.decode("utf-8"))
                if not exclusion(ref, rows)]
    chosen = eligible[:64]
    if len(eligible) != spec["eligible_sentences"] or len(chosen) != 64:
        raise ValueError("Eligible corpus differs from frozen selection")
    sample = ("\n\n".join(b for b, _, _ in chosen) + "\n\n").encode("utf-8")
    if hashlib.sha256(sample).hexdigest() != spec["sample_sha256"]:
        raise ValueError("Sample digest differs")
    docs = []
    for _, ref, rows in chosen:
        forms = [r[1] for r in rows]
        docs.append({"ref": ref, "forms": forms, "eligible": [lexical_form(w) for w in forms]})
    if (sum(len(d["forms"]) for d in docs) != spec["raw_sample_tokens"] or
            sum(sum(d["eligible"]) for d in docs) != spec["lexical_tokens"] or
            sum(any(d["eligible"]) for d in docs) != spec["eligible_documents"] or
            len({d["ref"] for d in docs}) != len(docs)):
        raise ValueError("Frozen token count / IDs differ")
    return docs


def prepare(out, cache):
    spec = json.loads(MANIFEST.read_text(encoding="utf-8"))
    corpora = []
    for dataset in spec["datasets"]:
        lang = dataset["language"]
        url = f'https://raw.githubusercontent.com/{dataset["repository"]}/{dataset["revision"]}/{dataset["path"]}'
        local = cache / f"{lang}-release.conllu"
        download(url, local, sha256=dataset["source_sha256"], size=dataset["source_bytes"])
        docs = freeze(local.read_bytes(), dataset)
        corpora.append(dataset | {"source": url, "documents": docs})
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps({"protocol": spec["protocol"], "selection": spec["selection"],
                               "corpora": corpora}, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--cache", type=Path, required=True)
    args = parser.parse_args()
    prepare(args.out, args.cache)
