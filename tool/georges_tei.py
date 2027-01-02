"""Convert Georges scan records into an importable, source-labelled TEI dictionary."""

import argparse
import json
from pathlib import Path
import xml.etree.ElementTree as ET


def write_tei(source, output, include_ocr=False):
    output.write("""<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>Georges 1843 · Lateinisch-deutsches Handwörterbuch · Auszüge</title>
<author>Karl Ernst Georges</author></titleStmt>
<publicationStmt><p>Leipzig 1843 · ETH-Bibliothek Zürich, Rar 45845 · PDM 1.0</p></publicationStmt>
<sourceDesc><p>https://doi.org/10.3931/e-rara-102286 · KI-Transkription ohne redaktionelle Prüfung</p></sourceDesc>
</fileDesc></teiHeader><text xml:lang="la"><body>
""")
    count = 0
    for line in source:
        a = json.loads(line)
        senses = [s for s in a["senses"] if s["reviewed"] or include_ocr]
        if not senses or not a["lemma"].strip():
            continue
        entry = ET.Element(
            "entry", {"xml:id": a["id"], "n": a["head"], "corresp": a["source"]}
        )
        ET.SubElement(ET.SubElement(entry, "form"), "orth").text = a["lemma"]
        ET.SubElement(entry, "gramGrp").text = " · ".join(
            filter(None, [a["head"], a["pos"], a["grammar"]])
        )
        for s in senses:
            node = ET.SubElement(entry, "sense", {"xml:id": s["id"], "n": s["label"]})
            status = "KI-Abgleich mit Scan" if s["reviewed"] else "OCR ungeprüft"
            ET.SubElement(node, "lbl").text = f"{s['label']} · {status}"
            ET.SubElement(node, "def", {"xml:lang": "de"}).text = s["definition"]
            for citation in s["citations"]:
                ET.SubElement(
                    ET.SubElement(node, "cit", type="example"), "quote"
                ).text = citation
        page = a["source"].split("/")[-1]
        ET.SubElement(entry, "note", type="source").text = (
            "Georges 1843 · ETH Zürich · https://www.e-rara.ch/zut/content/pageview/"
            + page
        )
        output.write(ET.tostring(entry, encoding="unicode") + "\n")
        count += 1
    output.write("</body></text></TEI>\n")
    return count


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--include-ocr", action="store_true")
    args = parser.parse_args()
    with (
        args.input.open(encoding="utf8") as source,
        args.output.open("x", encoding="utf8") as output,
    ):
        print(write_tei(source, output, args.include_ocr))
