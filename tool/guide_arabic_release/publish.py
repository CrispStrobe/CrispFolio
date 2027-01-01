"""Publish the pinned, complete Munk Arabic-script draft to CrispFolio Sources."""

import gzip
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import time
import xml.etree.ElementTree as ET

from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
from huggingface_hub.errors import HfHubHTTPError


ROOT = Path(__file__).parent
REPO = "cstr/crispfolio-sources"
PREFIX = "authors/moses-maimonides/works/guide-for-the-perplexed/munk-arabic-script-draft-20270101/"
NS = {"t": "http://www.tei-c.org/ns/1.0"}
FILES = ("ar-tei.xml", "ar.txt", "README.md", "coverage.json")


def unpack():
    tei = gzip.decompress((ROOT / "ar-tei.xml.gz").read_bytes())
    (ROOT / "ar-tei.xml").write_bytes(tei)
    document = ET.fromstring(tei)
    paragraphs = (
        f"[{div.attrib['n']}.{p.attrib['n']}]\n{p.text}"
        for div in document.findall(".//t:body/t:div", NS)
        for p in div.findall("t:p", NS)
    )
    (ROOT / "ar.txt").write_text("\n\n".join(paragraphs) + "\n", encoding="utf-8")


def verify():
    receipt = json.loads((ROOT / "coverage.json").read_bytes())
    for name, local in (("ar-tei.xml", "guide-arabic-draft.tei.xml"), ("ar.txt", "guide-arabic-draft.txt")):
        actual = (ROOT / name).read_bytes()
        expected = receipt["derivatives"][local]
        if len(actual) != expected["bytes"] or sha256(actual).hexdigest() != expected["sha256"]:
            raise ValueError(f"Digest or length mismatch for {name}")
    root = ET.parse(ROOT / "ar-tei.xml")
    refs = [
        f"{chapter.attrib['n']}.{p.attrib['n']}"
        for chapter in root.findall(".//t:body/t:div", NS)
        for p in chapter.findall("t:p", NS)
        if p.text and p.text.strip()
    ]
    text_refs = re.findall(r"^\[([A-Za-z0-9.]+)\]$", (ROOT / "ar.txt").read_text(encoding="utf-8"), re.MULTILINE)
    chapters = {ref.rsplit(".", 1)[0] for ref in refs if re.fullmatch(r"[IVX]+\.\d+\.\d+", ref)}
    if refs != text_refs or len(set(refs)) != 1454 or len(chapters) != 178 or receipt["missing"]:
        raise ValueError("Paragraph or chapter coverage failed")
    if receipt["status"] != "machine-draft":
        raise ValueError("Missing draft status")


def main():
    unpack()
    verify()
    token = os.environ["HF_TOKEN"]
    api = HfApi(token=token)
    for attempt in range(5):
        parent = api.repo_info(REPO, repo_type="dataset").sha
        try:
            result = api.create_commit(
                repo_id=REPO,
                repo_type="dataset",
                parent_commit=parent,
                operations=[
                    CommitOperationAdd(path_in_repo=PREFIX + name, path_or_fileobj=ROOT / name)
                    for name in FILES
                ],
                commit_message="Publish complete independent Munk Arabic-script reading draft",
            )
            break
        except HfHubHTTPError as error:
            if error.response.status_code not in (409, 412) or attempt == 4:
                raise
            time.sleep(2 * (attempt + 1))
    for name in FILES:
        path = hf_hub_download(REPO, PREFIX + name, repo_type="dataset", revision=result.oid, token=token)
        if Path(path).read_bytes() != (ROOT / name).read_bytes():
            raise ValueError(f"Remote verification failed for {name}")
    print(f"HF_GUIDE_REVISION={result.oid}")
    print(f"https://huggingface.co/datasets/{REPO}/resolve/{result.oid}/{PREFIX}ar-tei.xml")


if __name__ == "__main__":
    main()
