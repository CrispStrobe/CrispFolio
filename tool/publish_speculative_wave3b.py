"""Publish PAIR-03 Wave 3B speculative philosophy witnesses to cstr/crispfolio-sources, append-only."""
import argparse
import hashlib
import html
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
REGISTRY = Path(__file__).with_name("speculative_wave3b.json")
UA = {"User-Agent": "CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio; scholarly corpus)"}
CC = "CC-BY-SA-4.0"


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


def _strip_div_class(raw_html: str, class_substr: str) -> str:
    """Remove balanced <div ...class="...class_substr...">...</div> blocks."""
    out = []
    i = 0
    n = len(raw_html)
    pat = re.compile(
        r'<div\b[^>]*class="[^"]*' + re.escape(class_substr) + r'[^"]*"[^>]*>',
        re.I,
    )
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
            if tm.group(0).startswith("</"):
                depth -= 1
            else:
                depth += 1
            pos = tm.end()
        i = pos
    return "".join(out)


def clean_wikisource_html(raw_html: str) -> str:
    """Deterministically extract clean reading text from MediaWiki parsed HTML."""
    h = raw_html
    for cls in (
        "ws-header",
        "headertemplate",
        "header_notes",
        "gen_header",
        "navigation",
        "navbox",
        "noprint",
        "mw-editsection",
        "ws-noexport",
        "toc",
        "catlinks",
        "printfooter",
        "license",
        "titulus",
        "bandeau",
        "entete",
        "pied-de-page",
        "references",
    ):
        h = _strip_div_class(h, cls)
    h = re.sub(r"<(style|script|table)[^>]*>.*?</\1>", "", h, flags=re.S | re.I)
    h = re.sub(r'<ol[^>]*class="[^"]*references[^"]*"[^>]*>.*?</ol>', "", h, flags=re.S | re.I)
    h = re.sub(
        r'<span[^>]*class="[^"]*(?:pagenum|mw-editsection|ws-noexport|reference)[^"]*"[^>]*>.*?</span>',
        "",
        h,
        flags=re.S | re.I,
    )
    h = re.sub(r"<sup[^>]*>.*?</sup>", "", h, flags=re.S | re.I)
    h = re.sub(r"<br\s*/?>", "\n", h, flags=re.I)
    h = re.sub(r"</(p|div|h[1-6]|li|tr|blockquote)>", "\n\n", h, flags=re.I)
    h = re.sub(r"<[^>]+>", "", h)
    txt = html.unescape(h).replace("\xa0", " ")
    cleaned_lines = []
    for ln in txt.splitlines():
        s = re.sub(r"[ \t]+", " ", ln).strip()
        if s.lower() in (
            "←",
            "→",
            "↑",
            "↓",
            "epub mobi pdf rtf txt",
            "edit",
            "recensere",
            "modifier",
            "bearbeiten",
            "επεξεργασία",
            "عدل",
        ):
            continue
        cleaned_lines.append(s)
    # Strip trailing empty "Notes" heading left over after stripping reference lists
    while cleaned_lines and cleaned_lines[-1] in ("", "Notes", "References", "Footnotes", "Notae"):
        cleaned_lines.pop()
    txt = "\n".join(cleaned_lines)
    txt = re.sub(r"\n{3,}", "\n\n", txt).strip()
    return txt


def fetch_wikisource_work(d: dict, cache: Path | None) -> tuple[dict, bytes | None, str | None]:
    try:
        if cache is not None:
            path = cache / f"{d['id']}.txt"
            if not path.exists():
                return d, None, f"missing cached file {path.name}"
            payload = path.read_bytes()
        else:
            site = d["site"]
            parts = []
            for page in d["pages"]:
                time.sleep(0.75)
                if page.get("revid"):
                    u = (
                        f"https://{site}/w/api.php?action=parse&oldid={page['revid']}"
                        "&prop=text|revid&formatversion=2&format=json"
                    )
                else:
                    u = (
                        f"https://{site}/w/api.php?action=parse&page={quote(page['title'])}"
                        "&prop=text|revid&formatversion=2&format=json"
                    )
                parsed = json.loads(http_get(u).decode("utf-8"))["parse"]
                if page.get("revid") and str(parsed["revid"]) != str(page["revid"]):
                    raise ValueError(
                        f"revid mismatch on {page['title']}: got {parsed['revid']} expected {page['revid']}"
                    )
                cleaned = clean_wikisource_html(parsed["text"])
                if not cleaned:
                    raise ValueError(f"empty cleaned text on {page['title']}")
                parts.append(cleaned)
            payload = ("\n\n\n".join(parts) + "\n").encode("utf-8")

        if d.get("clean_bytes") and len(payload) != d["clean_bytes"]:
            raise ValueError(f"byte-length mismatch: got {len(payload)} expected {d['clean_bytes']}")
        if d.get("clean_sha256") and sha(payload) != d["clean_sha256"]:
            raise ValueError(f"SHA-256 mismatch: got {sha(payload)} expected {d['clean_sha256']}")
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
    ap.add_argument("--lane", default="PAIR-03-Wave-3B")
    ap.add_argument("--audit-prefix", default="speculative-wave3b")
    ap.add_argument(
        "--commit-summary",
        default="PAIR-03 Wave 3B: publish {count} proofread speculative philosophy texts",
    )
    ap.add_argument("--cached", type=Path)
    ap.add_argument("--inventory", type=Path)
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()

    candidates = json.loads(args.registry.read_text(encoding="utf-8"))

    # Fetch all candidates BEFORE acquiring HF parent commit (avoids stale parent_commit 409/412)
    results = [fetch_wikisource_work(d, args.cached) for d in candidates]

    if args.publish:
        from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
        from huggingface_hub.errors import HfHubHTTPError

        api = HfApi(token=os.environ["HF_TOKEN"])

        def remote(path: str, revision: str) -> bytes:
            return Path(
                hf_hub_download(REPO, path, repo_type="dataset", revision=revision, token=api.token)
            ).read_bytes()
    else:
        if not args.inventory or not args.cached:
            ap.error("dry run requires --inventory and --cached")

        def remote(path: str, revision: str) -> bytes:
            return (args.inventory / path).read_bytes()

    paths = {t: f"catalog/{t}.jsonl" for t in ("authors", "works", "sources", "variants", "translations")}
    paths["manifest"] = "manifest.jsonl"

    def build_commit_bundle(parent: str, existing_files: set[str]) -> tuple[dict[str, bytes], list[dict], list[dict], list[dict], str]:
        original = {t: remote(p, parent) for t, p in paths.items()}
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

        for d, payload, err in results:
            if err or payload is None:
                held.append({"candidate": d["id"], "source": d["meta_url"], "reason": err})
                continue
            digest = sha(payload)
            aid = d["author"]
            wslug = d["work"]
            wid = f"{aid}/{wslug}"
            sid = d["source_slug"]
            source_id = f"{wid}/{sid}"
            lang = d["language"]
            vslug = d["variant_slug"]
            vid = f"{source_id}/{vslug}"
            dest = f"authors/{aid}/works/{wslug}/{sid}/{vslug}.txt"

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
                    publisher="wikisource",
                    licence=CC,
                    credit=d["credit"],
                    source_url=d["meta_url"],
                    directory=f"authors/{aid}/works/{wslug}/{sid}",
                    format="text/plain",
                    language=lang,
                    tier="B",
                    rights_basis=d["rights_basis"],
                    quality="proofread-wikisource",
                    translator=d.get("translator"),
                    pages=d["pages"],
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
                    format="text/plain",
                    role=d["role"],
                    bytes=len(payload),
                    sha256=digest,
                    licence=CC,
                    tier="B",
                    credit=d["credit"],
                    source_url=d["meta_url"],
                    rights_basis=d["rights_basis"],
                    quality="proofread-wikisource",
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
                        licence=CC,
                        tier="B",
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
                    format="text/plain",
                    role=d["role"],
                    bytes=len(payload),
                    sha256=digest,
                    licence=CC,
                    tier="B",
                    credit=d["credit"],
                    source_url=d["meta_url"],
                )
            )
            new_files[dest] = payload
            added.append(dict(id=d["id"], variant_id=vid, path=dest, bytes=len(payload), sha256=digest, tier="B", licence=CC))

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
            plan=PLAN,
            lane=args.lane,
            date=DATE,
            parent=parent,
            added=added,
            skipped=skipped,
            held=held,
            manifest_before=len(tables["manifest"]),
            manifest_after=len(tables["manifest"]) + len(new_rows["manifest"]),
        )
        audit_raw = (json.dumps(audit, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
        audit_path = f"audit/{args.audit_prefix}-{sha(audit_raw)[:16]}.json"
        upload_map[audit_path] = audit_raw
        return upload_map, added, skipped, held, audit_path

    if not args.publish:
        upload_map, added, skipped, held, audit_path = build_commit_bundle("local-audit", set())
        print(json.dumps({"published": False, "added": len(added), "skipped": len(skipped), "held": held, "audit_path": audit_path}, ensure_ascii=False, indent=2))
        return

    commit = None
    audit_path = ""
    upload_map: dict[str, bytes] = {}
    added: list[dict] = []
    skipped: list[dict] = []
    held: list[dict] = []
    backoffs = [8, 15, 25, 40, 60]
    for attempt in range(len(backoffs) + 1):
        parent = api.repo_info(REPO, repo_type="dataset").sha
        existing_files = set(api.list_repo_files(REPO, repo_type="dataset", revision=parent))
        upload_map, added, skipped, held, audit_path = build_commit_bundle(parent, existing_files)
        if not added:
            print(json.dumps({"published": False, "reason": "nothing new to add", "skipped": skipped, "held": held}, ensure_ascii=False, indent=2))
            return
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
                commit_message=args.commit_summary.format(count=len(added)),
            )
            break
        except HfHubHTTPError as exc:
            status = getattr(getattr(exc, "response", None), "status_code", None)
            if status in (409, 412, 502, 503, 504) and attempt < len(backoffs):
                delay = backoffs[attempt]
                print(f"HF commit returned HTTP {status} (attempt {attempt + 1}); retrying in {delay}s...", flush=True)
                time.sleep(delay)
                continue
            raise

    assert commit is not None
    print("Committed HF revision:", commit.oid, "audit:", audit_path, flush=True)
    for path, expected_raw in upload_map.items():
        actual = remote(path, commit.oid)
        if sha(actual) != sha(expected_raw):
            raise RuntimeError(f"read-back SHA-256 mismatch for {path}")
    print("Verified HF revision:", commit.oid, "audit:", audit_path, flush=True)
    for row in added:
        print(f"ADDED\t{row['id']}\t{row['path']}\t{row['bytes']}\t{row['sha256']}", flush=True)


if __name__ == "__main__":
    main()
