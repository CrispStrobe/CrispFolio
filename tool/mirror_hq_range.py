#!/usr/bin/env python3
"""Mirror a small pinned HQ supplement via bounded ZIP member ranges.

Only metadata and reviewed member bytes are fetched. Full archive SHA pins
remain in the registry for the full-download importer; this path checks
archive length, ZIP CRC, member SHA/length, HTML rights and metadata.
"""
import argparse
import csv
import json
from pathlib import Path
import re
import struct
import tempfile
import urllib.request
from urllib.parse import urlparse
import zipfile

import mirror_hq_etext as hq


class Redirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        p=urlparse(newurl)
        if p.scheme != "https" or p.hostname not in hq.HOSTS or p.username or p.password:
            raise ValueError("unexpected source redirect")
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def range_bytes(pin, start, end):
    size=pin["bytes"]
    if not 0 <= start <= end < size or end-start+1 > 8*1024*1024:
        raise ValueError("invalid bounded ZIP range")
    p=urlparse(pin["url"])
    if p.scheme != "https" or p.hostname not in hq.HOSTS or p.username or p.password:
        raise ValueError("unexpected archive URL")
    request=urllib.request.Request(pin["url"],headers={"Range":f"bytes={start}-{end}"})
    with urllib.request.build_opener(Redirect()).open(request,timeout=90) as r:
        expected=f"bytes {start}-{end}/{size}"
        if r.status != 206 or r.headers.get("Content-Range") != expected:
            raise ValueError("archive server did not honor exact range")
        n=end-start+1
        data=r.read(n+1)
        if len(data)!=n:
            raise ValueError("short or oversized range")
        return data


def zip_members(pin, names, fetch=range_bytes):
    size=pin["bytes"]
    start=max(0,size-65557)
    tail=fetch(pin,start,size-1)
    i=tail.rfind(b"PK\x05\x06")
    if i<0 or len(tail)-i<22:
        raise ValueError("ZIP end record missing")
    _,disk,cd_disk,n_disk,n,cd_size,cd_offset,comment=struct.unpack_from("<4s4H2LH",tail,i)
    if disk or cd_disk or n_disk!=n or n==65535 or i+22+comment!=len(tail) or cd_offset+cd_size!=start+i:
        raise ValueError("unsupported multipart/ZIP64 or corrupt archives")
    with tempfile.TemporaryFile() as f:
        f.truncate(size);f.seek(cd_offset);f.write(fetch(pin,cd_offset,size-1))
        f.seek(0)
        with zipfile.ZipFile(f) as z:
            infos=sorted(z.infolist(),key=lambda m:m.header_offset)
            if len(infos)!=n or len({m.filename for m in infos})!=n:
                raise ValueError("ZIP member collision")
            wanted={}
            for j,m in enumerate(infos):
                if m.filename not in names:
                    continue
                end=infos[j+1].header_offset-1 if j+1<len(infos) else cd_offset-1
                wanted[m.filename]=(m.header_offset,end)
        if set(wanted)!=set(names):
            raise ValueError("missing reviewed ZIP members")
        for a,b in wanted.values():
            f.seek(a);f.write(fetch(pin,a,b))
        f.seek(0)
        with zipfile.ZipFile(f) as z:
            return {name:z.read(name) for name in names}


def payloads(registry,cache):
    if registry.get("tei"):
        raise ValueError("range supplement supports publisher ZIPs only")
    metadata=hq.fetch(registry["inputs"]["metadata"],cache)
    md={r["booknr"]:r for r in csv.DictReader(metadata.open(encoding="utf-8"),delimiter="\t")}
    ids=[r["booknr"] for r in registry["books"]]
    if len(set(ids))!=len(ids) or any(not re.fullmatch(r"[0-9]{8}",i) for i in ids):
        raise ValueError("invalid selected member IDs")
    txt=zip_members(registry["inputs"]["txt"],[f"corpus-txt/{i}.txt" for i in ids])
    html=zip_members(registry["inputs"]["html"],[f"corpus-html/{i}.html" for i in ids])
    for row in registry["books"]:
        i=row["booknr"]
        if md[i]!=row["metadata"] or md[i]["translation"] not in ("FALSE", "TRUE"):
            raise ValueError("book metadata changed")
        h=html[f"corpus-html/{i}.html"]; t=txt[f"corpus-txt/{i}.txt"]
        if hq.sha(h)!=row["html_sha256"] or hq.rights(h)!=row["rights_evidence"]:
            raise ValueError("rights evidence changed")
        hq.check_translation_title_page(h,row)
        hq.verify(t,row,i)
        if hq.pointing(t.decode("utf-8"))!=row["pointing"]:
            raise ValueError("pointing statistics changed")
        hq.records(row)
        yield row,t


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--registry",type=Path,required=True)
    p.add_argument("--cache",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--publish",action="store_true")
    args=p.parse_args();args.cache.mkdir(parents=True,exist_ok=True)
    r=json.loads(args.registry.read_text())
    for row,t in payloads(r,args.cache):
        dest=args.output/row["path"];dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(t)
        print("Verified",row["path"],len(t),flush=True)
    if args.publish:
        hq.publish(r,args.output,args.registry)


if __name__=="__main__":
    main()
