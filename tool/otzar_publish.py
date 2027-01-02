"""Publish reviewed OTZ editions atomically; verify exact HF readback."""
from __future__ import annotations
import argparse, json, os, re, time
from pathlib import Path
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from urllib.parse import urlsplit
from otzar_acquire import (sha, dump, get, verified_sefaria, dicta_payload, safe_pages,
                           bare, selected_dicta_pages, pair_info, canonical, edition_source_paths, DICTA_GRANT, DICTA_MANIFEST, LICENSES, index_structure)
from otzar_wikisource import (LICENSE as WIKI_LICENCE, EVIDENCE as WIKI_EVIDENCE, PBY_BASE, PBY_LICENSE,
    page_url, history_url, verify_rights, fetch_payload, fetch_pby, HOST, WIKI_HOSTS, minimum_words)
from otzar_sefaria_live import validate_live, fetch_live
ROOT=Path(__file__).resolve().parent
REG=ROOT/"otzar_editions.json"
TABLES=("authors","works","sources","variants")
REPO="cstr/crispfolio-sources"

def read_table(raw):
    out={}
    for line in raw.splitlines():
        if line.strip():
            r=json.loads(line)
            if r["id"] in out:raise ValueError("duplicate table ID")
            out[r["id"]]=r
    return out

def table_bytes(data):
    return "".join(json.dumps(data[k],ensure_ascii=False,separators=(",",":"))+"\n" for k in sorted(data)).encode()

def validate(r):
    for k in ("author","work","source_id","variant"):
        if not re.fullmatch(r"[a-z0-9][a-z0-9-]*",r[k]):raise ValueError("unsafe ID")
    extension="txt" if r["provider"]=="pby" else "json"
    if r["path"]!=f"authors/{r['author']}/works/{r['work']}/{r['source_id']}/{r['variant']}.{extension}":raise ValueError("unsafe path")
    if not re.fullmatch(r"[a-f0-9]{64}",r["sha256"]) or r["bytes"]<=0 or not r["credit"]:raise ValueError("missing pin or credit")
    if r["tier"]!=("B" if "-SA" in r["licence"] or "-NC" in r["licence"] else "A"):raise ValueError("tier mismatch")
    if r["provider"]=="dicta":
        if (r["licence"]!="CC-BY-SA-4.0" or r["quality"]!="ocr" or r["rights_evidence"]!=DICTA_GRANT or
            not r["edition_review"] or r["rights_manifest"]!=DICTA_MANIFEST or
            urlsplit(r["source_url"]).hostname!="files.dicta.org.il"):raise ValueError("ineligible Dicta edition")
    elif r["provider"]=="sefaria":
        if LICENSES.get(r["source_license"])!=r["licence"] or not canonical(r["source_url"]):raise ValueError("unapproved Sefaria licence")
    elif r["provider"]=="sefaria-live":
        validate_live(r)
    elif r["provider"]=="wikisource":
        if r["licence"]!=WIKI_LICENCE or r["rights_evidence"]!=WIKI_EVIDENCE or not r["pages"] or r["quality"]!="transcription":raise ValueError("ineligible Wikisource transcription")
        host=r.get("wiki_host",HOST)
        if WIKI_HOSTS.get(r["language"])!=host:raise ValueError("unapproved Wikisource host/language")
        if r["source_url"]!=page_url(r["index_title"],r["index_revision"],host):raise ValueError("unverified index pin")
        if len({p["key"] for p in r["pages"]})!=len(r["pages"]):raise ValueError("duplicate reference key")
        for p in r["pages"]:
            if (not isinstance(p["revision"],int) or p["revision"]<1 or p["url"]!=page_url(p["title"],p["revision"],host) or p["history"]!=history_url(p["title"],host) or not re.fullmatch(r"[a-f0-9]{64}",p["sha256"]) or p["words"]<minimum_words(p.get("selection")) or p["blocks"]<1):raise ValueError("unverified page pin")
        structure=r.get("source_structure",{})
        if structure.get("source_address_scheme")=="beeri-talmud-chapter-layout":
            from otzar_beeri import validate_row
            validate_row(r)
        if structure.get("source_address_scheme") in {"beeri-chapter-layout-group","zuckermandel-chapter-printed-halakhah"}:
            from otzar_tosefta import validate_row
            validate_row(r)
    elif r["provider"]=="beeri-odf":
        from otzar_beeri_odf import validate_row
        validate_row(r)
    elif r["provider"]=="opensiddur":
        from otzar_opensiddur import validate as validate_osp
        validate_osp(r)
    elif r["provider"]=="pby":
        if (r["licence"]!="LicenseRef-Public-Domain" or not r["source_url"].startswith(PBY_BASE+"/txt/") or r["rights_evidence"]!=PBY_LICENSE or not r["reader_registered"] or r["edition_year"]>1930 or not r["edition_review"]):raise ValueError("unverified PBY mirror")
    else:raise ValueError("unknown source")

def verify_bytes(r,raw):
    if len(raw)!=r["bytes"] or sha(raw)!=r["sha256"]:raise ValueError("pin mismatch "+r["path"])

def download(rows,output):
    pairs={}
    for host in {r.get("wiki_host",HOST) for r in rows if r["provider"]=="wikisource"}:verify_rights(host)
    grants=[r["source_structure"]["edition_grant"] for r in rows
            if (r.get("source_structure") or {}).get("edition_grant")]
    if grants:
        from otzar_tosefta import verify_beeri_grant
        if any(g!=grants[0] for g in grants):raise ValueError("conflicting file-level grants")
        verify_beeri_grant(grants[0])
    t_grants=[g for r in rows for g in (r.get("source_structure") or {}).get("file_grants",[])]
    if t_grants:
        from otzar_beeri import verify_grants
        verify_grants(t_grants)
    odf_meta=None
    if any(r["provider"]=="beeri-odf" for r in rows):
        from otzar_beeri_odf import METADATA
        odf_meta=json.loads(get(METADATA,"archive.org"))
    author_checks={}
    for r in rows:
        if r.get("author_evidence"):
            url=r["author_evidence"];expected=(r["source_author_topics"],r.get("source_structure"))
            if url in author_checks and author_checks[url]!=expected:raise ValueError("conflicting author evidence")
            author_checks[url]=expected
    def check_author(item):
        url,expected=item
        data=json.loads(get(url,"www.sefaria.org"))
        topics,structure=expected
        if "error" in data or (data.get("authors") or [])!=topics:raise ValueError("source author topics changed")
        if structure and any(structure.get(k)!=v for k,v in index_structure(data).items()):
            raise ValueError("source index structure changed")
    def fetch(r):
        validate(r)
        pages=None
        if r["provider"]=="sefaria":
            raw=get(r["source_url"],"storage.googleapis.com")
            v=json.loads(get(r["api"],"www.sefaria.org"))
            m=verified_sefaria(r,raw,v)
            if any(r[k]!=v for k,v in m.items()):raise ValueError("Sefaria metrics drift")
        elif r["provider"]=="sefaria-live":raw=fetch_live(r)
        elif r["provider"]=="wikisource":raw=fetch_payload(r)
        elif r["provider"]=="pby":raw=fetch_pby(r)
        elif r["provider"]=="beeri-odf":
            from otzar_beeri_odf import fetch as fetch_odf
            raw=fetch_odf(r,odf_meta)
        elif r["provider"]=="opensiddur":
            from otzar_opensiddur import fetch as fetch_osp
            raw=fetch_osp(r)
        else:
            archive=get(r["source_url"],"files.dicta.org.il")
            if len(archive)!=r["source_archive_bytes"] or sha(archive)!=r["source_archive_sha256"]:raise ValueError("Dicta archive changed")
            raw,p= dicta_payload(r,archive)
            if p!=r["pointing"]:raise ValueError("Dicta mark counts changed")
            pages=safe_pages(archive,r["provider_id"],r["pointed"])
        verify_bytes(r,raw)
        path=output/r["path"];path.parent.mkdir(parents=True,exist_ok=True);path.write_bytes(raw)
        return r,pages
    with ThreadPoolExecutor(max_workers=5) as executor:
        list(executor.map(check_author,author_checks.items()))
        for r,pages in executor.map(fetch,rows):
            if pages is not None:pairs.setdefault(r["provider_id"],{})[r["pointed"]]=pages
    for r in rows:
        if r["provider"]=="dicta":
            p=pairs[r["provider_id"]]
            selected=selected_dicta_pages(r,p[r["pointed"]])
            if r.get("dicta_page_selection"):
                common=set(p[False])&set(p[True])
                expected={n for n in common if bare(p[False][n])==bare(p[True][n])}
                if set(selected)!=expected:raise ValueError("reviewed partial pairing changed")
                other=[x for x in rows if x["provider"]=="dicta" and x["provider_id"]==r["provider_id"] and x["pointed"]!=r["pointed"]]
                if len(other)!=1 or not other[0].get("dicta_page_selection"):raise ValueError("both partial layers required")
                m=pair_info(selected_dicta_pages(r,p[r["pointed"]]),selected_dicta_pages(other[0],p[not r["pointed"]]))
            else:m=pair_info(p[False],p[True])
            if any(r[k]!=v for k,v in m.items()):raise ValueError("Dicta pairing changed")

def records(r):
    validate(r)
    if r.get("source_structure") and (type(r.get("reader_passages")) is not int or r["reader_passages"]<1):
        raise ValueError("reviewed reader passage count required")
    a,w,s,v=(r[k] for k in ("author","work","source_id","variant"))
    directory=f"authors/{a}/works/{w}"; ident=f"{a}/{w}/{s}/{v}"
    dicta=r["provider"]=="dicta"
    provider=r["provider"]
    publisher={"dicta":"Dicta","sefaria":"Sefaria","sefaria-live":"Sefaria","wikisource":("English Wikisource" if r["language"]=="en" else "Hebrew Wikisource"),"pby":"Project Ben-Yehuda","opensiddur":"Open Siddur Project","beeri-odf":"Internet Archive"}[provider]
    url="https://library.dicta.org.il/book/"+r["provider_id"] if dicta else r["source_url"]
    source_credit=(f"{r['author_name']}; {r['title']}; {r['version']}; Dicta – Israel Center for Text Analysis; CC BY-SA 4.0; {url}" if dicta else r["credit"])
    return {
        "authors":{"id":a,"name":r["author_name"],"works_path":f"authors/{a}/works"},
        "works":{"id":f"{a}/{w}","author":a,"work":w,"title":r["title"],"directory":directory},
        "sources":{"id":f"{a}/{w}/{s}","author":a,"work":w,"source":s,"title":r["title"],
            "original_title":r["heTitle"],"edition":r["version"],"publisher":publisher,
            "licence":r["licence"],"credit":source_credit,"url":url,"notes":r["scope"],
            "quality":r["quality"],"collection":"otzar-independent-"+provider,
            **({"quality_evidence":r["version_notes"]} if provider=="sefaria" and r["quality"]=="ocr" else {}),
            **({"source_author_topics":r["source_author_topics"],"author_evidence":r["author_evidence"],"discovery":r["discovery"]} if r.get("author_evidence") else {}),
            **({"source_structure":r["source_structure"]} if r.get("source_structure") else {}),
            "rights":{"pass":True,"evidence":r["rights_evidence"],"label":r["licence"],"tier":r["tier"],
                      "basis":r["edition_review"] if provider!="sefaria" else "exact export and live version licence"}},
        "variants":{"id":ident,"author":a,"work":w,"source":s,"variant":v,"language":r["language"],"format":"txt" if provider=="pby" else "json",
            "path":r["path"],"licence":r["licence"],"credit":r["credit"],"bytes":r["bytes"],"sha256":r["sha256"],
            "quality":r["quality"],"notes":r["scope"],"source_url":r["source_url"],"tier":r["tier"],
            **({"quality_evidence":r["version_notes"]} if provider=="sefaria" and r["quality"]=="ocr" else {}),
            "pointing":r["pointing"],"pointing_provenance":r["pointing_provenance"],
            "nonempty_segments":r["nonempty_segments"],"empty_segments":r["empty_segments"],
            **({"source_structure":r["source_structure"],"reader_passages":r["reader_passages"]} if r.get("source_structure") else {}),
            **({"source_pages":r["pages"],"rights_evidence":r["rights_evidence"]} if provider=="wikisource" else {}),
            **({"source_parts":r["parts"],"absent_parts":r.get("absent_parts",[]),"rights_evidence":r["rights_evidence"],"source_text_comparison":r["source_text_comparison"]} if provider=="sefaria-live" else {}),
            **({"reader_registered":r["reader_registered"]} if provider=="pby" else {}),
            **({"reader_title":r["reader_title"],"required_sections":r["required_sections"]} if r.get("required_sections") else {}),
            **({"source_archive_sha256":r["source_archive_sha256"],"source_archive_bytes":r["source_archive_bytes"],
                "source_pages":r["source_pages"],"pair_status":r["pair_status"]} if dicta else {}),
            **({"dicta_page_selection":r["dicta_page_selection"]} if r.get("dicta_page_selection") else {})}
    }

def merge(tables,manifest,rows):
    shas={v.get("sha256"):k for k,v in tables["variants"].items()}
    paths={v.get("path"):k for k,v in tables["variants"].items()}
    urls={url:k for k,v in tables["variants"].items() for url in edition_source_paths(v)}
    for r in rows:
        rec=records(r);k=rec["variants"]["id"]
        for found in (shas.get(r["sha256"]),paths.get(r["path"]),*(urls.get(url) for url in edition_source_paths(r))):
            if found and found!=k:raise ValueError("existing or concurrent exact source "+found)
        for t,item in rec.items():
            previous=tables[t].get(item["id"])
            if previous is not None and t in ("sources","variants") and previous!=item:raise ValueError("catalog collision "+item["id"])
            tables[t].setdefault(item["id"],item)
        nested=dict(id=k,author=tables["authors"][rec["authors"]["id"]],work=tables["works"][rec["works"]["id"]],
                    source=tables["sources"][rec["sources"]["id"]],variant={x:v for x,v in rec["variants"].items() if x not in ("author","work","source")})
        if k in manifest and nested!=manifest[k]:raise ValueError("manifest collision "+k)
        manifest[k]=nested;shas[r["sha256"]]=k;paths[r["path"]]=k
        for url in edition_source_paths(r):urls[url]=k

def apply_quality_corrections(tables,manifest,corrections):
    """Update only catalogue quality labels, never earlier immutable bytes/pins.

    Each correction must name the exact existing variant digest and a prior
    explicit source OCR note. Re-running is idempotent.
    """
    for c in corrections:
        k=c["id"];v=tables["variants"][k];sid=v["id"].rsplit("/",1)[0];source=tables["sources"][sid]
        if (v["sha256"]!=c["sha256"] or v.get("source_url")!=c["source_url"] or
            not re.search(r"\bOCR\b",c["evidence"],re.I) or c["quality"]!="ocr" or
            v.get("quality") not in {"transcription","ocr"} or source.get("quality") not in {"transcription","ocr"}):
            raise ValueError("quality correction identity mismatch "+k)
        if sum(x["id"].rsplit("/",1)[0]==sid for x in tables["variants"].values())!=1:raise ValueError("shared source needs separate review")
        for record in (v,source,manifest[k]["source"],manifest[k]["variant"]):
            if record.get("quality_evidence") not in (None,c["evidence"]):raise ValueError("conflicting quality evidence")
            record["quality"]="ocr";record["quality_evidence"]=c["evidence"]

def prepare_catalog(rows,remote,registry=REG):
    tables={t:read_table(remote(f"catalog/{t}.jsonl")) for t in TABLES}
    manifest=read_table(remote("manifest.jsonl"))
    merge(tables,manifest,rows)
    metadata=json.loads(registry.read_bytes())
    apply_quality_corrections(tables,manifest,metadata.get("quality_corrections",[]))
    if metadata.get("rights_holds"):
        # The exact holds are embedded in the immutable acquisition audit.
        from otzar_bundle import apply_rights_holds
        approved={r["reader_id"]:r for r in json.loads((ROOT/"judaica_rights_holds.json").read_bytes())["items"]}
        if any(approved.get(h["reader_id"])!=h for h in metadata["rights_holds"]["items"]):
            raise ValueError("unapproved publication rights hold")
        apply_rights_holds(tables,manifest,metadata["rights_holds"])
    if metadata.get("upstream_rights_holds"):
        from otzar_upstream_holds_publish import apply
        apply(tables,manifest,metadata["upstream_rights_holds"])
    return tables,manifest

def prepare(rows,output,remote,commit_dir,registry=REG):
    tables,manifest=prepare_catalog(rows,remote,registry)
    out={f"catalog/{t}.jsonl":table_bytes(tables[t]) for t in TABLES}
    out["manifest.jsonl"]=table_bytes(manifest)
    audit=registry.read_bytes();out["audit/otzar_independent_"+sha(audit)+".json"]=audit
    for r in rows:
        raw=(output/r["path"]).read_bytes();verify_bytes(r,raw);out[r["path"]]=raw
    for path,raw in out.items():
        p=commit_dir/path;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
    return out

def publish(rows,output,commit_dir,registry=REG,*,prepare_files=prepare):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    api=HfApi(token=os.environ["HF_TOKEN"])
    for i in range(3):
        parent=api.repo_info(REPO,repo_type="dataset").sha
        def remote(path,revision=parent):
            return Path(hf_hub_download(REPO,path,repo_type="dataset",revision=revision,token=os.environ["HF_TOKEN"])).read_bytes()
        files=set(api.list_repo_files(REPO,repo_type="dataset",revision=parent))
        out=prepare_files(rows,output,remote,commit_dir,registry)
        ops=[]
        for path,raw in out.items():
            if path in files:
                if remote(path)==raw:continue
                if path not in {"manifest.jsonl",*(f"catalog/{t}.jsonl" for t in TABLES)}:raise ValueError("immutable conflict "+path)
            ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=raw))
        try:
            rev=api.create_commit(repo_id=REPO,repo_type="dataset",parent_commit=parent,operations=ops,commit_message="Edition-reviewed independent Hebrew Judaica and Dicta OCR").oid if ops else parent
            break
        except HfHubHTTPError as e:
            if i==2 or e.response.status_code not in (409,412):raise
            time.sleep(2**i)
    for path,raw in out.items():
        if remote(path,rev)!=raw:raise ValueError("readback mismatch "+path)
    receipt={"revision":rev,"registry_sha256":sha(registry.read_bytes()),"verified_files":len(out)}
    (output/"receipt.json").write_bytes(dump(receipt));print(json.dumps(receipt),flush=True)

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);p.add_argument("--commit-dir",type=Path,required=True)
    p.add_argument("--cached",action="store_true");p.add_argument("--publish",action="store_true");p.add_argument("--remote-dir",type=Path)
    p.add_argument("--registry",type=Path,default=REG)
    a=p.parse_args();rows=json.loads(a.registry.read_text())["works"]
    if not a.cached:download(rows,a.output)
    if a.publish:publish(rows,a.output,a.commit_dir,a.registry)
    elif a.remote_dir:prepare(rows,a.output,lambda p:(a.remote_dir/p).read_bytes(),a.commit_dir,a.registry)
