#!/usr/bin/env python3
"""Build a reproducible Tier B reader index from the verified ALCorpus audit."""
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parent.parent
REGISTRY = ROOT / "tool" / "alcorpus_works.json"
REVISION = "367369bf22532f512d5437ff9c759f08babc27b6"
AUDIT_SHA256 = "b6e309c7692ac256ddd7cb178ebba700f80e0dbaf6a341653daa8ce60770d41d"
ARCHIVE_SHA256 = "6600b39f7264ed136659e36bccef6ffa88faef49177baaa02a17f5bf74df70f1"
AUDIT = f"audit/alcorpus-v040-{AUDIT_SHA256}.json"
LICENSE = "CC-BY-SA-4.0"
DOI = "https://doi.org/10.5281/zenodo.21065898"
LANGUAGES = {"ar": 53, "la": 156}


def registry_from_audit(raw):
    if hashlib.sha256(raw).hexdigest() != AUDIT_SHA256:
        raise ValueError("unverified ALCorpus audit")
    audit = json.loads(raw)
    if (audit["version"], audit["archive_sha256"], audit["licence"], audit["tier"]) != (
            "0.4.0", ARCHIVE_SHA256, LICENSE, "B"):
        raise ValueError("invalid ALCorpus audit release")
    works = []
    for record in audit["records"]:
        a, s, v = (record[k] for k in ("authors", "sources", "variants"))
        if v["tier"] != "B" or s["tier"] != "B" or s["licence"] != LICENSE:
            raise ValueError("unexpected ALCorpus tier")
        alt = list(dict.fromkeys(t["title"] for t in s["alternate_titles"]
                                 if t["title"] and t["title"] != s["title"]))
        edition = "Arabic and Latin Corpus v0.4.0" + (" · " + " · ".join(alt) if alt else "")
        description = "Scholarly TEI. Original source spelling and annotations."
        if coverage := v.get("coverage"):
            description += (f" Supplied marks: {coverage['marked_words']}/"
                            f"{coverage['arabic_words']} estimated Arabic words.")
        works.append(dict(id=f"{v['work']}.{v['language']}", language=v["language"],
                          bytes=v["bytes"], author=a["name"], title=s["title"], edition=edition,
                          path=v["path"], sha256=v["sha256"], licence=v["licence"], credit=v["credit"],
                          group="Arabic editions" if v["language"] == "ar" else "Latin editions",
                          description=description, source_url=v["source_url"]))
    registry = dict(version="0.4.0", revision=REVISION, archive_sha256=ARCHIVE_SHA256,
                    audit=AUDIT, licence=LICENSE, tier="B", works=works)
    list(rows(registry))
    return registry


def verify_reader(raw, registry=None):
    """Compare every reader field with the independently pinned publication audit."""
    expected = registry_from_audit(raw)
    if registry is None:
        registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
    if registry != expected:
        for i, (actual, wanted) in enumerate(zip(registry["works"], expected["works"])):
            if actual != wanted:
                fields = sorted(k for k in actual.keys() | wanted.keys()
                                if actual.get(k) != wanted.get(k))
                raise ValueError(f"ALCorpus reader drift at {i} ({wanted['id']}): {fields}")
        raise ValueError("ALCorpus release metadata or edition count changed")
    return len(expected["works"])


def rows(registry=None):
    if registry is None:
        registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
    if (registry["version"], registry["revision"], registry["archive_sha256"],
            registry["audit"], registry["licence"], registry["tier"]) != (
            "0.4.0", REVISION, ARCHIVE_SHA256, AUDIT, LICENSE, "B"):
        raise ValueError("invalid ALCorpus release pin")
    works = registry["works"]
    if Counter(w["language"] for w in works) != LANGUAGES:
        raise ValueError("incomplete ALCorpus index")
    if len({w["id"] for w in works}) != len(works) or len({w["path"] for w in works}) != len(works):
        raise ValueError("duplicate ALCorpus edition")
    for w in works:
        lang = w["language"]
        if (w["licence"] != LICENSE or w["source_url"] != DOI or w["bytes"] <= 0
                or not re.fullmatch(r"alcorpus-[a-z0-9-]+\." + lang, w["id"])
                or not re.fullmatch(r"authors/alcorpus-[a-z0-9-]+/works/alcorpus-[a-z0-9-]+/"
                                    + f"alcorpus-v040-{lang}/{lang}-tei[.]xml", w["path"])
                or not re.fullmatch(r"[a-f0-9]{64}", w["sha256"])):
            raise ValueError("invalid ALCorpus reader entry: " + w["id"])
        if w["path"].split("/")[3] != w["id"].rsplit(".", 1)[0]:
            raise ValueError("ALCorpus work ID and source path disagree: " + w["id"])
        cells = [w["id"], lang, max(1, round(w["bytes"] / 1000)), w["author"], w["title"],
                 w["edition"], w["path"] + "|" + w["sha256"] + "|" + REVISION,
                 w["licence"], w["credit"], "plain", "", "", w["group"],
                 w["description"], w["source_url"]]
        cells = [re.sub(r"[\s\x00-\x1f\x7f-\x9f]+", " ", str(c)).strip() for c in cells]
        if "'''" in "\t".join(cells):
            raise ValueError("unsafe Dart index row")
        yield cells


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--check":
        print("Verified reader editions:", verify_reader(Path(sys.argv[2]).read_bytes()))
        sys.exit(0)
    if len(sys.argv) != 2:
        sys.exit("usage: alcorpus_index.py <verified audit.json> > tool/alcorpus_works.json")
    print(json.dumps(registry_from_audit(Path(sys.argv[1]).read_bytes()), ensure_ascii=False, indent=2))
