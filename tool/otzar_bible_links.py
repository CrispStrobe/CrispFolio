"""Audit exact commentary addresses against the WLC reader's actual verse inventory.

A source must declare explicit many-to-one Bible verse references, be licensed,
receipt-pinned and active. No title-only, positional or semantic guesses.
The audit stores counts and rejected verse addresses, not text.
"""
import argparse,json,re
from pathlib import Path
from otzar_acquire import sha,dump
from otzar_alignment import reference_paths
from otzar_index import rows,BATCHES
from sefaria_bible_works import BOOKS

ROOT=Path(__file__).resolve().parent
WLC="https://media.githubusercontent.com/media/Clear-Bible/macula-hebrew/main/WLC/tsv/macula-hebrew.tsv"

def projection(r):
    s=r.get("source_structure") or {};schema=s.get("index_schema") or {}
    names=s.get("section_names") or [];address=schema.get("addressTypes") or []
    base=s.get("base_text_titles") or [];codes={v:k for k,v in BOOKS.items()}
    if (r.get("provider") not in {"sefaria","sefaria-live"} or r.get("quality")!="transcription" or
        r.get("language") not in {"he","en"} or not r.get("reader_passages") or
        s.get("base_text_mapping")!="many_to_one" or len(base)!=1 or base[0] not in codes or
        len(names)!=3 or names[:2]!=["Chapter","Verse"] or names[2] not in {"Comment","Paragraph"} or
        schema.get("nodes") or schema.get("sectionNames")!=names or schema.get("depth")!=3 or
        len(address)!=3 or address[0] not in {"Perek","Integer"} or address[1] not in {"Pasuk","Integer"} or address[2]!="Integer"):
        return None
    return codes[base[0]]

def active(root=ROOT):
    visible={f[0]:f for tier in ("a","b") for f in rows("otzar-etext-"+tier,root)}
    for batch in BATCHES:
        path=root/(batch+"_revision.json")
        if not path.exists():continue
        pin=json.loads(path.read_bytes());reg=json.loads((root/(batch+"_editions.json")).read_bytes())
        for r in reg["works"]:
            rid="otzar-etext-"+r["tier"].lower()+"."+r["id"]
            index=visible.get(rid);book=projection(r)
            if book is None or index is None:continue
            if index[6]!="|".join((r["path"],pin["revision"],r["sha256"])):raise ValueError("reader pin drift")
            yield r,rid,index,book,batch,pin["revision"]

def base_refs(path):
    # Match importMacula's reference extraction and exclusion of invisible articles.
    out=set();prev=None
    with path.open(encoding="utf-8-sig") as f:
        h=f.readline().rstrip("\r\n").split("\t");ref=h.index("ref");text=h.index("text")
        for line in f:
            a=line.rstrip("\r\n").split("\t")
            if len(a)!=len(h) or not a[text]:continue
            v=re.sub(r"[ :]",".",a[ref].split("!")[0])
            if not re.fullmatch(r"[A-Z0-9]{3}\.[1-9][0-9]*\.[1-9][0-9]*",v):raise ValueError("unexpected WLC reference")
            if v!=prev:
                if v in out:raise ValueError("duplicate noncontiguous WLC reference")
                out.add(v);prev=v
    return out

def compare(r,book,raw,base):
    if sha(raw)!=r["sha256"]:raise ValueError("payload digest drift")
    d=json.loads(raw)
    if d.get("sectionNames")!=r["source_structure"]["section_names"]:raise ValueError("source schema drift")
    refs=set(reference_paths(d["text"]))
    if not refs or any(len(p)!=3 or not all(type(x) is int and x>0 for x in p) for p in refs):raise ValueError("unexpected commentary source addresses")
    verses={f"{book}.{p[0]}.{p[1]}" for p in refs}
    missing=sorted(verses-base)
    return dict(source_segments=len(refs),matched_segments=sum(f"{book}.{p[0]}.{p[1]}" in base for p in refs),
        matched_verses=len(verses&base),unmatched_verses=missing)

def audit(wlc,roots,root=ROOT):
    base=base_refs(wlc);result=[]
    for r,rid,index,book,batch,revision in active(root):
        candidates=[p/r["path"] for p in roots if (p/r["path"]).is_file()]
        if not candidates:continue
        a=compare(r,book,candidates[0].read_bytes(),base)
        result.append(dict(reader_id=rid,batch=batch,revision=revision,source_sha256=r["sha256"],book=book,
            source_url=index[14],version=index[5],language=index[1],**a))
    return dict(schema=1,base_url=WLC,base_sha256=sha(wlc.read_bytes()),base_verses=len(base),
        scope="Explicit source chapter/verse/comment addresses verified against WLC; structural, not semantic or word alignment.",editions=result)

def approved(root=ROOT):
    p=root/"otzar_bible_links.json"
    if not p.exists():return {}
    report=json.loads(p.read_bytes())
    if report["base_url"]!=WLC or not re.fullmatch(r"[a-f0-9]{64}",report["base_sha256"]) or report["base_verses"]<20000:
        raise ValueError("invalid WLC audit")
    proof={a["reader_id"]:a for a in report["editions"]}
    if len(proof)!=len(report["editions"]):raise ValueError("duplicate audit edition")
    result={}
    for r,rid,index,book,batch,rev in active(root):
        a=proof.get(rid)
        if a is None:continue
        expected=dict(batch=batch,revision=rev,source_sha256=r["sha256"],book=book,source_url=index[14],version=index[5],language=index[1])
        if any(a[k]!=v for k,v in expected.items()):raise ValueError("audit edition pin drift")
        if (a["source_segments"]!=r["reader_passages"] or not a["matched_verses"] or
            not 0<a["matched_segments"]<=a["source_segments"]):raise ValueError("empty evidence")
        if any(not re.fullmatch(fr"{book}\.[1-9][0-9]*\.[1-9][0-9]*",ref) for ref in a["unmatched_verses"]):raise ValueError("invalid abstention")
        result[rid]=((r["author"]+"/"+r["work"],index[5],index[1]),(book,index[14]," ".join(a["unmatched_verses"])))
    return result

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("wlc",type=Path);p.add_argument("output",type=Path);p.add_argument("roots",nargs="+",type=Path)
    a=p.parse_args();d=audit(a.wlc,a.roots);a.output.write_bytes(dump(d))
    print("Editions",len(d["editions"]),"mapped source segments",sum(x["matched_segments"] for x in d["editions"]),
          "unmapped verses",sum(len(x["unmatched_verses"]) for x in d["editions"]),"base verses",d["base_verses"])
