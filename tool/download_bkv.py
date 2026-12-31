#!/usr/bin/env python3
"""Download texts from the Bibliothek der Kirchenväter (bkv.unifr.ch).

The script reads the works listing, visits every version page and downloads
the requested formats (DOCX, EPUB, RTF, PDF, Markdown).  Every HTTP request
(listing, version pages and files alike) waits at least --delay seconds
after the previous response, so the default 11 s satisfies the site's
Crawl-delay: 10.

Progress is resumable: the parsed page metadata and links are cached in
OUT/manifest.json, and files already present are skipped.  Re-running the
same command continues where it stopped.

Typical use:

    # EPUB only (what CrispFolio's importBkv expects), whole corpus
    python3 tool/download_bkv.py --out bkv-files --formats epub

    # All three formats
    python3 tool/download_bkv.py --out bkv-files --formats docx,epub,rtf

    # A small sample of real BKV works to compare the formats
    python3 tool/download_bkv.py --out bkv-sample --formats docx,epub,rtf \
        --match 'die-regel-des-hl-benedikt-bkv|erweis-der-apostolischen-verkundigung-bkv|kirchengeschichte-bkv-2'

    # Only one work / version (regex on the version URL)
    python3 tool/download_bkv.py --out bkv-files --formats epub --match cpl-1852
"""

from __future__ import annotations

import argparse
import hashlib
import html as html_lib
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

BASE = "https://bkv.unifr.ch"
WORKS_URL = f"{BASE}/de/works"
USER_AGENT = (
    "CrispFolio-BKV-download/1.0 (personal research download; "
    "respects the site's 10 s crawl delay)"
)
FORMATS = ("docx", "epub", "rtf", "pdf", "md")

VERSION_HREF = re.compile(
    r'href="(?:https?://bkv\.unifr\.ch)?/works/([^"/?#]+)/versions/([^"/?#]+)'
)
ANCHOR = re.compile(r'<a\b[^>]*\bhref="([^"]+)"[^>]*>(.*?)</a>', re.S | re.I)


def text_of(fragment: str) -> str:
    """Visible text of an HTML fragment, whitespace collapsed."""
    fragment = re.sub(r"<[^>]+>", " ", fragment)
    return re.sub(r"\s+", " ", html_lib.unescape(fragment)).strip()


def parse_versions(html_text: str) -> list[tuple[str, str, str]]:
    """Return [(version_url, work_slug, version_slug)] from the works page."""
    found: dict[str, tuple[str, str]] = {}
    for m in VERSION_HREF.finditer(html_text):
        work = html_lib.unescape(m.group(1))
        version = html_lib.unescape(m.group(2))
        url = f"{BASE}/works/{work}/versions/{version}"
        found.setdefault(url, (work, version))
    return [(url, work, version) for url, (work, version) in found.items()]


def file_url(href: str) -> str:
    """Absolute, percent-encoded URL for a link found in a version page."""
    parts = urllib.parse.urlsplit(urllib.parse.urljoin(BASE + "/", html_lib.unescape(href)))
    path = urllib.parse.quote(parts.path, safe="/%:@!$&'()*+,;=-._~")
    return urllib.parse.urlunsplit((parts.scheme, parts.netloc, path, parts.query, ""))


def parse_version_page(html_text: str) -> tuple[dict[str, dict[str, str]], dict[str, str | None]]:
    """Download links by format and bibliographic metadata from a version page."""
    links: dict[str, dict[str, str]] = {}
    for m in ANCHOR.finditer(html_text):
        href = html_lib.unescape(m.group(1))
        if "/related_files/" not in href:
            continue
        path = urllib.parse.urlsplit(href).path
        filename = urllib.parse.unquote(path.rsplit("/", 1)[-1])
        ext = filename.rsplit(".", 1)[-1].lower() if "." in filename else ""
        if ext not in FORMATS:
            continue
        links[ext] = {
            "url": file_url(href),
            "filename": filename,
            "label": text_of(m.group(2)),
        }

    def div_text(cls: str) -> str | None:
        m = re.search(
            r'<div\b[^>]*class="[^"]*\b' + re.escape(cls) + r'\b[^"]*"[^>]*>(.*?)</div>',
            html_text,
            re.S,
        )
        return text_of(m.group(1)) if m else None

    def after_h3(*headings: str) -> str | None:
        for heading in headings:
            m = re.search(
                r"<h3>\s*" + re.escape(heading) + r"\s*</h3>\s*<p>(.*?)</p>",
                html_text,
                re.S,
            )
            if m:
                return text_of(m.group(1))
        return None

    meta = {
        "author": div_text("author-info-header"),
        "work_title": div_text("work-info-header"),
        "version_title": div_text("version-info-header"),
        "bibliographic": after_h3(
            "Bibliographische Angabe", "Bibliographic reference", "Référence bibliographique"
        ),
    }
    return links, meta


class Gate:
    """Keeps at least `delay` seconds between the end of one request and the next."""

    def __init__(self, delay: float) -> None:
        self.delay = delay
        self.last_end = 0.0
        self.until = 0.0
        self.requests = 0

    def wait(self) -> None:
        if self.last_end:
            target = max(self.last_end + self.delay, self.until)
            pause = target - time.monotonic()
            if pause > 0:
                time.sleep(pause)

    def done(self) -> None:
        self.last_end = time.monotonic()
        self.requests += 1


def _retry_after(headers) -> float | None:
    value = headers.get("Retry-After") if headers else None
    if not value:
        return None
    try:
        return max(0.0, float(value))
    except ValueError:
        return None


def fetch_text(url: str, gate: Gate, timeout: float, retries: int, log) -> str | None:
    """Fetch a text page. Returns None on a permanent 404/410."""
    for attempt in range(retries + 1):
        gate.wait()
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                return resp.read().decode("utf-8", "replace")
        except urllib.error.HTTPError as e:
            if e.code in (404, 410):
                log(f"  not found ({e.code}): {url}")
                return None
            if e.code == 429:
                wait = _retry_after(e.headers)
                if wait:
                    gate.until = max(gate.until, time.monotonic() + wait)
            if attempt < retries:
                log(f"  error {e.code} on {url}; retrying ({attempt + 1}/{retries})")
            else:
                log(f"  giving up after {e.code} on {url}")
                return None
        except (urllib.error.URLError, TimeoutError, OSError) as e:
            if attempt < retries:
                log(f"  error {e} on {url}; retrying ({attempt + 1}/{retries})")
            else:
                log(f"  giving up on {url}: {e}")
                return None
        finally:
            gate.done()
    return None


def fetch_file(
    url: str, dest: Path, gate: Gate, timeout: float, retries: int, log
) -> tuple[int, str] | None:
    """Stream a file to dest atomically; return (bytes, sha256) or None."""
    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = dest.with_name(dest.name + ".part")
    for attempt in range(retries + 1):
        gate.wait()
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            digest = hashlib.sha256()
            size = 0
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                expected = resp.headers.get("Content-Length")
                with open(tmp, "wb") as f:
                    while True:
                        chunk = resp.read(1 << 16)
                        if not chunk:
                            break
                        f.write(chunk)
                        digest.update(chunk)
                        size += len(chunk)
            if expected and expected.isdigit() and int(expected) != size:
                raise IOError(f"short download ({size} of {expected} bytes)")
            os.replace(tmp, dest)
            return size, digest.hexdigest()
        except urllib.error.HTTPError as e:
            if tmp.exists():
                tmp.unlink()
            if e.code in (404, 410):
                log(f"  file not found ({e.code}): {url}")
                return None
            if e.code == 429:
                wait = _retry_after(e.headers)
                if wait:
                    gate.until = max(gate.until, time.monotonic() + wait)
            if attempt < retries:
                log(f"  error {e.code} on {url}; retrying ({attempt + 1}/{retries})")
            else:
                log(f"  giving up after {e.code} on {url}")
                return None
        except (urllib.error.URLError, TimeoutError, OSError, IOError) as e:
            if tmp.exists():
                tmp.unlink()
            if attempt < retries:
                log(f"  error {e} on {url}; retrying ({attempt + 1}/{retries})")
            else:
                log(f"  giving up on {url}: {e}")
                return None
        finally:
            gate.done()
    return None


def save_manifest(path: Path, manifest: dict) -> None:
    manifest["updated"] = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_text(json.dumps(manifest, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    os.replace(tmp, path)


def load_manifest(path: Path) -> dict:
    if not path.exists():
        return {"source": BASE, "versions": {}}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        raise SystemExit(f"Cannot read manifest {path}: {e}; move it away to start fresh.")
    if not isinstance(data.get("versions"), dict):
        raise SystemExit(f"Unexpected manifest format in {path}")
    return data


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--out", type=Path, default=Path("bkv-files"), help="output directory (default: bkv-files)")
    p.add_argument(
        "--formats",
        default="docx,epub,rtf",
        help="comma-separated formats: docx,epub,rtf,pdf,md (default: docx,epub,rtf)",
    )
    p.add_argument("--delay", type=float, default=11.0, help="seconds between requests (default: 11)")
    p.add_argument("--limit", type=int, default=0, help="process at most N versions (0 = all)")
    p.add_argument("--match", default="", help="only version URLs matching this regex")
    p.add_argument("--force", action="store_true", help="download again even if the file exists")
    p.add_argument("--rescan", action="store_true", help="fetch version pages again instead of using manifest links")
    p.add_argument("--timeout", type=float, default=180.0, help="HTTP timeout in seconds (default: 180)")
    p.add_argument("--retries", type=int, default=3, help="retries per request (default: 3)")
    args = p.parse_args(argv)

    formats = [f.strip().lower() for f in args.formats.split(",") if f.strip()]
    bad = [f for f in formats if f not in FORMATS]
    if bad:
        p.error(f"unknown format(s): {', '.join(bad)}; choose from {', '.join(FORMATS)}")
    if not formats:
        p.error("no formats given")
    if args.delay < 0:
        p.error("--delay must be non-negative")

    out: Path = args.out
    out.mkdir(parents=True, exist_ok=True)
    log_path = out / "download.log"

    def log(message: str) -> None:
        line = f"[{time.strftime('%Y-%m-%d %H:%M:%S')}] {message}"
        print(line, flush=True)
        with open(log_path, "a", encoding="utf-8") as f:
            f.write(line + "\n")

    manifest_path = out / "manifest.json"
    manifest = load_manifest(manifest_path)
    manifest["delay_seconds"] = args.delay
    gate = Gate(args.delay)

    log(f"Output: {out.resolve()}; formats: {', '.join(formats)}; delay: {args.delay:g} s")

    # Reuse a cached version list if present; otherwise fetch the works page.
    if manifest.get("version_list"):
        versions = manifest["version_list"]
    else:
        log(f"Fetching works listing: {WORKS_URL}")
        listing = fetch_text(WORKS_URL, gate, args.timeout, args.retries, log)
        if listing is None:
            log("Could not fetch the works listing; aborting.")
            return 1
        versions = parse_versions(listing)
        manifest["version_list"] = versions
        save_manifest(manifest_path, manifest)
        log(f"Found {len(versions)} versions")

    pattern = re.compile(args.match) if args.match else None
    selected = [
        (url, work, version)
        for url, work, version in versions
        if pattern is None or pattern.search(url)
    ]
    if args.limit > 0:
        selected = selected[: args.limit]
    if not selected:
        log("No matching versions.")
        return 1
    log(f"Processing {len(selected)} version(s)")

    counts = {"scanned": 0, "cached_pages": 0, "downloaded": 0, "skipped": 0, "missing": 0, "failed": 0}
    files: list[str] = []

    for index, (url, work, version) in enumerate(selected, 1):
        entry = manifest["versions"].setdefault(url, {"work": work, "version": version})
        entry.setdefault("work", work)
        entry.setdefault("version", version)

        if not entry.get("scanned") or args.rescan:
            log(f"[{index}/{len(selected)}] Page {url}")
            page = fetch_text(url, gate, args.timeout, args.retries, log)
            if page is None:
                counts["failed"] += 1
                continue
            links, meta = parse_version_page(page)
            entry.update(meta)
            entry["links"] = links
            entry["scanned"] = True
            counts["scanned"] += 1
            save_manifest(manifest_path, manifest)
        else:
            counts["cached_pages"] += 1

        links = entry.get("links", {})
        if not links:
            log("  no downloadable files on this page")
        for fmt in formats:
            link = links.get(fmt)
            if not link:
                counts["missing"] += 1
                continue
            # work + version keeps colliding version slugs (e.g. "einleitung-3") apart.
            dest = out / fmt / f"{work}__{version}.{fmt}"
            if dest.exists() and dest.stat().st_size > 0 and not args.force:
                counts["skipped"] += 1
                continue
            log(f"  {fmt.upper()}: {link['filename']} -> {dest}")
            result = fetch_file(link["url"], dest, gate, args.timeout, args.retries, log)
            if result is None:
                counts["failed"] += 1
                continue
            size, sha = result
            entry.setdefault("downloaded", {})[fmt] = {
                "path": str(dest.relative_to(out)),
                "bytes": size,
                "sha256": sha,
                "url": link["url"],
                "filename": link["filename"],
            }
            counts["downloaded"] += 1
            files.append(str(dest))
            save_manifest(manifest_path, manifest)

    save_manifest(manifest_path, manifest)
    log(
        "Done: "
        + ", ".join(f"{k}={v}" for k, v in counts.items())
        + f", requests={gate.requests}"
    )
    if files:
        log(f"New files: {len(files)}")
    return 0 if counts["failed"] == 0 else 2


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        print("\nInterrupted; run the same command again to resume.", file=sys.stderr)
        sys.exit(130)
