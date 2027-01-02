"""Independent Judaica acquisition. SeferFit is used for discovery only.

Use the official Sefaria export and Dicta download releases; never store the
SeferFit page or republish its catalogue. A registry is an edition review, not
an assertion of independently proofread text.
"""
from __future__ import annotations
import argparse, hashlib, html, io, json, re, subprocess, unicodedata, zipfile
from collections import Counter
from pathlib import Path
from urllib.parse import unquote, urlsplit, quote
from concurrent.futures import ThreadPoolExecutor

ROOT = Path(__file__).resolve().parent
LICENSES = {"Public Domain": "LicenseRef-Public-Domain", "PD": "LicenseRef-Public-Domain",
            "CC0": "CC0-1.0", "CC-BY": "CC-BY-3.0", "CC-BY-SA": "CC-BY-SA-3.0",
            "CC-BY-NC": "CC-BY-NC-4.0", "CC-BY-3.0": "CC-BY-3.0",
            "CC-BY-4.0": "CC-BY-4.0", "CC-BY-SA-3.0": "CC-BY-SA-3.0",
            "CC-BY-SA-4.0": "CC-BY-SA-4.0"}
LICENSE_MAP = "https://github.com/Sefaria/Sefaria-Project/blob/124cfe7f4e6993153ef2a16f745253d7abbff5c4/static/js/sefaria/sefaria.js#L1331-L1338"
DICTA_GRANT = "https://github.com/Dicta-Israel-Center-for-Text-Analysis/Dicta-Library-Download/blob/992e6b563afa15a504fba9c05a1c622dbc592dbe/README.md"
DICTA_MANIFEST = "https://github.com/Dicta-Israel-Center-for-Text-Analysis/Dicta-Library-Download/blob/992e6b563afa15a504fba9c05a1c622dbc592dbe/books.json"
# Individually selected, old printed editions from Dicta's manifest. Attribution
# of HaEmunah is uncertain, not a confirmed Ramban work.
DICTA_TARGETS = {
    "roshemunah": ("isaac-abarbanel", "Isaac Abravanel", "rosh-emunah", 1881),
    "mifalotelokim": ("isaac-abarbanel", "Isaac Abravanel", "mifalot-elohim", 1863),
    "adirbamarom": ("moses-hayyim-luzzatto", "Moses Hayyim Luzzatto", "adir-ba-marom", 1886),
    "haemunavehabitachon": ("pseudo-nahmanides", "Attributed to Nahmanides", "ha-emunah-veha-bitahon", 1842),
    "shaarhashamayim": ("gershon-ben-solomon", "Gershon ben Solomon", "shaar-ha-shamayim", 1877),
}

def sha(data): return hashlib.sha256(data).hexdigest()
def dump(data): return (json.dumps(data, ensure_ascii=False, indent=2)+"\n").encode()
def slug(s): return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")
def get(url, host, cap=50_000_000, user_agent=None):
    p=urlsplit(url)
    if p.scheme!="https" or p.hostname!=host or p.username or p.password:
        raise ValueError("unexpected URL")
    # Refuse redirects: exact source host, no fallback mirror.
    proc=subprocess.run(["curl","-fsS","--retry","2","--retry-delay","1","--retry-max-time","30","--max-time","120","--max-filesize",str(cap),
                         "--proto","=https",*(["--user-agent",user_agent] if user_agent else []),url],capture_output=True,check=True)
    if not proc.stdout or len(proc.stdout)>cap: raise ValueError("invalid download size")
    return proc.stdout

def canonical(url):
    p=urlsplit(url or "")
    if p.hostname in {"storage.googleapis.com","raw.githubusercontent.com"} and "/json/" in p.path:
        return unquote(p.path.split("/json/",1)[1])
    return None

def segments(obj):
    if isinstance(obj,str): yield obj
    elif isinstance(obj,list):
        for v in obj: yield from segments(v)
    elif isinstance(obj,dict):
        for v in obj.values(): yield from segments(v)
    else: raise ValueError("unexpected segment type")

def marks(text):
    words=pointed=meteg=cantillation=0
    for s in segments(text):
        s=html.unescape(re.sub(r"<[^>]*>","",s))
        for w in re.findall(r"[\u05d0-\u05ea\u0591-\u05bd\u05bf\u05c1\u05c2\u05c4\u05c5\u05c7]+",s):
            if not re.search(r"[\u05d0-\u05ea]",w): continue
            words+=1
            pointed+=bool(re.search(r"[\u05b0-\u05bb\u05c7]",w))
            meteg+=("\u05bd" in w)
            cantillation+=bool(re.search(r"[\u0591-\u05af]",w))
    return dict(hebrew_script_words=words,marked_vowel_words=pointed,meteg_words=meteg,cantillation_words=cantillation)

def source_paths(paths):
    out=set()
    for path in paths:
        if not path.exists(): continue
        for match in re.findall(r'https://[^"\s<>]+',path.read_text()):
            c=canonical(match.rstrip(".,;"))
            if c:out.add(c)
    return out

def edition_source_paths(row):
    """Deduplicate a pinned live witness against an explicitly compared export.

    A stale export is a discovery alias, never authority to redistribute its
    bytes. Require positive complete text comparison and an exact old digest.
    """
    out=set()
    source=canonical(row.get("source_url"))
    if source:out.add(source)
    comparison=row.get("source_text_comparison") or {}
    alias=canonical(comparison.get("stale_export_url"))
    if (alias and comparison.get("all_sections_equal") is True
            and re.fullmatch(r"[a-f0-9]{64}",comparison.get("stale_export_sha256") or "")):
        out.add(alias)
    return out

def registered_source_paths(paths):
    """Only accepted, hash-pinned registry rows reserve an edition path.

    A source URL in an audit, held/unacquired list, or rights citation is not
    evidence that an edition has been acquired. The exact payload path and
    digest are mandatory, even for an unpublished pending registry.
    """
    out=set()
    for path in paths:
        if not path.exists(): continue
        data=json.loads(path.read_text())
        if not isinstance(data,dict): continue
        for row in data.get("works",[]):
            if (isinstance(row,dict) and isinstance(row.get("path"),str)
                    and row["path"].startswith("authors/")
                    and re.fullmatch(r"[a-f0-9]{64}",row.get("sha256") or "")
                    and isinstance(row.get("bytes"),int) and row["bytes"]>0):
                out.update(edition_source_paths(row))
    return out

def catalog_coverage(page, books, local, remote, pending):
    links={unquote(urlsplit(html.unescape(u)).path[1:]).replace("_"," ")
           for u in re.findall(r'href="(https://www.sefaria.org/[^"]+)"',page)}
    titles={b["title"] for b in books}
    matched=links & titles
    groups=Counter()
    for title in matched:
        groups[next(b["categories"][0] for b in books if b["title"]==title)]+=1
    counts=Counter()
    for b in books:
        if b["title"] not in matched or b["versionTitle"]=="merged":continue
        p=canonical(b["json_url"])
        counts["matched_versions"]+=1
        counts["exact_remote" if p in remote else "pending_tc" if p in pending else "local_registered" if p in local else "unreconciled"]+=1
    return {"catalogue_articles":len(re.findall(r"<article\b",page)),
            "unique_sefaria_link_targets":len(links),"matched_sefaria_titles":len(matched),
            "unmatched_link_targets":len(links-matched),"category_counts":dict(sorted(groups.items())),
            "version_path_counts":dict(counts),
            "note":"Exact URL path matches, not proof of completeness or rights; catalogue metadata not mirrored."}

def index_structure(index):
    """Stable structural evidence, not a claim of reviewed commentary links."""
    def node(n):
        return {k:n[k] for k in ("key","depth","sectionNames","addressTypes") if k in n} | (
            {"nodes":[node(x) for x in n["nodes"]]} if "nodes" in n else {})
    return dict(base_text_titles=index.get("base_text_titles", []),
                base_text_mapping=index.get("base_text_mapping"),
                index_schema=node(index.get("schema") or {}))

def verified_sefaria(row, raw, versions):
    data=json.loads(raw)
    expected={"title":row["title"],"versionTitle":row["version"],"language":row["export_language"],"license":row["source_license"]}
    if any(data.get(k)!=v for k,v in expected.items()):raise ValueError("export metadata mismatch")
    v=[x for x in versions if x.get("versionTitle")==row["version"] and x.get("language")==row["export_language"]]
    if len(v)!=1 or v[0].get("unreleased") or v[0].get("license")!=row["source_license"] or (v[0].get("actualLanguage") or v[0]["language"])!=row["language"]:
        raise ValueError("live licence or language mismatch")
    if v[0].get("versionSource")!=row["version_source"] or v[0].get("versionNotes","")!=row["version_notes"]:
        raise ValueError("source version provenance changed")
    if LICENSES.get(row["source_license"])!=row["licence"]:raise ValueError("unapproved licence")
    if structure:=row.get("source_structure"):
        if (structure["section_names"]!=data.get("sectionNames") or structure["address_types"]!=data.get("addressTypes")
            or data.get("versionSource")!=row["version_source"]):
            raise ValueError("export reference schema or provenance changed")
    if not data.get("sectionNames") and not (isinstance(data.get("text"),dict) and isinstance(data.get("schema"),dict)):
        raise ValueError("no recognized reference structure")
    ss=list(segments(data["text"]))
    n=sum(bool(re.sub(r"<[^>]*>","",s).strip()) for s in ss)
    if not n:raise ValueError("empty edition")
    if row["title"]=="Ben Sira" and row["language"]=="he" and len(raw)<10_000:
        raise ValueError("tiny Hebrew fragment; separate identification required")
    for key,count in row.get("required_sections",{}).items():
        if sum(bool(re.sub(r"<[^>]*>","",s).strip()) for s in segments(data["text"][key]))!=count:
            raise ValueError("reviewed required section changed")
    metrics=dict(nonempty_segments=n,empty_segments=len(ss)-n,pointing=marks(data["text"]))
    return metrics

def safe_pages(raw, book, pointed):
    pages={}; total=0
    suffix="__nikud_meteg" if pointed else ""
    pat=re.compile(re.escape(book)+r"-(\d{3,5})"+suffix+r"\.txt$")
    with zipfile.ZipFile(io.BytesIO(raw)) as z:
        for i in z.infolist():
            m=pat.fullmatch(i.filename)
            if not m or i.flag_bits&1 or i.is_dir() or i.file_size>2_000_000:raise ValueError("unexpected archive member")
            page=int(m.group(1));total+=i.file_size
            if page in pages or page<1 or page>10000 or total>30_000_000:raise ValueError("archive limit or duplicate page")
            text=z.read(i).decode("utf-8-sig")
            if "\x00" in text:raise ValueError("NUL in source")
            pages[page]=text
    if not pages or not any(re.search(r"[\u05d0-\u05ea]",s) for s in pages.values()):raise ValueError("empty archive")
    return pages

def bare(s):return "".join(c for c in unicodedata.normalize("NFD",s) if "\u05d0"<=c<="\u05ea")
def pair_info(a,b):
    if set(a)!=set(b):raise ValueError("page identities differ")
    return {"source_pages":len(a),"first_source_page":min(a),"last_source_page":max(a),
            "missing_page_numbers":[n for n in range(1,max(a)+1) if n not in a],
            "equal_hebrew_letter_pages":sum(bare(a[n])==bare(b[n]) for n in a),
            "pair_status":"page matched; not verified equivalent by word or meaning"}

def selected_dicta_pages(row,pages):
    """Apply an explicit, reviewed partial-page inventory; never infer offsets."""
    selection=row.get("dicta_page_selection")
    if not selection:return pages
    full=selection["archive_page_ids"]; keep=selection["retained_page_ids"]
    if (full!=sorted(pages) or not keep or keep!=sorted(set(keep))
        or not set(keep)<=set(full) or selection["excluded_page_ids"]!=sorted(set(full)-set(keep))):
        raise ValueError("reviewed partial page inventory changed")
    return {n:pages[n] for n in keep}

def dicta_payload(row,raw):
    p=selected_dicta_pages(row,safe_pages(raw,row["provider_id"],row["pointed"]))
    # Preserve page numbers: blanks retain omitted source page numbers, and all
    # actual source page IDs are separately recorded, never claim complete print.
    data={"title":row["title"],"heTitle":row["heTitle"],"language":"he",
          "versionTitle":row["version"],"license":"CC-BY-SA-4.0","sectionNames":["Page"],
          "sourcePageNumbers":sorted(p),"text":[p.get(n,"") for n in range(1,max(p)+1)]}
    return dump(data),marks(data["text"])

def stage(inputs,output,repo,batch=None):
    stem="otzar_"+(batch+"_" if batch else "")
    dicta_targets=json.loads((repo/(stem+"dicta_targets.json")).read_text()) if batch else DICTA_TARGETS
    review=json.loads((repo/(stem+"review.json")).read_text()) if batch else {"authors":[],"hold":[]}
    authors={r["title"]:r for r in review["authors"]}
    exclusions={(r["title"],r["version"]):r["reason"] for r in review["hold"]}
    books=json.loads((inputs/"sefaria-books.json").read_text())["books"]
    remote=source_paths([inputs/"sources.jsonl",inputs/"variants.jsonl"])
    local=registered_source_paths(p for p in repo.glob("*editions.json") if p.name not in {stem+"editions.json","torahcloud_editions.json"})
    pending=registered_source_paths([inputs/"tc.json"])
    coverage=catalog_coverage((inputs/"otzar.html").read_text(),books,local,remote,pending)
    d=json.loads((inputs/"dicta.json").read_text())
    coverage["dicta_manifest"]={"records":len(d),"paired_urls":sum(bool(x.get("textFileURL") and x.get("nikudMetegFileURL")) for x in d),"category_counts":dict(Counter(x["categoryEnglish"] for x in d))}
    existing_shas={json.loads(l).get("sha256") for l in (inputs/"variants.jsonl").read_text().splitlines()}
    existing_paths=remote|local|pending
    candidates=json.loads((repo/(stem+"targets.json")).read_text()) if batch else json.loads((inputs/"targets.json").read_text())
    jobs=[]; held=[]
    for title,author,name,*versions in candidates:
        for version in versions:
            if not any(b["title"]==title and b["versionTitle"]==version for b in books):
                held.append({"title":title,"version":version,"status":"no exact export index match"})
        for book in books:
            if book["title"]!=title or book["versionTitle"] not in versions:continue
            if canonical(book["json_url"]) in existing_paths:
                held.append({"title":title,"version":book["versionTitle"],"status":"existing remote/local/pending exact export path"});continue
            jobs.append((title,author,name,book))
    def acquire(job):
        title,author,name,b=job
        try:
            api="https://www.sefaria.org/api/texts/versions/"+quote(title.replace(" ","_"),safe="")
            vv=json.loads(get(api,"www.sefaria.org"))
            matches=[v for v in vv if v.get("versionTitle")==b["versionTitle"] and v.get("language")==("he" if b["language"]=="Hebrew" else "en")]
            if len(matches)!=1:raise ValueError("missing or ambiguous exact version")
            v=matches[0]; lic=LICENSES.get(v.get("license"))
            if not lic:raise ValueError("uncleared licence "+str(v.get("license")))
            if v.get("unreleased"):raise ValueError("unreleased version")
            language=v.get("actualLanguage") or v["language"]
            if language not in {"he","en","arc","de","fr","la","ar","es","jrb"}:raise ValueError("unsupported language")
            raw=get(b["json_url"],"storage.googleapis.com");data=json.loads(raw)
            if sha(raw) in existing_shas:raise ValueError("existing exact HF bytes")
            wid=slug(title); sid="sefaria-otz-"+sha(b["json_url"].encode())[:12]
            row=dict(provider="sefaria",id=sid,title=title,heTitle=data.get("heTitle",""),author=author,author_name=name,work=wid,source_id=sid,
                     variant=language+"-json",language=language,export_language=v["language"],licence=lic,tier="B" if "-SA" in lic or "-NC" in lic else "A",
                     version=v["versionTitle"],source_url=b["json_url"],api=api,source_license=v["license"],version_source=v.get("versionSource"),
                     version_notes=v.get("versionNotes",""),categories=b["categories"],quality="transcription",pointing_provenance="source supplied; not independently reviewed",
                     credit=f"{name}; {title}; {v['versionTitle']}; Sefaria and edition contributors; {lic}; {v.get('versionSource')}; {b['json_url']}",
                     rights_evidence=LICENSE_MAP,scope="Edition as supplied; no independent proofreading or completeness claim.")
            row.update(verified_sefaria(row,raw,vv))
            if re.search(r"\bOCR\b",row["version_notes"],re.I):
                row["quality"]="ocr"
                row["pointing_provenance"]="source supplied OCR; not independent reference gold"
                row["scope"]="Source version notes identify OCR; edition-specific Sefaria licence, not the general Dicta download licence. No independent proofreading."
            return row,raw
        except Exception as e:return {"title":title,"version":b["versionTitle"],"status":str(e)[:250]},None
    rows=[]
    seen_hashes=set(existing_shas)
    seen_paths=set()
    def add(row,raw):
        row["path"]=f"authors/{row['author']}/works/{row['work']}/{row['source_id']}/{row['variant']}.json"
        row.update(bytes=len(raw),sha256=sha(raw))
        if (row["title"],row["version"]) in exclusions:
            held.append({"title":row["title"],"version":row["version"],"status":exclusions[(row["title"],row["version"])],
                         "source_url":row["source_url"],"nonempty_segments":row["nonempty_segments"]});return
        if batch and row["provider"]=="sefaria":
            a=authors[row["title"]]
            row.update(source_author_topics=a.get("authors"),author_evidence=a["source"],discovery=a["discovery"])
            if a.get("required_sections"):
                row.update(reader_title=a["reader_title"],required_sections=a["required_sections"])
                data=json.loads(raw)
                for key,count in a["required_sections"].items():
                    if sum(bool(re.sub(r"<[^>]*>","",s).strip()) for s in segments(data["text"][key]))!=count:
                        raise ValueError("reviewed required section changed")
                row["scope"]+=a.get("scope_append","")
        if row["sha256"] in seen_hashes or row["path"] in seen_paths:
            held.append({"title":row["title"],"version":row["version"],"status":"existing exact bytes or duplicate path"});return
        seen_hashes.add(row["sha256"]);seen_paths.add(row["path"])
        p=output/row["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
        rows.append(row)
    with ThreadPoolExecutor(max_workers=5) as executor:
        for r,raw in executor.map(acquire,jobs):
            if raw is not None:add(r,raw)
            else:held.append(r)
    def acquire_dicta(drow):
        book=drow["fileName"]
        author,name,wid,year=dicta_targets[book]
        if drow["printYear"]!=year:raise ValueError("historical edition changed")
        versions=[]
        for pointed,key in [(False,"textFileURL"),(True,"nikudMetegFileURL")]:
            url=drow[key]
            path=inputs/"dicta-zips"/(book+"-"+key+".zip")
            if batch and not path.exists():
                raw=get(url,"files.dicta.org.il");path.parent.mkdir(parents=True,exist_ok=True);path.write_bytes(raw)
            else:raw=path.read_bytes()
            if urlsplit(url).hostname!="files.dicta.org.il":raise ValueError("not Dicta")
            r=dict(provider="dicta",provider_id=book,pointed=pointed,id="dicta-"+book+("-pointed" if pointed else "-plain"),
                author=author,author_name=name,work=wid,source_id="dicta-"+book+"-"+str(year),variant="he-pointed-json" if pointed else "he-plain-json",
                title=drow["displayNameEnglish"],heTitle=drow["displayName"],language="he",licence="CC-BY-SA-4.0",tier="B",
                version=f"{drow['printLocationEnglish']}, {year}; Dicta OCR",source_url=url,source_archive_sha256=sha(raw),source_archive_bytes=len(raw),
                rights_evidence=DICTA_GRANT,rights_manifest=DICTA_MANIFEST,edition_review=f"Dicta identifies {drow['authorEnglish']}, {drow['printLocationEnglish']} {year}; historical author and {'identified dated' if batch else 'nineteenth-century'} print, Dicta's explicit CC BY-SA 4.0 text-download grant.",
                categories=[drow["categoryEnglish"],drow.get("subcategoryEnglish","")],quality="ocr",pointing_provenance="machine-generated" if pointed else "unpointed OCR source",
                credit=f"{name}; {drow['displayNameEnglish']}; {drow['printLocationEnglish']} {year}; Dicta – Israel Center for Text Analysis, CC BY-SA 4.0; {url}; converted to page-indexed JSON without correcting text.",
                scope="OCR source pages only; no independent proofreading; printed edition completeness unverified.")
            versions.append((r,raw,safe_pages(raw,book,pointed)))
        pair=pair_info(versions[0][2],versions[1][2])
        if batch and pair["equal_hebrew_letter_pages"]!=pair["source_pages"]:raise ValueError("different Hebrew-letter sequences; review required")
        result=[]
        for r,raw,p in versions:
            blob,pointing=dicta_payload(r,raw);r.update(pair,pointing=pointing,nonempty_segments=sum(bool(s.strip()) for s in p.values()),empty_segments=max(p)-sum(bool(s.strip()) for s in p.values()))
            result.append((r,blob))
        return result
    def checked_dicta(drow):
        try:return acquire_dicta(drow),None
        except Exception as e:return [],{"title":drow["displayNameEnglish"],"version":str(drow.get("printYear")),"status":str(e)[:250]}
    with ThreadPoolExecutor(max_workers=5) as executor:
        for group,err in executor.map(checked_dicta,[x for x in d if x["fileName"] in dicta_targets]):
            if err:held.append(err);continue
            if any(sha(blob) in seen_hashes for r,blob in group) or len({sha(blob) for r,blob in group})!=2:
                held.append({"title":group[0][0]["title"],"version":group[0][0]["version"],"status":"duplicate source bytes; preserve matched pair"});continue
            for r,blob in group:add(r,blob)
    if len({r["path"] for r in rows})!=len(rows) or len({r["sha256"] for r in rows})!=len(rows):raise ValueError("duplicate candidates")
    coverage["held"]=held
    coverage["hf_parent_reviewed"]=(inputs/"hf-rev").read_text().strip()
    coverage["staged"]={"editions":len(rows),"tier_counts":dict(Counter(r["tier"] for r in rows)),"bytes":sum(r["bytes"] for r in rows)}
    (repo/(stem+"editions.json")).write_bytes(dump({"schema":1,"works":rows,**({"quality_corrections":review["quality_corrections"]} if review.get("quality_corrections") else {})}))
    (repo/(stem+"coverage.json")).write_bytes(dump(coverage))
    print(json.dumps({k:v for k,v in coverage.items() if k!="held"},ensure_ascii=False,indent=2))
    print("held",len(held),flush=True)

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--inputs",type=Path,required=True);p.add_argument("--output",type=Path,required=True);p.add_argument("--repo",type=Path,default=ROOT)
    p.add_argument("--batch",choices=["followup","rabbinic","thought"])
    a=p.parse_args();stage(a.inputs,a.output,a.repo,a.batch)
