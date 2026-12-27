import base64
import gzip
import hashlib
import json
import os
from pathlib import Path
from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download

repo = "cstr/crispfolio-sources"
folder = "church/cic1917"
data = gzip.decompress(base64.b64decode(Path("cic1917.gz.b64").read_bytes()))
digest = "d029f98ab0fd95d53f9bbccf76eec94b5f76e16d4dc1c4e909e2a892fdff7b5a"
if hashlib.sha256(data).hexdigest() != digest or len(data.splitlines()) != 2414:
    raise ValueError("Invalid canon export")
for n, line in enumerate(data.splitlines(), 1):
    row = json.loads(line)
    if row["canon"] != n or not row["text"].strip():
        raise ValueError(n)
credit = f"""# Codex iuris canonici (1917)

Historical Latin statutes, five books and 2,414 canons. Not current law.
Tier A, public domain for the historical Latin text only.

Source witness: P. Antonio Atzeni, Textus sine fontium annotatione, Rome 2007,
www.internetsv.info, [Internet Archive](https://archive.org/details/cic-1917)
(Public Domain Mark 1.0).
CIC1917.pdf SHA-256 2718054267d61841cdae23830938ab4dd94db3f0cd8a4782f71491580ade01a8.

Embedded text extracted with Poppler from [CIC1917.pdf](https://archive.org/download/cic-1917/CIC1917.pdf). Front matter, running matter and
page images omitted. Whitespace normalized. Each row gives the canon,
book, starting PDF page, preceding heading if any, and Latin body.
Check transcription against print. No translations or apparatus.

canons.jsonl SHA-256 {digest}
"""
files = {folder+"/canons.jsonl": data, folder+"/README.md": credit.encode()}
api = HfApi(token=os.environ["HF_TOKEN"])
args = dict(repo_id=repo, repo_type="dataset")
for attempt in range(3):
    parent = api.repo_info(**args).sha
    ops = []
    for path, content in files.items():
        if api.file_exists(**args, filename=path, revision=parent):
            if Path(hf_hub_download(**args, filename=path, revision=parent)).read_bytes() != content:
                raise ValueError("Conflicting existing file: " + path)
        else:
            ops.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=content))
    if not ops:
        commit = parent
        break
    try:
        commit = api.create_commit(**args, operations=ops, parent_commit=parent,
            commit_message="Add the Latin 1917 Code by canon with source and page references").oid
        break
    except Exception as exc:
        if attempt == 2 or getattr(getattr(exc, "response", None), "status_code", None) not in (409, 412):
            raise
for path, content in files.items():
    fetched = hf_hub_download(**args, filename=path, revision=commit, force_download=True)
    if Path(fetched).read_bytes() != content:
        raise ValueError("Readback mismatch: " + path)
print("Verified 2414 canons and provenance at", commit)
