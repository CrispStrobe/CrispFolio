"""Extract and account for candidate book/chapter openings without cross-edition anchors."""

import argparse
from collections import Counter
import html
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import unicodedata
from xml.etree import ElementTree as ET

ROMAN_VALUES = dict(zip("IVXLCDM", (1, 5, 10, 50, 100, 500, 1000)))
ORDINALS = (
    "primum",
    "secundum",
    "tertium",
    "quartum",
    "quintum",
    "sextum",
    "septimum",
    "octauum",
    "nonum",
)


def roman(text):
    values = [ROMAN_VALUES[c] for c in text.upper()]
    return sum(
        -v if i + 1 < len(values) and v < values[i + 1] else v
        for i, v in enumerate(values)
    )


def number(label):
    label = label.casefold().replace("j", "i")
    if re.fullmatch("[ivxlcdm]+", label):
        return roman(label)
    if label in ORDINALS:
        return ORDINALS.index(label) + 1
    for prefix, start in [
        ("decimum", 10),
        ("uigesimum", 20),
        ("vigesimum", 20),
        ("trigesimum", 30),
    ]:
        if label == prefix:
            return start
        suffix = label.removeprefix(prefix)
        if suffix != label and suffix in ORDINALS:
            return start + ORDINALS.index(suffix) + 1


def ascii_label(text):
    return "".join(
        v for v in unicodedata.normalize("NFKD", text) if not unicodedata.combining(v)
    ).replace("ſ", "s")


def plain(text):
    return " ".join(html.unescape(re.sub("<[^>]+>", "", text)).split())


def printed(path, max_scan):
    rows = [
        line.split("\t", 1) for line in path.read_text().splitlines() if "\t" in line
    ]
    rows = [(ref, text, int(re.match(r"\d+", ref)[0])) for ref, text in rows]
    body = [[] for _ in range(3)]
    book = 0
    for i, (ref, t, scan) in enumerate(rows):
        if max_scan is not None and scan > max_scan:
            break
        label = ascii_label(t)
        if re.search(r"^Tabula Capitum", label, re.I):
            break
        if book == 0 and re.search(r"Capitulum primum\.?$", label, re.I):
            book = 1
        elif re.fullmatch(r"Incipit Secundus Liber\.?", label, re.I):
            book = 2
        elif re.fullmatch(r"Explicit pars secunda\. Incipit tertia\.?", label, re.I):
            book = 3
        if book == 0:
            continue
        match = re.search(
            r"\bcapitul[ou][mn][.\s]+([a-z]+)[.\s]*$", ascii_label(t), re.I
        )
        if not match:
            continue
        chapter = number(match[1])
        cap = (77, 49, 56)[book - 1]
        if not chapter or chapter > cap:
            continue
        opening = []
        for _, piece, _ in rows[i + 1 : i + 9]:
            if re.search(r"\bcapitulum[.\s]+[xvi]+[.\s]*$", ascii_label(piece), re.I):
                break
            opening.append(piece.replace("ſ", "s").replace("ꝙ", "quod"))
        text = re.sub(r"[¬\-] *\n *(?=\w)", "", "\n".join(opening))
        body[book - 1].append(
            dict(
                ref=f"{book}.{chapter}",
                n=chapter,
                rubric=ref,
                first=rows[i + 1][0],
                heading=t,
                opening=plain(text),
            )
        )
    return {str(i + 1): part for i, part in enumerate(body)}


def english(path):
    text = path.read_text(encoding="utf-8-sig")
    heads = list(re.finditer(r"^CHAPTER ([IVXLCDM]+)\s*\n", text, re.M))
    books = {}
    book = 0
    for i, h in enumerate(heads):
        n = roman(h[1])
        if n == 1:
            book += 1
        if book not in (1, 2, 3):
            continue
        end = heads[i + 1].start() if i + 1 < len(heads) else len(text)
        books.setdefault(str(book), []).append(
            dict(ref=f"{book}.{n}", n=n, opening=plain(text[h.end() : end]))
        )
    return books


def sefaria(path):
    data = json.loads(path.read_bytes())["text"]
    books = {}
    for book in range(1, 4):
        rows = data[f"Part {book}"][""]
        books[str(book)] = [
            dict(ref=f"{book}.{i}", n=i, opening=plain(p[0]))
            for i, p in enumerate(rows, 1)
            if p and p[0].strip()
        ]
    return books


class ReadingText(HTMLParser):
    """Keep reading text outside nested footnote and note-marker tags."""

    def __init__(self):
        super().__init__()
        self.text = []
        self.skip_tag = None
        self.depth = 0

    def handle_starttag(self, tag, attrs):
        if self.skip_tag is not None:
            if tag == self.skip_tag:
                self.depth += 1
        elif tag == "sup" or dict(attrs).get("class") == "footnote":
            self.skip_tag, self.depth = tag, 1

    def handle_endtag(self, tag):
        if tag == self.skip_tag:
            self.depth -= 1
            if self.depth == 0:
                self.skip_tag = None

    def handle_data(self, data):
        if self.skip_tag is None:
            self.text.append(data)


def french(path):
    data = json.loads(path.read_bytes())["text"]
    books = {}
    for book in range(1, 4):
        rows = []
        for i, p in enumerate(data[f"Part {book}"][""], 1):
            if not p or not p[0].strip():
                continue
            reader = ReadingText()
            reader.feed(p[0])
            reader.close()
            if reader.skip_tag is not None:
                raise ValueError(f"Unclosed Munk note in {book}.{i}")
            rows.append(dict(ref=f"{book}.{i}", n=i, opening="".join(reader.text)))
        books[str(book)] = rows
    return books


def weiss(path):
    text = ET.parse(path)
    books = {}
    for book in text.findall('.//{*}div[@type="book"]'):
        number = book.get("n")
        rows = []
        for chapter in book.findall('{*}div[@type="chapter"]'):
            n = int(chapter.get("n"))
            body = " ".join("".join(p.itertext()) for p in chapter.findall("{*}p"))
            rows.append(
                dict(
                    ref=f"{number}.{n}",
                    n=n,
                    opening=body,
                    start_evidence=(
                        "bookmark" if chapter.get("cert") == "low" else "heading"
                    ),
                )
            )
        books[number] = rows
    return books


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--bamberg",
        type=Path,
        required=True,
        help="CrispFolio scan-and-line text export",
    )
    parser.add_argument("--editions", type=Path, required=True)
    parser.add_argument("--weiss", type=Path, help="Optional German Weiss TEI")
    parser.add_argument("--max-print-scan", type=int)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    prior = args.editions
    corpus = {
        "la": printed(args.bamberg, args.max_print_scan),
        "en": english(prior / "friedlander.txt"),
        "he": sefaria(prior / "ibn-tibbon.json"),
        "jrb": sefaria(prior / "munk-jrb.json"),
        "fr": french(prior / "munk-fr.json"),
    }
    if args.weiss:
        corpus["de"] = weiss(args.weiss)
    for lang, books in corpus.items():
        for book, rows in books.items():
            counts = Counter(row["ref"] for row in rows)
            for row in rows:
                if counts[row["ref"]] > 1:
                    if lang != "la":
                        raise ValueError(f'Repeated {lang} chapter label {row["ref"]}')
                    row["label"] = row["ref"]
                    row["ref"] += f'@{row["rubric"]}'
                row["opening"] = " ".join(row["opening"].split()[:65])
                if not row["opening"]:
                    raise ValueError(f'empty opening {lang} {row["ref"]}')
        print(lang, {book: len(rows) for book, rows in books.items()})
    args.out.mkdir(parents=True, exist_ok=True)
    (args.out / "openings.json").write_text(
        json.dumps(corpus, ensure_ascii=False, indent=2) + "\n"
    )
    openings = [
        row["opening"]
        for books in corpus.values()
        for rows in books.values()
        for row in rows
    ]
    (args.out / "openings.txt").write_text("\n".join(openings) + "\n")


if __name__ == "__main__":
    main()
