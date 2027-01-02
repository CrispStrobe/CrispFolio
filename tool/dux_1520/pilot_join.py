#!/usr/bin/env python3
"""Prioritize proposed Dux joins using word attestations outside the held-out pages."""

import argparse
from collections import Counter
from hashlib import sha256
import json
import re
import unicodedata
from pathlib import Path

from pilot import read, write

WORD = re.compile(r"[^\W\d_]+(?:[\u0300-\u036f]+[^\W\d_]*)*")
SPELLING = str.maketrans({"æ": "ae", "œ": "oe", "j": "i", "v": "u"})
DIVISION = "¬⸗-"
MIN_PAGES = 2


def word_key(text):
    nfd = unicodedata.normalize("NFD", text)
    if any(unicodedata.combining(ch) for ch in nfd):
        return ""
    folded = nfd.casefold().translate(SPELLING)
    return folded if folded.isascii() and folded.isalpha() else ""


def attestations(root, excluded):
    counts = Counter()
    count_pages = 0
    fingerprint = sha256()
    for path in sorted(root.glob("*.json")):
        data = path.read_bytes()
        page = json.loads(data)
        if page["scan"] in excluded:
            continue
        fingerprint.update(sha256(data).digest())
        count_pages += 1
        distinct = set()
        for row in page["lines"]:
            if row["region"] == "body":
                # Interior words avoid most physical line-edge fragments.
                distinct.update(
                    word_key(m[0]) for m in list(WORD.finditer(row["prediction"]))[1:-1]
                )
        counts.update(word for word in distinct if word)
    if not count_pages:
        raise ValueError("No out-of-panel source pages for lexical attestations")
    return counts, count_pages, fingerprint.hexdigest()


def join_priority(left, right, counts):
    left = left.rstrip()
    if left and left[-1] in DIVISION:
        return {"priority": True, "reason": "explicit-ocr-division"}
    after = WORD.match(right.lstrip())
    before = list(WORD.finditer(left))
    if not before or after is None or before[-1].end() != len(left):
        return {"priority": False, "reason": "unusable-fragments"}
    a, b = word_key(before[-1][0]), word_key(after[0])
    if not a or not b:
        return {"priority": False, "reason": "abbreviated-fragments"}
    left_pages, right_pages, joined_pages = counts[a], counts[b], counts[a + b]
    prioritize = joined_pages >= MIN_PAGES and min(left_pages, right_pages) < MIN_PAGES
    reason = (
        "attested-joined-form"
        if prioritize
        else "both-fragments-attested"
        if min(left_pages, right_pages) >= MIN_PAGES
        else "weak-joined-attestation"
    )
    return {
        "priority": prioritize,
        "reason": reason,
        "joined": a + b,
        "leftPages": left_pages,
        "rightPages": right_pages,
        "joinedPages": joined_pages,
    }


def measure(rows):
    scores = {name: Counter() for name in ("v2", "canine", "v2PlusPriority")}
    for truth, baseline, canine, priority in rows:
        for name, result in [
            ("v2", baseline),
            ("canine", canine),
            ("v2PlusPriority", baseline or (canine and priority)),
        ]:
            scores[name][
                "tp"
                if truth and result
                else "fn"
                if truth
                else "fp"
                if result
                else "tn"
            ] += 1
    return {
        name: {key: counts[key] for key in ("tp", "fp", "fn", "tn")}
        for name, counts in scores.items()
    }


def development_scores(panel, results, counts):
    baseline = {
        row["id"]: row["join"] for row in results["existing_crispfolio_v2"]["rows"]
    }
    canine = {row["id"]: row["join"] for row in results["predictions"]["boundaries"]}
    return measure(
        (
            row["join"],
            baseline[row["id"]],
            canine[row["id"]],
            join_priority(row["left"], row["right"], counts)["priority"],
        )
        for row in panel["boundaries"]
    )


def agreed_labels(reviews):
    def labeled(review):
        return {
            row["id"]: row["joinNext"]
            for row in review["lines"]
            if not row.get("unclear") and type(row.get("joinNext")) is bool
        }

    first, second = map(labeled, reviews)
    return {key: value for key, value in first.items() if second.get(key) is value}


def prioritize(document, readouts, labels, counts):
    rows = {row["id"]: row for row in readouts["boundaries"]}
    evaluated, priorities, changes = [], Counter(), []
    for group in document["pages"]:
        for line in group["lines"]:
            identifier = line["id"]
            if identifier not in rows:
                continue
            row = rows[identifier]
            evidence = join_priority(row["left"], row["right"], counts)
            if identifier in labels:
                evaluated.append(
                    (
                        labels[identifier],
                        line["joinsNext"],
                        line["canineJoin"],
                        evidence["priority"],
                    )
                )
            for change in line["changes"]:
                if change["kind"] == "join" and change["after"] == "join":
                    change["joinEvidence"] = evidence
                    priorities[evidence["reason"]] += 1
                    changes.append(
                        {
                            "id": identifier,
                            "sourceRef": line["sourceRef"],
                            "evidence": evidence,
                        }
                    )
    if len(evaluated) != len(labels):
        raise ValueError("Agreed boundary labels do not match the stored model inputs")
    return measure(evaluated), dict(priorities), changes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for field in (
        "panel",
        "native_panel",
        "split",
        "corpus",
        "dev_panel",
        "dev_results",
        "output",
        "receipt",
    ):
        parser.add_argument(field, type=Path)
    parser.add_argument("--review", type=Path, action="append", required=True)
    args = parser.parse_args()
    if len(args.review) != 2:
        parser.error("Supply two independently registered reviews")
    document, split = read(args.panel), read(args.split)
    if document["splitSha256"] != sha256(args.split.read_bytes()).hexdigest():
        raise ValueError("Split differs from the frozen source panel")
    excluded = {page["witnesses"]["bamberg"]["scan"] for page in split["pages"]}
    excluded.update(split["exclusionsByBambergScan"]["previous_passages"])
    counts, pages, digest = attestations(args.corpus, excluded)
    dev = development_scores(read(args.dev_panel), read(args.dev_results), counts)
    labels = agreed_labels([read(p) for p in args.review])
    scores, priorities, changes = prioritize(
        document, read(args.native_panel), labels, counts
    )
    write(args.output, document)
    write(
        args.receipt,
        {
            "corpusPages": pages,
            "corpusSha256": digest,
            "excludedBambergScans": sorted(excluded),
            "minimumAttestingPages": MIN_PAGES,
            "developmentScores": dev,
            "heldoutScores": scores,
            "reviewReasons": priorities,
            "proposals": changes,
        },
    )
    print({"development": dev, "heldout": scores, "reviewReasons": priorities})


if __name__ == "__main__":
    main()
