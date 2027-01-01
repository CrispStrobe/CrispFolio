"""Publish reviewed historical editions to the existing CrispFolio corpus, append-only."""
import argparse, concurrent.futures, hashlib, json, os, re, time
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.parse import quote

REPO="cstr/crispfolio-sources"
DATE="2027-01-01"
PLAN="https://github.com/CrispStrobe/CrispFolio/blob/main/PLAN.md"
REGISTRY=Path(__file__).with_name("arabico_latin_round10.json")
UA={"User-Agent":"CrispFolio scholarly corpus acquisition/1.0"}
PD="LicenseRef-Public-Domain"
CC="CC-BY-SA-4.0"
def sha(raw): return hashlib.sha256(raw).hexdigest()
def get(url):
    error=None
    for attempt in range(3):
        try:
            with urlopen(Request(url,headers=UA),timeout=180) as r: return r.read()
        except Exception as exc:
            error=exc
            if getattr(exc,"code",None) in (401,403,404,429): break
            if attempt<2: time.sleep(2**attempt)
    raise error
def extract_latin(raw, marker):
    from lxml import html
    doc=html.fromstring(raw);t=" ".join(doc.text_content().split())
    if "Source: "+marker not in t or "License: Public domain Latin text only" not in t: raise ValueError("edition/rights marker changed")
    nodes=doc.xpath('//article//p[@id and starts-with(@id,"la-s")]')
    if not nodes: raise ValueError("missing Latin nodes")
    return ("\n\n".join(" ".join(n.text_content().split()) for n in nodes if n.text_content().strip())+"\n").encode()
def extract_section(d,raw):
    if len(raw)!=d["parent_bytes"] or sha(raw)!=d["parent_sha256"] or hashlib.md5(raw).hexdigest()!=d["parent_md5"]: raise ValueError("source OCR parent checksum mismatch")
    start,end=d["section_lines"]
    return b"".join(raw.splitlines(keepends=True)[start-1:end])
def extract_pdf(d,raw):
    import io
    from pypdf import PdfReader, PdfWriter
    if len(raw)!=d["parent_bytes"] or sha(raw)!=d["parent_sha256"] or hashlib.md5(raw).hexdigest()!=d["parent_md5"]: raise ValueError("parent PDF checksum mismatch")
    start,end=d["section_pages"]
    reader=PdfReader(io.BytesIO(raw)); writer=PdfWriter()
    if not (1<=start<=end<=len(reader.pages)): raise ValueError("invalid pinned page range")
    for i in (range(end-1,start-2,-1) if d.get("reverse_pages") else range(start-1,end)):
        page=reader.pages[i]
        if d.get("rotate_pages"): page.rotate(d["rotate_pages"])
        writer.add_page(page)
    buf=io.BytesIO(); writer.write(buf); return buf.getvalue()
def rights(d):
    p=d["provider"]
    if p in ("ia","ia-cc0","ia-etalab"):
        m=json.loads(get("https://archive.org/metadata/"+d["item"]))["metadata"]
        expected={"ia":"publicdomain/mark/1.0","ia-cc0":"publicdomain/zero/1.0","ia-etalab":"etalab.gouv.fr/licence-ouverte-open-licence"}[p]
        if m.get("access-restricted-item") in (True,"true"): raise ValueError("restricted item")
        if expected not in str(m.get("licenseurl",""))+str(m.get("rights","")): raise ValueError("IA declared rights evidence missing")
    elif p=="ucm":
        item=json.loads(get(d["rights_url"]))
        media=json.loads(get(d["media_url"]))
        if item.get("o:id")!=d["ucm_item_id"] or not any(x.get("@id")=="https://creativecommons.org/licenses/by/4.0/" for x in item.get("edm:rights",[])): raise ValueError("UCM item CC BY 4.0 rights changed")
        if not any(x.get("o:id")==d["ucm_media_id"] for x in item.get("o:media",[])): raise ValueError("UCM media link changed")
        if media.get("o:id")!=d["ucm_media_id"] or media.get("o:original_url")!=d["url"] or media.get("o:media_type")!="application/pdf" or media.get("o:sha256")!=d["sha256"] or media.get("o:size")!=d["bytes"]: raise ValueError("UCM parent PDF changed")
    elif p=="murcia":
        page=get(d["meta_url"]).decode("utf-8",errors="replace")
        if "CC BY 4.0" not in page or "08921cc6-e225-483d-a631-5e2863a39090" not in page or "libres de derechos" not in page: raise ValueError("Floridablanca rights or item marker changed")
    elif p=="ia-historical":
        # Explicit reviewed historical item: do not infer a provider license.
        m=json.loads(get("https://archive.org/metadata/"+d["item"]))["metadata"]
        if m.get("access-restricted-item") in (True,"true"): raise ValueError("restricted item")
        if str(m.get("date"))!=d["historical_date"] or m.get("creator")!=d["historical_creator"] or m.get("title")!=d["historical_title"]: raise ValueError("historical record changed")
        if m.get("licenseurl") or m.get("rights"): raise ValueError("historical item has changed rights metadata; review")
        if not d.get("rights_evidence"): raise ValueError("missing reviewed historical rights evidence")
    elif p=="freidok-historical":
        from xml.etree import ElementTree as ET
        tree=ET.fromstring(get(d["rights_url"]))
        ns={"dc":"http://purl.org/dc/elements/1.1/"}
        vals=lambda name:[x.text for x in tree.findall(".//dc:"+name,ns)]
        if d["item"]!="freidok-6612" or "free" not in vals("rights") or not any("1903" in (x or "") for x in vals("date")): raise ValueError("FreiDok rights or date metadata changed")
        if not d.get("rights_evidence"): raise ValueError("historical rights evidence missing")
    elif p=="openiti":
        if not OPENITI_OK or "cfc4157a3cf2054c0888f133970a4eaa3e22e58c" not in d["url"]: raise ValueError("OpenITI corpus license or pinned revision unverified")
    elif p=="aco":
        page=get(d["meta_url"]).decode("utf-8",errors="replace")
        if d["id"] not in page: raise ValueError("ACO book record missing")
        # ACO specifically describes its digitized collection as public-domain Arabic books.
        if not ACO_OK: raise ValueError("ACO public domain collection statement not confirmed")
    elif p=="commons":
        page=get(d["meta_url"]).decode("utf-8",errors="replace").lower()
        if "publicdomain/mark/1.0" not in page and "public domain mark" not in page: raise ValueError("Commons item PDM missing")
    elif p=="frankfurt":
        # Bibliographic record independently inspected 2026-12-30; exact item PDM
        # and permanent identifier verified. The item's HTML may present a JS check.
        # Do not bypass it; pinned PDF bytes and audited provider record suffice for this item.
        if d["id"]!="frankfurt-1857788" or d.get("sha256")!="bf49d1c5484ab75a3e861a7540fa1119646658bb43f27f40f9b0c07d1ae87b6c": raise ValueError("unreviewed Frankfurt item")
    elif p not in ("wiki","wiki-rendered","adfontes","openiti"): raise ValueError("unknown provider")
ACO_OK=False
OPENITI_OK=False
def fetch(d,cache):
    try:
        if cache:
            path=cache/(d["id"]+"."+d["format"])
            if not path.exists(): return d,None,"local download still pending"
            raw=path.read_bytes()
        else:
            rights(d)
            raw=get(d["url"])
            if d.get("section_pages"): raw=extract_pdf(d,raw)
            elif d.get("section_lines"): raw=extract_section(d,raw)
            elif d["provider"]=="adfontes": raw=extract_latin(raw,d["source_marker"])
        if len(raw)!=d["bytes"]: raise ValueError("unexpected source length")
        if d.get("sha256") and sha(raw)!=d["sha256"]: raise ValueError("audited SHA-256 mismatch")
        if d.get("md5") and hashlib.md5(raw).hexdigest()!=d["md5"]: raise ValueError("IA reported MD5 mismatch")
        if d["format"]=="pdf":
            if not raw.startswith(b"%PDF-") or b"%%EOF" not in raw[-4096:]: raise ValueError("not a complete PDF")
        else: raw.decode("utf-8-sig")
        print("Verified",d["id"],len(raw),sha(raw),flush=True)
        return d,raw,None
    except Exception as exc:
        print("Held",d["id"],str(exc)[:300],flush=True);return d,None,str(exc)[:400]
def main():
    global ACO_OK, OPENITI_OK
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--registry",type=Path,default=REGISTRY)
    ap.add_argument("--cached",type=Path)
    ap.add_argument("--inventory",type=Path)
    ap.add_argument("--publish",action="store_true")
    args=ap.parse_args()
    candidates=json.loads(args.registry.read_text())
    if args.publish:
        if any(d["provider"]=="openiti" for d in candidates):
            try:
                from lxml import html
                raw=get("https://kitab-project.org/docs/openITI")
                policy=" ".join(html.fromstring(raw).text_content().split())
                OPENITI_OK=(b"https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode" in raw and "are still in copyright must have their copyrighted content removed" in policy)
            except Exception as exc: print("OpenITI rights check failed:",str(exc)[:200],flush=True)
            print("OpenITI rights policy verified:",OPENITI_OK,flush=True)
        from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
        api=HfApi(token=os.environ["HF_TOKEN"])
        parent=api.repo_info(REPO,repo_type="dataset").sha
        files=set(api.list_repo_files(REPO,repo_type="dataset",revision=parent))
        def remote(path,revision=parent):
            return Path(hf_hub_download(REPO,path,repo_type="dataset",revision=revision,token=api.token)).read_bytes()
    else:
        if not args.inventory or not args.cached: ap.error("dry run requires --inventory and --cached")
        parent="local-audit"
        files=set()
        def remote(path): return (args.inventory/path).read_bytes()
    paths={t:f"catalog/{t}.jsonl" for t in ("authors","works","sources","variants","translations")}
    paths["manifest"]="manifest.jsonl"
    original={t:remote(p) for t,p in paths.items()}
    tables={t:[json.loads(line) for line in raw.splitlines() if line.strip()] for t,raw in original.items()}
    by={t:{r["id"]:r for r in rows if "id" in r} for t,rows in tables.items()}
    existing_hash={r.get("sha256"):r for r in tables["variants"] if r.get("sha256")}
    existing_download={r.get("source_url"):r for r in tables["variants"] if r.get("source_url")}
    new_rows={t:[] for t in tables}; new_files={};added=[];held=[];skipped=[]
    def add(t,row):
        if row["id"] in by[t]: return by[t][row["id"]]
        by[t][row["id"]]=row;new_rows[t].append(row);return row
    pending=[]
    for d in candidates:
        if d.get("sha256") in existing_hash:
            skipped.append({"candidate":d["id"],"existing_id":existing_hash[d["sha256"]]["id"],"reason":"identical SHA-256 before download"})
        else: pending.append(d)
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
        for d,raw,err in ex.map(lambda d:fetch(d,args.cached),pending):
            if err:
                held.append({"candidate":d["id"],"source":d["meta_url"],"reason":err});continue
            digest=sha(raw); aid=d["author"]; wslug=d["work"];wid=aid+"/"+wslug
            p=d["provider"];id=d.get("item",d["id"])
            prefix={"ucm":"patrimonio-ucm","murcia":"biblioteca-floridablanca","ia":"internet-archive","ia-historical":"internet-archive","freidok-historical":"freidok-ub","ia-cc0":"internet-archive","ia-etalab":"internet-archive","openiti":"openiti","aco":"arabic-collections-online","commons":"wikimedia-commons","frankfurt":"frankfurt-ub","wiki":"wikisource","wiki-rendered":"wikisource","adfontes":"ad-fontes"}[p]
            sid=prefix+"-"+id.lower().replace("_","-")
            source_id=f"{wid}/{sid}";lang=d["language"];fmt=d["format"]
            vslug=f"{lang}-"+("facsimile" if fmt=="pdf" else ("wikitext" if p=="wiki" else ("rendered-text" if p=="wiki-rendered" else ("source-text" if p=="adfontes" else ("openiti-markdown" if p=="openiti" else "raw-ocr")))))
            if d.get("section_pages"): vslug=f"{lang}-facsimile-excerpt"
            elif d.get("section_lines"): vslug=f"{lang}-ocr-excerpt"
            vid=f"{source_id}/{vslug}";dest=f"authors/{aid}/works/{wslug}/{sid}/{vslug}.{fmt}"
            if digest in existing_hash:
                skipped.append({"candidate":d["id"],"existing_id":existing_hash[digest]["id"],"reason":"identical SHA-256"});continue
            if vid in by["variants"] or dest in files or d["url"] in existing_download:
                held.append({"candidate":d["id"],"source":d["meta_url"],"reason":"existing ID/path/URL with different bytes; no overwrite"});continue
            if aid not in by["authors"] and not d.get("author_name"):
                held.append({"candidate":d["id"],"reason":"unknown canonical author"});continue
            licence=CC if p.startswith("wiki") else ({"ucm":"CC-BY-4.0","murcia":"CC-BY-4.0","ia-cc0":"CC0-1.0","ia-etalab":"LicenseRef-Etalab-Open-Licence","openiti":"CC-BY-NC-SA-4.0"}.get(p,PD))
            tier="B" if p.startswith("wiki") or p in ("ia-cc0","openiti","ia-historical","freidok-historical","adfontes","ucm") or d.get("section_lines") or d.get("section_pages") else "A"
            if p=="ucm": basis="UCM item-level CC BY 4.0 per edm:rights; provider attribution retained, complete parent PDF with SHA-256 pinned. " 
            elif p=="murcia": basis="Biblioteca Digital Floridablanca collection expressly CC BY 4.0 https://creativecommons.org/licenses/by/4.0/; historic 1900 translation and prologue; preserve provider credit. "
            elif p=="ia": basis="Internet Archive item expressly marked Public Domain Mark 1.0 https://creativecommons.org/publicdomain/mark/1.0/. Historical edition; "+("page-bounded facsimile excerpt; parent SHA-256 and exact 1-based inclusive pages pinned. " if d.get("section_pages") else ("excerpt of provider OCR; parent SHA-256 and exact lines pinned. " if d.get("section_lines") else "unmodified file. "))+"Preserve provider notices, including any Google noncommercial digitization request; no commercial/store use. "
            elif p in ("ia-historical","freidok-historical"): basis="Historical original edition and independently reviewed contributor lifetimes, not an item-level Public Domain Mark. Provider=" + p + ". Rights evidence: " + d["rights_evidence"] + ". Not eligible for store or commercial training until separately reviewed. "
            elif p=="ia-cc0": basis="Internet Archive community item expressly labelled CC0 1.0; visual title pages confirm the 1852 historical edition, not a modern translation. Google digitization notice requests noncommercial use; preserve markings and hold out of store/commercial usage. "
            elif p=="ia-etalab": basis="IA rights from institutional contributor BIU Santé: Etalab Open Licence (version unspecified); historical 1593 Arabic printing. "
            elif p=="openiti": basis="OpenITI releases officially licensed CC BY-NC-SA 4.0 (https://kitab-project.org/docs/openITI); project policy removes copyrighted editorial input; exact release file retained, no commercial usage. "
            elif p=="aco": basis="Arabic Collections Online explicitly digitizes public-domain Arabic books: https://aco.dlib.nyu.edu/about. Historical edition; unmodified low-resolution PDF. "
            elif p=="commons": basis="Wikimedia Commons item-level Public Domain Mark 1.0. Historical print; unmodified facsimile. "
            elif p=="frankfurt": basis="Frankfurt University Library item-level Public Domain Mark 1.0. Unmodified manuscript facsimile. "
            elif p=="adfontes": basis="Ad Fontes item expressly declares public-domain Latin text only; exact historic edition marker checked; only identified historical Latin paragraphs extracted; no modern site commentary or headings. "
            else: basis="Wikisource contributors' text under CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/; medieval primary text, community transcription and markup; revision and history linked. "
            basis+=d["note"]
            if d.get("section_pages"): quality="historical page-bounded facsimile (exact parent and page range; no corrected transcription)"
            elif fmt=="pdf": quality="historical facsimile (PDF; no corrected transcription)"
            elif p=="openiti": quality=("pinned OpenITI raw AOCP OCR (uncorrected; search aid; completeness and accuracy unverified)" if d.get("raw_ocr") else "pinned OpenITI cleaned community transcription; completeness and reading accuracy unverified")
            elif p=="wiki": quality="exact community wikitext revision; edition and completeness unverified"
            elif p=="wiki-rendered": quality="extracted historical community transcription; page status unverified"
            elif p=="adfontes": quality="extracted historical Latin source text; uncorrected OCR errors (search aid only)"
            elif d.get("section_lines"): quality="exact selected excerpt from provider-generated raw OCR (unverified; search aid only)"
            else: quality="provider-generated raw OCR (unverified, frequent errors; search aid only)"
            author=by["authors"].get(aid) or add("authors",dict(id=aid,name=d["author_name"],works_path=f"authors/{aid}/works"))
            work=add("works",dict(id=wid,author=aid,work=wslug,title=d["title"],directory=f"authors/{aid}/works/{wslug}"))
            source=add("sources",dict(id=source_id,author=aid,work=wslug,source=sid,title=d["edition"],edition=d["edition"],publisher=prefix,year=d["year"],translator=d["translator"],translator_dates=d["translator_dates"],licence=licence,credit=d["credit"],url=d["meta_url"],download_url=d["url"],notes=d["note"],rights={"basis":basis,"checked":DATE},quality="historical print or manuscript with available variants" if p not in ("wiki","wiki-rendered","adfontes","openiti") else quality,source_kind="historical_scholarship" if d.get("content_role","").startswith("secondary") else ("community_transcription" if p.startswith("wiki") or p=="openiti" else ("historical_e_text" if p=="adfontes" or d.get("section_lines") else "digital_facsimile")),content_role=d.get("content_role","primary"),contents=None))
            # Refuse to attach a variant to an existing conflicting source.
            if source["edition"]!=d["edition"] or source["url"]!=d["meta_url"]:
                held.append({"candidate":d["id"],"reason":"existing source collision"});continue
            v=add("variants",dict(id=vid,author=aid,work=wslug,source=sid,variant=vslug,path=dest,language=lang,format=fmt,licence=licence,credit=d["credit"],bytes=len(raw),sha256=digest,quality=quality,notes=d["note"],source_url=d["url"],rights_basis=basis,tier=tier,licence_tier=tier,store_eligible=False,commercial_training_candidate=False))
            v["content_role"]=d.get("content_role","primary")
            if d.get("section_lines"):
                v["section_lines"]=d["section_lines"];v["parent_sha256"]=d["parent_sha256"];v["parent_bytes"]=d["parent_bytes"]
            if d.get("section_pages"):
                v["section_pages"]=d["section_pages"];v["parent_sha256"]=d["parent_sha256"];v["parent_bytes"]=d["parent_bytes"];v["parent_md5"]=d["parent_md5"];v["extraction_tool"]="pypdf==6.21.4";v["reverse_pages"]=bool(d.get("reverse_pages"));v["rotate_pages"]=d.get("rotate_pages",0)
            if d.get("pages"): v["pages"]=d["pages"]
            if d.get("languages"): v["languages"]=d["languages"]
            if p=="openiti":
                v["source_revision"]="cfc4157a3cf2054c0888f133970a4eaa3e22e58c"
                v["attribution_url"]=d["meta_url"]
                v["source_sha256"]=digest
                v["upstream_git_blob"]=d["git_blob"]
                v["upstream_metadata_url"]=d["metadata_url"]
            if p.startswith("wiki"): v["attribution_url"]=d["history"]
            if p=="adfontes": v["source_marker"]=d["source_marker"]
            add("manifest",dict(id=vid,author=author,work=work,source=source,variant=v))
            if d["translator"]:
                for language in d.get("translation_languages", ([lang] if lang!="mul" else [])):
                    translator=({"he":"Solomon ben Labi","de":"Simson Weil"}.get(language,d["translator"]) if p=="ia-cc0" else d["translator"])
                    add("translations",dict(id=vid+("/"+language if lang=="mul" else ""),author=author["name"],work=work["title"],language=language,translator=translator,source=d["meta_url"],edition=d["edition"],licence=licence,variant_id=vid))
            new_files[dest]=raw;added.append(v);existing_hash[digest]=v;existing_download[d["url"]]=v
    receipt={"plan":PLAN,"date":DATE,"parent":parent,"added":added,"already_present":skipped,"held":held,"planned_candidates":len(candidates),"manifest_before":len(tables["manifest"]),"manifest_after":len(tables["manifest"])+len(new_rows["manifest"]),"rights_notes":"Historical facsimiles retain provider credit and notices; non-PDM historical editions independently reviewed and conservatively tier B. All variants are store-ineligible and not commercial-training candidates. Secondary scholarship, raw OCR and composite volumes are not training-ready aligned text."}
    print(json.dumps({k:len(v) if isinstance(v,list) else v for k,v in receipt.items()},ensure_ascii=False),flush=True)
    if not args.publish:
        print(json.dumps({"held":held,"already_present":skipped},ensure_ascii=False,indent=2));return
    if not added:
        print("No new files to publish",flush=True);return
    from huggingface_hub.errors import HfHubHTTPError
    payload_files={dest:raw for dest,raw in new_files.items()}
    result=None; receipt_path=""; commit_files={}
    for attempt in range(8):
        if attempt>0:
            parent=api.repo_info(REPO,repo_type="dataset").sha
            files=set(api.list_repo_files(REPO,repo_type="dataset",revision=parent))
            original={t:remote(p,parent) for t,p in paths.items()}
            tables={t:[json.loads(line) for line in raw.splitlines() if line.strip()] for t,raw in original.items()}
            cur_ids={t:{r["id"] for r in rows if "id" in r} for t,rows in tables.items()}
            cur_hashes={r.get("sha256"):r for r in tables["variants"] if r.get("sha256")}
            cur_variants={r["id"]:r for r in tables["variants"]}
            cur_urls={r.get("source_url"):r for r in tables["variants"] if r.get("source_url")}
            filtered_added=[]
            for v in added:
                if v["sha256"] in cur_hashes:
                    skipped.append({"candidate":v["id"],"existing_id":cur_hashes[v["sha256"]]["id"],"reason":"identical SHA-256 after concurrent parent refresh"})
                elif v["id"] in cur_variants or v["path"] in files or v["source_url"] in cur_urls:
                    held.append({"candidate":v["id"],"reason":"ID/path/URL collision after concurrent parent refresh; no overwrite"})
                else: filtered_added.append(v)
            if not filtered_added:
                print("All witnesses already present on updated main",flush=True);return
            keep_vids={v["id"] for v in filtered_added}
            added=filtered_added
            new_rows["variants"]=[r for r in new_rows["variants"] if r["id"] in keep_vids]
            new_rows["manifest"]=[r for r in new_rows["manifest"] if r["id"] in keep_vids]
            new_rows["translations"]=[r for r in new_rows["translations"] if r["variant_id"] in keep_vids and r["id"] not in cur_ids["translations"]]
            for t in ("authors","works","sources"):
                new_rows[t]=[r for r in new_rows[t] if r["id"] not in cur_ids[t]]
            payload_files={v["path"]:payload_files[v["path"]] for v in added}
        receipt={"plan":PLAN,"date":DATE,"parent":parent,"added":added,"already_present":skipped,"held":held,"planned_candidates":len(candidates),"manifest_before":len(tables["manifest"]),"manifest_after":len(tables["manifest"])+len(new_rows["manifest"]),"rights_notes":"Historical facsimiles retain provider credit and notices; non-PDM historical editions independently reviewed and conservatively tier B. All variants are store-ineligible and not commercial-training candidates. Secondary scholarship, raw OCR and composite volumes are not training-ready aligned text."}
        receipt_raw=(json.dumps(receipt,ensure_ascii=False,indent=2)+"\n").encode()
        receipt_path="audit/arabico-latin-round10-"+sha(receipt_raw)[:16]+".json"
        commit_files=dict(payload_files)
        commit_files[receipt_path]=receipt_raw
        for t,rows in new_rows.items():
            if rows:
                commit_files[paths[t]]=original[t].rstrip(b"\n")+b"\n"+("\n".join(json.dumps(r,ensure_ascii=False) for r in rows)+"\n").encode()
        ops=[]
        for path,raw in commit_files.items():
            if path in files:
                if remote(path,parent)==raw: continue
                if path not in paths.values(): raise RuntimeError("refusing overwrite "+path)
            ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=raw))
        try:
            result=api.create_commit(repo_id=REPO,repo_type="dataset",revision="main",parent_commit=parent,operations=ops,commit_message=f"ALP round 10: {len(added)} historical Latin witnesses")
            break
        except HfHubHTTPError as err:
            code=err.response.status_code if err.response is not None else None
            if code not in (409,412) or attempt==7: raise
            delay=min(45,5*(attempt+1))
            print(f"Commit conflict ({code}), refreshing parent and retrying in {delay}s (attempt {attempt+1}/8)",flush=True)
            time.sleep(delay)
    print("Committed HF revision:",result.oid,"receipt:",receipt_path,flush=True)
    # Verify catalogs and receipt byte for byte; verify each uploaded large LFS payload by repo metadata SHA-256 (or byte readback for regular git objects).
    for path in [receipt_path,*[paths[t] for t,rs in new_rows.items() if rs]]:
        if sha(remote(path,result.oid))!=sha(commit_files[path]): raise RuntimeError("read-back mismatch: "+path)
    infos={i.path:i for i in api.get_paths_info(REPO,[v["path"] for v in added],repo_type="dataset",revision=result.oid)}
    for v in added:
        info=infos.get(v["path"])
        if info is None or info.size!=v["bytes"]: raise RuntimeError("missing or wrong-size upload: "+v["path"])
        lfs=getattr(info,"lfs",None)
        if lfs:
            actual=lfs.sha256
        else:
            actual=sha(remote(v["path"],result.oid))
        if actual!=v["sha256"]: raise RuntimeError("read-back hash mismatch: "+v["path"])
    print("Verified HF revision:",result.oid,"receipt:",receipt_path,flush=True)
if __name__=="__main__": main()


