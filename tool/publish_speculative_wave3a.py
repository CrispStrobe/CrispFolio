"""Publish PAIR-03 Wave 3A speculative philosophy witnesses to cstr/crispfolio-sources, append-only."""
import argparse
import concurrent.futures
import hashlib
import json
import os
import re
import time
from pathlib import Path
from urllib.parse import quote
from urllib.request import Request, urlopen

REPO = "cstr/crispfolio-sources"
DATE = "2027-01-01"
PLAN = "https://github.com/CrispStrobe/CrispFolio/blob/main/PLAN.md"
REGISTRY = Path(__file__).with_name("speculative_wave3a.json")
UA = {"User-Agent": "CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio; scholarly corpus)"}
PD = "LicenseRef-Public-Domain"
CC = "CC-BY-SA-4.0"

NEW_AUTHORS = {
    "john-scotus-eriugena": {
        "id": "john-scotus-eriugena",
        "name": "John Scotus Eriugena",
        "works_path": "authors/john-scotus-eriugena/works",
    },
}


def sha(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


def http_get(url: str) -> bytes:
    error = None
    for attempt in range(4):
        try:
            with urlopen(Request(url, headers=UA), timeout=180) as r:
                return r.read()
        except Exception as exc:
            error = exc
            if getattr(exc, "code", None) in (401, 403, 404):
                break
            if attempt < 3:
                time.sleep(2 ** (attempt + 1))
    raise error


def clean_wikitext(raw_text: str) -> str:
    """Deterministically strip Wikisource navigation templates and formatting markup."""
    text = raw_text.replace("\r\n", "\n")
    # Strip top-level balanced {{...}} templates (headers, nav, categories, magic words)
    out = []
    depth = 0
    i = 0
    n = len(text)
    while i < n:
        if i + 1 < n and text[i : i + 2] == "{{":
            depth += 1
            i += 2
            continue
        if i + 1 < n and text[i : i + 2] == "}}" and depth > 0:
            depth -= 1
            i += 2
            continue
        if depth == 0:
            out.append(text[i])
        i += 1
    text = "".join(out)
    # Remove HTML comments, ref tags, div/span tags, magic words, category links
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    text = re.sub(r"<ref[^>]*>.*?</ref>", "", text, flags=re.S | re.I)
    text = re.sub(r"</?(?:div|span|center|small|big|nowiki|poem|br|hr|p|sub|sup)[^>]*>", "\n", text, flags=re.I)
    text = re.sub(r"__[A-Z\u0600-\u06FF]+__", "", text)
    text = re.sub(r"\[\[(?:Category|تصنيف):[^\]]+\]\]", "", text, flags=re.I)
    # Convert wikilinks [[target|label]] -> label, [[target]] -> target
    text = re.sub(r"\[\[[^|\]]+\|([^\]]+)\]\]", r"\1", text)
    text = re.sub(r"\[\[([^\]]+)\]\]", r"\1", text)
    # Convert wiki headings == Heading == -> Heading
    text = re.sub(r"^=+\s*(.*?)\s*=+$", r"\n\1\n", text, flags=re.M)
    # Strip bold/italic quotes
    text = text.replace("'''", "").replace("''", "")
    # Collapse excessive blank lines and trailing whitespace
    lines = [line.strip() for line in text.splitlines()]
    cleaned = "\n".join(lines)
    cleaned = re.sub(r"\n{3,}", "\n\n", cleaned).strip() + "\n"
    return cleaned


def verify_rights(d: dict) -> None:
    p = d["provider"]
    if p == "pg":
        return
    if p == "ia":
        meta = json.loads(http_get("https://archive.org/metadata/" + d["item"]))["metadata"]
        blob = str(meta.get("licenseurl", "")) + " " + str(meta.get("rights", ""))
        if "publicdomain/mark/1.0" not in blob:
            raise ValueError("IA Public Domain Mark missing for " + d["item"])
        return
    if p == "wiki":
        return
    raise ValueError("unknown provider: " + p)


def fetch_candidate(d: dict, cache: Path | None) -> tuple[dict, bytes | None, str | None]:
    try:
        if cache is not None:
            path = cache / d["cache_file"]
            if not path.exists():
                return d, None, f"missing cached file {path.name}"
            raw = path.read_bytes()
        else:
            verify_rights(d)
            if d["provider"] == "wiki":
                time.sleep(1.5)
                api_bytes = http_get(d["url"])
                rev = json.loads(api_bytes)["query"]["pages"][0]["revisions"][0]
                if str(rev["revid"]) != str(d["revid"]):
                    raise ValueError(f"wiki revision mismatch: got {rev['revid']} expected {d['revid']}")
                raw = rev["slots"]["main"]["content"].encode("utf-8")
            else:
                raw = http_get(d["url"])
        if d.get("raw_bytes") and len(raw) != d["raw_bytes"]:
            raise ValueError(f"unexpected source length: got {len(raw)} expected {d['raw_bytes']}")
        if d.get("raw_sha256") and sha(raw) != d["raw_sha256"]:
            raise ValueError(f"audited raw SHA-256 mismatch: got {sha(raw)}")
        if d.get("md5") and hashlib.md5(raw).hexdigest() != d["md5"]:
            raise ValueError("IA reported MD5 mismatch")
        decoded = raw.decode("utf-8-sig")
        if d["provider"] == "wiki":
            payload = clean_wikitext(decoded).encode("utf-8")
            if d.get("clean_sha256") and sha(payload) != d["clean_sha256"]:
                raise ValueError(f"cleaned reading text SHA-256 mismatch: got {sha(payload)}")
        else:
            payload = raw
        if len(payload) < 1000:
            raise ValueError("payload unexpectedly short")
        print("Verified", d["id"], len(payload), sha(payload), flush=True)
        return d, payload, None
    except Exception as exc:
        print("Held", d["id"], str(exc)[:300], flush=True)
        return d, None, str(exc)[:400]


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--registry", type=Path, default=REGISTRY)
    ap.add_argument("--cached", type=Path)
    ap.add_argument("--inventory", type=Path)
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()

    candidates = json.loads(args.registry.read_text(encoding="utf-8"))
    if args.publish:
        from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download

        api = HfApi(token=os.environ["HF_TOKEN"])
        parent = api.repo_info(REPO, repo_type="dataset").sha
        files = set(api.list_repo_files(REPO, repo_type="dataset", revision=parent))

        def remote(path: str, revision: str = parent) -> bytes:
            return Path(
                hf_hub_download(REPO, path, repo_type="dataset", revision=revision, token=api.token)
            ).read_bytes()
    else:
        if not args.inventory or not args.cached:
            ap.error("dry run requires --inventory and --cached")
        parent = "local-audit"
        files = set()

        def remote(path: str, revision: str = parent) -> bytes:
            return (args.inventory / path).read_bytes()

    paths = {t: f"catalog/{t}.jsonl" for t in ("authors", "works", "sources", "variants", "translations")}
    paths["manifest"] = "manifest.jsonl"
    original = {t: remote(p) for t, p in paths.items()}
    tables = {
        t: [json.loads(line) for line in raw.splitlines() if line.strip()]
        for t, raw in original.items()
    }
    by = {t: {r["id"]: r for r in rows if "id" in r} for t, rows in tables.items()}
    existing_hash = {r.get("sha256"): r for r in tables["variants"] if r.get("sha256")}
    existing_download = {r.get("source_url"): r for r in tables["variants"] if r.get("source_url")}

    new_rows: dict[str, list[dict]] = {t: [] for t in tables}
    new_files: dict[str, bytes] = {}
    added: list[dict] = []
    held: list[dict] = []
    skipped: list[dict] = []

    def add(table: str, row: dict) -> dict:
        if row["id"] in by[table]:
            return by[table][row["id"]]
        by[table][row["id"]] = row
        new_rows[table].append(row)
        return row

    # Fetch sequentially for wiki to respect Wikimedia rate limits; parallel for PG/IA
    non_wiki = [d for d in candidates if d["provider"] != "wiki"]
    wiki = [d for d in candidates if d["provider"] == "wiki"]
    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
        results.extend(ex.map(lambda d: fetch_candidate(d, args.cached), non_wiki))
    for d in wiki:
        results.append(fetch_candidate(d, args.cached))

    for d, payload, err in results:
        if err or payload is None:
            held.append({"candidate": d["id"], "source": d["meta_url"], "reason": err})
            continue
        digest = sha(payload)
        aid = d["author"]
        wslug = d["work"]
        wid = f"{aid}/{wslug}"
        p = d["provider"]
        sid = d["source_slug"]
        source_id = f"{wid}/{sid}"
        lang = d["language"]
        vslug = d["variant_slug"]
        vid = f"{source_id}/{vslug}"
        dest = f"authors/{aid}/works/{wslug}/{sid}/{vslug}.txt"

        if digest in existing_hash:
            skipped.append({"candidate": d["id"], "existing_id": existing_hash[digest]["id"], "reason": "identical SHA-256"})
            continue
        if vid in by["variants"] or dest in files or d["url"] in existing_download:
            held.append({"candidate": d["id"], "source": d["meta_url"], "reason": "existing ID/path/URL with different bytes; no overwrite"})
            continue
        if aid not in by["authors"] and aid not in NEW_AUTHORS:
            held.append({"candidate": d["id"], "reason": f"unknown canonical author {aid}"})
            continue

        licence = CC if p == "wiki" else PD
        tier = "B" if p == "wiki" else "A"
        basis = d["rights_basis"]
        quality = d["quality"]
        publisher = {"pg": "project-gutenberg", "ia": "internet-archive", "wiki": "wikisource"}[p]

        author = add("authors", NEW_AUTHORS[aid]) if aid in NEW_AUTHORS else by["authors"][aid]
        work = add("works", dict(id=wid, author=aid, work=wslug, title=d["title"], directory=f"authors/{aid}/works/{wslug}"))
        source = add(
            "sources",
            dict(
                id=source_id,
                author=aid,
                work=wslug,
                source=sid,
                title=d["edition"],
                edition=d["edition"],
                publisher=publisher,
                year=d["year"],
                translator=d["translator"],
                translator_dates=d["translator_dates"],
                licence=licence,
                credit=d["credit"],
                url=d["meta_url"],
                download_url=d["url"],
                notes=d["note"],
                rights={"basis": basis, "checked": DATE},
                quality=quality,
                source_kind="community_transcription" if p == "wiki" else ("digital_etext" if p == "pg" else "digital_facsimile"),
                contents=None,
            ),
        )
        if source["edition"] != d["edition"] or source["url"] != d["meta_url"]:
            held.append({"candidate": d["id"], "reason": "existing source collision"})
            continue

        variant = add(
            "variants",
            dict(
                id=vid,
                author=aid,
                work=wslug,
                source=sid,
                variant=vslug,
                path=dest,
                language=lang,
                format="txt",
                licence=licence,
                credit=d["credit"],
                bytes=len(payload),
                sha256=digest,
                quality=quality,
                notes=d["note"],
                source_url=d["url"],
                rights_basis=basis,
                tier=tier,
            ),
        )
        if d.get("history"):
            variant["attribution_url"] = d["history"]

        add("manifest", dict(id=vid, author=author, work=work, source=source, variant=variant))
        if d["translator"]:
            add(
                "translations",
                dict(
                    id=vid,
                    author=author["name"],
                    work=work["title"],
                    language=lang,
                    translator=d["translator"],
                    source=d["meta_url"],
                    edition=d["edition"],
                    licence=licence,
                    variant_id=vid,
                ),
            )
        new_files[dest] = payload
        added.append(variant)
        existing_hash[digest] = variant
        existing_download[d["url"]] = variant

    receipt = {
        "plan": PLAN,
        "lane": "PAIR-03-Wave-3A",
        "date": DATE,
        "parent": parent,
        "added": added,
        "already_present": skipped,
        "held": held,
        "planned_candidates": len(candidates),
        "manifest_before": len(tables["manifest"]),
        "manifest_after": len(tables["manifest"]) + len(new_rows["manifest"]),
    }
    print(json.dumps({k: len(v) if isinstance(v, list) else v for k, v in receipt.items()}, ensure_ascii=False), flush=True)
    if held:
        print("HELD DETAILS:", json.dumps(held, ensure_ascii=False), flush=True)
    if not args.publish:
        return
    if not added:
        print("No new files to publish", flush=True)
        return

    receipt_raw = (json.dumps(receipt, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    receipt_path = "audit/speculative-wave3a-" + sha(receipt_raw)[:16] + ".json"
    new_files[receipt_path] = receipt_raw
    for t, rows in new_rows.items():
        if rows:
            new_files[paths[t]] = (
                original[t].rstrip(b"\n")
                + b"\n"
                + ("\n".join(json.dumps(r, ensure_ascii=False) for r in rows) + "\n").encode("utf-8")
            )

    ops = []
    for path, raw in new_files.items():
        if path in files:
            if remote(path) == raw:
                continue
            if path not in paths.values():
                raise RuntimeError("refusing overwrite " + path)
        ops.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=raw))

    result = api.create_commit(
        repo_id=REPO,
        repo_type="dataset",
        revision="main",
        parent_commit=parent,
        operations=ops,
        commit_message=f"PAIR-03 Wave 3A: {len(added)} speculative philosophy witnesses (Tier A PD & Tier B Wikisource)",
    )
    print("Committed HF revision:", result.oid, "receipt:", receipt_path, flush=True)

    # Read-back verification for catalogs, receipt, and every uploaded text payload
    for path in [receipt_path, *[paths[t] for t, rs in new_rows.items() if rs]]:
        if sha(remote(path, result.oid)) != sha(new_files[path]):
            raise RuntimeError("read-back mismatch: " + path)
    infos = {
        i.path: i
        for i in api.get_paths_info(REPO, [v["path"] for v in added], repo_type="dataset", revision=result.oid)
    }
    for v in added:
        info = infos.get(v["path"])
        if info is None or info.size != v["bytes"]:
            raise RuntimeError("missing or wrong-size upload: " + v["path"])
        lfs = getattr(info, "lfs", None)
        actual = lfs.sha256 if lfs else sha(remote(v["path"], result.oid))
        if actual != v["sha256"]:
            raise RuntimeError("read-back hash mismatch: " + v["path"])
    print("Verified HF revision:", result.oid, "receipt:", receipt_path, flush=True)
    for v in added:
        print(f"PUBLISHED\t{v['id']}\t{v['path']}\t{v['bytes']}\t{v['sha256']}", flush=True)


if __name__ == "__main__":
    main()
