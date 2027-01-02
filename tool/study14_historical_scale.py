"""Prepare nested, real historical CoNLL-U workloads from verified UD release blobs."""
import argparse
from contextlib import ExitStack
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import urllib.request

MANIFEST = Path(__file__).resolve().parents[1] / "docs/research/study14-historical-inputs.json"
SCALES = (100_000, 1_000_000)


def sha256(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def verify_blob(path, expected):
    digest = hashlib.sha1(f"blob {path.stat().st_size}\0".encode())
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(chunk)
    if digest.hexdigest() != expected:
        raise ValueError(f"Git blob digest differs: {path}")


def download_sources(spec, cache):
    cache.mkdir(parents=True, exist_ok=True)
    records = []
    for source in spec["sources"]:
        for item in source["files"]:
            url = f'https://raw.githubusercontent.com/{source["repository"]}/{source["revision"]}/{item["path"]}'
            path = cache / item["path"]
            if not path.exists():
                tmp = path.with_suffix(".partial")
                try:
                    with urllib.request.urlopen(url, timeout=180) as response, tmp.open("wb") as target:
                        for chunk in iter(lambda: response.read(1024 * 1024), b""):
                            target.write(chunk)
                    tmp.replace(path)
                finally:
                    tmp.unlink(missing_ok=True)
            verify_blob(path, item["blob_sha1"])
            records.append({
                "id": f'{source["prefix"]}-{item["split"]}',
                "treebank": source["prefix"], "language": source["language"],
                "licence": source["licence"], "url": url, "revision": source["revision"],
                "blob_sha1": item["blob_sha1"], "sha256": sha256(path),
                "file": item["path"],
            })
    if len({x["id"] for x in records}) != len(records):
        raise ValueError("Duplicate source IDs")
    return records


def sentence(block, ref):
    rows = []
    hits = 0
    for line in block:
        if line.startswith("#"):
            continue
        row = line.split("\t")
        if len(row) != 10:
            raise ValueError(f"Malformed CoNLL-U token in {ref}")
        if "-" in row[0] or "." in row[0]:
            continue
        if not row[0].isdigit() or row[0] != str(len(rows) + 1):
            raise ValueError(f"Nonconsecutive basic token IDs: {ref}")
        if row[1] in ("", "_"):
            raise ValueError(f"Missing basic token form in {ref}")
        rows.append(line)
        if row[3] == "VERB" and any(
            x.startswith("Tense=") and "Past" in x[6:].split(",") for x in row[5].split("|")
        ):
            hits += 1
    if not rows:
        raise ValueError(f"No basic tokens in {ref}")
    return f"# sent_id = {ref}\n" + "\n".join(rows) + "\n\n", len(rows), hits


def sentences(path, source_id):
    block, ordinal = [], 0
    with path.open(encoding="utf-8") as f:
        for line in f:
            if line.strip():
                block.append(line.rstrip("\r\n"))
            elif block:
                ordinal += 1
                yield sentence(block, f"{source_id}.{ordinal}")
                block = []
        if block:
            yield sentence(block, f"{source_id}.{ordinal + 1}")


def select(records, cache, out, scales=SCALES):
    # Round-robin across treebanks; within each, preserve release file and sentence order.
    grouped = defaultdict(list)
    for record in records:
        grouped[record["treebank"]].append(record)

    def stream(files):
        for record in files:
            for body, n, hits in sentences(cache / record["file"], record["id"]):
                yield record, body, n, hits

    active = [iter(stream(files)) for files in grouped.values()]
    states = {scale: {"tokens": 0, "passages": 0, "expected_hits": 0, "packs": {}}
              for scale in scales}
    with ExitStack() as stack:
        writers = {}
        while active and any(s["tokens"] < k for k, s in states.items()):
            for it in list(active):
                try:
                    record, body, n, hits = next(it)
                except StopIteration:
                    active.remove(it)
                    continue
                for scale, state in states.items():
                    if state["tokens"] >= scale:
                        continue
                    key = (scale, record["id"])
                    path = out / str(scale) / (record["id"] + ".conllu")
                    if key not in writers:
                        path.parent.mkdir(parents=True, exist_ok=True)
                        writers[key] = stack.enter_context(path.open("w", encoding="utf-8"))
                        state["packs"][record["id"]] = {
                            **record, "sample_file": path.name, "tokens": 0, "passages": 0,
                        }
                    writers[key].write(body)
                    pack = state["packs"][record["id"]]
                    pack["tokens"] += n
                    pack["passages"] += 1
                    state["tokens"] += n
                    state["passages"] += 1
                    state["expected_hits"] += hits
    for scale, state in states.items():
        if state["tokens"] < scale:
            raise ValueError(f"Actual source exhausted at {state['tokens']} / {scale} tokens")
        if state["expected_hits"] <= 0 or len({p["treebank"] for p in state["packs"].values()}) < 2:
            raise ValueError("Scale requires real morphology hits and multiple treebanks")
        packs = list(state["packs"].values())
        for pack in packs:
            pack["sample_sha256"] = sha256(out / str(scale) / pack["sample_file"])
        receipt = {
            "requested_tokens": scale, "actual_tokens": state["tokens"],
            "passages": state["passages"], "expected_hits": state["expected_hits"],
            "query": "pos=VERB & feat.Tense=Past",
            "selection": "Nested round-robin complete basic CoNLL-U sentences, no synthetic padding",
            "scope": "Distinct UD source-file packs, not a proof of independent bibliographic works",
            "packs": packs,
        }
        (out / str(scale) / "inputs.json").write_text(json.dumps(receipt, indent=2) + "\n")
        print(f'{scale}: {state["tokens"]} historical tokens, {state["expected_hits"]} expected hits, '
              f'{len(packs)} source-file packs')


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("out", type=Path)
    p.add_argument("--cache", type=Path)
    args = p.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    spec = json.loads(MANIFEST.read_text())
    cache = args.cache or args.out / "cache"
    select(download_sources(spec, cache), cache, args.out)
