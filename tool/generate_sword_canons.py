"""Writes packages/folio_import/lib/src/sword_canons.g.dart: how many verses the
chapters of each book have in the canons of the SWORD Project. Its modules name
no verses, they only count them.

    git clone https://gitlab.com/tgc-dk/pysword.git
    python3 tool/generate_sword_canons.py pysword/pysword/canons.py

The numbers come from pysword (MIT), which read them from SWORD.
"""

import ast
import sys
from pathlib import Path

CODES = {
    "Gen": "GEN", "Exod": "EXO", "Lev": "LEV", "Num": "NUM", "Deut": "DEU", "Josh": "JOS",
    "Judg": "JDG", "Ruth": "RUT", "1Sam": "1SA", "2Sam": "2SA", "1Kgs": "1KI", "2Kgs": "2KI",
    "1Chr": "1CH", "2Chr": "2CH", "Ezra": "EZR", "Neh": "NEH", "Esth": "EST", "Job": "JOB",
    "Ps": "PSA", "Prov": "PRO", "Eccl": "ECC", "Song": "SNG", "Isa": "ISA", "Jer": "JER",
    "Lam": "LAM", "Ezek": "EZK", "Dan": "DAN", "Hos": "HOS", "Joel": "JOL", "Amos": "AMO",
    "Obad": "OBA", "Jonah": "JON", "Mic": "MIC", "Nah": "NAM", "Hab": "HAB", "Zeph": "ZEP",
    "Hag": "HAG", "Zech": "ZEC", "Mal": "MAL", "Matt": "MAT", "Mark": "MRK", "Luke": "LUK",
    "John": "JHN", "Acts": "ACT", "Rom": "ROM", "1Cor": "1CO", "2Cor": "2CO", "Gal": "GAL",
    "Eph": "EPH", "Phil": "PHP", "Col": "COL", "1Thess": "1TH", "2Thess": "2TH", "1Tim": "1TI",
    "2Tim": "2TI", "Titus": "TIT", "Phlm": "PHM", "Heb": "HEB", "Jas": "JAS", "1Pet": "1PE",
    "2Pet": "2PE", "1John": "1JN", "2John": "2JN", "3John": "3JN", "Jude": "JUD", "Rev": "REV",
    "Tob": "TOB", "Jdt": "JDT", "EsthGr": "ESG", "AddEsth": "ESG", "Wis": "WIS", "Sir": "SIR",
    "Bar": "BAR", "EpJer": "LJE", "PrAzar": "S3Y", "Sus": "SUS", "Bel": "BEL", "1Macc": "1MA",
    "2Macc": "2MA", "3Macc": "3MA", "4Macc": "4MA", "1Esd": "1ES", "2Esd": "2ES",
    "PrMan": "MAN", "AddPs": "PS2", "Odes": "ODA", "PssSol": "PSS", "EpLao": "LAO",
    "1En": "ENO", "AddDan": "DAG",
}

module = ast.parse(Path(sys.argv[1]).read_text(encoding="utf-8"))
canons = next(ast.literal_eval(n.value) for n in module.body if isinstance(n, ast.Assign))
usual = {b[1]: b[3] for t in ("ot", "nt") for b in canons["kjv"][t]}
out = [
    "// Made by tool/generate_sword_canons.py. Do not edit.",
    "",
    "/// The books of both testaments in each canon of SWORD, with the number of",
    "/// verses in each chapter. A book without numbers has those of `kjv`.",
    "const swordCanons = {",
]
for name, parts in canons.items():
    out.append(f"  '{name}': (")
    for part, books in parts.items():
        out.append("    '''")
        for _, osis, _, counts in books:
            same = name != "kjv" and usual.get(osis) == counts
            out.append(CODES[osis] + ("" if same else " " + " ".join(map(str, counts))))
        out[-1] += "''',"
    out.append("  ),")
out.append("};")
target = Path(__file__).parent.parent / "packages/folio_import/lib/src/sword_canons.g.dart"
target.write_text("\n".join(out) + "\n", encoding="utf-8")
