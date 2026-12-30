"""Generate offline Latin morphology from two pinned Whitaker WORDS files.

Usage: python3 tool/latin_verbs.py DICTLINE.GEN INFLECTS.LAT
See NOTICE for source and licence. No dictionary glosses included.
"""

from collections import defaultdict
from hashlib import sha256
from pathlib import Path
import sys


def verified(path, digest):
    source = Path(path).read_bytes()
    if sha256(source).hexdigest() != digest:
        raise ValueError(f"Unexpected revision of {path}")
    return source.decode("latin1").splitlines()


POS = {
    "NUM": "num",
    "N": "noun",
    "ADJ": "adj",
    "V": "verb",
    "PRON": "pron",
    "PREP": "prep",
    "ADV": "adv",
    "CONJ": "conj",
    "INTERJ": "intj",
}
SLOTS = {"NUM": 7, "N": 6, "ADJ": 7, "V": 8, "VPAR": 9, "PRON": 6}
TENSE = {
    "PRES": "Pres",
    "PERF": "Perf",
    "IMPF": "Imp",
    "FUT": "Fut",
    "PLUP": "Pqp",
    "FUTP": "FutPerf",
}
GENDER = {"M": "Masc", "N": "Neut", "F": "Fem", "C": "Com"}
NUMBER = {"S": "Sing", "P": "Plur"}
ENDINGS = {
    "N": {
        "11": "a",
        "21": "us",
        "22": "um",
        "24": "us",
        "25": "us",
        "41": "us",
        "42": "u",
        "51": "es",
    },
    "ADJ": {"14": "", "99": "", "11": "us", "13": "us", "15": "us", "32": "is"},
    "NUM": {"11": "us", "12": "o", "13": "es", "14": "i", "20": ""},
    "PRON": {"31": "ic", "41": "s", "53": "os", "61": "e", "62": "e"},
}


def lemma_for(stems, pos, code, kind):
    first = stems[0]
    if pos == "V":
        ending = {"21": "eo", "51": "um", "52": "um", "72": "am"}.get(code, "o")
        if kind == "DEP":
            ending += "r"
        if code == "72":
            first = stems[1]
    elif pos == "ADJ" and code == "00":
        ending = {"COMP": "or", "SUPER": "mus"}[kind]
    elif pos == "N" and code == "24" and kind == "N":
        ending = "um"
    elif pos == "PRON" and code.startswith("1"):
        ending = "is" if kind == "INTERR" or first == "aliqu" else "i"
    elif pos == "PRON" and code == "54":
        return "se"
    else:
        ending = ENDINGS.get(pos, {}).get(code, "")
    return first + ending


def inflections(lines):
    rules = defaultdict(list)
    for line in lines:
        fields = line.partition("--")[0].split()
        if not fields or fields[0] not in SLOTS:
            continue
        slot = SLOTS[fields[0]]
        pos, decl, variant = fields[:3]
        ending = fields[slot + 2] if fields[slot + 1] != "0" else ""
        # Only usual and common variants. Exclude archaic spellings and
        # locatives, for which a place-name check would be needed.
        if (
            fields[-1] not in ("A", "B")
            or fields[-2] == "A"
            or fields[3] in ("X", "LOC")
        ):
            continue
        rules["V" if pos == "VPAR" else pos, decl + variant].append(
            (int(fields[slot]) - 1, ending, pos, fields[3:slot])
        )
    return rules


def features(pos, tags, kind):
    if pos == "V":
        tense, voice, mood, person, number = tags
        if kind == "DEP" and voice != "PASSIVE":
            return None
        if kind in ("SEMIDEP", "TO_BEING") and voice == "PASSIVE":
            return None
        return "|".join(
            [
                f"Tense={TENSE[tense]}",
                "VerbForm=Inf" if mood == "INF" else f"Mood={mood.title()}",
                "Voice=Act" if voice == "ACTIVE" else "Voice=Pass",
                *(
                    []
                    if person == "0"
                    else [f"Person={person}", f"Number={NUMBER[number]}"]
                ),
            ]
        )
    case, num, gen = tags[:3]
    if pos == "N":
        if gen not in ("X", kind) and not (gen == "C" and kind in ("M", "F")):
            return None
        gen = kind
    parts = [f"Case={case.title()}"]
    if num in NUMBER:
        parts.append("Number=" + NUMBER[num])
    if gen in GENDER:
        parts.append("Gender=" + GENDER[gen])
    if pos == "VPAR":
        parts.extend(
            [
                "VerbForm=Part",
                "Tense=" + TENSE[tags[3]],
                "Voice=" + ("Act" if tags[4] == "ACTIVE" else "Pass"),
            ]
        )
    if pos == "ADJ" and kind == "ORD":
        parts.append("NumType=Ord")
    if pos == "ADJ" and tags[3] in ("COMP", "SUPER"):
        parts.append("Degree=" + ("Cmp" if tags[3] == "COMP" else "Sup"))
    return "|".join(parts)


# Less frequent WORDS records attested in Vulgate coverage review.
# Keep the original ranking and limit the exception by part of speech.
BIBLICAL_F = {
    "N": {
        "adflictio", "afflictio", "aggaeus", "azotus", "baculus", "botrus",
        "buccella", "contritio", "dilectio", "habitaculum", "hebdomada",
        "incredulitas", "ephi", "hin", "gomor", "batus",
    },
    "V": {"rugio", "zelo"},
    "ADJ": {"azymus", "leviticus", "muratus", "occidentalis", "odibilis"},
}


def entries(lines, *, rare=False):
    standalone = []
    for line in lines:
        fields = line[76:100].split()
        if not fields or fields[0] not in POS:
            continue
        pos = fields[0]
        freq = line[106]
        # Class N is normally excluded. The Clementine text has both
        # pertransivit and pertransiit, matching this specific eo compound.
        reviewed = freq == "N" and pos == "V" and line[:19].strip() == "pertranse"
        if rare:
            if freq != "F" or pos not in ("N", "ADJ", "V"):
                continue
        elif not reviewed and (freq not in "ABCDEF" or (freq == "F" and pos not in BIBLICAL_F)):
            continue
        stems = tuple(line[i : i + 19].strip().lower() for i in range(0, 76, 19))
        if pos == "ADV" and stems[:2] == ("intra", "interius"):
            standalone.append((stems, pos, "", "COMP", freq))
        if pos not in SLOTS:
            yield stems, pos, "", "", freq
            continue
        code, kind = "".join(fields[1:3]), fields[3]
        # Georges 047847 gives neuter stercus, plural stercora. The
        # pinned DICTLINE marks it masculine, producing *stercores.
        if pos == "N" and stems[:2] == ("stercus", "stercor"):
            code, kind = "32", "N"
        if freq == "F" and (lemma_for(stems, pos, code, kind) in BIBLICAL_F[pos]) == rare:
            continue
        # Degree-only entries put their stem in slot one. Only connect
        # reviewed articles without a corresponding positive paradigm.
        if pos == "ADJ" and code == "00" and kind in ("COMP", "SUPER"):
            if lemma_for(stems, pos, code, kind) in {
                "anterior", "interior", "prior", "intimus", "pessimus", "summus", "proximus"
            }:
                standalone.append((stems, pos, code, kind, freq))
            continue
        # ORD records carry the ordinal in slot one. Mixed numeral
        # records use slot two, and slot four for the adverbial stem.
        if pos == "NUM" and kind in ("X", "ORD"):
            ordinal = stems[1] if kind == "X" else stems[0]
            if ordinal and ordinal != "zzz":
                yield (ordinal, ordinal, "", ""), "ADJ", "11", "ORD", freq
            adverb = stems[3]
            if adverb and adverb != "zzz":
                for ending in (("ies", "iens") if code in ("14", "20") else ("",)):
                    yield (adverb + ending, "", "", ""), "ADV", "", "", freq
        if pos == "NUM" and kind not in ("CARD", "X"):
            continue
        if pos == "V" and kind not in (
            "DEP",
            "TRANS",
            "INTRANS",
            "X",
            "DAT",
            "SEMIDEP",
            "TO_BEING",
        ):
            continue
        if pos == "NUM" and code not in ENDINGS[pos]:
            continue
        if (
            pos in ENDINGS
            and code not in ENDINGS[pos]
            and code
            not in {
                "N": ("23", "31", "32", "33", "34", "99"),
                "ADJ": ("12", "31", "33"),
                "PRON": ("51", "52", "54"),
            }.get(pos, ())
            and not (pos == "PRON" and code[0] == "1")
        ):
            continue
        if pos == "V" and code[0] in "89":
            continue
        yield stems, pos, code, kind, freq
        # Ecclesiastical Latin also uses the deponent zelor (Georges
        # 054747), e.g. zelatus sum. It has no active perfect stem.
        if pos == "V" and code == "11" and stems[0] == "zel":
            yield (*stems[:2], "zzz", stems[3]), pos, code, "DEP", freq
        # The perfect of eo and its compounds can lose v (abiit, exiit).
        if code == "61" and pos == "V" and stems[2].endswith("iv"):
            yield (*stems[:2], stems[2][:-1], stems[3]), pos, code, kind, freq
    if rare:
        return
    # WORDS handles these in program code or supplemental records.
    yield ("s", "", "fu", "fut"), "V", "51", "TO_BEING", "A"
    yield ("de", "de", "", ""), "N", "21", "M", "A"
    # Alternative biblical spellings and missing lexical entries.
    yield ("sexcent", "", "", ""), "NUM", "14", "CARD", "B"
    yield ("pharisae", "pharisae", "", ""), "N", "21", "M", "D"
    yield ("simil", "simil", "", ""), "N", "11", "F", "F"
    yield ("basis", "bas", "", ""), "N", "33", "F", "B"
    yield ("huiusmodi", "", "", ""), "ADJ", "99", "POS", "D"
    yield ("gazophylaci", "gazophylaci", "", ""), "N", "22", "N", "E"
    yield ("hujuscemodi", "", "", ""), "ADJ", "99", "POS", "D"
    yield from standalone


def quantity(code, ending, tags):
    # Mark predictable active indicative suffixes without implying a
    # quantity for any vowel of the underlying verb root.
    tense, voice, mood, person, number = tags
    if voice != "ACTIVE" or mood != "IND":
        return ending
    if tense == "PERF":
        return {"i": "ī", "isti": "istī", "erunt": "ērunt", "ere": "ēre"}.get(
            ending, ending
        )
    if tense == "PLUP" or (code.startswith("5") and tense == "IMPF"):
        return {"eras": "erās", "eramus": "erāmus", "eratis": "erātis"}.get(
            ending, ending
        )
    if ending.endswith("o"):
        ending = ending[:-1] + "ō"
    if code not in ("11", "21", "31", "34"):
        return ending
    if tense == "IMPF":
        return (
            ending.replace("ab", "āb")
            .replace("eb", "ēb")
            .replace("bas", "bās")
            .replace("bamus", "bāmus")
            .replace("batis", "bātis")
        )
    if tense == "FUT":
        return (
            ending.replace("ab", "āb")
            .replace("eb", "ēb")
            .replace("es", "ēs")
            .replace("emus", "ēmus")
            .replace("etis", "ētis")
        )
    if tense == "PRES" and code != "31" and ending[1:] in ("s", "mus", "tis"):
        return ending.translate(str.maketrans("aei", "āēī"))
    return ending


def pronoun_person(stems, code, kind):
    # WORDS distinguishes singular personal paradigms by variant, while
    # plural first and second person share 5.3 with different stems.
    if kind == "REFLEX" and code == "54":
        return 3
    if kind != "PERS":
        return None
    if code == "53":
        return {"n": 1, "v": 2}[stems[0]]
    return {"51": 1, "52": 2, "41": 3}[code]


def generate_person(lines):
    persons = {}
    for stems, pos, code, kind, _ in entries(lines):
        if pos != "PRON":
            continue
        person = pronoun_person(stems, code, kind)
        if person is None:
            continue
        lemma = lemma_for(stems, pos, code, kind)
        if persons.setdefault(lemma, person) != person:
            raise ValueError(f"Conflicting grammatical persons for {lemma}")
    pairs = ", ".join(f"'{lemma}': {person}" for lemma, person in sorted(persons.items()))
    return (
        "// Generated by tool/latin_verbs.py from Whitaker's WORDS. See NOTICE.\n"
        "const latinPronounPerson = <String, int>{" + pairs + "};\n"
    )


def generate(lines, rules, *, rare=False):
    groups = {}
    labels = {}
    rows = defaultdict(dict)
    citations = defaultdict(lambda: defaultdict(set))
    # Preserve the table numbers used by the base dictionary. Additional
    # class F stems are loaded only for words missed by the regular index.
    def records():
        for entry in entries(lines):
            yield entry, False
        if rare:
            for entry in entries(lines, rare=True):
                yield entry, True

    for (stems, pos, code, kind, freq), supplemental in records():
        lemma = lemma_for(stems, pos, code, kind)
        if "zzz" in lemma or not (lemma.isascii() and lemma.isalpha()):
            continue
        forms = defaultdict(set)
        if pos == "ADV" and kind == "COMP":
            forms[stems[1]].add(("", "Degree=Cmp"))
        elif not code or code == "99" or (pos == "NUM" and code == "20"):
            forms[stems[0]].add(("", ""))
        else:
            for rule in dict.fromkeys((code, code[0] + "0", "00")):
                for slot, ending, category, tags in rules[pos, rule]:
                    if pos == "NUM" and tags[3] != "CARD":
                        continue
                    if pos == "N" and lemma == "deus" and tags[0] == "VOC":
                        ending = "us" if tags[1] == "S" else ending
                    if (
                        pos == "V"
                        and code == "51"
                        and category == "VPAR"
                        and tags[3] == "PERF"
                    ):
                        continue
                    if pos == "ADJ" and code == "00":
                        if tags[3] != kind:
                            continue
                        slot = 0
                    stem = stems[slot]
                    if stem == "zzz" or (not stem and lemma != "sum"):
                        continue
                    if pos == "V" and slot == 2:
                        if code == "11" and stem == stems[1] + "av":
                            stem = stems[1] + "āv"
                        if code == "34" and stem == stems[1] + "iv":
                            stem = stems[1] + "īv"
                    if category == "V":
                        ending = quantity(code, ending, tags)
                    attrs = features(category, tags, kind)
                    if attrs is not None:
                        forms[stem].add((ending, attrs))
        # Keep the link between a verb's principal parts before grouping
        # identical inflections. Folded citation forms can be homographs.
        infinitives = {
            base + ending
            for base, variants in forms.items()
            for ending, attrs in variants
            if pos == "V" and attrs == "Tense=Pres|VerbForm=Inf|Voice=Act"
        }
        # Assimilated spelling of adsumo. Retain the attested article key
        # and the exact paradigm. Do not rewrite unrelated ass- words.
        if pos == "V" and lemma == "adsumo":
            for stem, variants in list(forms.items()):
                if stem.startswith("adsum"):
                    forms["as" + stem[2:]].update(variants)
        # Preserve the WORDS lemma and inflections for Vulgate spellings.
        # Repererunt uses the perfect stem with single p. Borrow only
        # the perfect endings, leaving the present and participle intact.
        if pos == "V" and lemma == "reperio" and "repper" in forms:
            forms["reper"].update(forms["repper"])
        # Georges 031740 lists both mixtum and mistum under misceo.
        if pos == "V" and lemma == "misceo" and "mixt" in forms:
            forms["mist"].update(forms["mixt"])
        if pos == "N" and lemma == "superumerale":
            for stem, variants in list(forms.items()):
                forms[stem.replace("superu", "superhu", 1)].update(variants)
        if (pos, lemma) in {("V", "heredito"), ("N", "heres"), ("N", "turibulum")}:
            for stem, variants in list(forms.items()):
                variant = "hae" + stem[2:] if lemma != "turibulum" else "th" + stem[1:]
                forms[variant].update(variants)
        # Only selected fourth-declension nouns take -ubus.
        if pos == "N" and code == "41" and lemma in {"tribus", "arcus", "lacus", "artus", "quercus"}:
            for case in ("DAT", "ABL"):
                forms[stems[1]].add(("ubus", features("N", [case, "P", "X"], kind)))
        if pos == "ADJ" and lemma == "uter":
            compounds = {stem: {(ending + "que", tags) for ending, tags in variants}
                         for stem, variants in forms.items()}
        else:
            compounds = {}
        for stem, variants, headword in (
            [(stem, variants, lemma) for stem, variants in forms.items()]
            + [(stem, variants, "uterque") for stem, variants in compounds.items()]
        ):
            if stem and not stem.replace("ā", "a").replace("ī", "i").isascii():
                continue
            if supplemental and any((POS[pos], attrs) not in labels for _, attrs in variants):
                continue
            group = tuple(
                (ending, labels.setdefault((POS[pos], attrs), len(labels)))
                for ending, attrs in sorted(variants)
            )
            if supplemental and group not in groups:
                continue
            idx = groups.setdefault(group, len(groups))
            key = stem.translate(str.maketrans("vjāī", "uiai"))
            if infinitives:
                citations[headword][stem, idx].update(infinitives)
            identity = (stem, headword, idx)
            if supplemental == rare:
                rows[key][identity] = min(freq, rows[key].get(identity, "Z"))
    result = ["// Generated by tool/latin_verbs.py from Whitaker's WORDS. See NOTICE."]

    def block(name, values):
        result.extend([f"const {name} = r'''", *values, "''';", ""])

    # Keep one record per stem and inflection table. Strip the stem prefix
    # when it is identical to that of the dictionary headword.
    keys = defaultdict(list)
    for key, records in sorted(rows.items()):
        for (stem, lemma, idx), freq in sorted(records.items()):
            if rare and freq != "F":
                continue
            tail = lemma[len(stem) :] if lemma.startswith(stem) else "=" + lemma
            keys[key[:1]].append(f"{stem} {freq}{idx}{tail}")
    if rare:
        print(sum(map(len, keys.values())), "additional class F stems")
        block("latinRareRows", ("\n".join(group) + "\n" for group in keys.values()))
        return "\n".join(result)
    block("latinLabels", (f"{pos}:{attrs}" for pos, attrs in labels))
    block(
        "latinEndings",
        (" ".join(f"{ending}:{idx}" for ending, idx in group) for group in groups),
    )
    # Only emit a cross-reference where the usual lemma lookup loses
    # information. A stem shared by two paradigms retains both links.
    block("latinVerbCitations", (
        f"{lemma} {stem} {idx} {' '.join(sorted(forms))}"
        for lemma, stems in sorted(citations.items())
        if len(set().union(*stems.values())) > 1
        for (stem, idx), forms in sorted(stems.items())
    ))
    block("latinStemRows", ("\n".join(group) + "\n" for group in keys.values()))
    print(
        f"{sum(map(len, keys.values()))} stems, {len(groups)} tables, {len(labels)} labels"
    )
    return "\n".join(result)


if __name__ == "__main__":
    source = verified(
        sys.argv[1], "8f6c0fc84d12859abc863eac84ddd49b7e039503855ca34c1d44a6e78abf7569"
    )
    rules = inflections(
        verified(
            sys.argv[2],
            "dd0f019669719d820f690a6199286f6f54addfb06e959a7592699f8c7e6d2a9b",
        )
    )
    path = (
        Path(__file__).resolve().parents[1]
        / "packages/folio_core/lib/src/latin_verbs.g.dart"
    )
    rare = "--rare" in sys.argv[3:]
    if rare:
        path = path.with_name("latin_rare.g.dart")
    path.write_text(generate(source, rules, rare=rare))
    if not rare:
        path.with_name("latin_person.g.dart").write_text(generate_person(source))
