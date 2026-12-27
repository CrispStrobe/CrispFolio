#!/usr/bin/env python3
"""Two-pass LLM transcription for historical printed books.

Pass 1 uses Qwen3-VL-235B-A22B-Instruct for a structured diplomatic OCR draft.
Pass 2 gives the page image and that draft to DeepSeek V4.1 Flash 1214 for a
page-grounded LLM review (including explicit long-s checks), structured JSON,
and validation. No human review step is part of the pipeline.

Outputs per page:
  pages/<id>.json             structured diplomatic page + reading layer + audit
  pages/<id>.diplomatic.txt   literal diplomatic text
  pages/<id>.reading.txt      long-s-normalised, dehyphenated reading text
  raw/<id>.pass*.json         raw API metadata (no keys)

Combined outputs:
  tei/<id>.tei.xml            TEI P5 with diplomatic and normalised edition layers
  alto/<id>.alto.xml          ALTO v4 suitable for `folio import alto`
  <id>.manifest.json          provenance, model names, hashes, validation summary

JPEG, PNG and WebP need only the standard library. PDF needs Poppler,
TIFF needs Pillow and bundled DjVu needs DjVuLibre and Pillow. Use
`book.pdf --manifest map.json` with expanded image names like book-0001.png
to select specific pages. The rendered PNGs are kept under out/scans.
Use --drey for the Drey edition metadata and Fraktur transcription.
Other scans use language "und" and an unknown licence unless specified.
API keys are read from the environment or explicit --env-file files.
Keys are never written to outputs.
"""

from __future__ import annotations

import argparse
import base64
import concurrent.futures
import dataclasses
import difflib
import hashlib
import io
import json
import mimetypes
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import unicodedata
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from xml.sax.saxutils import escape, quoteattr

DEFAULT_ENDPOINT = "https://openrouter.ai/api/v1/chat/completions"
DEFAULT_OCR_MODEL = "qwen/qwen3-vl-235b-a22b-instruct"
DEFAULT_REVIEW_MODEL = "deepseek/deepseek-v4.1-flash-1214"
SCHEMA_VERSION = 1
BLOCK_TYPES = {"heading", "paragraph", "footnote", "quote", "list", "other"}
# Keep one local rasterizer active even when OCR requests run in parallel.
_RENDER_LOCK = threading.Lock()
DOCUMENT_SUFFIXES = {".pdf", ".djvu", ".djv", ".tiff", ".tif"}
IMAGE_SUFFIXES = {".jpg", ".jpeg", ".png", ".webp"}

PAGE_SCHEMA = """{
  "schema_version": 1,
  "page": {
    "printed_page": "NNN",
    "running_header": null,
    "blocks": [
      {"type": "heading", "lines": ["I.", "Aeuſſere Geſchichte des Chriſtentums.", "§. 180."]},
      {"type": "paragraph", "lines": ["exact printed line one", "exact printed line two"]},
      {"type": "footnote", "marker": "*", "lines": ["exact footnote line one", "exact footnote line two"]}
    ]
  }
}"""

FRAKTUR_GUIDANCE = '- This book is set in Fraktur. Transcribe the printed medial long s as ſ, never as s or f. A Fraktur page with no ſ in its transcription is almost certainly wrong: words such as "dieſe", "Geſchichte", "Chriſtentum", "ſeiner", "ſind" and "ſich" use ſ where printed.'

OCR_PROMPT = """You are transcribing one scanned page of an early printed book for a diplomatic scholarly edition.
Transcribe the attached page image completely and exactly, in its original language and spelling.

Rules:
- Preserve the original orthography, capitalisation, punctuation, umlauts/ß, ligatures, and historical long s (ſ) exactly as printed. Never modernise or normalise.
{script_guidance}
- Preserve printed line breaks. Each item in a block's "lines" array must be one printed line; do not wrap or merge lines.
- Preserve printed line-end hyphens / break marks exactly as printed (⸗, =, or -) at the end of the line. Never drop a line-end hyphen and never carry letters across the line break.
- Read Fraktur/antiqua letterforms carefully, especially r vs e, f vs ſ, s vs ſ, c vs e, and ligatures. Do not split or merge printed words across lines.
- Do not translate, summarise, expand abbreviations, add commentary, or output markdown/code fences.
- Put the printed page number in "printed_page" (not the filename or a file leaf number). Never copy the placeholder "NNN" or any example value; read the number printed on this image. If no printed number is visible, use null.
- Put a running header in "running_header" if one is printed at the top; otherwise use null.
- Never drop a capital letter at the start of a line or paragraph, and never omit a printed letter or punctuation mark.
- In Fraktur/antiqua, check f (crossbar through the stem) versus long s ſ (no crossbar), and capital Z versus J, r versus e, and c versus e, especially at line starts.
- Classify each region: "heading" for chapter/section headings such as "I.", "Aeuſſere Geſchichte ...", "§. 180."; "paragraph" for body paragraphs; "footnote" for text at the bottom of the page; "quote" for indented quotations; "other" only if none fits.
- For footnotes put the printed marker in "marker" (e.g. "*") and do NOT repeat the marker at the start of the first line. Keep footnote markers that occur in body lines exactly as printed.
- Follow reading order from top to bottom. Include footnotes after the body text. Never omit or silently repair text; if a glyph is unclear, transcribe the best reading rather than dropping it.

Return ONLY one valid JSON object matching this schema (no markdown, no code fences, no commentary):
""" + PAGE_SCHEMA + """

Page id: {page_id}
"""

REVIEW_PROMPT = """You are the final LLM reviewer for a diplomatic OCR transcription of one scanned historical page.
The attached image is authoritative. Compare the entire draft below against the image line by line and correct every error.

Check especially:
- missed, duplicated, or altered characters and words;
- long s (ſ) versus s, and f versus ſ; umlauts and ß;
- punctuation and printed line-end hyphens (⸗, =, -); never drop a line-end hyphen or move letters across a line break; do not add or remove commas/periods;
- printed page number, running header, headings, paragraph boundaries, footnote markers and footnote text; never copy a placeholder page number from the prompt;
- line breaks and block order/classification; Fraktur/antiqua letters r vs e, f vs ſ (f has a crossbar, ſ does not), s vs ſ, capital Z vs J, and capital letters at line starts.

Preserve the original historical spelling exactly. Never modernise or silently regularise. For example, keep printed forms such as "beyde", "Aeuſſere" / "Aeußere", "Conſtruction", "Litteratur", and "Schiefem" if that is what the image shows. Do not turn long s into s or f, and do not expand abbreviations. If the draft has no long ſ on a Fraktur page, restore every printed medial long s (ſ) throughout the page. Keep each printed line in its own "lines" item. Keep footnote markers in "marker" and do not repeat them at the start of the first line. Return the complete corrected page, not a diff.

Keep the response compact and valid JSON:
- Put the complete corrected page first.
- List at most 20 substantive changes in "review.changes" (group repeated fixes); never include no-op entries where before equals after.
- Do not repeat identical reason text or pad the list.

Return ONLY one valid JSON object matching this schema (no markdown, no code fences, no commentary):
{{
  "schema_version": 1,
  "page": {{
    "printed_page": "NNN",
    "running_header": null,
    "blocks": [
      {{"type": "heading", "lines": ["..."]}},
      {{"type": "paragraph", "lines": ["..."]}},
      {{"type": "footnote", "marker": "*", "lines": ["..."]}}
    ]
  }},
  "review": {{
    "confidence": "high",
    "changes": [
      {{"kind": "long_s|character|word|line|structure|punctuation|orthography", "before": "...", "after": "...", "reason": "..."}}
    ],
    "notes": []
  }}
}}

If there are no corrections, use an empty "changes" list and "notes" list. Use confidence "high", "medium", or "low".
Page id: {page_id}

DRAFT:
{draft}
"""

REPAIR_PROMPT = """The previous review did not pass structural validation. Fix the output against the attached page image and return the same JSON schema only.
Validation errors:
{errors}

Previous review JSON:
{previous}

Page id: {page_id}
"""


@dataclasses.dataclass
class PageSource:
    id: str
    image: Path
    printed_page: str | None = None
    leaf: str | None = None
    sha256: str | None = None
    witness: str | None = None
    document: Path | None = None
    document_page: int | None = None
    document_sha256: str | None = None

    @property
    def expected_printed(self) -> str | None:
        if self.printed_page is not None:
            return self.printed_page
        if self.document is not None:
            return None
        m = re.search(r"(?:^|_)p(\d+)(?:$|[._-])", self.image.stem)
        return m.group(1) if m else None


@dataclasses.dataclass
class Options:
    out: Path
    book_id: str
    title: str
    author: str | None
    language: str
    licence: str
    source: str
    ocr_model: str
    review_model: str
    api_key: str
    endpoint: str
    workers: int
    timeout: float
    max_tokens: int
    force: bool
    response_format: bool
    make_pack: bool = False
    folio_repo: Path | None = None
    fraktur: bool = False
    offline: bool = False


# ---------------------------------------------------------------------------
# Configuration and HTTP helpers


def read_env_files(paths: list[Path]) -> dict[str, str]:
    """Read KEY=VALUE lines from explicit env files without modifying os.environ."""
    values: dict[str, str] = {}
    for path in paths:
        try:
            lines = Path(path).read_text(encoding="utf-8", errors="ignore").splitlines()
        except OSError:
            continue
        for raw in lines:
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("export "):
                line = line[7:].strip()
            if "=" not in line:
                continue
            key, value = line.split("=", 1)
            key = key.strip()
            value = value.strip()
            if not key:
                continue
            if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
                value = value[1:-1]
            values.setdefault(key, value)
    return values


def resolve_api_key(env_files: list[Path], key_names: list[str]) -> str:
    file_values = read_env_files(env_files)
    for name in key_names:
        value = os.environ.get(name) or file_values.get(name)
        if value and value.strip():
            return value.strip()
    raise SystemExit(
        "No OpenRouter API key found. Set or include one of: " + ", ".join(key_names)
    )


def _mime_type(path: Path) -> str:
    guessed, _ = mimetypes.guess_type(path.name)
    if guessed and guessed.startswith("image/"):
        return guessed
    return "image/jpeg"


def image_data_url(path: Path, data: bytes | None = None) -> str:
    mime = _mime_type(path)
    encoded = base64.b64encode(data if data is not None else path.read_bytes()).decode("ascii")
    return f"data:{mime};base64,{encoded}"


def _extract_message_text(message: dict[str, Any]) -> str:
    content = message.get("content")
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        parts: list[str] = []
        for part in content:
            if isinstance(part, dict):
                if isinstance(part.get("text"), str):
                    parts.append(part["text"])
            elif isinstance(part, str):
                parts.append(part)
        return "".join(parts)
    return ""


def chat_completion(
    model: str,
    content: list[dict[str, Any]],
    api_key: str,
    *,
    endpoint: str = DEFAULT_ENDPOINT,
    reasoning_effort: str | None = None,
    max_tokens: int = 4096,
    temperature: float = 0.0,
    response_format: bool = True,
    timeout: float = 300.0,
    retries: int = 4,
    log: Any = None,
) -> tuple[str, dict[str, Any]]:
    """Call an OpenRouter-compatible chat completions endpoint."""
    payload: dict[str, Any] = {
        "model": model,
        "messages": [{"role": "user", "content": content}],
        "max_tokens": max_tokens,
        "temperature": temperature,
    }
    if reasoning_effort:
        payload["reasoning_effort"] = reasoning_effort
    if response_format:
        payload["response_format"] = {"type": "json_object"}

    started = time.time()
    attempts = 0
    while True:
        attempts += 1
        request = urllib.request.Request(
            endpoint,
            data=json.dumps(payload, ensure_ascii=False).encode("utf-8"),
            headers={
                "Authorization": f"Bearer {api_key}",
                "Content-Type": "application/json",
                "HTTP-Referer": "https://crispfolio.local",
                "X-Title": "CrispFolio historical OCR",
                "User-Agent": "CrispFolio-historical-ocr/1.0",
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(request, timeout=timeout) as response:
                raw = response.read().decode("utf-8", "replace")
            data = json.loads(raw)
            if "error" in data and not data.get("choices"):
                raise RuntimeError(f"provider error: {str(data['error'])[:500]}")
            choice = data["choices"][0]
            message = choice.get("message") or {}
            text = _extract_message_text(message).strip()
            if not text:
                alternative = message.get("reasoning_content") or message.get("reasoning")
                if alternative:
                    raise RuntimeError(
                        "provider returned no final content (reasoning tokens only; "
                        "use reasoning_effort=none for DeepSeek)"
                    )
                raise RuntimeError("provider returned empty content")
            meta = {
                "model": model,
                "response_model": data.get("model"),
                "provider": data.get("provider"),
                "finish_reason": choice.get("finish_reason"),
                "usage": data.get("usage"),
                "elapsed_seconds": round(time.time() - started, 2),
                "attempts": attempts,
                "response_format": "response_format" in payload,
            }
            return text, meta
        except urllib.error.HTTPError as exc:
            body = exc.read().decode("utf-8", "replace")
            # Some models reject response_format; retry once without it.
            if exc.code == 400 and "response_format" in payload and "response_format" in body.lower():
                payload.pop("response_format", None)
                continue
            if exc.code in (408, 409, 429, 500, 502, 503, 504) and attempts <= retries:
                if log:
                    log(f"HTTP {exc.code} from {model}; retrying ({attempts}/{retries})")
                time.sleep(min(30.0, 2.0 * attempts))
                continue
            raise RuntimeError(f"HTTP {exc.code} from {model}: {body[:600]}") from exc
        except (urllib.error.URLError, TimeoutError, OSError, json.JSONDecodeError, KeyError, IndexError, TypeError) as exc:
            if attempts <= retries:
                if log:
                    log(f"request error for {model}: {exc}; retrying ({attempts}/{retries})")
                time.sleep(min(30.0, 2.0 * attempts))
                continue
            raise RuntimeError(f"request failed for {model}: {exc}") from exc


# ---------------------------------------------------------------------------
# JSON parsing and page validation


def extract_json_object(text: str) -> dict[str, Any]:
    """Extract the first complete JSON object from a model response (fences tolerated)."""
    if not text or not text.strip():
        raise ValueError("empty model response")
    text = text.replace("\ufeff", "").strip()
    try:
        whole = json.loads(text)
        if isinstance(whole, dict):
            return whole
    except json.JSONDecodeError:
        pass
    candidates: list[str] = []
    for match in re.finditer(r"```(?:json)?\s*(.*?)```", text, re.S | re.I):
        candidates.append(match.group(1).strip())
    candidates.append(text)
    for candidate in candidates:
        depth = 0
        in_string = False
        escaped = False
        start: int | None = None
        for index, char in enumerate(candidate):
            if in_string:
                if escaped:
                    escaped = False
                elif char == "\\":
                    escaped = True
                elif char == '"':
                    in_string = False
                continue
            if char == '"':
                in_string = True
            elif char == "{":
                if depth == 0:
                    start = index
                depth += 1
            elif char == "}":
                depth -= 1
                if depth == 0 and start is not None:
                    try:
                        value = json.loads(candidate[start : index + 1])
                    except json.JSONDecodeError:
                        value = None
                    if isinstance(value, dict):
                        return value
                    start = None
                if depth < 0:
                    break
    raise ValueError("no valid JSON object found in model response")


def _normalise_lines(value: Any) -> list[str]:
    if isinstance(value, str):
        raw_lines = value.splitlines()
    elif isinstance(value, list):
        raw_lines: list[str] = []
        for item in value:
            if isinstance(item, str):
                raw_lines.extend(item.splitlines() or [""])
            elif item is None:
                raw_lines.append("")
            else:
                raw_lines.append(str(item))
    else:
        raise ValueError("block.lines must be a list of strings")
    lines: list[str] = []
    for raw in raw_lines:
        line = unicodedata.normalize("NFC", raw.replace("\r", "").replace("\t", " "))
        line = re.sub(r"[ ]+$", "", line).strip()
        if line:
            lines.append(line)
    return lines


def normalise_page(raw: Any) -> dict[str, Any]:
    if not isinstance(raw, dict):
        raise ValueError("page payload must be a JSON object")
    page = raw.get("page") if isinstance(raw.get("page"), dict) else raw
    if not isinstance(page, dict):
        raise ValueError("missing page object")

    printed = page.get("printed_page")
    if printed is None:
        printed_value = None
    else:
        printed_value = str(printed).strip() or None
    header = page.get("running_header")
    header_value = str(header).strip() if header is not None else None
    if header_value == "":
        header_value = None

    raw_blocks = page.get("blocks")
    if not isinstance(raw_blocks, list):
        raise ValueError("page.blocks must be a list")
    blocks: list[dict[str, Any]] = []
    for index, raw_block in enumerate(raw_blocks):
        if not isinstance(raw_block, dict):
            raise ValueError(f"block {index + 1} must be an object")
        block_type = str(raw_block.get("type", "paragraph")).strip().lower() or "paragraph"
        lines = _normalise_lines(raw_block.get("lines", []))
        marker = raw_block.get("marker")
        marker_value = str(marker).strip() if marker is not None else None
        if marker_value == "":
            marker_value = None
        if block_type == "footnote" and marker_value is None and lines:
            match = re.match(r"^(\*+|†+|‡+|\d{1,3}[.)]?|[a-z][.)])\s+(.*)$", lines[0])
            if match:
                marker_value = match.group(1)
                lines[0] = match.group(2).strip()
        if marker_value and lines and lines[0].startswith(marker_value + " "):
            lines[0] = lines[0][len(marker_value) + 1 :].strip()
        block: dict[str, Any] = {"type": block_type, "lines": lines}
        if marker_value:
            block["marker"] = marker_value
        blocks.append(block)

    return {
        "schema_version": SCHEMA_VERSION,
        "page": {
            "printed_page": printed_value,
            "running_header": header_value,
            "blocks": blocks,
        },
    }


def normalise_review(raw: Any) -> dict[str, Any]:
    review = raw.get("review") if isinstance(raw, dict) else None
    # Some image models put the review beside blocks inside the page.
    # An explicit top-level review always wins, even when malformed.
    if isinstance(raw, dict) and "review" not in raw and isinstance(raw.get("page"), dict):
        review = raw["page"].get("review")
    if not isinstance(review, dict):
        return {"confidence": "unknown", "changes": [], "notes": ["review object missing"]}
    confidence = str(review.get("confidence", "unknown")).strip().lower() or "unknown"
    if confidence not in {"high", "medium", "low", "unknown"}:
        confidence = "unknown"
    changes = review.get("changes")
    if not isinstance(changes, list):
        changes = []
    normalised_changes: list[dict[str, str]] = []
    for change in changes:
        if not isinstance(change, dict):
            continue
        normalised_changes.append(
            {
                "kind": str(change.get("kind", "character")),
                "before": str(change.get("before", "")),
                "after": str(change.get("after", "")),
                "reason": str(change.get("reason", "")),
            }
        )
    notes = review.get("notes")
    if not isinstance(notes, list):
        notes = []
    return {
        "confidence": confidence,
        "changes": normalised_changes,
        "notes": [str(note) for note in notes if str(note).strip()],
    }


def validate_review(review: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    if review.get("confidence") not in {"high", "medium", "low"}:
        errors.append("review object missing or confidence invalid")
    return errors


def validate_page(
    page: dict[str, Any],
    *,
    page_id: str | None = None,
    expected_printed: str | None = None,
    fraktur: bool = False,
) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    warnings: list[str] = []
    if page.get("schema_version") != SCHEMA_VERSION:
        warnings.append("schema_version is not 1")
    payload = page.get("page")
    if not isinstance(payload, dict):
        return ["missing page object"], warnings
    printed = payload.get("printed_page")
    if printed is None:
        if expected_printed:
            errors.append(f"printed_page missing; expected {expected_printed!r}")
        else:
            warnings.append("printed_page is null")
    elif expected_printed and str(printed).strip() != expected_printed:
        errors.append(f"printed_page {printed!r} does not match expected {expected_printed!r}")

    blocks = payload.get("blocks")
    if not isinstance(blocks, list) or not blocks:
        errors.append("page must contain at least one text block")
        return errors, warnings

    total_text = ""
    for index, block in enumerate(blocks, 1):
        kind = block.get("type") if isinstance(block, dict) else None
        if kind not in BLOCK_TYPES:
            errors.append(f"block {index}: invalid type {kind!r}")
        lines = block.get("lines") if isinstance(block, dict) else None
        if not isinstance(lines, list) or not lines:
            errors.append(f"block {index}: empty or missing lines")
            continue
        for line_no, line in enumerate(lines, 1):
            if not isinstance(line, str) or not line.strip():
                errors.append(f"block {index} line {line_no}: empty or non-string line")
                continue
            if "\n" in line or "\r" in line:
                errors.append(f"block {index} line {line_no}: line contains a newline")
            if "```" in line:
                errors.append(f"block {index} line {line_no}: markdown fence leaked into text")
            if re.search(r"<\s*/?\s*(?:TEI|xml|alto)\b", line, re.I):
                errors.append(f"block {index} line {line_no}: markup leaked into text")
            total_text += line + "\n"
        if kind == "footnote":
            marker = block.get("marker")
            if not marker:
                warnings.append(f"block {index}: footnote has no marker")
            elif lines and lines[0].startswith(str(marker) + " "):
                warnings.append(f"block {index}: footnote marker repeated in first line")
    if not total_text.strip():
        errors.append("page contains no text")
    if fraktur and len(total_text) >= 500 and total_text.count("s") >= 10 and "ſ" not in total_text:
        errors.append("No long ſ in a full Fraktur page. Check all medial s against the scan and restore printed ſ.")
    if fraktur and len(total_text) >= 500 and total_text.count("s") >= 40 and 0 < total_text.count("ſ") * 10 < total_text.count("s"):
        warnings.append("Very few long ſ compared with round s. Compare the scan.")
    if any(len(line) > 95 for line in total_text.splitlines()):
        warnings.append("Possible merged print lines. Compare the scan.")
    if len(total_text) > 30000:
        warnings.append("page transcription is unusually long")
    return errors, warnings


def block_full_lines(block: dict[str, Any]) -> list[str]:
    lines = list(block.get("lines") or [])
    marker = block.get("marker")
    if marker and lines and not lines[0].startswith(str(marker)):
        lines = [f"{marker} {lines[0]}", *lines[1:]]
    return lines


def diplomatic_page_text(page: dict[str, Any]) -> str:
    payload = page["page"]
    parts: list[str] = []
    if payload.get("printed_page"):
        parts.append(str(payload["printed_page"]))
    if payload.get("running_header"):
        parts.append(str(payload["running_header"]))
    for block in payload.get("blocks", []):
        parts.append("\n".join(block_full_lines(block)))
    return "\n\n".join(parts)


_SPLIT = re.compile(r"[^\W\d_][⸗=¬-]$")
_ELISION = re.compile(r"^(?:und|oder|bzw|bis)\b")


def _join_split(left: str, right: str) -> bool:
    return bool(_SPLIT.search(left) and right and right[0].isalpha()
                and not _ELISION.match(right))


def normalise_reading_lines(lines: list[str]) -> str:
    """Keep punctuation, suspended compounds and lexical capitalised joins."""
    parts: list[str] = []
    for raw in lines:
        line = " ".join(raw.split())
        if not line:
            continue
        if parts and _join_split(parts[-1], line):
            parts[-1] = parts[-1][:-1] + ("-" if line[0].isupper() else "")
        elif parts:
            parts.append(" ")
        parts.append(line)
    return unicodedata.normalize("NFC", "".join(parts).replace("ſ", "s"))


def continuous_reading(records: list[dict[str, Any]]) -> str:
    """Bridge only explicit paragraph splits on consecutive printed pages."""
    groups: list[list[str]] = []
    previous = None
    last_type = None
    for record in records:
        page = record["page"]
        label = str(page.get("printed_page"))
        number = int(label) if label.isdecimal() else None
        for i, block in enumerate(page["blocks"]):
            lines = block_full_lines(block)
            if (i == 0 and previous is not None and number == previous + 1
                    and last_type == block["type"] == "paragraph"
                    and groups[-1] and lines and _join_split(groups[-1][-1], lines[0])):
                groups[-1].extend(lines)
            else:
                groups.append(lines)
            last_type = block["type"]
        previous = number if page["blocks"] else None
    return "\n\n".join(normalise_reading_lines(lines) for lines in groups)


def reading_blocks(page: dict[str, Any]) -> list[dict[str, Any]]:
    result: list[dict[str, Any]] = []
    for block in page["page"].get("blocks", []):
        text = normalise_reading_lines(block_full_lines(block))
        marker = block.get("marker")
        item: dict[str, Any] = {"type": block.get("type", "paragraph"), "text": text}
        if marker:
            item["marker"] = str(marker)
        result.append(item)
    return result


def reading_page_text(page: dict[str, Any]) -> str:
    payload = page["page"]
    parts: list[str] = []
    if payload.get("printed_page"):
        parts.append(str(payload["printed_page"]))
    if payload.get("running_header"):
        parts.append(str(payload["running_header"]))
    for block in reading_blocks(page):
        if block.get("text"):
            parts.append(str(block["text"]))
    return "\n\n".join(parts)


def diff_summary(draft_page: dict[str, Any], final_page: dict[str, Any]) -> dict[str, Any]:
    draft = diplomatic_page_text(draft_page)
    final = diplomatic_page_text(final_page)
    draft_lines = draft.splitlines()
    final_lines = final.splitlines()
    line_matcher = difflib.SequenceMatcher(None, draft_lines, final_lines, autojunk=False)
    changed_lines = sum(
        max(i2 - i1, j2 - j1)
        for tag, i1, i2, j1, j2 in line_matcher.get_opcodes()
        if tag != "equal"
    )
    char_matcher = difflib.SequenceMatcher(None, draft, final, autojunk=False)
    changed_chars = sum(
        max(i2 - i1, j2 - j1)
        for tag, i1, i2, j1, j2 in char_matcher.get_opcodes()
        if tag != "equal"
    )
    return {
        "changed": draft != final,
        "changed_lines": changed_lines,
        "changed_chars": changed_chars,
        "draft_long_s": draft.count("ſ"),
        "final_long_s": final.count("ſ"),
        "draft_chars": len(draft),
        "final_chars": len(final),
    }


def page_metrics(page: dict[str, Any]) -> dict[str, int]:
    payload = page["page"]
    blocks = payload.get("blocks", [])
    lines = [line for block in blocks for line in block.get("lines", [])]
    text = diplomatic_page_text(page)
    return {
        "blocks": len(blocks),
        "lines": len(lines),
        "chars": len(text),
        "long_s": text.count("ſ"),
        "footnotes": sum(1 for b in blocks if b.get("type") == "footnote"),
        "headings": sum(1 for b in blocks if b.get("type") == "heading"),
    }


# ---------------------------------------------------------------------------
# Model passes


def _call_json(
    *,
    model: str,
    page_id: str,
    prompt: str,
    image_url: str,
    api_key: str,
    endpoint: str,
    reasoning_effort: str | None,
    max_tokens: int,
    timeout: float,
    response_format: bool,
    raw_prefix: Path,
    pass_name: str,
    log: Any = None,
) -> tuple[dict[str, Any], dict[str, Any], str]:
    """Call a model, extract JSON, and save raw response metadata."""
    content = [
        {"type": "text", "text": prompt},
        {"type": "image_url", "image_url": {"url": image_url}},
    ]
    attempts: list[dict[str, Any]] = []
    last_error: Exception | None = None
    for attempt in range(2):
        try:
            text, meta = chat_completion(
                model,
                content,
                api_key,
                endpoint=endpoint,
                reasoning_effort=reasoning_effort,
                max_tokens=max_tokens,
                response_format=response_format,
                timeout=timeout,
                log=log,
            )
            parsed = extract_json_object(text)
            meta["pass"] = pass_name
            meta["attempt"] = attempt + 1
            raw_prefix.parent.mkdir(parents=True, exist_ok=True)
            raw_prefix.write_text(text, encoding="utf-8")
            attempts.append(meta)
            (raw_prefix.with_suffix(".meta.json")).write_text(
                json.dumps({"metadata": meta, "attempts": attempts}, ensure_ascii=False, indent=2),
                encoding="utf-8",
            )
            return parsed, meta, text
        except (ValueError, RuntimeError) as exc:
            last_error = exc
            attempts.append({"pass": pass_name, "attempt": attempt + 1, "error": str(exc)})
            if log:
                log(f"{page_id} {pass_name} attempt {attempt + 1} failed: {exc}")
            if attempt == 0 and isinstance(exc, ValueError):
                # Ask the same model again to repair malformed JSON.
                content = [
                    {
                        "type": "text",
                        "text": prompt
                        + "\n\nIMPORTANT: Your previous response was not valid JSON. "
                        "Return ONLY one valid JSON object as specified; no prose or fences.",
                    },
                    {"type": "image_url", "image_url": {"url": image_url}},
                ]
            elif isinstance(exc, RuntimeError) and attempt == 0:
                # Transport errors were already retried inside chat_completion.
                pass
    raise RuntimeError(f"{page_id} {pass_name} failed: {last_error}")


def process_page(source: PageSource, opts: Options, log: Any = None) -> dict[str, Any]:
    out = opts.out
    page_dir = out / "pages"
    raw_dir = out / "raw"
    page_dir.mkdir(parents=True, exist_ok=True)
    raw_dir.mkdir(parents=True, exist_ok=True)
    final_path = page_dir / f"{source.id}.json"
    cached = (json.loads(final_path.read_text(encoding="utf-8"))
              if final_path.exists() and not opts.force else None)
    if opts.offline and cached is None:
        raise ValueError(f"{source.id}: no cached page in offline mode")
    rendered = None
    if source.document is not None:
        source = dataclasses.replace(source, image=out / "scans" / source.image.name)
        original = cached["source"] if cached else {}
        if original and (original.get("document_sha256") != source.document_sha256
                         or original.get("document_page") != source.document_page):
            raise ValueError(f"{source.id}: cached document differs. Use a new output directory or --force.")
        if not original or not source.image.is_file():
            with _RENDER_LOCK:
                rendered = _render_page(source.document, source.document_page)
    image_data = rendered if rendered is not None else source.image.read_bytes()
    image_sha = hashlib.sha256(image_data).hexdigest()
    if source.sha256 and source.sha256.lower() != image_sha:
        raise ValueError(f"{source.id}: image differs from manifest checksum")
    if rendered is not None:
        if cached and cached["source"].get("image_sha256") != image_sha:
            raise ValueError(f"{source.id}: rendered image differs from the cached scan")
        source.image.parent.mkdir(parents=True, exist_ok=True)
        if (source.image.exists() and not opts.force
                and hashlib.sha256(source.image.read_bytes()).hexdigest() != image_sha):
            raise ValueError(f"{source.id}: existing scan differs. Use a new output directory or --force.")
        with tempfile.TemporaryDirectory(dir=source.image.parent) as tmp:
            raster = Path(tmp) / "page.png"
            raster.write_bytes(rendered)
            os.replace(raster, source.image)
    if cached is not None:
        original = cached["source"]
        provenance = cached["provenance"]
        if (original.get("image_sha256", image_sha) != image_sha
                or original.get("image_name") != source.image.name
                or (source.expected_printed and source.expected_printed != original.get("printed_page"))
                or (source.leaf and original.get("leaf") not in (None, source.leaf))
                or (source.witness and original.get("witness") not in (None, source.witness))
                or provenance.get("ocr_model") != opts.ocr_model
                or provenance.get("review_model") != opts.review_model):
            raise ValueError(f"{source.id}: cached scan or models differ. Use a new output directory or --force.")
        if not original.get("image_sha256") and log:
            log(f"WARNING {source.id}: legacy cached scan has no image hash")
        if source.leaf and not original.get("leaf"):
            original["leaf"] = source.leaf
        if source.witness:
            original["witness"] = source.witness
        errors, warnings = validate_page(cached, expected_printed=source.expected_printed, fraktur=opts.fraktur)
        errors.extend(validate_review(cached["review"]))
        cached["validation"] = {"ok": not errors, "errors": errors, "warnings": warnings}
        cached["metrics"] = page_metrics(cached)
        cached["reading"] = {"blocks": reading_blocks(cached)}
        if log:
            log(f"CACHED {source.id}")
        return cached

    image_url = image_data_url(source.image, image_data)
    del image_data, rendered
    started = time.time()

    if log:
        log(f"START {source.id} pass1 ({opts.ocr_model})")
    draft_raw, draft_meta, _ = _call_json(
        model=opts.ocr_model,
        page_id=source.id,
        prompt=OCR_PROMPT.replace(
            "{script_guidance}",
            FRAKTUR_GUIDANCE if opts.fraktur else
            "- Follow the visible script and diacritics. Do not introduce historical letterforms absent from the scan.",
        ).replace("{page_id}", source.id),
        image_url=image_url,
        api_key=opts.api_key,
        endpoint=opts.endpoint,
        reasoning_effort=None,
        max_tokens=opts.max_tokens,
        timeout=opts.timeout,
        response_format=opts.response_format,
        raw_prefix=raw_dir / f"{source.id}.pass1.txt",
        pass_name="pass1_ocr",
        log=log,
    )
    draft_page = normalise_page(draft_raw)
    (raw_dir / f"{source.id}.pass1.json").write_text(
        json.dumps(draft_page, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    draft_errors, draft_warnings = validate_page(
        draft_page, page_id=source.id, expected_printed=source.expected_printed, fraktur=opts.fraktur
    )
    if log:
        log(f"PASS1 {source.id} blocks={len(draft_page['page']['blocks'])} errors={len(draft_errors)}")

    draft_text = json.dumps(draft_page, ensure_ascii=False, indent=2)
    review_prompt = REVIEW_PROMPT.format(page_id=source.id, draft=draft_text)
    if log:
        log(f"START {source.id} pass2 ({opts.review_model}, reasoning_effort=none)")
    reviewed_raw, review_meta, _ = _call_json(
        model=opts.review_model,
        page_id=source.id,
        prompt=review_prompt,
        image_url=image_url,
        api_key=opts.api_key,
        endpoint=opts.endpoint,
        reasoning_effort="none",
        max_tokens=opts.max_tokens,
        timeout=opts.timeout,
        response_format=opts.response_format,
        raw_prefix=raw_dir / f"{source.id}.pass2.txt",
        pass_name="pass2_review",
        log=log,
    )
    final_page = normalise_page(reviewed_raw)
    review_info = normalise_review(reviewed_raw)
    errors, warnings = validate_page(
        final_page, page_id=source.id, expected_printed=source.expected_printed, fraktur=opts.fraktur
    )
    errors.extend(validate_review(review_info))
    passes_used = 2

    if errors:
        if log:
            log(f"PASS2 {source.id} failed validation ({len(errors)} errors); pass3 repair")
        previous = json.dumps(reviewed_raw, ensure_ascii=False, indent=2)
        third_raw, third_meta, _ = _call_json(
            model=opts.review_model,
            page_id=source.id,
            prompt=REPAIR_PROMPT.format(
                errors="\n".join(f"- {e}" for e in errors),
                previous=previous,
                page_id=source.id,
            ),
            image_url=image_url,
            api_key=opts.api_key,
            endpoint=opts.endpoint,
            reasoning_effort="none",
            max_tokens=opts.max_tokens,
            timeout=opts.timeout,
            response_format=opts.response_format,
            raw_prefix=raw_dir / f"{source.id}.pass3.txt",
            pass_name="pass3_repair",
            log=log,
        )
        final_page = normalise_page(third_raw)
        review_info = normalise_review(third_raw)
        errors, warnings = validate_page(
            final_page, page_id=source.id, expected_printed=source.expected_printed, fraktur=opts.fraktur
        )
        errors.extend(validate_review(review_info))
        passes_used = 3
        review_meta = third_meta

    record = {
        "schema_version": SCHEMA_VERSION,
        "id": source.id,
        "source": {
            "image": str(source.image),
            "image_name": source.image.name,
            "image_sha256": image_sha,
            **({"document": source.document.name, "document_page": source.document_page,
                "document_sha256": source.document_sha256} if source.document else {}),
            "leaf": source.leaf,
            "witness": source.witness,
            "printed_page": final_page["page"].get("printed_page"),
        },
        "page": final_page["page"],
        "reading": {"blocks": reading_blocks(final_page)},
        "review": review_info,
        "diff": diff_summary(draft_page, final_page),
        "validation": {"ok": not errors, "errors": errors, "warnings": warnings},
        "metrics": page_metrics(final_page),
        "provenance": {
            "ocr_model": opts.ocr_model,
            "review_model": opts.review_model,
            "passes_used": passes_used,
            "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
            "elapsed_seconds": round(time.time() - started, 2),
            "ocr_meta": draft_meta,
            "review_meta": review_meta,
            "draft_validation": {"errors": draft_errors, "warnings": draft_warnings},
        },
    }

    final_path.write_text(json.dumps(record, ensure_ascii=False, indent=2), encoding="utf-8")
    (page_dir / f"{source.id}.diplomatic.txt").write_text(
        diplomatic_page_text(final_page) + "\n", encoding="utf-8"
    )
    (page_dir / f"{source.id}.reading.txt").write_text(
        reading_page_text(final_page) + "\n", encoding="utf-8"
    )
    if log:
        metrics = record["metrics"]
        log(
            f"DONE {source.id} passes={passes_used} blocks={metrics['blocks']} "
            f"lines={metrics['lines']} long_s={metrics['long_s']} "
            f"changed={record['diff']['changed']} validation={'ok' if not errors else 'FAILED'}"
        )
    return record


# ---------------------------------------------------------------------------
# TEI, ALTO and manifest writers


def _xml_text(value: Any) -> str:
    text = "" if value is None else str(value)
    text = re.sub(r"[\x00-\x08\x0b\x0c\x0e-\x1f]", "", text)
    return escape(text)


def _xml_attr(value: Any) -> str:
    text = "" if value is None else str(value)
    text = re.sub(r"[\x00-\x08\x0b\x0c\x0e-\x1f]", "", text)
    return quoteattr(text)


def _xml_id(value: str) -> str:
    cleaned = re.sub(r"[^A-Za-z0-9_.-]+", "-", value).strip("-")
    if not cleaned or not re.match(r"[A-Za-z_]", cleaned):
        cleaned = "p-" + cleaned
    return cleaned


def _xml_lines(lines: list[str]) -> str:
    if not lines:
        return ""
    out = _xml_text(lines[0])
    for line in lines[1:]:
        out += f"<lb/>{_xml_text(line)}"
    return out


def build_tei(records: list[dict[str, Any]], opts: Options) -> str:
    generated_at = datetime.now(timezone.utc).isoformat(timespec="seconds")
    out: list[str] = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<TEI xmlns="http://www.tei-c.org/ns/1.0">',
        "  <teiHeader>",
        "    <fileDesc>",
        "      <titleStmt>",
        f"        <title>{_xml_text(opts.title)}</title>",
    ]
    if opts.author:
        out.append(f"        <author>{_xml_text(opts.author)}</author>")
    out += [
        "      </titleStmt>",
        "      <publicationStmt>",
        f"        <availability><licence>{_xml_text(opts.licence)}</licence></availability>",
        "      </publicationStmt>",
        "      <sourceDesc>",
        f"        <p>{_xml_text(opts.source)}</p>",
        f"        <p>Two-pass LLM transcription (no human review): OCR {_xml_text(opts.ocr_model)}; "
        f"page-grounded review {_xml_text(opts.review_model)}. Generated {_xml_text(generated_at)}.</p>",
        "      </sourceDesc>",
        "    </fileDesc>",
        "    <profileDesc>",
        f'      <langUsage><language ident={_xml_attr(opts.language)}/></langUsage>',
        "    </profileDesc>",
        "  </teiHeader>",
        "  <facsimile>",
    ]
    for record in records:
        payload = record["page"]
        page_id = _xml_id(str(record["id"]))
        n = payload.get("printed_page") or record["id"]
        out.append(f'    <surface xml:id="surface-{page_id}" n={_xml_attr(n)}>')
        out.append(f'      <graphic url={_xml_attr(record["source"].get("image_name", ""))}/>')
        out.append("    </surface>")
    out += ["  </facsimile>", f'  <text xml:lang={_xml_attr(opts.language)}>', "    <body>"]

    def emit_layer(subtype: str) -> None:
        out.append(f'      <div type="edition" subtype="{subtype}">')
        for record in records:
            payload = record["page"]
            page_id = _xml_id(str(record["id"]))
            n = payload.get("printed_page") or record["id"]
            out.append(
                f'        <pb n={_xml_attr(n)} facs="#surface-{page_id}"/>'
            )
            if payload.get("printed_page"):
                out.append(f'        <fw type="pageNum">{_xml_text(payload["printed_page"])}</fw>')
            if payload.get("running_header"):
                out.append(f'        <fw type="runningHead">{_xml_text(payload["running_header"])}</fw>')
            if subtype == "diplomatic":
                for block in payload.get("blocks", []):
                    kind = block.get("type", "paragraph")
                    tag = {
                        "heading": "head",
                        "paragraph": "p",
                        "footnote": "note",
                        "quote": "quote",
                        "list": "list",
                        "other": "ab",
                    }.get(kind, "p")
                    attrs = ""
                    if kind == "footnote":
                        attrs = ' type="footnote"'
                        if block.get("marker"):
                            attrs += f' n={_xml_attr(block["marker"])}'
                    elif kind == "other":
                        attrs = ' type="other"'
                    content = _xml_lines(block.get("lines", []))
                    out.append(f"        <{tag}{attrs}>{content}</{tag}>")
            else:
                reading_list = record.get("reading", {}).get("blocks", [])
                for index, block in enumerate(payload.get("blocks", [])):
                    kind = block.get("type", "paragraph")
                    tag = {
                        "heading": "head",
                        "paragraph": "p",
                        "footnote": "note",
                        "quote": "quote",
                        "list": "list",
                        "other": "ab",
                    }.get(kind, "p")
                    attrs = ""
                    if kind == "footnote":
                        attrs = ' type="footnote"'
                        if block.get("marker"):
                            attrs += f' n={_xml_attr(block["marker"])}'
                    elif kind == "other":
                        attrs = ' type="other"'
                    text = ""
                    if index < len(reading_list):
                        text = reading_list[index].get("text", "")
                    if kind == "footnote" and block.get("marker") and text.startswith(str(block["marker"]) + " "):
                        text = text[len(str(block["marker"])) + 1 :]
                    out.append(f"        <{tag}{attrs}>{_xml_text(text)}</{tag}>")
        out.append("      </div>")

    emit_layer("diplomatic")
    emit_layer("normalized")
    out += ["    </body>", "  </text>", "</TEI>", ""]
    return "\n".join(out)


def build_alto(records: list[dict[str, Any]], opts: Options) -> str:
    out: list[str] = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<alto xmlns="http://www.loc.gov/standards/alto/ns-v4#">',
        "  <Description>",
        "    <MeasurementUnit>pixel</MeasurementUnit>",
        '    <Processing ID="ocr">',
        f"      <processingStepDescription>{_xml_text(opts.source)}</processingStepDescription>",
        "      <processingSoftware>",
        "    <softwareName>CrispFolio historical_ocr</softwareName>",
        "    <softwareVersion>1</softwareVersion>",
        "      </processingSoftware>",
        "    </Processing>",
        "  </Description>",
        "  <Styles/>",
        "  <Tags>",
        '    <OtherTag ID="tag_main" LABEL="MainZone"/>',
        '    <OtherTag ID="tag_heading" LABEL="Heading"/>',
        '    <OtherTag ID="tag_footnote" LABEL="Footnote"/>',
        *[
            f'    <OtherTag ID="scan_{i}" TYPE="CrispFolioImage" LABEL={_xml_attr(r["source"]["image_name"])}/>'
            for i, r in enumerate(records, 1) if r["source"].get("image_name")
        ],
        "  </Tags>",
        "  <Layout>",
    ]
    for index, record in enumerate(records, 1):
        payload = record["page"]
        page_id = _xml_id(str(record["id"]))
        printed = payload.get("printed_page") or ""
        image_name = record["source"].get("image_name", "")
        out.append(
            f'    <Page ID="page-{page_id}" PHYSICAL_IMG_NR="{index}" '
            f'PRINTED_IMG_NR={_xml_attr(printed)}>'
        )
        out.append('      <PrintSpace>')
        for block_index, block in enumerate(payload.get("blocks", []), 1):
            kind = block.get("type", "paragraph")
            tag_ref = {"heading": "tag_heading", "footnote": "tag_footnote"}.get(kind, "tag_main")
            if image_name:
                tag_ref += f" scan_{index}"
            out.append(
                f'        <TextBlock ID="{page_id}-b{block_index}" '
                f'TAGREFS="{tag_ref}">'
            )
            for line_index, line in enumerate(block_full_lines(block), 1):
                out.append(
                    f'          <TextLine ID="{page_id}-b{block_index}-l{line_index}">'
                    f'<String CONTENT={_xml_attr(line)}/></TextLine>'
                )
            out.append("        </TextBlock>")
        out.append("      </PrintSpace>")
        out.append("    </Page>")
    out += ["  </Layout>", "</alto>", ""]
    return "\n".join(out)


def build_manifest(records: list[dict[str, Any]], opts: Options) -> dict[str, Any]:
    pages = []
    for record in records:
        pages.append(
            {
                "id": record["id"],
                "image": record["source"].get("image_name", ""),
                "leaf": record["source"].get("leaf"),
                "witness": record["source"].get("witness"),
                "image_sha256": record["source"].get("image_sha256"),
                **{k: record["source"][k] for k in ("document", "document_page", "document_sha256")
                   if k in record["source"]},
                "printed_page": record["page"].get("printed_page"),
                "validation_ok": record["validation"]["ok"],
                "validation_errors": record["validation"]["errors"],
                "validation_warnings": record["validation"]["warnings"],
                "metrics": record["metrics"],
                "diff": record["diff"],
                "review_confidence": record["review"].get("confidence"),
                "review_change_count": sum(
                    change.get("before") != change.get("after")
                    for change in record["review"].get("changes", [])
                ),
                "review_notes": record["review"].get("notes", []),
                "passes_used": record["provenance"].get("passes_used"),
                "content_sha256": hashlib.sha256(
                    diplomatic_page_text(record).encode("utf-8")
                ).hexdigest(),
            }
        )
    return {
        "schema_version": SCHEMA_VERSION,
        "id": opts.book_id,
        "title": opts.title,
        "author": opts.author,
        "language": opts.language,
        "licence": opts.licence,
        "source": opts.source,
        "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "models": {"ocr": opts.ocr_model, "review": opts.review_model},
        "pipeline": "2-pass LLM: page OCR then page-grounded LLM review (max 3 passes with repair)",
        "human_review": False,
        "pages": pages,
        "totals": {
            "pages": len(pages),
            "valid": sum(1 for p in pages if p["validation_ok"]),
            "failed": sum(1 for p in pages if not p["validation_ok"]),
            "blocks": sum(p["metrics"]["blocks"] for p in pages),
            "lines": sum(p["metrics"]["lines"] for p in pages),
            "chars": sum(p["metrics"]["chars"] for p in pages),
            "long_s": sum(p["metrics"]["long_s"] for p in pages),
        },
    }


def build_folio_pack(opts: Options, log: Any = None) -> Path | None:
    """Import the generated ALTO into a CrispFolio .folio pack (optional)."""
    if not opts.make_pack:
        return None
    dart = shutil.which("dart")
    if not dart:
        raise RuntimeError("--folio-pack needs the Dart SDK on PATH")
    repo = (opts.folio_repo or Path(__file__).resolve().parents[1]).resolve()
    alto = opts.out / "alto" / f"{opts.book_id}.alto.xml"
    pack_home = opts.out / "packs"
    pack_home.mkdir(parents=True, exist_ok=True)
    command = [
        dart,
        "run",
        str(repo / "packages" / "folio_tools" / "bin" / "folio.dart"),
        "import",
        "alto",
        str(alto),
        f"--id={opts.book_id}",
        f"--title={opts.title}",
        f"--language={opts.language}",
        f"--licence={opts.licence}",
        f"--source={opts.source}",
    ]
    if opts.author:
        command.append(f"--author={opts.author}")
    env = dict(os.environ)
    env["FOLIO_HOME"] = str(pack_home)
    result = subprocess.run(
        command,
        cwd=str(repo),
        env=env,
        capture_output=True,
        text=True,
        timeout=300,
    )
    if result.returncode != 0:
        raise RuntimeError(f"CrispFolio pack import failed: {result.stderr.strip() or result.stdout.strip()}")
    pack = pack_home / f"{opts.book_id}.folio"
    if not pack.exists():
        raise RuntimeError(f"CrispFolio pack import did not create {pack}")
    if log:
        log(f"FOLIO {pack} ({result.stdout.strip()})")
    return pack


def write_combined_outputs(records: list[dict[str, Any]], opts: Options, log: Any = None) -> None:
    tei_dir = opts.out / "tei"
    alto_dir = opts.out / "alto"
    tei_dir.mkdir(parents=True, exist_ok=True)
    alto_dir.mkdir(parents=True, exist_ok=True)
    (tei_dir / f"{opts.book_id}.tei.xml").write_text(build_tei(records, opts), encoding="utf-8")
    (alto_dir / f"{opts.book_id}.alto.xml").write_text(build_alto(records, opts), encoding="utf-8")
    reading_dir = opts.out / "reading"
    reading_dir.mkdir(parents=True, exist_ok=True)
    (reading_dir / f"{opts.book_id}.txt").write_text(continuous_reading(records), encoding="utf-8")
    pack_path = build_folio_pack(opts, log=log)
    manifest = build_manifest(records, opts)
    if pack_path is not None:
        manifest["folio_pack"] = str(pack_path.relative_to(opts.out))
    (opts.out / f"{opts.book_id}.manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8"
    )


# ---------------------------------------------------------------------------
# Inputs and CLI


def _tool(args: list[str]) -> bytes:
    try:
        return subprocess.run(
            args, stdin=subprocess.DEVNULL, capture_output=True, check=True, timeout=90,
            env={**os.environ, "LC_ALL": "C"},
        ).stdout
    except FileNotFoundError as e:
        package = "Poppler" if args[0].startswith("pdf") else "DjVuLibre"
        raise ValueError(f"Install {package} to use {args[0]}") from e
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired) as e:
        raise ValueError(f"{args[0]} could not read the document or exceeded 90 seconds") from e


def _pillow():
    try:
        from PIL import Image
    except ImportError as e:
        raise ValueError("Install Pillow to import TIFF or DjVu pages") from e
    return Image


def _document_count(path: Path) -> int:
    if not 0 < path.stat().st_size <= 512 * 1024**2:
        raise ValueError("Select a nonempty document of at most 512 MiB")
    ext = path.suffix.lower()
    if ext == ".pdf":
        info = _tool(["pdfinfo", str(path.resolve())])
        match = re.search(rb"^Pages:\s+(\d+)", info, re.MULTILINE)
        count = int(match[1]) if match else 0
    elif ext in {".djvu", ".djv"}:
        with path.open("rb") as stream:
            header = stream.read(25).removeprefix(b"AT&T")
        if header[8:16] == b"DJVMDIRM" and len(header) >= 21 and not header[20] & 128:
            raise ValueError("Select a bundled DjVu file instead of an indirect index")
        count = int(_tool(["djvused", str(path.resolve()), "-e", "n"]))
    else:
        with _pillow().open(path, formats=["TIFF"]) as tif:
            count = tif.n_frames
    if not 1 <= count <= 10000:
        raise ValueError("Select a document with 1 to 10000 pages")
    return count


def _render_page(path: Path, page: int) -> bytes:
    """Render a one-based document page locally. Never send the whole document."""
    ext = path.suffix.lower()
    if ext == ".pdf":
        return _tool(["pdftoppm", "-f", str(page), "-l", str(page), "-singlefile",
                      "-scale-to", "2560", "-png", str(path.resolve())])
    if ext in {".djvu", ".djv"}:
        data = _tool(["ddjvu", f"-page={page}", "-size=2560x2560", "-format=ppm",
                      str(path.resolve()), "-"])
        frame = _pillow().open(io.BytesIO(data), formats=["PPM"])
    else:
        frame = _pillow().open(path, formats=["TIFF"])
    with frame:
        if ext in {".tif", ".tiff"}:
            frame.seek(page - 1)
        if frame.width * frame.height > 48_000_000:
            raise ValueError("Scan exceeds 48 megapixels")
        frame.thumbnail((2560, 2560))
        out = io.BytesIO()
        frame.convert("RGB").save(out, format="PNG")
        return out.getvalue()


def _image_files(arg: Path, documents: bool = False) -> list[Path]:
    if arg.is_dir():
        suffixes = IMAGE_SUFFIXES | DOCUMENT_SUFFIXES if documents else IMAGE_SUFFIXES
        return sorted(
            path for path in arg.iterdir() if path.is_file() and path.suffix.lower() in suffixes
        )
    if arg.is_file():
        return [arg]
    raise SystemExit(f"Input path not found: {arg}")


def _expand_input(path: Path) -> list[PageSource]:
    if path.suffix.lower() not in DOCUMENT_SUFFIXES:
        return [PageSource(id=path.stem, image=path)]
    try:
        count = _document_count(path)
    except (OSError, ValueError) as e:
        raise SystemExit(f"{path}: {e}") from e
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    sha = digest.hexdigest()
    return [PageSource(id=f"{path.stem}-{n:04d}", image=Path(f"{path.stem}-{n:04d}.png"),
                       document=path, document_page=n, document_sha256=sha)
            for n in range(1, count + 1)]


def collect_sources(images: list[Path], manifest: Path | None, *, documents: bool = False) -> list[PageSource]:
    sources: list[PageSource] = []
    seen: set[str] = set()
    inputs = [p for arg in images for file in _image_files(arg, documents)
              for p in _expand_input(file)]
    expanded = {p.image.name: p for p in inputs if p.document}
    if len(inputs) > 10000 and expanded:
        raise SystemExit("Select at most 10000 pages")
    if len(expanded) != sum(bool(p.document) for p in inputs):
        raise SystemExit("Documents would generate duplicate scan names")
    if manifest:
        doc = json.loads(manifest.read_text(encoding="utf-8"))
        entries = doc.get("pages", doc) if isinstance(doc, dict) else doc
        if not isinstance(entries, list):
            raise SystemExit("manifest must be a JSON list or an object with a 'pages' list")
        base = manifest.parent
        for entry in entries:
            if isinstance(entry, str):
                entry = {"image": entry}
            if not isinstance(entry, dict) or not entry.get("image"):
                raise SystemExit("manifest entries need an 'image' field")
            hashes = [entry[k] for k in ("sha256", "image_sha256") if entry.get(k) is not None]
            if (any(not isinstance(h, str) or not re.fullmatch(r"[a-fA-F0-9]{64}", h) for h in hashes)
                    or len({h.lower() for h in hashes}) > 1):
                raise SystemExit(f"Invalid or conflicting image checksum for {entry['image']}")
            image = Path(entry["image"])
            source = expanded.get(str(image))
            if source is None:
                if image.suffix.lower() in DOCUMENT_SUFFIXES:
                    raise SystemExit("Pass the document as input and map expanded names such as book-0001.png")
                if entry.get("document_sha256") and (base / "scans" / image.name).is_file():
                    image = base / "scans" / image.name
                elif not image.is_absolute():
                    image = base / image
                if not image.is_file():
                    raise SystemExit(f"Manifest image not found: {image}")
                source = PageSource(id=image.stem, image=image)
            page_id = str(entry.get("id") or image.stem)
            if page_id in seen:
                raise SystemExit(f"duplicate page id in inputs: {page_id}")
            seen.add(page_id)
            sources.append(
                dataclasses.replace(
                    source, id=page_id,
                    witness=str(entry["witness"]) if entry.get("witness") is not None else None,
                    sha256=entry.get("sha256") or entry.get("image_sha256"),
                    printed_page=str(entry["printed_page"]) if entry.get("printed_page") is not None else None,
                    leaf=str(entry["leaf"]) if entry.get("leaf") is not None else None,
                )
            )
    for source in inputs:
        # A map can deliberately select just a few leaves from a large document.
        if manifest and (source.document or source.id in seen):
            continue
        if source.id in seen:
            raise SystemExit(f"duplicate page id in inputs: {source.id}")
        seen.add(source.id)
        sources.append(source)
    for source in sources:
        if source.id in (".", "..") or re.search(r"[/\\\x00]", source.id):
            raise SystemExit(f"unsafe page id: {source.id!r}")
    if not sources:
        raise SystemExit("Give image files/directories or --manifest")
    return sources


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Two-pass LLM diplomatic transcription: Qwen3-VL OCR + DeepSeek page-grounded review"
    )
    parser.add_argument("images", nargs="*", type=Path, help="images, PDF, DjVu, TIFF or directories")
    parser.add_argument("--documents", action="store_true",
                        help="also include PDF, DjVu and TIFF files when scanning directories")
    parser.add_argument("--manifest", type=Path, help="JSON page map: [{id, image, printed_page, leaf}]")
    parser.add_argument("--out", type=Path, required=True, help="output directory")
    parser.add_argument("--drey", action="store_true",
                        help="use Drey 1819 metadata and Fraktur guidance")
    parser.add_argument("--id", dest="book_id", help="book/work id (default: scans)")
    parser.add_argument("--title")
    parser.add_argument("--author")
    parser.add_argument("--language", help="language code (default: und)")
    parser.add_argument("--licence", help="licence (default: LicenseRef-Unknown)")
    parser.add_argument("--source")
    parser.add_argument("--ocr-model", default=DEFAULT_OCR_MODEL)
    parser.add_argument("--review-model", default=DEFAULT_REVIEW_MODEL)
    parser.add_argument("--endpoint", default=DEFAULT_ENDPOINT)
    parser.add_argument("--key-env", action="append", default=None,
                        help="environment variable name for the API key (default: OPENROUTER_API_KEY4, OPENROUTER_API_KEY)")
    parser.add_argument("--env-file", action="append", type=Path, default=[],
                        help="KEY=VALUE file to read API keys from (repeatable)")
    parser.add_argument("--offline", action="store_true", help="revalidate and export cached pages without API requests")
    parser.add_argument("--fraktur", action="store_true", help="check for lost long s on full Fraktur pages")
    parser.add_argument("--workers", type=int, default=4)
    parser.add_argument("--timeout", type=float, default=300.0)
    parser.add_argument("--max-tokens", type=int, default=8192)
    parser.add_argument("--no-response-format", action="store_true",
                        help="do not send response_format=json_object (prompt-only JSON)")
    parser.add_argument("--force", action="store_true", help="redo pages even if final page JSON exists")
    parser.add_argument("--folio-pack", action="store_true", help="also import the ALTO into a CrispFolio .folio pack")
    parser.add_argument("--folio-repo", type=Path, default=None,
                        help="CrispFolio checkout containing packages/folio_tools (default: this checkout)")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    sources = collect_sources(args.images, args.manifest, documents=args.documents)
    if args.book_id is None:
        args.book_id = "drey" if args.drey else "scans"
    key_names = args.key_env or ["OPENROUTER_API_KEY4", "OPENROUTER_API_KEY"]
    if args.offline and args.force:
        parser.error("--offline and --force cannot be combined")
    if not args.book_id or args.book_id in (".", "..") or re.search(r"[/\\\x00]", args.book_id):
        parser.error("Choose a book id without path separators")
    api_key = "" if args.offline else resolve_api_key(args.env_file, key_names)
    args.out.mkdir(parents=True, exist_ok=True)
    opts = Options(
        out=args.out,
        book_id=args.book_id,
        title=args.title or ("Kurze Einleitung in das Studium der Theologie" if args.drey else "Scanned document"),
        author=args.author or ("Johann Sebastian Drey" if args.drey else None),
        language=args.language or ("de" if args.drey else "und"),
        licence=args.licence or ("LicenseRef-Public-Domain" if args.drey else "LicenseRef-Unknown"),
        source=args.source or ("Internet Archive kurzeeinleitung00dreygoog" if args.drey else "Local scans"),
        ocr_model=args.ocr_model,
        review_model=args.review_model,
        api_key=api_key,
        endpoint=args.endpoint,
        workers=max(1, args.workers),
        timeout=args.timeout,
        max_tokens=args.max_tokens,
        force=args.force,
        response_format=not args.no_response_format,
        make_pack=args.folio_pack,
        folio_repo=args.folio_repo,
        fraktur=args.fraktur or args.drey,
        offline=args.offline,
    )

    def log(message: str) -> None:
        print(message, file=sys.stderr, flush=True)

    records_by_id: dict[str, dict[str, Any]] = {}
    failures: list[tuple[str, str]] = []

    def run(source: PageSource) -> dict[str, Any]:
        return process_page(source, opts, log=log)

    if len(sources) == 1 or opts.workers == 1:
        for source in sources:
            try:
                record = run(source)
                records_by_id[source.id] = record
            except Exception as exc:  # keep batch moving; report at end
                failures.append((source.id, str(exc)))
                log(f"FAIL {source.id}: {exc}")
    else:
        with concurrent.futures.ThreadPoolExecutor(max_workers=opts.workers) as pool:
            futures = {pool.submit(run, source): source for source in sources}
            for future in concurrent.futures.as_completed(futures):
                source = futures[future]
                try:
                    records_by_id[source.id] = future.result()
                except Exception as exc:
                    failures.append((source.id, str(exc)))
                    log(f"FAIL {source.id}: {exc}")

    records = [records_by_id[s.id] for s in sources if s.id in records_by_id]
    invalid = [r["id"] for r in records if not r["validation"]["ok"]]
    if records and not failures and not invalid:
        write_combined_outputs(records, opts, log=log)
    elif records:
        log("Partial or invalid run. Saved page records only. Any prior combined files are unchanged.")
    if log:
        log(
            f"COMPLETE pages={len(records)}/{len(sources)} failed_requests={len(failures)} "
            f"invalid={len(invalid)} out={opts.out}"
        )
    for page_id in invalid:
        record = records_by_id[page_id]
        for error in record["validation"]["errors"]:
            log(f"VALIDATION {page_id}: {error}")
    if failures:
        for page_id, error in failures:
            log(f"ERROR {page_id}: {error}")
        return 1
    return 1 if invalid else 0


if __name__ == "__main__":
    raise SystemExit(main())
