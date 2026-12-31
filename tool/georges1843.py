"""Reconstruct candidate dictionary records from pinned ETH ALTO XML scans.

Runs offline. Raw OCR and scan-checked excerpts are separate. See GEORGES.md.
"""

import argparse
from dataclasses import dataclass
import hashlib
import json
from pathlib import Path
import re
from statistics import median
import unicodedata
import xml.etree.ElementTree as ET

DATA = Path(__file__).with_name("data")
VOLUMES = {
    # First and last dictionary page (physical image numbers, inclusive).
    "28179890": (
        19,
        1010,
        "1a86178abb8420d329d3875a34d475f5b52f33e48ab1d9f4e7b0f7e9f42b429d",
    ),
    "28180910": (
        11,
        921,
        "2bb0ddb7d0c3286bc6a71da919159d4a3949a98c95be165c1b184518c6c0f459",
    ),
}
HEAD = re.compile(
    r"^(?:(\d)\s*\.\s*)?([\w£ÆæŒœ-]+(?:\s*-\s*[\w£ÆæŒœ]+)*)\s*(?:[,;]|\bod\.|\b[fs]\.|\(|=|\bAdv\.)"
)
MARKER = re.compile(r"(?<!\S)([IVX]{1,5}|[1-9]\d?|[a-h])\s*\)\s+")
GRAMMAR = [
    ("NOUN", r"[a-z]{1,9},\s*[mfn/]\."),
    ("ADJ", r"(?:[a-z]{0,4}a,\s*[a-z]{0,4}um|is,\s*e)\b"),
    ("ADV", r"adv\."),
    ("ADJ", r"e\b"),
    ("VERB", r"(?:[a-z]{1,12},\s*){0,2}(?:[a-z]{0,12}[aei]r[ei]|i)\b"),
]
AUTHOR = re.compile(
    r",\s*(?:Cic|Cato|Virg|Hor|Plin|Lucr|Liv|Nep|Ovid|Suet|Tac|Caes|Ter|Plaut|Varr|Gell|Curt|Mart|Sen|Quint|Vell|Col|Stat|Tibull|Prop|Sil|id|ib)\b"
)
NON_LATIN = re.compile(
    r"\b(?:und|auch|der|die|das|des|den|mit|von|als|zum|ein|eine|dem|etwas|auf|einer|eines|sich|oder|einen|bei|nicht|er|nach|ist|im|zu|aus|durch)\b",
    re.I,
)


@dataclass
class Line:
    page: str
    ident: str
    text: str
    box: tuple[int, int, int, int]
    indent: float = 0


def coordinates(element):
    return tuple(int(element.get(k)) for k in ("HPOS", "VPOS", "WIDTH", "HEIGHT"))


def page_lines(page):
    """Order by column then baseline, excluding page headers and gutter debris."""
    columns = [[], []]
    width = int(page.get("WIDTH"))
    # Find the physical gutter from the left margin, not the canvas midpoint.
    # Binding and adjacent pages can shift the printed sheet by 100 pixels.
    anchors = [
        int(n.get("HPOS"))
        for n in page.findall(".//{*}TextLine")
        if int(n.get("HPOS")) < width * 0.30 and 600 <= int(n.get("WIDTH")) <= 710
    ]
    center = median(anchors) + 690 if anchors else width * 0.49
    for node in page.findall(".//{*}TextLine"):
        x, y, w, h = coordinates(node)
        if y < 220 or (
            y < 248
            and (w < 515 or any("—" in token.get("CONTENT", "") for token in node))
        ):
            continue
        words = [(word.get("CONTENT", " "), word) for word in node]
        # An occasional single ALTO line spans both columns.
        groups = [words]
        if w > 1000:
            cut = next(
                (
                    i
                    for i, (_, word) in enumerate(words)
                    if int(word.get("HPOS", 0)) >= center
                ),
                len(words),
            )
            groups = [words[:cut], words[cut:]]
        for group in groups:
            visible = [word for _, word in group if word.get("CONTENT")]
            if not visible:
                continue
            if (
                len(visible) > 1
                and int(visible[1].get("HPOS"))
                - int(visible[0].get("HPOS"))
                - int(visible[0].get("WIDTH"))
                > 42
                and len(visible[0].get("CONTENT")) <= 2
            ):
                group = group[group.index((visible[1].get("CONTENT"), visible[1])) :]
                visible.pop(0)
            start = int(visible[0].get("HPOS"))
            end = int(visible[-1].get("HPOS")) + int(visible[-1].get("WIDTH"))
            if end - start < 35:
                continue
            ident = node.get("ID")
            if len(groups) > 1:
                ident += ".r" if start >= center else ".l"
            text = "".join(word for word, _ in group).strip()
            columns[int(start >= center - 125)].append(
                Line(page.get("ID")[1:], ident, text, (start, y, end - start, h))
            )
    for column in columns:
        column.sort(key=lambda ln: ln.box[1])
        for i, line in enumerate(column):
            local = column[max(0, i - 8) : i + 9]
            # Use the lower quartile when consecutive short entries outnumber
            # body lines. A large gap below the median is often a stray margin.
            margin = median(ln.box[0] for ln in local)
            plausible = sorted(
                ln.box[0] for ln in local if abs(ln.box[0] - margin) < 46
            )
            line.indent = line.box[0] - (
                plausible[len(plausible) // 4] if plausible else margin
            )
            yield line


def lines(path, volume):
    first, last, digest = VOLUMES[volume]
    with path.open("rb") as f:
        if hashlib.file_digest(f, "sha256").hexdigest() != digest:
            raise ValueError(f"Unexpected ETH ALTO for volume {volume}")
        f.seek(0)
        for _, page in ET.iterparse(f):
            if page.tag.endswith("}Page"):
                if first <= int(page.get("PHYSICAL_IMG_NR")) <= last:
                    yield from page_lines(page)
                page.clear()


def fold(s):
    s = s.lower().replace("£", "e").replace("æ", "ae").replace("œ", "oe")
    return "".join(
        c for c in unicodedata.normalize("NFD", s) if c.isascii() and c.isalpha()
    )


def split_head(text):
    match = HEAD.match(text)
    if not match:
        return None
    raw = match[2]
    lemma = fold(raw)
    if not lemma or any(c.isdigit() for c in raw):
        return None
    rest = text[match.end(2) :].lstrip(" ,")
    pos, grammar = "X", ""
    # Only a final -is licenses the short dictionary notation "e".

    plain = "".join(
        c
        for c in unicodedata.normalize("NFD", rest.lower())
        if not unicodedata.combining(c)
    )
    for tag, pattern in GRAMMAR:
        if pattern == r"e\b" and not lemma.endswith("is"):
            continue
        m = re.match(pattern, plain)
        if m:
            pos, grammar = tag, rest[: m.end()]
            rest = rest[m.end() :].lstrip(" ,")
            break
    return text[: match.end(2)], lemma, pos, grammar, rest


def citation_candidates(body):
    """Extract short spans immediately preceding an author tag. No translations."""
    seen = set()
    for author in AUTHOR.finditer(body):
        candidate = re.split(r"[,.:;!?()—]", body[: author.start()])[-1].strip()
        if (
            re.fullmatch(r"[a-zA-Zæœ]{2,}(?:\s+[a-zA-Zæœ]+){0,14}", candidate)
            and not NON_LATIN.search(candidate)
            and candidate not in seen
        ):
            seen.add(candidate)
            yield candidate


def corroborated_phrases(part, vocabulary):
    """Additional OCR spans with a source tag and full Latin lexical support."""
    for author in AUTHOR.finditer(part):
        # A translation can intervene between Latin wording and its author.
        # Look back only to the last clause break, keeping comma boundaries.
        clause = re.split(
            r"[:;!?—]", part[max(0, author.start() - 240) : author.start()]
        )[-1]
        for piece in clause.split(",")[-3:]:
            text = piece.strip()
            if not re.fullmatch(r"[^\W\d_]+(?:\s+[^\W\d_]+){1,13}", text):
                continue
            if NON_LATIN.search(text):
                continue
            if all(word.lower() in vocabulary for word in text.split()):
                yield text


def senses(body, vocabulary=None):
    labels = list(MARKER.finditer(body))
    for i, marker in enumerate(labels or [None]):
        part = body[
            (marker.end() if marker else 0) : (
                labels[i + 1].start() if i + 1 < len(labels) else len(body)
            )
        ].strip()
        if not part:
            continue
        examples = list(citation_candidates(part))
        definition = re.split(r"[:;—]", part, maxsplit=1)[0].strip()
        if examples:
            definition = definition.split(", " + examples[0], 1)[0]
        if definition:
            if vocabulary:
                examples.extend(
                    q
                    for q in corroborated_phrases(part, vocabulary)
                    if q not in examples and fold(q) != fold(definition)
                )
            yield marker[1] if marker else "", definition, examples


def merge(article):
    return re.sub(r"-\n(?=\w)", "", "\n".join(ln.text for ln in article)).replace(
        "\n", " "
    )


def export(article, volume, review=None, vocabulary=None):
    line = article[0]
    key = f"georges-1843.{volume}.{line.ident}"
    source = f"https://www.e-rara.ch/i3f/v20/{volume}/canvas/{line.page}"
    raw = merge(article)
    if review:
        head, lemma, pos, grammar = (
            review[k] for k in ("head", "lemma", "pos", "grammar")
        )
        rows = review["senses"]
    else:
        head, lemma, pos, grammar, body = split_head(raw)
        rows = list(senses(body, vocabulary))
    analyses = []
    for i, (label, definition, citations) in enumerate(rows, 1):
        modes = review["explicit"].get(label, []) if review else []
        analyses.append(
            dict(
                id=f"{key}.{i}",
                label=label,
                definition=definition,
                citations=citations,
                citation_modes=[
                    "explicit" if j in modes else "fragment" if review else "candidate"
                    for j in range(len(citations))
                ],
                reviewed=bool(review),
            )
        )
    return dict(
        id=key,
        head=head,
        lemma=lemma,
        pos=pos,
        grammar=grammar,
        source=source,
        senses=analyses,
        ocr="\n".join(ln.text for ln in article),
        lines=[[ln.page, ln.ident, *ln.box] for ln in article],
    )


def entries(stream, volume, corrections, vocabulary=None):
    remaining = dict(corrections)
    current = []
    review = None
    for line in stream:
        if review is None:
            corrected = remaining.pop(line.ident, None)
            parsed = split_head(line.text)
            if corrected or (
                parsed
                and (
                    17 <= line.indent <= 52
                    or (
                        parsed[2] in ("NOUN", "ADJ", "ADV")
                        and parsed[3] != "e"
                        and abs(line.indent) < 17
                    )
                )
            ):
                if current:
                    yield export(current, volume, vocabulary=vocabulary)
                current = [line]
                review = corrected
                if review and review["page"] != line.page:
                    raise ValueError("Review page mismatch")
            elif current:
                current.append(line)
        else:
            current.append(line)
        if review and line.ident == review["end"]:
            yield export(current, volume, review)
            current = []
            review = None
    if remaining or review:
        raise ValueError(f"Unmatched review {list(remaining)} or missing end")
    if current:
        yield export(current, volume, vocabulary=vocabulary)


def reviews(path, volume):
    if not path:
        return {}
    return {
        entry["start"]: {**entry, "page": region["page"]}
        for region in json.loads(path.read_text())
        if region["volume"] == volume
        for entry in region["articles"]
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument(
        "--reviews", type=Path, default=DATA / "georges1843_reviews.json"
    )
    parser.add_argument("--ocr-only", action="store_true")
    parser.add_argument("--second-sample", action="store_true")
    parser.add_argument("--latin-words", type=Path)
    args = parser.parse_args()
    vocabulary = (
        set(args.latin_words.read_text(encoding="utf8").splitlines())
        if args.latin_words
        else None
    )
    if args.ocr_only and args.second_sample:
        parser.error("Choose either --ocr-only or --second-sample")
    with args.output.open("x", encoding="utf-8") as out:
        for volume in VOLUMES:
            path = args.folder / (volume + ".xml")
            index = reviews(None if args.ocr_only else args.reviews, volume)
            if args.second_sample:
                extra = reviews(DATA / "georges1843_second_sample.json", volume)
                if extra.keys() & index.keys():
                    raise ValueError("Duplicate review anchors")
                index.update(extra)
            count = 0
            for record in entries(lines(path, volume), volume, index, vocabulary):
                print(
                    json.dumps(record, ensure_ascii=False, separators=(",", ":")),
                    file=out,
                )
                count += 1
            print(volume, count, flush=True)


if __name__ == "__main__":
    main()
