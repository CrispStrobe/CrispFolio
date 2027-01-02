"""Measure textual overlap of two separately labelled Siftei Kohen OCR releases.

Provide --dicta with the output directory from tc_dicta_ocr.py. To verify the
reviewed output after downloading Sefaria's exact pinned Warsaw 1883 witness:
python tool/tc_dicta_collation.py --dicta /tmp/tc-dicta
"""
import argparse
import json
from pathlib import Path
import re
import unicodedata

from otzar_acquire import dump, get, segments, sha
from otzar_publish import verify_bytes
from tc_dicta_ocr import REGISTRY

REPORT = Path(__file__).with_name("tc_dicta_collation.json")
SEFARIA = "https://storage.googleapis.com/sefaria-export/json/Tanakh/Acharonim%20on%20Tanakh/Siftei%20Kohen%20on%20Torah/Hebrew/Warsaw%2C%201883.json"
SEFARIA_SHA = "40c9628d12bf016f4514bb90bf8769462c46514ee9db358708861193369bd325"

def letters(node):
    plain = re.sub(r"<[^>]*>", " ", " ".join(segments(node)))
    return bytes(ord(c)-0x05d0 for c in unicodedata.normalize("NFD",plain) if "\u05d0"<=c<="\u05ea")


def shingles(text, initial):
    # Partition by the first Hebrew letter. Each window is compared exactly,
    # and disjoint partitions need no large whole-volume sets in memory.
    target = bytes([initial])
    window_set = set()
    offset = text.find(target)
    while 0 <= offset <= len(text)-48:
        window_set.add(text[offset:offset+48])
        offset = text.find(target,offset+1)
    return window_set

def audit(root, original):
    s=json.loads(original)
    if (sha(original)!=SEFARIA_SHA or s["title"]!="Siftei Kohen on Torah" or
        s["license"]!="Public Domain" or s["versionTitle"]!="Warsaw, 1883"):
        raise ValueError("Sefaria source witness drift")
    result=[]
    for r in json.loads(REGISTRY.read_bytes())["works"]:
        if r["pointed"] or not r["provider_id"].startswith("sifteikohen"):
            continue
        part=r["title"].rsplit(" ",1)[1]
        data=(root/r["path"]).read_bytes()
        verify_bytes(r,data)
        a=letters(json.loads(data)["text"])
        b=letters(s["text"][part])
        na=nb=common=0
        for initial in range(27):
            x=shingles(a,initial)
            y=shingles(b,initial)
            na+=len(x)
            nb+=len(y)
            common+=len(x&y)
            del x,y
        result.append(dict(book=r["provider_id"],dicta_letters=len(a),sefaria_letters=len(b),
                           common_48grams=common,dicta_distinct=na,sefaria_distinct=nb))
    if len(result)!=5:
        raise ValueError("expected five Siftei volumes")
    return dump(dict(comparison="Distinct 48-Hebrew-letter shingles after stripping markup and non-Hebrew-letter code points. High overlap is consistent with related witnesses and does not prove exact edition identity.",
                     sefaria_source=SEFARIA,sefaria_source_sha256=SEFARIA_SHA,rows=result))

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--dicta",type=Path,required=True)
    p.add_argument("--sefaria",type=Path,help="Local pinned Sefaria export")
    p.add_argument("--prepare",action="store_true")
    args=p.parse_args()
    source=args.sefaria.read_bytes() if args.sefaria else get(SEFARIA,"storage.googleapis.com")
    report=audit(args.dicta,source)
    if args.prepare:
        REPORT.write_bytes(report)
    elif REPORT.read_bytes()!=report:
        raise ValueError("collation changed")
    print("Siftei Kohen overlap verified for all five volumes")
