"""Generate the Drey page concordance and stage hash-checked scan previews."""
import argparse
import gzip
import hashlib
import json
from pathlib import Path
import re
import struct


def lines(folder, layer):
    """Read stable line annotations from a shipped FOLIO1 download."""
    name = f"drey-1819-unified-{layer}"
    data = gzip.decompress((folder / f"{name}.folio.gz").read_bytes())
    if data[:8] != b"FOLIO1\n\n":
        raise ValueError(name)
    end = 12 + struct.unpack_from("<I", data, 8)[0]
    header = json.loads(data[12:end])
    base = (end + 3) & ~3

    def section(key):
        start, length = header["sections"][key]
        return data[base+start:base+start+length]

    starts = [s for s, in struct.iter_unpack("<I", section("starts"))][:-1]
    result = [a for a in json.loads(section("annotations")) if a["t"] == "line"]
    if header["info"]["id"] != name or [a["s"] for a in result] != starts:
        raise ValueError(f"{name}: expected one line annotation per passage")
    return header["info"]["revision"], [a["d"]["id"] for a in result]


def generate(root, packs, target):
    rows = json.loads((root / "source-map.json").read_bytes())
    notes = json.loads((root / "apparatus.json").read_bytes())
    # Page-level editorial questions, not automated judgments on individual lines.
    uncertain = {6, 20, 44, 51, 52, 53, 54, 62, 63, 64, 65, 70, 89, 94, 109, 125,
                 146, 148, 178, 190, 194, 199, 209, 217, 228, 253}
    notes.update({"6": "Die Akzente von ευσεβεια sind nicht lesbar.",
                  "20": "Zeile 14: „einzigen“ oder „einigen“ vor „Lieblingsvolk“?",
                  "44": "Anmerkung zur Exegetik: Schlusszeichen nach „bilden“ und Verweiszeichen prüfen.",
                  "70": "Die letzte Silbe „be-“ ist nach dem Anschluss „ſtändig“ auf S. 71 erschlossen."})
    pages = {}
    target.mkdir(parents=True, exist_ok=True)
    for row in rows:
        n = str(row["page"])
        if not re.fullmatch(r"title|[IV]+|[0-9]+", n) or n in pages:
            raise ValueError(n)
        image = (root / "scans" / f"{n}.png").read_bytes()
        if hashlib.sha256(image).hexdigest() != row["preview_sha256"]:
            raise ValueError(f"Wrong scan for {n}")
        (target / f"{n}.png").write_bytes(image)
        pages[n] = dict(witness=row["witness"], leaf=row["leaf"], url=row["url"])
        if n in notes and (int(n) in uncertain if n.isdecimal() else True):
            pages[n]["note"] = notes[n]
        if n.isdecimal() and int(n) in uncertain:
            pages[n]["uncertain"] = True
    expected = ["title", "III", "IV", "V", "VI", "VII", "VIII", *map(str, range(1, 256))]
    if list(pages) != expected or any(not pages[str(n)].get("note") for n in uncertain):
        raise ValueError("Check page sequence and editorial questions")
    reading, paragraphs = lines(packs, "reading")
    diplomatic, physical = lines(packs, "diplomatic")
    lookup = {}
    for i, ids in enumerate(paragraphs):
        for block in ids.split():
            if block in lookup:
                raise ValueError(f"Duplicate block {block}")
            lookup[block] = i
    spans = []
    for i, line in enumerate(physical):
        match = re.fullmatch(r"drey_p(.+)-b(\d+)-l\d+", line)
        if not match:
            raise ValueError(line)
        n, b = match.groups()
        p = lookup[f"p{n}b{b}"]
        if not spans or spans[-1][:2] != [p, n]:
            spans.append([p, n, i])
    if ({p for p, _, _ in spans} != set(range(len(paragraphs))) or
            [n for i, (_, n, _) in enumerate(spans) if not i or spans[i-1][1] != n] != expected or
            [s[0] for s in spans] != sorted(s[0] for s in spans)):
        raise ValueError("Incomplete or out-of-order concordance")
    return dict(pages=pages, spans=spans, reading=reading, diplomatic=diplomatic,
                paragraphs=len(paragraphs), lines=len(physical))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("edition", type=Path)
    args = parser.parse_args()
    output = generate(args.edition, Path("build/drey"), Path("build/drey-scans"))
    Path("app/assets/drey_proof.json").write_text(json.dumps(
        output, ensure_ascii=False, separators=(",", ":"))+"\n", encoding="utf-8")
