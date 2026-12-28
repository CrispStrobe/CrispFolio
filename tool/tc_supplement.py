"""Reproduce the reviewed Judaica supplement from live, named editions.

Run with --output DIR. Only --publish writes to HF. No merged exports,
credentials for source fetches, OCR, or unreviewed alternate editions.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from html import escape
import json
from pathlib import Path
import re

import judaica_wikisource as wiki
import mirror_judaica_witnesses as witnesses
import otzar_publish as otz
from otzar_acquire import canonical, dump, get, sha, verified_sefaria
from mirror_hq_etext import verify, load_jsonl, TABLES

REGISTRY = Path(__file__).with_name("tc_supplement.json")
ROOT = (1755708, 3086108, "ילקוט ראובני")
PAGE = (1755711, 3086109, "ילקוט ראובני/ויקרא")


def yalkut_text(source):
    """Use only the markup reviewed in this revision. Preserve its spellings."""
    lines = source.strip().splitlines()
    if (len(lines) != 7 or lines[:2] != ["{{לא נשלם}}", "==פסוק א׳=="]
            or lines[2] != "{{Dropinitial-Rtl|ויקרא}}אל משה וידבר ה׳ אליו מאהל מועד לאמר."
            or not lines[3].startswith("'''ויקרא אל משה.'''")
            or not all(s.endswith("׃<br>") for s in lines[3:])):
        raise ValueError("unreviewed Yalkut Reuveni page layout")
    marker = re.compile(r"\{\{הערה\|([^{}]+)\}\}")
    note, = marker.findall(lines[3])
    note = note.replace("[[מדרש לקח טוב]]", "מדרש לקח טוב")
    if any(c in note for c in "{}[]<>"):
        raise ValueError("unexpected note markup")
    parts = []
    for line in lines[3:]:
        line = re.sub(r"^\{\{Dropinitial-Rtl\|([א-ת]+)\}\}", r"\1 ", line[:-4])
        line = marker.sub("@NOTE@", line).replace("'''", "")
        if any(c in line for c in "{}[]<>"):
            raise ValueError("unexpected Yalkut markup")
        parts.append(escape(line, quote=False))
    if "".join(parts).count("@NOTE@") != 1:
        raise ValueError("ambiguous editorial note")
    footnote = ('<sup class="footnote-marker">1</sup><i class="footnote">'
                + escape("הערת ויקיטקסט: " + note, quote=False) + "</i>")
    parts[0] = "ויקרא אל משה וידבר ה׳ אליו מאהל מועד לאמר.<br>" + parts[0].replace("@NOTE@", footnote)
    return {"Leviticus": [[parts]]}


def yalkut(output):
    wiki.rights()
    index, page = [wiki.source_attachment(output, revision, title,
                                         wiki.root_revision(pageid, revision, title))
                   for pageid, revision, title in (ROOT, PAGE)]
    if "[[/ויקרא/]]" not in (output / index["path"]).read_text():
        raise ValueError("unexpected index")
    text = yalkut_text((output / page["path"]).read_text())
    title = "Yalkut Reuveni"
    version = "Hebrew Wikisource, Leviticus 1:1 (fragment)"
    scope = ("Four extracts on Leviticus 1:1 only. The opening lemma and the Wikisource "
             "editorial footnote are retained. The index and page explicitly mark this "
             "transcription incomplete. No printed edition or independent collation established.")
    payload = dump(dict(title=title, heTitle=ROOT[2], language="he", versionTitle=version,
                        licence=wiki.LICENCE, source_pages=[page], index_pages=[index],
                        source_scope=scope, text=text))
    author = "abraham-reuben-ha-kohen-sofer"
    name = "Abraham Reuben ha-Kohen Sofer"
    work = "yalkut-reuveni"
    source = "wikisource-he-" + sha(str(PAGE[1]).encode())[:12]
    path = f"authors/{author}/works/{work}/{source}/he-json.json"
    dest = output / path
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(payload)
    credit = (f"{name}, {title}. Hebrew Wikisource contributors, {page['permalink']} "
              f"{page['history']} {wiki.LICENCE} {wiki.LICENSE_URL} "
              "Extracted text, expanded drop capitals, labeled editorial note, omitted navigation.")
    row = dict(id="wiki-he-" + work, kind="wikisource-he", author=author, author_name=name,
               title=title, display_title=title+" — Leviticus 1:1 (fragment)", heTitle=ROOT[2],
               work=work, version=version, source_id=source, variant="he-json", language="he",
               source_url=page["permalink"], source_pages=[page], index_pages=[index],
               path=path, sha256=sha(payload), bytes=len(payload), tier="B", licence=wiki.LICENCE,
               credit=credit, source_licence_url=wiki.LICENSE_URL, scope=scope, categories=["Kabbalah"],
               nonempty_segments=4, empty_segments=0, pointing=wiki.pointing(
                   {"text": {str(i): s for i, s in enumerate(text["Leviticus"][0][0])}}))
    attachments = [dict(path=p["path"], sha256=p["sha256"], bytes=p["bytes"], licence=wiki.LICENCE,
                        source_url=p["permalink"], credit="Hebrew Wikisource contributors, "
                        +p["permalink"]+" "+p["history"]+" "+wiki.LICENSE_URL) for p in (index, page)]
    return row, attachments


def check_export(row, raw, versions, index):
    otz.validate(row)
    if row["provider"] != "sefaria" or row["kind"] != "sefaria-exact":
        raise ValueError("unexpected edition type")
    verify(raw, row, row["path"])
    doc = json.loads(raw)
    if (index.get("title") != row["title"] or index.get("authors") != row["source_author_topics"]
            or index.get("categories") != row["categories"] or doc.get("categories") != row["categories"]
            or doc.get("actualLanguage") != row["language"] or doc["heTitle"] != row["heTitle"]
            or doc.get("versionSource") != row["version_source"]
            or doc.get("versionNotes", "") != row.get("export_notes", row["version_notes"])):
        raise ValueError("edition identity changed: "+row["id"])
    if any(row[k] != v for k, v in verified_sefaria(row, raw, versions).items()):
        raise ValueError("edition counts changed: "+row["id"])


def download(registry, output):
    w, attachments = yalkut(output)
    if [w] != [r for r in registry["works"] if r["kind"] == "wikisource-he"] or attachments != registry["attachments"]:
        raise ValueError("Wikisource evidence changed")
    groups = {}
    for r in registry["works"]:
        if r != w:
            groups.setdefault((r["api"], r["author_evidence"]), []).append(r)

    def fetch(item):
        (versions_url, index_url), rows = item
        versions = json.loads(get(versions_url, "www.sefaria.org"))
        index = json.loads(get(index_url, "www.sefaria.org"))
        for row in rows:
            raw = get(row["source_url"], "storage.googleapis.com")
            check_export(row, raw, versions, index)
            target = output / row["path"]
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(raw)

    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(fetch, groups.items()))


def records(row):
    if row["kind"] == "wikisource-he":
        return witnesses.records(row)
    if row["kind"] != "sefaria-exact" or row["provider"] != "sefaria":
        raise ValueError("unexpected provider")
    result = otz.records(row)
    result["sources"]["collection"] = "independent-judaica-witnesses"
    result["sources"]["rights"].update(label=row["source_license"], version_source=row["version_source"])
    return result


def merge(tables, manifest, rows):
    """Use the same canonical export path across Sefaria and archive mirrors."""
    paths = {canonical(v.get("source_url")): key for key, v in tables["variants"].items()}
    for row in rows:
        path = canonical(row["source_url"])
        if path:
            key = "/".join(row[k] for k in ("author", "work", "source_id", "variant"))
            if paths.setdefault(path, key) != key:
                raise ValueError("same export already registered under another ID")
    witnesses.merge(tables, manifest, rows, record_builder=records)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    opt = parser.add_mutually_exclusive_group()
    opt.add_argument("--publish", action="store_true")
    opt.add_argument("--parent-dir", type=Path)
    args = parser.parse_args()
    registry = json.loads(REGISTRY.read_bytes())
    download(registry, args.output)
    rows = registry["works"]
    print("Verified", len(rows), "editions and", len(registry["attachments"]), "attachments")
    if args.parent_dir:
        merge({t: load_jsonl((args.parent_dir / f"catalog/{t}.jsonl").read_bytes()) for t in TABLES},
              load_jsonl((args.parent_dir / "manifest.jsonl").read_bytes()), rows)
    if args.publish:
        rev = witnesses.publish(registry, args.output, registry_path=REGISTRY, merge_rows=merge)
        (args.output / "receipt.json").write_bytes(dump(dict(
            revision=rev, registry_sha256=sha(REGISTRY.read_bytes()),
            verified_files=len(rows)+len(registry["attachments"])+len(TABLES)+2)))


if __name__ == "__main__":
    main()
