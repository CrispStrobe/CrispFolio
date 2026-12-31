#!/usr/bin/env python3
"""Build CrispFolio TEI editions of proofread French Wikisource manuscripts.

The pipeline fetches page transcriptions from fr.wikisource.org's ProofreadPage
extension, checks that every content page is proofread, expands the few
manuscript templates, and writes TEI XML in the layout expected by
`importTei`. It supports two structures:

* chapters: table of contents, optional opening poem, chapter rubrics marked
  with {{T2|...|N|...}}, optional closing poem (Porete's Mirouer).
* verses:  continuous verse pages, each scan page a section with folio refs
  (Marguerite de Navarre's La Coche).
* pages:   prose or mixed pages, each scan page a section with its paragraphs
  (the anonymous Livre des esperitz).

    python3 tool/wikisource_manuscripts.py --list
    python3 tool/wikisource_manuscripts.py --work porete-mirouer-des-simples-ames
    python3 tool/wikisource_manuscripts.py --all --update

The work definitions, rights evidence and output digests are in
tool/wikisource_manuscripts_works.json.
"""
from __future__ import annotations

import argparse
import hashlib
import html
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import wikisource_tei as wt
from early_tei import squeeze
from wikisource_french import HEADING, french

ROOT = HERE.parent
MANIFEST = HERE / "wikisource_manuscripts_works.json"
def api_url(wiki: str) -> str:
    return f"https://{wiki}.wikisource.org/w/api.php"
USER_AGENT = "CrispFolio-manuscripts/1.0 (dataset transcription)"
LINE = wt.LINE


def api(wiki: str, params: dict) -> dict:
    params = {**params, "format": "json", "formatversion": "2"}
    url = api_url(wiki) + "?" + urllib.parse.urlencode(params)
    for attempt in range(1, 7):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=180) as response:
                return json.load(response)
        except urllib.error.HTTPError as e:
            if attempt == 6:
                raise
            time.sleep((15 if e.code == 429 else 2) * attempt)
        except Exception:
            if attempt == 6:
                raise
            time.sleep(2 * attempt)
    raise RuntimeError("unreachable")


def fetch_pages(index: str, first: int, last: int, cache: Path, refresh: bool = False, wiki: str = "fr",
                page_title: str | None = None, allow_missing: bool = False) -> dict[int, str]:
    if cache.exists() and not refresh:
        return {int(k): v for k, v in json.loads(cache.read_text(encoding="utf-8")).items()}
    pages: dict[int, str] = {}
    numbers = list(range(first, last + 1))
    for start in range(0, len(numbers), 40):
        chunk = numbers[start:start + 40]
        title_map = {((page_title.format(n=n) if page_title else f"Page:{index}/{n}")): n for n in chunk}
        titles = "|".join(title_map)
        data = api(wiki, {
            "action": "query", "prop": "revisions", "rvprop": "content", "rvslots": "main",
            "titles": titles,
        })
        for page in data["query"]["pages"]:
            if "revisions" not in page:
                if allow_missing:
                    print("missing Wikisource page: " + page["title"], file=sys.stderr)
                    continue
                raise RuntimeError("missing Wikisource page: " + page["title"])
            n = title_map.get(page["title"])
            if n is None:
                n = int(re.search(r"(\d+)(?=\.[a-z]+$)", page["title"]).group(1))
            pages[n] = page["revisions"][0]["slots"]["main"]["content"]
        print(f"fetched pages {chunk[0]}-{chunk[-1]}", file=sys.stderr)
    cache.parent.mkdir(parents=True, exist_ok=True)
    cache.write_text(json.dumps({str(k): v for k, v in sorted(pages.items())}, ensure_ascii=False), encoding="utf-8")
    return pages


def fetch_index(index: str, wiki: str = "fr", namespace: str = "Livre") -> str:
    data = api(wiki, {
        "action": "query", "prop": "revisions", "rvprop": "content", "rvslots": "main",
        "titles": namespace + ":" + index,
    })
    page = data["query"]["pages"][0]
    if "revisions" not in page:
        raise RuntimeError("missing index page: " + namespace + ":" + index)
    return page["revisions"][0]["slots"]["main"]["content"]


def fetch_wikitext(title: str, wiki: str = "fr") -> str:
    data = api(wiki, {
        "action": "query", "prop": "revisions", "rvprop": "content", "rvslots": "main",
        "titles": title,
    })
    page = data["query"]["pages"][0]
    if "revisions" not in page:
        raise RuntimeError("missing page: " + title)
    return page["revisions"][0]["slots"]["main"]["content"]


def fetch_wikipages(category: str, suffix: str | None, wiki: str = "fr",
                    selector: str | None = None,
                    exclude_suffix: str | None = None) -> tuple[list[tuple[str, str]], dict]:
    titles, cont = [], {}
    while True:
        data = api(wiki, {"action": "query", "list": "categorymembers", "cmtitle": category,
                          "cmnamespace": "0", "cmlimit": "500", **cont})
        titles += [m["title"] for m in data.get("query", {}).get("categorymembers", [])]
        if "continue" in data:
            cont = data["continue"]
            time.sleep(0.5)
        else:
            break
    if suffix:
        titles = [t for t in titles if suffix in t]
    if exclude_suffix:
        titles = [t for t in titles if not t.endswith(exclude_suffix)]
    entries = []
    for start in range(0, len(titles), 40):
        chunk = titles[start:start + 40]
        data = api(wiki, {"action": "query", "prop": "revisions", "rvprop": "content", "rvslots": "main",
                          "titles": "|".join(chunk)})
        by_title = {}
        for page in data["query"]["pages"]:
            if "revisions" in page:
                by_title[page["title"]] = page["revisions"][0]["slots"]["main"]["content"]
        for title in chunk:
            if title in by_title:
                entries.append((title, by_title[title]))
        time.sleep(1.5)
    if selector == "expanded_letters":
        entries = [(title, raw) for title, raw in entries
                   if re.search(r"\|SONSTIGES=[^\n]*Mit aufgelösten Lettern", raw)]
    elif selector == "original_letters":
        entries = [(title, raw) for title, raw in entries
                   if re.search(r"\|SONSTIGES=[^\n]*(?:In Originallettern|Originallettern)", raw)]
    elif selector is not None:
        raise ValueError(f"unknown wikipages selector: {selector}")
    statuses: dict[str, int] = {}
    bad = []
    for title, raw in entries:
        m = re.search(r"\|BEARBEITUNGSSTAND=([^\n|}]+)", raw)
        status = (m.group(1).strip() if m else "unknown")
        statuses[status] = statuses.get(status, 0) + 1
        if status in ("unvollständig", "unfertig", "0", "1"):
            bad.append(title)
    if bad:
        raise RuntimeError(f"unproofread wikipages: {bad[:10]}")
    return entries, {"statuses": statuses}


def build_wikipages(entries: list[tuple[str, str]], spec: dict, title: str) -> str:
    out = [f'<div type="textpart" subtype="book" n="1">\n<head>{html.escape(spec.get("head", title), quote=False)}</head>\n']
    suffix = spec.get("suffix") or ""
    for i, (page_title, raw) in enumerate(entries, start=1):
        raw = re.sub(r"\{\{SORTIERUNG:[^}]*\}\}", "", raw)
        blocks = wt.blocks(wikitext(raw))
        pieces = []
        for kind, text in blocks:
            if kind == "h4":
                continue
            body = paragraph(text)
            if body:
                pieces.append(body)
        if not pieces:
            continue
        display = page_title
        if suffix and display.endswith(suffix):
            display = display[: -len(suffix)].rstrip()
        out.append(f'<div type="textpart" subtype="poem" n="lied{i:03d}"><head>{html.escape(display, quote=False)}</head>')
        out.append("".join(pieces))
        out.append("</div>\n")
    out.append("</div>\n")
    return "".join(out)


def strip_noinclude(s: str) -> str:
    return re.sub(r"<noinclude>.*?</noinclude>", "", s, flags=re.S)


def page_quality(raw: str) -> int | None:
    m = re.search(r'pagequality level="(\d)"', raw)
    return int(m.group(1)) if m else None


def check_pages(pages: dict[int, str], minimum: int = 3) -> dict[str, object]:
    """Fail on any unproofread page with text; allow blank quality-0 pages."""
    bad = []
    qualities: dict[str, int] = {}
    blank = []
    for n, raw in sorted(pages.items()):
        q = page_quality(raw)
        qualities[str(q)] = qualities.get(str(q), 0) + 1
        body = strip_noinclude(raw).strip()
        if body == "" and (q is None or q == 0):
            blank.append(n)
            continue
        if q is None or q < minimum:
            bad.append((n, q, body[:60]))
    if bad:
        raise RuntimeError(f"unproofread pages: {bad}")
    return {"qualities": qualities, "blank": blank}


def split_top(s: str, sep: str = "|") -> list[str]:
    out, at, depth, link = [], 0, 0, 0
    i = 0
    while i < len(s):
        if s.startswith("{{", i):
            depth += 1
            i += 2
            continue
        if s.startswith("}}", i):
            depth -= 1
            i += 2
            continue
        if s.startswith("[[", i):
            link += 1
            i += 2
            continue
        if s.startswith("]]", i):
            link -= 1
            i += 2
            continue
        if s[i] == sep and depth == 0 and link == 0:
            out.append(s[at:i])
            at = i + 1
        i += 1
    out.append(s[at:])
    return out


def balanced_template(s: str, start: int):
    depth = 0
    i = start
    while i < len(s) - 1:
        if s.startswith("{{", i):
            depth += 1
            i += 2
            continue
        if s.startswith("}}", i):
            depth -= 1
            i += 2
            if depth == 0:
                return s[start:i], i
            continue
        i += 1
    raise ValueError("unbalanced template")


def table_entries(raw: str) -> list[dict[str, str]]:
    raw = strip_noinclude(raw)
    out, i = [], 0
    while True:
        at = raw.find("{{table|", i)
        if at < 0:
            return out
        template, i = balanced_template(raw, at)
        fields = {}
        for part in split_top(template[len("{{table|"):-2]):
            if "=" in part:
                key, value = part.split("=", 1)
                fields[key.strip()] = value
        out.append(fields)


def manuscript_template(name: str, given: dict[str, str]) -> str | None:
    one, two = given.get("1", ""), given.get("2", "")
    if name == "t2":
        if str(two).strip().isdigit():
            return HEADING % f"@@CHAPTER|{given.get('2', '')}|{one}"
        return HEADING % one
    if name in ("laisse roland",):
        return f"@@LAISSE|{one}@@{two}"
    if name == "numéro":
        return f"@@LINE|{one}@@"
    if name in ("pagetitre2",):
        parts = [v.strip() for k, v in given.items()
                 if k.isdigit() and v.strip() and not re.fullmatch(r"\d+", v.strip())]
        return "\n\n" + " ".join(parts) + "\n\n"
    if name == "style":
        return two or one
    if name == "lié":
        return one
    if name in ("rouge", "souligner", "rature"):
        return one
    if name == "corr":
        return two or one
    if name == "e":
        # French manuscript abbreviation: po^r = pour, amo^r = amour.
        if one == "r" and not two:
            return "ur"
        return two or one or "e"
    if name in ("st",):
        return "St " + one
    if name in ("mr", "mr."):
        return "M. " + one
    if name == "t":
        # Porete's MS has a decoration template in its first TOC title; elsewhere t is a title size wrapper.
        return "" if "<sub>" in one else one
    # Editorial apparatus of Wikisource, page numbers, and table rows are not text.
    if name in ("commentaire", "voir éditions", "pli", "table"):
        return ""
    return french(name, given)


def german_template(name: str, given: dict[str, str]) -> str | None:
    one, two = given.get("1", ""), given.get("2", "")
    if name in ("seitenstatus2", "seitenstatus", "zitierempfehlung", "anker", "notizrechts",
                "referenzen", "references", "linie", "navigation", "fertig", "block-satz-start",
                "textdaten", "seite", "sortierung"):
        return ""
    if name == "zeile":
        return f"@@STANZA|{one}@@"
    if name == "idt":
        return " "
    if name == "linecentersize":
        values = [v.strip() for k, v in given.items() if k.isdigit() and v.strip()]
        texts = [v for v in values if not re.fullmatch(r"\d+", v)]
        return HEADING % (" ".join(texts) if texts else "")
    if name in ("sperrschrift", "unicode", "sc", "gross", "klein", "fett", "kursiv", "tt",
                "sup", "sub", "nowrap", "ls", "lang", "fremdsprache"):
        return one
    return one


def wikitext(s: str) -> str:
    s = strip_noinclude(s)
    s = re.sub(r"<section [^>]*/>", "", s)
    s = re.sub(r"\[\[(?:Datei|File|Image|Fichier|File):[^\]]*\]\]", "", s)
    s = re.sub(r"\[\[(?:Kategorie|Category):[^\]]*\]\]", "", s)
    return s


def text_plain(s: str) -> str:
    s = wt.plain(s)
    s = s.replace("ſ", "s")
    return squeeze(s)


def table_title(raw: str, replacements: dict[str, str] | None = None) -> str:
    title = text_plain(raw)
    title = re.sub(r"\s+", " ", title).strip()
    for old, new in (replacements or {}).items():
        title = title.replace(old, new)
    return title


def page_label(raw: str) -> str:
    raw = raw.strip()
    if raw.startswith("{{pli|"):
        template, _ = balanced_template(raw, 0)
        parts = split_top(template[2:-2])
        value = parts[3] if len(parts) > 3 else ""
    else:
        value = raw
    return re.sub(r"\s+", " ", text_plain(value)).strip()


def make_toc(pages: dict[int, str], spec: dict) -> str:
    out = ['<div type="textpart" subtype="toc">\n<head>Table des matières</head>\n']
    replacements = spec.get("title_replacements", {})
    split_spec = spec.get("split_first_title")
    page_spec = spec.get("page_refs", "p")
    stored = 0
    for n in range(spec["from"], spec["to"] + 1):
        rows = []
        for fields in table_entries(pages.get(n, "")):
            title = table_title(fields.get("titre", ""), replacements)
            label = page_label(fields.get("page", ""))
            if not title and not label:
                continue
            if n == spec["from"] and not rows and split_spec and split_spec["cut"].lower() in title.lower():
                cut = title.lower().rfind(split_spec["cut"].lower())
                rows.append(title[:cut] + ".")
                rows.append(split_spec["head"] + " — " + label)
                continue
            rows.append(title + (" — " + label if label else ""))
        if not rows:
            continue
        stored += 1
        body = "<lb/>".join(html.escape(row, quote=False) for row in rows)
        out.append(f'<div type="textpart" subtype="section" n="{page_spec}{stored}"><p>{body}</p></div>\n')
    out.append("</div>\n")
    return "".join(out)


def paragraph(s: str) -> str:
    s = squeeze(s).replace("ſ", "s").strip(LINE + " ")
    if not re.search(r"\w", re.sub("\x02[^\x03]*\x03", "", s)):
        return ""
    parts = []
    for part in s.split(LINE):
        part = re.sub(r"</?[A-Za-z][^>]*>", "", part)
        got = html.escape(part, quote=False)
        got = got.replace("\x02", '<hi rend="italic">').replace("\x03", "</hi>")
        parts.append(got)
    text = "<lb/>".join(parts)
    text = re.sub(r"@@LAISSE\|([^@]+)@@", lambda m: f'<milestone n="{m.group(1)}" unit="laisse"/>', text)
    text = re.sub(r"@@LINE\|([^@]+)@@", lambda m: f'<milestone n="{m.group(1)}" unit="line"/>', text)
    text = re.sub(r"@@STANZA\|([^@]+)@@", lambda m: f'<milestone n="{m.group(1).strip()}" unit="stanza"/>', text)
    if text.count("<hi") != text.count("</hi>"):
        text = re.sub(r"</?hi[^>]*>", "", text)
    return f"<p>{text}</p>"


def make_poem(pages: dict[int, str], spec: dict, *, raw_page: bool = False) -> str:
    raw = wikitext(pages.get(spec["page"], ""))
    blocks = wt.blocks(raw)
    out = [f'<div type="textpart" subtype="poem" n="{spec["n"]}">\n<head>{html.escape(spec["head"], quote=False)}</head>\n']
    count = 0
    for kind, text in blocks:
        if kind == "h4":
            continue
        body = paragraph(text)
        if not body:
            continue
        count += 1
        out.append(f'<div type="textpart" subtype="section" n="p{count}">{body}</div>\n')
    out.append("</div>\n")
    return "".join(out)


def folio_labels(index: str, wiki: str = "fr", namespace: str = "Livre") -> dict[int, str]:
    """Parse ProofreadPage's pagelist: 11=2 means folio 2r, 12=2v means 2v."""
    raw = fetch_index(index, wiki, namespace)
    parts = re.search(r"\|Pages=(.*?)(?:\n\|[A-Za-z]|\}\})", raw, re.S)
    if not parts:
        return {}
    out: dict[int, str] = {}
    for m in re.finditer(r"(\d+)(?:to(\d+))?=([^\s<>]+)", parts.group(1)):
        first = int(m.group(1))
        last = int(m.group(2) or first)
        value = m.group(3).strip()
        if value == "-" or not re.fullmatch(r"\d+[rv]?", value):
            continue
        for n in range(first, last + 1):
            if value.endswith(("r", "v")):
                out[n] = value
            else:
                out[n] = value + "r"
    return out


def main_body(pages: dict[int, str], spec: dict) -> tuple[str, str, list[dict]]:
    wiki = object.__new__(wt.Wiki)
    wiki.main = {}
    wiki.missing = []
    index = spec["index"]
    wiki.scans = {f"Page:{index}/{n}": s for n, s in pages.items()}
    raw = wiki.text(f'<pages index="{index}" from="{spec["body"]["from"]}" to="{spec["body"]["to"]}" />')
    blocks = wt.blocks(raw)

    chapters: list[dict] = []
    current = None
    for kind, value in blocks:
        if kind == "h4" and value.startswith("@@CHAPTER"):
            m = re.match(r"@@CHAPTER\|(\d+)\|(.*)", value, re.S)
            if not m:
                raise ValueError("bad chapter heading: " + value[:120])
            n = int(m.group(1))
            head = squeeze(m.group(2)).replace("ſ", "s")
            head = re.sub(r"\s*—\s*$", "", head).strip()
            current = {"n": n, "head": head, "blocks": []}
            chapters.append(current)
        elif current is not None:
            current["blocks"].append((kind, value))
        elif re.search(r"\w", re.sub("\x02[^\x03]*\x03", "", squeeze(value))):
            raise ValueError("text before the first chapter: " + squeeze(value)[:120])

    nums = [c["n"] for c in chapters]
    expected = spec.get("chapter_count", len(chapters))
    if nums != list(range(1, expected + 1)):
        raise ValueError(f"unexpected chapter numbers: {nums[:5]} ... {nums[-5:]}")

    final_poem = ""
    marker = spec.get("final_poem_marker")
    last = chapters[-1]["blocks"]
    if marker and last:
        kind, value = last[-1]
        if kind == "p" and LINE in value and marker in value:
            final_poem = make_poem({0: value}, {
                "page": 0, "n": spec.get("final_poem_n", "poeme-final"),
                "head": spec.get("final_poem_head", "Poème final"),
            })
            last.pop()

    out = []
    for chapter in chapters:
        out.append(f'<div type="textpart" subtype="chapter" n="{chapter["n"]}">\n')
        out.append(f'<head>{html.escape(chapter["head"], quote=False)}</head>\n')
        p = 0
        for kind, value in chapter["blocks"]:
            if kind == "h4":
                continue
            body = paragraph(value)
            if not body:
                continue
            p += 1
            out.append(f'<div type="textpart" subtype="section" n="p{p}">{body}</div>\n')
        out.append("</div>\n")
    return "".join(out), final_poem, chapters


def build_pages(pages: dict[int, str], spec: dict, title: str, wiki: str = "fr",
                namespace: str = "Livre") -> str:
    pattern = spec.get("folio_pattern")
    if pattern:
        labels = {n: m.group(1) for n, raw in pages.items() if (m := re.search(pattern, raw))}
    elif spec.get("folio_refs", False):
        labels = folio_labels(spec["index"], wiki, namespace)
    else:
        labels = {}
    first, last = spec["from"], spec["to"]
    out = [f'<div type="textpart" subtype="{spec.get("subtype", "poem")}" n="{spec.get("n", "1")}">\n']
    out.append(f'<head>{html.escape(spec.get("head", title), quote=False)}</head>\n')
    for position, n in enumerate(range(first, last + 1), start=1):
        raw = wikitext(pages.get(n, ""))
        blocks = wt.blocks(raw)
        pieces = []
        for kind, text in blocks:
            if kind == "h4":
                heading = squeeze(re.sub(LINE, " ", text))
                if heading:
                    pieces.append(f'<head>{html.escape(heading, quote=False)}</head>')
            else:
                body = paragraph(text)
                if body:
                    pieces.append(body)
        body = "".join(pieces)
        if not body:
            continue
        ref = labels.get(n) or f"p{position}"
        out.append(f'<div type="textpart" subtype="section" n="{html.escape(ref, quote=False)}">{body}</div>\n')
    out.append("</div>\n")
    return "".join(out)


def build_list(work: dict) -> str:
    spec = work["structure"]
    raw = fetch_wikitext(spec["page"], work.get("wiki", "fr"))
    entries = []
    for m in re.finditer(spec["pattern"], raw):
        number, caption = m.group(1), m.group(2)
        caption = squeeze(wt.plain(caption).replace("ſ", "s"))
        if caption:
            entries.append((number, caption))
    if not entries:
        raise ValueError("no entries matched in " + spec["page"])
    prefix = spec.get("n_prefix", "item")
    out = [f'<div type="textpart" subtype="book" n="1">\n<head>{html.escape(spec.get("head", work["title"]), quote=False)}</head>\n']
    for number, caption in entries:
        out.append(f'<div type="textpart" subtype="section" n="{prefix}{number}"><p>{html.escape(caption, quote=False)}</p></div>\n')
    out.append("</div>\n")
    return "".join(out)


def header(work: dict) -> str:
    lang = work.get("tei_lang", work["language"])
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{html.escape(work["title"])}</title><author>{html.escape(work["author"])}</author></titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence></availability></publicationStmt>
<sourceDesc>
<bibl>{html.escape(work["source_bibl"], quote=False)}</bibl>
<bibl>{html.escape(work["wikisource_bibl"], quote=False)}</bibl>
</sourceDesc>
</fileDesc>
<encodingDesc><p>{html.escape(work["encoding_note"], quote=False)}</p></encodingDesc>
</teiHeader>
<text xml:lang="{lang}"><body>
<div type="{work.get("wrapper_type", "translation")}" xml:lang="{lang}">
'''


def build_work(work: dict, pages: dict[int, str]) -> str:
    old = wt.LOCAL
    wt.LOCAL = german_template if work.get("template_style") == "german" else manuscript_template
    try:
        structure = work["structure"]
        if structure["kind"] == "chapters":
            spec = {**structure, "index": work["wikisource_index"]}
            toc = make_toc(pages, spec["toc"]) if "toc" in spec else ""
            opening = make_poem(pages, spec["opening_poem"]) if "opening_poem" in spec else ""
            body, closing, _ = main_body(pages, spec)
            content = toc + opening + body + closing
        elif structure["kind"] in ("verses", "pages"):
            spec = {**structure, "index": work["wikisource_index"]}
            content = build_pages(pages, spec, work["title"], work.get("wiki", "fr"),
                                  work.get("index_namespace", "Livre"))
        elif structure["kind"] == "list":
            content = build_list(work)
        elif structure["kind"] == "wikipages":
            content = build_wikipages(pages, structure, work["title"])
        else:
            raise ValueError("unknown structure kind: " + structure["kind"])
    finally:
        wt.LOCAL = old
    return header(work) + content + "</div>\n</body>\n</text>\n</TEI>\n"


def stats(tei: str) -> dict:
    root = ET.fromstring(tei)
    ns = {"t": "http://www.tei-c.org/ns/1.0"}
    chapters = root.findall(".//t:div[@subtype='chapter']", ns)
    sections = root.findall(".//t:div[@subtype='section']", ns)
    words = len(re.findall(r"\w+", "".join(root.itertext())))
    return {"chapters": len(chapters), "sections": len(sections), "words": words}


def find_work(manifest: dict, needle: str) -> dict:
    matches = [w for w in manifest["works"] if w["id"] == needle or w["id"].split(".")[-1] == needle]
    if len(matches) != 1:
        raise SystemExit(f"work {needle!r} matched {len(matches)} entries; use --list")
    return matches[0]


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--manifest", default=str(MANIFEST))
    ap.add_argument("--work", action="append", default=[])
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--output", default=None, help="exact output path for one work")
    ap.add_argument("--output-root", default=str(ROOT / "build/hf-crispfolio-sources"))
    ap.add_argument("--refresh", action="store_true")
    ap.add_argument("--update", action="store_true", help="write digests and counts back to manifest")
    args = ap.parse_args(argv)
    manifest_path = Path(args.manifest)
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    if args.list:
        for w in manifest["works"]:
            print(f"{w['id']}\t{w['author']}\t{w['title']}\t{w['wikisource_index']}")
        return 0
    if args.all:
        works = manifest["works"]
    elif args.work:
        works = [find_work(manifest, needle) for needle in args.work]
    else:
        ap.error("give --work, --all or --list")
    if args.output and len(works) != 1:
        ap.error("--output needs exactly one work")
    changed = False
    for work in works:
        if work["structure"]["kind"] == "list":
            pages = {}
            quality = {"qualities": {}, "blank": []}
        elif work["structure"]["kind"] == "wikipages":
            spec = work["structure"]
            pages, quality = fetch_wikipages(
                spec["category"], spec.get("suffix"), work.get("wiki", "fr"),
                spec.get("selector"), spec.get("exclude_suffix"),
            )
        else:
            first, last = work["pages"]
            cache = ROOT / "build/wikisource-manuscripts" / (work["id"].split(".")[-1] + ".json")
            pages = fetch_pages(work["wikisource_index"], first, last, cache, args.refresh,
                                work.get("wiki", "fr"), work.get("page_title"), work.get("allow_missing", False))
            pages = {n: raw for n, raw in pages.items() if first <= n <= last}
            quality = check_pages(pages, work.get("min_page_quality", 3))
        tei = build_work(work, pages)
        digest = hashlib.sha256(tei.encode()).hexdigest()
        counts = stats(tei)
        out = Path(args.output) if args.output else Path(args.output_root) / work["mirror_path"]
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(tei, encoding="utf-8")
        print(f"{work['id']}: {out} ({len(tei.encode())} bytes, {counts['chapters']} chapters, "
              f"{counts['sections']} sections, {counts['words']} words, sha256 {digest[:12]})")
        if args.update:
            work["bytes"] = len(tei.encode())
            work["sha256"] = digest
            work.update(counts)
            work["page_quality"] = quality
            changed = True
    if changed:
        manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
