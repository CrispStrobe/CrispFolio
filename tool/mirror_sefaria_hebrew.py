#!/usr/bin/env python3
"""Mirror selected open-licensed Sefaria Hebrew works into the catalog tree.

    python3 tool/mirror_sefaria_hebrew.py --output build/hf-crispfolio-sources

Selection (all unpointed Hebrew):
- Tosefta (Lieberman Edition), 33 main tractates: CC BY 4.0, via Sefaria.
- Shulchan Arukh (4 volumes), Lemberg editions: public domain, via Sefaria.
- Guide for the Perplexed (Ibn Tibbon translation), Eight Chapters, Akeidat
  Yitzchak, The Wars of the Lord, HaEmunot veHaDeot and Ohr Hashem:
  public-domain Hebrew works via Sefaria.

Sources and licences are pinned from HeOCR/htext's per-version registry
`data/sefaria/v3/sources.v3.json`. Raw Sefaria-Export JSON files are downloaded
from the Sefaria-Export Google Cloud Storage bucket; API versions are reduced to
the same `{"text": ..., "sectionNames": ...}` shape used by importSefaria.
Every file's own JSON licence and language are checked before writing; SHA-256
is recorded in the snapshot (the registry SHA is also kept when it differs
because Sefaria's bucket has regenerated the JSON). Writes tool/sefaria_hebrew_works.json.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import os
import re
import sys
import time
import unicodedata
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "sefaria_hebrew_works.json")
SEFARIA_EXPORT_COMMIT = "32d7bcf7e82882a854e633d72b9b32e1df286c8f"
HTEXT_COMMIT = "dfd22d675b41a2f69730606c99980ed32d5d830b"
REGISTRY_URL = (
    f"https://raw.githubusercontent.com/HeOCR/htext/{HTEXT_COMMIT}/data/sefaria/v3/sources.v3.json"
)
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"

# title, author id, author name, work id, source id, source title, edition (versionTitle), year, publisher, licence, note
CLASSICS = [
    ("Shulchan Arukh, Orach Chayim", "joseph-karo", "Joseph Karo", "orach-chayim", "sefaria-print",
     "Shulchan Arukh, Orach Chayim", "Maginei Eretz: Shulchan Aruch Orach Chaim, Lemberg, 1893",
     "1893", "Lemberg", "LicenseRef-Public-Domain", "Primary unpointed edition"),
    ("Shulchan Arukh, Yoreh De'ah", "joseph-karo", "Joseph Karo", "yoreh-deah", "sefaria-print",
     "Shulchan Arukh, Yoreh De'ah", "Ashlei Ravrevei: Shulchan Aruch Yoreh Deah, Lemberg, 1888",
     "1888", "Lemberg", "LicenseRef-Public-Domain", "Primary unpointed edition"),
    ("Shulchan Arukh, Even HaEzer", "joseph-karo", "Joseph Karo", "even-haezer", "sefaria-print",
     "Shulchan Arukh, Even HaEzer", "Apei Ravrevei: Shulchan Aruch Even HaEzer, Lemberg, 1886",
     "1886", "Lemberg", "LicenseRef-Public-Domain", "Primary unpointed edition"),
    ("Shulchan Arukh, Choshen Mishpat", "joseph-karo", "Joseph Karo", "choshen-mishpat", "sefaria-print",
     "Shulchan Arukh, Choshen Mishpat", "Shulhan Arukh, Hoshen ha-Mishpat, Lemberg, 1898",
     "1898", "Lemberg", "LicenseRef-Public-Domain", "Primary unpointed edition"),
    ("Guide for the Perplexed", "moses-maimonides", "Moses Maimonides", "guide-for-the-perplexed",
     "sefaria-ibn-tibbon", "Guide for the Perplexed", "Moreh Nevuchim, translated by Ibn Tibon",
     "1204", "Ibn Tibbon translation", "LicenseRef-Public-Domain", "Hebrew translation by Samuel ibn Tibbon"),
    ("Eight Chapters", "moses-maimonides", "Moses Maimonides", "eight-chapters",
     "sefaria-wikisource", "Eight Chapters", "Wikisource",
     "1204", "Wikisource", "LicenseRef-Public-Domain", "Hebrew; public-domain transcription"),
    ("Akeidat Yitzchak", "isaac-arama", "Isaac Arama", "akeidat-yitzchak",
     "sefaria-print", "Akeidat Yitzchak", "Akeidat Yitzchak, Pressburg 1849",
     "1849", "Pressburg", "LicenseRef-Public-Domain", "Hebrew; unpointed"),
    ("The Wars of the Lord", "levi-ben-gerson", "Levi ben Gerson", "wars-of-the-lord",
     "sefaria-print", "The Wars of the Lord", "Milhamot Hashem, Leipzig, 1866",
     "1866", "Leipzig", "LicenseRef-Public-Domain", "Hebrew; unpointed"),
    ("HaEmunot veHaDeot", "saadia-gaon", "Saadia Gaon", "haemunot-vehadeot",
     "sefaria-print", "HaEmunot veHaDeot", "Emunot we-Deot; Leipzig, 1864.",
     "1864", "Leipzig", "LicenseRef-Public-Domain", "Hebrew; unpointed"),
    ("Ohr Hashem", "hasdai-crescas", "Hasdai Crescas", "ohr-hashem",
     "sefaria-print", "Ohr Hashem", "Vienna, 1859",
     "1859", "Vienna", "LicenseRef-Public-Domain", "Hebrew; unpointed"),
]
CLASSICS_BY_TITLE = {c[0]: c for c in CLASSICS}

MIDRASH_TITLES = [
    "Aggadat Bereshit",
    "Bereshit Rabbah",
    "Mekhilta DeRabbi Shimon Ben Yochai",
    "Midrash Aggadah",
    "Midrash Lekach Tov",
    "Midrash Lekach Tov on Ecclesiastes",
    "Midrash Lekach Tov on Esther",
    "Midrash Lekach Tov on Lamentations",
    "Midrash Lekach Tov on Ruth",
    "Midrash Lekach Tov on Song of Songs",
    "Midrash Sekhel Tov",
    "Midrash Shmuel",
    "Midrash Tanchuma Buber",
    "Midrash Tehillim",
    "Pesikta DeRav Kahana",
    "Pesikta Rabbati",
    "Seder Olam Zutta",
    "Sefer HaYashar (midrash)",
    "Sifrei Aggadah on Esther",
    "Tanna DeBei Eliyahu Rabbah",
    "Tanna DeBei Eliyahu Zuta",
]

MIDRASH_SET = set(MIDRASH_TITLES)


def sha256_bytes(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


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


def slugify(s: str) -> str:
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode("ascii")
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def make_snapshot() -> dict:
    registry = json.loads(fetch(REGISTRY_URL))
    works = []
    for w in registry["works"]:
        title = w.get("title", "")
        categories = w.get("categories", [])
        versions = w.get("versions", [])
        m = re.fullmatch(r"Tosefta (.+) \(Lieberman\)", title)
        if m and "Tosefta" in categories and "Commentary" not in categories and "Lieberman Edition" in categories:
            vs = [v for v in versions if v.get("role") == "main" and v.get("license") == "CC-BY"
                  and v.get("lane") == "by" and (v.get("rights") or {}).get("pass") is True]
            if len(vs) != 1:
                continue
            v = vs[0]
            work_id = slugify(m.group(1))
            works.append({
                "collection": "tosefta",
                "author_id": "tosefta",
                "author": "Tosefta",
                "work_id": work_id,
                "title": title,
                "original_title": w.get("heTitle") or "",
                "source_id": "sefaria-tosefta-lieberman",
                "variant_id": "he-json",
                "language": "he",
                "licence": "CC-BY-4.0",
                "credit": "Saul Lieberman (ed.), The Tosefta according to Codex Vienna, Third Augmented Edition, "
                          "JTS 2001; via Sefaria, CC BY 4.0, https://www.sefaria.org",
                "source_title": "Tosefta, Lieberman Edition",
                "edition_title": v.get("versionTitle") or "",
                "publisher": "Jewish Theological Seminary",
                "editor": "Saul Lieberman",
                "year": "2001",
                "expected_json_licence": "CC-BY",
                "format": "gcs",
                "notes": "Hebrew, unpointed; Lieberman edition main text; " + "; ".join(categories),
                "source_url": v["url"],
                "source_file": v.get("file") or "",
                "registry_sha256": v.get("sha256") or "",
                "rights": v.get("rights") or {},
                "file": "",
                "bytes": 0,
                "sha256": "",
            })
            continue
        if title in MIDRASH_SET and versions:
            vs = [v for v in versions if v.get("role") == "main"
                  and (v.get("pointing_ratio") or 0) < 0.05
                  and v.get("lane") in ("cc0", "by")
                  and (v.get("rights") or {}).get("pass") is True]
            if len(vs) != 1:
                raise RuntimeError(f"expected one unpointed permissive version for midrash {title!r}, got {len(vs)}")
            v = vs[0]
            lic = v.get("license") or ""
            licence = "CC-BY-4.0" if lic == "CC-BY" else "LicenseRef-Public-Domain"
            edition_title = v.get("versionTitle") or ""
            m_year = re.search(r"\b(1[5-9]\d{2}|20\d{2})\b", edition_title)
            fmt = "api" if "/api/v3/texts/" in (v.get("url") or "") else "gcs"
            work_id = slugify(title)
            works.append({
                "collection": "midrash",
                "author_id": "midrash",
                "author": "Midrash",
                "work_id": work_id,
                "title": title,
                "original_title": w.get("heTitle") or "",
                "source_id": "sefaria-midrash",
                "variant_id": "he-json",
                "language": "he",
                "licence": licence,
                "credit": f"{title}, {edition_title}; via Sefaria, "
                          f"{'CC BY 4.0' if licence == 'CC-BY-4.0' else 'public domain'}, https://www.sefaria.org",
                "source_title": title,
                "edition_title": edition_title,
                "publisher": "",
                "editor": "",
                "year": m_year.group(1) if m_year else "",
                "expected_json_licence": lic,
                "format": fmt,
                "notes": "Hebrew, unpointed; " + "; ".join(categories),
                "source_url": v["url"],
                "source_file": v.get("file") or "",
                "registry_sha256": v.get("sha256") or "",
                "rights": v.get("rights") or {},
                "file": "",
                "bytes": 0,
                "sha256": "",
            })
            continue
        if title.startswith("Tractate ") and "Minor Tractates" in categories and versions:
            vs = [v for v in versions if v.get("role") == "main"
                  and v.get("versionTitle") == "Talmud Bavli, Vilna 1883 ed."
                  and v.get("license") == "Public Domain" and (v.get("rights") or {}).get("pass") is True]
            if len(vs) != 1:
                raise RuntimeError(f"expected one Vilna minor tractate version for {title!r}, got {len(vs)}")
            v = vs[0]
            work_id = slugify(title.removeprefix("Tractate "))
            works.append({
                "collection": "minor-tractates",
                "author_id": "talmud",
                "author": "Talmud",
                "work_id": work_id,
                "title": title,
                "original_title": w.get("heTitle") or "",
                "source_id": "sefaria-vilna-minor-tractates",
                "variant_id": "he-json",
                "language": "he",
                "licence": "LicenseRef-Public-Domain",
                "credit": "Talmud Bavli, Vilna 1883 ed.; via Sefaria, public domain, https://www.sefaria.org",
                "source_title": title,
                "edition_title": "Talmud Bavli, Vilna 1883 ed.",
                "publisher": "Vilna",
                "editor": "",
                "year": "1883",
                "expected_json_licence": "Public Domain",
                "format": "gcs",
                "notes": "Hebrew/Aramaic, unpointed minor tractate; " + "; ".join(categories),
                "source_url": v["url"],
                "source_file": v.get("file") or "",
                "registry_sha256": v.get("sha256") or "",
                "rights": v.get("rights") or {},
                "file": "",
                "bytes": 0,
                "sha256": "",
            })
            continue
        if title in CLASSICS_BY_TITLE and versions:
            (_, aid, aname, wid, sid, source_title, edition_title, year, publisher, licence, note) = CLASSICS_BY_TITLE[title]
            vs = [v for v in versions if v.get("versionTitle") == edition_title]
            if len(vs) != 1:
                raise RuntimeError(f"expected one version for {title!r} / {edition_title!r}, got {len(vs)}")
            v = vs[0]
            if v.get("license") not in ("Public Domain", "PD"):
                raise RuntimeError(f"unexpected licence for {title!r}: {v.get('license')!r}")
            fmt = "api" if "/api/v3/texts/" in (v.get("url") or "") else "gcs"
            works.append({
                "collection": "sefaria-classics",
                "author_id": aid,
                "author": aname,
                "work_id": wid,
                "title": source_title,
                "original_title": w.get("heTitle") or "",
                "source_id": sid,
                "variant_id": "he-json",
                "language": "he",
                "licence": licence,
                "credit": f"{aname}, {source_title}, {edition_title}; via Sefaria, public domain, https://www.sefaria.org",
                "source_title": source_title,
                "edition_title": edition_title,
                "publisher": publisher,
                "editor": "",
                "year": year,
                "expected_json_licence": "Public Domain",
                "format": fmt,
                "notes": note + "; " + "; ".join(categories),
                "source_url": v["url"],
                "source_file": v.get("file") or "",
                "registry_sha256": v.get("sha256") or "",
                "rights": v.get("rights") or {},
                "file": "",
                "bytes": 0,
                "sha256": "",
            })
    counts = {}
    for x in works:
        counts[x["collection"]] = counts.get(x["collection"], 0) + 1
    expected = {"tosefta": 33, "sefaria-classics": 10, "midrash": len(MIDRASH_TITLES), "minor-tractates": 13}
    if counts != expected:
        raise RuntimeError(f"unexpected Sefaria selection counts: {counts} != {expected}")
    for w in works:
        w["file"] = f"authors/{w['author_id']}/works/{w['work_id']}/{w['source_id']}/{w['variant_id']}.json"
    works.sort(key=lambda w: (w["collection"], w["author_id"], w["work_id"]))
    authors = {w["author_id"]: w["author"] for w in works}
    return {
        "source": "https://github.com/Sefaria/Sefaria-Export",
        "sefaria_export_commit": SEFARIA_EXPORT_COMMIT,
        "rights_registry": REGISTRY_URL,
        "checked": "2026-12-25",
        "note": "Selected unpointed Hebrew works from Sefaria-Export. Tosefta (Lieberman) is CC BY 4.0; "
                "Shulchan Arukh and the Jewish-thought classics are public-domain editions. "
                "Per-version licence and placement come from HeOCR/htext's per-entry Sefaria source registry; "
                "each final file's own JSON licence and language are checked before writing.",
        "authors": authors,
        "collections": {
            "tosefta": {
                "title": "Tosefta (Lieberman Edition)",
                "licence": "CC-BY-4.0",
                "credit": "Saul Lieberman (ed.), The Tosefta according to Codex Vienna, Third Augmented Edition, "
                          "JTS 2001; via Sefaria, CC BY 4.0, https://www.sefaria.org",
            },
            "sefaria-classics": {
                "title": "Sefaria: Halakhah and Jewish Thought",
                "licence": "LicenseRef-Public-Domain",
                "credit": "Joseph Karo, Moses Maimonides, Isaac Arama, Levi ben Gerson, Saadia Gaon and Hasdai Crescas; via Sefaria, public domain, https://www.sefaria.org",
            },
            "midrash": {
                "title": "Midrash (Sefaria)",
                "licence": "LicenseRef-Public-Domain",
                "credit": "Midrashim and editions via Sefaria; individual editions and credits are listed per work; Pesikta DeRav Kahana is CC BY 4.0 (Dov Mandelbaum ed.).",
            },
            "minor-tractates": {
                "title": "Talmud: Minor Tractates (Vilna 1883)",
                "licence": "LicenseRef-Public-Domain",
                "credit": "Talmud Bavli, Vilna 1883 ed.; via Sefaria, public domain, https://www.sefaria.org",
            },
        },
        "works": works,
    }


def normalize_response(w: dict, raw: bytes) -> tuple[bytes, dict]:
    doc = json.loads(raw.decode("utf-8", "ignore"))
    fmt = w["format"]
    if fmt == "api":
        versions = doc.get("versions") or []
        match = [v for v in versions if v.get("versionTitle") == w["edition_title"]]
        if len(match) != 1:
            raise RuntimeError(f"API response has {len(match)} matching versions")
        v = match[0]
        if v.get("license") != w["expected_json_licence"]:
            raise RuntimeError(f"unexpected API licence {v.get('license')!r}")
        if v.get("language") not in ("he", "hebrew") or v.get("actualLanguage") not in (None, "he"):
            raise RuntimeError(f"unexpected API language {v.get('language')!r}/{v.get('actualLanguage')!r}")
        out = {
            "title": doc.get("title"),
            "heTitle": doc.get("heTitle"),
            "versionTitle": v.get("versionTitle"),
            "license": v.get("license"),
            "language": "he",
            "actualLanguage": "he",
            "sectionNames": doc.get("sectionNames"),
            "text": v.get("text"),
        }
        if out["text"] is None:
            raise RuntimeError("API version has no text")
        return json.dumps(out, ensure_ascii=False, separators=(",", ":")).encode("utf-8"), out
    if doc.get("license") != w["expected_json_licence"]:
        raise RuntimeError(f"unexpected JSON licence {doc.get('license')!r}")
    if doc.get("actualLanguage") not in (None, "he") or doc.get("language") not in (None, "he", "hebrew"):
        raise RuntimeError(f"unexpected JSON language {doc.get('language')!r}/{doc.get('actualLanguage')!r}")
    if doc.get("text") is None:
        raise RuntimeError("JSON has no text field")
    return raw, doc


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
            raw = fetch(w["source_url"])
            out, doc = normalize_response(w, raw)
            if doc.get("text") is None:
                raise RuntimeError("text is empty")
            dest = os.path.join(args.output, w["file"])
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            with open(dest, "wb") as f:
                f.write(out)
            return idx, len(out), sha256_bytes(out), None
        except Exception as e:  # noqa: BLE001
            return idx, 0, "", str(e)

    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        for idx, size, sha, err in ex.map(task, enumerate(works)):
            w = works[idx]
            if err:
                errors.append((w["file"], err))
                print(f"ERROR {w['file']}: {err}", file=sys.stderr, flush=True)
                continue
            w["bytes"], w["sha256"] = size, sha
            w["registry_sha256_matches"] = bool(w.get("registry_sha256")) and sha == w["registry_sha256"]
    if errors:
        return 1
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
        f.write("\n")
    mism = sum(1 for w in works if w.get("registry_sha256") and not w.get("registry_sha256_matches"))
    print(f"Mirrored {len(works)} Sefaria Hebrew works, {sum(w['bytes'] for w in works)/1e6:.2f} MB, "
          f"{mism} registry-hash mismatches (checked JSON licences)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
