#!/usr/bin/env python3
"""Build (and optionally push) CrispFolio's cleared-text Hugging Face dataset.

    python3 tool/aggregate_hf.py --update-hashes
    python3 tool/aggregate_hf.py
    python3 tool/aggregate_hf.py --push

The audit is tool/hf_clearance.json. Only items with "mirror": true are
downloaded and written; the rest stay in audit/clearance.json for transparency.
Bulky output goes to build/hf-crispfolio-sources by default (ignored by git);
pass --output /Volumes/PortableSSD/CrispFolio/hf/crispfolio-sources to use the
external drive.
"""
from __future__ import annotations

import argparse
import hashlib
import html.parser
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_REGISTRY = os.path.join(ROOT, "tool", "hf_clearance.json")
DEFAULT_OUTPUT = os.path.join(ROOT, "build", "hf-crispfolio-sources")
DEFAULT_CACHE = os.path.join(ROOT, "build", "hf-source-cache")
USER_AGENT = "CrispFolio-source-audit/1.0 (https://github.com/CrispStrobe/CrispFolio)"


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def safe_url(url: str) -> str:
    # Keep already-escaped URLs and query delimiters; quote spaces and non-ASCII.
    return urllib.parse.quote(url, safe=":/?&=#%+~@!$'()*,;[]")


def download(url: str, path: str, tries: int = 3) -> None:
    """Download url to path, atomically, with a few retries."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    last: Exception | None = None
    for attempt in range(1, tries + 1):
        try:
            req = urllib.request.Request(safe_url(url), headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=180) as r, open(path + ".part", "wb") as f:
                shutil.copyfileobj(r, f, 1024 * 1024)
            os.replace(path + ".part", path)
            return
        except Exception as e:  # noqa: BLE001 - report all download failures
            last = e
            part = path + ".part"
            if os.path.exists(part):
                os.unlink(part)
            if attempt < tries:
                print(f"  retry {attempt}/{tries - 1}: {e}", file=sys.stderr)
                time.sleep(2 * attempt)
    raise RuntimeError(f"could not download {url}: {last}")


def get_source(item: dict, cache: str, update_hashes: bool) -> tuple[str, str, int]:
    """Return (cache path, sha256, bytes) for a mirrored item."""
    src = item["source"]
    url = src["download_url"]
    kind = src["kind"]
    suffix = ".epub" if kind == "bkv_epub" else ".txt"
    cached = os.path.join(cache, re.sub(r"[^A-Za-z0-9_.-]", "_", item["id"]) + suffix)
    expected = src.get("sha256")
    if os.path.exists(cached):
        got = sha256_file(cached)
        if expected and got != expected:
            print(f"  cached hash mismatch for {item['id']}; downloading again", file=sys.stderr)
            os.unlink(cached)
    if not os.path.exists(cached):
        print(f"  downloading {item['id']} ...", flush=True)
        download(url, cached)
    got = sha256_file(cached)
    size = os.path.getsize(cached)
    if expected and got != expected:
        raise RuntimeError(f"source hash mismatch for {item['id']}: expected {expected}, got {got}")
    if update_hashes:
        src["sha256"] = got
        src["bytes"] = size
    return cached, got, size


class _XHTMLText(html.parser.HTMLParser):
    """Extract readable text from XHTML, one block per line."""

    SKIP = {"head", "script", "style", "title"}
    BLOCK = {"p", "div", "br", "li", "h1", "h2", "h3", "h4", "h5", "h6",
             "tr", "td", "th", "blockquote", "pre", "section", "article"}

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.parts: list[str] = []
        self.skip = 0

    def handle_starttag(self, tag: str, attrs) -> None:
        if tag in self.SKIP:
            self.skip += 1
        elif tag in self.BLOCK:
            self.parts.append("\n")

    def handle_endtag(self, tag: str) -> None:
        if tag in self.SKIP:
            self.skip = max(0, self.skip - 1)
        elif tag in self.BLOCK:
            self.parts.append("\n")

    def handle_data(self, data: str) -> None:
        if not self.skip:
            self.parts.append(data)


def _local(tag: str) -> str:
    return tag.rsplit("}", 1)[-1]


def epub_to_text(path: str, header: str) -> str:
    """Convert the BKV EPUB to plain text in spine order."""
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        opf_path = "EPUB/content.opf"
        try:
            container = ET.fromstring(z.read("META-INF/container.xml"))
            for el in container.iter():
                if _local(el.tag) == "rootfile" and el.attrib.get("full-path"):
                    opf_path = el.attrib["full-path"]
                    break
        except Exception:  # noqa: BLE001
            pass
        opf = ET.fromstring(z.read(opf_path))
        base = os.path.dirname(opf_path)
        manifest = {}
        for el in opf.iter():
            if _local(el.tag) == "item" and el.attrib.get("id") and el.attrib.get("href"):
                manifest[el.attrib["id"]] = el.attrib["href"]
        spine = []
        for el in opf.iter():
            if _local(el.tag) == "itemref" and el.attrib.get("idref"):
                href = manifest.get(el.attrib["idref"])
                if href:
                    spine.append(os.path.normpath(os.path.join(base, urllib.parse.unquote(href))))
        if not spine:
            spine = [n for n in names if n.lower().endswith((".xhtml", ".html", ".htm"))
                     and "nav" not in os.path.basename(n).lower()]
        chunks = [header]
        for name in spine:
            if name not in names:
                continue
            parser = _XHTMLText()
            parser.feed(z.read(name).decode("utf-8", "replace"))
            text = "".join(parser.parts)
            lines = [re.sub(r"[ \t]+", " ", ln).strip() for ln in text.splitlines()]
            text = "\n".join(x for x in lines if x).strip()
            if text:
                chunks.append(text)
        return "\n\n".join(chunks).rstrip() + "\n"


def write_item(item: dict, cached: str, out_root: str) -> dict:
    rel = item["mirror_path"]
    if not rel:
        raise RuntimeError(f"mirrored item {item['id']} has no mirror_path")
    dest = os.path.join(out_root, rel)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    if item["source"]["kind"] == "bkv_epub":
        header = (
            f"Source: Bibliothek der Kirchenväter, {item['source']['page_url']}\n"
            "Text converted from the BKV EPUB. The BKV asks users to name the source "
            "and report corrections back to the BKV.\n\n"
        )
        text = epub_to_text(cached, header)
        with open(dest, "w", encoding="utf-8") as f:
            f.write(text)
    else:
        shutil.copyfile(cached, dest)
    return {
        "file": rel,
        "sha256": sha256_file(dest),
        "bytes": os.path.getsize(dest),
    }


def md_escape(s: object) -> str:
    return str(s or "").replace("|", "\\|").replace("\n", " ")


def make_readme(registry: dict, manifest: list[dict], repo_id: str) -> str:
    mirrored = [m for m in manifest]
    items = registry["items"]
    skipped = [i for i in items if not i.get("mirror")]
    lines = [
        "---",
        "license: other",
        "pretty_name: CrispFolio cleared source texts",
        "language:",
        "- la",
        "- fr",
        "- de",
        "- en",
        "- enm",
        "tags:",
        "- medieval",
        "- classics",
        "- public-domain",
        "---",
        "",
        "# CrispFolio cleared source texts",
        "",
        "Audited, public-domain source texts selected for CrispFolio's downloadable packs and",
        "reading corpus. The machine-readable audit is in [`audit/clearance.json`](audit/clearance.json);",
        "the per-file inventory with SHA-256 checksums is in [`manifest.jsonl`](manifest.jsonl).",
        "",
        f"Dataset repository: `{repo_id}`. Audit date: {registry['metadata']['checked']}.",
        "",
        "## Rights summary",
        "",
        "- Every mirrored item is cleared as public domain in the US (published before 1931) and in the",
        "  EU/UK (life+70 or anonymous/corporate 70 years from publication expired).",
        "- Project Gutenberg e-texts are kept verbatim, including their Project Gutenberg License",
        "  header/footer; those files remain under the Project Gutenberg License as well as the",
        "  public-domain underlying text.",
        "- The two Bibliothek der Kirchenväter (BKV) texts are converted from the BKV EPUBs. BKV states",
        "  that its texts are free to use with a source note; attribution is retained in each file.",
        "- SCTA (CC BY-NC-SA 4.0), pending items with unknown translator/editor death dates, and",
        "  jurisdiction-limited items are **not** in this repository; see the audit table below.",
        "- This is a project clearance record, not legal advice; re-check before store distribution.",
        "",
        "## Mirrored files",
        "",
        "| Id | Author | Title | Lang | Edition / translator | Year | Source | File |",
        "|---|---|---|---|---|---|---|---|",
    ]
    for m in mirrored:
        ed = m["edition"]
        tr = ed.get("translator") or ed.get("editor") or ""
        if tr:
            edition = f"{tr} ({ed.get('publisher') or ''})".strip()
        else:
            edition = ed.get("publisher") or ed.get("edition") or ""
        lines.append(
            "| " + " | ".join(md_escape(x) for x in [
                m["id"], m["author"], m["title"], m["language"], edition,
                ed.get("year"), m["source"]["page_url"], f"`{m['file']}`",
            ]) + " |"
        )
    lines += [
        "",
        "## Quality and attribution notes",
        "",
        "- Archive.org files are OCR scans and are not proofread. German blackletter OCR in",
        "  `betrachtungen-1896` and `geistesuebungen-1903` is especially noisy; these are source",
        "  transcriptions, not clean reading editions.",
        "- Pseudo-Bonaventuran works are labelled in the manifest and audit: *Meditationes vitae",
        "  Christi* (English 1881, German 1896, French volume 1) and the *Mirrour* (excluded); the",
        "  *Psalter of the Blessed Virgin Mary* is marked as a traditional attribution.",
        "- BKV files have a short source header; everything else is the downloaded source file",
        "  unchanged.",
        "",
        "## Audited but not mirrored",
        "",
        "| Id | Status | Reason |",
        "|---|---|---|",
    ]
    for it in skipped:
        reason = it.get("mirror_reason") or it.get("notes") or ""
        lines.append("| " + " | ".join(md_escape(x) for x in [it["id"], it["status"], reason]) + " |")
    lines += [
        "",
        "## Rebuilding",
        "",
        "From the CrispFolio repository:",
        "",
        "```sh",
        "python3 tool/aggregate_hf.py --update-hashes   # refresh source hashes in the registry",
        "python3 tool/aggregate_hf.py                   # rebuild build/hf-crispfolio-sources",
        "python3 tool/aggregate_hf.py --push            # requires `hf auth login`",
        "```",
        "",
        "The builder verifies every source SHA-256 before writing the output and regenerates",
        "`manifest.jsonl`, `audit/clearance.json` and this README.",
        "",
    ]
    return "\n".join(lines)


def build(registry_path: str, output: str, cache: str, repo_id: str | None, update_hashes: bool) -> list[dict]:
    with open(registry_path, encoding="utf-8") as f:
        registry = json.load(f)
    items = registry["items"]
    repo_id = repo_id or registry["metadata"].get("hf_repo_default", "cstr/crispfolio-sources")
    os.makedirs(output, exist_ok=True)
    os.makedirs(cache, exist_ok=True)

    manifest = []
    for item in items:
        if not item.get("mirror"):
            continue
        if item.get("status") != "cleared":
            raise RuntimeError(f"mirror=true but status={item.get('status')!r} for {item['id']}")
        if not item["source"].get("download_url"):
            raise RuntimeError(f"mirrored item {item['id']} has no download_url")
        cached, src_hash, src_size = get_source(item, cache, update_hashes)
        written = write_item(item, cached, output)
        rec = {
            "id": item["id"],
            "author": item["author"],
            "attribution": item["attribution"],
            "title": item["title"],
            "language": item["language"],
            "works": item.get("works", []),
            "edition": item["edition"],
            "source": {
                "kind": item["source"]["kind"],
                "id": item["source"]["id"],
                "page_url": item["source"]["page_url"],
                "download_url": item["source"]["download_url"],
                "sha256": src_hash,
                "bytes": src_size,
            },
            "rights": item["rights"],
            "quality": item.get("quality", ""),
            "notes": item.get("notes", ""),
            "file": written["file"],
            "sha256": written["sha256"],
            "bytes": written["bytes"],
        }
        manifest.append(rec)
        print(f"  wrote {written['file']} ({written['bytes']:,} bytes)")

    # Copy the full audit (including pending/excluded items) for transparency.
    audit_dir = os.path.join(output, "audit")
    os.makedirs(audit_dir, exist_ok=True)
    with open(os.path.join(audit_dir, "clearance.json"), "w", encoding="utf-8") as f:
        json.dump(registry, f, ensure_ascii=False, indent=2)
        f.write("\n")
    with open(os.path.join(output, "manifest.jsonl"), "w", encoding="utf-8") as f:
        for rec in manifest:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")
    readme = make_readme(registry, manifest, repo_id)
    with open(os.path.join(output, "README.md"), "w", encoding="utf-8") as f:
        f.write(readme)
    if update_hashes:
        with open(registry_path, "w", encoding="utf-8") as f:
            json.dump(registry, f, ensure_ascii=False, indent=2)
            f.write("\n")
    print(f"Built {len(manifest)} mirrored files in {output}")
    return manifest


def push(output: str, repo_id: str, hf_cli: str | None) -> None:
    hf = hf_cli or os.environ.get("HF_CLI") or shutil.which("hf") or os.path.expanduser("~/miniconda3/bin/hf")
    if not os.path.exists(hf) and not shutil.which(hf):
        raise RuntimeError("Hugging Face CLI not found; install huggingface_hub or pass --hf-cli")
    who = subprocess.run([hf, "auth", "whoami"], capture_output=True, text=True)
    if who.returncode != 0:
        raise RuntimeError("Not logged in to Hugging Face. Run `hf auth login` first, then rerun with --push.")
    print("Creating/checking dataset repo", repo_id)
    subprocess.run([hf, "repos", "create", repo_id, "--repo-type", "dataset", "--exist-ok"], check=True)
    print("Uploading", output, "to", repo_id)
    subprocess.run([hf, "upload", repo_id, output, ".", "--repo-type", "dataset",
                    "--commit-message", "Update CrispFolio cleared source texts"], check=True)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--registry", default=DEFAULT_REGISTRY)
    ap.add_argument("--output", default=DEFAULT_OUTPUT)
    ap.add_argument("--cache", default=DEFAULT_CACHE)
    ap.add_argument("--repo-id", default=None)
    ap.add_argument("--update-hashes", action="store_true", help="write source sha256/bytes into the registry")
    ap.add_argument("--push", action="store_true", help="upload the built repo with the Hugging Face CLI")
    ap.add_argument("--hf-cli", default=None)
    args = ap.parse_args()

    # Default cache based on the output drive if --output is outside the repo.
    cache = args.cache
    if cache == DEFAULT_CACHE and not args.output.startswith(os.path.join(ROOT, "build")):
        parent = os.path.dirname(os.path.abspath(args.output))
        cache = os.path.join(parent, "hf-source-cache")

    manifest = build(args.registry, args.output, cache, args.repo_id, args.update_hashes)
    if args.update_hashes:
        print(f"Updated source hashes in {args.registry}")
    if args.push:
        repo_id = args.repo_id or json.load(open(args.registry, encoding="utf-8"))["metadata"]["hf_repo_default"]
        try:
            push(args.output, repo_id, args.hf_cli)
        except RuntimeError as e:
            print(f"Push failed: {e}", file=sys.stderr)
            return 1
    else:
        print("Not pushed. To publish after `hf auth login`: python3 tool/aggregate_hf.py --push")
    return 0


if __name__ == "__main__":
    sys.exit(main())
