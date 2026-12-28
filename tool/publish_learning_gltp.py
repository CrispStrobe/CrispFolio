"""Publish the explicitly reviewed Greek learning witnesses; no scrape/index crawl."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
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
        with urllib.request.urlopen(url, timeout=60) as response:
            data = response.read(2_000_001)
    if len(data) > 2_000_000 or blob_sha(data) != sha:
        raise ValueError(f"Git blob differs: {repo}/{path}")
    return data


def prepare(records, local=None):
    out = {}
    readmes = {}
    for entry in records:
        if entry["tier"] != "B" or entry["licence"] != "CC-BY-SA-4.0":
            raise ValueError("Unreviewed rights")
        if not re.fullmatch(r"[a-z0-9-]+", entry["id"]):
            raise ValueError("Invalid edition ID")
        key = (entry["repo"], entry["source_revision"])
        if key not in readmes:
            data = exact_get(*key, "README.md", entry["readme_blob"], local)
            text = data.decode("utf-8")
            if "Creative Commons Attribution-ShareAlike 4.0 International License" not in text:
                raise ValueError("Missing edition-specific licence")
            readmes[key] = data
        root = f"{BASE}/{entry['id']}"
        if f"{root}/source.json" in out:
            raise ValueError("Duplicate edition ID")
        for file in entry["files"]:
            data = exact_get(*key, file["path"], file["blob"], local)
            rows = data.decode("utf-8").splitlines()
            if (len(data), hashlib.sha256(data).hexdigest(), len(rows)) != (
                file["bytes"], file["sha256"], file["rows"]
            ):
                raise ValueError("Payload differs from independently checked edition")
            if any(not re.fullmatch(r"[a-zA-Z0-9._-]+ +\S.*", row) for row in rows):
                raise ValueError(f"Unexpected reference-text row in {file['path']}")
            out[f"{root}/{file['filename']}"] = data
        out[f"{root}/source.json"] = (json.dumps(entry, ensure_ascii=False, indent=2) + "\n").encode()
        # The source README is evidence for provenance/licence, not a reading.
        out[f"{root}/UPSTREAM-README.md"] = readmes[key]
    return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--local", type=Path, help="directory of independently checked Git blobs")
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    records = json.loads(REGISTRY.read_text())
    files = prepare(records, args.local)
    print(f"Validated {len(records)} independently licensed editions; {sum(len(e['files']) for e in records)} source files")
    if not args.publish:
        return
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download

    token = os.environ["HF_TOKEN"]
    api = HfApi(token=token)
    head = api.repo_info(REPO, repo_type="dataset", revision="main").sha
    operations = []
    for path, data in files.items():
        if api.file_exists(REPO, path, repo_type="dataset", revision=head):
            existing = Path(hf_hub_download(REPO, path, repo_type="dataset", revision=head, token=token)).read_bytes()
            if existing != data:
                raise ValueError(f"Refusing overwrite of differing {path}")
        else:
            operations.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))
    if operations:
        commit = api.create_commit(REPO, repo_type="dataset", revision="main", parent_commit=head,
                                   operations=operations, commit_message="Greek learning witnesses — 19 CC BY-SA Tier B editions")
        revision = commit.oid
    else:
        revision = head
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
