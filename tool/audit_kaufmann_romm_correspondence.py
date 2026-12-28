#!/usr/bin/env python3
"""Compare Hebrew source references to Romm without fabricating canonical alignments.

Use independently verified text payloads, skip repeated and qualified source labels,
and rank only same-chapter lexical candidates. The output is review evidence, not
a semantic translation alignment, exact equivalence or gold evaluation set.
"""
import argparse
from collections import Counter
import difflib
import html
import json
from pathlib import Path
import re
import unicodedata
from kaufmann_mishnah import docx_paragraphs, digest, dump, SOURCE_SHA, HEADER, CHAPTER, label

def tokens(s):
    s=html.unescape(re.sub(r"<[^>]*>"," ",s))
    s="".join(c for c in unicodedata.normalize("NFD",s) if not unicodedata.combining(c))
    return re.findall(r"[א-ת]+",s.translate(str.maketrans("ךםןףץ","כמנפצ")))

def similarity(a,b):
    if not a or not b:return 0.0,0.0
    m=sum(x.size for x in difflib.SequenceMatcher(None,a,b,autojunk=False).get_matching_blocks())
    return round(2*m/(len(a)+len(b)),5),round(m/min(len(a),len(b)),5)

def load(row,root):
    raw=(root/row["path"]).read_bytes()
    if digest(raw)!=row["sha256"]:raise ValueError("payload digest drift")
    return json.loads(raw)

def audit(kw_rows,romm_rows,source,kroot,rroot):
    paras=docx_paragraphs(source)
    rr={r["work"]:r for r in romm_rows if r.get("base_reader_id","").startswith("sefaria.mishnah.")}
    total=Counter()
    details=[]
    for row in kw_rows:
        if row.get("kind")!="kaufmann-docx":continue
        k=load(row,kroot);r=load(rr[row["work"]],rroot)
        rt={}
        for i,ch in enumerate(r["text"],1):
            if not isinstance(ch,list) or any(not isinstance(s,str) for s in ch):
                raise ValueError("unexpected Romm text shape")
            for j,s in enumerate(ch,1):
                tt=tokens(s)
                if tt:rt[(i,j)]=tt
        per=Counter()
        for e in k["source_map"]:
            ref=tuple(int(x) for x in e["source_ref"].split("."))
            entry=dict(work=row["work"],source_ref=e["ref"],romm_edition=rr[row["work"]]["id"])
            if e["repeated"] or e["qualifier"]:
                status="abstain-source-reference-ambiguous"
            else:
                body=[]
                for p in paras[e["heading_paragraph"]+1:e["last_paragraph_exclusive"]]:
                    s=label(p)
                    if not s or CHAPTER.fullmatch(s) or HEADER.fullmatch(s) or re.fullmatch(r"[א-ת]{1,3}",s):continue
                    body.append(p)
                a=tokens(" ".join(body))
                candidates=[]
                for (i,j),b in rt.items():
                    if i==ref[0] and abs(j-ref[1])<=2:
                        score,coverage=similarity(a,b)
                        candidates.append((score,coverage,(i,j)))
                candidates.sort(reverse=True)
                if not candidates or len(a)<8:
                    status="abstain-short-or-missing"
                else:
                    best,coverage,pos=candidates[0];second=candidates[1][0] if len(candidates)>1 else 0
                    entry.update(best_romm_ref=f"{pos[0]}.{pos[1]}",score=best,shorter_coverage=coverage,
                                 margin=round(best-second,5),same_ref=pos==ref)
                    if best>=0.76 and coverage>=0.82 and best-second>=0.12:
                        status="lexical-same-ref-candidate" if pos==ref else "review-displaced-reference"
                    else:
                        status="review-weak-or-tied"
            entry["status"]=status;per[status]+=1;details.append(entry)
        total.update(per)
    return dict(scope="Same-language lexical evidence only; no reviewed semantic alignment or declared canonical equivalence",
                kaufmann_source_sha256=SOURCE_SHA,counts=dict(total),entries=details)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("registry",type=Path);p.add_argument("romm_registry",type=Path);p.add_argument("docx",type=Path)
    p.add_argument("kaufmann_payloads",type=Path);p.add_argument("romm_payloads",type=Path)
    p.add_argument("--output",type=Path,required=True);p.add_argument("--summary",type=Path)
    a=p.parse_args()
    result=audit(json.loads(a.registry.read_text())["works"],json.loads(a.romm_registry.read_text())["works"],
                 a.docx.read_bytes(),a.kaufmann_payloads,a.romm_payloads)
    a.output.write_bytes(dump(result))
    if a.summary:
        by_work={}
        for x in result["entries"]:
            c=by_work.setdefault(x["work"],Counter());c[x["status"]]+=1
        report={k:v for k,v in result.items() if k!="entries"}
        report["by_work"]={k:dict(v) for k,v in by_work.items()}
        report["examples_requiring_review"]=[x for x in result["entries"] if x["status"]=="review-displaced-reference"][:40]
        a.summary.write_bytes(dump(report))
    print(result["counts"])
if __name__=="__main__":main()
