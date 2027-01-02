"""Publish the reviewed teaching readers after reconstruction and byte checks."""
import hashlib
import json
import os
from pathlib import Path
import sys
from build_learning_readers import encoded

REPO = "cstr/crispfolio-sources"


def main():
    registry = json.loads(Path(__file__).with_name("learning_readers.json").read_text(encoding="utf8"))
    files = {}
    for meta in registry:
        base = meta["id"]
        if meta["licence"] != "CC-BY-NC-4.0" or meta["tier"] != "B" or "/" in base:
            raise ValueError("Invalid reviewed source")
        for name in ("source.json", "headings.json", "readings.tsv"):
            raw = (Path(sys.argv[1]) / base / name).read_bytes()
            if name == "source.json" and raw != encoded(meta):
                raise ValueError("Changed metadata")
            if name == "readings.tsv" and hashlib.sha256(raw).hexdigest() != meta["tsv_sha256"]:
                raise ValueError("Changed readings")
            if name == "headings.json" and hashlib.sha256(raw).hexdigest() != meta["headings_sha256"]:
                raise ValueError("Changed headings")
            files[f"learning/tier-b/{base}/{name}"] = raw
    if not registry or len(files) != 3 * len(registry):
        raise ValueError("Expected three files per distinct reviewed edition")
    if "--publish" not in sys.argv[2:]:
        print("Verified", len(files), "files")
        return
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download

    token = os.environ["HF_TOKEN"]
    api = HfApi(token=token)
    head = api.repo_info(REPO, repo_type="dataset", revision="main").sha
    missing = []
    for path, data in files.items():
        if api.file_exists(REPO, path, repo_type="dataset", revision=head):
            existing = Path(hf_hub_download(REPO, path, repo_type="dataset", revision=head,
                                           token=token)).read_bytes()
            if existing != data:
                raise ValueError(f"Refusing overwrite of differing {path}")
        else:
            missing.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))
    if missing:
        commit = api.create_commit(REPO, repo_type="dataset", revision="main", parent_commit=head,
                                   operations=missing, commit_message="Additional verified Greek teaching readers — CC BY-NC 4.0, Tier B")
        revision = commit.oid
    else:
        revision = head
    for path, data in files.items():
        actual = Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision,
                                     token=token, force_download=True)).read_bytes()
        if actual != data:
            raise ValueError(f"Readback differs at {path}")
    print(json.dumps({"verified_revision": revision, "repo": REPO, "artifacts": [
        {"path": p, "bytes": len(d), "sha256": hashlib.sha256(d).hexdigest()} for p,d in files.items()
    ]}, indent=2))


if __name__ == "__main__":
    main()
