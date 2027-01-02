"""Acquire exact, rights-reviewed Arabico-Latin witnesses and publish atomically."""
import argparse
import hashlib
import json
import os
from pathlib import Path
from urllib.request import Request, urlopen

REPO = "cstr/crispfolio-sources"
DATE = "2026-12-30"
PLAN = "https://github.com/CrispStrobe/CrispFolio/blob/895772de7810a36ff10747ea2914b5fe640ce4af/PLAN.md"
# provider ID, author ID, work ID, work title, language, edition, year, translator, translator dates,
# format, bytes, SHA256, scope/rights rationale
ROWS = [
("58186","ibn-sina","compendium-on-the-soul","A Compendium on the Soul","en","Edward Abbott Van Dyck, A Compendium on the Soul (1906)","1906","Edward Abbott Van Dyck","died 1938","txt",129744,"ac827bec7d5794c47175581778d7d6ec13be53a3ffe56a1f73d089d5eda0deda","Van Dyck died 1938 (Foreign Service Journal, Feb 1939, p. 54: https://afsa.org/sites/default/files/fsj-1939-02-february_0.pdf#page=54). Kept as a distinct work; equivalence to other soul treatises not asserted."),
("16831","ibn-tufayl","hayy-ibn-yaqzan","Ḥayy ibn Yaqẓān","en","Simon Ockley, The Improvement of Human Reason (1708)","1708","Simon Ockley","1678–1720","txt",283916,"33eb20f628e0a3bc655bbb3c5029512b5e708c1a1432ff5d3e9171f5b6fc1923","Ockley died 1720; historical English translation."),
("73584","moses-maimonides","guide-for-the-perplexed","Guide for the Perplexed","en","Michael Friedländer, The Guide for the Perplexed (1910)","1910","Michael Friedländer","1833–1910","txt",1618424,"6e5dac691ac172cebffcb0ba965583906936f96c57f1e21c43514f187eed3616","Friedländer died 1910; historical English translation."),
("b24856630","al-farabi","philosophical-treatises","Philosophical Treatises (collection)","de","Friedrich Dieterici, Philosophische Abhandlungen (1892)","1892","Friedrich Dieterici","1821–1903","pdf",12899245,"cea1b0e88f44bee3b9a39fc456dae8c9b572253ccded98d8766aaae899c0c986","288-page German collection facsimile; Wellcome record https://wellcomecollection.org/works/byqgenay. Not treated as a single aligned work."),
("bub_gb_mwwqRDD7VeQC","ibn-tufayl","hayy-ibn-yaqzan","Ḥayy ibn Yaqẓān","la","Edward Pococke, Philosophus autodidactus (1671)","1671","Edward Pococke the younger","1648–1727","pdf",12795914,"f738c20bb9ef08ced04098d18e1a5e97c957b084cb6fd4d134c820192afe6950","243-page Latin facsimile, sample checked; no claim that Arabic is present."),
("bub_gb_YG8YnOkPR8QC","averroes","philosophy-and-theology","Philosophy and Theology (collection)","ar","Marcus Joseph Müller, Philosophie und Theologie von Averroes (1859), Arabic text","1859",None,None,"pdf",6203127,"d7170b419b49347dd646999d4e895a9fb71b3b55d42ecae2a7845debda8ddddd","145-page Arabic facsimile; Arabic text confirmed on sampled page. No German text or work-level alignment asserted."),
("bub_gb_VagQAAAAYAAJ","ibn-gabirol","fons-vitae","Fons vitae","la","Clemens Baeumker, Avencebrolis Fons vitae (1892–95), digitized witness A","1892–1895","John of Spain and Dominicus Gundissalinus (medieval Latin translation)",None,"pdf",46563527,"6f48475da7570392e0fe7ebdd03545ab8f74340422b4f2eb10563abbca2c1882","422-page Latin print witness with editorial apparatus; completeness not established."),
("bub_gb_F68QAAAAYAAJ","ibn-gabirol","fons-vitae","Fons vitae","la","Clemens Baeumker, Avencebrolis Fons vitae (1892–95), digitized witness B","1892–1895",None,None,"pdf",19236554,"18336f3f300e37a5dfaa432ab2e18c612f9ace376ae5c00e0a9a3273db0cada7","177-page companion print witness, sampled index page; not an independent complete translation or text."),
]
HELD = [
{"source":"https://www.muslimphilosophy.com/farabi/","reason":"Bibliography; review each linked edition, translator, and reuse permission separately."},
{"source":"https://www.gutenberg.org/ebooks/65708","reason":"Averroes 1921 English translation, Jamil-Ur-Rehman; death date and non-US reuse not verified."},
{"source":"https://archive.org/details/abhandlungdermus00frbduoft","reason":"Farabi 1895 Arabic print witness: item-level digitization rights not established; poor OCR; other Arabic edition present."},
{"source":"https://archive.org/details/philosophischeab00frbduoft","reason":"Farabi Arabic print edition: item-level rights and transcription quality not established."},
{"source":"https://archive.org/details/dermusterstaatau00farauoft","reason":"Farabi German print edition: no explicit item-level rights established."},
{"source":"https://archive.org/details/diephilosophisc00kind","reason":"Kindi Nagy Latin edition: rights for scan unverified; ALCorpus witnesses already held."},
{"source":"https://dlib.nyu.edu/aco/","reason":"Ibn Sina Najat and Bouyges Arabic witnesses: official scans inaccessible during review; no file acquired."},
{"source":"Ibn Daud / Abraham ibn Daud: al-ʿAqīda al-rafīʿa / Ha-Emunah ha-Ramah","reason":"Arabic original lost; Hebrew/German historical witnesses still require scan and rights verification."},
{"source":"Modern translations and edited Arabic text (Abu Rida, Ivry, and others)","reason":"No redistribution permission established; metadata only."},
{"source":"https://doi.org/10.5281/zenodo.21065898","reason":"Existing 209 ALCorpus Arabic/Latin TEI files confirmed; do not reimport."},
{"source":PLAN,"reason":"Complete discovery register and remaining milestones; additional works and witnesses need edition-level reconciliation."},
]

def sha(b):
    return hashlib.sha256(b).hexdigest()

def fetch(url):
    with urlopen(Request(url,headers={"User-Agent":"CrispFolio scholarly corpus acquisition/1.0"}),timeout=120) as r:
        return r.read()

def encode_rows(rows):
    return ("\n".join(json.dumps(r,ensure_ascii=False) for r in rows)+"\n").encode()

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cached",type=Path)
    parser.add_argument("--inventory",type=Path)
    parser.add_argument("--publish",action="store_true")
    args=parser.parse_args()
    if args.publish:
        from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
        api=HfApi(token=os.environ["HF_TOKEN"])
        parent=api.repo_info(REPO,repo_type="dataset").sha
        files=set(api.list_repo_files(REPO,repo_type="dataset",revision=parent))
        def remote(path,revision=parent):
            return Path(hf_hub_download(REPO,path,repo_type="dataset",revision=revision,token=api.token)).read_bytes()
    else:
        if not args.inventory or not args.cached:
            parser.error("dry run requires --inventory and --cached")
        parent="local-audit"
        files=set()
        def remote(path):
            return (args.inventory/path).read_bytes()
    paths={t:f"catalog/{t}.jsonl" for t in ("authors","works","sources","variants","translations")}
    paths["manifest"]="manifest.jsonl"
    original={t:remote(p) for t,p in paths.items()}
    tables={t:[json.loads(line) for line in raw.splitlines() if line.strip()] for t,raw in original.items()}
    by={t:{r["id"]:r for r in rows if "id" in r} for t,rows in tables.items()}
    existing_hash={r.get("sha256"):r for r in tables["variants"] if r.get("sha256")}
    existing_download={r.get("source_url"):r for r in tables["variants"] if r.get("source_url")}
    new_files={}
    added=[]
    skipped=[]
    held=HELD.copy()
    new_rows={t:[] for t in tables}
    def add(t,row):
        if row["id"] in by[t]:
            return by[t][row["id"]]
        by[t][row["id"]]=row
        new_rows[t].append(row)
        return row

    for ident,aid,wslug,title,lang,edition,year,translator,dates,fmt,n,digest,note in ROWS:
        pg=fmt=="txt"
        sid=("project-gutenberg-"+ident if pg else "internet-archive-"+ident.lower())
        book_url=("https://www.gutenberg.org/ebooks/"+ident if pg else "https://archive.org/details/"+ident)
        filename=("pg"+ident+".txt" if pg else ident+".pdf")
        url=("https://www.gutenberg.org/cache/epub/"+ident+"/"+filename if pg else "https://archive.org/download/"+ident+"/"+filename)
        wid=f"{aid}/{wslug}"; source_id=f"{wid}/{sid}"; vslug=f"{lang}-{'pg'+ident if pg else 'facsimile'}"
        vid=f"{source_id}/{vslug}"; dest=f"authors/{aid}/works/{wslug}/{sid}/{vslug}.{fmt}"
        duplicate=existing_hash.get(digest)
        if duplicate:
            skipped.append({"candidate":ident,"existing_id":duplicate["id"],"reason":"identical SHA-256"})
            continue
        if vid in by["variants"] or dest in files or url in existing_download or source_id in by["sources"]:
            held.append({"source":book_url,"reason":"Existing variant, URL, source ID or path with unresolved byte identity; no overwrite."})
            continue
        if aid not in by["authors"]:
            held.append({"source":book_url,"reason":"Author ID needs canonical reconciliation."})
            continue
        try:
            if not pg and not args.cached:
                meta=json.loads(fetch("https://archive.org/metadata/"+ident))["metadata"]
                if "publicdomain/mark/1.0" not in str(meta.get("licenseurl","")) + str(meta.get("rights","")):
                    raise ValueError("Internet Archive item no longer supplies PDM 1.0")
            raw=(args.cached/filename).read_bytes() if args.cached else fetch(url)
            if len(raw)!=n or sha(raw)!=digest:
                raise ValueError("source changed from audited size/hash")
            if pg:
                txt=raw.decode("utf-8-sig")
                if "START OF THE PROJECT GUTENBERG EBOOK" not in txt or "END OF THE PROJECT GUTENBERG EBOOK" not in txt:
                    raise ValueError("Gutenberg boundaries missing")
                # Some older PG files carry the license after the end marker; preserve bytes.
                if "Project Gutenberg" not in txt:
                    raise ValueError("Gutenberg attribution missing")
            elif not raw.startswith(b"%PDF-") or b"%%EOF" not in raw[-4096:]:
                raise ValueError("invalid PDF")
        except Exception as exc:
            held.append({"source":book_url,"reason":str(exc)[:400]})
            print("HELD",ident,str(exc)[:200],flush=True)
            continue
        licence="LicenseRef-Public-Domain"
        basis=("Historical translation public domain in US and EU; original Project Gutenberg license and credit retained verbatim. " if pg else "Internet Archive item explicitly marked Public Domain Mark 1.0: https://creativecommons.org/publicdomain/mark/1.0/. Historical print edition; unmodified digitization. ") + note
        credit=("Project Gutenberg eBook #"+ident+"; complete original credit and license retained." if pg else "Internet Archive item "+ident+"; original scan including provider credit and editorial apparatus retained.")
        quality="plain text (Project Gutenberg; transcription errors possible)" if pg else "historical print facsimile (PDF, no corrected transcription)"
        author=by["authors"][aid]
        work=add("works",dict(id=wid,author=aid,work=wslug,title=title,directory=f"authors/{aid}/works/{wslug}"))
        source=add("sources",dict(id=source_id,author=aid,work=wslug,source=sid,title=edition,edition=edition,publisher="Project Gutenberg" if pg else "Internet Archive",year=year,translator=translator,translator_dates=dates,licence=licence,credit=credit,url=book_url,download_url=url,notes=note,rights={"basis":basis,"checked":DATE},quality=quality,source_kind="project_gutenberg" if pg else "digital_facsimile",contents=None))
        v=add("variants",dict(id=vid,author=aid,work=wslug,source=sid,variant=vslug,path=dest,language=lang,format=fmt,licence=licence,credit=credit,bytes=n,sha256=digest,quality=quality,notes=note,source_url=url,rights_basis=basis,tier="A"))
        add("manifest",dict(id=vid,author=author,work=work,source=source,variant=v))
        if translator:
            add("translations",dict(id=vid,author=author["name"],work=work["title"],language=lang,translator=translator,source=book_url,edition=edition,licence=licence,variant_id=vid))
        new_files[dest]=raw
        added.append(v)
        existing_hash[digest]=v
        print("Verified",vid,n,digest,flush=True)
    receipt={"plan":PLAN,"date":DATE,"parent":parent,"added":added,"already_present":skipped,"held":held,"planned_candidates":len(ROWS),"manifest_before":len(tables["manifest"]),"manifest_after":len(tables["manifest"])+len(new_rows["manifest"])}
    print(json.dumps({k:len(v) if isinstance(v,list) else v for k,v in receipt.items()},ensure_ascii=False),flush=True)
    if not args.publish:
        return
    root=Path(__file__).parent
    discovery=root/"arabico_latin_source_discovery.md"
    if discovery.is_file():
        new_files["audit/arabico-latin-source-discovery-20261230.md"]=discovery.read_bytes()
    receipt_raw=(json.dumps(receipt,ensure_ascii=False,indent=2)+"\n").encode()
    receipt_path="audit/arabico-latin-acquisition-"+sha(receipt_raw)[:16]+".json"
    new_files[receipt_path]=receipt_raw
    for t,rows in new_rows.items():
        if rows:
            # Preserve every existing JSONL line; add unique new records only.
            new_files[paths[t]]=original[t].rstrip(b"\n")+b"\n"+encode_rows(rows)
    ops=[]
    for path,raw in new_files.items():
        if path in files:
            if remote(path)==raw:
                continue
            if path not in paths.values():
                raise RuntimeError("refusing to overwrite "+path)
        ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=raw))
    if not ops:
        print("No changes needed",flush=True)
        return
    result=api.create_commit(repo_id=REPO,repo_type="dataset",revision="main",parent_commit=parent,operations=ops,commit_message="ALP: add verified Arabic, Latin, German and English philosophical witnesses")
    for path,raw in new_files.items():
        if sha(remote(path,result.oid))!=sha(raw):
            raise RuntimeError("Read-back mismatch: "+path)
    print("Verified HF revision:",result.oid,"receipt:",receipt_path,flush=True)

if __name__=="__main__":
    main()
