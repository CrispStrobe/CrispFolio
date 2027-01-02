"""Build, Dart-verify, and publish stand-off AlignmentExchangeDocument packs to cstr/crispfolio-sources."""
import argparse
import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path

REPO = "cstr/crispfolio-sources"
DATE = "2027-01-02"
PLAN = "https://github.com/CrispStrobe/CrispFolio/blob/main/PLAN.md"
PAIRS_FILE = Path(__file__).with_name("standoff_alignment_pairs.json")


def sha(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


def run(cmd: list[str]) -> str:
    print("+", " ".join(cmd), flush=True)
    proc = subprocess.run(cmd, check=True, text=True, capture_output=True)
    if proc.stdout.strip():
        print(proc.stdout.strip(), flush=True)
    if proc.stderr.strip():
        print(proc.stderr.strip(), file=sys.stderr, flush=True)
    return proc.stdout.strip()


def _build_dataset_index_tsv(out_tsv: Path) -> Path:
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import build_dataset_index as bdi
    from huggingface_hub import HfApi

    api = HfApi(token=os.environ.get("HF_TOKEN"))
    rev = api.repo_info(REPO, repo_type="dataset").sha
    authors, works, variants, sources = (
        bdi.dataset_rows(rev, t) for t in ("authors", "works", "variants", "sources")
    )
    reader = bdi.reader_rows(bdi.ROOT / "packages/folio_import/lib/src/works")
    extra = bdi.additional_reader_rows(authors, works, sources, variants, reader, rev)
    lines = [f"{col}\t{row}" for col, row in extra if col == "dataset-etext"]
    out_tsv.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Built dataset-etext index ({len(lines)} rows at HF {rev[:8]}) -> {out_tsv}", flush=True)
    return out_tsv


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--pairs", type=Path, default=PAIRS_FILE)
    ap.add_argument("--work-dir", type=Path, default=Path("/tmp/crispfolio-standoff"))
    ap.add_argument("--encoder", default="e5", choices=("auto", "none", "labse", "e5", "bge-m3"))
    ap.add_argument("--only", help="Comma-separated subset of pair IDs to run")
    ap.add_argument("--dataset-index", type=Path, help="Optional dataset-etext TSV index")
    ap.add_argument("--lane", default="PAIR-07", help="Roadmap lane label for HF commit & audit receipt")
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()

    pairs = json.loads(args.pairs.read_text(encoding="utf-8"))
    if args.only:
        wanted = {x.strip() for x in args.only.split(",") if x.strip()}
        pairs = [p for p in pairs if p["id"] in wanted]

    work_dir: Path = args.work_dir
    cache_dir = work_dir / "http_cache"
    exports_dir = work_dir / "exports"
    out_dir = work_dir / "alignments"
    for d in (cache_dir, exports_dir, out_dir):
        d.mkdir(parents=True, exist_ok=True)

    needs_dataset_index = any(
        p["sourceId"].startswith("dataset-etext.") or p["targetId"].startswith("dataset-etext.")
        for p in pairs
    )
    dataset_index_path: Path | None = args.dataset_index
    if needs_dataset_index and dataset_index_path is None:
        dataset_index_path = _build_dataset_index_tsv(work_dir / "dataset_etext_index.tsv")
    ds_args = ["--dataset-index", str(dataset_index_path)] if dataset_index_path else []

    # 0. Compile Dart pack exporter/verifier AOT once (eliminates 30x JIT startup overhead)
    exporter_bin = work_dir / "export_pack_tokens"
    run(["dart", "compile", "exe", "tool/export_pack_tokens.dart", "-o", str(exporter_bin)])

    # 1. Export philosophical terminology registry once
    terms_path = work_dir / "terms.json"
    run([str(exporter_bin), "export-terms", str(terms_path)])

    # 2. Export all distinct CrispFolio packs once
    exported: dict[str, Path] = {}
    for p in pairs:
        for wid in (p["sourceId"], p["targetId"]):
            if wid in exported:
                continue
            out_json = exports_dir / f"{wid.replace('/', '_')}.json"
            run([
                str(exporter_bin),
                "export", wid, str(out_json),
                "--cache-dir", str(cache_dir),
                *ds_args,
            ])
            exported[wid] = out_json

    # 3. Load terminology & dense encoder ONCE, align each pair, and verify all 4 reader views in Dart
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import align_eckhart_cusa
    import align_pair
    import gzip

    terms = align_pair.TerminologyIndex(terms_path)
    encoder = align_pair.DenseEncoder(args.encoder)
    print(f"Loaded encoder={encoder.model_id} (enabled={encoder.enabled})", flush=True)

    results = []
    files_to_upload: dict[str, bytes] = {}
    for p in pairs:
        pid = p["id"]
        align_path = out_dir / f"{pid}.align.json.gz"
        receipt_path = out_dir / f"{pid}.receipt.json"
        print(f"Aligning {pid} ({p['sourceId']} <-> {p['targetId']})...", flush=True)
        src_data = json.loads(exported[p["sourceId"]].read_text(encoding="utf-8"))
        tgt_data = json.loads(exported[p["targetId"]].read_text(encoding="utf-8"))
        anchors = None
        if p.get("anchorMode"):
            anchors = align_eckhart_cusa.build_concordance_anchors(
                src_data, tgt_data, p["anchorMode"]
            )
            print(f"  anchorMode={p['anchorMode']}: {len(anchors)} concordance sections", flush=True)
            if not anchors:
                raise RuntimeError(f"Zero concordance anchors found for {pid} ({p['anchorMode']})")
        doc, receipt = align_pair.align_packs(
            src_data, tgt_data, terms, encoder, anchored_sections=anchors
        )
        if anchors is not None:
            receipt["anchorMode"] = p["anchorMode"]
            receipt["anchoredSections"] = len(anchors)
        payload = json.dumps(doc, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
        raw_bytes = gzip.compress(payload, compresslevel=6, mtime=0)
        align_path.write_bytes(raw_bytes)
        receipt["bytes"] = len(raw_bytes)
        receipt["sha256"] = sha(raw_bytes)
        receipt_path.write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(json.dumps(receipt, ensure_ascii=False), flush=True)

        verify_out = run([
            str(exporter_bin),
            "verify", p["sourceId"], p["targetId"], str(align_path),
            "--cache-dir", str(cache_dir),
            *ds_args,
        ])
        verify_json = json.loads(verify_out.splitlines()[-1])
        repo_path = f"alignments/{pid}.align.json.gz"
        files_to_upload[repo_path] = raw_bytes
        results.append({
            "id": pid,
            "author": p["author"],
            "work": p["work"],
            "sourceId": p["sourceId"],
            "targetId": p["targetId"],
            "path": repo_path,
            "bytes": len(raw_bytes),
            "sha256": sha(raw_bytes),
            "alignReceipt": receipt,
            "dartVerify": verify_json,
        })

    if not args.publish:
        print(json.dumps({"published": False, "count": len(results), "results": results}, ensure_ascii=False, indent=2))
        return

    import time
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError

    api = HfApi(token=os.environ["HF_TOKEN"])

    def remote(path: str, revision: str) -> bytes:
        return Path(
            hf_hub_download(REPO, path, repo_type="dataset", revision=revision, token=api.token)
        ).read_bytes()

    index_path = "alignments/index.json"
    commit = None
    audit_path = ""
    upload_map: dict[str, bytes] = {}
    backoffs = [8, 15, 25, 40, 60]
    for attempt in range(len(backoffs) + 1):
        parent = api.repo_info(REPO, repo_type="dataset").sha
        existing_files = set(api.list_repo_files(REPO, repo_type="dataset", revision=parent))

        # Merge into alignments/index.json (append/update by pair id)
        existing_index: dict[str, dict] = {}
        if index_path in existing_files:
            prev = json.loads(remote(index_path, parent).decode("utf-8"))
            for entry in prev.get("alignments", []):
                existing_index[entry["id"]] = entry

        for r in results:
            existing_index[r["id"]] = {
                "id": r["id"],
                "author": r["author"],
                "work": r["work"],
                "sourceId": r["sourceId"],
                "targetId": r["targetId"],
                "sourceLanguage": r["alignReceipt"]["sourceLanguage"],
                "targetLanguage": r["alignReceipt"]["targetLanguage"],
                "path": r["path"],
                "bytes": r["bytes"],
                "sha256": r["sha256"],
                "encoder": r["alignReceipt"]["encoder"],
                "paragraphUnitsAligned": r["alignReceipt"]["paragraphUnitsAligned"],
                "sentenceUnitsAligned": r["alignReceipt"]["sentenceUnitsAligned"],
                "wordLinksTotal": r["alignReceipt"]["wordLinksTotal"],
                "wordLinksSure": r["alignReceipt"]["wordLinksSure"],
                "terminologyAnchorHits": r["alignReceipt"]["terminologyAnchorHits"],
                "updated": DATE,
            }

        index_doc = {
            "schemaVersion": 1,
            "updated": DATE,
            "alignments": [existing_index[k] for k in sorted(existing_index)],
        }
        index_raw = (json.dumps(index_doc, ensure_ascii=False, indent=2) + "\n").encode("utf-8")

        audit = {
            "plan": PLAN,
            "lane": args.lane,
            "date": DATE,
            "parent": parent,
            "encoder": args.encoder,
            "count": len(results),
            "pairs": results,
        }
        audit_raw = (json.dumps(audit, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
        audit_path = f"audit/standoff-alignments-{sha(audit_raw)[:16]}.json"

        upload_map = dict(files_to_upload)
        upload_map[index_path] = index_raw
        upload_map[audit_path] = audit_raw

        ops = [
            CommitOperationAdd(path_in_repo=path, path_or_fileobj=raw)
            for path, raw in upload_map.items()
        ]
        try:
            commit = api.create_commit(
                repo_id=REPO,
                repo_type="dataset",
                revision="main",
                parent_commit=parent,
                operations=ops,
                commit_message=f"{args.lane}: publish {len(results)} verified 4-level stand-off alignments ({args.encoder})",
            )
            break
        except HfHubHTTPError as exc:
            status = getattr(getattr(exc, "response", None), "status_code", None)
            if status in (409, 412, 502, 503, 504) and attempt < len(backoffs):
                delay = backoffs[attempt]
                print(
                    f"HF commit returned HTTP {status} (attempt {attempt + 1}); retrying in {delay}s...",
                    flush=True,
                )
                time.sleep(delay)
                continue
            raise

    assert commit is not None
    print("Committed HF revision:", commit.oid, "audit:", audit_path, flush=True)

    # Read-back SHA-256 verification for every uploaded file
    for path, expected_raw in upload_map.items():
        actual = remote(path, commit.oid)
        if sha(actual) != sha(expected_raw):
            raise RuntimeError(f"read-back SHA-256 mismatch for {path}")
    print("Verified HF revision:", commit.oid, "audit:", audit_path, flush=True)
    for r in results:
        print(
            f"ALIGNED\t{r['id']}\t{r['path']}\t{r['bytes']}\t{r['sha256']}\t"
            f"p={r['alignReceipt']['paragraphUnitsAligned']}\ts={r['alignReceipt']['sentenceUnitsAligned']}\t"
            f"w={r['alignReceipt']['wordLinksTotal']}(sure={r['alignReceipt']['wordLinksSure']})",
            flush=True,
        )


if __name__ == "__main__":
    main()
