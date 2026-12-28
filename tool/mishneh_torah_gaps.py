#!/usr/bin/env python3
"""Take the sections of the Mishneh Torah that Sefaria's copy lacks from Hebrew Wikisource, where that copy is from.

    python3 tool/mishneh_torah_gaps.py FOLDER

Writes packages/folio_import/lib/src/mishneh_torah_gaps.g.dart. FOLDER keeps the downloads: Wikimedia's dump of Hebrew
Wikisource (520 MB, CC BY-SA) and Sefaria's files. Needs pyarrow. The dump leaves out what comes from templates, so read the
sections before you add a treatise here.
"""
from __future__ import annotations

import json
import os
import re
import sys
import urllib.request

import pyarrow.compute as pc
import pyarrow.parquet as pq

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../packages/folio_import/lib/src/mishneh_torah_gaps.g.dart")
REVISION = "f31a033f5f3d2107b3e864e578710df104a00baa"
DUMP = f"https://huggingface.co/datasets/wikimedia/wikisource/resolve/{REVISION}/20231201.he/train-0000%d-of-00003.parquet"

# The treatises with gaps, and their names at Wikisource.
TREATISES = {
    "Divorce": "גירושין", "Levirate Marriage and Release": "יבום וחליצה", "Virgin Maiden": "נערה בתולה",
    "Forbidden Intercourse": "איסורי ביאה", "Vows": "נדרים", "Appraisals and Devoted Property": "ערכים וחרמין",
    "Other Sources of Defilement": "שאר אבות הטומאות", "Damages to Property": "נזקי ממון",
    "One Who Injures a Person or Property": "חובל ומזיק", "Creditor and Debtor": "מלווה ולווה",
}
# In these, sections are lost between others, so those after them have wrong numbers. They are taken as a whole.
SHIFTED = {("Appraisals and Devoted Property", 8), ("Forbidden Intercourse", 17)}

VALUES = dict(zip("אבגדהוזחטיכלמנסעפצקרשת", [*range(1, 10), *range(10, 100, 10), 100, 200, 300, 400]))


def number(letters: str) -> int:
    return sum(VALUES.get(c, 0) for c in letters)


def fetch(folder: str, name: str, url: str) -> str:
    path = os.path.join(folder, name)
    if not os.path.exists(path):
        urllib.request.urlretrieve(url, path + ".part")
        os.rename(path + ".part", path)
    return path


def pages(folder: str) -> dict[tuple[str, int], dict[int, str]]:
    """The sections of each chapter at Wikisource."""
    names, out = {f'רמב"ם הלכות {hebrew}': name for name, hebrew in TREATISES.items()}, {}
    for i in range(3):
        file = pq.ParquetFile(fetch(folder, f"p{i}.parquet", DUMP % i))
        for group in range(file.num_row_groups):
            if not pc.any(pc.starts_with(file.read_row_group(group, columns=["title"])["title"], 'רמב"ם הלכות ')).as_py():
                continue
            for page in file.read_row_group(group, columns=["title", "text"]).to_pylist():
                treatise, _, chapter = page["title"].rpartition(" ")
                if treatise not in names:
                    continue
                parts = re.split(r"(?m)^\s*הלכה ([א-ת\"']+)\s*$", page["text"])
                sections = {number(n): " ".join(text.split()) for n, text in zip(parts[1::2], parts[2::2])}
                out[names[treatise], number(chapter)] = sections
    if lost := [name for name in TREATISES if not any(treatise == name for treatise, _ in out)]:
        raise SystemExit(f"Not in the dump: {lost}")
    return out


def main(folder: str) -> None:
    wikisource, rows = pages(folder), []
    with open(os.path.join(HERE, "sefaria_talmud_works.json"), encoding="utf-8") as f:
        snapshot = json.load(f)
    files = {name: file["path"] for w in snapshot["works"] if w["collection"] == "mishneh-torah"
             for name, file in w["files"].items()}
    for name in TREATISES:
        with open(fetch(folder, f"{name}.json", snapshot["files"] + files[name]), encoding="utf-8") as f:
            text = json.load(f)["text"]
        chapters = {chapter for treatise, chapter in wikisource if treatise == name}
        for chapter in sorted(chapters):
            here = text[chapter - 1] if chapter <= len(text) else []
            for section, words in sorted(wikisource[name, chapter].items()):
                missing = section > len(here) or not here[section - 1].strip()
                if words and (missing or (name, chapter) in SHIFTED):
                    rows.append(f"{name}\t{chapter}\t{section}\t{words}")
    assert not any("'''" in r for r in rows)
    with open(OUT, "w", encoding="utf-8") as f:
        f.write("// Made by tool/mishneh_torah_gaps.py. Do not change by hand.\n//\n"
                "// Text: Hebrew Wikisource contributors, https://he.wikisource.org, CC BY-SA 4.0.\n\n"
                "/// Sections of Maimonides that Sefaria's copy lacks: treatise, chapter, section and text.\n"
                "const mishnehTorahGaps = r'''\n" + "\n".join(rows) + "\n''';\n")
    print(f"{len(rows)} sections, {sum(len(r.split()) for r in rows)} words")


if __name__ == "__main__":
    main(sys.argv[1])
