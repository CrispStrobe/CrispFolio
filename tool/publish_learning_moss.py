"""Publish only the specifically reviewed CC BY-NC Moss reading witness."""
import argparse
import hashlib
import html
import json
import os
from pathlib import Path
import re
import urllib.request

REGISTRY = Path(__file__).with_name("learning_moss_source.json")
BASE = "learning/tier-b/moss-first-greek-reader"
REPO = "cstr/crispfolio-sources"


def extract(raw, meta):
    if meta["licence"] != "CC-BY-NC-4.0" or meta["tier"] != "B":
        raise ValueError("Unreviewed source rights")
    git_blob = hashlib.sha1(f"blob {len(raw)}\0".encode() + raw).hexdigest()
    if git_blob != meta["source_blob"]:
        raise ValueError("Upstream blob differs from reviewed source")
    content = raw.decode("utf-8")
    if "<dd>CC BY-NC 4.0</dd>" not in content:
        raise ValueError("Unexpected licence")
    sections = re.findall(r'<section class="blk" id="s(\d+)">(.*?)</section>', content, re.S)
    rows, headings = [], []
    for section, block in sections:
        heading = html.unescape(re.search(r"<h2>(.*?)</h2>", block, re.S)[1])
        sub = re.search(r'<p class="sub">(.*?)</p>', block, re.S)
        if sub:
            heading += " · " + html.unescape(sub[1])
        headings.append({"section": section, "heading": heading})
        for line, text in re.findall(
            r'<div class="ln" id="l(\d+)"><a class="num(?: ghost)?" href="#l\1">\1</a>'
            r'<span class="t">(.*?)</span></div>', block, re.S
        ):
            text = html.unescape(text)
            if int(line) != len(rows) + 1 or not text.strip() or any(c in text for c in "<\t\r\n"):
                raise ValueError(f"Unexpected line {line}")
            rows.append(f"{section}.{line}\t{text}\n")
    payload = "".join(rows).encode("utf-8")
    if (len(rows), len(headings), len(payload), hashlib.sha256(payload).hexdigest()) != (
        meta["lines"], meta["sections"], meta["tsv_bytes"], meta["tsv_sha256"]
    ):
        raise ValueError("Extracted reading differs from independently checked payload")
    return {
        f"{BASE}/readings.tsv": payload,
        f"{BASE}/headings.json": (json.dumps(headings, ensure_ascii=False, indent=2) + "\n").encode(),
        f"{BASE}/source.json": (json.dumps(meta, ensure_ascii=False, indent=2) + "\n").encode(),
    }


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, help="Reuse reviewed source bytes")
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    meta = json.loads(REGISTRY.read_text())
    url = meta["source"].replace("https://github.com/", "https://raw.githubusercontent.com/").replace("/blob/", "/")
    if args.source:
        raw = args.source.read_bytes()
    else:
        with urllib.request.urlopen(url, timeout=60) as response:
            raw = response.read(500_001)
    if len(raw) > 500_000:
        raise ValueError("Unexpected source size")
    files = extract(raw, meta)
    print("Validated", meta["lines"], "lines;", meta["sections"], "sections;", meta["tsv_sha256"])
    if not args.publish:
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
                                   operations=missing, commit_message="Moss readings — CC BY-NC 4.0, Tier B")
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
