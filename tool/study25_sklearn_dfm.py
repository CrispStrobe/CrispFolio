"""Independent sklearn 1.8 reference for the frozen STUDY-19 FORM panels.

The reference builds its own Unicode token streams, vocabulary, document
frequency and matrices from the input documents, never the Dart outputs.
Only aggregate errors/counts are archived, not source tokens or rows.
"""
import argparse
import hashlib
import json
from pathlib import Path
import unicodedata

PRESETS = {
    "grc": "ὁ ἡ τό τοῦ τῆς τῷ τῇ τόν τήν οἱ αἱ τά τῶν τοῖς ταῖς τούς τάς καί δέ τε μέν γάρ ἐν εἰς ἐκ ἐξ ἀπό πρός διά",
    "ar": "في من على إلى عن مع بين الذي التي",
    "de": "der die das den dem des ein eine einer eines und oder von zu mit in auf für ist sind",
    "en": "a an the and or of to in on at for by with from as is are be was were that which",
}
POLICIES = ("none", "preset", "adaptive", "combined")
PROTOCOL = "study19-multilingual-form-selection-v1"
REFERENCE = "study25-sklearn-dfm-v1"
IGNORED = "ʼʾʿ’‘᾽᾿ـ'\u00ad\u200b\u200c\u200d\u200e\u200f\u2060\ufeff"
ATOL = 1e-8


def require(condition, message):
    if not condition:
        raise ValueError(message)


def lexical(form):
    categories = [unicodedata.category(char) for char in form]
    return bool(form) and all(c[0] in "LM" for c in categories) and any(
        c.startswith("L") and char not in "ـʼʾʿ᾽᾿" for char, c in zip(form, categories, strict=True))


def normalize(form, language):
    word = "".join(c for c in unicodedata.normalize("NFD", form.lower())
                   if unicodedata.category(c) not in {"Mn", "Me"} and c not in IGNORED)
    if language == "grc":
        word = word.replace("ς", "σ")
    elif language == "ar":
        word = word.translate(str.maketrans("ٱىیکةەہھ", "اييكهههه"))
    elif language in {"de", "en"}:
        word = word.translate(str.maketrans("ſꝛ", "sr"))
        if language == "de":
            word = word.replace("ß", "ss")
    return word


def reference(corpus):
    import numpy as np
    from sklearn.feature_extraction.text import CountVectorizer, TfidfTransformer

    lang = corpus["language"]
    require(lang in PRESETS, "unknown frozen language")
    documents, ids = [], []
    for i, doc in enumerate(corpus["documents"]):
        require(all(isinstance(s, str) for s in doc["forms"]), "non-string FORM")
        flags = [lexical(form) for form in doc["forms"]]
        require(flags == doc["eligible"], f"{lang}: eligibility mismatch")
        words = [normalize(form, lang) for form, eligible in zip(doc["forms"], flags) if eligible]
        if words:
            require(all(words), f"{lang}: empty eligible normalized word")
            documents.append(words)
            ids.append(f"sentence-{i}")
    require(len(documents) >= 4, "insufficient documents")
    lengths = np.array([len(doc) for doc in documents], dtype=np.int64)
    require(len(documents) == corpus["eligible_documents"] and
            int(lengths.sum()) == corpus["lexical_tokens"], "frozen eligible counts changed")
    require(sum(len(d["forms"]) for d in corpus["documents"]) == corpus["raw_sample_tokens"],
            "frozen token count changed")

    # Callable analyzer supplies already-tokenized forms. No default pattern,
    # English stop list, stemming, or invisible normalization is applied.
    vectorizer = CountVectorizer(analyzer=lambda tokens: tokens, lowercase=False)
    sparse = vectorizer.fit_transform(documents)
    words = vectorizer.get_feature_names_out()
    full = sparse.toarray()
    require(np.array_equal(full.sum(axis=1), lengths), "vectorizer lost eligible tokens")
    df = np.count_nonzero(full, axis=0)
    weighted = TfidfTransformer(norm=None, use_idf=True, smooth_idf=True,
                                sublinear_tf=False).fit_transform(sparse).toarray()
    # CrispFolio uses length-normalized TF with full, pre-filter document
    # lengths; sklearn's normal L2 normalization is intentionally disabled.
    tfidf = weighted / lengths[:, None]
    preset = PRESETS[lang].split()
    excluded = {normalize(word, lang) for word in preset}
    out = {}
    for policy in POLICIES:
        use_preset = policy in {"preset", "combined"}
        adaptive = policy in {"adaptive", "combined"}
        indices = [i for i, word in enumerate(words) if
                   (not use_preset or word not in excluded) and
                   (not adaptive or 2 <= df[i] <= len(documents) // 2)]
        raw = full[:, indices]
        out[policy] = {"features": words[indices].tolist(), "doc_freq": df[indices].tolist(),
                       "ids": ids, "lengths": lengths.tolist(),
                       "min_docs": 2 if adaptive else 1,
                       "max_docs": len(documents) // 2 if adaptive else None,
                       "matrix_exclusions": preset if use_preset else [],
                       "raw": raw, "per10k": raw / lengths[:, None] * 10000,
                       "tfidf": tfidf[:, indices]}
    return out


def compare_corpus(corpus, observed):
    import numpy as np

    ref = reference(corpus)
    lang = corpus["language"]
    require(observed["language"] == lang and observed["sample_sha256"] == corpus["sample_sha256"],
            "observation corpus identity mismatch")
    require(observed["documents"] == ref["none"]["ids"] and
            observed["eligible_tokens"] == corpus["lexical_tokens"], "document identities or lengths differ")
    require([p["policy"] for p in observed["policies"]] == list(POLICIES), "changed policy universe")
    reports = {}
    for actual in observed["policies"]:
        policy = actual["policy"]
        wanted = ref[policy]
        features = actual["features"]
        require(len(features) == len(set(features)) and set(features) == set(wanted["features"]),
                f"{lang}/{policy}: vocabulary differs or duplicates")
        require(actual["min_docs"] == wanted["min_docs"] and actual["max_docs"] == wanted["max_docs"] and
                sorted(actual["matrix_exclusions"]) == sorted(wanted["matrix_exclusions"]),
                f"{lang}/{policy}: policy differs")
        lookup = {name: i for i, name in enumerate(wanted["features"])}
        order = [lookup[name] for name in features]
        require(actual["doc_freq"] == [wanted["doc_freq"][j] for j in order] and
                [d["id"] for d in actual["documents"]] == wanted["ids"] and
                [d["tokens"] for d in actual["documents"]] == wanted["lengths"],
                f"{lang}/{policy}: DF, row IDs or full denominators differ")
        errors = {}
        for weighting in ("raw", "per10k", "tfidf"):
            expected = wanted[weighting][:, order]
            got = np.asarray(actual["matrices"][weighting], dtype=np.float64)
            require(got.shape == expected.shape and np.isfinite(got).all(), "invalid matrix shape/value")
            error = float(np.max(np.abs(got - expected))) if got.size else 0.0
            require(error <= (0 if weighting == "raw" else ATOL),
                    f"{lang}/{policy}/{weighting}: max absolute error {error}")
            errors[weighting] = error
        reports[policy] = {"documents": len(wanted["ids"]), "features": len(features),
                           "cells_compared": 3 * len(wanted["ids"]) * len(features),
                           "max_abs_errors": errors, "passed": True}
    return {"sample_sha256": corpus["sample_sha256"], "revision": corpus.get("revision"),
            "source_sha256": corpus.get("source_sha256"), "licence": corpus.get("licence"),
            "policies": reports, "passed": True}


def compare(input_path, observed_path):
    import numpy
    import scipy
    import sklearn
    import joblib
    import threadpoolctl

    inp, obs = input_path.read_bytes(), observed_path.read_bytes()
    inputs, observations = json.loads(inp), json.loads(obs)
    require(inputs["protocol"] == observations["protocol"] == PROTOCOL, "unexpected input protocol")
    a, b = inputs["corpora"], observations["corpora"]
    require(len(a) == len(b) == len(PRESETS) and
            {c["language"] for c in a} == {c["language"] for c in b} == set(PRESETS),
            "missing or duplicated frozen corpus")
    versions = {"scikit-learn": sklearn.__version__, "numpy": numpy.__version__,
                "scipy": scipy.__version__, "joblib": joblib.__version__,
                "threadpoolctl": threadpoolctl.__version__}
    require(versions == {"scikit-learn": "1.8.0", "numpy": "2.3.5", "scipy": "1.17.0",
                         "joblib": "1.5.3", "threadpoolctl": "3.6.0"}, "reference environment differs")
    by_language = {c["language"]: c for c in b}
    report = {}
    for corpus in a:
        require(len(corpus["documents"]) == 64, "frozen subset changed")
        lang = corpus["language"]
        report[lang] = compare_corpus(corpus, by_language[lang])
    return {"protocol": REFERENCE, "reference_versions": versions,
            "input_sha256": hashlib.sha256(inp).hexdigest(),
            "observations_sha256": hashlib.sha256(obs).hexdigest(),
            "normalization": "independent Unicode NFD/lower/remove marks and documented language rules",
            "tfidf": "sklearn TfidfTransformer(norm=None, smooth_idf=True) / pre-filter token count",
            "absolute_tolerance": ATOL, "corpora": report, "passed": True}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("observations", type=Path)
    parser.add_argument("receipt", type=Path)
    args = parser.parse_args()
    result = compare(args.input, args.observations)
    args.receipt.write_text(json.dumps(result, indent=2, allow_nan=False) + "\n", encoding="utf-8")
    for lang, report in result["corpora"].items():
        print(lang, sum(p["cells_compared"] for p in report["policies"].values()), "matrix cells passed")


if __name__ == "__main__":
    main()
