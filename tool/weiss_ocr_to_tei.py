#!/usr/bin/env python3
"""Turn Frankfurt PDF bookmarks and a complete set of Weiss OCR pages into TEI."""
import argparse
from collections import defaultdict
import csv
from dataclasses import dataclass
from difflib import SequenceMatcher
import gzip
import json
from pathlib import Path
import re
from statistics import median
import unicodedata
from xml.etree import ElementTree as ET

VOLUMES = (
    ("4089570", 329, 722, 76),
    ("4090303", 17, 328, 48),
    ("4090676", 15, 383, 54),
)
FRANKFURT = "https://sammlungen.ub.uni-frankfurt.de/freimann"
CREDIT = (
    "Moses Maimonides, Führer der Unschlüssigen, translated and annotated by Adolf Weiss "
    "(1849–1924), Leipzig: Felix Meiner, 1923–24. From the Leo Baeck Institute collection, "
    "digitized by Universitätsbibliothek Johann Christian Senckenberg, Frankfurt, "
    "with the Center for Jewish History, New York. OCR by CrispFolio."
)


@dataclass
class Line:
    text: str
    x: int
    end: int
    y: int
    size: float
    block: int
    paragraph: int


def outline(path, count):
    starts = []
    printed = {}
    for match in re.finditer(
        r'^([|+\-])\s+"(.*?)"\s+#page=(\d+)&', path.read_text(), re.M
    ):
        kind, text, page = match.groups()
        page = int(page)
        if kind != "|" and re.match(r"^.+? Kapitel\.", text):
            starts.append((page, text.split(" Kapitel.")[0] + " Kapitel"))
        if kind == "|" and re.fullmatch(r"Seite \d+", text):
            printed.setdefault(page, text.split()[1])
    if len(starts) != count:
        raise ValueError(
            f"{path.name}: expected {count} chapter bookmarks, found {len(starts)}"
        )
    return starts, printed


def ocr_lines(path):
    groups = defaultdict(list)
    with gzip.open(path, "rt", encoding="utf-8") as stream:
        page_width = None
        for row in csv.DictReader(stream, delimiter="\t", quoting=csv.QUOTE_NONE):
            if row["level"] == "1":
                page_width = int(row["width"])
            if row["level"] == "5" and row["text"].strip():
                key = tuple(int(row[k]) for k in ("block_num", "par_num", "line_num"))
                groups[key].append(row)
    if not page_width:
        raise ValueError(f"{path.name}: missing page width")
    lines = []
    for (block, para, _), words in groups.items():
        words.sort(key=lambda word: int(word["left"]))
        lines.append(
            Line(
                " ".join(word["text"].strip() for word in words),
                int(words[0]["left"]),
                max(int(w["left"]) + int(w["width"]) for w in words),
                min(int(w["top"]) for w in words),
                median(int(w["height"]) for w in words),
                block,
                para,
            )
        )
    return page_width, sorted(lines, key=lambda ln: (ln.y, ln.x))


def page_text(path):
    width, lines = ocr_lines(path)
    substantial = [
        ln for ln in lines if ln.end - ln.x > width * 0.33 and len(ln.text.split()) >= 5
    ]
    if not substantial:
        return lines, [], 0
    left = median(ln.x for ln in substantial)
    right = median(ln.end for ln in substantial)
    size = median(ln.size for ln in substantial[:14])
    by_block = defaultdict(list)
    for line in lines:
        by_block[line.block].append(line)
    note_blocks = {
        block
        for block, members in by_block.items()
        if members[0].y > substantial[0].y
        and median(line.size for line in members) < size * 0.87
        and members[0].y > substantial[0].y + 6 * size
    }
    body = []
    notes = []
    excluded = 0
    for ln in lines:
        # Keep centered short headings. Reject OCR leaking in from the facing leaf.
        if ln.x > right + width * 0.025 or ln.end < left - width * 0.025:
            excluded += 1
        elif ln is lines[0] and (
            re.fullmatch(r"[IVXLCDM\d ]+", ln.text)
            or (ln.text.isupper() and len(ln.text.split()) < 8)
        ):
            excluded += 1
        elif ln.block in note_blocks:
            notes.append(ln)
        else:
            body.append(ln)
    return body, notes, excluded


def normalized(text):
    text = unicodedata.normalize("NFKD", text.casefold())
    return "".join(ch for ch in text if ch.isalnum())


def spelled_heading(number):
    units = (
        "",
        "ein",
        "zwei",
        "drei",
        "vier",
        "fünf",
        "sechs",
        "sieben",
        "acht",
        "neun",
    )
    small = (
        "",
        "erstes",
        "zweites",
        "drittes",
        "viertes",
        "fünftes",
        "sechstes",
        "siebtes",
        "achtes",
        "neuntes",
        "zehntes",
        "elftes",
        "zwölftes",
        "dreizehntes",
        "vierzehntes",
        "fünfzehntes",
        "sechzehntes",
        "siebzehntes",
        "achtzehntes",
        "neunzehntes",
    )
    tens = {
        2: "zwanzig",
        3: "dreißig",
        4: "vierzig",
        5: "fünfzig",
        6: "sechzig",
        7: "siebzig",
    }
    if number < 20:
        ordinal = small[number]
    else:
        unit = number % 10
        ordinal = (units[unit] + "und" if unit else "") + tens[number // 10] + "stes"
    return ordinal.capitalize() + " Kapitel"


def heading_lines(body, titles):
    """Match printed headings only on the page named by Frankfurt's outline."""
    detected = []
    last = -1
    for title in titles:
        expected = normalized(title)
        expected_spellings = [expected]
        if match := re.match(r"^(\d+)\. Kapitel$", title):
            expected_spellings.append(normalized(spelled_heading(int(match[1]))))
        choices = []
        for i, line in enumerate(body):
            if i <= last or len(line.text.split()) > 7:
                continue
            actual = normalized(line.text)
            for spelling in expected_spellings:
                prefix = actual[: len(spelling)]
                ratio = SequenceMatcher(None, spelling, prefix).ratio()
                if (spelling[0].isdigit() and prefix == spelling) or (
                    not spelling[0].isdigit()
                    and len(prefix) >= len(spelling) - 2
                    and ratio >= 0.95
                ):
                    choices.append((ratio, -i))
        last = -max(choices)[1] if choices else last
        detected.append(last if choices else None)
    return detected


def reading(lines):
    pieces = []
    for ln in lines:
        text = ln.text
        if pieces and pieces[-1].endswith("-") and text[0].islower():
            pieces[-1] = pieces[-1][:-1] + text
        else:
            pieces.append(text)
    return " ".join(pieces)


def write_segment(chapter, lines):
    paragraphs = []
    for line in lines:
        if paragraphs and (paragraphs[-1][-1].block, paragraphs[-1][-1].paragraph) == (
            line.block,
            line.paragraph,
        ):
            paragraphs[-1].append(line)
        else:
            paragraphs.append([line])
    for group in paragraphs:
        ET.SubElement(chapter, "p").text = reading(group)


RUNNING_TITLE = re.compile(
    r"(?:\d{1,4}\s+)?(?:EINLEITUNG|VORWORT|MOSE BEN MAIMON|"
    r"[A-ZÄÖÜ]{4,36}\s+KAPITEL)(?:\s+[\w*]{1,4})?"
)


def remove_running_heads(body):
    """Clear page-edge furniture while preserving paragraph ordinals and page anchors."""
    removed = []
    for book in body.findall("div"):
        for section in book.findall("div"):
            page = ""
            opening = False
            number = 0
            for node in section:
                if node.tag == "pb":
                    page = node.get("n", "")
                    opening = True
                elif node.tag == "p":
                    number += 1
                    if not opening:
                        continue
                    value = " ".join((node.text or "").split())
                    printed = re.search(r" p\. (\d+)$", page)
                    page_number = printed and re.fullmatch(rf"{printed[1]}(?:\s*\*)?", value)
                    if len(node) or not (page_number or RUNNING_TITLE.fullmatch(value)):
                        opening = False
                        continue
                    removed.append({
                        "ref": f"{book.get('n')}.{section.get('n')}.{number}",
                        "page": page,
                        "text": value,
                    })
                    # The TEI importer counts empty paragraphs before skipping their text.
                    node.text = None
    return removed


def assemble(folder, tei, receipt, *, sample=None):
    root = ET.Element("TEI", {"xmlns": "http://www.tei-c.org/ns/1.0", "xml:lang": "de"})
    header = ET.SubElement(root, "teiHeader")
    file = ET.SubElement(header, "fileDesc")
    title = ET.SubElement(file, "titleStmt")
    ET.SubElement(title, "title").text = "Führer der Unschlüssigen"
    ET.SubElement(title, "author").text = "Moses Maimonides"
    resp = ET.SubElement(title, "respStmt")
    ET.SubElement(resp, "resp").text = "German translation and annotations"
    ET.SubElement(resp, "name").text = "Adolf Weiss"
    pub = ET.SubElement(file, "publicationStmt")
    ET.SubElement(pub, "p").text = "CrispFolio machine transcription draft"
    available = ET.SubElement(pub, "availability")
    ET.SubElement(
        available,
        "licence",
        target="https://creativecommons.org/publicdomain/mark/1.0/",
    ).text = "The original 1923–24 German translation is in the public domain."
    source = ET.SubElement(file, "sourceDesc")
    bibl = ET.SubElement(source, "bibl")
    ET.SubElement(bibl, "ref", target=f"{FRANKFURT}/content/titleinfo/4228387").text = (
        CREDIT
    )
    facsimile = ET.SubElement(root, "facsimile")
    body = ET.SubElement(ET.SubElement(root, "text"), "body")
    audit = {"status": "machine transcription draft", "volumes": [], "credit": CREDIT}
    for book, (volume, first, last, expected) in enumerate(VOLUMES, 1):
        if sample and book != sample[0]:
            continue
        starts, printed = outline(folder / f"{volume}.outline", expected)
        if sample:
            chapter_number = sample[1]
            first = starts[chapter_number - 1][0]
            last = starts[chapter_number][0] if chapter_number < expected else last
        headings = defaultdict(list)
        for chapter_number, (page, heading) in enumerate(starts, 1):
            headings[page].append((chapter_number, heading))
        missing = [
            page
            for page in range(first, last + 1)
            if not (folder / "ocr" / f"{volume}-{page:04}.tsv.gz").is_file()
        ]
        if missing:
            raise ValueError(
                f"Missing {len(missing)} pages for Weiss {volume}; first {missing[:8]}"
            )
        book_node = ET.SubElement(body, "div", type="book", n=str(book))
        chapter_node = ET.SubElement(book_node, "div", type="frontmatter", n="intro")
        chapter_counts = defaultdict(int)
        chapter_number = 0
        detail = {
            "book": book,
            "volume": volume,
            "pdf_pages": [first, last],
            "excluded_lines": 0,
            "unread_pages": [],
            "chapter_starts": [],
        }
        for page in range(first, last + 1):
            page_file = folder / "ocr" / f"{volume}-{page:04}.tsv.gz"
            main, notes, excluded = page_text(page_file)
            detail["excluded_lines"] += excluded
            if not main and not notes:
                detail["unread_pages"].append(page)
            scan = f"{book}-{page}"
            printed_label = f"{book} p. {printed[page]}" if page in printed else None
            surface_id = f"weiss-{scan}"
            surface = ET.SubElement(
                facsimile,
                "surface",
                {
                    "xml:id": surface_id,
                    "n": printed_label or f"{book} PDF {page}",
                    "corresp": f"{FRANKFURT}/download/pdf/{volume}#page={page}",
                },
            )
            ET.SubElement(surface, "desc", type="scan").text = scan
            if printed_label is not None:
                ET.SubElement(surface, "desc", type="printed-folio").text = (
                    printed_label
                )
            marker = {"n": surface.get("n"), "facs": "#" + surface_id}
            ET.SubElement(chapter_node, "pb", marker)
            expected_here = headings[page]
            positions = heading_lines(main, [title for number, title in expected_here])
            cut = 0
            for (chapter_number, heading), line in zip(expected_here, positions):
                position = line if line is not None else cut
                low = line is None
                if not sample or chapter_number - 1 == sample[1]:
                    write_segment(chapter_node, main[cut:position])
                    chapter_counts[chapter_number - 1] += position - cut
                if sample and chapter_number != sample[1]:
                    break
                chapter_node = ET.SubElement(
                    book_node, "div", type="chapter", n=str(chapter_number)
                )
                if low:
                    chapter_node.set("cert", "low")
                ET.SubElement(chapter_node, "pb", marker)
                ET.SubElement(chapter_node, "head").text = heading
                detail["chapter_starts"].append(
                    {
                        "chapter": f"{book}.{chapter_number}",
                        "pdf_page": page,
                        "printed_page": printed.get(page),
                        "evidence": (
                            "bookmark plus OCR heading"
                            if not low
                            else "bookmark page only"
                        ),
                    }
                )
                cut = position if low else position + 1
            if not sample or chapter_number == sample[1]:
                write_segment(chapter_node, main[cut:])
                chapter_counts[chapter_number] += len(main) - cut
                if notes:
                    ET.SubElement(
                        chapter_node, "note", type="page-notes", n=marker["n"]
                    ).text = reading(notes)
        detail["empty_chapters"] = [
            int(entry["chapter"].split(".")[1])
            for entry in detail["chapter_starts"]
            if chapter_counts[int(entry["chapter"].split(".")[1])] == 0
        ]
        audit["volumes"].append(detail)
    audit["removed_running_heads"] = remove_running_heads(body)
    ET.indent(root)
    tree = ET.ElementTree(root)
    tree.write(tei, encoding="utf-8", xml_declaration=True)
    receipt.write_text(json.dumps(audit, ensure_ascii=False, indent=2) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("tei", type=Path)
    parser.add_argument("receipt", type=Path)
    parser.add_argument("--sample", help="A book and chapter such as 1.33")
    args = parser.parse_args()
    sample = tuple(map(int, args.sample.split("."))) if args.sample else None
    assemble(args.folder, args.tei, args.receipt, sample=sample)


if __name__ == "__main__":
    main()
