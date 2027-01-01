#!/usr/bin/env python3
"""Rights-verified acquisition & append-only HF publisher for Eckhart & Cusa (EC-03).

Fetches, verifies rights and OCR cleanliness, and publishes append-only to
cstr/crispfolio-sources with immutable audit receipts and SHA-256 read-back
verification. Also publishes the CC0-1.0 Eckhart multi-edition concordance
(tool/eckhart_concordance.json).
"""
from __future__ import annotations

import argparse
import hashlib
import html
import json
import os
import re
import time
from pathlib import Path
from typing import Any
from urllib.parse import quote
from urllib.request import Request, urlopen

from tool.segment_eckhart_cusa import ocr_cleanliness_metrics

ROOT = Path(__file__).resolve().parents[1]
REPO = "cstr/crispfolio-sources"
DATE = "2027-01-01"
PLAN = "https://github.com/CrispStrobe/CrispFolio/blob/main/PLAN.md"
REGISTRY = Path(__file__).with_name("eckhart_cusa_sources.json")
CONCORDANCE_SRC = Path(__file__).with_name("eckhart_concordance.json")
MANUSCRIPTS_SRC = Path(__file__).with_name("eckhart_cusa_manuscripts.json")
UA = {"User-Agent": "CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio; scholarly corpus)"}


def sha256_bytes(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


def http_get(url: str) -> bytes:
    err: Exception | None = None
    for attempt in range(4):
        try:
            with urlopen(Request(url, headers=UA), timeout=180) as r:
                return r.read()
        except Exception as exc:
            err = exc
            if getattr(exc, "code", None) in (401, 403, 404):
                break
            if attempt < 3:
                time.sleep(2 ** (attempt + 1))
    assert err is not None
    raise err


def _strip_div_class(raw_html: str, class_substr: str) -> str:
    out: list[str] = []
    i = 0
    n = len(raw_html)
    pat = re.compile(r'<div\b[^>]*class="[^"]*' + re.escape(class_substr) + r'[^"]*"[^>]*>', re.I)
    tag_pat = re.compile(r"</?div\b[^>]*>", re.I)
    while i < n:
        m = pat.search(raw_html, i)
        if not m:
            out.append(raw_html[i:])
            break
        out.append(raw_html[i : m.start()])
        depth = 1
        pos = m.end()
        while depth > 0 and pos < n:
            tm = tag_pat.search(raw_html, pos)
            if not tm:
                pos = n
                break
            depth += -1 if tm.group(0).startswith("</") else 1
            pos = tm.end()
        i = pos
    return "".join(out)


def clean_wikisource_html(raw_html: str) -> str:
    h = raw_html
    for cls in ("ws-header", "headertemplate", "header_notes", "gen_header", "navigation", "noprint", "catlinks", "printfooter", "mw-editsection"):
        h = _strip_div_class(h, cls)
    h = re.sub(r"<style[^>]*>.*?</style>", "", h, flags=re.S | re.I)
    h = re.sub(r"<script[^>]*>.*?</script>", "", h, flags=re.S | re.I)
    h = re.sub(r"<table[^>]*class=\"[^\"]*(?:headertemplate|ws-header|navbox)[^\"]*\"[^>]*>.*?</table>", "", h, flags=re.S | re.I)
    h = re.sub(r"<span[^>]*class=\"[^\"]*(?:mw-editsection|pagenum)[^\"]*\"[^>]*>.*?</span>", "", h, flags=re.S | re.I)
    h = re.sub(r"<br\s*/?>", "\n", h, flags=re.I)
    h = re.sub(r"</(?:p|div|h[1-6]|li|tr|blockquote)>", "\n\n", h, flags=re.I)
    h = re.sub(r"<[^>]+>", "", h)
    h = html.unescape(h)
    lines = [re.sub(r"[ \t]+", " ", l).strip() for l in h.splitlines()]
    text = "\n".join(lines)
    text = re.sub(r"\n{3,}", "\n\n", text).strip()
    return text


def extract_section_by_markers(text: str, start_marker: str, end_marker: str | None = None, tail_chars: int = 0) -> str:
    idx = text.find(start_marker)
    if idx == -1:
        # Fallback case-insensitive search
        m = re.search(re.escape(start_marker), text, re.I)
        if not m:
            raise ValueError(f"start marker not found: {start_marker!r}")
        idx = m.start()
    if end_marker:
        end_idx = text.find(end_marker, idx + len(start_marker))
        if end_idx == -1:
            m2 = re.search(re.escape(end_marker), text[idx + len(start_marker):], re.I)
            if not m2:
                raise ValueError(f"end marker not found: {end_marker!r}")
            end_idx = idx + len(start_marker) + m2.start()
        return text[idx : min(len(text), end_idx + tail_chars)].strip()
    return text[idx:].strip()


def fetch_candidate(d: dict[str, Any]) -> tuple[dict[str, Any], bytes | None, dict[str, Any] | None, str | None]:
    provider = d["provider"]
    try:
        if provider == "wikisource":
            site = d["site"]
            parts: list[str] = []
            resolved_pages: list[dict[str, Any]] = []
            for p in d["pages"]:
                u = (
                    f"https://{site}/w/api.php?action=parse&page={quote(p['title'])}"
                    "&prop=text|revid&formatversion=2&format=json"
                )
                parsed = json.loads(http_get(u).decode("utf-8"))["parse"]
                if p.get("revid") and str(parsed["revid"]) != str(p["revid"]):
                    raise ValueError(f"revid mismatch on {p['title']}: got {parsed['revid']} expected {p['revid']}")
                cleaned = clean_wikisource_html(parsed["text"])
                if not cleaned:
                    raise ValueError(f"empty text on {p['title']}")
                parts.append(cleaned)
                resolved_pages.append({"title": p["title"], "revid": parsed["revid"]})
            payload = ("\n\n\n".join(parts) + "\n").encode("utf-8")
            metrics = ocr_cleanliness_metrics(payload.decode("utf-8"))
            meta = {"resolved_pages": resolved_pages, "metrics": metrics}
        elif provider == "eebo-tcp":
            raw = http_get(d["url"])
            text_head = raw[:12000].decode("utf-8", errors="replace")
            if "<TEI" not in text_head and "<ETS" not in text_head:
                raise ValueError("EEBO-TCP payload does not look like TEI XML")
            if "publicdomain/zero/1.0" not in text_head and "CC0" not in text_head:
                # Double-check README for CC0 waiver
                readme = http_get(f"https://raw.githubusercontent.com/textcreationpartnership/{d['tcp_id']}/master/README.md").decode("utf-8", errors="replace")
                if "CC0 1.0" not in readme and "publicdomain/zero/1.0" not in readme:
                    raise ValueError("EEBO-TCP CC0 1.0 waiver not confirmed")
            payload = raw
            meta = {"tcp_id": d["tcp_id"], "verified_cc0": True}
        elif provider == "ia-txt":
            ident = d["ia_identifier"]
            md = json.loads(http_get(f"https://archive.org/metadata/{ident}").decode("utf-8")).get("metadata", {})
            if md.get("access-restricted-item") in (True, "true"):
                raise ValueError(f"IA item {ident} is access-restricted")
            raw = http_get(f"https://archive.org/download/{ident}/{quote(d['ia_file'])}")
            txt = raw.decode("utf-8", errors="replace")
            if d.get("extract_marker_start"):
                txt = extract_section_by_markers(
                    txt,
                    d["extract_marker_start"],
                    d.get("extract_marker_end"),
                    int(d.get("extract_tail_chars", 0)),
                )
            metrics = ocr_cleanliness_metrics(txt)
            if metrics["needs_reocr"]:
                raise ValueError(
                    f"OCR quality gate rejected {ident}: alpha={metrics['alpha_ratio']}, "
                    f"suspicious={metrics['suspicious_token_ratio']}"
                )
            payload = (txt.strip() + "\n").encode("utf-8")
            meta = {"ia_identifier": ident, "ia_file": d["ia_file"], "metrics": metrics}
        else:
            raise ValueError(f"unsupported provider: {provider}")

        if len(payload) < 500:
            raise ValueError(f"payload unexpectedly short ({len(payload)} bytes)")
        print(f"Verified {d['id']}: {len(payload):,} bytes | sha256={sha256_bytes(payload)[:16]}", flush=True)
        return d, payload, meta, None
    except Exception as exc:
        print(f"Held {d['id']}: {exc}", flush=True)
        return d, None, None, str(exc)[:400]


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--registry", type=Path, default=REGISTRY)
    ap.add_argument("--publish", action="store_true", help="Commit append-only to cstr/crispfolio-sources")
    ap.add_argument("--dry-run", action="store_true", help="Fetch and validate locally without HF upload")
    args = ap.parse_args()

    candidates = json.loads(args.registry.read_text(encoding="utf-8"))
    results = [fetch_candidate(d) for d in candidates]

    concordance_bytes = CONCORDANCE_SRC.read_bytes() if CONCORDANCE_SRC.exists() else None
    manuscripts_bytes = MANUSCRIPTS_SRC.read_bytes() if MANUSCRIPTS_SRC.exists() else None

    if not args.publish:
        summary = {
            "published": False,
            "verified": [
                {"id": d["id"], "bytes": len(p), "sha256": sha256_bytes(p), "tier": d["tier"], "licence": d["licence"], "meta": m}
                for d, p, m, e in results if p is not None and not e
            ],
            "held": [{"id": d["id"], "reason": e} for d, p, m, e in results if e or p is None],
            "concordance_bytes": len(concordance_bytes) if concordance_bytes else 0,
            "manuscripts_bytes": len(manuscripts_bytes) if manuscripts_bytes else 0,
        }
        print(json.dumps(summary, ensure_ascii=False, indent=2))
        return

    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError

    api = HfApi(token=os.environ["HF_TOKEN"])

    def remote(path: str, revision: str) -> bytes:
        return Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision, token=api.token)).read_bytes()

    paths = {t: f"catalog/{t}.jsonl" for t in ("authors", "works", "sources", "variants", "translations")}
    paths["manifest"] = "manifest.jsonl"

    def build_commit_bundle(parent: str, existing_files: set[str]):
        original = {t: remote(p, parent) for t, p in paths.items()}
        tables = {t: [json.loads(line) for line in raw.splitlines() if line.strip()] for t, raw in original.items()}
        by = {t: {r["id"]: r for r in rows if "id" in r} for t, rows in tables.items()}
        existing_hash = {r.get("sha256"): r for r in tables["variants"] if r.get("sha256")}
        existing_download = {r.get("source_url"): r for r in tables["variants"] if r.get("source_url")}

        new_rows: dict[str, list[dict[str, Any]]] = {t: [] for t in tables}
        new_files: dict[str, bytes] = {}
        added: list[dict[str, Any]] = []
        held: list[dict[str, Any]] = []
        skipped: list[dict[str, Any]] = []

        def add(table: str, row: dict[str, Any]) -> dict[str, Any]:
            if row["id"] in by[table]:
                return by[table][row["id"]]
            by[table][row["id"]] = row
            new_rows[table].append(row)
            return row

        for d, payload, meta, err in results:
            if err or payload is None:
                held.append({"candidate": d["id"], "source": d["meta_url"], "reason": err})
                continue
            digest = sha256_bytes(payload)
            aid = d["author"]
            wslug = d["work"]
            wid = f"{aid}/{wslug}"
            sid = d["source_slug"]
            source_id = f"{wid}/{sid}"
            lang = d["language"]
            vslug = d["variant_slug"]
            vid = f"{source_id}/{vslug}"
            ext = d.get("ext", "txt")
            dest = f"authors/{aid}/works/{wslug}/{sid}/{vslug}.{ext}"

            if digest in existing_hash:
                skipped.append({"candidate": d["id"], "existing_id": existing_hash[digest]["id"], "reason": "identical SHA-256"})
                continue
            if vid in by["variants"] or dest in existing_files or d["meta_url"] in existing_download:
                held.append({"candidate": d["id"], "source": d["meta_url"], "reason": "existing ID/path/URL with different bytes; no overwrite"})
                continue
            if aid not in by["authors"]:
                held.append({"candidate": d["id"], "reason": f"unknown canonical author {aid}"})
                continue

            author = by["authors"][aid]
            work = add("works", dict(id=wid, author=aid, work=wslug, title=d["title"], directory=f"authors/{aid}/works/{wslug}"))
            add(
                "sources",
                dict(
                    id=source_id,
                    author=aid,
                    work=wslug,
                    source=sid,
                    title=d["edition"],
                    edition=d["edition"],
                    publisher=d["provider"],
                    licence=d["licence"],
                    credit=d["credit"],
                    source_url=d["meta_url"],
                    directory=f"authors/{aid}/works/{wslug}/{sid}",
                    format=d["format"],
                    language=lang,
                    tier=d["tier"],
                    rights_basis=d["rights_basis"],
                    quality=d["quality"],
                    translator=d.get("translator"),
                ),
            )
            add(
                "variants",
                dict(
                    id=vid,
                    author=aid,
                    work=wslug,
                    source=sid,
                    variant=vslug,
                    path=dest,
                    language=lang,
                    format=d["format"],
                    role=d["role"],
                    bytes=len(payload),
                    sha256=digest,
                    licence=d["licence"],
                    tier=d["tier"],
                    credit=d["credit"],
                    source_url=d["meta_url"],
                    rights_basis=d["rights_basis"],
                    quality=d["quality"],
                    translator=d.get("translator"),
                ),
            )
            if d["role"] == "translation":
                add(
                    "translations",
                    dict(
                        id=vid,
                        author=aid,
                        work=wslug,
                        source=sid,
                        variant=vslug,
                        path=dest,
                        language=lang,
                        translator=d.get("translator"),
                        licence=d["licence"],
                        tier=d["tier"],
                        credit=d["credit"],
                        source_url=d["meta_url"],
                    ),
                )
            new_rows["manifest"].append(
                dict(
                    path=dest,
                    author=aid,
                    author_name=author["name"],
                    work=wslug,
                    work_title=work["title"],
                    source=sid,
                    variant=vslug,
                    language=lang,
                    format=d["format"],
                    role=d["role"],
                    bytes=len(payload),
                    sha256=digest,
                    licence=d["licence"],
                    tier=d["tier"],
                    credit=d["credit"],
                    source_url=d["meta_url"],
                )
            )
            new_files[dest] = payload
            added.append(dict(id=d["id"], variant_id=vid, path=dest, bytes=len(payload), sha256=digest, tier=d["tier"], licence=d["licence"]))

        # Also publish CC0-1.0 Eckhart multi-edition concordance & IIIF manuscript registry JSONs
        conc_dest = "authors/meister-eckhart/concordance/eckhart-concordance-v1.json"
        if concordance_bytes and conc_dest not in existing_files:
            new_files[conc_dest] = concordance_bytes
        ms_dest = "registries/eckhart-cusa-manuscripts-v1.json"
        if manuscripts_bytes and ms_dest not in existing_files:
            new_files[ms_dest] = manuscripts_bytes

        upload_map = dict(new_files)
        for t, rows in new_rows.items():
            if not rows:
                continue
            prefix = original[t]
            if prefix and not prefix.endswith(b"\n"):
                prefix += b"\n"
            appended = "".join(json.dumps(r, ensure_ascii=False) + "\n" for r in rows).encode("utf-8")
            upload_map[paths[t]] = prefix + appended

        audit = dict(
            schema="crispfolio.audit.v1",
            lane="EC-01/EC-03/EC-04",
            date=DATE,
            plan=PLAN,
            parent_commit=parent,
            added=added,
            skipped=skipped,
            held=held,
            concordance_path=conc_dest if conc_dest in new_files else None,
            manuscripts_registry_path=ms_dest if ms_dest in new_files else None,
            manifest_before=len(tables["manifest"]),
            manifest_after=len(tables["manifest"]) + len(new_rows["manifest"]),
        )
        audit_raw = (json.dumps(audit, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
        audit_path = f"audit/eckhart-cusa-wave1-{sha256_bytes(audit_raw)[:16]}.json"
        upload_map[audit_path] = audit_raw
        return upload_map, added, skipped, held, audit_path

    commit = None
    audit_path = ""
    upload_map: dict[str, bytes] = {}
    added: list[dict[str, Any]] = []
    backoffs = [8, 15, 25, 40, 60]
    for attempt in range(len(backoffs) + 1):
        parent = api.repo_info(REPO, repo_type="dataset").sha
        existing_files = set(api.list_repo_files(REPO, repo_type="dataset", revision=parent))
        upload_map, added, skipped, held, audit_path = build_commit_bundle(parent, existing_files)
        if not added and not any(k in upload_map for k in ("authors/meister-eckhart/concordance/eckhart-concordance-v1.json", "registries/eckhart-cusa-manuscripts-v1.json")):
            print(json.dumps({"published": False, "reason": "nothing new to add", "skipped": skipped, "held": held}, ensure_ascii=False, indent=2))
            return
        ops = [CommitOperationAdd(path_in_repo=path, path_or_fileobj=raw) for path, raw in upload_map.items()]
        try:
            commit = api.create_commit(
                repo_id=REPO,
                repo_type="dataset",
                revision="main",
                parent_commit=parent,
                operations=ops,
                commit_message=f"EC-01/EC-03/EC-04 Wave 1: publish {len(added)} cleared Meister Eckhart & Nicholas of Cusa works + concordance + IIIF manuscript registry",
            )
            break
        except HfHubHTTPError as exc:
            status = getattr(getattr(exc, "response", None), "status_code", None)
            if status in (409, 412, 502, 503, 504) and attempt < len(backoffs):
                delay = backoffs[attempt]
                print(f"HF HTTP {status} (attempt {attempt + 1}); retrying in {delay}s...", flush=True)
                time.sleep(delay)
                continue
            raise

    assert commit is not None
    print("Committed HF revision:", commit.oid, "audit:", audit_path, flush=True)
    for path, expected_raw in upload_map.items():
        actual = remote(path, commit.oid)
        if sha256_bytes(actual) != sha256_bytes(expected_raw):
            raise RuntimeError(f"read-back SHA-256 mismatch for {path}")
    print("Verified HF revision:", commit.oid, "audit:", audit_path, flush=True)
    for row in added:
        print(f"ADDED\t{row['id']}\t{row['path']}\t{row['bytes']}\t{row['sha256']}\t{row['tier']}\t{row['licence']}", flush=True)


if __name__ == "__main__":
    main()
