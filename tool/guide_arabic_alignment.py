"""Find candidate OpenITI scan pages for numbered Munk chapters.

This is an alignment experiment. Scores rank OCR pages for review.
"""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
import json
from math import log
from pathlib import Path
import re
import unicodedata


MUNK_SHA256 = "4cfa457a46e7a4759f5e6036d7ebfe50be4b8c82702a27f0db0fe51a0ca724f7"
OCR_SHA256 = "d4b3729657a9bed577328c63de7284e158d11b384f7eea3133f9f2bd7d0b81c6"

# This Munk transcription uses marked gimel in words like wujūd and
# unmarked gimel in words like ġayr. Keep reader spelling separate.
LETTERS = str.maketrans("אבגדהוזחטיךכלםמןנסעףפץצקרשת", "ابغدهوزحطيككلممننسعففصصقرست")
MARKED = dict(zip("גדזטכךצץשת", "جذظظخخضضشث", strict=True))
ARABIC_FOLDS = str.maketrans("أإآٱىةؤئک", "اااايهويك")
PAGE = re.compile(r"^PageV\d+P\d+", re.MULTILINE)
CHAPTER_HEADING = re.compile(
    r"^(?:~~|#)\s*فصل\s+(?:[ء-ي\d]{1,3}\s*)?[.،]?\s*(?:\(\d{1,3}\)\s*)?\[\s*(\d{1,2})\s*\]",
    re.MULTILINE,
)
# These ranges isolate the three numbered bodies from front matter.
PART_PAGES = ((65, 278), (311, 499), (501, 775))
PART_LENGTHS = (76, 48, 54)
OPENING_LENGTH = 72


def search_view(source):
    source = re.sub("<[^>]+>", "", source)
    source = "".join(
        char for char in unicodedata.normalize("NFKC", source)
        if not unicodedata.combining(char)
    )
    source = re.sub(r"([גדזטכךצץשת])['׳’]", lambda match: MARKED[match[1]], source)
    return source.translate(LETTERS)


def index_text(source):
    return "".join(re.findall("[ء-غف-ي]+", source.translate(ARABIC_FOLDS)))


def grams(source):
    return {source[i:i + n] for n in (4, 5) for i in range(len(source) - n + 1)}


def read_pinned(path, digest):
    raw = path.read_bytes()
    if sha256(raw).hexdigest() != digest:
        raise ValueError(f"Unexpected SHA-256 for {path}")
    return raw


def make_index(ocr):
    index = defaultdict(list)
    pages = []
    headings = defaultdict(list)
    end = 0
    for marker in PAGE.finditer(ocr):
        label = marker.group()
        page_source = ocr[end:marker.start()]
        page_text = index_text(page_source)
        end = marker.end()
        if len(page_text) < 150:
            continue
        pages.append(label)
        number = int(label.rsplit("P", 1)[1])
        for part, ((start, stop), length) in enumerate(zip(PART_PAGES, PART_LENGTHS), 1):
            if start <= number < stop:
                for heading in CHAPTER_HEADING.finditer(page_source):
                    chapter = int(heading[1])
                    if 1 <= chapter <= length:
                        headings[part, chapter].append(label)
                break
        for gram in grams(page_text):
            index[gram].append(label)
    return pages, index, headings


def candidates(page_count, index, opening):
    scores = Counter()
    available_weight = 0.0
    for gram in sorted(grams(opening)):
        matches = index.get(gram, ())
        weight = log((page_count + 1) / (len(matches) + 1))
        available_weight += weight
        for label in matches:
            scores[label] += weight
    return [
        {"ocrPage": label, "score": round(score / available_weight, 4)}
        for label, score in scores.most_common(3)
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("munk", type=Path)
    parser.add_argument("openiti", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    munk = json.loads(read_pinned(args.munk, MUNK_SHA256))
    ocr = read_pinned(args.openiti, OCR_SHA256).decode("utf-8-sig")
    pages, index, headings = make_index(ocr)
    records = []
    for part in range(1, 4):
        for chapter, paragraphs in enumerate(munk["text"][f"Part {part}"][""], 1):
            opening = index_text(search_view(" ".join(paragraphs)))[:OPENING_LENGTH]
            records.append({
                "part": part,
                "chapter": chapter,
                "candidates": candidates(len(pages), index, opening),
            })
    checked = 0
    disagreements = []
    for record in records:
        key = (record["part"], record["chapter"])
        references = headings.get(key, [])
        if len(references) != 1:
            continue
        checked += 1
        ranked = record["candidates"]
        if not ranked or ranked[0]["ocrPage"] != references[0]:
            disagreements.append({
                "part": key[0],
                "chapter": key[1],
                "ocrHeadingPage": references[0],
                "openingMatchPage": ranked[0]["ocrPage"] if ranked else None,
            })
    args.output.write_text(json.dumps({
        "munkSha256": MUNK_SHA256,
        "openitiSha256": OCR_SHA256,
        "method": "Arabic-script character 4/5-gram retrieval over OCR scan pages",
        "status": "unreviewed page candidates",
        "openingLengthNormalizedCharacters": OPENING_LENGTH,
        "ocrHeadingCrossCheck": {
            "uniqueHeadings": checked,
            "topRankAgreements": checked - len(disagreements),
            "disagreements": disagreements,
            "note": "The OCR headings can be wrong. This is a page alignment check, not a CER.",
        },
        "chapters": records,
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
