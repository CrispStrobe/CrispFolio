#!/usr/bin/env python3
"""Verify the frozen, directly acquired Thaqalayn Arabic-only batch and publish it."""
import argparse
import csv
import io
import json
from pathlib import Path
import re
from zipfile import ZipFile

from mirror_arabic_vocalized import edition, get, publish, sha, stats

URL = ("https://raw.githubusercontent.com/CrispStrobe/CrispFolio/"
       "a193c28a19584b1846be04f6c5f6077b1e7e5d45/ar-voc-thaqalayn.zip")
DIGEST = "8a05b3b2b538664ea0a18122b215a243ed4d2d9c87ac77120416720454d08ce5"
AUDIT = "d779affa11c524e6715645ca10e0426ca1b83978c88edaca3b96ee870e3f9fa9"
TERMS = "https://thaqalayn.com/terms"
# This immutable release predates counting Persian kaf and yeh in Arabic words.
# Recompute the published counts using its original tokenization.
ARCHIVE_WORD = re.compile(r"[\u0621-\u063a\u0641-\u064a\u0671][\u0621-\u063a\u0641-\u0652\u0671]*")
EXPECTED = {
    "al-sharif-al-radi/nahj-al-balagha/thaqalayn/ar-vocalized": (32, 2259),
    "al-saduq/sifat-al-shia/thaqalayn/ar-vocalized": (26, 71),
    "al-kulayni/al-kafi/thaqalayn/ar-vol-8-vocalized": (8, 597),
}


def verify(raw):
    if sha(raw) != DIGEST:
        raise ValueError("archive digest mismatch")
    with ZipFile(io.BytesIO(raw)) as archive:
        audit = archive.read("audit.json")
        if sha(audit) != AUDIT:
            raise ValueError("audit digest mismatch")
        records = json.loads(audit)["records"]
        payloads = {}
        ids = set()
        for record in records:
            a, w, s, v = (record[k] for k in ("authors", "works", "sources", "variants"))
            book, count = EXPECTED[v["id"]]
            if v["id"] in ids:
                raise ValueError("duplicate variant")
            ids.add(v["id"])
            if (v["licence"] != "CC-BY-4.0" or s["licence"] != v["licence"]
                    or v["rights_evidence"] != TERMS or v["vocalization_origin"] != "source-supplied"
                    or s["url"] != f"https://thaqalayn.com/book/{book}"
                    or "Stichting Thaqalayn" not in v["credit"]):
                raise ValueError("invalid rights/source record")
            data = archive.read(v["path"])
            rows = list(csv.reader(io.StringIO(data.decode("utf-8"), newline=""), strict=True))
            if len(rows) != count or any(len(row) != 2 or not re.fullmatch(
                    rf"https://thaqalayn\.com/hadith/{book}/[0-9]+/[0-9]+/[0-9]+", row[0])
                    for row in rows):
                raise ValueError("invalid source reference or passage count")
            rebuilt, canonical = edition(dict(author_id=a["id"], author=a["name"],
                    work_id=w["work"], title=w["title"]), "thaqalayn", v["variant"],
                    rows, s["url"], v["credit"], v["licence"], v["notes"])
            canonical["variants"]["coverage"] = stats(rows, word_pattern=ARCHIVE_WORD)
            if rebuilt != data or any(v.get(k) != val for k, val in canonical["variants"].items()):
                raise ValueError("payload metadata mismatch")
            if any(record[k] != canonical[k] for k in ("authors", "works", "sources")):
                raise ValueError("catalog metadata mismatch")
            payloads[v["path"]] = data
            print(v["id"], len(rows), v["coverage"], flush=True)
        if ids != set(EXPECTED) or sorted(archive.namelist()) != sorted(["audit.json", *payloads]):
            raise ValueError("unexpected archive members")
    return payloads, records, audit


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    payloads, records, audit = verify(args.archive.read_bytes() if args.archive else get(URL))
    if args.publish:
        publish(payloads, records, audit)


if __name__ == "__main__":
    main()
