"""Freeze gold UD tokens for a real CWB/CQP vs CrispFolio query parity pilot."""
import argparse
import hashlib
from collections import Counter
import json
from pathlib import Path

from study12_ud_baseline import MANIFEST, blocks, download, exclusion, freeze_sample

REVISION = "482694a85bd7fc882880bf36c6218b6f0257e651"
VERSION = "0.6.11"
FULL_PINS = {
    "la": (803, 17112, "c9727c9482333f23a00be8063a3529cbdda29bb40e95503d10e092418e397c47"),
    "grc": (405, 10187, "e7853c9c45a00192ca003e1d7277512480ab43c3fe372b8a8306161f09f0f2f7"),
}
# A CoNLL-U sentence is one CrispFolio passage and one CWB <s> region.
# CQP regexes match an entire attribute; CrispFolio /regex/ searches inside it.
QUERIES = [
    ("verbs", '[pos="VERB"]', '[pos="VERB"]'),
    ("punctuation", '[pos="PUNCT"]', '[pos="PUNCT"]'),
    ("past_verbs", '[pos="VERB" & morph=/Tense=Past/]',
     '[pos="VERB" & morph=".*Tense=Past.*"]'),
    ("adj_noun", '[pos="ADJ"] [pos="NOUN"] within p',
     '[pos="ADJ"] [pos="NOUN"] within s'),
    ("adp_noun", '[pos="ADP"] [pos="NOUN"] within p',
     '[pos="ADP"] [pos="NOUN"] within s'),
    ("punct_det", '[pos="PUNCT"] [pos="DET"] within p',
     '[pos="PUNCT"] [pos="DET"] within s'),
    ("zero", '[pos="NONEXISTENT"]', '[pos="NONEXISTENT"]'),
]


EXTENDED_QUERIES = [
    ("verb_or_aux", '[pos="VERB" | pos="AUX"]', '[pos="VERB|AUX"]'),
    ("adp_modifier_noun", '[pos="ADP"] [pos=/^(DET|ADJ)$/] [pos="NOUN"] within p',
     '[pos="ADP"] [pos="DET|ADJ"] [pos="NOUN"] within s'),
    ("noun_nom_or_acc", '[pos="NOUN" & morph=/Case=(Nom|Acc)/]',
     '[pos="NOUN" & morph=".*Case=(Nom|Acc).*"]'),
    ("adj_noun_case_agree",
     'a:[pos="ADJ" & morph=/Case=/] b:[pos="NOUN" & morph=/Case=/] :: a.Case == b.Case within p',
     'a:[pos="ADJ" & udcase!="__NONE__"] [pos="NOUN" & udcase=a.udcase] within s'),
]


def full_sample(source, spec):
    # First reproduce and verify the original small sample and release audit.
    freeze_sample(source, spec)
    eligible = [(block, ref, len(rows)) for block, ref, rows in blocks(source.decode("utf-8"))
                if not exclusion(ref, rows)]
    sample = ("\n\n".join(x[0] for x in eligible) + "\n\n").encode("utf-8")
    actual = (len(eligible), sum(x[2] for x in eligible), hashlib.sha256(sample).hexdigest())
    if actual != FULL_PINS[spec["language"]]:
        raise ValueError(f"Full eligible sample differs from pin: {actual}")
    return sample


def write_json(path, obj):
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def prepare(out, cache, full=False):
    out.mkdir(parents=True, exist_ok=True)
    spec = json.loads(MANIFEST.read_text(encoding="utf-8"))
    corpora = []
    for ds in spec["datasets"]:
        lang = ds["language"]
        if lang not in ("la", "grc"):
            continue
        url = f'https://raw.githubusercontent.com/{ds["repository"]}/{ds["revision"]}/{ds["path"]}'
        source = cache / f"{lang}-release.conllu"
        download(url, source, sha256=ds["source_sha256"], size=ds["source_bytes"])
        sample = (full_sample if full else freeze_sample)(source.read_bytes(), ds)
        (out / f"{lang}.conllu").write_bytes(sample)
        vrt = out / f"{lang}-vrt"
        vrt.mkdir(exist_ok=True)
        forms, pos, morph, cases, refs, sentence_index, vertical = [], [], [], [], [], [], []
        for _, ref, rows in blocks(sample.decode("utf-8")):
            refs.append(ref)
            vertical.append("<s>")
            for row in rows:
                case = next((f[5:] for f in row[5].split('|') if f.startswith('Case=')), '__NONE__')
                fields = [row[1], row[3], row[5], case]
                # The frozen input has no XML metacharacters in these values.
                # Fail rather than applying a silent CWB-specific normalization.
                if any(not v or any(c in v for c in "<>&\t\n\r") for v in fields):
                    raise ValueError(f"VRT cannot losslessly represent token in {ref}")
                forms.append(fields[0])
                pos.append(fields[1])
                morph.append(fields[2])
                cases.append(fields[3])
                sentence_index.append(len(refs) - 1)
                vertical.append("\t".join(fields))
            vertical.append("</s>")
        (vrt / "tokens.vrt").write_text("\n".join(vertical) + "\n", encoding="utf-8")
        corpora.append({
            "language": lang, "corpus": "STUDY12" + lang.upper(), "treebank": ds["treebank"],
            "source": url, "licence": ds["licence"], "revision": ds["revision"],
            "sample_sha256": hashlib.sha256(sample).hexdigest(), "source_sha256": ds["source_sha256"],
            "refs": refs, "sentence_index": sentence_index,
            "forms": forms, "pos": pos, "morph": morph, "udcase": cases,
        })
    if {c["language"] for c in corpora} != {"la", "grc"}:
        raise ValueError("Both pinned historical samples are required")
    write_json(out / "inputs.json", {
        "schema_version": 1, "rcppcwb_revision": REVISION, "rcppcwb_version": VERSION,
        "corpora": corpora,
        "queries": [{"id": k, "folio": f, "cqp": c}
                    for k, f, c in QUERIES + (EXTENDED_QUERIES if full else [])],
    })


def checked_cases(payload, inputs):
    corpora = {c["language"]: c for c in inputs["corpora"]}
    expected = {(c, q["id"]) for c in corpora for q in inputs["queries"]}
    actual = {}
    for case in payload["cases"]:
        key = case["language"], case["id"]
        if key not in expected or key in actual:
            raise ValueError(f"Unexpected or duplicate result: {key}")
        corpus = corpora[key[0]]
        n = len(corpus["forms"])
        spans = []
        for span in case["spans"]:
            start, end = span["start"], span["end"]
            if type(start) is not int or type(end) is not int or not 0 <= start < end <= n:
                raise ValueError(f"Invalid span in {key}: {span}")
            sentence = corpus["sentence_index"][start]
            if corpus["sentence_index"][end - 1] != sentence:
                raise ValueError(f"Cross-boundary result in {key}: {span}")
            ref = corpus["refs"][sentence]
            if span["ref"] != ref:
                raise ValueError(f"Misaligned passage in {key}: {span}")
            spans.append((ref, start, end))
        actual[key] = Counter(spans)
    if set(actual) != expected:
        raise ValueError(f"Missing result cases: {sorted(expected - set(actual))}")
    return actual


def compare(out):
    def read(name):
        return json.loads((out / name).read_text(encoding="utf-8"))
    inputs, folio, cqp = (read(name) for name in ("inputs.json", "folio.json", "cqp.json"))
    if cqp["version"] != VERSION or cqp["revision"] != REVISION:
        raise ValueError("External CQP reference version is not pinned")
    left, right = checked_cases(folio, inputs), checked_cases(cqp, inputs)
    results = []
    for (lang, case), f in sorted(left.items()):
        c = right[lang, case]
        # Check both multiplicity and position, not merely counts.
        results.append({
            "language": lang, "id": case, "folio_count": sum(f.values()),
            "cqp_count": sum(c.values()), "passed": f == c,
            "missing": list((c - f).elements()), "extra": list((f - c).elements()),
        })
    report = {
        "protocol": "pinned-historical-gold-query-parity",
        "scope": "Query evaluation on identical pretokenized gold input; not tagger accuracy",
        "reference": {"tool": "CWB/CQP via RcppCWB", "version": VERSION, "revision": REVISION},
        "corpora": [
            {k: c[k] for k in ("language", "treebank", "source", "licence", "revision",
                               "sample_sha256", "source_sha256")}
            | {"tokens": len(c["forms"]), "passages": len(c["refs"])}
            for c in inputs["corpora"]
        ],
        "queries": inputs["queries"],
        "cases": results, "passed": all(c["passed"] for c in results),
    }
    write_json(out / "receipt.json", report)
    print(f'{sum(c["passed"] for c in results)}/{len(results)} exact-span cases passed')
    return report["passed"]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("prepare", "compare"))
    parser.add_argument("out", type=Path)
    parser.add_argument("--cache", type=Path)
    parser.add_argument("--full", action="store_true", help="All eligible release sentences and extended queries")
    args = parser.parse_args()
    if args.command == "prepare":
        prepare(args.out, args.cache or args.out / "cache", full=args.full)
    else:
        raise SystemExit(0 if compare(args.out) else 1)
