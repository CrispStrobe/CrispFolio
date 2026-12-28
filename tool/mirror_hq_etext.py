#!/usr/bin/env python3
"""Verify and publish edited Arabic e-texts; never redistribute raw OCR in this lane."""
import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import time
import unicodedata
import urllib.request
import zipfile
from xml.etree import ElementTree as ET

from html.parser import HTMLParser

REGISTRY = Path(__file__).with_name("hq_etext_works.json")
REPO = "cstr/crispfolio-sources"
TABLES = ("authors", "works", "sources", "variants")
CC = "https://creativecommons.org/licenses/by/4.0/"
DOI = "https://doi.org/10.5878/7rbh-gy93"
PD_PHRASE = "جميع حقوق النشر الخاصة بنص العمل الأصلي خاضعة للملكية العامة."
TEI_NS = "{http://www.tei-c.org/ns/1.0}"
HALLBERG_CREDIT = ("Hindawi Foundation (original work public domain); Andreas Hallberg, "
                   "The Arabic E-Book Corpus, v1 (2024), University of Gothenburg, "
                   f"{DOI}, CC BY 4.0. Plain text as supplied, without edits.")
GALEN_CREDIT = ("Galen, Arabic translation; Peter E. Pormann, Kamran I. Karimullah, Nicola "
                "Carpentieri, Taro Mimura, Emily Selove, Aileen Das, Hammood Obaid "
                "(transcription and correction); Uwe Vagelpohl (XML tagging); University of "
                "Manchester, 2017, Graeco-Arabic Studies, CC BY 4.0.")
HOSTS = {"api.researchdata.se", "open.doris.gu.snd.se", "www.graeco-arabic-studies.org"}


def sha(data):
    return hashlib.sha256(data).hexdigest()


def verify(data, row, label):
    if len(data) != row["bytes"] or sha(data) != row["sha256"]:
        raise ValueError(f"pin mismatch: {label}")


def normalize(s):
    return " ".join("".join(c for c in unicodedata.normalize("NFKC", s)
                           if unicodedata.category(c) not in ("Mn", "Cf") and c != "ـ").split())


def rights(html_bytes):
    class Colophon(HTMLParser):
        def __init__(self):
            super().__init__(convert_charrefs=True)
            self.depth = 0
            self.count = 0
            self.data = []

        def handle_starttag(self, tag, attrs):
            if tag != "div":
                return
            if "copyright" in dict(attrs).get("class", "").split():
                self.count += 1
                if not self.depth:
                    self.depth = 1
                    return
            if self.depth:
                self.depth += 1

        def handle_endtag(self, tag):
            if tag == "div" and self.depth:
                self.depth -= 1

        def handle_data(self, data):
            if self.depth:
                self.data.append(data)

    parser = Colophon()
    parser.feed(html_bytes.decode("utf-8"))
    parser.close()
    if parser.count != 1 or parser.depth:
        raise ValueError("missing or ambiguous publisher colophon")
    text = normalize("".join(parser.data))
    parts = text.split("جميع حقوق النشر الخاصة بنص العمل الأصلي")
    if len(parts) != 2 or not text.endswith(PD_PHRASE):
        raise ValueError("original-work rights not explicitly public domain")
    # We mirror text only, not the cover or HTML styling.
    start = text.rfind("جميع حقوق النشر الخاصة بتصميم")
    if start < 0:
        raise ValueError("missing publisher rights statement")
    return text[start:]


def pointing(s):
    # Marked-word proportion, not a fully-vocalized or correctness score.
    words = marked = 0
    for word in re.findall(r"[\u0621-\u063a\u0641-\u064a\u064b-\u065f\u0670\u0671]+", s):
        if not re.search(r"[\u0621-\u063a\u0641-\u064a\u0671]", word):
            continue
        words += 1
        marked += bool(re.search(r"[\u064b-\u0652\u0670]", word))
    return {"arabic_words": words, "marked_words": marked}


def tei_plain(data):
    root = ET.fromstring(data)
    if root.tag != TEI_NS + "TEI":
        raise ValueError("not a TEI edition")
    licenses = root.findall(".//" + TEI_NS + "publicationStmt/" + TEI_NS + "availability/" + TEI_NS + "licence")
    if len(licenses) != 1 or licenses[0].get("target") != CC:
        raise ValueError("individual TEI edition does not have CC BY 4.0")
    body = root.find("./" + TEI_NS + "text/" + TEI_NS + "body")
    if body is None:
        raise ValueError("missing TEI text body")
    # The pinned edition contains only headings, paragraphs, quotations and page milestones.
    allowed = {"body", "div1", "div2", "head", "p", "quote", "pb"}
    if any(e.tag.removeprefix(TEI_NS) not in allowed for e in body.iter()):
        raise ValueError("new TEI structure needs reviewed reading-text projection")
    paragraphs = [" ".join("".join(e.itertext()).split()) for e in body.iter()
                  if e.tag in {TEI_NS + "p", TEI_NS + "head", TEI_NS + "quote"}]
    return ("\n\n".join(p for p in paragraphs if p) + "\n").encode()


def fetch(pin, cache):
    name = pin["name"]
    if re.fullmatch(r"[a-zA-Z0-9_.-]+", name) is None:
        raise ValueError("unsafe archive name")
    path = cache / name
    if not path.exists():
        from urllib.parse import urlparse
        class Redirect(urllib.request.HTTPRedirectHandler):
            def redirect_request(self, req, fp, code, msg, headers, newurl):
                p = urlparse(newurl)
                if p.scheme != "https" or p.hostname not in HOSTS or p.username or p.password:
                    raise ValueError("unexpected source redirect")
                return super().redirect_request(req, fp, code, msg, headers, newurl)
        p = urlparse(pin["url"])
        if p.scheme != "https" or p.hostname not in HOSTS or p.username or p.password:
            raise ValueError("unexpected source URL")
        opener = urllib.request.build_opener(Redirect())
        tmp = path.with_suffix(path.suffix + ".part")
        for attempt in range(3):
            try:
                with opener.open(pin["url"], timeout=180) as response, tmp.open("wb") as stream:
                    shutil.copyfileobj(response, stream)
                tmp.replace(path)
                break
            except OSError:
                if attempt == 2:
                    raise
                time.sleep(2 ** attempt)
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    if path.stat().st_size != pin["bytes"] or digest.hexdigest() != pin["sha256"]:
        raise ValueError("upstream file changed: " + name)
    return path


def payloads(registry, cache):
    inputs = {n: fetch(p, cache) for n, p in registry["inputs"].items()}
    md = {r["booknr"]: r for r in csv.DictReader(inputs["metadata"].open(encoding="utf-8"), delimiter="\t")}
    with zipfile.ZipFile(inputs["html"]) as html_zip, zipfile.ZipFile(inputs["txt"]) as txt_zip:
        for row in registry["books"]:
            bid = row["booknr"]
            if not re.fullmatch(r"[0-9]{8}", bid) or md[bid] != row["metadata"] or md[bid]["translation"] != "FALSE":
                raise ValueError("book metadata changed")
            source = html_zip.read(f"corpus-html/{bid}.html")
            if sha(source) != row["html_sha256"] or rights(source) != row["rights_evidence"]:
                raise ValueError("rights evidence changed: " + bid)
            data = txt_zip.read(f"corpus-txt/{bid}.txt")
            verify(data, row, bid)
            stats = pointing(data.decode("utf-8"))
            if stats != row["pointing"] or stats["arabic_words"] < 100:
                raise ValueError("text statistics mismatch")
            yield row, data
    if not registry["tei"]:
        return
    data = inputs["galen"].read_bytes()
    plain = tei_plain(data)
    for row in registry["tei"]:
        content = data if row["format"] == "tei" else plain
        verify(content, row, row["path"])
        if row["format"] == "txt" and pointing(content.decode()) != row["pointing"]:
            raise ValueError("TEI reading-text statistics mismatch")
        yield row, content


TRANSLATION_RIGHTS = ("والترجمة العربية لنص هذا الكتاب مرخصة بموجب رخصة المشاع الإبداعي: "
                      "نسب المصنف، الإصدار ٤٫٠.")


def translation_credit(row):
    """Require the actual translation grant, not merely original-work PD."""
    if row["metadata"]["translation"] != "TRUE":
        if row.get("translator") or row.get("reviewer"):
            raise ValueError("unexpected translator for original work")
        return HALLBERG_CREDIT
    if (TRANSLATION_RIGHTS not in row["rights_evidence"] or
            not row["rights_evidence"].endswith(PD_PHRASE) or
            not row.get("translator") or not row.get("reviewer")):
        raise ValueError("translation rights or contributor evidence missing")
    credit = (f"Hindawi Foundation; Arabic translation: {row['translator']}; "
              f"reviewer: {row['reviewer']}; Andreas Hallberg, The Arabic E-Book Corpus, "
              f"v1 (2024), University of Gothenburg, {DOI}, CC BY 4.0. "
              "Plain text as supplied, without edits.")
    if row.get("credit") != credit:
        raise ValueError("translation credit mismatch")
    return credit


def check_translation_title_page(html_bytes, row):
    translation_credit(row)
    if row["metadata"]["translation"] != "TRUE":
        return
    class TitlePage(HTMLParser):
        def __init__(self):
            super().__init__(convert_charrefs=True)
            self.pages = []
            self.current = None
        def handle_starttag(self, tag, attrs):
            if tag == "section" and set(("title", "fp")) <= set(dict(attrs).get("class", "").split()):
                self.current = []
                self.pages.append(self.current)
        def handle_endtag(self, tag):
            if tag == "section":
                self.current = None
        def handle_data(self, data):
            if self.current is not None:
                self.current.append(data)
    parser = TitlePage()
    parser.feed(html_bytes.decode("utf-8"))
    parser.close()
    pages = [normalize(" ".join(x)) for x in parser.pages]
    if not any(normalize("ترجمة " + row["translator"]) in page and
               normalize("مراجعة " + row["reviewer"]) in page for page in pages):
        raise ValueError("translator or reviewer title-page mismatch")


def records(row):
    a, w, s, v = (row[k] for k in ("author", "work", "source", "variant"))
    ident = f"{a}/{w}/{s}/{v}"
    prefix = f"authors/{a}/works/{w}"
    if row["path"] != f"{prefix}/{s}/{v}.{ 'xml' if row['format']=='tei' else 'txt'}":
        raise ValueError("variant path mismatch")
    if any(not re.fullmatch("[a-z0-9][a-z0-9-]*", k) for k in (a, w, s, v)):
        raise ValueError("unsafe catalog ID")
    hindawi = "booknr" in row
    credit = translation_credit(row) if hindawi else GALEN_CREDIT
    quality = "born-digital-edition" if hindawi else "scholarly-edition"
    notes = ("Publisher EPUB converted by the corpus compiler; may include editorial material. "
             "Marked-word fraction is not full-vocalization accuracy." if hindawi else
             "Scholarly corrected and edited TEI; plain text retains headings, paragraphs and quotations, removes page milestones.")
    if row.get("historical_scope"):
        notes += " " + row["historical_scope"]
    src = dict(id=f"{a}/{w}/{s}", author=a, work=w, source=s, title=row["source_title"],
               publisher="Hindawi Foundation" if hindawi else "University of Manchester",
               edition="Arabic E-Book Corpus v1" if hindawi else "Graeco-Arabic Studies (2017)",
               year=row["metadata"]["pubdate"][:4] if hindawi else "2017", licence="CC-BY-4.0",
               credit=credit, url=row["source_url"], notes=notes, quality=quality,
               collection="high-quality-arabic-etext",
               rights={"uri":CC, "evidence":row["rights_evidence"]})
    if hindawi:
        src["original_title"] = row["metadata"]["title"]
        src["original_publication_metadata"] = row["metadata"]["origpubdate.full"]
        if row["metadata"]["translation"] == "TRUE":
            src["translator"] = row["translator"]
            src["reviewer"] = row["reviewer"]
            src["original_language"] = row["metadata"]["origlang"]
            src["original_title"] = row["metadata"]["origtitle"]
            src["translation_status"] = "modern Arabic translation"
    variant = dict(id=ident, author=a, work=w, source=s, variant=v, path=row["path"],
                   language="ar", format=row["format"], licence="CC-BY-4.0", credit=credit,
                   bytes=row["bytes"], sha256=row["sha256"], quality=quality, notes=notes,
                   source_url=row["source_url"])
    if "pointing" in row:
        variant["pointing"] = row["pointing"]
        variant["vocalization"] = "partial-or-unverified"
    return dict(authors=dict(id=a, name=row["author_name"], works_path=f"authors/{a}/works"),
                works=dict(id=f"{a}/{w}", author=a, work=w, title=row["work_title"], directory=prefix),
                sources=src, variants=variant)


def merge_catalog(tables, manifest, rows):
    for row in rows:
        rec = records(row)
        for t, r in rec.items():
            previous = tables[t].get(r["id"])
            if previous is not None and t in ("sources","variants") and previous != r:
                raise ValueError("catalog collision: " + r["id"])
            tables[t].setdefault(r["id"], r)
        key = rec["variants"]["id"]
        nested = dict(id=key, author=tables["authors"][rec["authors"]["id"]],
                      work=tables["works"][rec["works"]["id"]], source=tables["sources"][rec["sources"]["id"]],
                      variant={k:v for k,v in rec["variants"].items() if k not in ("author","work","source")})
        if key in manifest and manifest[key] != nested:
            raise ValueError("manifest collision: " + key)
        manifest[key] = nested
    return tables, manifest


def load_jsonl(data):
    rows = {}
    for line in data.splitlines():
        if line.strip():
            r=json.loads(line)
            if r["id"] in rows:
                raise ValueError("duplicate catalog ID: "+r["id"])
            rows[r["id"]]=r
    return rows


def jsonl(rows):
    return "".join(json.dumps(rows[k], ensure_ascii=False)+"\n" for k in sorted(rows)).encode()


def publish(registry, output, registry_path=REGISTRY):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    token = os.environ.get("HF_TOKEN")
    if not token:
        raise RuntimeError("HF_TOKEN not configured")
    api = HfApi(token=token)
    rows = registry["books"] + registry["tei"]
    audit = registry_path.read_bytes()
    audit_path = "audit/hq_arabic_etext_" + sha(audit) + ".json"

    def remote(path, rev):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=rev, token=token)).read_bytes()

    for attempt in range(3):
        rev = api.repo_info(REPO, repo_type="dataset", revision="main").sha
        files = set(api.list_repo_files(REPO, repo_type="dataset", revision=rev))
        tables = {t: load_jsonl(remote(f"catalog/{t}.jsonl", rev)) for t in TABLES}
        manifest = load_jsonl(remote("manifest.jsonl", rev))
        merge_catalog(tables, manifest, rows)
        catalogs = {f"catalog/{t}.jsonl": tables[t] for t in TABLES}
        catalogs["manifest.jsonl"] = manifest
        operations = []

        def add(path, data, mutable=False):
            if path in files:
                if remote(path, rev) == data:
                    return
                if not mutable:
                    raise ValueError("refusing to overwrite: " + path)
            operations.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))

        for row in rows:
            add(row["path"], (output / row["path"]).read_bytes())
        add(audit_path, audit)
        for path, table in catalogs.items():
            add(path, jsonl(table), mutable=True)
        try:
            if operations:
                rev = api.create_commit(repo_id=REPO, operations=operations, repo_type="dataset",
                                        revision="main", parent_commit=rev,
                                        commit_message="HQ Arabic: verified Hindawi e-books and Galen TEI").oid
            break
        except HfHubHTTPError as err:
            if attempt == 2 or err.response.status_code not in (409, 412):
                raise
            time.sleep(2 ** attempt)
    for row in rows:
        verify(remote(row["path"], rev), row, row["path"])
    for path, table in catalogs.items():
        if load_jsonl(remote(path, rev)) != table:
            raise ValueError("remote catalog mismatch")
    if remote(audit_path, rev) != audit:
        raise ValueError("remote audit mismatch")
    print("Verified HF revision:", rev, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--publish", action="store_true")
    parser.add_argument("--registry", type=Path, default=REGISTRY)
    args = parser.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    registry = json.loads(args.registry.read_text())
    seen = set()
    for row, data in payloads(registry, args.cache):
        records(row)
        path = row["path"]
        if path in seen:
            raise ValueError("duplicate payload path")
        seen.add(path)
        dest = args.output / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(data)
        print("Verified", path, len(data), flush=True)
    if args.publish:
        publish(registry, args.output, args.registry)


if __name__ == "__main__":
    main()
