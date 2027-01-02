"""Generate conservative passage lookup rules, independently of pack activation.

Run with --check to compare with the committed Dart file. To recheck the compact
lexical evidence, supply --kaufmann-audit OUTPUT from
audit_kaufmann_romm_correspondence.py. Run --chabad-payloads ORIGINAL CHABAD
to verify both registries' source paths against the supplied local payload roots.
No external files are needed to build.
"""
import argparse
from collections import Counter, defaultdict
import hashlib
import html
import json
from pathlib import Path
import re

import audit_chabad_passages as ch
import otzar_index
from otzar_bible_links import approved as approved_otzar_bible
from judaica_rights_holds import holds, pinned_held
from audit_judaica_passages import REVIEWS, checked_leaves, reader_ref

TOOL = Path(__file__).resolve().parent
OUTPUT = TOOL.parent / "packages/folio_tools/lib/src/judaica_navigation.g.dart"
LEXICAL = "lexical-same-ref-candidate"

# Pair approvals are tied to the audited editions. In particular a new translation
# sharing a title must not silently acquire the older translation's evidence.
PINS = {
    "tc_supplement": "8e0ae1c193627f70a7aabda7cdbe0c96d8d458bff10690a0fb71ac67301a919f",
    "tc_supplement_paths": "dcce04ccca33783517fa5c2723f350d7c7556341d9f18acdd73054ede222d733",
    "chabad_passage_review": "2ee5d9f89f4e56d373ea757a917906025ec5918ee664da0c6f6c93b07ddbc65f",
    "torahcloud_editions": "a1da38055090751c22240f03dfa452a9f901a36c095f428a636011fc0d51cff2",
    "judaica_witnesses": "a46ae70dcb9407a927242e984bc142e39662b4b376209d956558298686fc5545",
    "chabadtext_witnesses": "07095820be5c556a32d99f136d8e00101774a574d64c64cf9242b7088ee598c1",
    "tc_dicta_ocr_editions": "bb28807dd8d0762836556e5ed487cb3c94a2e25811a7f32351b0dc662072594b",
    "torahcloud_alignment_audit": "61aac466c688c5245f702256108329b77cf77bef8d04a11449a5361ac149e60a",
    "torahcloud_tractate_alignment_audit": "a9d2bf5c1d230013fb303beab047cec022b3ce17af79f9e3445c7a7ca2f69c56",
}

# Matching full source schema, unambiguous reader paths and all populated
# English leaves present under the exact Hebrew paths. Counts describe the
# English witnesses, which can be excerpts. Torah Ohr has incompatible splits.
CHABAD = (
    ("sefaria-tc-703190ba1df2-he", "sefaria-tc-5cd57512ac01-en", 1623),
    ("sefaria-tc-703190ba1df2-he", "sefaria-tc-6feec47b9393-en", 40),
    ("sefaria-tc-544f70072486-he", "sefaria-tc-ff64123df486-en", 6),
    ("sefaria-tc-f2cf82c8728e-he", "sefaria-tc-c5ba1dec6a3e-en", 3),
)

# Exact source labels from the lexical audit, excluding ties, displacements,
# short passages, repeated numbers and qualified labels. Never expand ranges.
KAUFMANN = {
    "mishnah-berakhot": "1.1 1.5 2.1 2.3 2.4 2.5 2.6 2.7 3.4 3.5 3.6 4.1 4.2 4.3 4.4 4.5 5.1 5.4 5.5 6.1 6.2 6.5 6.6 6.7 6.8 7.3 7.5 8.1 8.6 8.8 9.2 9.5",
    "mishnah-peah": "1.2 2.1 2.2 2.3 2.4 2.5 2.6 3.2 3.6 3.8 4.1 4.6 4.9 4.11 5.2 5.3 5.4 5.6 5.7 5.8 6.2 6.4 6.5 6.6 6.9 7.1 7.2 8.2 8.5 8.6 8.7",
    "mishnah-demai": "2.2 2.3 3.2 3.5 3.6 4.1 4.2 4.3 4.5 4.6 5.1 5.4 5.6 5.7 5.10 6.1 6.2 6.3 6.4 6.6 6.7 6.8 6.9 7.1 7.2 7.4 7.5 7.7 7.8",
    "mishnah-kilayim": "1.5 1.6 1.7 1.8 2.1 2.2 2.3 2.4 2.8 2.9 2.11 3.1 3.5 3.6 4.1 4.2 4.5 4.6 4.7 4.8 4.9 5.1 5.2 5.4 5.6 5.8 6.2 6.3 6.5 6.6 6.7 6.8 6.9 7.1 7.2 7.3 7.4 7.5 7.6 7.8 8.2 8.3 8.4 9.1 9.8",
    "mishnah-sheviit": "1.7 2.6 3.3 3.6 3.7 3.9 3.10 4.5 4.8 4.9 5.1 5.3 5.9 6.1 6.6 8.3 8.4 8.6 8.9 8.10 9.3 9.5 10.2 10.3 10.6 10.7 10.8",
    "mishnah-terumot": "1.1 1.2 1.3 1.5 1.10 2.1 2.2 2.3 2.4 3.2 3.3 3.4 3.5 3.6 3.7 4.1 4.6 4.7 4.8 4.9 4.11 5.1 5.2 5.3 5.4 5.5 5.6 5.7 5.8 6.2 6.3 6.4 6.5 7.3 7.4 8.1 8.9 8.10 8.11 9.1 9.2 9.3 9.6 10.1 10.6 10.8 10.9 10.11 11.1 11.3 11.6 11.10",
    "mishnah-maasrot": "1.5 1.7 2.2 2.5 2.6 3.1 3.2 3.5 3.8 3.10 4.3 4.5 5.3 5.4 5.5 5.6",
    "mishnah-maaser-sheni": "1.2 1.7 2.2 2.5 2.7 3.2 3.5 3.6 3.7 3.10 3.11 3.12 4.3 4.7 4.12 5.4 5.7 5.9 5.10 5.11 5.12 5.13 5.14",
    "mishnah-challah": "1.2 1.8 2.4 2.7 3.7 3.10 4.2 4.3 4.4 4.6 4.9",
    "mishnah-orlah": "1.2 1.3 2.1 2.2 2.3 2.4 2.10 2.11 2.12 2.13 2.14 3.1 3.2 3.3 3.5 3.6 3.8 3.9",
    "mishnah-bikkurim": "1.1 1.3 1.4 1.6 1.7 2.5 2.6 2.7 2.8 2.9 2.11 3.7 3.9",
    "mishnah-shabbat": "1.1 1.3 2.2 2.3 2.4 2.5 3.5 3.6 5.2 6.7 6.9 8.7 9.2 9.3 9.4 10.6 11.3 11.4 11.5 11.6 12.1 12.2 13.7 16.8 17.1 19.1 19.6 20.1 20.2 20.4 21.2 22.4 23.1 23.2 23.4 23.5 24.2 24.4",
    "mishnah-eruvin": "1.1 1.2 1.3 2.4 2.6 3.2 3.6 3.8 4.3 4.4 4.5 4.7 4.9 4.11 5.1 5.4 6.1 6.2 6.3 6.9 7.1 7.4 7.5 7.6 7.7 7.10 8.1 8.5 8.11 9.2 9.4 10.1 10.3 10.6 10.8 10.9 10.12 10.15",
    "mishnah-pesachim": "1.1 1.2 1.7 3.6 3.8 4.2 4.9 5.1 5.2 5.3 5.4 5.8 6.4 7.1 7.5 7.7 7.10 7.11 7.12 7.13 8.2 8.5 8.8 9.1 9.5 9.7 9.8 10.2",
    "mishnah-shekalim": "2.4 3.2 4.2 4.4 5.3 5.4 5.5 6.2 6.5 6.6 7.1 7.4 8.3",
    "mishnah-yoma": "1.1 1.2 1.3 1.4 1.5 1.6 2.5 2.6 3.1 3.4 3.11 4.1 4.2 4.5 4.6 5.1 5.3 8.1 8.5 8.6 8.7 8.9",
    "mishnah-sukkah": "1.2 1.3 2.6 3.4 3.12 4.3 5.1 5.8",
    "mishnah-beitzah": "1.2 1.3 1.4 1.5 1.6 1.8 1.10 2.1 2.2 2.4 2.5 2.7 3.4 3.5 3.7 3.8 4.4 4.5 4.6 4.7",
    "mishnah-rosh-hashanah": "1.1 1.5 1.6 1.7 1.9 2.3 2.4 2.6 2.8 2.9 3.6 3.7 4.1 4.3 4.4 4.5 4.8",
    "mishnah-ta-anit": "1.1 1.2 1.3 2.4 2.5 2.7 2.9 2.10 3.1 3.3 3.4 3.5 3.6 3.7 3.8 4.1 4.3 4.5 4.8",
    "mishnah-megillah": "1.2 1.5 1.7 1.8 1.9 1.10 1.11 2.3 3.2 3.6 4.5 4.6 4.7",
    "mishnah-moed-katan": "1.3 1.4 1.5 1.6 2.2 2.3 2.4 3.2 3.4 3.5 3.6 3.8 3.9",
    "mishnah-chagigah": "1.2 1.6 2.1 2.3 2.7 3.2 3.6 3.7",
    "mishnah-yevamot": "1.1 1.2 2.1 2.2 2.5 2.6 2.8 2.9 3.7 4.4 4.7 4.8 4.11 4.12 5.1 5.2 5.3 5.4 5.5 5.6 6.1 6.2 6.3 6.4 6.5 6.6 7.1 7.2 7.4 7.5 7.6 8.3 8.5 9.2 9.3 9.4 9.5 9.6 10.3 10.5 10.7 10.8 10.9 11.3 11.4 11.6 12.3 12.4 12.6 13.1 13.2 13.3 13.4 13.8 13.9 13.10 13.11 13.12 14.1 14.2 14.3 14.4 14.7 14.9 15.1 15.4 15.5 15.8 15.9 15.10 16.1 16.2 16.6",
    "mishnah-ketubot": "1.1 1.6 1.7 1.8 2.1 2.4 2.5 2.7 2.9 3.1 3.3 3.7 3.8 3.9 4.5 4.6 5.1 5.2 5.9 6.2 6.4 6.5 6.6 6.7 7.3 7.5 7.6 7.7 7.8 7.9 8.4 8.5 8.7 9.4 9.5 9.8 11.2 11.3 12.3 13.1 13.2 13.3 13.7 13.8 13.9",
    "mishnah-nedarim": "1.1 1.3 3.1 3.3 3.5 3.7 3.11 4.3 4.4 4.5 4.6 5.2 5.5 6.7 7.2 7.9 8.1 8.2 8.3 8.4 8.5 8.6 9.1 9.2 9.3 10.2 10.3 10.4 10.5 10.6 10.7 10.8 11.3 11.4 11.5 11.7 11.9 11.10 11.11 11.12",
    "mishnah-nazir": "1.1 1.5 1.7 2.1 2.2 2.3 2.4 2.5 2.6 2.9 2.10 3.2 3.6 3.7 4.2 4.3 4.5 4.7 5.1 5.2 5.4 5.5 6.3 6.7 6.8 6.9 6.10 6.11 7.3 7.4 8.1 9.2 9.5",
    "mishnah-sotah": "1.1 1.3 1.5 1.6 1.7 1.8 1.9 2.1 2.2 3.4 3.5 3.6 3.7 4.4 5.1 5.5 6.4 7.5 7.6 7.7 8.2 8.3 8.4 9.3 9.7 9.8 9.14",
    "mishnah-gittin": "1.2 1.6 2.6 2.7 3.3 3.5 4.1 4.2 4.4 4.8 4.9 5.5 5.9 6.1 6.2 6.3 6.5 6.6 7.1 7.5 7.6 7.8 7.9 8.6 8.7 8.9 9.2 9.4 9.6",
    "mishnah-kiddushin": "1.1 1.2 1.3 1.6 2.1 2.3 2.4 2.5 3.1 3.3 3.7 3.8 3.10 3.11 3.12 3.13 4.2 4.4 4.6 4.9 4.10 4.11",
    "mishnah-bava-kamma": "1.1 2.1 2.2 2.3 2.5 2.6 3.3 3.6 3.7 3.8 3.9 3.11 4.2 4.5 4.7 4.8 4.9 5.1 5.4 5.6 5.7 6.4 6.5 7.1 7.2 7.4 7.5 7.6",
    "mishnah-bava-metzia": "1.1 1.3 1.4 1.5 1.6 1.7 2.7 2.8 2.9 3.1 3.4 3.5 3.10 4.2 4.11 4.12 5.3 5.9 7.1 7.3 7.4 7.6 7.7 7.8 8.1 8.2 8.3 8.4 8.5 8.8 8.9 9.6 9.7 9.11 10.2 10.3 10.5",
    "mishnah-bava-batra": "1.3 1.4 1.5 2.1 2.2 2.7 2.14 3.3 3.6 3.7 3.8 4.1 4.4 4.5 5.1 5.2 5.4 5.5 5.7 5.10 5.11 6.4 6.5 6.6 8.3 8.4 8.6 8.8 9.1 9.2 9.3 9.5 9.6 9.8 9.9 10.1 10.3 10.4 10.5",
    "mishnah-sanhedrin": "1.1 1.2 1.4 2.1 2.2 2.5 3.2 3.4 3.5 3.8 4.1 5.4 5.5 6.3 6.4 7.2 7.6 7.9 7.10 8.1 8.2 8.6 9.1 9.2 10.1 10.2 11.1 11.4 11.5 11.6",
    "mishnah-makkot": "1.2 1.4 1.6 1.8 1.9 1.10 2.1 2.3 2.4 2.7 2.8 3.1 3.2 3.3 3.4 3.7 3.8 3.10 3.12 3.13 3.16",
    "mishnah-shevuot": "1.1 1.2 1.3 1.6 1.7 2.2 3.3 3.4 3.9 4.1 4.3 4.5 4.6 4.7 4.8 4.9 4.10 4.11 5.2 5.3 5.4 5.5 6.1 6.4 6.7 7.1 7.3 7.5 7.6 7.7 8.1 8.2 8.3 8.4 8.5 8.6",
    "mishnah-eduyot": "1.1 1.4 1.5 1.13 2.2 2.3 2.8 2.10 3.1 3.2 3.3 3.4 3.6 3.7 3.12 4.4 4.6 4.11 4.12 6.1 6.2 6.3 7.2 7.5 7.6 8.2 8.6 8.7",
    "mishnah-avodah-zarah": "1.9 2.2 3.1 3.2 3.4 3.5 3.8 4.5 4.8 4.9 4.10 4.12 5.1 5.8 5.9",
    "mishnah-pirkei-avot": "1.1 1.2 1.3 2.1 2.4 2.7 2.9 2.12 2.13 3.2 3.3 3.17 4.1 4.11 4.12 4.13 4.18 4.22 5.4 5.6 5.7 5.10 5.11 5.14 5.16 5.18 5.20 5.21 6.1 6.2 6.3 6.4 6.5 6.6 6.8 6.9 6.10 6.11",
    "mishnah-horayot": "1.1 1.2 1.3 1.5 2.1 2.4 2.6 3.1 3.2 3.3 3.5",
    "mishnah-zevachim": "1.1 1.3 1.4 2.1 2.2 2.3 2.4 2.5 3.1 3.3 3.6 4.2 4.6 5.1 5.2 5.3 5.4 5.5 5.6 5.7 5.8 6.2 6.3 6.4 6.5 6.7 7.1 7.2 7.4 7.5 8.2 8.3 8.5 8.6 8.7 8.8 8.10 8.12 9.1 9.2 9.3 9.4 9.5 9.6 9.7 10.2 10.3 10.4 10.5 10.8 11.1 11.2 11.3 11.4 11.5 11.6 11.7 12.1 12.2 12.3 12.6 13.1 13.2 13.8 14.1 14.2 14.4 14.5 14.7 14.8 14.10",
    "mishnah-menachot": "1.1 1.4 2.1 2.2 3.1 3.3 3.4 3.7 4.1 4.3 4.4 5.1 5.2 5.4 5.9 6.2 6.5 7.3 7.4 7.5 8.2 8.3 8.4 8.5 8.6 8.7 9.1 9.6 9.7 9.8 9.9 10.5 10.9 11.2 11.3 11.4 11.5 11.6 13.8 13.9",
    "mishnah-chullin": "1.1 2.3 2.8 2.10 3.6 4.3 4.4 4.5 5.4 5.5 6.6 7.3 7.4 8.2 9.6 12.2 12.4",
    "mishnah-bekhorot": "1.2 1.3 1.4 1.6 1.7 2.5 2.6 2.7 2.8 2.9 3.4 4.5 4.6 4.10 5.2 5.3 5.4 5.5 5.6 6.1 6.4 6.6 6.9 6.10 7.5 8.1 8.2 8.3 8.4 8.5 8.6 8.8 8.9 8.10 9.1 9.2 9.5 9.8",
    "mishnah-arakhin": "1.2 1.4 2.1 2.2 2.5 3.3 3.5 4.1 4.2 4.4 5.1 5.4 5.5 6.2 6.5 7.2 7.3 7.4 7.5 8.6 9.1 9.2 9.3 9.5 9.6 9.8",
    "mishnah-temurah": "1.1 1.2 1.5 1.6 2.1 3.1 3.2 3.4 3.5 4.1 4.2 4.3 4.4 5.1 5.6 6.4 6.5 7.2 7.3 7.6",
    "mishnah-keritot": "1.1 1.2 1.3 1.4 1.5 1.6 2.2 2.3 2.6 3.1 3.4 3.5 3.6 3.7 3.10 4.1 4.2 4.3 5.3 5.7 6.1 6.2 6.3 6.5 6.6 6.8 6.9",
    "mishnah-meilah": "1.1 1.2 1.4 3.4 3.7 3.8 4.1 5.1 5.3 6.1 6.3 6.4 6.5 6.6",
    "mishnah-tamid": "1.1 1.4 2.2 3.1 3.2 3.3 3.4 3.7 3.8 3.9 4.1 4.2 4.3 5.2 5.3 5.4 5.6 6.1 6.2 6.3 7.1 7.2 7.3",
    "mishnah-middot": "1.1 1.2 1.3 1.4 1.5 1.7 2.1 2.2 2.3 3.1 3.3 3.7 4.1 4.2 4.3 5.1 5.2 5.3 5.4",
    "mishnah-kinnim": "2.1 2.2 2.3 2.5 3.3 3.4 3.5 3.6",
    "mishnah-kelim": "1.3 1.5 1.9 2.4 2.5 3.3 3.4 4.1 4.4 5.1 5.5 5.6 5.7 5.8 6.1 6.2 7.2 7.6 8.5 8.6 8.7 8.8 8.9 8.11 9.2 9.3 9.4 9.7 10.2 10.3 10.7 10.8 11.7 11.9 12.6 14.6 14.8 15.4 16.1 16.5 17.6 17.7 17.8 17.15 17.17 18.2 18.5 18.6 18.8 19.1 19.2 19.10 20.3 20.5 22.5 24.4 24.7 24.8 25.1 25.8 26.2 26.3 26.5 26.6 26.7 27.2 27.3 27.4 27.5 27.7 28.1 28.3 28.5",
    "mishnah-oholot": "1.2 1.3 2.7 3.1 3.2 3.3 3.4 3.5 3.7 5.1 5.2 5.5 6.2 6.3 6.5 7.1 7.3 7.4 7.5 7.6 8.5 8.6 9.1 9.2 9.3 9.4 9.5 9.6 9.7 9.8 9.9 9.12 9.13 9.14 9.15 9.16 10.4 11.4 11.8 12.5 12.8 13.2 13.3 13.4 13.5 13.6 14.3 14.5 14.6 14.7 15.1 15.3 15.8 15.10 16.2 16.3 16.4 16.5 17.2 18.2 18.3 18.4 18.5 18.6 18.7",
    "mishnah-negaim": "1.1 1.2 1.3 1.5 1.6 2.1 2.3 3.2 3.4 3.6 4.3 4.4 4.5 4.6 4.7 4.11 5.1 5.4 5.5 6.1 6.2 6.4 6.6 7.2 7.4 7.5 8.1 8.2 8.3 8.7 8.10 9.2 9.3 10.2 10.4 10.8 11.5 11.6 11.9 11.10 12.2 12.6 12.7 13.1 13.3 13.9 13.10 13.11 14.2 14.3 14.4 14.5 14.7 14.8 14.9 14.10 14.11 14.12",
    "mishnah-parah": "1.1 1.2 1.3 2.1 2.3 3.1 3.3 3.8 3.9 3.11 4.2 4.3 5.4 5.5 5.7 6.1 6.2 6.3 6.4 7.1 7.2 7.3 7.4 7.6 7.7 7.8 7.10 7.11 7.12 8.7 8.8 9.1 9.2 9.5 9.6 9.8 10.1 11.2 11.3 11.4 11.6 11.7 12.1 12.3 12.11",
    "mishnah-tahorot": "2.1 2.6 3.3 3.6 3.7 4.1 4.4 4.5 4.6 4.9 4.10 4.12 4.13 5.3 5.4 5.5 5.7 5.8 5.9 6.1 6.2 6.7 6.8 6.9 7.1 7.2 7.4 7.6 7.7 7.8 8.2 8.3 8.4 8.5 8.6 9.8 9.9 10.1 10.6 10.7",
    "mishnah-mikvaot": "1.2 1.3 1.5 1.6 1.7 2.6 2.7 2.8 2.9 3.2 4.2 5.1 5.3 5.4 6.3 6.7 6.10 7.1 7.3 7.4 7.5 7.6 7.7 8.4 9.3 9.5 9.6 10.1 10.5",
    "mishnah-niddah": "1.1 1.4 2.1 2.4 2.5 3.1 3.2 3.3 4.2 4.7 5.5 5.9 6.1 6.4 6.8 6.9 6.10 6.14 7.2 9.1 9.6 10.1 10.4",
    "mishnah-makhshirin": "2.3 2.4 4.8 5.10 5.11 6.4 6.6 6.8",
    "mishnah-zavim": "1.1 1.2 1.3 1.4 1.6 2.2 2.4 3.1 3.2 4.1 4.6 5.1 5.4 5.7 5.10",
    "mishnah-tevul-yom": "2.1 2.2 2.7 4.2 4.4 4.5 4.7",
    "mishnah-yadayim": "1.1 1.2 2.3 3.4 4.2 4.3 4.5",
    "mishnah-oktzin": "1.1 2.1 2.6 2.8 3.3",
}


def read(name):
    raw = (TOOL / (name + ".json")).read_bytes()
    if name in PINS and hashlib.sha256(raw).hexdigest() != PINS[name]:
        raise ValueError(f"review navigation evidence for changed {name}")
    return json.loads(raw)


def lexical_evidence(report, romm):
    """Extract the approved subset of the full audit, refusing ambiguous keys."""
    summary = read("kaufmann_romm_audit")
    counts = defaultdict(Counter)
    refs = defaultdict(list)
    if report["kaufmann_source_sha256"] != summary["kaufmann_source_sha256"]:
        raise ValueError("unexpected Kaufmann source")
    for e in report["entries"]:
        work = e["work"]
        counts[work][e["status"]] += 1
        if e["status"] != LEXICAL:
            continue
        ref = e["source_ref"]
        if (e["romm_edition"] != romm[work] or not e["same_ref"] or e["best_romm_ref"] != ref
                or e["score"] < .76 or e["shorter_coverage"] < .82 or e["margin"] < .12
                or ref in refs[work]):
            raise ValueError(f"invalid lexical evidence {work} {ref}")
        refs[work].append(ref)
    if counts != summary["by_work"]:
        raise ValueError("unexpected Kaufmann audit totals")
    return {work: " ".join(values) for work, values in refs.items()}


def check_chabad(original_root, chabad_root):
    """Reproduce the exact-schema and unique-path checks for the four pairs."""
    sources = {r["id"]: (root, r) for name, root in (
        ("torahcloud_editions", original_root), ("chabadtext_witnesses", chabad_root))
        for r in read(name)["works"]}

    def load(edition):
        root, row = sources[edition]
        leaves = checked_leaves(root, row)
        if len(set(map(reader_ref, leaves))) != len(leaves):
            raise ValueError("ambiguous path in " + edition)
        return json.loads((root / row["path"]).read_bytes())["schema"], leaves

    for a, b, count in CHABAD:
        he_schema, hebrew = load(a)
        en_schema, english = load(b)
        if (not he_schema or he_schema != en_schema or len(english) != count
                or not english.keys() <= hebrew.keys()):
            raise ValueError("Chabad source paths differ in " + b)
        for path in english:
            for text, letters in ((english[path], "[A-Za-z]"), (hebrew[path], "[א-ת]")):
                if not re.search(letters, html.unescape(re.sub(r"<[^>]*>", "", text))):
                    raise ValueError("empty Chabad source text at " + reader_ref(path))


def reader(row):
    """Use the exact reader ID and version conventions in the two indexes."""
    version = row["version"]
    if row.get("provider") == "dicta":
        prefix = "otzar-dicta"
        version += " · pointed" if row["pointed"] else " · unpointed"
    elif row.get("provider") == "opensiddur":
        prefix = "otzar-etext-b"
    else:
        prefix = "judaica-etext-" + row["tier"].lower()
    version = re.sub(r"[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+", " ", version).strip()
    return prefix + "." + row["id"], (row["author"] + "/" + row["work"], version, row["language"])


def rules(kaufmann_audit=None):
    original = read("torahcloud_editions")["works"]
    witnesses = read("judaica_witnesses")["works"]
    chabad = read("chabadtext_witnesses")["works"]
    ocr = read("tc_dicta_ocr_editions")["works"]
    rows = original + witnesses + chabad + ocr + read("tc_supplement")["works"]
    osp = []
    if (TOOL / "otzar_next_revision.json").exists():
        # Same immutable publication gate as the reader; reject mismatched receipts.
        visible = {r[0] for r in otzar_index.rows("otzar-etext-b")}
        osp = [r for r in read("otzar_next_editions")["works"] if r["provider"] == "opensiddur"]
        if any(reader(r)[0] not in visible for r in osp):
            osp = []  # never offer a link to a held edition
        rows += osp
    by_id = {r["id"]: r for r in rows}
    ids = {r["id"]: reader(r)[0] for r in rows}
    # Include groups even when no pair is eligible, so the reader suppresses
    # fallback positional guesses for unapproved combinations of editions.
    editions = dict(map(reader, rows))
    if len(by_id) != len(rows) or len(editions) != len(rows):
        raise ValueError("duplicate edition")
    for key, (edition, _) in approved_otzar_bible(TOOL).items():
        if key in editions:raise ValueError("duplicate Otzar Bible edition")
        editions[key] = edition
    held = holds(TOOL)
    blocked = {r["id"] for r in rows if pinned_held(held, ids[r["id"]], r)}
    pairs = {}

    def add(left, right, method="source-ref", refs=()):
        # Keep the group guard, but withhold links for quarantined editions
        # even if a copy is already installed.
        if left in blocked or right in blocked:
            return
        a, b = sorted((ids[left], ids[right]))
        key = a + "|" + b
        if a == b or editions[a][0] != editions[b][0] or key in pairs:
            raise ValueError("ambiguous edition pair " + key)
        if ((method == "source-ref") == bool(refs) or len(set(refs)) != len(refs)
                or any(not ref or "\n" in ref or "\r" in ref for ref in refs)):
            raise ValueError("invalid reference list " + key)
        pairs[key] = (method, "\n".join(refs))

    if osp:
        from otzar_opensiddur import validate as validate_osp
        for r in osp:
            validate_osp(r)
            if r["source_structure"]["parallel_row_group"] != "opensiddur-34705" or r["source_structure"]["source_rows"] != 7:
                raise ValueError("unapproved editorial row correspondence")
        if {r["id"] for r in osp} != {"opensiddur-34705-arc", "opensiddur-34705-en"} or len(osp) != 2:
            raise ValueError("unexpected Open Siddur edition group")
        add("opensiddur-34705-arc", "opensiddur-34705-en")

    for audit in ("torahcloud_alignment_audit", "torahcloud_tractate_alignment_audit"):
        for pair in read(audit)["pairs"]:
            if (not pair["same_section_names"] or pair["common_reference_paths"] <= 0
                    or pair["review_status"] != "unreviewed-structural-candidates"):
                continue
            for side in ("left", "right"):
                row = by_id[pair[side]]
                if (row["title"] != pair["title"] or row["language"] != pair[side + "_language"]
                        or row["nonempty_segments"] != pair[side + "_segments"]):
                    raise ValueError("audit edition mismatch " + pair[side])
            add(pair["left"], pair["right"])

    romm = {r["work"]: r["id"] for r in original
            if r.get("base_reader_id", "").startswith("sefaria.mishnah.")}
    kaufmann = {r["work"]: r["id"] for r in witnesses if r.get("kind") == "kaufmann-docx"}
    if kaufmann_audit and lexical_evidence(json.loads(kaufmann_audit.read_bytes()), romm) != KAUFMANN:
        raise ValueError("Kaufmann evidence does not reproduce")
    if romm.keys() != kaufmann.keys() or romm.keys() != KAUFMANN.keys():
        raise ValueError("unexpected Mishnah work list")
    summary = read("kaufmann_romm_audit")["by_work"]
    for work, labels in KAUFMANN.items():
        refs = labels.split()
        if (len(refs) != summary[work][LEXICAL]
                or any(not re.fullmatch(r"[1-9][0-9]*\.[1-9][0-9]*", ref) for ref in refs)):
            raise ValueError("invalid lexical references " + work)
        add(romm[work], kaufmann[work], "lexical-ref", refs)

    reviewed = read("judaica_passage_review")
    decisions = {(a, b): d for a, b, d in REVIEWS}
    if reviewed["registry_sha256"] != PINS["judaica_witnesses"] or len(reviewed["pairs"]) != len(decisions):
        raise ValueError("unexpected passage review")
    for pair in reviewed["pairs"]:
        a, b = (pair["editions"][lang]["id"] for lang in ("he", "en"))
        refs = [p["reader_ref"] for p in pair["passages"] if p["decision"] == "candidate"]
        if refs != [reader_ref(path) for path, (kind, _) in decisions[a, b].items() if kind == "candidate"]:
            raise ValueError("passage review does not match the recorded decisions")
        add(a, b, "review-candidate", refs)

    for a, b, n in CHABAD:
        if by_id[b]["nonempty_segments"] != n:
            raise ValueError("Chabad coverage changed")
        add(a, b)

    evidence = read("chabad_passage_review")
    if (evidence["edition_sha256"] != {key: by_id[key]["sha256"] for key in ch.DIGESTS}
            or evidence["torah_ohr"]["candidates"] != list(ch.TORAH_REFS)
            or [(d["kehot"], d["wiki_first"], d["wiki_last"], d["paragraphs"])
                for d in evidence["derekh"]["spans"]] !=
               [(a, b[0], b[-1], len(b)) for a, b in ch.DEREKH_SPANS]):
        raise ValueError("Chabad review differs from the installed editions")
    add(ch.TORAH_HE, ch.TORAH_EN, "review-candidate", ch.TORAH_REFS)
    add(ch.KEHOT, ch.WIKI, "lexical-group", [k for k, _ in ch.DEREKH_SPANS])

    supplement = read("tc_supplement_paths")
    if any(PINS[name] != digest for name, digest in supplement["registry_sha256"].items()):
        raise ValueError("supplement registry mismatch")
    for item in supplement["pairs"]:
        excluded = item["excluded_refs"]
        if (not item["same_schema"] or item["candidate_paths"] <= 0
                or item["common_reference_paths"] != item["candidate_paths"] + len(excluded)
                or item["safe_literal"] != (not excluded)
                or item["safe_with_exclusions"] != bool(excluded)):
            raise ValueError("review supplement path exclusions")
        add(item["left"], item["right"], "source-except" if excluded else "source-ref", excluded)

    for plain in ocr:
        if plain["pointed"]:
            continue
        pointed = by_id["dicta-" + plain["provider_id"] + "-pointed"]
        if (not pointed["pointed"] or any(plain[k] != pointed[k] for k in (
                "provider_id", "source_id", "first_source_page", "last_source_page",
                "source_pages", "missing_page_numbers"))
                or any(r["equal_hebrew_letter_pages"] != r["source_pages"] for r in (plain, pointed))):
            raise ValueError("unverified OCR page correspondence")
        add(plain["id"], pointed["id"])
    return editions, pairs


def dart_string(value):
    return json.dumps(value, ensure_ascii=False).replace("$", r"\$")


def generate(kaufmann_audit=None):
    editions, pairs = rules(kaufmann_audit)
    lines = ["// Generated by tool/generate_judaica_navigation.py. Do not edit.",
             "// dart format off", "part of 'parallel_navigation.dart';"]
    for name, entries, types in (("Editions", editions, "String, String, String"),
                                 ("Pairs", pairs, "String, String")):
        lines.extend(["", f"const Map<String, ({types})> _judaica{name} = {{"])
        for key, fields in sorted(entries.items()):
            lines.append(f"  {dart_string(key)}: ({', '.join(map(dart_string, fields))}),")
        lines.append("};")
    lines += ["", "const Map<String, (String, String, String)> _otzarBibleLinks = {"]
    for key, (_, fields) in sorted(approved_otzar_bible(TOOL).items()):
        lines.append(f"  {dart_string(key)}: ({', '.join(map(dart_string, fields))}),")
    lines.append("};")
    lines += ["", f"const _kehotId = {dart_string('judaica-etext-b.' + ch.KEHOT)};",
              "const _derekhSpans = <String, List<String>>{"]
    for ref, group in ch.DEREKH_SPANS:
        lines.append("  " + dart_string(ref) + ": [" + ", ".join(map(dart_string, group)) + "],")
    lines.append("};")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--kaufmann-audit", type=Path)
    parser.add_argument("--chabad-payloads", nargs=2, type=Path, metavar=("ORIGINAL", "CHABAD"))
    args = parser.parse_args()
    if args.chabad_payloads:
        check_chabad(*args.chabad_payloads)
    output = generate(args.kaufmann_audit)
    if args.check:
        if output != OUTPUT.read_text(encoding="utf-8"):
            raise SystemExit("stale " + str(OUTPUT))
    else:
        OUTPUT.write_text(output, encoding="utf-8")
