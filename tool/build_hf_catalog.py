#!/usr/bin/env python3
"""Write the author/work/source/variant catalog and dataset card.

    python3 tool/build_hf_catalog.py --output build/hf-crispfolio-sources

Reads the three source snapshots (tool/hf_clearance.json,
tool/vetera_novis_works.json, tool/idealism_works.json), checks that every
mirrored file exists, computes file hashes, and writes:

  catalog/authors.jsonl, works.jsonl, sources.jsonl, variants.jsonl
  manifest.jsonl
  README.md
  audit/*.json

The mirrored files themselves live at
authors/<author>/works/<work>/<source>/<variant>.<ext>.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

AUTHOR_NAMES = {
    "bonaventure": "Bonaventure",
    "pseudo-bonaventure": "Pseudo-Bonaventure",
    "benedict-of-nursia": "Benedict of Nursia",
    "jacobus-de-voragine": "Jacobus de Voragine",
    "thomas-aquinas": "Thomas Aquinas",
    "boethius": "Boethius",
    "bernard-of-clairvaux": "Bernard of Clairvaux",
    "thomas-a-kempis": "Thomas à Kempis",
    "julian-of-norwich": "Julian of Norwich",
    "nicholas-of-cusa": "Nicholas of Cusa",
}
WORK_TITLES = {
    ("bonaventure", "opera-omnia"): "Opera omnia (Quaracchi)",
    ("bonaventure", "tria-opuscula"): "Tria opuscula",
    ("bonaventure", "opuscula-duo"): "Opuscula duo",
    ("bonaventure", "oeuvres-spirituelles"): "Œuvres spirituelles",
    ("bonaventure", "lignum-vitae"): "Lignum vitae",
    ("bonaventure", "geistesuebungen"): "Geistesübungen",
    ("pseudo-bonaventure", "meditationes-vitae-christi"): "Meditationes vitae Christi",
    ("bonaventure", "psalterium-bmv"): "Psalterium Beatae Mariae Virginis",
    ("benedict-of-nursia", "regula-benedicti"): "Regula Benedicti",
    ("jacobus-de-voragine", "legenda-aurea"): "Legenda aurea",
    ("thomas-aquinas", "summa-theologiae"): "Summa theologiae",
    ("boethius", "theological-tractates-and-consolation"): "Theological Tractates and Consolation of Philosophy",
    ("boethius", "consolatio-philosophiae"): "Consolatio philosophiae",
    ("bernard-of-clairvaux", "vita-sancti-malachiae"): "Vita Sancti Malachiae",
    ("thomas-a-kempis", "imitatio-christi"): "Imitatio Christi",
    ("julian-of-norwich", "revelations-of-divine-love"): "Revelations of Divine Love",
    ("nicholas-of-cusa", "opera"): "Opera (Paris 1514)",
}


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def ext_of(path: str) -> str:
    name = os.path.basename(path)
    if name.endswith(".tei.xml") or name.endswith(".xml"):
        return "xml"
    if name.endswith(".txt"):
        return "txt"
    return name.rsplit(".", 1)[-1] if "." in name else ""


class Catalog:
    def __init__(self, out: str) -> None:
        self.out = out
        self.authors: dict[str, dict] = {}
        self.works: dict[str, dict] = {}
        self.sources: dict[str, dict] = {}
        self.variants: dict[str, dict] = {}

    def add_author(self, aid: str, name: str) -> None:
        name = AUTHOR_NAMES.get(aid, name.strip() or aid)
        self.authors.setdefault(aid, {"id": aid, "name": name, "works_path": f"authors/{aid}/works"})

    def add_work(self, aid: str, wid: str, title: str) -> None:
        key = f"{aid}/{wid}"
        self.works.setdefault(key, {
            "id": key, "author": aid, "work": wid,
            "title": WORK_TITLES.get((aid, wid)) or title,
            "directory": f"authors/{aid}/works/{wid}",
        })

    def add_source(self, aid: str, wid: str, sid: str, meta: dict) -> None:
        key = f"{aid}/{wid}/{sid}"
        self.sources.setdefault(key, {
            "id": key, "author": aid, "work": wid, "source": sid, **meta,
        })

    def add_variant(self, aid: str, wid: str, sid: str, vid: str, meta: dict) -> None:
        key = f"{aid}/{wid}/{sid}/{vid}"
        self.variants[key] = {
            "id": key, "author": aid, "work": wid, "source": sid, "variant": vid,
            **meta,
        }

    def file_info(self, rel: str) -> tuple[int, str]:
        path = os.path.join(self.out, rel)
        if not os.path.exists(path):
            raise FileNotFoundError(path)
        return os.path.getsize(path), sha256_file(path)

    def write(self) -> None:
        # Other publishers append independently. Check before opening any output
        # for writing so a partial staging directory cannot erase their entries.
        previous = os.path.join(self.out, "manifest.jsonl")
        if os.path.isfile(previous):
            with open(previous, encoding="utf-8") as existing:
                missing = {json.loads(line)["id"] for line in existing if line.strip()} - self.variants.keys()
            if missing:
                raise ValueError(f"Rebuild would drop {len(missing)} published variants including {min(missing)}")
        os.makedirs(os.path.join(self.out, "catalog"), exist_ok=True)
        for name, rows in (
            ("authors", self.authors),
            ("works", self.works),
            ("sources", self.sources),
            ("variants", self.variants),
        ):
            with open(os.path.join(self.out, "catalog", f"{name}.jsonl"), "w", encoding="utf-8") as f:
                for key in sorted(rows):
                    f.write(json.dumps(rows[key], ensure_ascii=False) + "\n")
        with open(os.path.join(self.out, "manifest.jsonl"), "w", encoding="utf-8") as f:
            for key in sorted(self.variants):
                v = self.variants[key]
                aid, wid, sid = v["author"], v["work"], v["source"]
                rec = {
                    "id": key,
                    "author": self.authors[aid],
                    "work": self.works[f"{aid}/{wid}"],
                    "source": self.sources[f"{aid}/{wid}/{sid}"],
                    "variant": {k: v[k] for k in v if k not in ("author", "work", "source")},
                }
                f.write(json.dumps(rec, ensure_ascii=False) + "\n")



def add_peters_edition(c, aid, wid, sid, v, size, digest):
    """Do not label Peters' historical TEI as Gutenberg or Bekker-aligned JSON."""
    if (size, digest) != (v["bytes"], v["sha256"]):
        raise ValueError("Peters TEI differs from verified publication receipt")
    c.add_source(aid, wid, sid, {
        "title": v["source"],
        "publisher": "Online Library of Liberty",
        "year": "1893",
        "translator": v["translator"],
        "licence": v["licence"],
        "credit": v["credit"],
        "url": v["source_url"],
        "notes": "Historical reading text, fifth edition; edition-local book.chapter.paragraph references, not Bekker.",
    })
    c.add_variant(aid, wid, sid, "en-tei", {
        "path": v["file"], "language": v["language"], "format": "xml",
        "licence": v["licence"], "credit": v["credit"],
        "bytes": size, "sha256": digest, "quality": "tei",
        "edition": v["edition"], "translator": v["translator"],
        "notes": "Peters milestones, printed page markers, original notes; no inferred Bekker correspondence.",
        "rights_basis": v["rights_basis"], "source_url": v["source_url"],
        "revision": v["hf_revision"], "receipt": v["receipt"],
    })

def add_medieval_editions(c: Catalog) -> int:
    """Retain the complete TEI and each readable volume in a staged rebuild."""
    from mirror_medieval_etexts import REGISTRY, TABLES, append_catalog

    editions = json.loads(REGISTRY.read_bytes())["editions"]
    tables = {name: getattr(c, name) for name in TABLES}
    manifest = {}
    for edition in editions:
        for record in edition["variants"]:
            if c.file_info(record["path"]) != (record["bytes"], record["sha256"]):
                raise ValueError("Medieval edition checksum mismatch: " + record["path"])
        append_catalog(tables, manifest, edition)
    return len(manifest)


def add_sefaria(c: Catalog, sef: dict) -> None:
    for w in sef["works"]:
        aid, wid, sid, vid = w["author_id"], w["work_id"], w["source_id"], w["variant_id"]
        path = w["file"]
        size, sha = c.file_info(path)
        if w["collection"] == "sefaria-vocalized":
            from mirror_sefaria_vocalized import verified
            with open(os.path.join(c.out, path), "rb") as f:
                verified(w, f.read())
        c.add_author(aid, w["author"])
        c.add_work(aid, wid, w["title"])
        c.add_source(aid, wid, sid, {
            "title": w["source_title"],
            "edition": w["edition_title"],
            "publisher": w.get("publisher"),
            "year": w.get("year"),
            "editor": w.get("editor"),
            "licence": w["licence"],
            "credit": w["credit"],
            "url": w["source_url"],
            "notes": w.get("notes", ""),
            "quality": "transcription",
            "sefaria_export_commit": sef.get("sefaria_export_commit"),
            "source_file": w.get("source_file"),
            "rights": w.get("rights", {}),
            "registry_sha256_matches": w.get("registry_sha256_matches"),
        })
        c.add_variant(aid, wid, sid, vid, {
            "path": path, "language": w["language"], "format": "json",
            "licence": w["licence"], "credit": w["credit"],
            "bytes": size, "sha256": sha, "quality": "transcription",
            "notes": w.get("notes", ""),
            "source_url": w["source_url"],
        })

def add_tafsir(c: Catalog) -> int:
    """Rebuild from the same audited payloads used for the pinned reader."""
    from pathlib import Path
    from mirror_arabic_vocalized import TABLES, merge, sha
    from publish_tafsir import checked
    root = Path(c.out)
    tables = {name: getattr(c, name) for name in TABLES}
    records = {}
    for audit in sorted((root / "audit").glob("tafsir-*.json")):
        raw = audit.read_bytes()
        if audit.name != f"tafsir-{sha(raw)[:16]}.json":
            raise ValueError(f"invalid tafsir audit {audit}")
        merge(tables, records, checked(raw, lambda path: (root / path).read_bytes()))
    return len(records)


def add_arabic_vocalized(c: Catalog) -> int:
    """Retain previously staged AR-VOC releases when rebuilding the catalog."""
    from pathlib import Path
    from mirror_arabic_vocalized import ID, PERMISSIVE, TABLES, merge
    from mirror_arabic_vocalized import sha as digest
    tables = {name: getattr(c, name) for name in TABLES}
    audit_root = Path(c.out) / "audit"
    records = {}
    for audit in sorted(audit_root.glob("arabic-vocalized*.json")):
        raw = audit.read_bytes()
        if audit.name != "arabic-vocalized.json" and audit.name != f"arabic-vocalized-{digest(raw)[:16]}.json":
            raise ValueError(f"AR-VOC audit checksum mismatch: {audit}")
        for record in json.loads(raw)["records"]:
            v = record["variants"]
            from licence_tiers import tier
            permitted = v["licence"] in PERMISSIVE or (tier(v["licence"]) == "B" and
                v.get("licence_tier") == "B" and v.get("store_eligible") is False)
            if not permitted or v["quality"] != "source-vocalized":
                raise ValueError(f"AR-VOC uncleared variant: {v['id']}")
            expected = f"authors/{v['author']}/works/{v['work']}/{v['source']}/{v['variant']}.csv"
            if v["path"] != expected or not all(ID.fullmatch(v[k]) for k in ("author", "work", "source", "variant")):
                raise ValueError(f"AR-VOC invalid path: {v['path']}")
            if c.file_info(v["path"]) != (v["bytes"], v["sha256"]):
                raise ValueError(f"AR-VOC payload checksum mismatch: {v['path']}")
            if v["id"] in records and records[v["id"]] != record:
                raise ValueError(f"AR-VOC audit collision: {v['id']}")
            records[v["id"]] = record
    merge(tables, {}, records.values())
    return len(records)


def add_hq_editions(c: Catalog) -> None:
    import mirror_hq_etext as ar
    import mirror_hq_hebrew as he

    arabic = json.loads(ar.REGISTRY.read_bytes())
    hebrew = json.loads(he.REGISTRY.read_bytes())
    supplement_path = ar.REGISTRY.with_name('hq_arabic_prose_supplement.json')
    supplement = json.loads(supplement_path.read_bytes())
    classical_path = ar.REGISTRY.with_name('hq_arabic_classical_supplement.json')
    classical = json.loads(classical_path.read_bytes())
    tables = {name: getattr(c, name) for name in ar.TABLES}
    manifest = {}
    for rows, merge in [(arabic['books'] + arabic['tei'], ar.merge_catalog),
                        (supplement['books'], ar.merge_catalog), (classical['books'], ar.merge_catalog), (hebrew['works'], he.merge)]:
        for record in rows:
            if c.file_info(record['path']) != (record['bytes'], record['sha256']):
                raise ValueError('HQ edition checksum mismatch: ' + record['path'])
        merge(tables, manifest, rows)
    for registry, prefix in [(ar.REGISTRY, 'hq_arabic_etext_'), (supplement_path, 'hq_arabic_etext_'), (classical_path, 'hq_arabic_etext_'), (he.REGISTRY, 'hq_hebrew_etext_')]:
        data = registry.read_bytes()
        dest = os.path.join(c.out, 'audit', prefix + ar.sha(data) + '.json')
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        with open(dest, 'wb') as stream:
            stream.write(data)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    args = ap.parse_args()
    out = args.output
    c = Catalog(out)

    # 1. Cleared public-domain/BKV/PG/Cusa sources.
    registry = json.load(open(os.path.join(ROOT, "tool", "hf_clearance.json"), encoding="utf-8"))
    for item in registry["items"]:
        if not item.get("mirror"):
            continue
        cat = item.get("catalog")
        if not cat:
            raise RuntimeError(f"no catalog mapping for {item['id']}")
        aid, wid, sid, vid = cat["author"], cat["work"], cat["source"], cat["variant"]
        path = item["mirror_path"]
        size, sha = c.file_info(path)
        c.add_author(aid, item["author"])
        c.add_work(aid, wid, item.get("work_title") or item["title"])
        ed = item.get("edition", {})
        source_meta = {
            "title": ed.get("edition") or item["title"],
            "publisher": ed.get("publisher"),
            "place": ed.get("place"),
            "year": ed.get("year"),
            "editor": ed.get("editor"),
            "translator": ed.get("translator"),
            "licence": item["rights"].get("license"),
            "credit": item.get("rights", {}).get("basis"),
            "url": item["source"].get("page_url"),
            "notes": item.get("notes", ""),
            "quality": item.get("quality", ""),
            "rights": item.get("rights", {}),
            "clearance_id": item["id"],
        }
        c.add_source(aid, wid, sid, source_meta)
        c.add_variant(aid, wid, sid, vid, {
            "path": path, "language": item["language"], "format": ext_of(path),
            "licence": item["rights"].get("license"), "credit": item.get("rights", {}).get("basis") or "",
            "bytes": size, "sha256": sha, "quality": item.get("quality", ""),
            "notes": item.get("notes", ""), "source_sha256": item["source"].get("sha256"),
        })

    # 2. Vetera Novis mirror.
    vn = json.load(open(os.path.join(ROOT, "tool", "vetera_novis_works.json"), encoding="utf-8"))
    from vn_legacy_holds import held
    for w in vn["works"]:
        if held(w):
            continue
        aid, wid, sid, vid = w["author_id"], w["work_id"], w["source_id"], w["variant_id"]
        path = w["file"]
        size, sha = c.file_info(path)
        c.add_author(aid, w["author"])
        c.add_work(aid, wid, w["title"])
        c.add_source(aid, wid, sid, {
            "title": f"Vetera Novis TEI transcription: {w['title']}",
            "publisher": "Vetera Novis",
            "year": None,
            "licence": w["licence"],
            "credit": w.get("credit", ""),
            "url": w.get("work_url"),
            "notes": "Original-language TEI export; translations remain on veteranovis.org.",
            "available_languages": w.get("available_languages", []),
            "license_codes": w.get("license_codes", []),
            "source_rights_status": w.get("source_rights_status"),
            "contribution_license": w.get("contribution_license"),
            "quality": "tei",
            "collection": w["collection"],
        })
        c.add_variant(aid, wid, sid, vid, {
            "path": path, "language": w["language"], "format": "xml",
            "licence": w["licence"], "credit": w.get("credit", ""),
            "bytes": size, "sha256": sha, "quality": "tei",
            "notes": "Original language; TEI header with source attribution.",
            "source_url": w.get("work_url"),
        })

    from mirror_medieval_latin import REGISTRY as latin_registry, variant as latin_variant
    for w in json.loads(latin_registry.read_bytes()):
        meta = latin_variant(w)
        if c.file_info(meta["path"]) != (meta["bytes"], meta["sha256"]):
            raise RuntimeError("Latin TEI checksum mismatch: " + meta["path"])
        c.add_variant(w["author_id"], w["work_id"], w["source_id"], w["variant_id"], meta)

    # 3. Edition Deutscher Idealismus mirror.
    ide = json.load(open(os.path.join(ROOT, "tool", "idealism_works.json"), encoding="utf-8"))
    for w in ide["works"]:
        aid, wid, sid, vid = w["author_id"], w["work_slug"], w["source_id"], w["variant_id"]
        path = w["file"]
        size, sha = c.file_info(path)
        c.add_author(aid, w["author_name"])
        c.add_work(aid, wid, w["title"])
        c.add_source(aid, wid, sid, {
            "title": w["edition_title"],
            "publisher": "Edition Deutscher Idealismus",
            "year": None,
            "editor": "Giuliano Infantino",
            "edition_version": w["edition_version"],
            "licence": "CC-BY-4.0",
            "credit": w["credit"],
            "url": w["source_url"],
            "notes": f"TEI in DTABf; siglum {w.get('siglum','')}; raw text public domain, transcription/markup/TEI CC BY 4.0.",
            "quality": "tei",
            "siglum": w.get("siglum", ""),
            "series": w.get("series", ""),
            "original_title": w.get("original_title", ""),
        })
        c.add_variant(aid, wid, sid, vid, {
            "path": path, "language": "de", "format": "xml",
            "licence": "CC-BY-4.0", "credit": w["credit"],
            "bytes": size, "sha256": sha, "quality": "tei",
            "notes": f"DTABf TEI, edition version {w['edition_version']}.",
            "source_url": w["source_url"],
        })

    # 4. Robinson-Pierpont Byzantine Greek New Testament (unaccented).
    byz = json.load(open(os.path.join(ROOT, "tool", "byztxt_works.json"), encoding="utf-8"))
    for w in byz["works"]:
        aid, wid, sid, vid = w["author_id"], w["work_id"], w["source_id"], w["variant_id"]
        path = w["file"]
        size, sha = c.file_info(path)
        c.add_author(aid, w["author"])
        c.add_work(aid, wid, w["title"])
        c.add_source(aid, wid, sid, {
            "title": byz["edition"],
            "publisher": byz.get("publisher"),
            "year": byz.get("year"),
            "editor": "Maurice A. Robinson, William G. Pierpont",
            "licence": w["licence"],
            "credit": w["credit"],
            "url": w["source_url"],
            "notes": byz.get("note", ""),
            "quality": "tei",
            "original_title": w.get("original_title", ""),
            "order": w.get("order"),
        })
        c.add_variant(aid, wid, sid, vid, {
            "path": path, "language": w["language"], "format": "xml",
            "licence": w["licence"], "credit": w["credit"],
            "bytes": size, "sha256": sha, "quality": "tei",
            "notes": "Unaccented, unaspirated Robinson-Pierpont Byzantine Greek TEI.",
            "source_url": w["source_url"],
        })

    # 5. Project Ben-Yehuda unpointed public-domain Hebrew works.
    pby = json.load(open(os.path.join(ROOT, "tool", "ben_yehuda_works.json"), encoding="utf-8"))
    pby_authors = pby["authors"]
    pby_commit = pby["pby_commit"]
    pby_credit = pby["credit"]
    for w in pby["works"]:
        aid, wid = w["author_id"], w["work_id"]
        sid, vid = "project-ben-yehuda", "he-plain"
        path = f"authors/{aid}/works/{wid}/{sid}/{vid}.txt"
        size, sha = c.file_info(path)
        am = pby_authors[aid]
        c.add_author(aid, am.get("name") or aid)
        for co in w.get("coauthors", []):
            cm = pby_authors.get(co.get("id", ""), {})
            c.add_author(co["id"], cm.get("name") or co.get("name") or co["id"])
        c.add_work(aid, wid, w["title"])
        rel = "txt_stripped/" + w["pby_path"].lstrip("/") + ".txt"
        source_url = f"https://raw.githubusercontent.com/projectbenyehuda/public_domain_dump/{pby_commit}/{rel}"
        c.add_source(aid, wid, sid, {
            "title": "Project Ben-Yehuda public-domain dump (unpointed)",
            "publisher": "Project Ben-Yehuda",
            "year": w.get("source_edition_year"),
            "licence": "LicenseRef-Public-Domain",
            "credit": pby_credit,
            "url": source_url,
            "notes": w.get("source_edition") or "",
            "quality": "plain-transcription",
            "genre": w.get("genre"),
            "pby_id": w.get("pby_id"),
            "pby_path": w.get("pby_path"),
            "creator_deaths": w.get("creator_deaths", []),
            "coauthors": w.get("coauthors", []),
            "translators": w.get("translators", []),
            "source_edition": w.get("source_edition"),
            "source_edition_year": w.get("source_edition_year"),
            "wikidata": am.get("wikidata"),
            "death_year_source": am.get("death_year_source"),
        })
        c.add_variant(aid, wid, sid, vid, {
            "path": path, "language": "he", "format": "txt",
            "licence": "LicenseRef-Public-Domain", "credit": pby_credit,
            "bytes": size, "sha256": sha, "quality": "plain-transcription",
            "notes": "Unpointed (txt_stripped) Project Ben-Yehuda text; public domain in Israel and the US; "
                     "all creators died by 1955 and the source edition is dated 1856–1930.",
            "source_url": source_url,
        })

    # 6. Additional unaccented Greek NT editions (byztxt textonly, converted to Unicode).
    ged = json.load(open(os.path.join(ROOT, "tool", "greek_editions_works.json"), encoding="utf-8"))
    for w in ged["works"]:
        aid, wid, sid, vid = w["author_id"], w["work_id"], w["source_id"], w["variant_id"]
        path = w["file"]
        size, sha = c.file_info(path)
        ed = ged["editions"][w["edition_id"]]
        c.add_author(aid, w["author"])
        c.add_work(aid, wid, w["title"])
        c.add_source(aid, wid, sid, {
            "title": ed["title"],
            "edition": ed["edition"],
            "publisher": ed.get("repo"),
            "year": ed.get("year"),
            "editor": "Maurice A. Robinson (transcription)",
            "licence": w["licence"],
            "credit": w["credit"],
            "url": w["source_url"],
            "notes": "Unaccented, unaspirated Greek; converted from the repository's Beta Code textonly file.",
            "source_path": w["source_path"],
            "source_commit": w["source_commit"],
            "source_beta_sha256": w.get("source_beta_sha256"),
            "quality": "plain-transcription",
        })
        c.add_variant(aid, wid, sid, vid, {
            "path": path, "language": w["language"], "format": "txt",
            "licence": w["licence"], "credit": w["credit"],
            "bytes": size, "sha256": sha, "quality": "plain-transcription",
            "notes": "Unaccented Greek text converted from Beta Code (byztxt textonly); no accents added.",
            "source_url": w["source_url"],
            "source_beta_sha256": w.get("source_beta_sha256"),
        })

    # 7. Selected Sefaria Hebrew works (Tosefta CC BY; public-domain classics).
    sef = json.load(open(os.path.join(ROOT, "tool", "sefaria_hebrew_works.json"), encoding="utf-8"))
    pointed = json.load(open(os.path.join(ROOT, "tool", "sefaria_vocalized_works.json"), encoding="utf-8"))
    add_sefaria(c, sef)
    add_sefaria(c, pointed)

    from mirror_historical_islamic import HISTORICAL, add_historical
    from mirror_vocalized import ARABIC, add_arabic

    add_arabic(c, json.loads(ARABIC.read_bytes()))
    add_historical(c, json.loads(HISTORICAL.read_bytes()))

    # 8. Open-Hadith-Data: nine canonical hadith collections in unvocalized Arabic.
    had = json.load(open(os.path.join(ROOT, "tool", "hadith_works.json"), encoding="utf-8"))
    for w in had["works"]:
        aid, wid, sid, vid = w["author_id"], w["work_id"], w["source_id"], w["variant_id"]
        path = w["file"]
        size, sha = c.file_info(path)
        c.add_author(aid, w["author"])
        c.add_work(aid, wid, w["title"])
        c.add_source(aid, wid, sid, {
            "title": w["source_title"],
            "edition": w["edition_title"],
            "publisher": w.get("publisher"),
            "year": w.get("year"),
            "editor": "",
            "licence": w["licence"],
            "credit": w["credit"],
            "url": w["source_url"],
            "notes": had.get("note", ""),
            "quality": "plain-transcription",
            "original_title": w.get("original_title", ""),
            "source_repo": had["source"],
            "source_commit": had.get("commit"),
        })
        c.add_variant(aid, wid, sid, vid, {
            "path": path, "language": w["language"], "format": "csv",
            "licence": w["licence"], "credit": w["credit"],
            "bytes": size, "sha256": sha, "quality": "plain-transcription",
            "notes": "Unvocalized Arabic hadith CSV; one row per hadith.",
            "source_url": w["source_url"],
        })

    # 9. The Plato Reader: Burnet Greek (CC0) and public-domain translations.
    plat = json.load(open(os.path.join(ROOT, "tool", "plato_works.json"), encoding="utf-8"))
    for w in plat["works"]:
        aid, wid, sid = "plato", w["slug"], "plato-reader"
        c.add_author(aid, w["author"])
        c.add_work(aid, wid, w["title"])
        c.add_source(aid, wid, sid, {
            "title": "The Plato Reader (Greek and facing English, Stephanus sections)",
            "publisher": "The Plato Reader / John H. Boyer",
            "year": "2026",
            "editor": "John Burnet (Greek); translators per variant",
            "licence": "Mixed: Greek CC0 1.0; English CC BY-SA 4.0",
            "credit": plat.get("note", ""),
            "url": plat["source"],
            "site": plat.get("site"),
            "source_commit": plat.get("commit"),
            "works_ts_url": plat.get("works_ts_url"),
            "notes": "Derived from the deployed data of The Plato Reader; only the text rows are "
                     "mirrored, not the web app, morphology or LSJ data.",
            "original_title": w.get("greek_title"),
            "abbreviation": w.get("abbr"),
            "period": w.get("period"),
            "authenticity": w.get("authenticity"),
            "narrator": w.get("narrator"),
            "books": w.get("books"),
            "checked": plat.get("checked"),
        })
        for vid, v in w["variants"].items():
            path = v["file"]
            size, sha = c.file_info(path)
            c.add_variant(aid, wid, sid, vid, {
                "path": path, "language": v["language"], "format": "json",
                "licence": v["licence"], "credit": v["credit"],
                "bytes": size, "sha256": sha, "quality": "aligned-transcription",
                "edition": v.get("edition", ""),
                "translator": v.get("translator"),
                "notes": f"{v.get('rows', 0)} Stephanus section rows; text only, with speaker labels.",
                "source_books": v.get("source_books", []),
            })

    # 10. Public-domain philosophy and political-philosophy translations.
    phil = json.load(open(os.path.join(ROOT, "tool", "philosophy_works.json"), encoding="utf-8"))
    pol = json.load(open(os.path.join(ROOT, "tool", "political_philosophy_works.json"), encoding="utf-8"))
    early = json.load(open(os.path.join(ROOT, "tool", "early_modern_works.json"), encoding="utf-8"))
    for snapshot in (phil, pol, early):
        for w in snapshot["works"]:
            aid, wid, sid, vid = w["author_id"], w["work_id"], w["source_id"], w["variant_id"]
            path = w["mirror_path"]
            size, sha = c.file_info(path)
            c.add_author(aid, w["author"])
            c.add_work(aid, wid, w["title"])
            c.add_source(aid, wid, sid, {
                "title": w["source_title"],
                "edition": w.get("edition_title"),
                "publisher": "Project Gutenberg" if w["source_kind"] == "project_gutenberg" else "Internet Archive scan",
                "year": w.get("year"),
                "translator": w.get("translator") or None,
                "translator_dates": w.get("translator_dates") or None,
                "licence": w["licence"],
                "credit": w["credit"],
                "url": w["source_page"],
                "download_url": w["source_url"],
                "notes": w.get("notes", ""),
                "rights": {"basis": w.get("rights_basis", ""), "checked": snapshot.get("checked")},
                "quality": w.get("quality", ""),
                "source_kind": w.get("source_kind"),
                "contents": w.get("contents"),
            })
            c.add_variant(aid, wid, sid, vid, {
                "path": path, "language": w["language"], "format": "txt",
                "licence": w["licence"], "credit": w["credit"],
                "bytes": size, "sha256": sha, "quality": w.get("quality", ""),
                "notes": w.get("notes", ""),
                "source_url": w["source_url"],
                "rights_basis": w.get("rights_basis", ""),
            })

    # 11. Aristotle in Greek with facing English and German translations,
    # aligned by Bekker column and canonical line milestones.
    arist = json.load(open(os.path.join(ROOT, "tool", "aristotle_works.json"), encoding="utf-8"))
    for w in arist["works"]:
        aid = w.get("author_id", "aristotle")
        wid = w["slug"]
        c.add_author(aid, w["author"])
        c.add_work(aid, wid, w["title"])
        for vid, v in w["variants"].items():
            if v["licence"] == "LicenseRef-Unknown":
                continue  # audit-only; never publish or advertise as cleared
            path = v["file"]
            parts = path.split("/")
            sid = parts[4] if len(parts) > 5 else "aristotle-reader"
            size, sha = c.file_info(path)
            if v.get("format") == "peters-tei":
                add_peters_edition(c, aid, wid, sid, v, size, sha)
                continue
            if sid == "aristotle-reader":
                source_meta = {
                    "title": "The Aristotle Reader (aligned corpus)",
                    "publisher": "The Aristotle Reader / John H. Boyer",
                    "year": "2026",
                    "editor": w.get("greek_edition") if v["language"] == "grc" else v.get("translator"),
                    "translator": v.get("translator") or None,
                    "licence": "Mixed: per-variant CC0, public domain or CC BY-SA 4.0",
                    "credit": "The Aristotle Reader, John H. Boyer, https://github.com/johnhboyer-sys/aristotle-reader; see each variant for its rights and attribution",
                    "url": arist.get("site"),
                    "source_commit": arist.get("commit"),
                    "works_ts_url": arist.get("works_ts_url"),
                    "notes": "Derived from the deployed data of The Aristotle Reader; text rows only, not its web app, morphology or LSJ data.",
                }
            else:
                source_meta = {
                    "title": v.get("source", "Project Gutenberg"),
                    "publisher": "Project Gutenberg",
                    "year": None,
                    "editor": v.get("translator"),
                    "translator": v.get("translator") or None,
                    "licence": v["licence"],
                    "credit": v["credit"],
                    "url": v.get("source_url"),
                    "notes": "Project Gutenberg e-text retained verbatim at the raw_file path; the aligned JSON splits it at printed Bekker marginalia.",
                }
            c.add_source(aid, wid, sid, source_meta)
            c.add_variant(aid, wid, sid, parts[-1].replace(".json", ""), {
                "path": path, "language": v["language"], "format": "json",
                "licence": v["licence"], "credit": v["credit"],
                "bytes": size, "sha256": sha,
                "quality": "aligned-transcription",
                "edition": v.get("edition", ""),
                "translator": v.get("translator"),
                "notes": (
                    f"{v.get('rows', 0)} rows (Bekker columns or synthetic columns); "
                    "milestone annotations for canonical line starts; text with chapter/verse markers removed."
                ),
                "rights_basis": v.get("rights_basis", ""),
                "source_url": v.get("source_url"),
                "source_books": v.get("source_books"),
                "raw_file": v.get("raw_file"),
            })

    # MED: historical OCR; acquire the pinned text payloads before rebuilding.
    from mirror_medieval_texts import REGISTRY as med_registry, SUPPLEMENT, snapshot, records as med_records
    med = json.load(open(med_registry, encoding="utf-8"))
    scholastic = med_registry.with_name("medieval_scholastic.json")
    for extra in (SUPPLEMENT, scholastic):
        med["texts"].extend(json.loads(extra.read_bytes())["texts"])
    for w in med["texts"]:
        size, sha = c.file_info(w["path"])
        if size != w["bytes"] or sha != w["sha256"]:
            raise RuntimeError(f"MED payload checksum mismatch: {w['path']}")
        r = med_records(w)
        c.add_author(w["author"], w["author_name"])
        c.add_work(w["author"], w["work"], w["work_title"])
        a, b, d = w["author"], w["work"], w["source"]
        c.add_source(a, b, d, {k: v for k, v in r["sources"].items() if k not in ("id", "author", "work", "source")})
        c.add_variant(a, b, d, r["variants"]["variant"], {k: v for k, v in r["variants"].items() if k not in ("id", "author", "work", "source", "variant")})

    ar_voc_count = add_arabic_vocalized(c)
    tafsir_count = add_tafsir(c)
    add_hq_editions(c)
    tei_count = add_medieval_editions(c)
    from pathlib import Path
    from mirror_alcorpus import restore as restore_alcorpus
    restore_alcorpus(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from mirror_dcgas_arabic import restore as restore_dcgas
    restore_dcgas(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from alcorpus_supplement import restore as restore_alcorpus_supplement
    restore_alcorpus_supplement(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from dcgas_full import restore as restore_dcgas_full
    restore_dcgas_full(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from publish_hallberg_scta import restore as restore_hallberg_scta
    restore_hallberg_scta(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from hallberg_mixed import restore as restore_hallberg_mixed
    restore_hallberg_mixed(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from mirror_scholarly_tei import restore as restore_scholarly
    restore_scholarly(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from mirror_vetera_commentaries import restore as restore_vetera_commentaries
    restore_vetera_commentaries(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from publish_vetera_library import restore as restore_vetera_library
    restore_vetera_library(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from mirror_neoplatonic_witnesses import restore as restore_neoplatonic
    restore_neoplatonic(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from mirror_vn_replacements import restore as restore_vn_replacements
    restore_vn_replacements(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from mirror_mtp_cowell import restore as restore_mtp_cowell
    from mirror_mtp_sarit import restore as restore_mtp_sarit
    from mirror_mtp_ambuda import restore as restore_mtp_ambuda
    from mirror_mtp_shankara import restore as restore_mtp_shankara
    from mirror_mtp_venkatesha import restore as restore_mtp_venkatesha
    from publish_mtp_macaulay import restore as restore_mtp_macaulay
    for restore in (restore_mtp_sarit, restore_mtp_cowell, restore_mtp_ambuda, restore_mtp_shankara, restore_mtp_venkatesha, restore_mtp_macaulay):
        restore(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from spiritual_texts import restore as restore_spiritual_texts
    restore_spiritual_texts(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from mirror_vn_spanish import restore as restore_vn_spanish
    restore_vn_spanish(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from mirror_mtp_hymns import restore as restore_mtp_hymns
    restore_mtp_hymns(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from mirror_indic_pg import restore as restore_indic_pg
    restore_indic_pg(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    from mirror_indic_sarit import restore as restore_indic_sarit
    restore_indic_sarit(Path(c.out), {name: getattr(c, name) for name in ("authors", "works", "sources", "variants")})
    c.write()

    # Snapshot copies for auditability.
    audit = os.path.join(out, "audit")
    os.makedirs(audit, exist_ok=True)
    for src, name in (
        (os.path.join(ROOT, "tool", "hf_clearance.json"), "clearance.json"),
        (os.path.join(ROOT, "tool", "vetera_novis_works.json"), "vetera_novis_works.json"),
        (os.path.join(ROOT, "tool", "idealism_works.json"), "idealism_works.json"),
        (os.path.join(ROOT, "tool", "byztxt_works.json"), "byztxt_works.json"),
        (os.path.join(ROOT, "tool", "ben_yehuda_works.json"), "ben_yehuda_works.json"),
        (os.path.join(ROOT, "tool", "greek_editions_works.json"), "greek_editions_works.json"),
        (os.path.join(ROOT, "tool", "sefaria_hebrew_works.json"), "sefaria_hebrew_works.json"),
        (os.path.join(ROOT, "tool", "sefaria_vocalized_works.json"), "sefaria_vocalized_works.json"),
        (str(ARABIC), ARABIC.name),
        (str(HISTORICAL), HISTORICAL.name),
        (os.path.join(ROOT, "tool", "hadith_works.json"), "hadith_works.json"),
        (os.path.join(ROOT, "tool", "plato_works.json"), "plato_works.json"),
        (os.path.join(ROOT, "tool", "philosophy_works.json"), "philosophy_works.json"),
        (os.path.join(ROOT, "tool", "political_philosophy_works.json"), "political_philosophy_works.json"),
        (os.path.join(ROOT, "tool", "early_modern_works.json"), "early_modern_works.json"),
        (os.path.join(ROOT, "tool", "aristotle_works.json"), "aristotle_works.json"),
        (str(med_registry), "medieval_text_sources_2026-12-25.json"),
        (str(SUPPLEMENT), snapshot(SUPPLEMENT.read_bytes())),
        (str(scholastic), snapshot(scholastic.read_bytes())),
        (str(latin_registry), snapshot(latin_registry.read_bytes())),
    ):
        shutil.copyfile(src, os.path.join(audit, name))

    total_bytes = sum(v["bytes"] for v in c.variants.values())
    vn_safe = sum(1 for w in vn["works"] if w["collection"] == "vetera-novis")
    vn_sa = sum(1 for w in vn["works"] if w["collection"] == "vetera-novis-sa")
    readme = f"""---
license: other
pretty_name: CrispFolio source texts
language:
- la
- grc
- de
- fr
- en
- enm
- es
- he
- ar
tags:
- medieval
- scholasticism
- classics
- public-domain
- cc-by-4.0
- cc0
---

# CrispFolio source texts

Open, audited source texts for CrispFolio, organized by **author → work → source → variant**.

## Layout

```text
authors/<author>/works/<work>/<source>/<variant>.<ext>
catalog/authors.jsonl
catalog/works.jsonl
catalog/sources.jsonl
catalog/variants.jsonl
manifest.jsonl
audit/
```

- `author`: stable author id (`bonaventure`, `thomas-aquinas`, `hegel`, …)
- `work`: abstract work or volume id (`summa-theologiae`, `gw-1`, …)
- `source`: edition, collection, scan or upstream dataset
- `variant`: language, format, version or transcription (`la-ocr`, `de-tei-1.13`, …)

Every file has one row in `manifest.jsonl` with nested author/work/source/variant
records, licence, credit/attribution, byte count and SHA-256. The normalised JSONL
tables under `catalog/` are the same data split by level.

## Contents

- **Cleared public-domain texts and transcriptions:** {sum(1 for i in registry['items'] if i.get('mirror'))} files
  (Bonaventure, Aquinas, Boethius, Bernard, à Kempis, Julian of Norwich, Benedict,
  Jacobus de Voragine, Nicholas of Cusa's Paris 1514 *Opera*, and {sum(1 for i in registry['items'] if i.get('mirror') and i.get('source', {}).get('kind') == 'bkv_epub')} Bibliothek der
  Kirchenväter translations; BKV and Project Gutenberg e-text terms retained where
  applicable). Full rights audit: `audit/clearance.json`.
- **Vetera Novis:** {vn_safe + vn_sa} original-language TEI works mirrored from
  [veteranovis.org](https://veteranovis.org) — {vn_safe} works whose components are
  public domain/CC0/CC BY 4.0, and {vn_sa} CC BY-SA 4.0 works (the latter are
  download-only and omitted from store builds). Per-work attribution is in the
  TEI header and the source record; snapshot: `audit/vetera_novis_works.json`.
- **Edition Deutscher Idealismus:** {len(ide['works'])} German TEI volumes
  (DTABf) from [idealismedition.com](https://www.idealismedition.com): Fichte,
  Schelling, Hegel, Jacobi, Reinhold, Maimon, Schulze, Herder, Goethe and
  Schiller. Public-domain texts; transcription, markup and TEI by Giuliano
  Infantino under CC BY 4.0. Snapshot: `audit/idealism_works.json`. Their tools
  data are deliberately not mirrored; we will build our own analyses.
- **Robinson–Pierpont Byzantine Greek New Testament (unaccented):**
  {len(byz['works'])} unaccented, unaspirated Greek TEI books (RP2018 with 2023
  adjustments), public domain / CC0 1.0, from
  [byztxt/byzantine-majority-text](https://github.com/byztxt/byzantine-majority-text).
  Snapshot: `audit/byztxt_works.json`.
- **Project Ben-Yehuda (unpointed Hebrew):** {len(pby['works'])} public-domain
  Hebrew works from [benyehuda.org](https://benyehuda.org), unpointed
  (`txt_stripped`) and mirrored in full. Selection and per-work audit in
  `audit/ben_yehuda_works.json`: public domain in Israel and the US (all
  authors/translators died by 1955; source editions 1856–1930). Credit:
  Project Ben-Yehuda volunteers, https://benyehuda.org.
- **Additional unaccented Greek NT editions:** {len(ged['works'])} books across
  five public-domain byztxt editions (Westcott–Hort, Elzevir, Stephanus,
  Scrivener, Antoniades), converted from Beta Code to Unicode; snapshot
  `audit/greek_editions_works.json`.
- **Sefaria Hebrew works:** {len(sef['works'])} unpointed Hebrew works:
  33 Tosefta tractates (Lieberman edition, CC BY 4.0), 10 public-domain
  classics (Shulchan Arukh, Guide for the Perplexed, Eight Chapters, Akeidat
  Yitzchak, The Wars of the Lord, HaEmunot veHaDeot, Ohr Hashem), 21 midrashim
  (Pesikta DeRav Kahana is CC BY 4.0; the others public domain) and 13 minor
  tractates of the Vilna Talmud (public domain). Snapshot:
  `audit/sefaria_hebrew_works.json`.

- **Pointed Hebrew from Sefaria** includes Duties of the Heart in Judah ibn
  Tibbon’s translation, Sefer HaChinukh, Sha’arei Teshuvah, Mesillat Yesharim,
  Sifrei Devarim, Bnei Machshava Tova and Mei HaShiloach (CC0). Public-domain
  editions include Pirkei DeRabbi Eliezer, Solomon ibn Gabirol’s Azharot and
  Keter Malkhut, Sefer Hamitzvot of Rasag, the Hebrew Wisdom of Solomon
  (Warsaw, 1885) and the Pesach Haggadah. Pointing varies by edition.
  The 37 editions also include expanded Bible commentaries by Kli Yakar,
  Or HaChaim, Ramban and Sforno. See `audit/sefaria_vocalized_works.json` for
  rights, sources and checksums.

- **Arabic vocalized sources:** 68 variants comprising the public-domain Van Dyck
  Bible (66 books), the verbatim Tanzil Quran text, and Nahw speech transcriptions
  (CC BY 4.0). See `audit/arabic_vocalized_works.json` for the edition-specific terms.
- **Historical Arabic and Judaica:** 35 raw OCR files and seven PDF facsimiles.
  The scans preserve the original scripts. The OCR is uncorrected and may omit
  script or text. Publication and source rights are documented for each witness
  in `audit/historical_islamic_works.json`.

- **Open-Hadith-Data (unvocalized Arabic):** {len(had['works'])} canonical hadith
  collections (Sahih al-Bukhari, Sahih Muslim, Sunan Abi Dawud, Jami' at-Tirmidhi,
  Sunan al-Nasa'i, Sunan Ibn Majah, Muwatta Malik, Musnad Ahmad ibn Hanbal,
  Sunan al-Darimi). Database under ODbL 1.0 / DbCL 1.0 (download-only,
  share-alike; omitted from store builds); Arabic hadith texts public domain.
  Snapshot: `audit/hadith_works.json`.

- **The Plato Reader:** {len(plat['works'])} works in {sum(len(w['variants']) for w in plat['works'])}
  variants — Burnet's Greek (CC0 1.0, 36 files), public-domain Loeb translations
  via Perseus TEI encoding (CC BY-SA 4.0, 36 files), and Jowett's 3rd edition
  (CC BY-SA 4.0 aligned rows, {sum(1 for w in plat['works'] if 'jowett' in w['variants'])} files).
  Rows follow Stephanus sections with speaker sigla; only text rows are mirrored,
  not the reader's morphology/LSJ data. Snapshot: `audit/plato_works.json`.

- **Aristotle:** {len(arist['works'])} works in {sum(v['licence'] != 'LicenseRef-Unknown' for w in arist['works'] for v in w['variants'].values())}
  cleared variants — Greek line corpus (CC0 1.0), De Plantis (CC BY-SA 4.0), Greek Rhetorica
  ad Alexandrum held pending clearance; English translations for all works
  (public domain, or Perseus TEI under CC BY-SA 4.0), and German public-domain translations from
  Project Gutenberg (Rolfes, Gudemann). Rows are aligned by Bekker column (e.g. 1094a) with
  canonical line milestone annotations (1094a1, …); non-Bekker works follow the Reader's synthetic
  columns. Only text rows are mirrored, not the reader's morphology/LSJ data. Tier B applies
  to individual CC BY-SA editions; their original grants are retained. Snapshot: `audit/aristotle_works.json`.

- **Philosophy in translation:** {len(phil['works'])} public-domain translations — Project Gutenberg
  e-texts of Aristotle, Epictetus, Marcus Aurelius, Seneca, Lucretius, Descartes, Spinoza, Kant,
  Hume and Nietzsche, plus Schleiermacher's German Plato (six OCR volumes from Internet Archive).
  The Project Gutenberg files retain the PG License verbatim; Schleiermacher's volumes are raw OCR,
  not proofread and without Stephanus alignment. Snapshot: `audit/philosophy_works.json`.

- **Political philosophy in English:** {len(pol['works'])} public-domain works from Project
  Gutenberg — Machiavelli, Hobbes, Locke, Adam Smith, Mill, Marx and Engels, Paine and
  Wollstonecraft. The PG License is retained verbatim in each file. Snapshot:
  `audit/political_philosophy_works.json`.

- **Early modern philosophy and theology:** {len(early['works'])} public-domain works from
  Project Gutenberg — Montaigne, Descartes, Voltaire, La Rochefoucauld, Pascal, Calvin,
  Newman and Luther, in French, Latin and English. Snapshot: `audit/early_modern_works.json`.

- **Edited Arabic, Hebrew and Aramaic texts** include 122 Hindawi books and
  Galen in TEI and reading text (CC BY 4.0), plus 14 public-domain Sefaria
  editions. The two Zohar editions use the Aramaic language code.

- **Medieval and early modern TEI editions:** {tei_count} files from openMGH and
  the School of Salamanca, including source editions and individual volumes.

- **Medieval historical witnesses:** {len(med["texts"])} public-domain raw OCR volumes;
  not proofread or critical editions. Corresponding audit records also identify
  nine Fragmentarium records and Wrocław I F 724 under `digitizations/`.

- **Arabic tafsīr and studies:** {tafsir_count} variants. See `audit/tafsir-*.json` for gaps and licences.
- **Vocalized classical Arabic:** {ar_voc_count} source-vocalized CSV variants
  from reviewed AR-VOC releases (where staged); see `audit/arabic-vocalized*.json`.

Total: **{len(c.variants)} files**, **{total_bytes / 1e6:.1f} MB**.

Besides these, `packs/` has works of Latin church fathers, Carolingian writers and popes, councils and liturgy
ready to open in CrispFolio (CC BY-SA 4.0, from Latin Wikisource). They are not in `manifest.jsonl`; see
`packs/README.md` and `packs/index.jsonl`. `mended/` has nineteen of the pages, restored after an automatic
translation had damaged them, with a list of all changes.

## Rights and attribution

Every source record carries its licence and credit. Most Project Gutenberg e-texts are
kept verbatim with their Project Gutenberg licence. The historical Indic PG batches
retain the public-domain reading text and credits, remove the Project Gutenberg
header/footer at explicit markers, normalize line endings, and preserve original
Git blob hashes and edition scope in `audit/indic-pg-*.json`. BKV texts retain their source
note; Vetera Novis transcriptions are used under their per-work PD/CC0/CC BY/CC
BY-SA terms; Edition Deutscher Idealismus TEI is CC BY 4.0 with attribution to
Giuliano Infantino and the respective edition/version. This repository is a
project clearance record, not legal advice.
"""
    with open(os.path.join(out, "README.md"), "w", encoding="utf-8") as f:
        f.write(readme)
    print(f"Catalog: {len(c.authors)} authors, {len(c.works)} works, {len(c.sources)} sources, {len(c.variants)} variants, {total_bytes/1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
