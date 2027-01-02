#!/usr/bin/env python3
"""Fetch Radak's Sefer HaShorashim (Berlin 1847, Sefaria Public Domain) through
the Sefaria API by following the dictionary's `next` chain.
"""
from __future__ import annotations
import argparse, gzip, json, re, time, urllib.parse, urllib.request
from html.parser import HTMLParser
from pathlib import Path

BASE = "https://www.sefaria.org/api/texts/"

class _Text(HTMLParser):
    def __init__(self): super().__init__(convert_charrefs=True); self.parts=[]
    def handle_starttag(self, tag, attrs):
        if tag in ("br","p"): self.parts.append("\n")
    def handle_data(self, data): self.parts.append(data)

def plain(html: str) -> str:
    p=_Text(); p.feed(html); text="".join(p.parts)
    lines=[re.sub(r"[ \t\r\f\v]+"," ",x).strip() for x in text.splitlines()]
    return "\n".join(x for x in lines if x)

def get(ref: str) -> dict:
    url=BASE+urllib.parse.quote(ref,safe=",")
    for attempt in range(8):
        try:
            req=urllib.request.Request(url,headers={"User-Agent":"curl/8.0","Accept":"*/*"})
            with urllib.request.urlopen(req,timeout=30) as r:
                return json.loads(r.read())
        except Exception as e:
            if attempt==7: raise
            time.sleep(2+attempt*2)

def fetch(out: Path, limit: int = 0) -> int:
    ref="Sefer_HaShorashim, אבב"; n=0; last=None
    with gzip.GzipFile(filename=str(out),mode="wb",compresslevel=9,mtime=0) as gz:
        while ref:
            d=get(ref); n+=1; last=ref
            refs=d.get("ref","")
            head=refs.split(", ",1)[1] if ", " in refs else refs
            html="\n".join(d.get("he") or [])
            text=plain(html)
            if head and text:
                row={"ref":refs,"headword":head,"text":text,"html":html}
                gz.write((json.dumps(row,ensure_ascii=False,separators=(",",":"))+"\n").encode())
            ref=d.get("next")
            if n%100==0: print("fetched",n,ref,flush=True)
            if limit and n>=limit: break
    print("total",n,"last",last,flush=True)
    return n

if __name__=="__main__":
    ap=argparse.ArgumentParser(); ap.add_argument("output",type=Path); ap.add_argument("--limit",type=int,default=0); a=ap.parse_args()
    print("entries",fetch(a.output,a.limit))
