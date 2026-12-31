"""Convert local, ordered Sefaria Jastrow lexicon_entry JSONL to TEI.

No HTTP requests, database credentials or scraping. See README.md for inputs.
"""

import argparse
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import tempfile
from xml.etree import ElementTree as ET

EDITION = "London, Luzac, 1903"
PARENT = "Jastrow Dictionary"
LETTERS = "אבגדהוזחטיכלמנסעפצקרשת"


class _Prose(HTMLParser):
    def __init__(self):
        super().__init__()
        self.parts = []
        self.refs = []
        self.hidden = False

    def handle_starttag(self, tag, attrs):
        if tag in {"script", "style"}:
            self.hidden = True
        elif tag in {"br", "p", "div"}:
            self.parts.append(" ")
        elif tag == "a" and (ref := dict(attrs).get("data-ref")):
            self.refs.append(ref)

    def handle_endtag(self, tag):
        if tag in {"script", "style"}:
            self.hidden = False

    def handle_data(self, text):
        if not self.hidden:
            self.parts.append(text)


def _clean(text, refs):
    if not isinstance(text, str):
        raise ValueError("Expected a text field")
    parser = _Prose()
    parser.feed(text)
    parser.close()
    refs.extend(parser.refs)
    return " ".join("".join(parser.parts).split())


def _sense(parent, data, refs):
    sense = ET.SubElement(parent, "sense")
    grammar = data.get("grammar", {})
    stem = [grammar.get("verbal_stem", ""), *grammar.get("binyan_form", [])]
    if any(stem):
        ET.SubElement(sense, "gramGrp").text = " ".join(stem).strip()
    if data.get("number"):
        sense.set("n", str(data["number"]))
    for field in ("definition", "alternative", "notes"):
        if data.get(field):
            ET.SubElement(
                sense, "def" if field == "definition" else "note"
            ).text = _clean(data[field], refs)
    for sub in data.get("senses", []):
        _sense(sense, sub, refs)


def _entry(row):
    head = row["headword"]
    refs = list(row.get("refs", []))
    content = row.get("content", {})
    entry = ET.Element("entry", {"xml:id": "jastrow-" + row["rid"], "n": head})
    form = ET.SubElement(entry, "form")
    # Keep editorial markers and homograph labels out of the lookup key.
    printed, _, equivalent = head.partition(" = ")
    key = re.sub(r"\s+(?:[²³⁴⁵⁶]|[IVX]+)$", "", printed.lstrip("* "))
    ET.SubElement(form, "orth", {"xml:lang": "he"}).text = key
    if key != printed:
        ET.SubElement(form, "gramGrp", type="label").text = printed
    if equivalent:
        ET.SubElement(entry, "xr").text = "= " + equivalent
    for field, role in (("alt_headwords", "variant"), ("plural_form", "plural")):
        for alt in row.get(field, []):
            ET.SubElement(form, "orth", type=role).text = alt
    for label in (
        content.get("morphology"),
        row.get("language_code"),
        row.get("language_reference"),
    ):
        if label:
            ET.SubElement(form, "gramGrp").text = _clean(label, refs)
    for sense in content.get("senses", []):
        _sense(entry, sense, refs)
    for field in ("notes", "derivatives"):
        if row.get(field):
            ET.SubElement(entry, "note", type=field).text = _clean(row[field], refs)
    if not any(
        (e.text or "").strip() for tag in ("def", "note") for e in entry.iter(tag)
    ):
        # The source contains two equivalences and four bare headings.
        # Keep their addresses without manufacturing a definition.
        if content.get("senses") not in ([], [{}]):
            raise ValueError(f"No definition or note for {row['rid']}")
        if not equivalent:
            note = ET.SubElement(entry, "note", type="source-gap")
            note.text = "[…]"
            ET.SubElement(note, "gap", reason="absent", unit="definition")
    if refs:
        ET.SubElement(entry, "note", type="references").text = " · ".join(
            dict.fromkeys(refs)
        )
    rendered = ET.tostring(entry, encoding="unicode")
    ET.fromstring(rendered)  # Reject control characters invalid in XML.
    return rendered


def validate_metadata(versions, schema):
    exact = [
        v
        for v in versions
        if v.get("title") == "Jastrow"
        and v.get("language") == "en"
        and v.get("versionTitle") == EDITION
    ]
    if (
        len(exact) != 1
        or exact[0].get("license") != "Public Domain"
        or exact[0].get("digitizedBySefaria") is not True
    ):
        raise ValueError("Expected the public-domain Sefaria Jastrow edition")
    nodes = [
        n for n in schema["schema"]["nodes"] if n.get("nodeType") == "DictionaryNode"
    ]
    if (
        schema["title"] != "Jastrow"
        or len(nodes) != 1
        or nodes[0].get("lexiconName") != PARENT
    ):
        raise ValueError("Expected the Jastrow dictionary schema")
    node = nodes[0]
    if (node["firstWord"], node["lastWord"]) != ("א", "תתנא") or "".join(
        hw for hw, _ in node["headwordMap"]
    ) != LETTERS:
        raise ValueError("Unexpected dictionary boundaries or alphabet")


def convert(source, output, versions, schema):
    validate_metadata(
        json.loads(versions.read_bytes()), json.loads(schema.read_bytes())
    )
    if output.exists():
        raise FileExistsError(output)
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        target = Path(tmp) / "jastrow.xml"
        last = None
        seen = set()
        letters = set()
        with (
            source.open(encoding="utf-8") as data,
            target.open("w", encoding="utf-8") as xml,
        ):
            xml.write(
                '<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc>'
                "<titleStmt><title>Jastrow · Hebrew and Aramaic dictionary</title>"
                "<author>Marcus Jastrow</author></titleStmt>"
                f"<editionStmt><edition>{EDITION}</edition></editionStmt>"
                "<publicationStmt><p>Private conversion</p></publicationStmt>"
                "<sourceDesc><p>Sefaria, https://www.sefaria.org/Jastrow</p></sourceDesc>"
                "</fileDesc></teiHeader><text><body>\n"
            )
            for line in data:
                row = json.loads(line)
                rid, head = row["rid"], row["headword"]
                if row["parent_lexicon"] != PARENT or not re.fullmatch(
                    r"[A-Za-z0-9._-]+", rid
                ):
                    raise ValueError("Unexpected lexicon or record ID")
                if not head.strip() or head in seen:
                    raise ValueError(f"Empty or repeated headword at {rid}")
                if last is None:
                    if head != "א" or row.get("prev_hw"):
                        raise ValueError("Missing first headword")
                elif (
                    rid <= last["rid"]
                    or last.get("next_hw") != head
                    or row.get("prev_hw") != last["headword"]
                ):
                    raise ValueError(f"Broken entry sequence at {rid}")
                seen.add(head)
                letters.update(head.lstrip("* ")[:1])
                xml.write(_entry(row) + "\n")
                last = row
            if (
                not last
                or last["headword"] != "תתנא"
                or last.get("next_hw")
                or set(LETTERS) - letters
            ):
                raise ValueError("Incomplete alphabet or final entry")
            xml.write("</body></text></TEI>\n")
        output.hardlink_to(target)
    return len(seen)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    for name in ("source", "output", "versions", "schema"):
        cli.add_argument(name, type=Path)
    args = cli.parse_args()
    try:
        print(convert(**vars(args)), "entries")
    except (OSError, KeyError, TypeError, ValueError, ET.ParseError) as error:
        cli.error(str(error))
