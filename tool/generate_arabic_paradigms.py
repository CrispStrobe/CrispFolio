#!/usr/bin/env python3
"""Build a static reference index with CrispEmbed's native CAMeL Morph API.

Compile in CrispEmbed at f0173394c52fe3aaac7a300f7ad9f0e0c7c03214 (ABI 4):
gcc -fPIC -O2 -Isrc/core/third_party -c src/core/shortest_double.c -o ryu.o
g++ -std=c++17 -shared -fPIC -O2 -Isrc src/arabic_morph.cpp ryu.o -o arabic.so

Use proofing-bin/camel_morph_msa_v1.0.proofing.cmorph from
https://huggingface.co/cstr/camel-morph-msa-v1.0 at REV below.
The native loader verifies the SHA-256 digest before use.

In CrispFolio, include Munqidh headwords alongside the built-in selection:
dart tool/arabic_paradigm_seeds.dart /path/munqidh.folio > seeds.txt
python3 tool/generate_arabic_paradigms.py /path/arabic.so /path/msa.cmorph \
  --more seeds.txt > packages/folio_tools/lib/src/commands/arabic_paradigms.g.dart

The round trip checks identity within one database and uses no backoff.
Only the generated vocabulary and inflections are distributed.
"""
import argparse
from collections import defaultdict
import ctypes as C
from functools import lru_cache
import json
import re
import sys

REV = "d5364e04af7a40b0c9044ed127606e585be15272"
SHA = "fc9d9109ddb5430da94def715df05b563cb37ffaec508f3514668ded19438909"
# A selection of exact DB lexemes, not templates. Unknown lexemes yield nothing.
VERBS = """
كَتَب قَال بَاع وَعَد رَمَى سَأَل مَدّ دَحْرَج ٱِسْتَغْفَر آمَن أَكَل وَفَى
كَان صَار أَصْبَح حَال عَاد مَات عَاش وُجِد وَجَد نَظَر رَأَى شَاهَد سَمِع
عَلِم عَلَّم تَعَلَّم فَهِم عَرَف ظَنّ شَكّ حَسِب حَسَب جَهِل قَرَأ فَكَّر
أَدْرَك بَحَث طَلَب قَصَد أَرَاد شَاء عَمِل فَعَل خَلَق جَعَل بَدَأ حَدَث
جَاء أَتَى ذَهَب دَخَل خَرَج رَجَع وَصَل بَلَغ تَرَك مَضَى بَقِي سَار قَام
جَلَس وَقَف نَام حَمَل أَخَذ أَعْطَى أَحَبّ خَاف نَسِي لَقِي وَقَع دَعَا
أَجَاب شَرَح نَطَق تَكَلَّم ذَكَر بَيَّن ظَهَر صَحّ ثَبَت دَلّ نَزَل أَنْزَل
أَرْسَل أَمَر نَهَى غَفَر هَدَى عَبَد رَحِم حَمِد شَكَر دَرَس قَدَر قَدَّم
وَصَف رَفَع وَضَع ضَرَب فَتَح حَفِظ نَصَر قَتَل دَفَع شَرِب لَبِس غَلَب
زَاد عَبَر هَلَك نَجَا مَلَك تَاب صَبَر صَدَق كَذَب كَفَر شَهِد تَبِع
""".split()
NOUNS = """
كِتَاب رَجُل مَدْرَسَة يَوْم قَلَم طَالِب حِيلَة حَال حَالَة حَوْل قُوَّة
عِلْم عَالِم عَالَم عَقْل مَعْرِفَة يَقِين شَكّ نَظَر رَأْي فِكْر فِكْرَة
حِكْمَة فَلْسَفَة فَيْلَسُوف مَنْطِق مَذْهَب مَسْأَلَة سُؤَال جَوَاب بَيَان
مَعْنَى لَفْظ كَلِمَة قَوْل كَلَام حَدِيث خَبَر لِسَان لُغَة بَاب فَصْل
أَصْل فَرْع دَلِيل بُرْهَان سَبَب شَرْط صُورَة صِفَة حَقِيقَة حَقّ صِدْق
أَمْر شَيْء طَرِيق سَبِيل نُور قَلْب نَفْس رُوح عَيْن يَد رَأْس وَجْه
جِسْم بَدَن حَيَاة مَوْت وُجُود خَلْق إِنْسَان مَرْء شَخْص نَاس قَوْم
وَلَد طِفْل أَب أُمّ أَخ أُخْت اِبْن ٱِبْن بِنْت صَاحِب صَدِيق شَيْخ
مُعَلِّم مَلِك مَلَك عَبْد نَبِيّ رَسُول إِلَه رَبّ دِين إِيمَان إِسْلَام
مُؤْمِن مُسْلِم مَسْجِد صَلَاة رَحْمَة نِعْمَة آيَة سُورَة قُرْآن سُنَّة
فِعْل عَمَل خَيْر شَرّ دُنْيَا أَرْض سَمَاء شَمْس قَمَر نَجْم بَحْر نَهْر
مَاء نَار رِيح جَبَل شَجَرَة بَيْت دَار بَلَد مَدِينَة قَرْيَة مَكَان
وَقْت زَمَان سَاعَة سَنَة شَهْر عَام لَيْل نَهَار لَيْلَة عَدَد مَال
""".split()
CLITICS = "prc3 prc2 prc1 prc1.5 prc0 enc0 enc1 enc2".split()
FIELDS = "diac lex root pos per asp vox mod gen num stt cas form_gen form_num".split() + CLITICS


class Morph:
    def __init__(self, path, db):
        lib = self.lib = C.CDLL(path)
        p, b, z = C.c_void_p, C.c_char_p, C.c_size_t
        lib.crispembed_ar_morph_open_db.argtypes = [b, b, C.c_int, b, z]
        lib.crispembed_ar_morph_open_db.restype = p
        for name in ("free", "string_free"):
            f = getattr(lib, "crispembed_ar_morph_" + name)
            f.argtypes = [p]
            f.restype = None
        out = [C.POINTER(p), C.POINTER(z), b, z]
        lib.crispembed_ar_morph_generate.argtypes = [p, b, z, b, z, *out]
        lib.crispembed_ar_morph_analyze.argtypes = [p, b, z, *out]
        self.err = C.create_string_buffer(1024)
        self.handle = lib.crispembed_ar_morph_open_db(
            db.encode(), SHA.encode(), 0, self.err, len(self.err))
        if not self.handle:
            raise RuntimeError(self.err.value.decode())

    def call(self, word, features=None):
        data = word.encode()
        args = [self.handle, data, len(data)]
        fun = self.lib.crispembed_ar_morph_analyze
        if features is not None:
            fun = self.lib.crispembed_ar_morph_generate
            feat = json.dumps(features).encode()
            args.extend((feat, len(feat)))
        buf, n = C.c_void_p(), C.c_size_t()
        if fun(*args, C.byref(buf), C.byref(n), self.err, len(self.err)):
            raise RuntimeError((word, features, self.err.value.decode()))
        try:
            return json.loads(C.string_at(buf, n.value))
        finally:
            self.lib.crispembed_ar_morph_string_free(buf)

    @lru_cache(maxsize=256)
    def analyses(self, word):
        return {signature(a) for a in self.call(word)}


def signature(a):
    return tuple(a.get(key) for key in FIELDS)


def row_key(a):
    if any(a.get(k) not in (None, "0", "na") for k in CLITICS):
        return None
    if a.get("num") not in ("s", "d", "p"):
        return None
    if a["pos"] == "noun":
        return a["cas"] if a.get("stt") == "i" and a.get("cas") in ("n", "a", "g") else None
    if a.get("vox") != "a" or a.get("asp") not in ("p", "i", "c"):
        return None
    if a["asp"] in ("i", "c") and a.get("mod") != "i":
        return None
    if a["asp"] == "c" and a.get("per") != "2":
        return None
    if a.get("per") == "1" and a["num"] != "d":
        return a["asp"] + "1"
    # Both genders share a single second-person dual (CAMeL gen=u).
    if a.get("per") == "2" and a["num"] == "d" and a.get("gen") in ("u", "b", "na"):
        return a["asp"] + "2"
    if a.get("per") in ("2", "3") and a.get("gen") in ("m", "f"):
        return a["asp"] + a["per"] + a["gen"]
    return None


def build(morph, seeds):
    tables = defaultdict(lambda: defaultdict(lambda: defaultdict(set)))
    rejected = checked = 0
    for pos, lemma in sorted(seeds):
        for a in morph.call(lemma, {"pos": pos}):
            root = (a.get("root") or "").replace(".", "")
            if not re.fullmatch("[ء-غف-ي]{3,4}", root) or a.get("lex") != lemma or a.get("pos") != pos:
                continue
            row = row_key(a)
            if not row:
                continue
            checked += 1
            if signature(a) not in morph.analyses(a["diac"]):
                rejected += 1
                continue
            rows = tables[f"{root}|{lemma}|{pos}"]
            if pos == "noun" and a.get("gen") in ("m", "f"):
                row = a["gen"] + row
            keys = (row + "m", row + "f") if row.endswith("2") else (row,)
            for key in keys:
                rows[key][a["num"]].add(a["diac"])
    print(f"{len(tables)} paradigms, {checked} forms checked, {rejected} rejected", file=sys.stderr)
    return tables


def render(tables):
    print(f"""// Generated by tool/generate_arabic_paradigms.py. Do not edit.
// Inflected forms derived from Camel Morph MSA v1.0 © 2024 New York University Abu Dhabi
// https://github.com/CAMeL-Lab/camel_morph · https://creativecommons.org/licenses/by/4.0/
// dart format off
part of '../commands.dart';

const _arabicMorphRevision = '{REV}';
const _arabicMorphDigest = '{SHA}';
const _arabicParadigms = <String, Map<String, String>>{{""")
    for key, rows in sorted(tables.items()):
        print(f"  '{key}': {{")
        for row, cells in sorted(rows.items()):
            data = "|".join("، ".join(sorted(cells[n])) for n in "sdp")
            if not re.fullmatch("[\u0600-\u06ff |]+", data):
                raise ValueError(data)
            print(f"    '{row}': '{data}',")
        print("  },")
    print("};")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("library")
    parser.add_argument("database")
    parser.add_argument("--more", type=argparse.FileType("r", encoding="utf-8"),
                        help="additional rows, each 'noun LEMMA' or 'verb LEMMA'")
    args = parser.parse_args()
    seeds = {("verb", v) for v in VERBS} | {("noun", n) for n in NOUNS}
    for line in args.more or []:
        pos, lemma = line.split()
        if pos not in ("noun", "verb") or not re.fullmatch("[\u0600-\u06ff]+", lemma):
            raise ValueError(line)
        seeds.add((pos, lemma))
    morph = Morph(args.library, args.database)
    try:
        tables = build(morph, seeds)
        for key in ("كتب|كَتَب|verb", "كتب|كِتَاب|noun"):
            if key not in tables:
                raise RuntimeError(f"No verified forms for {key}")
        render(tables)
    finally:
        morph.lib.crispembed_ar_morph_free(morph.handle)


if __name__ == "__main__":
    main()
