"""Verify and optionally publish the reviewed OCP pack batch in one HF commit.

No existing shared index, manifest or pack is rewritten. Run locally with a
write-authorized HF_TOKEN, or in a separately authorized publication runner.
Without --upload the command is offline and has no side effects.
"""
import argparse
import hashlib
import json
from pathlib import Path
import tempfile

from publish_assets import pack_info

ROOT = Path(__file__).resolve().parents[1]
REPO = "cstr/crispfolio-sources"
PREFIX = "packs/ocp/v1"

def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def verified(folder):
    editions_file = ROOT / "tool/ocp_editions.json"
    manifest = json.loads(editions_file.read_text())
    editions = {e["info"]["id"]: e for e in manifest["editions"]}
    receipt_file = folder / "receipt.json"
    receipt = json.loads(receipt_file.read_text())
    expected = json.loads((ROOT / "tool/ocp_receipt.json").read_text())
    if receipt != expected or len(receipt) != len(editions):
        raise ValueError("Receipt differs from audited replay")
    files = {}
    seen = set()
    for row in receipt:
        edition = editions[row["id"]]
        if (row["id"] in seen or row["file"] != row["id"] + ".folio.gz"
            or row["tier"] != edition["tier"]
            or row["source_sha256"] != edition["sha256"]
            or row["licence"] != edition["info"]["licence"]):
            raise ValueError("Inconsistent OCP identity, rights or source")
        seen.add(row["id"])
        path = folder / row["file"]
        if path.is_symlink() or path.stat().st_size != row["bytes"] or sha256(path) != row["sha256"]:
            raise ValueError(f"Digest or size mismatch: {path.name}")
        if pack_info(path) != edition["info"]:
            raise ValueError(f"Pack metadata drift: {path.name}")
        files[f"{PREFIX}/{path.name}"] = path
    files[f"{PREFIX}/editions.json"] = editions_file
    files[f"{PREFIX}/receipt.json"] = receipt_file
    return files

def upload(files):
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download

    api = HfApi()
    parent = api.dataset_info(REPO).sha
    existing = set(api.list_repo_files(REPO, repo_type="dataset", revision=parent))
    collisions = existing.intersection(files)
    if collisions and collisions != set(files):
        raise ValueError(f"Partial publication exists; inspect before retrying: {sorted(collisions)}")
    if not collisions:
        result = api.create_commit(
            REPO, repo_type="dataset", parent_commit=parent,
            operations=[CommitOperationAdd(path, str(local)) for path, local in files.items()],
            commit_message="BIB-06: verified OCP witness packs and receipt",
        )
        revision = result.oid
    else:
        revision = parent
    with tempfile.TemporaryDirectory() as cache:
        for path, local in files.items():
            remote = Path(hf_hub_download(REPO, path, repo_type="dataset",
                                         revision=revision, cache_dir=cache))
            if remote.stat().st_size != local.stat().st_size or sha256(remote) != sha256(local):
                raise ValueError(f"Remote verification failed: {path}")
    return revision

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--upload", action="store_true")
    args = parser.parse_args()
    files = verified(args.folder)
    print(f"Verified {len(files)} files ({sum(p.stat().st_size for p in files.values())} bytes)")
    if args.upload:
        print("Verified HF revision:", upload(files))

if __name__ == "__main__":
    main()
