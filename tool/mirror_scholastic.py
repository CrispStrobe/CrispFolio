"""Publish the scholastic print supplement independently of the large codex jobs."""
import argparse
import json
import os
from pathlib import Path

import mirror_medieval_texts as mirror

REGISTRY = Path(__file__).with_name("medieval_scholastic.json")


def missing_rows(rows, existing, variants):
    missing = []
    for row in rows:
        expected = mirror.records(row)["variants"]
        previous = variants.get(expected["id"])
        if previous is not None and previous != expected:
            raise ValueError("catalogue conflict: " + row["path"])
        if previous is None or row["path"] not in existing:
            missing.append(row)
    return missing


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--publish", action="store_true")
    parser.add_argument("--missing-only", action="store_true")
    args = parser.parse_args()
    if not args.missing_only:
        return mirror.process(REGISTRY, args.output, args.publish)
    from huggingface_hub import HfApi, hf_hub_download
    token = os.environ["HF_TOKEN"]
    api = HfApi(token=token)
    revision = api.repo_info(mirror.REPO, repo_type="dataset").sha
    existing = set(api.list_repo_files(mirror.REPO, repo_type="dataset", revision=revision))
    index = hf_hub_download(mirror.REPO, "catalog/variants.jsonl", repo_type="dataset",
                            revision=revision, token=token)
    doc = json.loads(REGISTRY.read_bytes())
    if doc["images"] or doc.get("documents"):
        raise ValueError("incremental publication supports OCR only")
    rows = missing_rows(doc["texts"], existing, mirror.load_jsonl(Path(index).read_bytes()))
    for row in rows:
        mirror.acquire(row, args.output)
    if rows and args.publish:
        batch = dict(texts=rows, images=[])
        mirror.publish(batch, args.output, json.dumps(batch, ensure_ascii=False).encode())
    print("New or incomplete OCR records:", len(rows))


if __name__ == "__main__":
    main()
