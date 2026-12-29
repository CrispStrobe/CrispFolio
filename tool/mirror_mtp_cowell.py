"""Reproduce the paired Cowell Sanskrit and English texts from the ABT bilingual EPUB."""
import argparse
from collections import Counter
import difflib
import html.entities
from io import BytesIO
import json
from pathlib import Path
import re
import unicodedata
import xml.etree.ElementTree as ET
import zipfile

from mirror_dcgas_arabic import merge, publish
from mirror_mtp_sarit import BASE, Q, REV, SECOND, fetch, sha, validate, verify_records

DIR = Path(__file__).parent
REG = DIR / "mtp_cowell.json"
PIN = DIR / "mtp_cowell_revision.json"
PREFIX = "mtp-cowell-b01"
URL = "https://ancient-buddhist-texts.net/Texts-and-Translations/Buddhacarita/Buddhacarita.epub"
RIGHTS = "https://ancient-buddhist-texts.net/Miscellaneous/Copyright-Notice.htm"
LICENSE = "https://creativecommons.org/licenses/by-sa/3.0/"
EPUB = "d9044881ad653773814c8d6d9445b1233065572d9dd668dfa4f331411c3ab04b"
SARIT = "c648de6fdd6fa63c507e2b52744348be9e38d445"
LENGTHS = (94,56,65,103,87,68,58,87,82,41,73,118,73,32)
CREDIT = ("E. B. Cowell, English translation. Digital edition by Ānandajoti Bhikkhu, Ancient Buddhist Texts. "
          "Numbered English paragraphs only, with whitespace normalized, notes and markers omitted, "
          "references added. CC BY-SA 3.0. " + LICENSE + " " + URL)
SCOPE = ("Books I–XIV through the end of the original part. Excludes later continuation. "
         "Repeated numbers in IX distinguished by a/b. Structural matches remain unreviewed.")


def norm(s):
    s = re.sub(r"\(([^()]*?) C[^()]*?\)", r"\1", s).replace("X(C","").replace("C)","")
    return "".join(c for c in unicodedata.normalize("NFD", s.lower()) if "a" <= c <= "z")


def anchors(xml):
    root = validate(json.loads(SECOND.read_bytes())["works"][0], xml)
    out = {}
    for g in root.iter(Q("lg")):
        for note in g.iter(Q("note")):
            note.text = ""
        text = "".join(g.itertext()).strip()
        hit = re.search(r"\|\|(\d+\.\d+)\|$", text)
        extra = re.search(r"\|(1\.\d+)\| C\)$", text)
        if hit:
            out[hit[1]] = norm(text)
        elif extra:
            out["cowell."+extra[1]] = norm(text)
        elif text.endswith("| C)"):
            out["cowell.13.supplement"] = norm(text)
    return out


def paragraphs(z, book):
    raw = z.read(f"Ops/{book+4:03}.html").decode()
    raw = re.sub(r"&([a-zA-Z]+);", lambda m: "&#"+str(html.entities.name2codepoint[m[1]])+";", raw)
    for p in ET.fromstring(raw).findall(".//{*}p"):
        for br in p.findall(".//{*}br"):
            br.tail = " "+(br.tail or "")
        text = " ".join(re.sub(r"\{\d+\}", "", "".join(p.itertext())).split())
        if text == "[Here ends the original part of Buddhacarita]":
            break
        if text:
            yield text


def extract(epub, xml):
    if sha(epub) != EPUB:
        raise ValueError("Unreviewed EPUB")
    base = anchors(xml)
    root = ET.Element("TEI", xmlns="http://www.tei-c.org/ns/1.0")
    desc = ET.SubElement(ET.SubElement(root, "teiHeader"), "fileDesc")
    ET.SubElement(ET.SubElement(desc, "titleStmt"), "title").text = "Buddhacarita · Cowell"
    availability = ET.SubElement(ET.SubElement(desc, "publicationStmt"), "availability")
    ET.SubElement(availability, "licence", target=LICENSE).text = CREDIT
    ET.SubElement(ET.SubElement(desc, "sourceDesc"), "p").text = RIGHTS
    body = ET.SubElement(ET.SubElement(root, "text", {"xml:lang":"en"}), "body")
    used = set()
    with zipfile.ZipFile(BytesIO(epub)) as z:
        for book, length in enumerate(LENGTHS, 1):
            lines = list(paragraphs(z, book))
            english = [(j, int(m[1])) for j,s in enumerate(lines) if (m := re.match(r"^(\d+)\. ",s))]
            labels = [i-10 if book == 9 and i >= 52 else i for i in range(1,length+1)]
            if [n for j,n in english] != labels:
                raise ValueError(f"Unreviewed numbering in book {book}")
            counts = Counter(labels)
            start = 0
            pairs = []
            for j,n in english:
                source = " ".join(lines[start:j])
                if start == 0 and source.startswith("["):
                    source = source.split("]",1)[1]
                start = j+1
                local = f"{book}.{n}"
                target = local
                other = re.search(r"\((?:\d+\.\s*)?(\d+)\)$", source)
                if other:
                    target = f"{book}.{other[1]}"
                elif source.endswith("*"):
                    target = "cowell.13.supplement" if book == 13 else "cowell."+local
                if counts[n] > 1:
                    local += "b" if other else "a"
                score = difflib.SequenceMatcher(None, norm(source), base.get(target,"")).ratio()
                # A printed correspondence must also have Sanskrit text support.
                pairs.append((local, lines[j], target if score >= 0.75 else None))
            if book == 11:
                # The English order differs from the adjacent Sanskrit here.
                # Confirmed by the SARIT note and the coal/dream comparisons.
                if "coal" not in pairs[28][1] or "dream" not in pairs[29][1]:
                    raise ValueError("Changed order at 11.29–30")
                x,y = pairs[28:30]
                pairs[28:30] = [(*x[:2],y[2]), (*y[:2],x[2])]
            for local, value, target in pairs:
                p = ET.SubElement(body, "p", n=local)
                p.text = value
                if target:
                    if target in used:
                        raise ValueError("Duplicate alignment "+target)
                    used.add(target)
                    p.set("corresp","urn:crispfolio:sarit:"+target)
    return ET.tostring(root, encoding="utf-8", xml_declaration=True), len(used)


SA_REG = DIR / "mtp_cowell_sa.json"
SA_PIN = DIR / "mtp_cowell_sa_revision.json"
SA_PREFIX = "mtp-cowell-sa-b01"
SA_CREDIT = ("E. B. Cowell, Sanskrit edition. Peter Schreiner, electronic database. "
             "Ānandajoti Bhikkhu, Ancient Buddhist Texts, digital edition. "
             "Paired Sanskrit stanzas extracted and joined, notes omitted, "
             "references added. CC BY-SA 3.0. " + LICENSE + " " + URL)
SA_SCOPE = ("Sanskrit paired with the numbered English paragraphs in Books I–XIV, "
            "including the supplementary opening. Original markers retained. "
            "Repeated Book IX numbers use a/b. English 11.29 and 11.30 are reversed. "
            "The separate unnumbered interpolation before 12.89 is excluded.")


def sanskrit(epub, xml):
    # Rebuild and verify the English witness first. Keep its HF receipt immutable.
    english, _ = extract(epub, xml)
    check(json.loads(REG.read_bytes())["works"][0], english)
    root = ET.fromstring(english)
    root.find(".//"+Q("title")).text = "Buddhacarita · Cowell Sanskrit"
    root.find(".//"+Q("licence")).text = SA_CREDIT
    text = root.find(Q("text"))
    text.set("{http://www.w3.org/XML/1998/namespace}lang", "sa-Latn")
    ps = text.findall(Q("body")+"/"+Q("p"))
    target = {p.get("n"): p.get("corresp") for p in ps}
    count = 0
    with zipfile.ZipFile(BytesIO(epub)) as z:
        for book in range(1, len(LENGTHS)+1):
            pending = []
            for line in paragraphs(z, book):
                if not re.match(r"^\d+\. ", line):
                    pending.append(line)
                    continue
                p = ps[count]
                if p.text != line:
                    raise ValueError("English paragraph drift")
                n = p.get("n")
                if pending and pending[0].startswith("["):
                    pending.pop(0)
                if n == "12.89":
                    if (len(pending) != 3 or not pending[0].endswith("(12.91)")
                            or not pending[1].startswith("(Then he saw five")):
                        raise ValueError("Unexpected 12.91 supplement")
                    pending = pending[2:]
                if not pending or any("|" not in part for part in pending):
                    raise ValueError("Missing or mixed Sanskrit group "+n)
                p.text = " ".join(pending)
                # Several stanzas carry the label at the caesura, not the end.
                book_no, verse = n.rstrip("ab").split(".")
                if not re.search(rf"\|\s*{book_no}\.\s*{verse}(?!\d)", p.text):
                    raise ValueError("Sanskrit label disagrees with paired paragraph "+n)
                pending = []
                english_ref = {"11.29":"11.30", "11.30":"11.29"}.get(n, n)
                if target[english_ref]:
                    p.set("corresp", target[english_ref])
                count += 1
    if count != len(ps):
        raise ValueError("Incomplete paired Sanskrit")
    # Keep the default namespace and the original TEI hierarchy.
    ET.register_namespace("", "http://www.tei-c.org/ns/1.0")
    return ET.tostring(root, encoding="utf-8", xml_declaration=True)


def record(r):
    language = r.get("language", "en")
    if language not in {"sa", "en"}:
        raise ValueError("Unexpected Cowell language")
    sa = language == "sa"
    variant = language+"-tei"
    a, w = "asvaghosa", "buddhacarita"
    s = ("abt-sanskrit-" if sa else "abt-cowell-")+EPUB[:12]
    title = "Buddhacarita · Sanskrit" if sa else "Buddhacarita · English"
    edition = "E. B. Cowell, Sanskrit, Ancient Buddhist Texts" if sa else "E. B. Cowell, Ancient Buddhist Texts"
    path = f"authors/{a}/works/{w}"
    sid = f"{a}/{w}/{s}"
    shared = dict(author=a, work=w, source=s, tier="B", licence="CC-BY-SA-3.0",
                  quality="historical-etext", credit=SA_CREDIT if sa else CREDIT, notes=SA_SCOPE if sa else SCOPE)
    return dict(
        authors=dict(id=a, name="Aśvaghoṣa", works_path=f"authors/{a}/works"),
        works=dict(id=a+"/"+w, author=a, work=w, title="Buddhacarita", directory=path),
        sources=dict(id=sid, title=title, edition=edition,
                     publisher="Ancient Buddhist Texts", url=URL, collection=SA_PREFIX if sa else PREFIX,
                     rights=dict(uri=LICENSE, evidence=RIGHTS), **shared),
        variants=dict(id=sid+"/"+variant, variant=variant, path=f"{path}/{s}/{variant}.xml",
                      language=language, script="Latn", format="xml", bytes=r["bytes"],
                      sha256=r["sha256"], source_url=URL, **shared))


def check(r, data):
    if (r["epub_sha256"] != EPUB or r["url"] != URL or r["licence"] != "CC-BY-SA-3.0"
            or r["rights"] != RIGHTS or r["sarit_revision"] != SARIT
            or sha(data) != r["sha256"] or len(data) != r["bytes"]):
        raise ValueError("Cowell provenance or payload mismatch")
    root = ET.fromstring(data)
    ps = root.findall(".//"+Q("body")+"/"+Q("p"))
    refs = {p.get("n") for p in ps}
    links = [p.get("corresp") for p in ps if p.get("corresp")]
    if (any(not re.fullmatch(r"[1-9]\d*\.[1-9]\d*[ab]?", ref or "") for ref in refs)
            or any(not re.fullmatch(r"urn:crispfolio:sarit:(?:[1-9]\d*\.[1-9]\d*|cowell\.(?:1\.[1-9]\d*|13\.supplement))", link)
                   for link in links)):
        raise ValueError("Malformed Cowell references")
    sa = r.get("language") == "sa"
    if root.find(Q("text")).get("{http://www.w3.org/XML/1998/namespace}lang") != ("sa-Latn" if sa else "en"):
        raise ValueError("Unexpected Cowell language")
    if (len(ps) != sum(LENGTHS) or len(refs) != len(ps) or len(links) != len(set(links))
            or len(links) != r["links"] or root.findtext(".//"+Q("licence")) != (SA_CREDIT if sa else CREDIT)):
        raise ValueError("Incorrect Cowell extent or credits")


def restore(output, tables):
    return sum(restore_batch(output, tables, reg) for reg in (REG, SA_REG))


def restore_batch(output, tables, reg):
    raw = reg.read_bytes()
    r, = json.loads(raw)["works"]
    rec = record(r)
    audit = output / "audit" / (rec["sources"]["collection"]+"-"+sha(raw)+".json")
    payload = output / rec["variants"]["path"]
    old = output / "catalog/variants.jsonl"
    if not audit.exists() and not payload.exists() and not (
            old.exists() and rec["variants"]["id"] in old.read_text()):
        return 0
    if audit.read_bytes() != raw:
        raise ValueError("Cowell audit differs")
    check(r, payload.read_bytes())
    merge(tables, {}, [rec])
    return 1


def rows():
    yield from batch_rows(REG, PIN)
    yield from batch_rows(SA_REG, SA_PIN)


def batch_rows(reg, receipt):
    if not receipt.exists():
        return
    pin = json.loads(receipt.read_bytes())
    raw = reg.read_bytes()
    rev = pin["hf_revision"]
    if not REV.fullmatch(rev) or pin["registry_sha256"] != sha(raw) or pin.get("witnesses") != 1:
        raise ValueError("Unverified Cowell pin")
    r, = json.loads(raw)["works"]
    rec = record(r)
    v = rec["variants"]
    suffix = "cowell-sa" if v["language"] == "sa" else "cowell"
    yield ["mtp-sanskrit-b.asvaghosa.buddhacarita-"+suffix,v["language"],str(round(v["bytes"]/1000)),
           "Aśvaghoṣa",rec["sources"]["title"],rec["sources"]["edition"],
           "|".join((v["path"],rev,v["sha256"])),v["licence"],v["credit"],"plain","","","",v["notes"],URL]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path)
    parser.add_argument("--publish",action="store_true")
    parser.add_argument("--verify-revision")
    parser.add_argument("--sanskrit", action="store_true")
    args = parser.parse_args()
    reg, prefix = (SA_REG, SA_PREFIX) if args.sanskrit else (REG, PREFIX)
    raw = reg.read_bytes()
    r, = json.loads(raw)["works"]
    if args.verify_revision:
        rev = args.verify_revision
        if not REV.fullmatch(rev):
            parser.error("Immutable revision required")
        verify_records(reg,lambda path:fetch(BASE+rev+"/"+path,100_000_000),prefix,record,check)
        print(json.dumps(dict(hf_revision=rev,registry_sha256=sha(raw),witnesses=1)),flush=True)
    else:
        if not args.output:
            parser.error("--output required")
        path = json.loads(SECOND.read_bytes())["works"][0]["path"]
        epub, xml = fetch(URL,2_000_000), fetch(BASE+SARIT+"/"+path,500_000)
        data = sanskrit(epub, xml) if args.sanskrit else extract(epub, xml)[0]
        check(r,data)
        rec = record(r)
        dest = args.output/rec["variants"]["path"]
        dest.parent.mkdir(parents=True,exist_ok=True)
        if dest.exists() and dest.read_bytes() != data:
            raise ValueError("Immutable local collision")
        dest.write_bytes(data)
        if args.publish:
            publish(args.output,[rec],raw,audit_prefix=prefix,message="Buddhacarita · Cowell "+rec["variants"]["language"]+" passages, ABT")
