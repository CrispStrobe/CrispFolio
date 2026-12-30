#!/usr/bin/env python3
"""Mirror pinned historical English Indic/Buddhist editions; no SuttaCentral."""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import re
import urllib.request

from mirror_dcgas_arabic import merge
from mirror_hq_etext import REPO, TABLES, load_jsonl, jsonl
import os
import time

REGISTRY = Path(__file__).with_name("indic_pg_b01.json")
PREFIX = "indic-pg-b01"
BATCHES = {"b01": (REGISTRY, PREFIX), "b02": (REGISTRY.with_name("indic_pg_b02.json"), "indic-pg-b02"), "b03": (REGISTRY.with_name("indic_pg_b03.json"), "indic-pg-b03"), "b04": (REGISTRY.with_name("indic_pg_b04.json"), "indic-pg-b04"), "b05": (REGISTRY.with_name("indic_pg_b05.json"), "indic-pg-b05")}

def git_blob(data):
    return hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()

def sha(data):
    return hashlib.sha256(data).hexdigest()

def get_source(row):
    # The public GitHub blob endpoint addresses the reviewed original by content hash.
    url = f"https://api.github.com/repos/{row['source_repository']}/git/blobs/{row['source_git_blob']}"
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json", "User-Agent": "CrispFolio historical text importer"})
    with urllib.request.urlopen(req, timeout=90) as response:
        blob = json.load(response)
    if blob.get("encoding") != "base64" or blob.get("sha") != row["source_git_blob"]:
        raise ValueError("Unexpected upstream blob representation")
    raw = base64.b64decode(blob["content"])
    if len(raw) != row["source_bytes"] or git_blob(raw) != row["source_git_blob"]:
        raise ValueError("Original source mismatch: " + row["id"])
    return raw

def clean(raw, row):
    lines = raw.decode(row.get("source_encoding", "utf-8")).replace("\r\n", "\n").split("\n")
    start = next(i for i, line in enumerate(lines) if re.match(r"^\s*\*{3}\s*START OF (THE|THIS) PROJECT GUTENBERG", line, re.I))
    # Some Gutenberg start markers wrap across two lines.
    if not re.search(r"\*{3}\s*$", lines[start]):
        start += 1
        if not re.search(r"\*{3}\s*$", lines[start]):
            raise ValueError("Unexpected wrapped start marker")
    end = next(i for i, line in enumerate(lines) if i > start and re.match(r"^\s*(\*{3}\s*END OF (THE|THIS) PROJECT GUTENBERG|End of the Project Gutenberg EBook)", line, re.I))
    if "source_encoding" in row:
        end = next((i for i in range(start+1, end) if re.match(r"^\s*End of Project Gutenberg\x27s ", lines[i], re.I)), end)
    data = ("\n".join(lines[start+1:end]).strip() + "\n").encode("utf-8")
    if len(data) != row["bytes"] or git_blob(data) != row["git_blob_sha1"]:
        raise ValueError("Cleaned text mismatch: " + row["id"])
    return data

def record(row, data, prefix=PREFIX):
    match = re.fullmatch(r"authors/([a-z0-9-]+)/works/([a-z0-9-]+)/(project-gutenberg-[0-9]+)/en-txt\.txt", row["path"])
    if not match or match[3] != "project-gutenberg-" + row["id"]:
        raise ValueError("Invalid source identity")
    a,w,s = match.groups()
    sid = f"{a}/{w}/{s}"
    credit = row["translator"] + "; Project Gutenberg ebook " + row["id"] + "; " + row["source_url"]
    shared = dict(licence="LicenseRef-Public-Domain", tier="A", credit=credit, notes=row["scope"], quality="historical-etext")
    author_names = {"anonymous":"Anonymous", "vyasa":"Vyāsa", "valmiki":"Vālmīki", "various":"Various authors", "epiphanius-wilson":"Epiphanius Wilson (editor)", "shankara":"Śaṅkara", "kalidasa":"Kālidāsa", "shudraka":"Śūdraka (attributed)", "henry-steel-olcott":"Henry Steel Olcott", "edwin-arnold":"Edwin Arnold", "paul-carus":"Paul Carus", "georg-buhler":"Georg Bühler", "ramanuja":"Rāmānuja", "surendranath-dasgupta":"Surendranath Dasgupta", "charles-eliot":"Charles Eliot", "shinran":"Shinran", "kabir":"Kabir", "monier-monier-williams":"Monier Monier-Williams", "vivekananda":"Swami Vivekananda", "donald-a-mackenzie":"Donald A. Mackenzie", "rabindranath-tagore":"Rabindranath Tagore", "max-muller":"F. Max Müller", "lafcadio-hearn":"Lafcadio Hearn", "somadeva":"Somadeva", "arthur-a-macdonell":"Arthur Anthony Macdonell", "john-campbell-oman":"John Campbell Oman"}
    work_names = {"dhammapada":"Dhammapada", "bhagavadgita":"Bhagavad Gītā", "jataka":"Jātaka Tales", "ramayana":"Rāmāyaṇa", "mahabharata":"Mahābhārata", "sacred-books-of-the-east-anthology":"Sacred Books of the East (anthology)", "hindu-literature":"Hindu Literature", "harivamsha":"Harivaṃśa", "vishnupurana":"Viṣṇu Purāṇa", "brahmasutrabhasya":"Brahmasūtrabhāṣya", "shakuntala":"Abhijñānaśākuntala", "mrcchakatika":"Mṛcchakaṭika", "kumarasambhava":"Kumārasambhava", "translations-shakuntala-other-works":"Translations of Shakuntala and Other Works", "buddhist-catechism":"The Buddhist Catechism", "light-of-asia":"The Light of Asia", "gospel-of-buddha":"The Gospel of Buddha", "on-the-indian-sect-of-the-jainas":"On the Indian Sect of the Jainas", "sribhashya":"Śrībhāṣya", "history-of-indian-philosophy":"A History of Indian Philosophy", "hinduism-and-buddhism":"Hinduism and Buddhism, An Historical Sketch", "buddhist-psalms":"Buddhist Psalms", "indian-poetry":"Indian Poetry", "songs-of-kabir":"Songs of Kabir", "buddhism-comparative-study":"Buddhism, in Its Connexion with Brahmanism and Hinduism, and in Its Contrast with Christianity", "yogavasistha":"Yoga Vāsiṣṭha", "yoga-as-philosophy-and-religion":"Yoga as Philosophy and Religion", "jnana-yoga":"Jñāna Yoga", "life-of-buddha-and-its-lessons":"The Life of Buddha and Its Lessons", "indian-myth-and-legend":"Indian Myth and Legend", "gitanjali-sangesopfer":"Gitanjali (Sangesopfer)", "sadhana":"Sadhana: The Realisation of Life", "india-what-can-it-teach-us":"India: What Can It Teach Us?", "gleanings-in-buddha-fields":"Gleanings in Buddha-Fields", "kathasaritsagara":"Kathāsaritsāgara", "history-of-sanskrit-literature":"A History of Sanskrit Literature", "great-indian-epics":"The Great Indian Epics"}
    return dict(
      authors=dict(id=a, name=author_names[a], works_path=f"authors/{a}/works"),
      works=dict(id=f"{a}/{w}", author=a, work=w, title=work_names[w], directory=f"authors/{a}/works/{w}"),
      sources=dict(id=sid, author=a, work=w, source=s, title=row["title"], publisher="Project Gutenberg", url=row["source_url"], collection=prefix, rights=dict(uri=row["source_url"], evidence=row["rights"]), **shared),
      variants=dict(id=sid+"/en-txt", author=a, work=w, source=s, variant="en-txt", path=row["path"], language="en", script="Latn", format="txt", bytes=len(data), sha256=sha(data), source_url=row["source_url"], **shared))

def acquire(output, registry_path=REGISTRY, prefix=PREFIX):
    registry = json.loads(registry_path.read_bytes())
    rows = []
    for row in registry["entries"]:
        data = clean(get_source(row), row)
        rec = record(row, data, prefix)
        dest = output / row["path"]
        dest.parent.mkdir(parents=True, exist_ok=True)
        if dest.exists() and dest.read_bytes() != data:
            raise ValueError("Refusing to overwrite local text")
        dest.write_bytes(data)
        rows.append(rec)
    return rows

def restore_batch(output, tables, registry_path, prefix):
    audit = registry_path.read_bytes()
    registry = json.loads(audit)
    paths = [output / row["path"] for row in registry["entries"]]
    audits = list((output / "audit").glob(prefix + "-*.json"))
    if not audits and not any(p.exists() for p in paths):
        previous = output / "catalog" / "variants.jsonl"
        expected = {row["path"] for row in registry["entries"]}
        if previous.is_file() and any(json.loads(line).get("path") in expected for line in previous.read_text(encoding="utf-8").splitlines() if line.strip()):
            raise ValueError("Previously indexed Indic PG payloads are missing")
        return 0
    if len(audits) != 1 or audits[0].name != prefix + "-" + sha(audit) + ".json" or audits[0].read_bytes() != audit:
        raise ValueError("Missing or changed Indic PG audit")
    rows = []
    for row, path in zip(registry["entries"], paths):
        data = path.read_bytes()
        if len(data) != row["bytes"] or git_blob(data) != row["git_blob_sha1"]:
            raise ValueError("Corrupt staged etext: " + str(path))
        rows.append(record(row, data, prefix))
    merge(tables, {}, rows)
    return len(rows)

def restore(output, tables):
    return sum(restore_batch(output, tables, registry_path, prefix) for registry_path, prefix in BATCHES.values())

def publish_rows(output, rows, audit, prefix=PREFIX):
    """Atomic merge, including an exact-match correction of the first batch's licence spelling."""
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    api = HfApi(token=os.environ["HF_TOKEN"])
    def remote(path, revision):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision, token=api.token)).read_bytes()
    for attempt in range(8):
        rev = api.repo_info(REPO, repo_type="dataset", revision="main").sha
        existing = set(api.list_repo_files(REPO, repo_type="dataset", revision=rev))
        tables = {t: load_jsonl(remote("catalog/"+t+".jsonl", rev)) for t in TABLES}
        manifest = load_jsonl(remote("manifest.jsonl", rev))
        for rec in rows:
            # Only correct the exact legacy metadata emitted by this importer.
            old = {k: dict(rec[k]) for k in TABLES}
            for k in ("sources", "variants"):
                old[k].update(licence="Public Domain", tier="B")
                if tables[k].get(old[k]["id"]) == old[k]:
                    tables[k][old[k]["id"]] = rec[k]
            v = old["variants"]
            old_nested = dict(id=v["id"], author=tables["authors"].get(old["authors"]["id"]), work=tables["works"].get(old["works"]["id"]), source=old["sources"], variant={k:x for k,x in v.items() if k not in ("author","work","source")})
            if manifest.get(v["id"]) == old_nested:
                del manifest[v["id"]]
        merge(tables, manifest, rows)
        payloads = {f"catalog/{t}.jsonl": jsonl(tables[t]) for t in TABLES}
        payloads["manifest.jsonl"] = jsonl(manifest)
        payloads["audit/"+prefix+"-"+sha(audit)+".json"] = audit
        for row in rows:
            v = row["variants"]
            data = (output / v["path"]).read_bytes()
            if len(data) != v["bytes"] or sha(data) != v["sha256"]:
                raise ValueError("Local payload changed")
            payloads[v["path"]] = data
        ops = []
        for path, data in payloads.items():
            if path in existing:
                if remote(path, rev) == data:
                    continue
                if path.startswith(("authors/", "audit/")):
                    raise ValueError("Immutable remote collision: "+path)
            ops.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))
        try:
            if ops:
                rev = api.create_commit(repo_id=REPO, repo_type="dataset", revision="main", parent_commit=rev, operations=ops, commit_message=f"Publish {len(rows)} historical Indic English e-text editions ({prefix})").oid
            break
        except HfHubHTTPError as err:
            if attempt == 7 or err.response is None or err.response.status_code not in (409, 412):
                raise
            time.sleep(min(60, 5*2**attempt))
    for path, data in payloads.items():
        if sha(remote(path, rev)) != sha(data):
            raise ValueError("Remote readback mismatch: "+path)
    print("Verified HF revision:", rev, flush=True)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--publish", action="store_true")
    parser.add_argument("--batch", choices=BATCHES, default="b01")
    args = parser.parse_args()
    registry_path, prefix = BATCHES[args.batch]
    rows = acquire(args.output, registry_path, prefix)
    print("Verified", len(rows), "historical editions;", sum(r["variants"]["bytes"] for r in rows), "bytes", flush=True)
    if args.publish:
        publish_rows(args.output, rows, registry_path.read_bytes(), prefix)

if __name__ == "__main__":
    main()
