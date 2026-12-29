"""Reproduce the sparse Chabad passage candidate lists from four pinned payloads.

Usage: python tool/audit_chabad_passages.py WITNESS_ROOT CHABAD_ROOT
Only independent edition data is examined. No text is included in the report.
The comparisons concern passage boundaries, not word alignment or translation
quality. A change of edition or segmentation requires a fresh review.
"""
import argparse
from collections import Counter
import hashlib
import html
import json
from pathlib import Path
import re

TOOL = Path(__file__).resolve().parent
WIKI = "wiki-he-derech-mitzvotecha"
KEHOT = "sefaria-tc-544f70072486-he"
TORAH_HE = "sefaria-tc-7ae771c3e65b-he"
TORAH_EN = "sefaria-tc-d9780abbe707-en"
DIGESTS = {
    WIKI: "cc05ea84ba9b9ca72da8837cf6aab966af2263122f97a927e8744e31ebfc8f05",
    KEHOT: "52bbf411c83f3c79c5ea06de36768e1ab2698e40fc4b8e9d9ad70342afeab37e",
    TORAH_HE: "529cff99fb16b25a76571ff778fd64d7d834d4c4fe9a9dc15262c7c0036b980d",
    TORAH_EN: "a22b9c6c6d76c00894cbb7382b2e2cb08688c47326a5683144098e1b6a619a66",
}

# Model review of openings and endings within the two complete Bereshit
# discourses, plus individually inspected isolated English passages.
TORAH_REFS = (
    *(f"Bereshit.1.{i}" for i in range(1, 15)),
    *(f"Bereshit.2.{i}" for i in range(1, 29) if i != 22),
    "Miketz.8.1", "Vaera.1.6", "Vaera.4.1", "Yitro.1.11", "Megillat Esther.4.2",
)
HELD = {
    "Bereshit.2.22": "English appends the beginning of the next passage and an editorial comment.",
    "Lech Lecha.6": "84 English segments for three Hebrew segments. Subdivision differs.",
    "Vayeshev.1": "English 15–17 repeat 12–14. The citation in 3 differs and 10 extends or reverses the contrast. Hold the discourse.",
    "Vayechi.4": "39 English segments for 21 Hebrew segments, including a summary and a separator.",
    "Vaera.1.5": "The Zohar reference to absence among her children is recast as a child ascending.",
    "Vaera.1.8": "Reordered and repeated English clauses about a dwelling in the lower worlds.",
    "Megillat Esther.4.1": "Sins become troubles in the English question about barriers.",
}

# One-based ranges are explicit. No interval is inferred between anchors.
_PRO = "The commandment of procreation"
_CIR = "The commandment of circumcision"
_NER = "Not to eat the sciatic nerve"
_WP = "Procreation.Procreation"
_WC = "Circumcision.Circumcision"
_C1 = "Circumcision.חלק ראשון"
_C2 = "Circumcision.חלק שני"
_CN = "Circumcision.הערות המחבר"
_WS = "Prohibition of the sciatic nerve"
_S0 = _WS + "." + _WS
_S1 = _WS + ".חלק ראשון"
_S2 = _WS + ".חלק שני"
# Kehot passage, Hebrew Wikisource section and inclusive paragraph range.
# No matches for Circumcision 8/10, 13/15 and 21/23. In these cases the
# composition and order of the body and interleaved glosses differ.
DEREKH_SPANS = tuple(
    (f"{work}.{number}", tuple(f"{part}.{n}" for n in range(first, last + 1)))
    for work, blocks in (
        (_PRO, (
            (1, _WP, 1, 7), (2, _WP, 8, 16), (3, _WP, 17, 17),
            (4, _WP, 18, 28), (5, _WP, 29, 33), (6, _WP, 34, 34),
        )),
        (_CIR, (
            (1, _WC, 1, 2), (2, _WC, 3, 3), (3, _C1, 2, 4), (4, _C1, 6, 10),
            (5, _C1, 12, 12), (6, _C1, 14, 19), (7, _C1, 21, 25), (9, _C1, 29, 29),
            (11, _C1, 30, 30), (12, _C2, 2, 4), (14, _C2, 7, 7), (16, _C2, 8, 12),
            (17, _C2, 14, 17), (18, _C2, 19, 20), (19, _C2, 21, 21), (20, _C2, 22, 25),
            (22, _C2, 29, 29), (24, _CN, 1, 2), (25, _CN, 3, 3),
        )),
        (_NER, ((1, _S0, 1, 5), (2, _S1, 2, 6), (3, _S2, 2, 8), (4, _S2, 9, 9))),
    )
    for number, part, first, last in blocks
)
DEREKH_SINGLETONS = tuple((ref, span[0]) for ref, span in DEREKH_SPANS if len(span) == 1)


def visible(s):
    return " ".join(html.unescape(re.sub(r"<[^>]*>", " ", s)).split())


def leaves(node, path=()):
    if isinstance(node, str):
        if visible(node):
            yield ".".join(str(k).strip() for k in path if str(k).strip()), visible(node)
    elif isinstance(node, (list, dict)):
        children = enumerate(node, 1) if isinstance(node, list) else node.items()
        for key, child in children:
            yield from leaves(child, path + (key,))
    else:
        raise ValueError("unexpected source node")


def load(root, registry, edition):
    row, = (r for r in registry["works"] if r["id"] == edition)
    raw = (root / row["path"]).read_bytes()
    if (hashlib.sha256(raw).hexdigest() != DIGESTS[edition]
            or row["sha256"] != DIGESTS[edition] or row["bytes"] != len(raw)):
        raise ValueError("unreviewed edition " + edition)
    data = json.loads(raw)
    if any(data.get(k) != row[t] for k, t in (
            ("title", "title"), ("versionTitle", "version"), ("language", "language"))):
        raise ValueError("metadata drift " + edition)
    entries = list(leaves(data["text"]))
    refs = dict(entries)
    if len(refs) != len(entries) or "" in refs or len(refs) != row["nonempty_segments"]:
        raise ValueError("ambiguous addresses or unexpected count in " + edition)
    return refs


def letters(text):
    return re.sub("[^א-ת]", "", text).translate(str.maketrans("ךםןףץ", "כמנפצ"))


def lcs(a, b):
    """Length of a longest common subsequence using a bitset DP row."""
    matches = {}
    for i, letter in enumerate(a):
        matches[letter] = matches.get(letter, 0) | (1 << i)
    row = 0
    for letter in b:
        x = row | matches.get(letter, 0)
        row = x & ~(x - ((row << 1) | 1))
    return row.bit_count()


def compare_derekh(kehot, wiki):
    rows = []
    used = set()
    order = {k: i for i, k in enumerate(wiki)}
    kehot_refs = set()
    for ref, span in DEREKH_SPANS:
        if (ref in kehot_refs or set(span) & used
                or any(order[b] != order[a] + 1 for a, b in zip(span, span[1:]))):
            raise ValueError("repeated or disjoint Derekh evidence")
        a = letters(kehot[ref])
        b = letters(" ".join(wiki[k] for k in span))
        n = lcs(a, b)
        if min(len(a), len(b)) < 60 or n < .98 * min(len(a), len(b)) or 2*n < .87 * (len(a)+len(b)):
            raise ValueError("weak Derekh correspondence " + ref)
        kehot_refs.add(ref)
        used.update(span)
        rows.append(dict(kehot=ref, wiki_first=span[0], wiki_last=span[-1], paragraphs=len(span),
                         kehot_letters=len(a), wiki_letters=len(b), ordered_letters=n))
    return dict(kehot_id=KEHOT, wiki_id=WIKI, spans=rows, wiki_paragraphs=len(used),
                singleton_count=len(DEREKH_SINGLETONS),
                scope="Explicit lexical groups in three chapters. Only singletons are 1:1. Final letters folded and all non-Hebrew characters removed for comparison.")


def compare_torah(he, en):
    held = Counter()
    seen = Counter(en.values())
    for ref, text in en.items():
        if ref not in TORAH_REFS:
            match, = (k for k in HELD if ref == k or ref.startswith(k + "."))
            held[match] += 1
            continue
        if seen[text] != 1 or not re.search("[A-Za-z]", text) or not re.search("[א-ת]", he[ref]):
            raise ValueError("ambiguous Torah Ohr passage " + ref)
    if (len(set(TORAH_REFS)) != 46 or not set(TORAH_REFS) <= en.keys()
            or len(en) != 192 or sum(held.values()) != 146):
        raise ValueError("Torah Ohr review coverage drift")
    return dict(he_id=TORAH_HE, en_id=TORAH_EN, candidates=list(TORAH_REFS),
                held={k: dict(count=held[k], reason=reason) for k, reason in HELD.items()},
                scope="Passage boundary comparison only. The English community text is partial and unreviewed as a translation.")


def report(wiki_root, chabad_root, tool=TOOL):
    witnesses = json.loads((tool / "judaica_witnesses.json").read_bytes())
    chabad = json.loads((tool / "chabadtext_witnesses.json").read_bytes())
    wiki = load(wiki_root, witnesses, WIKI)
    kehot, he, en = (load(chabad_root, chabad, e) for e in (KEHOT, TORAH_HE, TORAH_EN))
    return dict(schema=1, review="Model-assisted comparison. No gold or human validation.",
                edition_sha256=DIGESTS, derekh=compare_derekh(kehot, wiki), torah_ohr=compare_torah(he, en))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("wiki_root", type=Path)
    parser.add_argument("chabad_root", type=Path)
    parser.add_argument("--tool", type=Path, default=TOOL)
    parser.add_argument("--output", type=Path, default=TOOL / "chabad_passage_review.json")
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    result = report(args.wiki_root, args.chabad_root, args.tool)
    data = (json.dumps(result, ensure_ascii=False, indent=2) + "\n").encode()
    if args.write:
        args.output.write_bytes(data)
    elif data != args.output.read_bytes():
        raise ValueError("review differs from the checked editions or decisions")
    print("Torah Ohr", len(result["torah_ohr"]["candidates"]), "Derekh groups",
          len(result["derekh"]["spans"]), "singletons", result["derekh"]["singleton_count"])
