#!/usr/bin/env python3
"""Mirror the scholarly Arabic and Latin Corpus v0.4.0 as optional Tier B TEI."""
import argparse
from collections import Counter
import hashlib
import io
import json
import os
from pathlib import Path
import re
import time
import xml.etree.ElementTree as ET
import zipfile

from mirror_medieval_texts import REPO, TABLES, fetch, jsonl, load_jsonl
from mirror_hq_etext import pointing

DOI = "https://doi.org/10.5281/zenodo.21065898"
URL = "https://zenodo.org/records/21065898/files/alcorpus_0.4.0.zip?download=1"
DIGEST = "6600b39f7264ed136659e36bccef6ffa88faef49177baaa02a17f5bf74df70f1"
SIZE = 22367133
VERSION = "0.4.0"
PREFIX = "alcorpus_0.4.0/"
LICENSE = "CC-BY-SA-4.0"
RIGHTS = "https://creativecommons.org/licenses/by-sa/4.0/"
PUBLISHER = "Institute of Philosophy, University of Würzburg"
CREDIT = ("Arabic and Latin Corpus v0.4.0, edited by Dag Nikolaus Hasse "
          "with Jon Bornholdt, Andreas Büttner and Irina Galynina; "
          + PUBLISHER + "; " + DOI)
NS = {"t": "http://www.tei-c.org/ns/1.0"}
XML_LANG = "{http://www.w3.org/XML/1998/namespace}lang"
QUALITY = "scholarly-tei"


def sha(data):
    return hashlib.sha256(data).hexdigest()


def slug(s):
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def txt(el):
    return " ".join("".join(el.itertext()).split()) if el is not None else ""


def reading_text(el):
    # Approximate body-text coverage only: do not count editorial notes twice
    # or alternative forms in <choice>; keep source (sic/orig/abbr) if present.
    if el.tag.rsplit("}", 1)[-1] in {"note", "figure", "fw"}:
        return ""
    if el.tag.rsplit("}", 1)[-1] == "choice":
        chosen = next((c for c in el if c.tag.rsplit("}", 1)[-1] in
                       {"sic", "orig", "abbr"}), next(iter(el), None))
        return reading_text(chosen) if chosen is not None else ""
    return (el.text or "") + "".join(reading_text(c) + (c.tail or "") for c in el)


def metadata(name, raw):
    match = re.fullmatch(r"([A-Za-z0-9_-]+)_(ar|la)\.xml", name)
    if not match or b"<!DOCTYPE" in raw.upper() or b"<!ENTITY" in raw.upper():
        raise ValueError("unexpected filename or XML declarations: " + name)
    stem, language = match.groups()
    root = ET.fromstring(raw)
    if root.tag != "{" + NS["t"] + "}TEI":
        raise ValueError("not a TEI edition: " + name)
    desc = root.find("./t:teiHeader/t:fileDesc", NS)
    if desc is None or txt(desc.find("t:editionStmt/t:edition", NS)) != VERSION:
        raise ValueError("edition changed: " + name)
    pub = desc.find("t:publicationStmt", NS)
    licenses = pub.findall("t:availability/t:licence", NS)
    if (len(licenses) != 1 or licenses[0].get("target") != RIGHTS
            or pub.find("t:availability", NS).get("status") != "free"
            or txt(pub.find("t:publisher", NS)) != PUBLISHER):
        raise ValueError("rights or publisher changed: " + name)
    title_stmt = desc.find("t:titleStmt", NS)
    author = title_stmt.find("t:author", NS)
    author_name = txt(author.find("t:name", NS))
    title = txt(title_stmt.find("t:title[@type='short']", NS))
    body = root.find("./t:text/t:body", NS)
    bibliography = [txt(b) for b in desc.findall("t:sourceDesc/t:bibl", NS)]
    if not author_name or not title or body is None or not bibliography or not txt(body):
        raise ValueError("missing edition identity or body: " + name)
    contributors = [{"role": txt(r.find("t:resp", NS)),
                     "names": [txt(n) for n in r.findall("t:name", NS)]}
                    for r in title_stmt.findall("t:respStmt", NS)]
    titles = [{"language": t.get(XML_LANG), "title": txt(t)}
              for t in title_stmt.findall("t:title", NS)]
    # Keep ambiguous/pseudonymous authors separate, even when filename prefixes
    # coincide. Pair editions only where author and the upstream stem coincide.
    aid = "alcorpus-" + slug(stem.split("_")[0]) + "-" + sha(author_name.encode())[:10]
    wid = "alcorpus-" + slug(stem)
    return dict(name=name, author=author_name, author_id=aid, work_id=wid,
                author_ref=(author.get("ref") or "").strip(), title=title,
                titles=titles, language=language, bibliography=bibliography,
                contributors=contributors, bytes=len(raw), sha256=sha(raw),
                coverage=pointing(reading_text(body)) if language == "ar" else None)


def records(editions):
    canonical = {}
    for m in editions:
        canonical.setdefault((m["author_id"], m["work_id"]), m["title"])
    result = []
    for m in editions:
        a, w, lang = m["author_id"], m["work_id"], m["language"]
        s = "alcorpus-v040-" + lang
        vid = lang + "-tei"
        wid, sid = f"{a}/{w}", f"{a}/{w}/{s}"
        path = f"authors/{a}/works/{w}/{s}/{vid}.xml"
        credit = CREDIT + "; " + "; ".join(m["bibliography"])
        credit += "".join("; " + c["role"] + ": " + ", ".join(c["names"])
                          for c in m["contributors"])
        author = dict(id=a, name=m["author"], works_path=f"authors/{a}/works")
        work = dict(id=wid, author=a, work=w, title=canonical[(a, w)],
                    directory=f"authors/{a}/works/{w}")
        source = dict(id=sid, author=a, work=w, source=s, title=m["title"],
                      publisher=PUBLISHER, licence=LICENSE, credit=credit, url=DOI,
                      collection="arabic-latin-corpus", quality=QUALITY, tier="B",
                      rights=dict(uri=RIGHTS, evidence=DOI), edition_version=VERSION,
                      bibliography=m["bibliography"], contributors=m["contributors"],
                      upstream_filename=m["name"], alternate_titles=m["titles"],
                      author_ref=m["author_ref"])
        variant = dict(id=f"{sid}/{vid}", author=a, work=w, source=s, variant=vid,
                       path=path, language=lang, format="xml", licence=LICENSE,
                       credit=credit, bytes=m["bytes"], sha256=m["sha256"],
                       quality=QUALITY, tier="B", source_url=DOI,
                       notes="Unmodified TEI; supplied marks only; not a fully vocalized edition.")
        if m["coverage"] is not None:
            variant["coverage"] = m["coverage"]
        result.append(dict(authors=author, works=work, sources=source, variants=variant))
    if len({r["variants"]["id"] for r in result}) != len(result):
        raise ValueError("duplicate edition identity")
    return result


def acquire(archive, output):
    if len(archive) != SIZE or sha(archive) != DIGEST:
        raise ValueError("archive checksum or size changed")
    payloads, editions = {}, []
    with zipfile.ZipFile(io.BytesIO(archive)) as z:
        names = z.namelist()
        if len(set(names)) != len(names):
            raise ValueError("duplicate archive member")
        for path in sorted(names):
            if path in {PREFIX, PREFIX + "alc-tei.xsd"}:
                continue
            if not path.startswith(PREFIX) or "/" in path[len(PREFIX):]:
                raise ValueError("unexpected archive path: " + path)
            info = z.getinfo(path)
            if info.file_size > 16_000_000:
                raise ValueError("oversized edition: " + path)
            raw = z.read(info)
            meta = metadata(path[len(PREFIX):], raw)
            editions.append(meta)
            payloads[meta["name"]] = raw
    if Counter(m["language"] for m in editions) != {"ar": 53, "la": 156}:
        raise ValueError("archive edition inventory changed")
    rows = records(editions)
    for m, r in zip(editions, rows):
        path = output / r["variants"]["path"]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(payloads[m["name"]])
    audit = dict(archive_url=URL, archive_sha256=DIGEST, archive_bytes=SIZE, doi=DOI,
                 licence=LICENSE, tier="B", version=VERSION, records=rows)
    raw = (json.dumps(audit, ensure_ascii=False, indent=2) + "\n").encode()
    path = output / "audit" / audit_name(raw)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(raw)
    return rows, raw


def audit_name(data):
    return "alcorpus-v040-" + sha(data) + ".json"


def merge(tables, manifest, rows):
    for record in rows:
        for k in TABLES:
            row = record[k]
            if tables[k].setdefault(row["id"], row) != row:
                raise ValueError("catalog collision: " + row["id"])
        v = record["variants"]
        nested = dict(id=v["id"], author=record["authors"], work=record["works"],
                      source=record["sources"],
                      variant={k: x for k, x in v.items() if k not in ("author", "work", "source")})
        if manifest.setdefault(v["id"], nested) != nested:
            raise ValueError("manifest collision: " + v["id"])



def restore(output, tables):
    """Retain a locally staged, verified Tier B release during catalog rebuilds."""
    paths = sorted((output / "audit").glob("alcorpus-v040-*.json"))
    if not paths:
        return 0
    if len(paths) != 1:
        raise ValueError("ambiguous ALCorpus audit")
    raw = paths[0].read_bytes()
    audit = json.loads(raw)
    if (paths[0].name != audit_name(raw) or audit["archive_sha256"] != DIGEST
            or audit["archive_bytes"] != SIZE or audit["archive_url"] != URL
            or audit["doi"] != DOI or audit["licence"] != LICENSE
            or audit["tier"] != "B" or audit["version"] != VERSION):
        raise ValueError("invalid ALCorpus audit")
    editions = []
    for row in audit["records"]:
        v = row["variants"]
        parts = [v[k] for k in ("author", "work", "source", "variant")]
        if not all(re.fullmatch(r"[a-z0-9][a-z0-9-]*", p) for p in parts):
            raise ValueError("invalid ALCorpus path component")
        a, w, s, vid = parts
        expected = f"authors/{a}/works/{w}/{s}/{vid}.xml"
        if v["path"] != expected:
            raise ValueError("invalid ALCorpus path")
        data = (output / expected).read_bytes()
        if sha(data) != v["sha256"] or len(data) != v["bytes"]:
            raise ValueError("ALCorpus staged payload mismatch")
        editions.append(metadata(row["sources"]["upstream_filename"], data))
    if Counter(m["language"] for m in editions) != {"ar": 53, "la": 156}:
        raise ValueError("incomplete ALCorpus audit")
    if records(editions) != audit["records"]:
        raise ValueError("ALCorpus staged metadata mismatch")
    from alcorpus_index import verify_reader
    verify_reader(raw)
    merge(tables, {}, audit["records"])
    return len(editions)


def publish(output, rows, audit):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    api = HfApi(token=os.environ["HF_TOKEN"])
    def remote(path, revision):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision,
                                    token=api.token)).read_bytes()
    # If another publisher changes main during the commit, rebuild against its
    # latest catalog. Never replace a payload and never retry unrelated errors.
    for attempt in range(3):
        rev = api.repo_info(REPO, repo_type="dataset", revision="main").sha
        existing = set(api.list_repo_files(REPO, repo_type="dataset", revision=rev))
        tables = {t: load_jsonl(remote(f"catalog/{t}.jsonl", rev)) for t in TABLES}
        manifest = load_jsonl(remote("manifest.jsonl", rev))
        merge(tables, manifest, rows)
        changed = {f"catalog/{t}.jsonl": jsonl(tables[t]) for t in TABLES}
        changed["manifest.jsonl"] = jsonl(manifest)
        changed["audit/" + audit_name(audit)] = audit
        card = remote("README.md", rev)
        marker = b"<!-- ALCORPUS-V040 -->"
        if marker not in card:
            changed["README.md"] = card.rstrip() + b"\n\n" + marker + (
                "\n## Arabic and Latin Corpus v0.4.0 (optional Tier B)\n\n"
                "53 Arabic and 156 Latin scholarly TEI editions, original XML bytes; "
                "CC BY-SA 4.0, not included in store-safe Tier A. "
                "Source: " + DOI + ". Edition-specific bibliography and contributor "
                "credits are in the TEI and manifest. Vocalization is partial.\n"
            ).encode()
        operations = []
        checksums = {}
        for record in rows:
            v = record["variants"]
            path = v["path"]
            data = (output / path).read_bytes()
            if len(data) != v["bytes"] or sha(data) != v["sha256"]:
                raise ValueError("local payload mismatch: " + path)
            checksums[path] = v["sha256"]
            if path in existing:
                if sha(remote(path, rev)) != v["sha256"]:
                    raise ValueError("refusing existing payload overwrite: " + path)
            else:
                operations.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=str(output / path)))
        for path, data in changed.items():
            checksums[path] = sha(data)
            if path in existing:
                if remote(path, rev) == data:
                    continue
                if path.startswith("audit/"):
                    raise ValueError("audit collision: " + path)
            operations.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))
        try:
            if operations:
                rev = api.create_commit(repo_id=REPO, repo_type="dataset", revision="main",
                                        parent_commit=rev, operations=operations,
                                        commit_message="Add scholarly Arabic and Latin Corpus v0.4.0 (Tier B)").oid
            break
        except HfHubHTTPError as e:
            if (attempt == 2 or e.response is None or e.response.status_code not in (409, 412)
                    or api.repo_info(REPO, repo_type="dataset", revision="main").sha == rev):
                raise
            time.sleep(5)
    for path, expected in checksums.items():
        if sha(remote(path, rev)) != expected:
            raise ValueError("HF readback mismatch: " + path)
    print("Verified HF revision:", rev, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--archive", type=Path)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    archive = args.archive.read_bytes() if args.archive else fetch(URL, "zenodo.org")
    rows, audit = acquire(archive, args.output)
    coverage = [r["variants"]["coverage"] for r in rows if r["variants"]["language"] == "ar"]
    print("Verified", len(rows), "editions;",
          sum(c["arabic_words"] for c in coverage), "Arabic word estimates;",
          sum(c["marked_words"] for c in coverage), "marked words", flush=True)
    if args.publish:
        publish(args.output, rows, audit)


if __name__ == "__main__":
    main()
