#!/usr/bin/env python3
"""Publish only the cleared 1893 Peters text plus its source receipt.

No existing data, global catalogue, other edition or reader URL is modified.
The source is re-downloaded and checked by prepare_peters_ethics before
the two-file atomic commit. An already verified pair is not republished.
"""
import argparse
import hashlib
import json
import os
import tempfile
import urllib.request
from pathlib import Path

from prepare_peters_ethics import EPUB_SHA, MEMBER_SHA, SOURCE, convert

REPO = "cstr/crispfolio-sources"
EPUB_URL = "https://media.oll.libertyfund.org/uploads/Aristotle_The_Nicomachean_Ethics_e_Pub_f2b4329ec5.epub"
PATH = "authors/aristotle/works/en/oll-peters-1893/en-tei.xml"
DIGEST = "ddb8168c762aae74c70183ab20b21575dd6bb204099799468bfa4f3635c891ef"
RECEIPT = "audit/peters_1893_" + DIGEST + ".json"


def sha(data):
    return hashlib.sha256(data).hexdigest()


def read(url):
    request = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-mirror/1.0"})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def prepare(source):
    data = read(EPUB_URL) if source is None else source.read_bytes()
    if len(data) != 315587 or sha(data) != EPUB_SHA:
        raise ValueError("Source EPUB differs from reviewed bytes")
    with tempfile.TemporaryDirectory() as temp:
        epub = Path(temp) / "peters.epub"
        epub.write_bytes(data)
        payload, counts = convert(epub)
    if len(payload) != 657155 or sha(payload) != DIGEST:
        raise ValueError("Converted XML differs from reviewed bytes")
    receipt = {
        "source": SOURCE,
        "download": EPUB_URL,
        "source_sha256": EPUB_SHA,
        "source_bytes": len(data),
        "reading_member": "Aristotle_0328.html",
        "reading_member_sha256": MEMBER_SHA,
        "edition": "F. H. Peters, 1893 fifth edition",
        "licence": "LicenseRef-Public-Domain",
        "rights_basis": "Online Library of Liberty title-specific public-domain declaration; historical reading text only, not modern publisher branding, front/back matter or images.",
        "references": "Peters book.chapter.paragraph; not Bekker",
        "counts": counts,
        "files": [{"path": PATH, "bytes": len(payload), "sha256": sha(payload)}],
    }
    receipt_bytes = (json.dumps(receipt, sort_keys=True, indent=2) + "\n").encode()
    return {PATH: payload, RECEIPT: receipt_bytes}


def verify(revision, files):
    for path, expected in files.items():
        remote = read(f"https://huggingface.co/datasets/{REPO}/resolve/{revision}/{path}")
        if len(remote) != len(expected) or sha(remote) != sha(expected):
            raise ValueError(f"Immutable payload mismatch: {path}")
        print(f"Verified {path}: {len(remote)} bytes SHA-256 {sha(remote)}")
    print(f"Receipt: {RECEIPT}")
    print(f"Verified HF revision: {revision}")
    print(f"Independent verification passed {len(files)} {revision}")


def publish(files):
    from huggingface_hub import CommitOperationAdd, HfApi
    from huggingface_hub.errors import HfHubHTTPError

    token = os.environ.get("HF_TOKEN")
    if not token:
        raise RuntimeError("HF_TOKEN is not configured")
    api = HfApi(token=token)
    for attempt in range(2):
        parent = api.repo_info(REPO, repo_type="dataset", revision="main", token=False).sha
        present = [
            path for path in files
            if api.file_exists(REPO, path, repo_type="dataset", revision=parent, token=False)
        ]
        if present:
            if len(present) != len(files):
                raise RuntimeError("Partial existing pair; refusing to overwrite or duplicate")
            verify(parent, files)
            print("Already present: no new publication")
            return
        try:
            result = api.create_commit(
                repo_id=REPO,
                repo_type="dataset",
                revision="main",
                parent_commit=parent,
                operations=[
                    CommitOperationAdd(path_in_repo=path, path_or_fileobj=data)
                    for path, data in files.items()
                ],
                commit_message="Add Peters 1893 historical Nicomachean Ethics TEI and provenance",
            )
        except HfHubHTTPError as error:
            # Retry a changed parent once, always rechecking both paths first.
            if attempt == 0 and error.response.status_code in (409, 412):
                continue
            raise
        verify(result.oid, files)
        return
    raise RuntimeError("Dataset parent changed; no publication performed")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, help="Local EPUB for reproducible dry run")
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    files = prepare(args.source)
    for path, data in files.items():
        print(f"Prepared {path}: {len(data)} bytes SHA-256 {sha(data)}")
    if args.publish:
        publish(files)
