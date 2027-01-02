"""Recover the licensed original ODF stream from archive.org hybrid PDFs.

Use only the byte-pinned native OpenDocument text, not the broken visible PDF
text layer, OCR, or images. Preserve explicit chapter and editorial markers.
"""
import argparse,hashlib,html,io,json,re,struct,unicodedata,zipfile
from pathlib import Path
from urllib.parse import quote
from xml.etree import ElementTree as ET
from otzar_acquire import get,dump,sha,marks,slug
ITEM="TalmudYerushalmiBeeri"
METADATA="https://archive.org/metadata/"+ITEM
RIGHTS="https://creativecommons.org/licenses/by-sa/3.0/"
LICENSE="CC-BY-SA-3.0"
AUTH="anonymous"
T="{urn:oasis:names:tc:opendocument:xmlns:text:1.0}"
O="{urn:oasis:names:tc:opendocument:xmlns:office:1.0}"
SCHEME="beeri-original-odf-chapter-layout"
# Only exact, inspected original artifacts. Consolidated original documents
# supersede neither the independent HTML witnesses nor their immutable receipts.
SPECS={
 "YERUSHALMI_01_Berakhot.pdf":("Berakhot","ברכות",9,tuple(range(1,10)),""),
 "YERUSHALMI_18_Rosh hashana.pdf":("Rosh Hashanah","ראש השנה",4,(1,2,3,4),""),
 "YERUSHALMI_20_Ta%27aniyot.pdf":("Taanit","תענית",4,(1,2,3,4),""),
 "YERUSHALMI_14_Pesahim_08_HAISHA.pdf":("Pesachim","פסחים",10,(8,),"-ch8"),
 "YERUSHALMI_23_Mo%27ed qatan_01_MASHQIN BET HASHELAHIN.pdf":("Moed Katan","מועד קטן",3,(1,),"-ch1"),
 "YERUSHALMI_23_Mo%27ed qatan_02_MI SHEHAFAKH.pdf":("Moed Katan","מועד קטן",3,(2,),"-ch2"),
}
def url(file):
    return "https://archive.org/download/"+ITEM+"/"+quote(file,safe="")
def bare(s):return "".join(c for c in unicodedata.normalize("NFD",s) if not unicodedata.combining(c))
def xml_text(n):
    if n.tag not in {T+"p",T+"span"}:raise ValueError("unexpected ODF text tag")
    out=n.text or ""
    for c in n:
        if c.tag==T+"span":out+=xml_text(c)
        elif c.tag==T+"s":
            count=int(c.get(T+"c","1"))
            if not 1<=count<=1000:raise ValueError("invalid explicit whitespace")
            out+=" "*count
        elif c.tag==T+"line-break":out+=" "
        elif c.tag==T+"soft-page-break":pass
        else:raise ValueError("unexpected ODF inline element "+c.tag)
        out+=c.tail or ""
    return out
def embedded(pdf):
    # LibreOffice's older hybrid export stores an uncompressed raw ZIP
    # stream, not a named PDF attachment. Require a unique valid ODT archive.
    found=[];start=pdf.find(b"PK\x03\x04")
    while start>=0:
        if pdf[start+30:start+38]==b"mimetype":
            end=pdf.find(b"PK\x05\x06",start)
            if end>=0 and end+22<=len(pdf):
                finish=end+22+struct.unpack_from("<H",pdf,end+20)[0]
                try:
                    raw=pdf[start:finish]
                    with zipfile.ZipFile(io.BytesIO(raw)) as z:
                        names=z.namelist()
                        if (len(names)!=len(set(names)) or len(names)>200 or
                            sum(f.file_size for f in z.infolist())>30_000_000 or
                            z.read("mimetype")!=b"application/vnd.oasis.opendocument.text" or z.testzip()):
                            raise ValueError("invalid embedded ODF")
                        content=z.read("content.xml")
                    found.append((raw,content))
                except (KeyError,zipfile.BadZipFile,ValueError):pass
        start=pdf.find(b"PK\x03\x04",start+4)
    if len(found)!=1:raise ValueError("unique editable ODF stream required")
    return found[0]
def extract(pdf,file):
    name,he,expected,chapters,_=SPECS[file];odf,content=embedded(pdf)
    if b"<!DOCTYPE" in content.upper() or b"<!ENTITY" in content.upper():raise ValueError("DTD not allowed")
    body=ET.fromstring(content).find(O+"body/"+O+"text")
    if body is None:raise ValueError("no ODF text body")
    lines=[]
    for p in body:
        if p.tag in {O+"forms",T+"sequence-decls"} and not "".join(p.itertext()).strip():continue
        if p.tag!=T+"p":raise ValueError("unapproved body element "+p.tag)
        s=re.sub(r"\s+"," ",xml_text(p)).strip()
        if any(unicodedata.category(c)=="Cc" or c=="\ufffd" for c in s):raise ValueError("corrupt logical text")
        lines.append(s)
    first=[x for x in lines if x][:3]
    if first[:2]!=["תלמוד ירושלמי","(מנוקד ומפוסק על ידי דן בארי)"]:raise ValueError("native editor or source identity mismatch")
    pattern=r"^מסכת "+re.escape(he)+r" פרק ([א-ט])(?:\s*\[[0-9,-]+\])?$"
    text={};c=None;group=[];labels=[]
    def flush():
        if group: text[str(c)].append(" ".join(group));group.clear()
    for line in lines:
        m=re.fullmatch(pattern,bare(line))
        if m:
            flush();c="אבגדהוזחט".index(m[1])+1
            if c in [int(k) for k in text]:raise ValueError("duplicate chapter")
            text[str(c)]=[];labels.append(line);group.append(line);continue
        if c is None:continue # cover/front matter: title, editor, order
        if not line:flush()
        else:group.append(line)
    flush()
    if tuple(map(int,text))!=chapters or any(marks(v)["hebrew_script_words"]<1000 for v in text.values()):
        raise ValueError("missing, reordered, or insubstantial chapter")
    return text,dict(chapter_headings=labels,odf_sha256=sha(odf),content_xml_sha256=sha(content))
def file_pin(meta,file):
    m=meta["metadata"]
    if m.get("identifier")!=ITEM or m.get("creator")!="Rabbi Dan Be'eri" or m.get("licenseurl","").replace("http://","https://").rstrip("/")!=RIGHTS.rstrip("/") or "hybrid" not in m.get("description",""):
        raise ValueError("archive item grant/editor changed")
    matches=[f for f in meta["files"] if f["name"]==file and f.get("source")=="original" and f.get("format")=="Text PDF"]
    if len(matches)!=1:raise ValueError("ambiguous original file metadata")
    f=matches[0]
    return dict(name=file,sha1=f["sha1"],bytes=int(f["size"]),url=url(file))
def build(meta,file,raw):
    from otzar_publish import validate
    pin=file_pin(meta,file)
    if len(raw)!=pin["bytes"] or hashlib.sha1(raw).hexdigest()!=pin["sha1"]:raise ValueError("archive original file mismatch")
    text,proof=extract(raw,file)
    name,he,expected,chapters,suffix=SPECS[file]
    title="Jerusalem Talmud "+name;work=slug(title);sid="internetarchive-beeri-odf"+suffix
    words=marks([b for bs in text.values() for b in bs]);n=sum(map(len,text.values()))
    scope=f"{len(chapters)}/{expected} original document chapters ({', '.join(map(str,chapters))}); {n} blank-line layout groups, not canonical halakhah identifiers. Native editable OpenDocument text (not PDF text layer or OCR); explicit chapter, editorial labels and glosses retained. No independent proofreading."
    if len(chapters)<expected:scope="Partial witness. "+scope
    credit=f"Rabbi Dan Be’eri; {title}; original 2013 editable text, Internet Archive {url(file)}; CC BY-SA 3.0 ({RIGHTS}). Extracted logical ODF text: spans joined, whitespace normalized, blank-line groups; cover header removed, title/editor retained in metadata."
    struct=dict(section_names=["Section","Paragraph"],source_address_scheme=SCHEME,chapter_coverage=list(chapters),expected_chapters=expected,source_file=pin,source_pdf_sha256=sha(raw),**proof)
    r=dict(id=work+"-beeri-odf"+suffix,provider="beeri-odf",author=AUTH,author_name="Anonymous",work=work,source_id=sid,variant="he-json",title=title,heTitle="ירושלמי "+he,language="he",licence=LICENSE,tier="B",version="Dan Be’eri; 2013 original OpenDocument"+(" · chapter "+str(chapters[0]) if suffix else ""),source_url=url(file),rights_evidence=METADATA,edition_review=scope,scope=scope,credit=credit,categories=["Talmud"],quality="transcription",pointing=words,pointing_provenance="source editorial vocalization; not independently reviewed",nonempty_segments=n,empty_segments=0,source_structure=struct,root_witness=True,path=f"authors/{AUTH}/works/{work}/{sid}/he-json.json")
    payload=dump(dict(title=title,heTitle=r["heTitle"],language="he",versionTitle=r["version"],versionSource=r["source_url"],license=LICENSE,licenceUrl=RIGHTS,sectionNames=["Section","Paragraph"],text={k:[html.escape(x,quote=False) for x in v] for k,v in text.items()},credit=credit,sourceStructure=struct))
    r.update(sha256=sha(payload),bytes=len(payload));validate(r)
    return r,payload
def validate_row(r):
    s=r["source_structure"];f=s["source_file"];file=f["name"]
    name,he,expected,chapters,suffix=SPECS[file];title="Jerusalem Talmud "+name
    if (r["licence"],r["tier"],r["provider"],r["author"],r["title"],r["work"],r["source_id"],r["language"],r["quality"],r["source_url"],r["rights_evidence"])!=(LICENSE,"B","beeri-odf",AUTH,title,slug(title),"internetarchive-beeri-odf"+suffix,"he","transcription",url(file),METADATA) or r.get("root_witness") is not True:
        raise ValueError("unapproved ODF witness identity")
    if s["source_address_scheme"]!=SCHEME or s["chapter_coverage"]!=list(chapters) or s["expected_chapters"]!=expected or len(s["chapter_headings"])!=len(chapters) or f["url"]!=url(file) or not re.fullmatch(r"[a-f0-9]{40}",f["sha1"]) or f["bytes"]<=0 or any(not re.fullmatch(r"[a-f0-9]{64}",s[k]) for k in ("source_pdf_sha256","odf_sha256","content_xml_sha256")):
        raise ValueError("unverified ODF source identity")
def fetch(r,meta):
    validate_row(r);pin=r["source_structure"]["source_file"];file=pin["name"]
    if file_pin(meta,file)!=pin:raise ValueError("original file grant or digest drift")
    server=meta["server"];directory=meta["dir"]
    if not re.fullmatch(r"ia\d+\.us\.archive\.org",server) or not re.fullmatch(r"/\d+/items/"+ITEM,directory):raise ValueError("unapproved archive storage location")
    pdf=get("https://"+server+directory+"/"+quote(file,safe=""),server)
    actual,payload=build(meta,file,pdf)
    if actual!={k:v for k,v in r.items() if k!="reader_passages"}:raise ValueError("original ODF identity or content drift")
    return payload
def stage(meta,cache,output,registry):
    rows=[]
    for file in SPECS:
        r,payload=build(meta,file,(cache/file).read_bytes());p=output/r["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(payload);rows.append(r)
        print(r["title"],r["source_structure"]["chapter_coverage"],r["pointing"],r["nonempty_segments"],r["bytes"],flush=True)
    registry.write_bytes(dump(dict(schema=1,works=rows)))
if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("metadata","cache","output","registry"):p.add_argument("--"+k,type=Path,required=True)
    a=p.parse_args();stage(json.loads(a.metadata.read_bytes()),a.cache,a.output,a.registry)
