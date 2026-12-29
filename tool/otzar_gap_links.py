"""Measure explicit many-to-one reference coverage against pinned base witnesses.

Never infer semantic alignment or expose candidates as verified passage links.
Only base_title explicitly declared by the official source index is accepted.
"""
import argparse,json,subprocess,re
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from otzar_acquire import sha,dump
from otzar_alignment import reference_paths

def compare(row,comment,base):
    if row["source_structure"]["base_text_mapping"]!="many_to_one":raise ValueError("unapproved mapping")
    if row["source_structure"]["base_text_titles"]!=[base["title"]]:raise ValueError("base title mismatch")
    if base.get("sectionNames")!=["Chapter","Halakhah"] or comment.get("sectionNames",[])[:2]!=base["sectionNames"]:
        raise ValueError("different source schemas")
    base_refs={p for p in reference_paths(base["text"]) if len(p)==2 and all(isinstance(x,int) for x in p)}
    refs=set(reference_paths(comment["text"]))
    if any(len(p)!=3 or not all(isinstance(x,int) for x in p) for p in refs):raise ValueError("unexpected commentary depth")
    linked={p for p in refs if p[:2] in base_refs}
    return dict(comment_segments=len(refs),mapped_candidates=len(linked),unmatched_comment_segments=len(refs-linked),
                matched_base_refs=len({p[:2] for p in linked}),base_refs=len(base_refs),
                review_status="unreviewed-explicit-address-candidates")

def audit(rows,payload,catalog,base_dir,revision):
    if not re.fullmatch(r"[a-f0-9]{40}",revision):raise ValueError("pin required")
    works={x["id"]:x for x in map(json.loads,(catalog/"works.jsonl").open())}
    base_by_title={}
    for v in map(json.loads,(catalog/"variants.jsonl").open()):
        if v["source"]!="sefaria-tosefta-lieberman" or v["language"]!="he":continue
        title=works[v["author"]+"/"+v["work"]]["title"]
        if title in base_by_title:raise ValueError("ambiguous base edition")
        base_by_title[title]=v
    base_dir.mkdir(parents=True,exist_ok=True)
    def get_base(item):
        title,v=item;p=base_dir/(v["sha256"]+".json")
        if not p.exists():
            u="https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/"+revision+"/"+v["path"]
            raw=subprocess.check_output(["curl","-fsSL","--retry","2","--max-time","120",u])
            if sha(raw)!=v["sha256"] or len(raw)!=v["bytes"]:raise ValueError("base digest mismatch")
            p.write_bytes(raw)
        raw=p.read_bytes()
        if sha(raw)!=v["sha256"] or len(raw)!=v["bytes"]:raise ValueError("base digest mismatch")
        return title,json.loads(raw)
    with ThreadPoolExecutor(max_workers=5) as pool: bases=dict(pool.map(get_base,base_by_title.items()))
    pairs=[]
    for r in rows:
        if not r["title"].startswith(("Brief Commentary on ","Tosefta Kifshutah on ")):continue
        st=r["source_structure"];titles=st["base_text_titles"]
        d=dict(commentary=r["id"],commentary_title=r["title"],commentary_sha256=r["sha256"],source_index_url=r["author_evidence"],base_titles=titles)
        try:
            if len(titles)!=1 or titles[0] not in bases:raise ValueError("no exact existing base")
            title=titles[0];v=base_by_title[title]
            d.update(base_variant=v["id"],base_path=v["path"],base_sha256=v["sha256"])
            raw=(payload/r["path"]).read_bytes()
            if sha(raw)!=r["sha256"]:raise ValueError("commentary digest mismatch")
            d.update(compare(r,json.loads(raw),bases[title]))
        except ValueError as exc:d.update(review_status="held",reason=str(exc))
        pairs.append(d)
    return dict(schema=1,base_revision=revision,scope="Only explicit many-to-one source addresses checked against pinned Lieberman edition; not semantic alignments or reviewed links.",pairs=pairs)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("registry","payload","catalog","base-dir","output"):p.add_argument("--"+k,type=Path,required=True)
    p.add_argument("--revision",required=True)
    a=p.parse_args()
    a.output.write_bytes(dump(audit(json.loads(a.registry.read_bytes())["works"],a.payload,a.catalog,a.base_dir,a.revision)))
