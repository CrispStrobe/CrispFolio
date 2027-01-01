#!/usr/bin/env python3
"""Convert the pinned DehkhodaProject CC0 release ZIP into a streaming JSONL.gz
intermediate for the full Persian-Persian Dehkhoda dictionary pack.

The release ZIP contains one scraped HTML article per file under
``dehkhoda/<bucket>/<id>``. This converter preserves the source article id,
headword and definition text (Persian ``ي``/``ك`` normalized to ``ی``/``ک``);
the original ZIP remains the raw source of record.

Usage:
    python3 tool/dehkhoda_full.py dehkhoda.zip dehkhoda-full.jsonl.gz
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import re
import sys
import zipfile
from html.parser import HTMLParser
from pathlib import Path

ENTRY_RE = re.compile(r"^dehkhoda/(\d+)/(\d+)$")
WS_RE = re.compile(r"[ \t\r\f\v]+")


class _ArticleParser(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.headword: list[str] = []
        self.content: list[str] = []
        self._in_h1 = False
        self._content_depth = 0
        self._div_depth = 0

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        a = dict(attrs)
        if tag == "h1":
            self._in_h1 = True
        if tag == "div":
            self._div_depth += 1
            if self._content_depth == 0 and "content" in (a.get("class") or "").split():
                self._content_depth = self._div_depth
            elif self._content_depth and self._div_depth == self._content_depth + 1:
                pass
        if tag in ("br", "p", "div") and self._content_depth:
            self.content.append("\n")

    def handle_endtag(self, tag: str) -> None:
        if tag == "h1":
            self._in_h1 = False
        if tag == "div":
            if self._content_depth and self._div_depth == self._content_depth:
                self._content_depth = 0
            self._div_depth = max(0, self._div_depth - 1)

    def handle_data(self, data: str) -> None:
        if self._in_h1:
            self.headword.append(data)
        elif self._content_depth:
            self.content.append(data)


def parse_article(html: str) -> tuple[str, str]:
    parser = _ArticleParser()
    parser.feed(html)
    head = WS_RE.sub(" ", "".join(parser.headword)).strip()
    head = head.replace("ي", "ی").replace("ك", "ک")
    raw_lines = "".join(parser.content).splitlines()
    lines = [WS_RE.sub(" ", line).strip() for line in raw_lines]
    text = "\n".join(line for line in lines if line).strip().replace("ي", "ی").replace("ك", "ک")
    if not head or not text:
        raise ValueError("Dehkhoda article lacks headword or definition")
    return head, text


def convert(source: Path, output: Path) -> int:
    count = 0
    skipped = 0
    with zipfile.ZipFile(source) as archive, gzip.GzipFile(
        filename=str(output), mode="wb", compresslevel=9, mtime=0
    ) as out:
        for info in archive.infolist():
            if info.is_dir():
                continue
            m = ENTRY_RE.match(info.filename)
            if not m:
                continue
            bucket, article_id = m.groups()
            try:
                html = archive.read(info).decode("utf-8")
            except UnicodeDecodeError:
                html = archive.read(info).decode("utf-8", "replace")
            try:
                head, text = parse_article(html)
            except ValueError:
                skipped += 1
                continue
            row = {
                "id": f"{bucket}.{article_id}",
                "source_file": f"{bucket}/{article_id}",
                "headword": head,
                "text": text,
            }
            out.write((json.dumps(row, ensure_ascii=False, separators=(",", ":")) + "\n").encode("utf-8"))
            count += 1
    if count == 0:
        raise ValueError("No Dehkhoda articles found in archive")
    print(f"skipped {skipped} malformed/empty articles", flush=True)
    return count


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("source", type=Path)
    ap.add_argument("output", type=Path)
    ap.add_argument("--sha256", help="Optional expected SHA-256 of the release ZIP")
    args = ap.parse_args()
    if args.sha256 and sha256_file(args.source) != args.sha256:
        raise SystemExit("Dehkhoda release ZIP SHA-256 mismatch")
    count = convert(args.source, args.output)
    print(f"converted {count} articles -> {args.output} ({args.output.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
