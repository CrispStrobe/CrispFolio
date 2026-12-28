"""Publish only PAGE XML and reading excerpts from the versioned BLB ground truth.

Source images remain in a transient upstream ZIP, are never extracted or
uploaded. Language labels describe the training partition, not each line.
"""
import argparse
import hashlib
import io
import json
from pathlib import Path, PurePosixPath
import re
import tempfile
import urllib.parse
import urllib.request
from xml.etree import ElementTree as ET
import zipfile

from mirror_medieval_priority import materialize, publish, sha, xml, REPO

REGISTRY = Path(__file__).with_name("reichenau_ground_truth.json")
API = "https://zenodo.org/api/records/11046062"
RECORD = "https://zenodo.org/records/11046062"
LICENCE = "CC-BY-SA-4.0"
NS = "http://www.tei-c.org/ns/1.0"
XML_ID = "{http://www.w3.org/XML/1998/namespace}id"
MAX_MEMBER = 64 * 1024 * 1024
MAX_XML_TOTAL = 512 * 1024 * 1024
MAX_ARCHIVE = 2 * 1024**3


def checked_metadata(metadata, registry):
    if (str(metadata.get("id")) != "11046062"
            or metadata.get("doi") != registry["doi"]
            or metadata["metadata"]["license"]["id"].lower() != "cc-by-sa-4.0"
            or registry["licence"] != LICENCE):
        raise ValueError("Zenodo record or licence mismatch")
    files = {f["key"]: f for f in metadata["files"]}
    for spec in registry["archives"]:
        f = files[spec["name"]]
        if f["checksum"] != "md5:" + spec["md5"] or not 0 < f["size"] <= MAX_ARCHIVE:
            raise ValueError("archive identity or size mismatch")
    return files


def zenodo_open(url):
    def allowed(value):
        p = urllib.parse.urlsplit(value)
        return p.scheme == "https" and p.hostname == "zenodo.org" and not p.username and not p.password
    class Redirect(urllib.request.HTTPRedirectHandler):
        def redirect_request(self, req, fp, code, message, headers, newurl):
            if not allowed(newurl):
                raise ValueError("unexpected Zenodo redirect host")
            return super().redirect_request(req, fp, code, message, headers, newurl)
    if not allowed(url):
        raise ValueError("unexpected download host")
    return urllib.request.build_opener(Redirect()).open(
        urllib.request.Request(url, headers={"User-Agent": "CrispFolio historical text mirror/1.0"}), timeout=300)


def download(spec, meta, dest):
    url = RECORD + "/files/" + urllib.parse.quote(spec["name"]) + "?download=1"
    digest = hashlib.md5()
    n = 0
    with zenodo_open(url) as incoming, dest.open("wb") as target:
        while chunk := incoming.read(1024 * 1024):
            n += len(chunk)
            if n > meta["size"]:
                raise ValueError("oversized source archive")
            digest.update(chunk)
            target.write(chunk)
    if n != meta["size"] or digest.hexdigest() != spec["md5"]:
        raise ValueError("archive does not match advertised size/MD5")


def local_name(tag):
    return tag.rsplit("}", 1)[-1]


def page_data(raw):
    root = xml(raw)
    if local_name(root.tag) != "PcGts":
        return None
    pages = [e for e in root if local_name(e.tag) == "Page"]
    if len(pages) != 1:
        raise ValueError("expected one PAGE element")
    page = pages[0]
    image = page.get("imageFilename", "")
    if not image:
        raise ValueError("missing PAGE image identifier")
    # Original XML retains ReadingOrder, polygons, alternative TextEquiv
    # readings and text layout. The derivative retains XML document order
    # (not a scholarly claim about the order of columns or marginalia).
    lines = []
    ids = set()
    for line in page.iter():
        if local_name(line.tag) != "TextLine":
            continue
        ident = line.get("id")
        if not ident or ident in ids:
            raise ValueError("missing or duplicate PAGE TextLine ID")
        ids.add(ident)
        alternatives = []
        for equiv in line:
            if local_name(equiv.tag) == "TextEquiv":
                unicode = next((e for e in equiv if local_name(e.tag) == "Unicode"), None)
                if unicode is not None and unicode.text is not None:
                    index = equiv.get("index")
                    alternatives.append((int(index) if index is not None else 0, unicode.text))
        if alternatives:
            priority = min(a[0] for a in alternatives)
            texts = {value for i, value in alternatives if i == priority}
            if len(texts) != 1:
                raise ValueError("ambiguous primary PAGE reading")
            value = texts.pop()
            if value.strip():
                lines.append({"id": ident, "text": value})
    return image, lines


def archive_texts(container, spec, registry):
    manifest = []
    page_xml = io.BytesIO()
    reading = ET.Element("TEI", {"xmlns": NS, "{http://www.w3.org/XML/1998/namespace}lang": spec["language"]})
    header = ET.SubElement(reading, "teiHeader")
    file_desc = ET.SubElement(header, "fileDesc")
    title_stmt = ET.SubElement(file_desc, "titleStmt")
    ET.SubElement(title_stmt, "title").text = "Reichenau ground truth (" + spec["language"] + ") — training excerpts"
    pub = ET.SubElement(file_desc, "publicationStmt")
    ET.SubElement(ET.SubElement(pub, "availability"), "licence", {"target": registry["rights_uri"]}).text = LICENCE
    source = ET.SubElement(file_desc, "sourceDesc")
    ET.SubElement(source, "bibl").text = registry["credit"]
    body = ET.SubElement(ET.SubElement(reading, "text"), "body")
    ET.SubElement(body, "note").text = ("Partial training-page transcriptions only, not a continuous work. "
                                        "PAGE XML document order; original layouts remain in the text-only archive.")
    names = set()
    total = lines_total = 0
    ignored_xml = []
    with zipfile.ZipFile(container) as upstream, zipfile.ZipFile(page_xml, "w", compression=zipfile.ZIP_DEFLATED) as out:
        for member in sorted(upstream.infolist(), key=lambda m: m.filename):
            if member.is_dir() or not member.filename.lower().endswith(".xml"):
                continue
            path = PurePosixPath(member.filename)
            if (path.is_absolute() or ".." in path.parts or "\\" in member.filename
                    or str(path) != member.filename or member.filename in names or member.file_size > MAX_MEMBER):
                raise ValueError("unsafe or duplicate XML member")
            names.add(member.filename)
            total += member.file_size
            if total > MAX_XML_TOTAL:
                raise ValueError("XML size limit exceeded")
            raw = upstream.read(member)
            data = page_data(raw)
            if data is None:
                ignored_xml.append(member.filename)
                continue
            image, lines = data
            info = zipfile.ZipInfo("page/" + member.filename)
            info.compress_type = zipfile.ZIP_DEFLATED
            out.writestr(info, raw)
            page_key = "p-" + hashlib.sha256(member.filename.encode("utf-8")).hexdigest()
            manifest.append(dict(member=member.filename, bytes=len(raw), sha256=sha(raw),
                                 image_filename=image, page_id=page_key, lines=len(lines)))
            p = ET.SubElement(body, "div", {"type": "page-excerpt", XML_ID: page_key})
            ET.SubElement(p, "pb", {"n": image})
            for line in lines:
                key = "l-" + hashlib.sha256((member.filename + "\x00" + line["id"]).encode()).hexdigest()
                ET.SubElement(p, "l", {XML_ID: key, "n": line["id"]}).text = line["text"]
            lines_total += len(lines)
        if not manifest or not lines_total:
            raise ValueError("no nonempty PAGE transcription")
        index = {"source": registry["record"], "archive": spec["name"], "source_md5": spec["md5"],
                 "licence": LICENCE, "credit": registry["credit"], "image_payloads": 0,
                 "order": "archive-member and PAGE XML document order", "quality": registry["quality"],
                 "pages": manifest, "non_page_xml_not_included": ignored_xml, "lines": lines_total}
        info = zipfile.ZipInfo("manifest.json")
        info.compress_type = zipfile.ZIP_DEFLATED
        out.writestr(info, json.dumps(index, ensure_ascii=False, indent=2).encode())
    tei = ET.tostring(reading, encoding="utf-8", xml_declaration=True)
    return page_xml.getvalue(), tei, index


def rows_for(spec, registry, archive):
    page_zip, tei, index = archive_texts(archive, spec, registry)
    lang = spec["language"]
    meta = dict(author_id="blb-reichenau", author="Reichenau (collection)",
                work="ground-truth-" + lang, source="zenodo-11046062",
                title="Reichenau ground truth (" + lang + "): training excerpts",
                edition="BLB corrected training pages, v1 (2024)", year="2024",
                credit=registry["credit"], source_url=registry["record"],
                rights_uri=registry["rights_uri"], rights_evidence=registry["record"])
    variants = [
        (dict(variant=lang + "-page-xml", format="zip", url=registry["record"]), page_zip),
        (dict(variant=lang + "-tei", format="xml", url=registry["record"]), tei),
    ]
    note = (f"{len(index['pages'])} PAGE excerpts, {index['lines']} nonempty lines; not complete works. "
            "Original PAGE XML only, no images; derived TEI follows PAGE XML document order. "
            "Not an independent test corpus for models trained on these pages.")
    rows = materialize(meta, variants, "ground-truth-excerpts", LICENCE, note)
    for _, v, _ in rows:
        v.update(language=lang, tier="B")
    return rows, index


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--publish", action="store_true", help="publish text-only payloads after validation")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    registry = json.loads(REGISTRY.read_text())
    with zenodo_open(API) as response:
        metadata = checked_metadata(json.load(response), registry)
    args.output.mkdir(parents=True, exist_ok=True)
    rows = []
    with tempfile.TemporaryDirectory() as tmp:
        for spec in registry["archives"]:
            archive = Path(tmp) / spec["name"]
            download(spec, metadata[spec["name"]], archive)
            new, index = rows_for(spec, registry, archive)
            rows.extend(new)
            for _, v, raw in new:
                dest = args.output / v["path"]
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(raw)
            print("Acquired", spec["language"], len(index["pages"]), "pages", index["lines"], "lines", flush=True)
            archive.unlink()
    if args.publish:
        from huggingface_hub.utils import HfHubHTTPError
        for attempt in range(3):
            try:
                revision = publish(rows, REGISTRY)
                break
            except HfHubHTTPError as exc:
                if attempt == 2 or exc.response.status_code not in (409, 412):
                    raise
        for _, v, _ in rows:
            url = f"https://huggingface.co/datasets/{REPO}/resolve/{revision}/{v['path']}"
            with urllib.request.urlopen(url, timeout=300) as f:
                data = f.read()
            if len(data) != v["bytes"] or sha(data) != v["sha256"]:
                raise ValueError("independent immutable read-back mismatch " + v["path"])
        print("Independent verification passed", len(rows), revision, flush=True)


if __name__ == "__main__":
    main()
