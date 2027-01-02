"""Publish the explicitly reviewed Greek learning witnesses; no scrape/index crawl."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import time
import urllib.error
import urllib.request

REGISTRY = Path(__file__).with_name("learning_gltp_sources.json")
BASE = "learning/tier-b/gltp"
REPO = "cstr/crispfolio-sources"


def blob_sha(data):
    return hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()


def exact_get(repo, revision, path, sha, local=None):
    if not re.fullmatch(r"[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+", repo):
        raise ValueError("Invalid reviewed repository")
    if not re.fullmatch(r"[a-f0-9]{40}", revision) or not re.fullmatch(r"[a-f0-9]{40}", sha):
        raise ValueError("Unpinned witness")
    if not re.fullmatch(r"[a-zA-Z0-9_.\-/]+", path) or ".." in path.split("/"):
        raise ValueError("Invalid source path")
    candidate = local / (sha + ".txt") if local else None
    if candidate is not None and candidate.exists():
        data = candidate.read_bytes()
    else:
        url = f"https://raw.githubusercontent.com/{repo}/{revision}/{path}"
        for attempt in range(5):
            try:
                # A raw CDN 503 must not discard an otherwise validated batch.
                # The fallback fetches the exact reviewed Git blob, without credentials.
                request = url if attempt % 2 == 0 else urllib.request.Request(
                    f"https://api.github.com/repos/{repo}/git/blobs/{sha}",
                    headers={"Accept": "application/vnd.github.raw+json"},
                )
                with urllib.request.urlopen(request, timeout=45) as response:
                    data = response.read(2_000_001)
                break
            except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
                if attempt == 4:
                    raise
                print(f"Retry {repo}/{path}: {error}", flush=True)
                time.sleep(2 ** attempt)
    if len(data) > 2_000_000 or blob_sha(data) != sha:
        raise ValueError(f"Git blob differs: {repo}/{path}")
    return data


def reading_rows(entry, file, rows):
    """Count importable records only after checking the exact source layout."""
    fmt = entry.get("format", "ref-text")
    if fmt == "vocabulary-markdown":
        if (entry["id"] != "gltp-stoffel-epitome-vocabulary" or len(rows) < 3 or
                file["path"] != "text/stoffel-epitome-vocabulary.md"):
            raise ValueError("Unexpected vocabulary source")
        cells = [[c.strip() for c in row.split("|")] for row in rows]
        if (any(len(row) != 4 or row[0] or row[3] for row in cells) or
                cells[0][1:3] != ["Greek", "English"] or
                any(not re.fullmatch(r":-+", c) for c in cells[1][1:3]) or
                any(not row[1] for row in cells[2:]) or
                [row[1] for row in cells[2:] if not row[2]] != ["Ῥώμη, -ης, ἡ"]):
            raise ValueError("Unexpected vocabulary table")
        return len(rows) - 2
    if fmt == "ref-text-spaced" and entry["id"] == "gltp-rouse-greek-boy-1909":
        rows = [line for line in rows if line != ""]
    elif fmt != "ref-text":
        raise ValueError("Unknown reading layout")
    if not rows or any(not re.fullmatch(r"[a-zA-Z0-9._-]+ +\S.*", row) for row in rows):
        raise ValueError(f"Unexpected reference-text row in {file['path']}")
    return len(rows)


def prepare(records, local=None):
    out = {}
    readmes = {}
    for entry in records:
        if entry["tier"] != "B" or entry["licence"] != "CC-BY-SA-4.0":
            raise ValueError("Unreviewed rights")
        if not re.fullmatch(r"[a-z0-9-]+", entry["id"]):
            raise ValueError("Invalid edition ID")
        key = (entry["repo"], entry["source_revision"], entry["readme_blob"])
        if key not in readmes:
            data = exact_get(key[0], key[1], "README.md", key[2], local)
            text = data.decode("utf-8")
            standard = "Creative Commons Attribution-ShareAlike 4.0 International License" in text
            rouse = (key[0] == "fhardison/rouse-a-greek-boy-at-home" and
                     "[CC BY SA licence](https://creativecommons.org/licenses/by-sa/4.0/)" in text)
            if not (standard or rouse):
                raise ValueError("Missing edition-specific licence")
            readmes[key] = data
        root = f"{BASE}/{entry['id']}"
        if f"{root}/source.json" in out:
            raise ValueError("Duplicate edition ID")
        passages = 0
        for file in entry["files"]:
            name = file["filename"]
            if (not re.fullmatch(r"[A-Za-z0-9_-][A-Za-z0-9_.-]*", name) or
                    name in {"source.json", "UPSTREAM-README.md"} or
                    f"{root}/{name}" in out):
                raise ValueError("Invalid or duplicate destination filename")
            data = exact_get(key[0], key[1], file["path"], file["blob"], local)
            rows = data.decode("utf-8").splitlines()
            if (len(data), hashlib.sha256(data).hexdigest(), len(rows)) != (
                file["bytes"], file["sha256"], file["rows"]
            ):
                raise ValueError("Payload differs from independently checked edition")
            passages += reading_rows(entry, file, rows)
            out[f"{root}/{name}"] = data
        if not passages or passages != entry.get("passages", passages):
            raise ValueError("Unexpected number of importable records")
        out[f"{root}/source.json"] = (json.dumps(entry, ensure_ascii=False, indent=2) + "\n").encode()
        # The source README is evidence for provenance/licence, not a reading.
        out[f"{root}/UPSTREAM-README.md"] = readmes[key]
    return out


def dodson(entry, local=None):
    """The reviewed XML excludes the extra CSV crosswalk."""
    if (entry["id"], entry["repo"], entry["tier"], entry["licence"]) != (
        "dodson-greek-lexicon", "biblicalhumanities/Dodson-Greek-Lexicon", "A", "CC0-1.0"
    ):
        raise ValueError("Unexpected Tier A edition")
    import xml.etree.ElementTree as ET

    files = entry["files"] + entry["evidence_files"]
    if [f["path"] for f in files] != ["dodson.xml", "README.md", "README-ulrikp.txt", "LICENSE"]:
        raise ValueError("Unexpected Dodson files")
    checked = {}
    for file in files:
        data = exact_get(entry["repo"], entry["source_revision"], file["path"], file["blob"], local)
        if (len(data), hashlib.sha256(data).hexdigest()) != (file["bytes"], file["sha256"]):
            raise ValueError("Dodson checksum mismatch")
        checked[file["path"]] = data
    if (not checked["LICENSE"].startswith(b"CC0 1.0 Universal") or
            b"all of its forms, is in the public domain" not in checked["README.md"] or
            b"released by the copyright holder into the public domain" not in checked["README-ulrikp.txt"]):
        raise ValueError("Unverified Dodson dedication")
    root = ET.fromstring(checked["dodson.xml"])
    if len(root.findall("{*}entry")) != entry["entries"] or entry["entries"] != 5410:
        raise ValueError("Incomplete Dodson lexicon")
    checked["source.json"] = (json.dumps(entry, ensure_ascii=False, indent=2) + "\n").encode()
    return {f"learning/tier-a/dodson-greek-lexicon/{k}": v for k, v in checked.items()}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--registry", type=Path, default=REGISTRY, help="reviewed edition manifest")
    parser.add_argument("--local", type=Path, help="directory of independently checked Git blobs")
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    records = json.loads(args.registry.read_text(encoding="utf-8"))
    if isinstance(records, dict):
        files = dodson(records, args.local)
        records = [records]
        message = "Dodson Greek lexicon — CC0 Tier A XML and source evidence"
    else:
        files = prepare(records, args.local)
        message = f"Greek learning witnesses — {len(records)} CC BY-SA Tier B editions"
    print(f"Validated {len(records)} independently licensed editions; {sum(len(e['files']) for e in records)} source files")
    if not args.publish:
        return
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download

    token = os.environ["HF_TOKEN"]
    api = HfApi(token=token)
    from huggingface_hub.errors import HfHubHTTPError
    for attempt in range(4):
        head = api.repo_info(REPO, repo_type="dataset", revision="main").sha
        present = {entry.path for entry in api.get_paths_info(
            REPO, paths=list(files), repo_type="dataset", revision=head
        )}
        operations = []
        for path, data in files.items():
            if path in present:
                existing = Path(hf_hub_download(
                    REPO, path, repo_type="dataset", revision=head, token=token
                )).read_bytes()
                if existing != data:
                    raise ValueError(f"Refusing overwrite of differing {path}")
            else:
                operations.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))
        if not operations:
            revision = head
            break
        try:
            commit = api.create_commit(REPO, repo_type="dataset", revision="main", parent_commit=head,
                                       operations=operations, commit_message=message)
            revision = commit.oid
            break
        except HfHubHTTPError as exc:
            if attempt == 3 or exc.response is None or exc.response.status_code not in (409, 412):
                raise
            # Recheck paths against the new head before another append.
            time.sleep(2 ** attempt)
    for path, data in files.items():
        actual = Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision,
                                     token=token, force_download=True)).read_bytes()
        if actual != data:
            raise ValueError(f"Readback differs at {path}")
    print(json.dumps({"verified_revision": revision, "repo": REPO, "editions": len(records),
                      "files": len(files), "source_bytes": sum(f["bytes"] for e in records for f in e["files"]),
                      "source_rows": sum(f["rows"] for e in records for f in e["files"])}, indent=2))


if __name__ == "__main__":
    main()
