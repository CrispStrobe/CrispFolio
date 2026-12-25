#!/usr/bin/env python3
"""Mirror additional unaccented Greek New Testament editions from byztxt.

    python3 tool/mirror_greek_editions.py --output build/hf-crispfolio-sources

Five public-domain repositories in the byztxt GitHub organisation provide
unaccented Greek text only in Beta Code:
  westcott-hort, elzevir, stephens, scrivener, antoniades.

Each `textonly/<BOOK>.<EXT>` is converted from the repository's beta-code
convention to Unicode Greek and written verbatim (one verse reference per line,
punctuation as in the source) under
authors/new-testament/works/<book>/<source>/grc-unaccented-text.txt.
Writes tool/greek_editions_works.json.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import os
import sys
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "greek_editions_works.json")
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"

EDITIONS = {
    "westcott-hort": {
        "repo": "byztxt/greektext-westcott-hort",
        "commit": "91473892d7f36f1227e5c24f8d994d1da40311ad",
        "ext": "WH",
        "title": "Westcott–Hort Greek New Testament",
        "edition": "The New Testament in the Original Greek (Westcott and Hort, 1881); Robinson transcription",
        "year": "1881",
        "credit": "Brooke Foss Westcott and John Anthony Hort, The New Testament in the Original Greek (1881); Maurice A. Robinson transcription, public domain, https://github.com/byztxt/greektext-westcott-hort",
    },
    "elzevir": {
        "repo": "byztxt/greektext-elzevir",
        "commit": "94f31e2d2e8bd451d4d2f9739d13c419f7ce86c2",
        "ext": "ELZ",
        "title": "Elzevir Textus Receptus",
        "edition": "Elzevir edition of the Textus Receptus; Robinson transcription",
        "year": "1633",
        "credit": "Elzevir Textus Receptus; Maurice A. Robinson transcription, public domain, https://github.com/byztxt/greektext-elzevir",
    },
    "stephens": {
        "repo": "byztxt/greektext-stephens",
        "commit": "4314af2042d9e77b2ce5c1c86d0c49325dd81684",
        "ext": "STV",
        "title": "Stephanus Textus Receptus",
        "edition": "Robert Estienne (Stephanus), Textus Receptus (1550); text only",
        "year": "1550",
        "credit": "Robert Estienne (Stephanus), Textus Receptus (1550); public domain transcription, https://github.com/byztxt/greektext-stephens",
    },
    "scrivener": {
        "repo": "byztxt/greektext-scrivener",
        "commit": "6049a43b135ed870f843b83eb6a04764fc796678",
        "ext": "SCV",
        "title": "Scrivener's Textus Receptus",
        "edition": "Frederick Henry Ambrose Scrivener, Textus Receptus (1894); text only",
        "year": "1894",
        "credit": "Frederick Henry Ambrose Scrivener, Greek New Testament (1894); Maurice A. Robinson transcription, public domain, https://github.com/byztxt/greektext-scrivener",
    },
    "antoniades": {
        "repo": "byztxt/greektext-antoniades",
        "commit": "0ed3c1fe2eb5e983a4729e255429a141dabf11ca",
        "ext": "ANT",
        "title": "Antoniades Patriarchal Greek New Testament",
        "edition": "Antoniades' 1904/1912 Patriarchal edition; Robinson transcription",
        "year": "1904/1912",
        "credit": "Antoniades, Patriarchal Greek New Testament (1904/1912); Maurice A. Robinson transcription, public domain, https://github.com/byztxt/greektext-antoniades",
    },
}

BOOKS = [
    ("MT", "matthew", "Matthew", "ΚΑΤΑ ΜΑΘΘΑΙΟΝ", 1),
    ("MR", "mark", "Mark", "ΚΑΤΑ ΜΑΡΚΟΝ", 2),
    ("LU", "luke", "Luke", "ΚΑΤΑ ΛΟΥΚΑΝ", 3),
    ("JOH", "john", "John", "ΚΑΤΑ ΙΩΑΝΝΗΝ", 4),
    ("AC", "acts", "Acts", "ΠΡΑΞΕΙΣ ΑΠΟΣΤΟΛΩΝ", 5),
    ("RO", "romans", "Romans", "ΠΡΟΣ ΡΩΜΑΙΟΥΣ", 6),
    ("1CO", "1-corinthians", "1 Corinthians", "ΠΡΟΣ ΚΟΡΙΝΘΙΟΥΣ Α", 7),
    ("2CO", "2-corinthians", "2 Corinthians", "ΠΡΟΣ ΚΟΡΙΝΘΙΟΥΣ Β", 8),
    ("GA", "galatians", "Galatians", "ΠΡΟΣ ΓΑΛΑΤΑΣ", 9),
    ("EPH", "ephesians", "Ephesians", "ΠΡΟΣ ΕΦΕΣΙΟΥΣ", 10),
    ("PHP", "philippians", "Philippians", "ΠΡΟΣ ΦΙΛΙΠΠΗΣΙΟΥΣ", 11),
    ("COL", "colossians", "Colossians", "ΠΡΟΣ ΚΟΛΟΣΣΑΕΙΣ", 12),
    ("1TH", "1-thessalonians", "1 Thessalonians", "ΠΡΟΣ ΘΕΣΣΑΛΟΝΙΚΕΙΣ Α", 13),
    ("2TH", "2-thessalonians", "2 Thessalonians", "ΠΡΟΣ ΘΕΣΣΑΛΟΝΙΚΕΙΣ Β", 14),
    ("1TI", "1-timothy", "1 Timothy", "ΠΡΟΣ ΤΙΜΟΘΕΟΝ Α", 15),
    ("2TI", "2-timothy", "2 Timothy", "ΠΡΟΣ ΤΙΜΟΘΕΟΝ Β", 16),
    ("TIT", "titus", "Titus", "ΠΡΟΣ ΤΙΤΟΝ", 17),
    ("PHM", "philemon", "Philemon", "ΠΡΟΣ ΦΙΛΗΜΟΝΑ", 18),
    ("HEB", "hebrews", "Hebrews", "ΠΡΟΣ ΕΒΡΑΙΟΥΣ", 19),
    ("JAS", "james", "James", "ΙΑΚΩΒΟΥ", 20),
    ("1PE", "1-peter", "1 Peter", "ΠΕΤΡΟΥ Α", 21),
    ("2PE", "2-peter", "2 Peter", "ΠΕΤΡΟΥ Β", 22),
    ("1JO", "1-john", "1 John", "ΙΩΑΝΝΟΥ Α", 23),
    ("2JO", "2-john", "2 John", "ΙΩΑΝΝΟΥ Β", 24),
    ("3JO", "3-john", "3 John", "ΙΩΑΝΝΟΥ Γ", 25),
    ("JUDE", "jude", "Jude", "ΙΟΥΔΑ", 26),
    ("RE", "revelation", "Revelation", "ΑΠΟΚΑΛΥΨΙΣ ΙΩΑΝΝΟΥ", 27),
]

# The byztxt textonly files use Robinson's Beta Code variant: v = final sigma,
# y = theta, q = psi, c = chi, x = xi.
BETA = {
    "a": "α", "b": "β", "g": "γ", "d": "δ", "e": "ε", "z": "ζ", "h": "η",
    "y": "θ", "i": "ι", "k": "κ", "l": "λ", "m": "μ", "n": "ν", "x": "ξ",
    "o": "ο", "p": "π", "r": "ρ", "s": "σ", "v": "ς", "t": "τ", "u": "υ",
    "f": "φ", "c": "χ", "q": "ψ", "w": "ω",
    "A": "Α", "B": "Β", "G": "Γ", "D": "Δ", "E": "Ε", "Z": "Ζ", "H": "Η",
    "Y": "Θ", "I": "Ι", "K": "Κ", "L": "Λ", "M": "Μ", "N": "Ν", "X": "Ξ",
    "O": "Ο", "P": "Π", "R": "Ρ", "S": "Σ", "V": "Σ", "T": "Τ", "U": "Υ",
    "F": "Φ", "C": "Χ", "Q": "Ψ", "W": "Ω",
}


def sha256_bytes(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def fetch(url: str, tries: int = 4) -> bytes:
    last = None
    for attempt in range(1, tries + 1):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=180) as r:
                return r.read()
        except Exception as e:  # noqa: BLE001
            last = e
            if attempt < tries:
                time.sleep(2 * attempt)
    raise RuntimeError(f"could not download {url}: {last}")


def to_unicode_beta(raw: str) -> str:
    out = []
    for ch in raw.replace("\r\n", "\n"):
        if ch in BETA:
            out.append(BETA[ch])
        elif ch.isalpha() and ord(ch) < 128:
            raise ValueError(f"unmapped Latin letter {ch!r}")
        else:
            out.append(ch)
    return "".join(out)


def make_snapshot() -> dict:
    works = []
    for slug, ed in EDITIONS.items():
        repo, commit, ext = ed["repo"], ed["commit"], ed["ext"]
        for code, work_id, title, greek, order in BOOKS:
            source_path = f"textonly/{code}.{ext}"
            source_url = f"https://raw.githubusercontent.com/{repo}/{commit}/{source_path}"
            works.append({
                "edition_id": slug,
                "author_id": "new-testament",
                "author": "New Testament",
                "work_id": work_id,
                "title": title,
                "original_title": greek,
                "order": order,
                "source_id": f"byztxt-{slug}",
                "variant_id": "grc-unaccented-text",
                "language": "grc",
                "licence": "LicenseRef-Public-Domain",
                "credit": ed["credit"],
                "source_repo": repo,
                "source_commit": commit,
                "source_path": source_path,
                "source_url": source_url,
                "file": f"authors/new-testament/works/{work_id}/byztxt-{slug}/grc-unaccented-text.txt",
                "bytes": 0,
                "sha256": "",
                "source_beta_sha256": "",
            })
    return {
        "checked": "2026-12-25",
        "note": "Five public-domain byztxt Greek New Testament editions, unaccented/unaspirated. "
                "The repositories provide textonly Beta Code; converted to Unicode Greek by tool/mirror_greek_editions.py "
                "without adding accents or punctuation.",
        "editions": {
            slug: {k: v for k, v in ed.items() if k != "ext"} | {"source_id": f"byztxt-{slug}"}
            for slug, ed in EDITIONS.items()
        },
        "works": works,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    ap.add_argument("--workers", type=int, default=8)
    ap.add_argument("--refresh-metadata", action="store_true")
    args = ap.parse_args()
    if args.refresh_metadata or not os.path.exists(SNAPSHOT):
        snapshot = make_snapshot()
        with open(SNAPSHOT, "w", encoding="utf-8") as f:
            json.dump(snapshot, f, ensure_ascii=False, indent=2)
            f.write("\n")
    else:
        snapshot = json.load(open(SNAPSHOT, encoding="utf-8"))
    works = snapshot["works"]
    os.makedirs(args.output, exist_ok=True)
    errors = []

    def task(item):
        idx, w = item
        try:
            dest = os.path.join(args.output, w["file"])
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            beta = fetch(w["source_url"])
            text = to_unicode_beta(beta.decode("utf-8", "ignore"))
            raw = text.encode("utf-8")
            if len(raw) < 100 or not any("\u0370" <= c <= "\u03ff" for c in text):
                raise RuntimeError("conversion produced no Greek text")
            with open(dest, "wb") as f:
                f.write(raw)
            return idx, len(raw), sha256_bytes(raw), sha256_bytes(beta), None
        except Exception as e:  # noqa: BLE001
            return idx, 0, "", "", str(e)

    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        for idx, size, sha, bsha, err in ex.map(task, enumerate(works)):
            w = works[idx]
            if err:
                errors.append((w["file"], err))
                print(f"ERROR {w['file']}: {err}", file=sys.stderr, flush=True)
                continue
            w["bytes"], w["sha256"], w["source_beta_sha256"] = size, sha, bsha
    if errors:
        return 1
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Mirrored {len(works)} Greek NT edition books, {sum(w['bytes'] for w in works)/1e6:.2f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
