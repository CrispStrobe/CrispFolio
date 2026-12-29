"""Generate conservative Latin quantity prefixes from D'Ooge's headwords.

Usage: python3 tool/latin_stem_lengths.py latprose.txt
Source: Benjamin L. D'Ooge, Latin for Beginners, Gutenberg 18251.
"""

from collections import defaultdict
from hashlib import sha256
from os.path import commonprefix
from pathlib import Path
import re
import sys
import unicodedata

DIGEST = "4502c4abc390948867b32fbd1257e0f609fc8a9b1eda65bbdde824ee8a11bf12"
OUTPUT = (
    Path(__file__).resolve().parents[1]
    / "packages/folio_core/lib/src/latin_stem_lengths.g.dart"
)
LONG = "āēīōūȳ"
WORD = re.compile(r"[a-zāēīōūȳ]+")
# The reader's folded dictionary keys lose distinctions between homographs.
# Include known contrasts even when only one headword occurs in this primer.
BLOCKED = {
    "noun:malum",
    "noun:liber",
    "noun:os",
    "noun:malus",
    "noun:populus",
    "noun:solum",
    "noun:uis",
    "noun:ara",
    "noun:pilum",
    "noun:mora",
    "adj:malus",
    "adj:liber",
    "adj:acer",
    "adj:leuis",
    "adj:latus",
    "verb:dico",
    "verb:lego",
    "verb:edo",
    "verb:fundo",
    "verb:pareo",
    "verb:pendo",
    "verb:uolo",
    "verb:ueneo",
    "verb:colo",
    "verb:cado",
    "verb:educo",
    "verb:praedico",
    "verb:abscido",
    "verb:decido",
    "verb:deligo",
    "verb:dedo",
    "verb:relego",
    "verb:confero",
    "perfect:procedo",
    "perfect:uolo",
    "perfect:decido",
    "perfect:pareo",
    "verb:occido",
    "verb:incido",
    "verb:concido",
    "verb:appello",
}


def fold(word):
    return word.lower().translate(str.maketrans(LONG + "jv", "aeiouyiu"))


def vocabulary(data):
    if sha256(data).hexdigest() != DIGEST:
        raise ValueError("Unexpected D'Ooge source digest")
    lines = data.decode("utf-8").splitlines()
    if (
        lines[15959] != "LATIN-ENGLISH VOCABULARY"
        or lines[18075] != "ENGLISH-LATIN VOCABULARY"
    ):
        raise ValueError("Unexpected vocabulary boundaries")
    return lines[15960:18075]


def noun_prefix(head, gen):
    if not gen.startswith("-"):
        return commonprefix([head, gen]) if WORD.fullmatch(gen) else ""
    if gen in {"-ae", "-ī", "-ūs", "-ēī", "-eī", "-is"}:
        for ending in ("us", "um", "ēs", "is", "a"):
            if head.endswith(ending):
                return head[: -len(ending)]
        return ""
    # When a third-declension suffix replaces part of the nominative,
    # only trust the prefix up to the change, never its final vowel.
    if gen.endswith("is"):
        for ending in ("men", "ter", "tās", "tūs", "tiō", "tūdō", "tor", "sor"):
            if head.endswith(ending):
                return head[: -len(ending)] + ending[0]
    return ""


def verb_prefixes(raw, head, infinitive, perfect):
    # The citation -ō and thematic vowels are not evidence for the root.
    if not head.endswith("ō") or not infinitive.endswith(("āre", "ēre", "ere", "īre")):
        return
    root = head[:-1]
    if not infinitive.endswith("āre") and root.endswith(("i", "e")):
        root = root[:-1]
    yield "verb", root
    if not perfect.endswith("ī"):
        return
    part = perfect[:-1]
    if part == "-u" and root.endswith("u"):
        part = root
    elif part in ("-āv", "-īv", "-u"):
        part = root + part[1:]
    elif part.startswith("-"):
        # A separated preverb licenses -dūxī etc. A bare dash does not.
        if raw.count("-") != 1 or len(part) < 3:
            return
        part = raw.split("-")[0] + part[1:]
    yield "perfect", part.replace("-", "")


def candidates(line):
    # Only the initial guillemets delimit a headword. Never read a gloss,
    # example, cross-reference or indented continuation as a second entry.
    match = re.match(r"^«([^»]+)»(.*)", unicodedata.normalize("NFC", line))
    if not match or match[1][:1].isupper():
        return
    forms = [x.strip().lower().replace("´", "") for x in match[1].split(",")]
    raw = forms[0]
    head = raw.replace("-", "")
    if not WORD.fullmatch(head) or raw.startswith("-"):
        return
    hint = match[2].lstrip(", ")
    if len(forms) >= 3 and head.endswith("ō"):
        for pos, stem in verb_prefixes(raw, head, forms[1], forms[2]):
            yield pos, head, stem
    elif len(forms) == 2 and re.match(r"[mfn]\.", hint):
        yield "noun", head, noun_prefix(head, forms[1])
    elif forms[1:] == ["-a", "-um"] and head.endswith("us"):
        yield "adj", head, head[:-2]
    elif forms[1:] == ["-e"] and head.endswith("is"):
        yield "adj", head, head[:-2]
    elif (
        len(forms) == 3
        and hint.startswith("adj.")
        and all(WORD.fullmatch(x) for x in forms)
    ):
        yield "adj", head, commonprefix(forms)
    elif len(forms) == 1:
        kind = re.match(r"(adv|prep|conj|interj|particle)\b", hint)
        if kind:
            yield (
                {"interj": "intj", "particle": "ptcl"}.get(kind[1], kind[1]),
                head,
                head,
            )


def collect(lines):
    evidence = defaultdict(set)
    for line in lines:
        for pos, lemma, stem in candidates(line):
            evidence[f"{pos}:{fold(lemma)}"].add(stem)
    return {
        key: stem
        for key, values in sorted(evidence.items())
        if key not in BLOCKED and len(values) == 1
        for stem in values
        if WORD.fullmatch(stem) and any(c in LONG for c in stem)
    }


def render(entries):
    return "\n".join(
        [
            "// Generated by tool/latin_stem_lengths.py from Benjamin L. D'Ooge,",
            "// Latin for Beginners, Latin-English Vocabulary (Gutenberg 18251).",
            "// Partial quantity prefixes only. No unmarked vowel is implied short.",
            "const Map<String, String> latinStemLengths = {",
            *(f"  '{key}': '{value}'," for key, value in entries.items()),
            "};",
            "",
        ]
    )


if __name__ == "__main__":
    entries = collect(vocabulary(Path(sys.argv[1]).read_bytes()))
    OUTPUT.write_text(render(entries), encoding="utf-8")
    print(f"{len(entries)} quantity prefixes")
