"""Generate an evidence-only OCP inventory and explicitly reviewed edition manifest.

Run against the downloaded pinned static/docs tree; never select a licence
from a filename, a language, a publication date or the repository grant alone.
The allowlist below names the specific version and witness that was reviewed.
Unlisted material is a research lead, not a distributable source.
"""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

REVISION = "95da2588e0bf9caaf3dce924ecd55d187c139f49"
UPSTREAM = "https://github.com/OnlineCriticalPseudepigrapha/Online-Critical-Pseudepigrapha"
RAW = "https://raw.githubusercontent.com/OnlineCriticalPseudepigrapha/Online-Critical-Pseudepigrapha/"
GRANT = f"{UPSTREAM}/blob/{REVISION}/README.md#-license"
# file, version index, exact siglum, ID, ISO language, edition.
# These name historical editions whose underlying text is public domain;
# the OCP digital encoding remains CC BY 4.0. No automatic new entries.
REVIEWED = [
    ("AdamEve", 0, "Tischendorf", "adam-eve-tischendorf", "grc", "Tischendorf 1866"),
    ("ApEzra", 0, "Tisch", "apocalypse-ezra-tischendorf", "grc", "Tischendorf 1866"),
    ("DeAdam", 0, "Förster", "creation-adam-foerster", "la", "Förster 1908"),
    ("LetAris", 0, "Thackeray", "aristeas-thackeray", "grc", "Thackeray in Swete 1914"),
    ("Mois", 0, "Ceriani", "assumption-moses-ceriani", "la", "Ceriani 1861"),
    ("NarrMois", 0, "Vass", "narrative-moses-joshua-vassiliev", "grc", "Vassiliev 1893"),
    ("OrMan", 1, "Ryle", "prayer-manasseh-ryle", "en", "Ryle in Charles 1913"),
    ("PenAdam", 0, "Iss", "repentance-adam-issaverdens", "en", "Issaverdens 1901"),
    ("PsPhoc", 0, "Bergk", "pseudo-phocylides-bergk", "grc", "Bergk 1882"),
    ("Sedrach", 0, "James", "apocalypse-sedrach-james", "grc", "James 1893"),
    ("SibOr", 0, "Geffcken", "sibylline-oracles-geffcken", "grc", "Geffcken 1902"),
    ("TAbr", 0, "James", "testament-abraham-a-james", "grc", "James 1892 recension A"),
    ("TAbr", 1, "James", "testament-abraham-b-james", "grc", "James 1892 recension B"),
    ("THez", 0, "Charles", "testament-hezekiah-charles", "en", "Charles 1900 (includes contextual reading)"),
    ("ThrenSeila", 0, "Phill", "lament-seila-james", "la", "James 1893 manuscript excerpt"),
    ("ThrenSeila", 1, "James1917", "lament-seila-james-en", "en", "James 1917 LAB parallel, not exact translation of excerpt"),
    ("TracSem", 0, "Mingana", "treatise-shem-mingana", "syc", "Mingana 1917 Syriac"),
    ("TracSem", 0, "Trans", "treatise-shem-mingana-en", "en", "Mingana 1917 English"),
    ("AndronAsaph", 0, "Mingana", "andronicus-asaph-mingana", "syc", "Mingana 1917 Syriac"),
    ("AndronAsaph", 0, "Trans", "andronicus-asaph-mingana-en", "en", "Mingana 1917 English"),
    ("VisEl", 0, "DeBruyne", "vision-elijah-de-bruyne", "la", "De Bruyne 1925"),
]
LANGUAGE = {"grc": "Greek", "la": "Latin", "en": "English", "syc": "Syriac"}

def digest(data):
    return hashlib.sha256(data).hexdigest()

def text(element):
    return " ".join(" ".join(element.itertext()).split())

def build(folder):
    inventory, editions = [], []
    expected = {(f, i, w) for f, i, w, *_ in REVIEWED}
    for path in sorted(folder.glob("*.xml")):
        data = path.read_bytes()
        root = ET.fromstring(data)
        row = dict(file=path.name, bytes=len(data), sha256=digest(data),
                   format=root.tag.rsplit("}", 1)[-1],
                   source=f"{RAW}{REVISION}/static/docs/{path.name}")
        if root.tag != "book":
            row["status"] = "excluded pending edition-specific review"
            for el in root.iter():
                if el.tag.rsplit("}", 1)[-1] in {"licence", "license"}:
                    row["declared_licence"] = el.get("target") or text(el)
            if path.stem == "DeathJos":
                row["reason"] = "Unreviewed draft transcription; no import into high-quality corpus."
            if path.stem == "ApDan_TEI":
                row["reason"] = "CC BY-NC declaration, but third-party Logos source grant needs corroboration."
            inventory.append(row)
            continue
        row["title"] = root.get("title")
        row["versions"] = []
        for i, v in enumerate(root.findall("version")):
            witnesses = []
            for ms in v.findall("manuscripts/ms"):
                w = ms.get("abbrev")
                bib = [text(b) for b in ms.findall("bibliography")]
                review = next((x for x in REVIEWED if x[:3] == (path.stem, i, w)), None)
                status = "approved A" if review else "held"
                reason = "Not yet individually cleared"
                if w == "OCP-Trans":
                    reason = "Translation provenance/editor not established"
                elif any("not yet proofread" in b.lower() for b in bib):
                    reason = "Unproofread OCR, deferred"
                elif review:
                    reason = "Reviewed historical underlying edition; OCP encoding CC BY 4.0"
                witnesses.append(dict(siglum=w, language=ms.get("language"),
                                      bibliography=bib, status=status, reason=reason))
                if not review:
                    continue
                _, _, _, slug, lang, edition = review
                if ms.get("language") != LANGUAGE[lang] or not bib:
                    raise ValueError(f"Witness identity changed: {path.name} {i} {w}")
                expected.remove((path.stem, i, w))
                editions.append(dict(file=path.name, sha256=digest(data),
                                     version=i, version_title=v.get("title"), witness=w,
                                     alternatives=[], tier="A",
                                     info=dict(id=f"ocp.{slug}", title=root.get("title"),
                                               edition=edition, language=lang,
                                               licence="CC-BY-4.0",
                                               attribution="Online Critical Pseudepigrapha, Ian W. Scott and Ken M. Penner (eds.); " + "; ".join(bib),
                                               source=row["source"], revision=REVISION, references="plain",
                                               notes=["Selected witness only, not an eclectic reconstruction.",
                                                      f"OCP version {i}: {v.get('title')}; siglum {w}.",
                                                      "Source divisions and unit identifiers retained; no inferred morphology.",
                                                      f"Digital edition rights: {GRANT}"])))
            row["versions"].append(dict(index=i, title=v.get("title"), language=v.get("language"),
                                        units=len(v.findall(".//unit")), witnesses=witnesses))
        inventory.append(row)
    if expected:
        raise ValueError(f"Missing approved source(s): {expected}")
    if len(inventory) != 70:
        raise ValueError(f"Expected pinned inventory of 70 files; found {len(inventory)}")
    return dict(revision=REVISION, grant=GRANT, files=inventory), dict(revision=REVISION, editions=editions)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for name, result in zip(("ocp_inventory.json", "ocp_editions.json"), build(args.source)):
        (args.output / name).write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n")

if __name__ == "__main__":
    main()
