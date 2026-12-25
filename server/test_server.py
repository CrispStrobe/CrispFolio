"""Security and functional tests for CrispFolio's companion server."""

from __future__ import annotations

import base64
import hashlib
import io
import json
import tempfile
import unittest
import zipfile
from pathlib import Path

from app import (
    ApiError,
    CrispFolioServer,
    ServerConfig,
    issue_session_token,
    validate_contribution_archive,
    validate_iiif_url,
)


def _make_contrib_zip(
    *,
    licence: str = "CC-BY-4.0",
    tei: bytes = b"<TEI><text><body><p>Docta ignorantia.</p></body></text></TEI>",
    extra_files: dict[str, bytes] | None = None,
    tamper_sha: bool = False,
    target_path: str = "authors/cusanus/works/docta-ignorantia/paris-1514/la-ocr-correction.tei.xml",
) -> bytes:
    tei_sha = "0" * 64 if tamper_sha else hashlib.sha256(tei).hexdigest()
    manifest = {
        "schema": "crispfolio-contribution/v1",
        "kind": "ocr-correction",
        "author": "Nicolaus Cusanus",
        "work": "De docta ignorantia",
        "language": "la",
        "contributor": "Christian Strobele",
        "licence": licence,
        "targetPath": target_path,
        "files": {"text.tei.xml": {"bytes": len(tei), "sha256": tei_sha}},
    }
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("manifest.json", json.dumps(manifest))
        zf.writestr("text.tei.xml", tei)
        for name, data in (extra_files or {}).items():
            zf.writestr(name, data)
    return buf.getvalue()


class CompanionServerSecurityTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.secret = b"0123456789abcdef0123456789abcdef"
        self.now = 1_700_000_000.0
        self.config = ServerConfig(
            data_dir=Path(self._tmp.name),
            session_secret=self.secret,
            admin_token="admin-secret-token",
            max_contrib_per_day=2,
            max_pending_contrib=2,
            max_ocr_per_day=2,
            iiif_rate_per_min=3,
            dns_resolver=lambda host: ["93.184.216.34"],
            iiif_fetcher=lambda url, host: (200, "image/jpeg", b"\xff\xd8\xff\xe0fakejpg"),
            ocr_runner=lambda data, lang: f"transcribed:{lang}",
            clock=lambda: self.now,
        )
        self.server = CrispFolioServer(self.config)
        self.alice_token = issue_session_token(
            self.secret, "orcid:0000-0001-1111-1111", "orcid", now=self.now
        )
        self.bob_token = issue_session_token(
            self.secret, "github:bob", "github", now=self.now
        )

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def test_iiif_proxy_blocks_ssrf_private_ips_and_unlisted_hosts(self) -> None:
        # Unlisted host -> 403
        with self.assertRaises(ApiError) as cm:
            validate_iiif_url(
                "https://evil.example.com/iiif/1/full/max/0/default.jpg",
                dns_resolver=lambda _: ["93.184.216.34"],
            )
        self.assertEqual(cm.exception.status, 403)

        # HTTP (non-HTTPS) -> 403
        with self.assertRaises(ApiError) as cm:
            validate_iiif_url(
                "http://api.digitale-sammlungen.de/iiif/image/v2/bsb0001/full/max/0/default.jpg",
                dns_resolver=lambda _: ["93.184.216.34"],
            )
        self.assertEqual(cm.exception.status, 403)

        # DNS resolving to loopback or cloud metadata IP -> 403
        for private_ip in ("127.0.0.1", "10.0.0.5", "169.254.169.254", "::1"):
            with self.assertRaises(ApiError) as cm:
                validate_iiif_url(
                    "https://api.digitale-sammlungen.de/iiif/image/v2/bsb0001/full/max/0/default.jpg",
                    dns_resolver=lambda _, ip=private_ip: [ip],
                )
            self.assertEqual(cm.exception.status, 403)

        # Non-IIIF arbitrary path -> 400
        with self.assertRaises(ApiError) as cm:
            validate_iiif_url(
                "https://api.digitale-sammlungen.de/admin/secret.html",
                dns_resolver=lambda _: ["93.184.216.34"],
            )
        self.assertEqual(cm.exception.status, 400)

    def test_iiif_proxy_caches_valid_image_and_enforces_mime_and_rate_limit(self) -> None:
        url = "https://api.digitale-sammlungen.de/iiif/image/v2/bsb0001/full/max/0/default.jpg"
        status, headers, body = self.server.handle_iiif_proxy(url, client_ip="203.0.113.10")
        self.assertEqual(status, 200)
        self.assertEqual(headers["X-Cache"], "MISS")
        self.assertEqual(body, b"\xff\xd8\xff\xe0fakejpg")

        # Second hit comes from disk cache.
        status2, headers2, _ = self.server.handle_iiif_proxy(url, client_ip="203.0.113.10")
        self.assertEqual(status2, 200)
        self.assertEqual(headers2["X-Cache"], "HIT")

        # 3rd hit allowed, 4th within 60s -> 429 rate limit.
        self.server.handle_iiif_proxy(url, client_ip="203.0.113.10")
        with self.assertRaises(ApiError) as cm:
            self.server.handle_iiif_proxy(url, client_ip="203.0.113.10")
        self.assertEqual(cm.exception.status, 429)

        # Non-image upstream MIME rejected with 415.
        self.config.iiif_fetcher = lambda u, h: (200, "text/html", b"<html>not image</html>")
        other_url = "https://gallica.bnf.fr/iiif/ark:/12148/btv1b1/f1/full/max/0/default.png"
        with self.assertRaises(ApiError) as cm:
            self.server.handle_iiif_proxy(other_url, client_ip="203.0.113.11")
        self.assertEqual(cm.exception.status, 415)

    def test_contribution_validation_blocks_xxe_traversal_bad_licence_and_tampering(self) -> None:
        # Path traversal entry -> 400
        bad_zip = _make_contrib_zip(extra_files={"../evil.txt": b"boom"})
        with self.assertRaises(ApiError) as cm:
            validate_contribution_archive(bad_zip)
        self.assertEqual(cm.exception.status, 400)

        # XXE / DOCTYPE declaration -> 400
        xxe = b'<!DOCTYPE foo [<!ENTITY xxe SYSTEM "file:///etc/passwd">]><TEI>&xxe;</TEI>'
        with self.assertRaises(ApiError) as cm:
            validate_contribution_archive(_make_contrib_zip(tei=xxe))
        self.assertEqual(cm.exception.status, 400)

        # Non-open licence -> 400
        with self.assertRaises(ApiError) as cm:
            validate_contribution_archive(_make_contrib_zip(licence="All-Rights-Reserved"))
        self.assertEqual(cm.exception.status, 400)

        # Tampered SHA-256 -> 400
        with self.assertRaises(ApiError) as cm:
            validate_contribution_archive(_make_contrib_zip(tamper_sha=True))
        self.assertEqual(cm.exception.status, 400)

    def test_contribution_requires_auth_and_enforces_quota(self) -> None:
        payload = json.dumps(
            {
                "fileName": "cusanus.crisp-contrib.zip",
                "archiveBase64": base64.b64encode(_make_contrib_zip()).decode("ascii"),
            }
        ).encode("utf-8")

        # Unauthenticated -> 401
        with self.assertRaises(ApiError) as cm:
            self.server.handle_contribution(payload, auth_header=None)
        self.assertEqual(cm.exception.status, 401)

        # Authenticated succeeds up to quota (2), then 3rd -> 429.
        auth = f"Bearer {self.alice_token}"
        st1, _, b1 = self.server.handle_contribution(payload, auth_header=auth)
        self.assertEqual(st1, 201)
        self.assertEqual(json.loads(b1)["status"], "pending")
        self.server.handle_contribution(payload, auth_header=auth)
        with self.assertRaises(ApiError) as cm:
            self.server.handle_contribution(payload, auth_header=auth)
        self.assertEqual(cm.exception.status, 429)

    def test_ocr_requires_auth_validates_language_and_enforces_quota(self) -> None:
        img_b64 = base64.b64encode(b"\x89PNG\r\n\x1a\nfake").decode("ascii")
        req = json.dumps({"image_base64": img_b64, "language": "la"}).encode("utf-8")

        with self.assertRaises(ApiError) as cm:
            self.server.handle_ocr(req, auth_header=None)
        self.assertEqual(cm.exception.status, 401)

        auth = f"Bearer {self.alice_token}"
        st, _, body = self.server.handle_ocr(req, auth_header=auth)
        self.assertEqual(st, 200)
        self.assertEqual(json.loads(body)["text"], "transcribed:lat")

        # Shell injection / unknown language -> 400
        bad_lang = json.dumps({"image_base64": img_b64, "language": "lat;rm -rf /"}).encode()
        with self.assertRaises(ApiError) as cm:
            self.server.handle_ocr(bad_lang, auth_header=auth)
        self.assertEqual(cm.exception.status, 400)

        # Second OCR ok, third hits daily quota -> 429
        self.server.handle_ocr(req, auth_header=auth)
        with self.assertRaises(ApiError) as cm:
            self.server.handle_ocr(req, auth_header=auth)
        self.assertEqual(cm.exception.status, 429)

    def test_collaborative_proofread_locks_etag_and_two_scholar_validation(self) -> None:
        alice = f"Bearer {self.alice_token}"
        bob = f"Bearer {self.bob_token}"

        # Alice proofreads and locks page 1r.
        st, hdrs, _ = self.server.handle_put_page(
            "cusanus-1514",
            "1r",
            json.dumps({"text": "In principio sapientia.", "status": "proofread", "lock": True}).encode(),
            auth_header=alice,
            if_match='"empty"',
        )
        self.assertEqual(st, 200)
        etag1 = hdrs["ETag"]

        # Bob cannot edit while Alice holds the lock -> 423.
        with self.assertRaises(ApiError) as cm:
            self.server.handle_put_page(
                "cusanus-1514",
                "1r",
                json.dumps({"text": "Other", "status": "proofread"}).encode(),
                auth_header=bob,
                if_match=etag1,
            )
        self.assertEqual(cm.exception.status, 423)

        # Alice cannot self-validate her own proofread page -> 403!
        with self.assertRaises(ApiError) as cm:
            self.server.handle_put_page(
                "cusanus-1514",
                "1r",
                json.dumps({"text": "In principio sapientia.", "status": "validated"}).encode(),
                auth_header=alice,
                if_match=etag1,
            )
        self.assertEqual(cm.exception.status, 403)

        # Stale ETag -> 412.
        with self.assertRaises(ApiError) as cm:
            self.server.handle_put_page(
                "cusanus-1514",
                "1r",
                json.dumps({"text": "In principio sapientia.", "status": "proofread"}).encode(),
                auth_header=alice,
                if_match='"stale-etag"',
            )
        self.assertEqual(cm.exception.status, 412)

        # After lock TTL expires, Bob independently validates the page -> 200!
        self.now += 31 * 60
        st2, _, body2 = self.server.handle_put_page(
            "cusanus-1514",
            "1r",
            json.dumps({"text": "In principio sapientia.", "status": "validated"}).encode(),
            auth_header=bob,
            if_match=etag1,
        )
        self.assertEqual(st2, 200)
        data = json.loads(body2)
        self.assertEqual(data["status"], "validated")
        self.assertEqual(data["proofreader_id"], "orcid:0000-0001-1111-1111")
        self.assertEqual(data["validator_id"], "github:bob")

    def test_cors_restricts_origins(self) -> None:
        self.assertEqual(
            self.server.cors_headers("https://crispstrobe.github.io")["Access-Control-Allow-Origin"],
            "https://crispstrobe.github.io",
        )
        self.assertNotIn("Access-Control-Allow-Origin", self.server.cors_headers("https://evil.com"))


if __name__ == "__main__":
    unittest.main()
