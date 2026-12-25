"""Hardened CPU-only CrispFolio companion server for crispstro.be.

Zero external runtime dependencies (Python 3.11+ standard library only) so the
attack surface stays minimal and tests run anywhere. Designed to run behind
Caddy/Nginx in a non-root read-only container.

Security invariants enforced at every boundary:
- No anonymous writes or OCR: every mutating/OCR endpoint requires a valid
  HMAC-SHA256 session token issued via GitHub OAuth, ORCID OAuth, or an
  explicitly configured admin Bearer token.
- Strict CORS origin allow-list (never '*' on authenticated endpoints).
- IIIF CORS proxy (`/api/iiif-proxy`): institutional host allow-list, IIIF
  image path regex, DNS pre-resolution with RFC1918/loopback/link-local/
  reserved IP blocking, HTTP redirects disabled, `image/*` MIME verification,
  15 MiB streaming cap, disk cache, and per-IP rate limiting.
- Contribution intake (`POST /api/contributions`): 20 MiB cap, zip-bomb and
  path-traversal guard, `manifest.json` (`crispfolio-contribution/v1`) schema +
  per-file SHA-256 verification, DTD/XXE-blocked TEI XML validation, SPDX open-
  licence allow-list, per-user daily & pending-count quotas, quarantined storage
  outside any web root.
- Collaborative proofreading locks (`GET/PUT /api/books/<id>/pages/<n>`):
  optimistic concurrency (`ETag` / `If-Match` -> 412), 10-lock/user 30-min TTL,
  and server-enforced `validator_id != proofreader_id` (403 on self-validation).
- Optional CPU Tesseract OCR (`POST /api/ocr`): authenticated only, per-user
  daily quota, 10 MiB image cap, language allow-list, 15 s timeout, shell=False.
"""

from __future__ import annotations

import base64
import hashlib
import hmac
import io
import ipaddress
import json
import os
import re
import secrets
import socket
import sqlite3
import subprocess
import tempfile
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
import zipfile
from dataclasses import dataclass, field
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any, Callable

# ---------------------------------------------------------------------------
# Security allow-lists and hard limits
# ---------------------------------------------------------------------------

DEFAULT_ALLOWED_ORIGINS = frozenset(
    {
        "https://crispstrobe.github.io",
        "https://folio.crispstro.be",
        "https://crispstro.be",
    }
)

DEFAULT_IIIF_HOSTS = frozenset(
    {
        "api.digitale-sammlungen.de",
        "gallica.bnf.fr",
        "content.staatsbibliothek-berlin.de",
        "sammlungen.ub.uni-frankfurt.de",
        "www.e-codices.unifr.ch",
        "digi.vatlib.it",
        "iiif.bodleian.ox.ac.uk",
        "iiif.lib.harvard.edu",
        "iiif.archive.org",
        "fragmentarium.ms",
        "iiif.ub.uni-leipzig.de",
    }
)

ALLOWED_LICENCES = frozenset({"CC0-1.0", "CC-BY-4.0", "CC-BY-SA-4.0", "Public-Domain"})
ALLOWED_CONTRIBUTION_KINDS = frozenset({"ocr-correction", "translation", "edition"})
ALLOWED_PROOFREAD_STATUSES = frozenset({"unproofread", "problematic", "proofread", "validated"})
ALLOWED_OCR_LANGS = frozenset(
    {
        "lat",
        "grc",
        "deu",
        "deu_frak",
        "frk",
        "eng",
        "fra",
        "heb",
        "ara",
        "syr",
        "ita",
        "spa",
    }
)

# Maps ISO 639-1/639-3 CrispFolio language codes to Tesseract traineddata codes.
LANGUAGE_TO_TESSERACT = {
    "la": "lat",
    "lat": "lat",
    "grc": "grc",
    "de": "deu",
    "deu": "deu",
    "deu_frak": "deu_frak",
    "frk": "frk",
    "fraktur": "frk",
    "en": "eng",
    "eng": "eng",
    "fr": "fra",
    "fra": "fra",
    "hbo": "heb",
    "he": "heb",
    "heb": "heb",
    "ar": "ara",
    "ara": "ara",
    "syc": "syr",
    "syr": "syr",
    "it": "ita",
    "es": "spa",
}

IIIF_IMAGE_PATH_RE = re.compile(
    r"^/[^\s?#]+/(?:full|square|\d+,\d+,\d+,\d+|pct:[\d.,]+)/(?:max|full|!?\d*,\d*|pct:[\d.]+)/"
    r"!?[0-9.]+/(?:default|color|gray|bitonal|native)\.(?:jpg|jpeg|png|webp|tif|tiff)$",
    re.IGNORECASE,
)
TARGET_PATH_RE = re.compile(
    r"^authors/[a-z0-9-]+/works/[a-z0-9-]+/[a-z0-9-]+/[a-z0-9-]+-(?:ocr-correction|translation|edition)\.tei\.xml$"
)
BOOK_ID_RE = re.compile(r"^[a-zA-Z0-9._-]{1,120}$")
PAGE_ID_RE = re.compile(r"^[a-zA-Z0-9._-]{1,64}$")
XML_FORBIDDEN_RE = re.compile(rb"<!(?:DOCTYPE|ENTITY)\b", re.IGNORECASE)

MAX_CONTRIBUTION_BYTES = 20 * 1024 * 1024
MAX_ZIP_UNCOMPRESSED_BYTES = 100 * 1024 * 1024
MAX_ZIP_FILES = 50
MAX_IIIF_IMAGE_BYTES = 15 * 1024 * 1024
MAX_OCR_IMAGE_BYTES = 10 * 1024 * 1024
MAX_CONTRIB_PER_DAY = 5
MAX_PENDING_CONTRIB = 3
MAX_OCR_PER_DAY = 50
MAX_LOCKS_PER_USER = 10
LOCK_TTL_SECONDS = 30 * 60
IIIF_RATE_LIMIT_PER_MIN = 60


@dataclass
class ServerConfig:
    data_dir: Path
    session_secret: bytes
    allowed_origins: frozenset[str] = DEFAULT_ALLOWED_ORIGINS
    iiif_hosts: frozenset[str] = DEFAULT_IIIF_HOSTS
    admin_token: str = ""
    github_client_id: str = ""
    github_client_secret: str = ""
    orcid_client_id: str = ""
    orcid_client_secret: str = ""
    public_base_url: str = "https://crispstro.be"
    max_contrib_per_day: int = MAX_CONTRIB_PER_DAY
    max_pending_contrib: int = MAX_PENDING_CONTRIB
    max_ocr_per_day: int = MAX_OCR_PER_DAY
    iiif_rate_per_min: int = IIIF_RATE_LIMIT_PER_MIN
    # Injectable seams for deterministic security testing (never hit network/subprocess in tests).
    dns_resolver: Callable[[str], list[str]] | None = None
    iiif_fetcher: Callable[[str, str], tuple[int, str, bytes]] | None = None
    ocr_runner: Callable[[bytes, str], str] | None = None
    clock: Callable[[], float] = time.time


class ApiError(Exception):
    def __init__(self, status: int, message: str):
        super().__init__(message)
        self.status = status
        self.message = message


# ---------------------------------------------------------------------------
# Signed stateless session tokens (HMAC-SHA256)
# ---------------------------------------------------------------------------


def issue_session_token(
    secret: bytes,
    user_id: str,
    provider: str,
    *,
    display_name: str = "",
    ttl_seconds: int = 7 * 24 * 3600,
    now: float | None = None,
) -> str:
    payload = {
        "sub": user_id,
        "prv": provider,
        "name": display_name or user_id,
        "exp": int((now if now is not None else time.time()) + ttl_seconds),
    }
    encoded = base64.urlsafe_b64encode(
        json.dumps(payload, separators=(",", ":"), sort_keys=True).encode("utf-8")
    ).rstrip(b"=")
    sig = base64.urlsafe_b64encode(
        hmac.new(secret, encoded, hashlib.sha256).digest()
    ).rstrip(b"=")
    return f"{encoded.decode('ascii')}.{sig.decode('ascii')}"


def verify_session_token(
    secret: bytes, token: str, *, now: float | None = None
) -> dict[str, Any] | None:
    parts = token.split(".")
    if len(parts) != 2:
        return None
    raw_payload, raw_sig = parts[0].encode("ascii"), parts[1].encode("ascii")
    expected_sig = base64.urlsafe_b64encode(
        hmac.new(secret, raw_payload, hashlib.sha256).digest()
    ).rstrip(b"=")
    if not hmac.compare_digest(raw_sig, expected_sig):
        return None
    padded = raw_payload + b"=" * ((4 - len(raw_payload) % 4) % 4)
    try:
        data = json.loads(base64.urlsafe_b64decode(padded).decode("utf-8"))
    except (ValueError, UnicodeDecodeError):
        return None
    if not isinstance(data, dict) or not data.get("sub"):
        return None
    current = now if now is not None else time.time()
    if int(data.get("exp", 0)) < int(current):
        return None
    return data


# ---------------------------------------------------------------------------
# SSRF-proof IIIF URL & IP validation
# ---------------------------------------------------------------------------


def _is_forbidden_ip(ip_str: str) -> bool:
    ip = ipaddress.ip_address(ip_str)
    return (
        ip.is_private
        or ip.is_loopback
        or ip.is_link_local
        or ip.is_multicast
        or ip.is_reserved
        or ip.is_unspecified
    )


def _default_resolve_ips(host: str) -> list[str]:
    infos = socket.getaddrinfo(host, 443, type=socket.SOCK_STREAM)
    return sorted({info[4][0] for info in infos})


def validate_iiif_url(
    url: str,
    *,
    allowed_hosts: frozenset[str] = DEFAULT_IIIF_HOSTS,
    dns_resolver: Callable[[str], list[str]] | None = None,
) -> tuple[str, str]:
    """Validates an IIIF image URL against host allow-list, path syntax, and DNS/IP rules.

    Returns `(canonical_url, host)` or raises `ApiError`.
    """
    parsed = urllib.parse.urlsplit(url.strip())
    if parsed.scheme != "https":
        raise ApiError(403, "Only HTTPS IIIF image URLs are allowed.")
    if parsed.username or parsed.password or parsed.fragment:
        raise ApiError(403, "Credentials and fragments are forbidden in IIIF URLs.")
    if parsed.port not in (None, 443):
        raise ApiError(403, "Non-standard ports are forbidden in IIIF URLs.")
    host = (parsed.hostname or "").lower()
    if host not in allowed_hosts:
        raise ApiError(403, f"Host '{host}' is not in the institutional IIIF allow-list.")
    if ".." in parsed.path or not IIIF_IMAGE_PATH_RE.match(parsed.path):
        raise ApiError(400, "URL path is not a recognised IIIF Image API image request.")

    resolve = dns_resolver or _default_resolve_ips
    try:
        ips = resolve(host)
    except OSError as exc:
        raise ApiError(502, f"DNS resolution failed for '{host}': {exc}") from exc
    if not ips:
        raise ApiError(502, f"No IP addresses resolved for '{host}'.")
    for ip_str in ips:
        if _is_forbidden_ip(ip_str):
            raise ApiError(403, f"Blocked private/non-public IP address for '{host}'.")
    return urllib.parse.urlunsplit(("https", host, parsed.path, "", "")), host


class _NoRedirectHandler(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):  # type: ignore[override]
        raise ApiError(403, "HTTP redirects are disabled on the IIIF proxy.")


def _default_fetch_iiif(url: str, host: str) -> tuple[int, str, bytes]:
    opener = urllib.request.build_opener(_NoRedirectHandler())
    req = urllib.request.Request(
        url, headers={"User-Agent": "CrispFolio-IIIF-Proxy/1.0 (+https://crispstro.be)"}
    )
    try:
        with opener.open(req, timeout=15) as resp:
            ctype = (resp.headers.get("Content-Type") or "").split(";")[0].strip().lower()
            chunks: list[bytes] = []
            total = 0
            while True:
                buf = resp.read(65536)
                if not buf:
                    break
                total += len(buf)
                if total > MAX_IIIF_IMAGE_BYTES:
                    raise ApiError(413, "IIIF image exceeds the 15 MiB size limit.")
                chunks.append(buf)
            return resp.status, ctype, b"".join(chunks)
    except ApiError:
        raise
    except urllib.error.HTTPError as exc:
        raise ApiError(502, f"Upstream IIIF server returned HTTP {exc.code}.") from exc
    except OSError as exc:
        raise ApiError(502, f"Upstream IIIF request failed: {exc}") from exc


# ---------------------------------------------------------------------------
# Contribution zip validation (zip-bomb, path traversal, XXE, SHA-256, SPDX)
# ---------------------------------------------------------------------------


def validate_contribution_archive(zip_bytes: bytes) -> dict[str, Any]:
    """Validates a `.crisp-contrib.zip` payload and returns its verified manifest."""
    if not zip_bytes:
        raise ApiError(400, "Contribution archive is empty.")
    if len(zip_bytes) > MAX_CONTRIBUTION_BYTES:
        raise ApiError(413, "Contribution archive exceeds the 20 MiB limit.")
    try:
        zf = zipfile.ZipFile(io.BytesIO(zip_bytes), "r")
    except zipfile.BadZipFile as exc:
        raise ApiError(400, "Invalid ZIP archive.") from exc

    with zf:
        infos = zf.infolist()
        if len(infos) > MAX_ZIP_FILES:
            raise ApiError(400, f"Archive contains too many files (max {MAX_ZIP_FILES}).")

        total_uncompressed = 0
        files: dict[str, bytes] = {}
        for info in infos:
            name = info.filename
            if name.startswith("/") or name.startswith("\\") or ".." in Path(name).parts:
                raise ApiError(400, f"Unsafe archive entry path: {name}")
            if info.file_size > MAX_ZIP_UNCOMPRESSED_BYTES:
                raise ApiError(413, "Archive entry exceeds uncompressed size limit (zip-bomb guard).")
            # Stream-read with hard byte cap so spoofed ZIP headers cannot bypass limit.
            with zf.open(info, "r") as stream:
                data = stream.read(MAX_ZIP_UNCOMPRESSED_BYTES - total_uncompressed + 1)
            total_uncompressed += len(data)
            if total_uncompressed > MAX_ZIP_UNCOMPRESSED_BYTES:
                raise ApiError(413, "Archive exceeds 100 MiB uncompressed limit (zip-bomb guard).")
            files[name] = data

    if "manifest.json" not in files or "text.tei.xml" not in files:
        raise ApiError(400, "Contribution archive must contain manifest.json and text.tei.xml.")

    try:
        manifest = json.loads(files["manifest.json"].decode("utf-8"))
    except (ValueError, UnicodeDecodeError) as exc:
        raise ApiError(400, "manifest.json is not valid UTF-8 JSON.") from exc
    if not isinstance(manifest, dict):
        raise ApiError(400, "manifest.json must be a JSON object.")

    if manifest.get("schema") != "crispfolio-contribution/v1":
        raise ApiError(400, "Unsupported contribution manifest schema.")
    if manifest.get("licence") not in ALLOWED_LICENCES:
        raise ApiError(400, f"Unsupported open licence: {manifest.get('licence')!r}")
    if manifest.get("kind") not in ALLOWED_CONTRIBUTION_KINDS:
        raise ApiError(400, f"Unsupported contribution kind: {manifest.get('kind')!r}")
    target_path = str(manifest.get("targetPath") or "")
    if not TARGET_PATH_RE.match(target_path):
        raise ApiError(400, "Invalid canonical targetPath in manifest.json.")
    for required_field in ("author", "work", "language", "contributor"):
        if not str(manifest.get(required_field) or "").strip():
            raise ApiError(400, f"Missing required manifest field: {required_field}")

    # Verify declared per-file SHA-256 checksums.
    declared_files = manifest.get("files")
    if not isinstance(declared_files, dict) or "text.tei.xml" not in declared_files:
        raise ApiError(400, "manifest.json must declare SHA-256 checksums for text.tei.xml.")
    for fname, meta in declared_files.items():
        if fname not in files or not isinstance(meta, dict):
            raise ApiError(400, f"Declared file missing from archive: {fname}")
        actual_sha = hashlib.sha256(files[fname]).hexdigest()
        if meta.get("sha256") != actual_sha:
            raise ApiError(400, f"SHA-256 checksum mismatch for {fname}.")

    # Reject DTD/ENTITY declarations before XML parsing to prevent XXE / billion laughs.
    tei_bytes = files["text.tei.xml"]
    if XML_FORBIDDEN_RE.search(tei_bytes):
        raise ApiError(400, "XML DOCTYPE/ENTITY declarations are forbidden.")
    try:
        ET.fromstring(tei_bytes)
    except ET.ParseError as exc:
        raise ApiError(400, f"text.tei.xml is not well-formed XML: {exc}") from exc

    return manifest


# ---------------------------------------------------------------------------
# CPU Tesseract OCR runner (authenticated, strict language allow-list, no shell)
# ---------------------------------------------------------------------------


def _default_run_tesseract(image_bytes: bytes, tess_lang: str) -> str:
    with tempfile.NamedTemporaryFile(suffix=".img", delete=True) as tmp:
        tmp.write(image_bytes)
        tmp.flush()
        try:
            proc = subprocess.run(
                ["tesseract", tmp.name, "stdout", "-l", tess_lang],
                capture_output=True,
                timeout=15,
                check=False,
                shell=False,
            )
        except FileNotFoundError as exc:
            raise ApiError(503, "Tesseract OCR is not installed on this server.") from exc
        except subprocess.TimeoutExpired as exc:
            raise ApiError(504, "OCR timed out after 15 seconds.") from exc
        if proc.returncode != 0:
            err = proc.stderr.decode("utf-8", errors="replace").strip()
            raise ApiError(502, f"Tesseract failed: {err[:200]}")
        return proc.stdout.decode("utf-8", errors="replace").strip()


# ---------------------------------------------------------------------------
# Stateful SQLite-backed service core (callable directly in unit tests)
# ---------------------------------------------------------------------------


class CrispFolioServer:
    def __init__(self, config: ServerConfig):
        self.config = config
        self.config.data_dir.mkdir(parents=True, exist_ok=True)
        self.quarantine_dir = self.config.data_dir / "contributions"
        self.quarantine_dir.mkdir(parents=True, exist_ok=True)
        self.cache_dir = self.config.data_dir / "iiif_cache"
        self.cache_dir.mkdir(parents=True, exist_ok=True)
        self.db_path = self.config.data_dir / "crispfolio.sqlite3"
        self._lock = threading.Lock()
        self._ip_hits: dict[str, list[float]] = {}
        self._init_db()

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(self.db_path)
        conn.row_factory = sqlite3.Row
        return conn

    def _init_db(self) -> None:
        with self._connect() as conn:
            conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS contributions (
                    id TEXT PRIMARY KEY,
                    user_id TEXT NOT NULL,
                    file_name TEXT NOT NULL,
                    target_path TEXT NOT NULL,
                    licence TEXT NOT NULL,
                    kind TEXT NOT NULL,
                    status TEXT NOT NULL DEFAULT 'pending',
                    sha256 TEXT NOT NULL,
                    created_at INTEGER NOT NULL
                );
                CREATE TABLE IF NOT EXISTS ocr_usage (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    user_id TEXT NOT NULL,
                    created_at INTEGER NOT NULL
                );
                CREATE TABLE IF NOT EXISTS page_states (
                    book_id TEXT NOT NULL,
                    page_id TEXT NOT NULL,
                    text TEXT NOT NULL,
                    status TEXT NOT NULL,
                    proofreader_id TEXT NOT NULL DEFAULT '',
                    validator_id TEXT NOT NULL DEFAULT '',
                    locked_by TEXT NOT NULL DEFAULT '',
                    lock_expires_at INTEGER NOT NULL DEFAULT 0,
                    etag TEXT NOT NULL,
                    updated_at INTEGER NOT NULL,
                    PRIMARY KEY (book_id, page_id)
                );
                """
            )

    def _now(self) -> float:
        return self.config.clock()

    def cors_headers(self, origin: str | None) -> dict[str, str]:
        if origin and origin in self.config.allowed_origins:
            return {
                "Access-Control-Allow-Origin": origin,
                "Access-Control-Allow-Headers": "Authorization, Content-Type, If-Match",
                "Access-Control-Allow-Methods": "GET, POST, PUT, OPTIONS",
                "Vary": "Origin",
            }
        return {"Vary": "Origin"}

    def authenticate(self, auth_header: str | None) -> dict[str, Any]:
        if not auth_header or not auth_header.startswith("Bearer "):
            raise ApiError(401, "Authentication required (GitHub or ORCID session token).")
        token = auth_header[7:].strip()
        if not token:
            raise ApiError(401, "Empty Bearer token.")
        if self.config.admin_token and hmac.compare_digest(token, self.config.admin_token):
            return {"sub": "admin", "prv": "admin", "name": "Admin"}
        claims = verify_session_token(self.config.session_secret, token, now=self._now())
        if claims is None:
            raise ApiError(401, "Invalid or expired session token.")
        return claims

    def _check_ip_rate(self, client_ip: str) -> None:
        now = self._now()
        window_start = now - 60.0
        with self._lock:
            hits = [t for t in self._ip_hits.get(client_ip, []) if t >= window_start]
            if len(hits) >= self.config.iiif_rate_per_min:
                self._ip_hits[client_ip] = hits
                raise ApiError(429, "Rate limit exceeded; please retry in a minute.")
            hits.append(now)
            self._ip_hits[client_ip] = hits

    def handle_health(self) -> tuple[int, dict[str, str], bytes]:
        body = {
            "status": "ok",
            "service": "crispfolio-companion",
            "auth": {
                "github": bool(self.config.github_client_id),
                "orcid": bool(self.config.orcid_client_id),
            },
            "iiif_hosts": sorted(self.config.iiif_hosts),
        }
        return 200, {"Content-Type": "application/json"}, json.dumps(body).encode("utf-8")

    def handle_iiif_proxy(
        self, raw_url: str, *, client_ip: str = "127.0.0.1"
    ) -> tuple[int, dict[str, str], bytes]:
        self._check_ip_rate(client_ip)
        canonical, host = validate_iiif_url(
            raw_url,
            allowed_hosts=self.config.iiif_hosts,
            dns_resolver=self.config.dns_resolver,
        )
        cache_key = hashlib.sha256(canonical.encode("utf-8")).hexdigest()
        cache_file = self.cache_dir / f"{cache_key}.bin"
        meta_file = self.cache_dir / f"{cache_key}.ctype"
        if cache_file.exists() and meta_file.exists():
            return (
                200,
                {
                    "Content-Type": meta_file.read_text("utf-8").strip(),
                    "Cache-Control": "public, max-age=86400",
                    "X-Cache": "HIT",
                },
                cache_file.read_bytes(),
            )

        fetcher = self.config.iiif_fetcher or _default_fetch_iiif
        status, ctype, payload = fetcher(canonical, host)
        if status != 200:
            raise ApiError(502, f"Upstream IIIF server returned HTTP {status}.")
        if not ctype.startswith("image/"):
            raise ApiError(415, f"Upstream response is not an image (got '{ctype}').")
        if len(payload) > MAX_IIIF_IMAGE_BYTES:
            raise ApiError(413, "IIIF image exceeds the 15 MiB size limit.")

        cache_file.write_bytes(payload)
        meta_file.write_text(ctype, encoding="utf-8")
        return (
            200,
            {"Content-Type": ctype, "Cache-Control": "public, max-age=86400", "X-Cache": "MISS"},
            payload,
        )

    def handle_contribution(
        self, body_bytes: bytes, *, auth_header: str | None
    ) -> tuple[int, dict[str, str], bytes]:
        claims = self.authenticate(auth_header)
        user_id = str(claims["sub"])
        if len(body_bytes) > MAX_CONTRIBUTION_BYTES * 2:
            raise ApiError(413, "Request payload too large.")
        try:
            payload = json.loads(body_bytes.decode("utf-8"))
        except (ValueError, UnicodeDecodeError) as exc:
            raise ApiError(400, "Invalid JSON payload.") from exc
        if not isinstance(payload, dict) or not isinstance(payload.get("archiveBase64"), str):
            raise ApiError(400, "Payload must include base64-encoded archiveBase64.")
        try:
            zip_bytes = base64.b64decode(payload["archiveBase64"], validate=True)
        except ValueError as exc:
            raise ApiError(400, "Invalid base64 archiveBase64.") from exc

        manifest = validate_contribution_archive(zip_bytes)
        now = int(self._now())
        day_ago = now - 86400
        with self._lock, self._connect() as conn:
            daily_count = conn.execute(
                "SELECT COUNT(*) FROM contributions WHERE user_id = ? AND created_at >= ?",
                (user_id, day_ago),
            ).fetchone()[0]
            if daily_count >= self.config.max_contrib_per_day:
                raise ApiError(429, "Daily contribution quota exceeded.")
            pending_count = conn.execute(
                "SELECT COUNT(*) FROM contributions WHERE user_id = ? AND status = 'pending'",
                (user_id,),
            ).fetchone()[0]
            if pending_count >= self.config.max_pending_contrib:
                raise ApiError(429, "Maximum open pending contributions reached; wait for review.")

            archive_sha = hashlib.sha256(zip_bytes).hexdigest()
            contrib_id = f"{now}-{archive_sha[:10]}-{secrets.token_hex(4)}"
            safe_name = re.sub(r"[^a-zA-Z0-9._-]", "_", str(payload.get("fileName") or "contrib.zip"))
            if not safe_name.endswith(".zip"):
                safe_name += ".zip"
            out_path = self.quarantine_dir / f"{contrib_id}-{safe_name}"
            out_path.write_bytes(zip_bytes)
            conn.execute(
                """
                INSERT INTO contributions
                    (id, user_id, file_name, target_path, licence, kind, status, sha256, created_at)
                VALUES (?, ?, ?, ?, ?, ?, 'pending', ?, ?)
                """,
                (
                    contrib_id,
                    user_id,
                    safe_name,
                    manifest["targetPath"],
                    manifest["licence"],
                    manifest["kind"],
                    archive_sha,
                    now,
                ),
            )
        resp = {
            "id": contrib_id,
            "status": "pending",
            "targetPath": manifest["targetPath"],
            "licence": manifest["licence"],
            "sha256": archive_sha,
        }
        return 201, {"Content-Type": "application/json"}, json.dumps(resp).encode("utf-8")

    def handle_ocr(
        self, body_bytes: bytes, *, auth_header: str | None
    ) -> tuple[int, dict[str, str], bytes]:
        claims = self.authenticate(auth_header)
        user_id = str(claims["sub"])
        if len(body_bytes) > MAX_OCR_IMAGE_BYTES * 2:
            raise ApiError(413, "OCR payload exceeds maximum allowed size.")
        try:
            payload = json.loads(body_bytes.decode("utf-8"))
        except (ValueError, UnicodeDecodeError) as exc:
            raise ApiError(400, "Invalid JSON payload.") from exc
        if not isinstance(payload, dict) or not isinstance(payload.get("image_base64"), str):
            raise ApiError(400, "Payload must include image_base64.")
        try:
            image_bytes = base64.b64decode(payload["image_base64"], validate=True)
        except ValueError as exc:
            raise ApiError(400, "Invalid base64 image_base64.") from exc
        if not image_bytes or len(image_bytes) > MAX_OCR_IMAGE_BYTES:
            raise ApiError(413, "OCR image must be non-empty and at most 10 MiB.")

        raw_lang = str(payload.get("language") or "lat").strip().lower()
        tess_lang = LANGUAGE_TO_TESSERACT.get(raw_lang, raw_lang)
        if tess_lang not in ALLOWED_OCR_LANGS:
            raise ApiError(400, f"Unsupported OCR language '{raw_lang}'.")

        now = int(self._now())
        day_ago = now - 86400
        with self._lock, self._connect() as conn:
            used = conn.execute(
                "SELECT COUNT(*) FROM ocr_usage WHERE user_id = ? AND created_at >= ?",
                (user_id, day_ago),
            ).fetchone()[0]
            if used >= self.config.max_ocr_per_day:
                raise ApiError(429, "Daily OCR quota exceeded.")
            conn.execute(
                "INSERT INTO ocr_usage (user_id, created_at) VALUES (?, ?)", (user_id, now)
            )

        runner = self.config.ocr_runner or _default_run_tesseract
        text = runner(image_bytes, tess_lang)
        resp = {"text": text, "language": tess_lang, "engine": "tesseract"}
        return 200, {"Content-Type": "application/json"}, json.dumps(resp).encode("utf-8")

    def handle_get_page(
        self, book_id: str, page_id: str, *, auth_header: str | None
    ) -> tuple[int, dict[str, str], bytes]:
        self.authenticate(auth_header)
        if not BOOK_ID_RE.match(book_id) or not PAGE_ID_RE.match(page_id):
            raise ApiError(400, "Invalid book_id or page_id.")
        with self._connect() as conn:
            row = conn.execute(
                "SELECT * FROM page_states WHERE book_id = ? AND page_id = ?", (book_id, page_id)
            ).fetchone()
        if row is None:
            empty = {
                "book_id": book_id,
                "page_id": page_id,
                "text": "",
                "status": "unproofread",
                "proofreader_id": "",
                "validator_id": "",
                "locked_by": "",
            }
            return (
                200,
                {"Content-Type": "application/json", "ETag": '"empty"'},
                json.dumps(empty).encode("utf-8"),
            )
        now = int(self._now())
        locked_by = row["locked_by"] if row["lock_expires_at"] > now else ""
        data = {
            "book_id": row["book_id"],
            "page_id": row["page_id"],
            "text": row["text"],
            "status": row["status"],
            "proofreader_id": row["proofreader_id"],
            "validator_id": row["validator_id"],
            "locked_by": locked_by,
        }
        return (
            200,
            {"Content-Type": "application/json", "ETag": f'"{row["etag"]}"'},
            json.dumps(data).encode("utf-8"),
        )

    def handle_put_page(
        self,
        book_id: str,
        page_id: str,
        body_bytes: bytes,
        *,
        auth_header: str | None,
        if_match: str | None = None,
    ) -> tuple[int, dict[str, str], bytes]:
        claims = self.authenticate(auth_header)
        user_id = str(claims["sub"])
        if not BOOK_ID_RE.match(book_id) or not PAGE_ID_RE.match(page_id):
            raise ApiError(400, "Invalid book_id or page_id.")
        try:
            payload = json.loads(body_bytes.decode("utf-8"))
        except (ValueError, UnicodeDecodeError) as exc:
            raise ApiError(400, "Invalid JSON payload.") from exc
        if not isinstance(payload, dict):
            raise ApiError(400, "Payload must be a JSON object.")

        text = str(payload.get("text") or "")
        status = str(payload.get("status") or "unproofread")
        acquire_lock = bool(payload.get("lock", False))
        if status not in ALLOWED_PROOFREAD_STATUSES:
            raise ApiError(400, f"Invalid proofread status: {status!r}")
        if len(text) > 500_000:
            raise ApiError(413, "Page text exceeds 500 KB limit.")

        now = int(self._now())
        with self._lock, self._connect() as conn:
            row = conn.execute(
                "SELECT * FROM page_states WHERE book_id = ? AND page_id = ?", (book_id, page_id)
            ).fetchone()
            current_etag = row["etag"] if row else "empty"
            if if_match is not None and if_match.strip('"') != current_etag:
                raise ApiError(412, "Page was modified by another scholar (ETag mismatch).")
            if row and row["locked_by"] and row["lock_expires_at"] > now and row["locked_by"] != user_id:
                raise ApiError(423, f"Page is currently locked by {row['locked_by']}.")

            proofreader_id = row["proofreader_id"] if row else ""
            validator_id = row["validator_id"] if row else ""
            if status == "proofread":
                proofreader_id = user_id
                validator_id = ""
            elif status == "validated":
                if not proofreader_id:
                    raise ApiError(403, "Page must be proofread before it can be validated.")
                if proofreader_id == user_id:
                    raise ApiError(
                        403,
                        "Independent second scholar required: proofreader cannot self-validate.",
                    )
                validator_id = user_id

            locked_by = ""
            lock_expires_at = 0
            if acquire_lock:
                active_locks = conn.execute(
                    "SELECT COUNT(*) FROM page_states WHERE locked_by = ? AND lock_expires_at > ?",
                    (user_id, now),
                ).fetchone()[0]
                already_holds = bool(
                    row and row["locked_by"] == user_id and row["lock_expires_at"] > now
                )
                if not already_holds and active_locks >= MAX_LOCKS_PER_USER:
                    raise ApiError(429, f"Maximum {MAX_LOCKS_PER_USER} concurrent page locks reached.")
                locked_by = user_id
                lock_expires_at = now + LOCK_TTL_SECONDS

            new_etag = hashlib.sha256(
                f"{book_id}:{page_id}:{text}:{status}:{proofreader_id}:{validator_id}:{now}".encode(
                    "utf-8"
                )
            ).hexdigest()[:16]
            conn.execute(
                """
                INSERT INTO page_states
                    (book_id, page_id, text, status, proofreader_id, validator_id,
                     locked_by, lock_expires_at, etag, updated_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(book_id, page_id) DO UPDATE SET
                    text = excluded.text,
                    status = excluded.status,
                    proofreader_id = excluded.proofreader_id,
                    validator_id = excluded.validator_id,
                    locked_by = excluded.locked_by,
                    lock_expires_at = excluded.lock_expires_at,
                    etag = excluded.etag,
                    updated_at = excluded.updated_at
                """,
                (
                    book_id,
                    page_id,
                    text,
                    status,
                    proofreader_id,
                    validator_id,
                    locked_by,
                    lock_expires_at,
                    new_etag,
                    now,
                ),
            )
        resp = {
            "book_id": book_id,
            "page_id": page_id,
            "status": status,
            "proofreader_id": proofreader_id,
            "validator_id": validator_id,
            "locked_by": locked_by,
            "etag": new_etag,
        }
        return (
            200,
            {"Content-Type": "application/json", "ETag": f'"{new_etag}"'},
            json.dumps(resp).encode("utf-8"),
        )


# ---------------------------------------------------------------------------
# HTTP transport layer
# ---------------------------------------------------------------------------


def make_handler(service: CrispFolioServer) -> type[BaseHTTPRequestHandler]:
    page_re = re.compile(r"^/api/books/([^/]+)/pages/([^/]+)$")

    class Handler(BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"

        def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
            if os.environ.get("CRISPFOLIO_QUIET") != "1":
                super().log_message(format, *args)

        def _send(self, status: int, headers: dict[str, str], body: bytes) -> None:
            origin = self.headers.get("Origin")
            merged = {
                "X-Content-Type-Options": "nosniff",
                "X-Frame-Options": "DENY",
                "Referrer-Policy": "no-referrer",
                **service.cors_headers(origin),
                **headers,
                "Content-Length": str(len(body)),
            }
            self.send_response(status)
            for k, v in merged.items():
                self.send_header(k, v)
            self.end_headers()
            self.wfile.write(body)

        def _send_error(self, exc: ApiError) -> None:
            self._send(
                exc.status,
                {"Content-Type": "application/json"},
                json.dumps({"error": exc.message}).encode("utf-8"),
            )

        def _read_body(self, limit: int) -> bytes:
            length = int(self.headers.get("Content-Length") or "0")
            if length < 0 or length > limit:
                raise ApiError(413, "Request body exceeds limit.")
            return self.rfile.read(length) if length else b""

        def do_OPTIONS(self) -> None:  # noqa: N802
            self._send(204, {}, b"")

        def do_GET(self) -> None:  # noqa: N802
            parsed = urllib.parse.urlsplit(self.path)
            try:
                if parsed.path == "/api/health":
                    self._send(*service.handle_health())
                elif parsed.path == "/api/iiif-proxy":
                    qs = urllib.parse.parse_qs(parsed.query)
                    raw_url = (qs.get("url") or [""])[0]
                    ip = self.headers.get("X-Real-IP") or self.client_address[0]
                    self._send(*service.handle_iiif_proxy(raw_url, client_ip=ip))
                elif m := page_re.match(parsed.path):
                    self._send(
                        *service.handle_get_page(
                            urllib.parse.unquote(m.group(1)),
                            urllib.parse.unquote(m.group(2)),
                            auth_header=self.headers.get("Authorization"),
                        )
                    )
                else:
                    raise ApiError(404, "Not found.")
            except ApiError as exc:
                self._send_error(exc)

        def do_POST(self) -> None:  # noqa: N802
            parsed = urllib.parse.urlsplit(self.path)
            try:
                if parsed.path == "/api/contributions":
                    body = self._read_body(MAX_CONTRIBUTION_BYTES * 2)
                    self._send(
                        *service.handle_contribution(
                            body, auth_header=self.headers.get("Authorization")
                        )
                    )
                elif parsed.path == "/api/ocr":
                    body = self._read_body(MAX_OCR_IMAGE_BYTES * 2)
                    self._send(
                        *service.handle_ocr(body, auth_header=self.headers.get("Authorization"))
                    )
                else:
                    raise ApiError(404, "Not found.")
            except ApiError as exc:
                self._send_error(exc)

        def do_PUT(self) -> None:  # noqa: N802
            parsed = urllib.parse.urlsplit(self.path)
            try:
                if m := page_re.match(parsed.path):
                    body = self._read_body(1024 * 1024)
                    self._send(
                        *service.handle_put_page(
                            urllib.parse.unquote(m.group(1)),
                            urllib.parse.unquote(m.group(2)),
                            body,
                            auth_header=self.headers.get("Authorization"),
                            if_match=self.headers.get("If-Match"),
                        )
                    )
                else:
                    raise ApiError(404, "Not found.")
            except ApiError as exc:
                self._send_error(exc)

    return Handler


def config_from_env() -> ServerConfig:
    secret_raw = os.environ.get("CRISPFOLIO_SESSION_SECRET", "")
    if len(secret_raw) < 32:
        raise RuntimeError(
            "CRISPFOLIO_SESSION_SECRET must be set to at least 32 random characters."
        )
    origins_env = os.environ.get("CRISPFOLIO_ALLOWED_ORIGINS", "")
    origins = (
        frozenset(o.strip() for o in origins_env.split(",") if o.strip())
        if origins_env.strip()
        else DEFAULT_ALLOWED_ORIGINS
    )
    return ServerConfig(
        data_dir=Path(os.environ.get("CRISPFOLIO_DATA_DIR", "/data")),
        session_secret=secret_raw.encode("utf-8"),
        allowed_origins=origins,
        admin_token=os.environ.get("CRISPFOLIO_ADMIN_TOKEN", ""),
        github_client_id=os.environ.get("GITHUB_CLIENT_ID", ""),
        github_client_secret=os.environ.get("GITHUB_CLIENT_SECRET", ""),
        orcid_client_id=os.environ.get("ORCID_CLIENT_ID", ""),
        orcid_client_secret=os.environ.get("ORCID_CLIENT_SECRET", ""),
        public_base_url=os.environ.get("CRISPFOLIO_PUBLIC_URL", "https://crispstro.be"),
    )


def main() -> None:
    cfg = config_from_env()
    service = CrispFolioServer(cfg)
    host = os.environ.get("CRISPFOLIO_BIND", "0.0.0.0")
    port = int(os.environ.get("CRISPFOLIO_PORT", "8080"))
    httpd = ThreadingHTTPServer((host, port), make_handler(service))
    print(f"CrispFolio companion server listening on {host}:{port}", flush=True)
    httpd.serve_forever()


if __name__ == "__main__":
    main()
