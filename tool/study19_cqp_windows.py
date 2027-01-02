"""Compare complete production contexts to actual CQP spans on pinned UD corpora.

CQP supplies the independently executed matches. Python derives sentence-bounded
windows from gold FORM and LEMMA, and independently calculates CrispFolio's
documented near() statistic. This is not a comparison to CQP's own association
scores. Candidate policies never delete tokens or recalculate the margins.
Only a compact aggregate receipt (not the historical token streams) is archived.
"""
import argparse
from collections import Counter
import hashlib
import json
import math
from pathlib import Path
import unicodedata

from study12_cqp import REVISION, VERSION, checked_cases
from study12_ud_baseline import blocks

PROTOCOL = "cqp-window-selection-v1"
DISTANCES = (1, 3, 5)
POLICIES = ("none", "preset", "adaptive", "combined")
# Frozen independently from the production output, not chosen from results.
PRESETS = {
    "la": "et in ad ab a de ex e per cum ut ac atque aut vel sed qui quae quod est esse sunt".split(),
    "grc": "ὁ ἡ τό τοῦ τῆς τῷ τῇ τόν τήν οἱ αἱ τά τῶν τοῖς ταῖς τούς τάς καί δέ τε μέν γάρ ἐν εἰς ἐκ ἐξ ἀπό πρός διά".split(),
}
IGNORED = set("'ʼʾʿ’‘᾽᾿\u00ad\u200b\u200c\u200d\u200e\u200f\u2060\ufeffـ־׀׃׆׳״")


def normalize(value, lang):
    """Independent canonical decomposition with the declared folding conventions."""
    chars = unicodedata.normalize("NFD", value.strip().lower())
    value = "".join(c for c in chars if unicodedata.category(c) not in ("Mn", "Me") and c not in IGNORED)
    if lang == "la":
        return value.translate(str.maketrans({"v": "u", "j": "i", "æ": "ae", "œ": "oe", "ſ": "s"}))
    if lang == "grc":
        return value.replace("ς", "σ")
    raise ValueError(f"Undeclared normalization language: {lang}")


def bounds(sentences):
    result = {}
    for i, sentence in enumerate(sentences):
        if sentence not in result:
            result[sentence] = [i, i + 1]
        else:
            if result[sentence][1] != i:
                raise ValueError("Noncontiguous sentence index")
            result[sentence][1] = i + 1
    return result


def line_key(ref, start, end, left, node, right):
    return ref, start, end, tuple(left), tuple(node), tuple(right)


def expected_windows(spans, forms, sentences, distance):
    limits = bounds(sentences)
    out = Counter()
    for (ref, start, end), multiplicity in spans.items():
        first, last = limits[sentences[start]]
        if not first <= start < end <= last:
            raise ValueError("Cross-sentence CQP match")
        out[line_key(ref, start, end, forms[max(first, start - distance):start],
                     forms[start:end], forms[end:min(last, end + distance)])] += multiplicity
    return out


def context_counts(spans, lemmas, sentences, distance):
    """Union overlapping windows, remove nodes, then all node lemma types."""
    limits = bounds(sentences)
    own, around = set(), set()
    for _, start, end in spans:
        first, last = limits[sentences[start]]
        if not first <= start < end <= last:
            raise ValueError("Cross-sentence CQP match")
        own.update(range(start, end))
        around.update(range(max(first, start - distance), min(last, end + distance)))
    node_terms = {lemmas[i] for i in own}
    return Counter(lemmas[i] for i in around - own if lemmas[i] and lemmas[i] not in node_terms)


def near_scores(here, whole, excluded):
    # This is the two term-frequency contribution statistic that near() uses;
    # do not confuse it with full 2x2 signed keyness.
    h, all_tokens = sum(here.values()), sum(whole.values())
    elsewhere = all_tokens - h
    rows = {}
    if h == 0 or elsewhere <= 0:
        return rows
    for term, count in here.items():
        if count < 2 or term in excluded:
            continue
        other = whole[term] - count
        expected = whole[term] / all_tokens * h
        if count <= expected:
            continue
        expected_other = whole[term] / all_tokens * elsewhere
        weight = 2 * (count * math.log(count / expected) +
                      (other * math.log(other / expected_other) if other else 0))
        if weight >= 6.6:
            rows[term] = count, expected, weight
    return rows


def df_policy(lemmas, sentences):
    groups = {}
    for lemma, sentence in zip(lemmas, sentences, strict=True):
        groups.setdefault(sentence, set()).add(lemma)
    df = Counter(term for terms in groups.values() for term in terms if term)
    return sorted(term for term, count in df.items() if 10 * count > len(groups))


def read_lemmas(path, corpus):
    raw = path.read_bytes()
    if hashlib.sha256(raw).hexdigest() != corpus["sample_sha256"]:
        raise ValueError("Frozen CoNLL-U sample digest differs")
    forms, lemmas, sentences, refs = [], [], [], []
    for _, ref, rows in blocks(raw.decode("utf-8")):
        refs.append(ref)
        for row in rows:
            forms.append(row[1])
            lemmas.append(normalize(row[2], corpus["language"]))
            sentences.append(len(refs) - 1)
    if (forms, sentences, refs) != (corpus["forms"], corpus["sentence_index"], corpus["refs"]):
        raise ValueError("Original sample and CQP input disagree")
    return lemmas


def compare(out):
    def read(name):
        return json.loads((out / name).read_text(encoding="utf-8"))

    inputs, cqp, folio = (read(name) for name in ("inputs.json", "cqp.json", "study19-folio.json"))
    if (cqp["revision"], cqp["version"]) != (REVISION, VERSION) or folio["protocol"] != PROTOCOL:
        raise ValueError("Unexpected protocol or unpinned reference")
    spans = checked_cases(cqp, inputs)
    observed = {c["language"]: c for c in folio["corpora"]}
    expected_languages = {c["language"] for c in inputs["corpora"]}
    if len(observed) != len(folio["corpora"]) or set(observed) != expected_languages:
        raise ValueError("Missing or repeated observation corpus")
    receipt = {"protocol": PROTOCOL, "reference": {"tool": "CWB/CQP via RcppCWB",
        "revision": REVISION, "version": VERSION}, "distances": list(DISTANCES),
        "scope": "exact CQP span-derived FORM windows and independent lemma near() scores; not CQP native association measures",
        "adaptive_rule": "strictly more than 10% of source sentences; full token margins; retain original positions",
        "corpora": [], "passed": True}
    for corpus in inputs["corpora"]:
        lang = corpus["language"]
        lemmas = read_lemmas(out / f"{lang}.conllu", corpus)
        sentences, forms = corpus["sentence_index"], corpus["forms"]
        whole = Counter(term for term in lemmas if term)
        obs = observed[lang]
        if (obs["sample_sha256"], obs["tokens"], obs["passages"]) != (
            corpus["sample_sha256"], len(forms), len(corpus["refs"])):
            raise ValueError("Production input differs")
        adaptive = df_policy(lemmas, sentences)
        policies = {"none": [], "preset": PRESETS[lang], "adaptive": adaptive,
                    "combined": PRESETS[lang] + adaptive}
        if set(obs["presets"]) != set(POLICIES):
            raise ValueError("Missing or extraneous candidate policies")
        for key in POLICIES:
            if Counter(obs["presets"][key]) != Counter(policies[key]):
                raise ValueError(f"Resolved exclusions differ: {lang}/{key}")
        cases = {(c["query"], c["distance"]): c for c in obs["cases"]}
        expected = {(q["id"], d) for q in inputs["queries"] for d in DISTANCES}
        if len(cases) != len(obs["cases"]) or set(cases) != expected:
            raise ValueError("Missing or repeated query/window observation")
        report = {k: corpus[k] for k in ("language", "treebank", "source", "licence",
                  "revision", "sample_sha256", "source_sha256")}
        report.update(tokens=len(forms), passages=len(corpus["refs"]), exact_policies=policies,
                      cases=[], compared_windows=0, compared_score_rows=0, passed=True)
        for (query, distance), case in sorted(cases.items()):
            cqp_matches = spans[lang, query]
            wanted = expected_windows(cqp_matches, forms, sentences, distance)
            actual = Counter(line_key(l["ref"], l["start"], l["end"], l["left"], l["node"], l["right"])
                             for l in case["lines"])
            kwic_ok = case["total_hits"] == sum(wanted.values()) and actual == wanted
            here = context_counts(cqp_matches, lemmas, sentences, distance)
            item = {"query": query, "distance": distance, "reference_windows": sum(wanted.values()),
                    "production_windows": sum(actual.values()),
                    "missing_windows": sum((wanted - actual).values()),
                    "extra_windows": sum((actual - wanted).values()),
                    "context_tokens": sum(here.values()), "kwic_passed": kwic_ok, "policies": []}
            report["compared_windows"] += sum(wanted.values())
            rows_by_policy = {p["policy"]: p["rows"] for p in case["policies"]}
            if set(rows_by_policy) != set(POLICIES) or len(case["policies"]) != len(POLICIES):
                raise ValueError("Missing or repeated policy result")
            for policy in POLICIES:
                excluded = {normalize(term, lang) for term in policies[policy]}
                expected_rows = near_scores(here, whole, excluded)
                rows = rows_by_policy[policy]
                actual_rows = {r["term"]: r for r in rows}
                missing = set(expected_rows) - set(actual_rows)
                extra = set(actual_rows) - set(expected_rows)
                bad = 0
                for term in set(expected_rows) & set(actual_rows):
                    n, e, w = expected_rows[term]
                    r = actual_rows[term]
                    if (type(r["count"]) is not int or r["count"] != n or
                        not math.isclose(r["expected"], e, rel_tol=1e-10, abs_tol=1e-10) or
                        not math.isclose(r["weight"], w, rel_tol=1e-10, abs_tol=1e-10)):
                        bad += 1
                score_ok = len(actual_rows) == len(rows) and not missing and not extra and not bad
                item["policies"].append({"policy": policy, "expected_rows": len(expected_rows),
                    "actual_rows": len(rows), "missing": len(missing), "extra": len(extra),
                    "wrong_values": bad, "duplicates": len(rows) - len(actual_rows), "passed": score_ok})
                report["compared_score_rows"] += len(expected_rows)
                report["passed"] = report["passed"] and score_ok
            report["passed"] = report["passed"] and kwic_ok
            report["cases"].append(item)
        receipt["corpora"].append(report)
        receipt["passed"] = receipt["passed"] and report["passed"]
        print(f"{lang}: {report['compared_windows']} KWIC windows, "
              f"{report['compared_score_rows']} score rows; passed={report['passed']}")
    (out / "study19-window-receipt.json").write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n",
                                                     encoding="utf-8")
    return receipt["passed"]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    raise SystemExit(0 if compare(parser.parse_args().out) else 1)
