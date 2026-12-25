# CrispFolio Companion Server (`crispstro.be`)

Lightweight, CPU-only, zero-external-dependency Python 3.12 companion API for
CrispFolio. On-device OCR runs via **CrispEmbed** and on-device translation via
**CrispASR**; this server adds only the four capabilities a static web app
cannot do on its own:

1. **`GET /api/iiif-proxy?url=...`** — SSRF-proof, institutional-host-allowlisted
   IIIF Image CORS proxy with disk caching and per-IP rate limiting.
2. **`POST /api/contributions`** — Authenticated `.crisp-contrib.zip` intake with
   zip-bomb, path-traversal, XXE/DTD, SHA-256, and SPDX open-licence validation
   plus per-user quotas (quarantined outside any web root for human PR review).
3. **`GET/PUT /api/books/<id>/pages/<n>`** — Collaborative proofreading page
   locks with `ETag`/`If-Match` optimistic locking and server-enforced two-scholar
   `proofread → validated` separation.
4. **`POST /api/ocr`** — Optional authenticated CPU Tesseract 5 OCR (`lat`,
   `grc`, `deu`, `deu_frak`, `heb`, `ara`, `syr`) with strict daily quotas.

## Deploy with Docker Compose

```sh
export CRISPFOLIO_SESSION_SECRET="$(openssl rand -hex 32)"
# Optional initial admin Bearer token for testing:
export CRISPFOLIO_ADMIN_TOKEN="$(openssl rand -hex 24)"
cd server && docker compose up -d --build
```

Then configure `Settings → Contribution & OCR server` in CrispFolio:
- **Contribution upload URL**: `https://folio.crispstro.be/api/contributions`
- **OCR server URL**: `https://folio.crispstro.be/api/ocr`
- **IIIF proxy URL**: `https://folio.crispstro.be/api/iiif-proxy`

## Run security & functional tests

```sh
python3 -B -m unittest discover -s server -p 'test_*.py' -v
```
