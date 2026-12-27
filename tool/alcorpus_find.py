"""Find candidate Latin paragraphs in explicitly linked ALCorpus chapters."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from alcorpus_index import LICENSE, REVISION, ROOT
from mirror_alcorpus import NS, reading_text

INDEX = ROOT / "docs" / "alcorpus-chapters.json"
# Search suggestions only. Keep finite forms of sum out of this broad search.
FORMS = {
    "entis": r"ens|entis|enti|ente|entia|entium|entibus|esse",
    "veritas": r"veritas|veritat(?:is|i|em|e|es|um|ibus)|ver(?:us|a|um|i|ae|am|o|is|os|as)",
    "subiectum huius scientiae": r"subiect(?:um|i|o) (?:huius|istius) scientiae",
}


def index():
    data = json.loads(INDEX.read_text(encoding="utf-8"))
    if data["release"] != REVISION or data["licence"] != LICENSE:
        raise ValueError("unexpected ALCorpus release")
    return data


def verified_tei(root, info):
    path = (root / info["path"]).resolve()
    if not path.is_relative_to(root.resolve()):
        raise ValueError("invalid edition path")
    raw = path.read_bytes()
    if hashlib.sha256(raw).hexdigest() != info["sha256"]:
        raise ValueError(f"edition checksum mismatch for {path}")
    return ET.fromstring(raw)


def edition(root, info):
    return verified_tei(root, info).findall("t:text/t:body/t:div", NS)


def paragraphs(books, anchor):
    book, chapter = anchor["division"], anchor["chapter"]
    if min(book, chapter) < 1:
        raise ValueError("invalid chapter")
    node = books[book - 1].findall("t:div[@type='chapter']", NS)[chapter - 1]
    result = [" ".join(re.sub(r"-\s*\n\s*", "", reading_text(p)).split())
              for p in node.findall("t:p", NS)]
    first, last = anchor["paragraphs"]
    if not 1 <= first <= last <= len(result):
        raise ValueError("chapter extent mismatch")
    return result[first-1:last]


def linked(links, source, book, chapter):
    for link in links:
        a = link["arabic"]
        if (a["edition"], a["division"], a["chapter"]) == (source, book, chapter):
            yield link


def clean(text):
    return re.sub(r"[\u064b-\u0652\u0670]", "", text)


def rank(arabic, latin, query, hint="", limit=3):
    """Rank distinct paragraphs per occurrence using relative word offsets."""
    term = clean(query).strip()
    if not term:
        raise ValueError("empty Arabic query")
    pattern = re.compile(r"(?<![^\W\d_])[وف]?" + re.escape(term) + r"(?![^\W\d_])")
    cue = re.compile(r"\b(?:" + FORMS.get(hint, re.escape(hint)) + r")\b", re.I) if hint else None
    size = sum(len(p.split()) for p in arabic)
    total = sum(len(p.split()) for p in latin)
    if not size or not total:
        return
    spans = []
    start = 0
    for number, p in enumerate(latin, 1):
        end = start + len(p.split())
        if end > start:
            hits = [(start + len(p[:m.start()].split()) + .5, m.group())
                    for m in cue.finditer(p)] if cue else []
            spans.append((number, start, end, hits))
        start = end
    offset = 0
    for number, p in enumerate(map(clean, arabic), 1):
        for m in pattern.finditer(p):
            x = (offset + len(p[:m.start()].split()) + .5) * total / size
            scores = []
            for n, begin, end, hits in spans:
                distance = max(begin - x, x - end, 0)
                near, form = min(((abs(pos - x), word) for pos, word in hits),
                                 default=(float("inf"), ""))
                # A nearby lexical cue can move a candidate at most 25 words.
                score = distance - max(0, 25 - near / 2)
                scores.append((score, n, form if near < 50 else ""))
            yield number, [(n, form) for _, n, form in sorted(scores)[:limit]]
        offset += len(p.split())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("snapshot", type=Path)
    parser.add_argument("edition")
    parser.add_argument("book", type=int)
    parser.add_argument("chapter", type=int)
    parser.add_argument("query")
    parser.add_argument("--latin", help="override the heading cue")
    parser.add_argument("--position-only", action="store_true")
    args = parser.parse_args()
    data = index()
    links = list(linked(data["links"], args.edition, args.book, args.chapter))
    if not links:
        parser.error("no reviewed chapter link")
    hints = {clean(l["term"]["arabic"]): l["term"]["latin"]
             for l in data["links"] if l.get("term")}
    hint = "" if args.position_only else args.latin or hints.get(clean(args.query), "")
    cache = {}

    def read(anchor):
        key = anchor["edition"]
        if key not in cache:
            cache[key] = edition(args.snapshot, data["editions"][key])
        return paragraphs(cache[key], anchor)

    occurrence = 0
    for link in links:
        target = link["latin"]
        ar, la = read(link["arabic"]), read(target)
        for p, candidates in rank(ar, la, args.query, hint):
            occurrence += 1
            print(json.dumps(dict(occurrence=occurrence, arabic_paragraph=p + link["arabic"]["paragraphs"][0] - 1, source=ar[p-1],
                                  target=target, candidates=[
                                      dict(paragraph=n + target["paragraphs"][0] - 1, cue=cue, text=la[n-1])
                                      for n, cue in candidates]), ensure_ascii=False))


if __name__ == "__main__":
    main()
