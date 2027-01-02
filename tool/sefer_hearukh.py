#!/usr/bin/env python3
"""Fetch Sefer HeArukh (Lublin 1883, Sefaria Public Domain) via Sefaria API."""
from __future__ import annotations
import argparse, gzip, json, re, time, urllib.parse, urllib.request
from html.parser import HTMLParser
from pathlib import Path

BASE="https://www.sefaria.org/api/texts/"
class _Text(HTMLParser):
    def __init__(self): super().__init__(convert_charrefs=True); self.parts=[]
    def handle_data(self,d): self.parts.append(d)
def plain(s: str) -> str:
    p=_Text(); p.feed(s); t="".join(p.parts).replace("\xa0"," ")
    return re.sub(r"[ \t\r\f\v]+"," ",t).strip()
def get(ref):
    u=BASE+urllib.parse.quote(ref,safe=",")
    for a in range(8):
        try:
            req=urllib.request.Request(u,headers={"User-Agent":"curl/8.0","Accept":"*/*"})
            with urllib.request.urlopen(req,timeout=30) as r: return json.loads(r.read())
        except Exception:
            if a==7: raise
            time.sleep(2+a*2)
def fetch(out: Path):
    ref="Sefer HeArukh, Letter Alef"; entries=[]; sections=0
    while ref:
        d=get(ref); sections+=1
        cur=None
        for line in d.get("he") or []:
            m=re.match(r"\s*<b><big>(.*?)</big></b>\s*(.*)$",line,re.S)
            if m:
                head=plain(m.group(1)); body=plain(m.group(2))
                if head:
                    cur={"id":f"s{sections}-{len(entries)+1}","ref":ref,"headword":head,"text":body,"html":line}
                    entries.append(cur); continue
            if cur and line.strip():
                extra=plain(line)
                if extra:
                    cur["text"]=(cur["text"]+"\n"+extra).strip(); cur["html"]+="\n"+line
        ref=d.get("next")
        if sections%5==0: print("sections",sections,"entries",len(entries),flush=True)
    with gzip.GzipFile(filename=str(out),mode="wb",compresslevel=9,mtime=0) as gz:
        for e in entries:
            if e["headword"] and e["text"]:
                gz.write((json.dumps(e,ensure_ascii=False,separators=(",",":"))+"\n").encode())
    print("sections",sections,"entries",len(entries),flush=True)
    return len(entries)
if __name__=="__main__":
    ap=argparse.ArgumentParser(); ap.add_argument("output",type=Path); a=ap.parse_args(); fetch(a.output)
