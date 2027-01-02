"""Build a local TEI dictionary for CrispFolio's importTeiDictionary."""

from html.parser import HTMLParser
from pathlib import Path
import re
import tempfile
from xml.etree import ElementTree as ET


_INVALID_XML = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\ufffe\uffff]")


class _Entry(HTMLParser):
    """Treat the contents as inert HTML. DictUnifier permits unclosed <br>."""

    def __init__(self):
        super().__init__()
        self.title = None
        self.hidden = None
        self.parts = []
        self.closed = False

    def handle_starttag(self, tag, attrs):
        if self.hidden:
            return
        if tag == "d:entry":
            if self.title is not None:
                raise ValueError("Multiple articles in one dictionary record")
            self.title = dict(attrs).get("d:title") or ""
        elif tag in {"script", "style", "h1", "d:index"}:
            self.hidden = tag
        elif tag in {"p", "div", "br", "li", "tr", "td", "pre"}:
            self.parts.append("\n")

    def handle_endtag(self, tag):
        if self.hidden:
            if tag == self.hidden:
                self.hidden = None
        elif tag == "d:entry":
            self.closed = True
        elif tag in {"p", "div", "li", "tr", "pre"}:
            self.parts.append("\n")

    def handle_data(self, data):
        if not self.hidden:
            self.parts.append(data)


def _entry(title, word, body, language):
    if not title.strip() or not word.strip() or not body.strip():
        raise ValueError("Missing headword or definition")
    if _INVALID_XML.search(title + word + body):
        raise ValueError("Invalid XML character")
    entry = ET.Element("entry", n=title)
    form = ET.SubElement(entry, "form")
    ET.SubElement(form, "orth", {"xml:lang": language}).text = word
    sense = ET.SubElement(entry, "sense")
    for line in body.splitlines():
        if line.strip():
            ET.SubElement(sense, "def").text = " ".join(line.split())
    return ET.tostring(entry, encoding="unicode")


def write_tei(output, language, entries, *, render=_entry):
    """Write (source title, lookup word, plain body) triples and return the count."""
    if not re.fullmatch(r"[a-zA-Z]{2,8}(?:-[a-zA-Z0-9]{1,8})*", language):
        raise ValueError("Expected a language tag such as la or grc")
    output = Path(output)
    if output.exists():
        raise FileExistsError(f"Output already exists: {output}")
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        target = Path(tmp) / "dictionary.xml"
        with target.open("w", encoding="utf-8") as out:
            out.write('<?xml version="1.0" encoding="UTF-8"?>\n'
                      '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>\n')
            count = 0
            for count, (title, word, body) in enumerate(entries, 1):
                try:
                    out.write(render(title, word, body, language) + "\n")
                except ValueError as exc:
                    raise ValueError(f"Entry {count}: {exc}") from exc
            out.write("</body></text></TEI>\n")
        if not count:
            raise ValueError("No dictionary entries")
        output.hardlink_to(target)
    return count
