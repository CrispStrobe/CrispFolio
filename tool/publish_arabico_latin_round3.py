"""Publish reviewed historical editions to the existing CrispFolio corpus, append-only."""
import argparse, concurrent.futures, hashlib, json, os, re, time
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.parse import quote
from extract_text import extract
REPO="cstr/crispfolio-sources"
DATE="2026-12-30"
PLAN="https://github.com/CrispStrobe/CrispFolio/blob/main/PLAN.md"
REGISTRY=Path(__file__).with_name("arabico_latin_round3.json")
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
def rights(d):
    p=d["provider"]
    if p in ("ia","ia-cc0","ia-etalab"):
        m=json.loads(get("https://archive.org/metadata/"+d["item"]))["metadata"]
        expected={"ia":"publicdomain/mark/1.0","ia-cc0":"publicdomain/zero/1.0","ia-etalab":"etalab.gouv.fr/licence-ouverte-open-licence"}[p]
        if expected not in str(m.get("licenseurl",""))+str(m.get("rights","")): raise ValueError("IA declared rights evidence missing")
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
            if d["provider"]=="wiki":
                rev=json.loads(raw)["query"]["pages"][0]["revisions"][0]
                if str(rev["revid"])!=d["id"].rsplit("-",1)[1]: raise ValueError("wiki revision mismatch")
                raw=rev["slots"]["main"]["content"].encode("utf-8")
            elif d["provider"]=="wiki-rendered":
                rendered=json.loads(raw)["parse"]
                if str(rendered["revid"])!=d["id"].rsplit("-",1)[1]: raise ValueError("wiki rendered revision mismatch")
                raw=extract("wiki-rendered",rendered["text"])
            elif d["provider"]=="adfontes":
                raw=extract("adfontes",raw)
        if len(raw)!=d["bytes"]: raise ValueError("unexpected source length")
        if d.get("sha256") and sha(raw)!=d["sha256"]: raise ValueError("audited SHA-256 mismatch")
        if d.get("git_blob_sha"):
            blob=hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest()
            if blob!=d["git_blob_sha"]: raise ValueError("audited Git blob SHA mismatch")
            decoded=raw.decode("utf-8-sig")
            if not decoded.startswith("######OpenITI#") or "#META#Header#End#" not in decoded: raise ValueError("missing OpenITI header")
        if d.get("md5") and hashlib.md5(raw).hexdigest()!=d["md5"]: raise ValueError("IA reported MD5 mismatch")
        if d["format"]=="pdf":
            if not raw.startswith(b"%PDF-") or b"%%EOF" not in raw[-4096:]: raise ValueError("not a complete PDF")
        else: raw.decode("utf-8-sig")
        print("Verified",d["id"],len(raw),sha(raw),flush=True)
        return d,raw,None
    except Exception as exc:
        print("Held",d["id"],str(exc)[:300],flush=True);return d,None,str(exc)[:400]
def main():
    global ACO_OK, OPENITI_OK, DATE
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--registry",type=Path,default=REGISTRY)
    ap.add_argument("--cached",type=Path)
    ap.add_argument("--inventory",type=Path)
    ap.add_argument("--publish",action="store_true")
    args=ap.parse_args()
    candidates=json.loads(args.registry.read_text())
    round4=args.registry.name=="arabico_latin_round4_openiti.json"
    if round4: DATE="2026-12-31"
    receipt_prefix="arabico-latin-round4-openiti-" if round4 else "arabico-latin-round3-"
    if round4 and any(d.get('provider')!='openiti' or not d.get('git_blob_sha') or not d.get('sha256') for d in candidates):
        raise ValueError('Round 4 OpenITI registry requires exact SHA-256 and Git blob SHA for each source')
    if args.publish:
        from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
        api=HfApi(token=os.environ["HF_TOKEN"])
        parent=api.repo_info(REPO,repo_type="dataset").sha
        files=set(api.list_repo_files(REPO,repo_type="dataset",revision=parent))
        def remote(path,revision=parent):
            return Path(hf_hub_download(REPO,path,repo_type="dataset",revision=revision,token=api.token)).read_bytes()
        try:
            docs=get("https://kitab-project.org/docs/openITI").decode("utf-8",errors="replace")
            from lxml import html
            doc=html.fromstring(docs)
            text=" ".join(doc.text_content().split())
            OPENITI_OK=("CC BY-NC-SA 4.0" in text and "https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode" in docs) or ("OpenITI releases are published under the" in text and "https://creativecommons.org/licenses/by-nc-sa/4.0/legalcode" in docs)
            print("OpenITI explicit licence verified:",OPENITI_OK,flush=True)
        except Exception as exc: print("OpenITI license recheck held",exc,flush=True)
        try:
            aco=get("https://aco.dlib.nyu.edu/about").decode("utf-8",errors="replace").lower()
            ACO_OK=bool(re.search(r"public[ -]domain",aco))
        except Exception as exc: print("ACO rights check held",exc,flush=True)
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
    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as ex:
        for d,raw,err in ex.map(lambda d:fetch(d,args.cached),pending):
            if err:
                held.append({"candidate":d["id"],"source":d["meta_url"],"reason":err});continue
            digest=sha(raw); aid=d["author"]; wslug=d["work"];wid=aid+"/"+wslug
            p=d["provider"];id=d.get("item",d["id"])
            prefix={"ia":"internet-archive","ia-cc0":"internet-archive","ia-etalab":"internet-archive","openiti":"openiti","aco":"arabic-collections-online","commons":"wikimedia-commons","frankfurt":"frankfurt-ub","wiki":"wikisource","wiki-rendered":"wikisource","adfontes":"ad-fontes"}[p]
            sid=prefix+"-"+id.lower().replace("_","-")
            source_id=f"{wid}/{sid}";lang=d["language"];fmt=d["format"]
            vslug=f"{lang}-"+("facsimile" if fmt=="pdf" else ("wikitext" if p=="wiki" else ("rendered-text" if p=="wiki-rendered" else ("source-text" if p=="adfontes" else ("openiti-markdown" if p=="openiti" else "raw-ocr")))))
            vid=f"{source_id}/{vslug}";dest=f"authors/{aid}/works/{wslug}/{sid}/{vslug}.{fmt}"
            if digest in existing_hash:
                skipped.append({"candidate":d["id"],"existing_id":existing_hash[digest]["id"],"reason":"identical SHA-256"});continue
            if vid in by["variants"] or dest in files or d["url"] in existing_download:
                held.append({"candidate":d["id"],"source":d["meta_url"],"reason":"existing ID/path/URL with different bytes; no overwrite"});continue
            if aid not in by["authors"] and aid!="ibn-daud":
                held.append({"candidate":d["id"],"reason":"unknown canonical author"});continue
            licence=CC if p.startswith("wiki") else ({"ia-cc0":"CC0-1.0","ia-etalab":"LicenseRef-Etalab-Open-Licence","openiti":"CC-BY-NC-SA-4.0"}.get(p,PD))
            tier="B" if p.startswith("wiki") or p in ("ia-cc0","openiti") else "A"
            if p=="ia": basis="Internet Archive item expressly marked Public Domain Mark 1.0 https://creativecommons.org/publicdomain/mark/1.0/. Historical edition; unmodified file. "
            elif p=="ia-cc0": basis="Internet Archive community item expressly labelled CC0 1.0; visual title pages confirm the 1852 historical edition, not a modern translation. Google digitization notice requests noncommercial use; preserve markings and hold out of store/commercial usage. "
            elif p=="ia-etalab": basis="IA rights from institutional contributor BIU Santé: Etalab Open Licence (version unspecified); historical 1593 Arabic printing. "
            elif p=="openiti": basis="OpenITI releases officially licensed CC BY-NC-SA 4.0 (https://kitab-project.org/docs/openITI); project policy removes copyrighted editorial input; exact release file retained, no commercial usage. "
            elif p=="aco": basis="Arabic Collections Online explicitly digitizes public-domain Arabic books: https://aco.dlib.nyu.edu/about. Historical edition; unmodified low-resolution PDF. "
            elif p=="commons": basis="Wikimedia Commons item-level Public Domain Mark 1.0. Historical print; unmodified facsimile. "
            elif p=="frankfurt": basis="Frankfurt University Library item-level Public Domain Mark 1.0. Unmodified manuscript facsimile. "
            elif p=="adfontes": basis="Ad Fontes item declares Latin text public domain (Baeumker 1916); only identified historical Latin text paragraphs and headings extracted. "
            else: basis="Wikisource contributors' text under CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/; medieval primary text, community transcription and markup; revision and history linked. "
            basis+=d["note"]
            if fmt=="pdf": quality="historical facsimile (PDF; no corrected transcription)"
            elif p=="openiti": quality="pinned OpenITI mARkdown community transcription; editorial/coverage and reading accuracy unverified"
            elif p=="wiki": quality="exact community wikitext revision; edition and completeness unverified"
            elif p=="wiki-rendered": quality="extracted historical community transcription; page status unverified"
            elif p=="adfontes": quality="extracted historical Latin source text; uncorrected OCR errors"
            else: quality="provider-generated raw OCR (unverified, frequent errors; search aid only)"
            author=add("authors",dict(id=aid,name="Abraham ibn Daud",works_path=f"authors/{aid}/works")) if aid=="ibn-daud" else by["authors"][aid]
            work=add("works",dict(id=wid,author=aid,work=wslug,title=d["title"],directory=f"authors/{aid}/works/{wslug}"))
            source=add("sources",dict(id=source_id,author=aid,work=wslug,source=sid,title=d["edition"],edition=d["edition"],publisher=prefix,year=d["year"],translator=d["translator"],translator_dates=d["translator_dates"],licence=licence,credit=d["credit"],url=d["meta_url"],download_url=d["url"],notes=d["note"],rights={"basis":basis,"checked":DATE},quality="historical print or manuscript with available variants" if p not in ("wiki","wiki-rendered","adfontes","openiti") else quality,source_kind="community_transcription" if p.startswith("wiki") or p=="openiti" else ("historical_e_text" if p=="adfontes" else "digital_facsimile"),contents=None))
            # Refuse to attach a variant to an existing conflicting source.
            if source["edition"]!=d["edition"] or source["url"]!=d["meta_url"]:
                held.append({"candidate":d["id"],"reason":"existing source collision"});continue
            v=add("variants",dict(id=vid,author=aid,work=wslug,source=sid,variant=vslug,path=dest,language=lang,format=fmt,licence=licence,credit=d["credit"],bytes=len(raw),sha256=digest,quality=quality,notes=d["note"],source_url=d["url"],rights_basis=basis,tier=tier,licence_tier=tier,store_eligible=False,commercial_training_candidate=False))
            if d.get("pages"): v["pages"]=d["pages"]
            if d.get("languages"): v["languages"]=d["languages"]
            if p=="openiti":
                v["source_revision"]="cfc4157a3cf2054c0888f133970a4eaa3e22e58c"
                v["attribution_url"]=d["meta_url"]
                v["source_sha256"]=digest
            if p.startswith("wiki"): v["attribution_url"]=d["history"]
            add("manifest",dict(id=vid,author=author,work=work,source=source,variant=v))
            if d["translator"]:
                for language in (d.get("languages",[lang]) if lang=="mul" else [lang]):
                    translator=({"he":"Solomon ben Labi","de":"Simson Weil"}.get(language,d["translator"]) if p=="ia-cc0" else d["translator"])
                    add("translations",dict(id=vid+("/"+language if lang=="mul" else ""),author=author["name"],work=work["title"],language=language,translator=translator,source=d["meta_url"],edition=d["edition"],licence=licence,variant_id=vid))
            new_files[dest]=raw;added.append(v);existing_hash[digest]=v;existing_download[d["url"]]=v
    receipt={"plan":PLAN,"date":DATE,"parent":parent,"added":added,"already_present":skipped,"held":held,"planned_candidates":len(candidates),"manifest_before":len(tables["manifest"]),"manifest_after":len(tables["manifest"])+len(new_rows["manifest"]),"rights_notes":"CC BY-SA and CC BY-NC-SA variants retain separate licenses and provenance; all staged variants are store-ineligible and not commercial-training candidates. OCR and mixed collections are not training-ready aligned text."}
    print(json.dumps({k:len(v) if isinstance(v,list) else v for k,v in receipt.items()},ensure_ascii=False),flush=True)
    if not args.publish: return
    if not added:
        print("No new files to publish",flush=True);return
    receipt_raw=(json.dumps(receipt,ensure_ascii=False,indent=2)+"\n").encode()
    receipt_path="audit/"+receipt_prefix+sha(receipt_raw)[:16]+".json"
    new_files[receipt_path]=receipt_raw
    for t,rows in new_rows.items():
        if rows:
            new_files[paths[t]]=original[t].rstrip(b"\n")+b"\n"+("\n".join(json.dumps(r,ensure_ascii=False) for r in rows)+"\n").encode()
    ops=[]
    for path,raw in new_files.items():
        if path in files:
            if remote(path)==raw: continue
            if path not in paths.values(): raise RuntimeError("refusing overwrite "+path)
        ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=raw))
    result=api.create_commit(repo_id=REPO,repo_type="dataset",revision="main",parent_commit=parent,operations=ops,commit_message=(f"ALP round 4: {len(added)} licensed Arabic OpenITI witnesses" if round4 else f"ALP round 3: {len(added)} historical and licensed Arabic, Latin, Hebrew and German witnesses"))
    print("Committed HF revision:",result.oid,"receipt:",receipt_path,flush=True)
    # Verify catalogs and receipt byte for byte; verify each uploaded large LFS payload by repo metadata SHA-256 (or byte readback for regular git objects).
    for path in [receipt_path,*[paths[t] for t,rs in new_rows.items() if rs]]:
        if sha(remote(path,result.oid))!=sha(new_files[path]): raise RuntimeError("read-back mismatch: "+path)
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
