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
from huggingface_hub.utils import HfHubHTTPError


ROOT = Path(__file__).parent
REPO = "cstr/crispfolio-sources"
PREFIX = "authors/moses-maimonides/works/guide-for-the-perplexed/munk-arabic-script-draft-20270101/"
NS = {"t": "http://www.tei-c.org/ns/1.0"}
PACK = "guide-arabic-munk-draft.folio"
ALIGNMENT = "guide-munk-script.align.json.gz"
INDEX = "alignments/index.json"
FILES = ("ar-tei.xml", "ar.txt", "README.md", "coverage.json", PACK)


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
    (ROOT / PACK).write_bytes(gzip.decompress((ROOT / f"{PACK}.gz").read_bytes()))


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
    pack = (ROOT / PACK).read_bytes()
    if sha256(pack).hexdigest() != "57273c1c7c54c22de11147f188ae907770633b7afbf62ee6b625f049533de6ec":
        raise ValueError("Unexpected reader pack")
    alignment = json.loads(gzip.decompress((ROOT / ALIGNMENT).read_bytes()))
    if [pair["target"][0]["ref"] for pair in alignment["units"]] != refs:
        raise ValueError("The stand-off alignment does not cover the TEI anchors in order")
    provenance = alignment["provenance"]
    info = json.loads(pack[12:12 + int.from_bytes(pack[8:12], "little")])["info"]
    if (provenance["targetEditionId"], provenance["targetRevision"]) != (info["id"], info["revision"]):
        raise ValueError("Alignment and reader pack revisions differ")
    return provenance


def catalog_entry(provenance, payload):
    return {
        "id": "guide-munk-script",
        "author": "Moses Maimonides",
        "work": "Guide for the Perplexed",
        "sourceId": provenance["sourceEditionId"],
        "targetId": provenance["targetEditionId"],
        "sourceLanguage": provenance["sourceLanguage"],
        "targetLanguage": provenance["targetLanguage"],
        "path": f"alignments/{ALIGNMENT}",
        "bytes": len(payload),
        "sha256": sha256(payload).hexdigest(),
        "encoder": "inherited-source-anchor",
        "paragraphUnitsAligned": 1454,
        "sentenceUnitsAligned": 0,
        "wordLinksTotal": 0,
        "wordLinksSure": 0,
        "updated": "2027-01-01",
    }


def main():
    unpack()
    provenance = verify()
    token = os.environ["HF_TOKEN"]
    api = HfApi(token=token)
    alignment = (ROOT / ALIGNMENT).read_bytes()
    entry = catalog_entry(provenance, alignment)

    def remote(path, revision):
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision, token=token)).read_bytes()

    for attempt in range(5):
        parent = api.repo_info(REPO, repo_type="dataset").sha
        index = json.loads(remote(INDEX, parent))
        if index["schemaVersion"] != 1:
            raise ValueError("Unsupported stand-off catalog schema")
        entries = {item["id"]: item for item in index["alignments"]}
        entries[entry["id"]] = entry
        index["updated"] = max(index["updated"], entry["updated"])
        index["alignments"] = [entries[key] for key in sorted(entries)]
        uploads = {PREFIX + name: (ROOT / name).read_bytes() for name in FILES}
        uploads[entry["path"]] = alignment
        uploads[INDEX] = (json.dumps(index, ensure_ascii=False, indent=2) + "\n").encode()
        try:
            result = api.create_commit(
                repo_id=REPO,
                repo_type="dataset",
                parent_commit=parent,
                operations=[
                    CommitOperationAdd(path_in_repo=path, path_or_fileobj=payload)
                    for path, payload in uploads.items()
                ],
                commit_message="Publish Munk script-rendering pack and inherited paragraph alignment",
            )
            break
        except HfHubHTTPError as error:
            if error.response.status_code not in (409, 412) or attempt == 4:
                raise
            time.sleep(2 * (attempt + 1))
    for path, payload in uploads.items():
        if remote(path, result.oid) != payload:
            raise ValueError(f"Remote verification failed for {path}")
    print(f"HF_GUIDE_REVISION={result.oid}")
    print(f"https://huggingface.co/datasets/{REPO}/resolve/{result.oid}/{PREFIX}ar-tei.xml")


if __name__ == "__main__":
    main()
