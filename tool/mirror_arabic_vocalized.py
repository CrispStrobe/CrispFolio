#!/usr/bin/env python3
"""Stage and publish original vocalizations, not inferred vocalizations.

The first release is ClArTTS (prose first) and the Arabic text fields of the
seven Hadith API collections used by CTAN. No model is run. Existing source
catalogs and payloads are preserved; publication is one leased HF commit.
"""
import argparse
import csv
import hashlib
import io
import json
import os
from pathlib import Path
import re
import unicodedata
from urllib.request import urlopen

REGISTRY = Path(__file__).with_name("arabic_vocalized_sources.json")
TARGET = "cstr/crispfolio-sources"
TABLES = ("authors", "works", "sources", "variants")
WORD = re.compile(r"[\u0621-\u063a\u0641-\u064a\u0671\u06a9\u06cc][\u0621-\u063a\u0641-\u0652\u0671\u06a9\u06cc]*")
MARK = re.compile(r"[\u064b-\u0652]")
VOWEL = re.compile(r"[\u064b-\u0650\u0652]")
FINAL = re.compile(r"[\u064b-\u0652]+$")
PERMISSIVE = {"CC0-1.0", "CC-BY-4.0", "LicenseRef-Public-Domain", "Unlicense"}
ID = re.compile(r"[a-z0-9][a-z0-9-]*\Z")


def sha(data):
    return hashlib.sha256(data).hexdigest()


def git_blob(data):
    return hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()


def get(url):
    with urlopen(url, timeout=180) as response:
        return response.read()


def stats(rows, *, word_pattern=WORD):
    words = marked = vowelled = endings = letters = marked_letters = 0
    for _, text in rows:
        for word in word_pattern.findall(unicodedata.normalize("NFC", text)):
            words += 1
            marked += bool(MARK.search(word))
            vowelled += bool(VOWEL.search(word))
            endings += bool(FINAL.search(word))
            for base in re.finditer(r"[^\u064b-\u0652][\u064b-\u0652]*", word):
                letters += 1
                marked_letters += bool(MARK.search(base[0]))
    return dict(words=words, marked_words=marked, vowelled_words=vowelled,
                final_mark_words=endings, letters=letters, marked_letters=marked_letters)


def lexical(text):
    return " ".join(MARK.sub("", w) for w in WORD.findall(
        unicodedata.normalize("NFC", text.replace("ـ", ""))))


def validated_rows(rows, min_marked=0.5):
    rows = list(rows)
    refs = set()
    for ref, text in rows:
        if not isinstance(ref, str) or not ref.strip() or ref in refs:
            raise ValueError(f"invalid or duplicate passage reference: {ref}")
        if (not isinstance(text, str) or not WORD.search(text)
                or any(c in ref or c in text for c in ("\r", "\n", "\0"))):
            raise ValueError(f"invalid Arabic text at {ref}")
        refs.add(ref)
    coverage = stats(rows)
    if not coverage["words"] or coverage["marked_words"] / coverage["words"] < min_marked:
        raise ValueError(f"insufficient supplied vocalization: {coverage}")
    return rows, coverage


def csv_bytes(rows):
    out = io.StringIO(newline="")
    csv.writer(out, lineterminator="\n", quoting=csv.QUOTE_ALL).writerows(rows)
    return out.getvalue().encode()


def clartts(source, fs=None):
    """Project only file/text; bounded range reads of immutable Parquet shards."""
    if fs is None:
        from huggingface_hub import HfFileSystem
        fs = HfFileSystem()
    from pyarrow.parquet import ParquetFile
    root = f'datasets/{source["repo"]}@{source["revision"]}'
    card = fs.read_text(root + "/README.md")
    if not re.search(r"(?m)^license: cc-by-4\.0\s*$", card):
        raise ValueError("ClArTTS license changed")
    result = {"train": [], "test": []}
    for file in source["files"]:
        path = root + "/" + file["path"]
        if fs.info(path)["size"] != file["bytes"]:
            raise ValueError("ClArTTS shard size changed: " + path)
        split = "train" if file["path"].startswith("data/train-") else "test"
        # The audio column is not loaded or mirrored. Use a smaller block than
        # HfFileSystem's default to avoid transferring unrelated audio pages.
        with fs.open(path, "rb", block_size=256 * 1024) as stream:
            table = ParquetFile(stream).read(columns=["file", "text"])
        for row in table.to_pylist():
            result[split].append((row["file"], row["text"]))
        print("Read", file["path"], len(table), flush=True)
    for split, rows in result.items():
        if len(rows) != source["counts"][split]:
            raise ValueError("ClArTTS row count changed: " + split)
    return result


def hadith_rows(payload):
    rows = []
    skipped = 0
    for row in payload["hadiths"]:
        text = row["text"]
        if not isinstance(text, str):
            raise ValueError("non-string Arabic text")
        if not WORD.search(text):
            skipped += 1
            continue
        # Only whitespace at line breaks changes, for the line-oriented Folio CSV.
        text = re.sub(r"[\r\n]+", " ", text)
        ref = str(row["hadithnumber"])
        rows.append((ref, text))
    return rows, skipped


def edition(row, source, variant, rows, url, credit, licence, note, extra=None, *, tier_b=False, require_marks=True):
    from licence_tiers import tier
    if (licence not in PERMISSIVE and not (tier_b and tier(licence) == "B")) or not all(ID.fullmatch(x) for x in
            (row["author_id"], row["work_id"], source, variant)):
        raise ValueError("uncleared license or unsafe identifier")
    rows, coverage = validated_rows(rows, min_marked=0.5 if require_marks else 0)
    data = csv_bytes(rows)
    aid, wid, sid = row["author_id"], row["work_id"], source
    key = f"{aid}/{wid}/{sid}/{variant}"
    path = f"authors/{aid}/works/{wid}/{sid}/{variant}.csv"
    a = dict(id=aid, name=row["author"], works_path=f"authors/{aid}/works")
    w = dict(id=f"{aid}/{wid}", author=aid, work=wid, title=row["title"],
             directory=f"authors/{aid}/works/{wid}")
    s = dict(id=f"{aid}/{wid}/{sid}", author=aid, work=wid, source=sid,
             title=row["title"], licence=licence, credit=credit, url=url,
             notes=note, quality="source-vocalized", collection="arabic-vocalized")
    v = dict(id=key, author=aid, work=wid, source=sid, variant=variant,
             path=path, language="ar", format="csv", licence=licence, credit=credit,
             bytes=len(data), sha256=sha(data), quality="source-vocalized",
             source_url=url, notes=note, passages=len(rows), coverage=coverage,
             **(extra or {}))
    if not require_marks:
        s.update(quality="source-etext", collection="high-quality-arabic-etext")
        v.update(quality="source-etext")
    if tier_b and tier(licence) == "B":
        s.update(licence_tier="B", store_eligible=False)
        v.update(licence_tier="B", store_eligible=False, commercial_training_candidate=False)
    return data, dict(authors=a, works=w, sources=s, variants=v)


def reviewed_witnesses(manifest_path):
    """Import independently cleared local book/page transcriptions, never raw guesses.

    The registry is explicitly reviewed per edition; the local CSV must match
    its digest. An archival scan alone or an AI prediction is not a reading.
    """
    manifest = json.loads(manifest_path.read_text())
    for item in manifest["witnesses"]:
        if (item.get("licence") not in PERMISSIVE
                or item.get("rights_reviewed") is not True
                or not item.get("rights_evidence", "").startswith("https://")
                or not item.get("source_url", "").startswith("https://")
                or item.get("vocalization_origin") not in ("printed", "human-transcribed")
                or not item.get("edition_title") or not item.get("credit")):
            raise ValueError("unreviewed or synthetic witness")
        path = (manifest_path.parent / item["input"]).resolve()
        if not path.is_relative_to(manifest_path.parent.resolve()):
            raise ValueError("input escapes witness directory")
        raw = path.read_bytes()
        if sha(raw) != item["sha256"]:
            raise ValueError("witness changed")
        rows = [tuple(row) for row in csv.reader(io.StringIO(raw.decode("utf-8")))]
        if any(len(row) != 2 for row in rows):
            raise ValueError("expected reference and text only")
        yield edition(item, item["source_id"], item["variant_id"], rows,
                      item["source_url"], item["credit"], item["licence"],
                      item["edition_title"],
                      dict(rights_evidence=item["rights_evidence"],
                           source_sha256=item["sha256"],
                           vocalization_origin=item["vocalization_origin"],
                           split="unassigned"))


def acquire(registry):
    if registry["schema"] != 1:
        raise ValueError("unsupported source registry")
    cl = registry["clartts"]
    splits = clartts(cl)
    train = {lexical(t) for _, t in splits["train"]}
    test = {lexical(t) for _, t in splits["test"]}
    if {r for r, _ in splits["train"]} & {r for r, _ in splits["test"]}:
        raise ValueError("ClArTTS passage IDs overlap across splits")
    overlap = len(train & test)
    for split, rows in splits.items():
        yield edition(cl, "clartts", "ar-" + split, rows,
                      f'https://huggingface.co/datasets/{cl["repo"]}/tree/{cl["revision"]}',
                      cl["credit"], cl["licence"],
                      "Human-transcribed audiobook segments, not a critical edition; original splits preserved. "
                      "Do not treat pausal final markings as certain grammatical endings.",
                      dict(split=split, normalized_exact_overlap=overlap,
                           source_revision=cl["revision"]))
    h = registry["hadith"]
    base = f'https://raw.githubusercontent.com/fawazahmed0/hadith-api/{h["revision"]}/'
    if git_blob(get(base + "LICENSE")) != h["license_blob"]:
        raise ValueError("Hadith API license changed")
    for item in h["files"]:
        url = base + "editions/" + item["path"]
        raw = get(url)
        if len(raw) != item["size"] or git_blob(raw) != item["sha"]:
            raise ValueError("Hadith source checksum changed: " + item["path"])
        rows, skipped = hadith_rows(json.loads(raw))
        yield edition(item, "hadith-api", "ar-vocalized", rows, url,
                      "Fawaz Ahmed, Hadith API (Unlicense); CTAN hadith package also declares the data public domain.",
                      h["licence"], h["source_limit"],
                      dict(source_revision=h["revision"], source_sha256=sha(raw),
                           empty_source_rows=skipped, split="unassigned"))


def load_jsonl(data):
    result = {}
    for line in data.splitlines():
        if line.strip():
            row = json.loads(line)
            if row["id"] in result:
                raise ValueError("duplicate catalog ID: " + row["id"])
            result[row["id"]] = row
    return result


def jsonl(rows):
    return "".join(json.dumps(rows[k], ensure_ascii=False) + "\n" for k in sorted(rows)).encode()


def merge(tables, manifest, records):
    for record in records:
        for name in TABLES:
            row = record[name]
            previous = tables[name].get(row["id"])
            if name in ("sources", "variants") and previous is not None and previous != row:
                raise ValueError("catalog collision: " + row["id"])
            tables[name].setdefault(row["id"], row)
        v = record["variants"]
        nested = dict(id=v["id"], author=tables["authors"][record["authors"]["id"]],
                      work=tables["works"][record["works"]["id"]],
                      source=tables["sources"][record["sources"]["id"]],
                      variant={k: x for k, x in v.items() if k not in ("author", "work", "source")})
        if v["id"] in manifest and manifest[v["id"]] != nested:
            raise ValueError("manifest collision: " + v["id"])
        manifest[v["id"]] = nested


def publish(payloads, records, audit, *, tier_metadata=False, auxiliary=None):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    token = os.environ.get("HF_TOKEN")
    if not token:
        raise RuntimeError("HF_TOKEN missing")
    api = HfApi(token=token)
    revision = api.repo_info(TARGET, repo_type="dataset", revision="main").sha
    existing = set(api.list_repo_files(TARGET, repo_type="dataset", revision=revision))
    def remote(path, rev):
        return Path(hf_hub_download(TARGET, path, repo_type="dataset", revision=rev,
                                    token=token)).read_bytes()
    tables = {t: load_jsonl(remote(f"catalog/{t}.jsonl", revision)) for t in TABLES}
    manifest = load_jsonl(remote("manifest.jsonl", revision))
    merge(tables, manifest, records)
    changed = dict(payloads)
    changed.update(auxiliary or {})
    if tier_metadata:
        from licence_tiers import tier_index
        index = tier_index(manifest)
        changed[f"audit/licence-tiers-{sha(index)[:16]}.jsonl"] = index
    changed.update({f"catalog/{t}.jsonl": jsonl(tables[t]) for t in TABLES})
    changed["manifest.jsonl"] = jsonl(manifest)
    card = remote("README.md", revision)
    marker = b"<!-- AR-VOC-1 -->"
    if marker not in card:
        card = card.rstrip() + b"\n\n" + marker + b"""\n## Vocalized classical Arabic

Arabic-only source-vocalized CSVs (reference, text): ClArTTS, CC BY 4.0
(original train/test splits preserved), and the seven Arabic Hadith API
collections (upstream Unlicense; CTAN declares its text data public domain).
No translations, grades, audio, or inferred vowel marks are mirrored.
The manifest records coverage, source revision, and per-variant attribution.
ClArTTS is an audiobook transcription, not a fully verified critical edition.
The Hadith API does not identify every underlying vocalized edition.
"""
    if tier_metadata and b"<!-- CORPUS-TIERS -->" not in card:
        card = card.rstrip() + b"\n\n<!-- CORPUS-TIERS -->\n## Corpus licence tiers\n\nTier A: permissive/public-domain variants; Tier B: separately downloadable, including GPL, share-alike and noncommercial variants. Never bundle Tier B in store builds. Each variant keeps its own licence; no blanket relicensing. ND, research-only and unverified rights are excluded from new acquisitions. See audit/licence-tiers-*.jsonl for publication-time classification snapshots. Tier B is not an implicit grant for commercial training.\n"
    changed["README.md"] = card
    changed[f"audit/arabic-vocalized-{sha(audit)[:16]}.json"] = audit
    operations = []
    for path, data in changed.items():
        if path in existing:
            if remote(path, revision) == data:
                continue
            if path not in ("README.md", "manifest.jsonl") and not path.startswith("catalog/"):
                raise ValueError("refusing to overwrite payload: " + path)
        operations.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))
    if operations:
        revision = api.create_commit(repo_id=TARGET, repo_type="dataset",
                   revision="main", parent_commit=revision, operations=operations,
                   commit_message="AR-VOC: pinned source vocalizations and provenance").oid
    for path, data in changed.items():
        if remote(path, revision) != data:
            raise ValueError("HF roundtrip mismatch: " + path)
    print("Verified HF revision:", revision, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--publish", action="store_true")
    parser.add_argument("--reviewed-witnesses", type=Path,
                        help="additional reviewed, checksum-pinned local CSV manifest")
    args = parser.parse_args()
    registry = json.loads(REGISTRY.read_text())
    payloads, records = {}, []
    from itertools import chain
    additional = reviewed_witnesses(args.reviewed_witnesses) if args.reviewed_witnesses else ()
    for data, record in chain(acquire(registry), additional):
        v = record["variants"]
        if v["path"] in payloads:
            raise ValueError("duplicate payload path")
        payloads[v["path"]] = data
        records.append(record)
        print(v["path"], v["passages"], v["coverage"], flush=True)
    audit = json.dumps(dict(registry=registry, records=records), ensure_ascii=False,
                       indent=2).encode() + b"\n"
    for path, data in {**payloads, "audit/arabic-vocalized.json": audit}.items():
        dest = args.output / path
        if dest.exists() and dest.read_bytes() != data:
            raise ValueError("local collision: " + path)
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(data)
    if args.publish:
        publish(payloads, records, audit)


if __name__ == "__main__":
    main()
