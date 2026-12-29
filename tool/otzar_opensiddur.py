"""Edition-specific Open Siddur extraction; exact primary table rows and note links.

Only the independently reviewed immutable post is accepted. No image, site
navigation, scripts, musical performance, or ancillary reading suggestions.
"""
import json,re,html as stdhtml
from lxml import html
from otzar_acquire import get,sha,dump,marks

POST=34705
RAW="https://raw.githubusercontent.com/aharonium/opensiddur.org/ed0869c3b721fccda03fc798ae00aa9f693df407/posts/readings-and-sourcetexts/readings/jewish-readings/hanukkah-readings/megilat-antiokhos-in-the-original-aramaic-cantillated-according-to-british-library-or-5866_%2834705%29.json"
DIGEST="f033b12e88a1581cf0802cd35b73b55f78d09bb49f0604366a6199b895becc4a"
STABLE="https://opensiddur.org/?p=34705"
LICENCE="CC-BY-SA-4.0"
LICENSE_URI="https://creativecommons.org/licenses/by-sa/4.0/"
CONTRIBUTORS=("Tsvi Hirsch Filipowski (translation)","Isaac Gantwerk Mayer (transcription & naqdanut)","Unknown")

def extract(raw):
    if sha(raw)!=DIGEST:raise ValueError("reviewed Open Siddur archive changed")
    j=json.loads(raw)
    if (j["post_id"]!=POST or j["source_link"]!=STABLE or
        tuple(stdhtml.unescape(x["name"]) for x in j["coauthors"])!=CONTRIBUTORS or
        "original Aramaic" not in j["title"] or "Aramaic" not in j["tags"]):
        raise ValueError("Open Siddur edition identity changed")
    grants=[x.get("href") for a in j["custom_fields"]["open_content_license"] for x in html.fragment_fromstring(a,create_parent=True).xpath(".//a")]
    if grants!=[LICENSE_URI]:raise ValueError("exact CC BY-SA 4.0 grant missing")
    root=html.fragment_fromstring(j["content"],create_parent=True)
    primary,notes=root.xpath(".//table")
    rs=primary.xpath("./thead/tr|./tbody/tr|./tr")
    if len(rs)!=8:raise ValueError("source row structure changed")
    if [x.text_content().strip() for x in rs[0].xpath("./td|./th")]!=["Source (Hebrew)","Translation (English)"]:
        raise ValueError("source table header changed")
    annotation={}
    for row in notes.xpath("./tbody/tr|./tr"):
        a,b=row.xpath("./th|./td");n=a.text_content().strip()
        if not n.isdecimal() or n in annotation or len(b):raise ValueError("unexpected note structure")
        annotation[n]=b.text_content().strip()
    if set(annotation)!={str(i) for i in range(1,21)}:raise ValueError("missing notes")
    seen=set()
    def esc(s):return stdhtml.escape(s or "",quote=False)
    def render(node,include_notes):
        if node.tag=="script":return ""
        if node.tag=="a":
            if len(node)!=1 or node[0].tag!="sup":raise ValueError("unapproved link")
            m=re.fullmatch(r"\[(\d+)\]",node.text_content().strip())
            if not m or m[1] not in annotation:raise ValueError("unresolved note")
            n=m[1]
            if include_notes:
                if n in seen:raise ValueError("repeated note")
                seen.add(n)
                return f'<sup class="footnote-marker">{n}</sup><i class="footnote">{esc(annotation[n])}</i>'
            return ""
        if node.tag not in ("td","div","span"):raise ValueError("unexpected primary markup "+node.tag)
        return esc(node.text)+"".join(render(x,include_notes)+esc(x.tail) for x in node)
    texts={"arc":[],"en":[]};plain={"arc":[],"en":[]}
    for row in rs[1:]:
        cells=row.xpath("./td")
        if len(cells)!=2:raise ValueError("row correspondence changed")
        for lang,cell in zip(texts,cells):
            main=render(cell,False).strip();noted=render(cell,True).strip()
            if not main:raise ValueError("empty source cell")
            plain[lang].append(main);texts[lang].append(noted)
    if seen!=set(annotation):raise ValueError("unlinked annotations")
    return texts,plain

def prepare(raw):
    texts,plain=extract(raw)
    rows=[]
    for lang in ("arc","en"):
        variant=lang+"-json";sid="opensiddur-34705-"+lang;title="Megillat Antiokhus";work="megillat-antiokhus"
        edition=("Open Siddur Project, Aramaic transcription; BL Or 5866" if lang=="arc" else
            "Tsvi Hirsch Filipowski, English translation adapted by Aharon Varady; Open Siddur Project")
        payload=dump(dict(title=title,language=lang,sectionNames=["Source row"],text=texts[lang]))
        credit=("Anonymous; Isaac Gantwerk Mayer (transcription and naqdanut); Tsvi Hirsch Filipowski (translation); Aharon Varady (adaptation); "
                "Open Siddur Project; CC BY-SA 4.0; "+STABLE+"; extracted 2026-12-29; normalized table text and note markup; styling omitted.")
        row=dict(provider="opensiddur",id=sid,title=title,heTitle="מגילת אנטיוכוס",author="anonymous",
            author_name="Anonymous",work=work,source_id=sid,variant=variant,language=lang,licence=LICENCE,tier="B",version=edition,
            source_url=RAW,rights_evidence=STABLE,archive_sha256=DIGEST,post_id=POST,
            categories=["Second Temple","Apocrypha"],quality="transcription",pointing_provenance="source supplied; not independently reviewed",
            credit=credit,edition_review="Exact post JSON licence and contributor attribution; primary table only; article identifies Aramaic despite Hebrew HTML tag.",
            scope="Seven explicitly paired modern editorial rows; not verse alignment. BL catalogue Or 5866 (https://searcharchives.bl.uk/catalog/032-003314077) confirms the textual witness, not the erroneous image caption. The English is Varady's adaptation of Filipowski's translation of a different Aramaic witness. No image, ancillary instructions, or styling reproduced.",
            source_structure={"section_names":["Source row"],"address_types":None,"parallel_row_group":"opensiddur-34705","source_rows":7,
                              "notes":20 if lang=="arc" else 0},reader_passages=7,
            pointing=marks(plain[lang]),nonempty_segments=7,empty_segments=0,
            path=f"authors/anonymous/works/{work}/{sid}/{variant}.json",sha256=sha(payload),bytes=len(payload))
        rows.append((row,payload))
    return rows

def validate(r):
    if (r["provider"]!="opensiddur" or r["licence"]!=LICENCE or r["tier"]!="B" or r["source_url"]!=RAW or
        r["rights_evidence"]!=STABLE or r["archive_sha256"]!=DIGEST or r["post_id"]!=POST or r["language"] not in ("arc","en") or
        r["source_id"]!="opensiddur-34705-"+r["language"] or r["reader_passages"]!=7):
        raise ValueError("unapproved Open Siddur edition")

def fetch(r):
    validate(r)
    for expected,payload in prepare(get(RAW,"raw.githubusercontent.com")):
        if expected["id"]==r["id"]:
            if expected!=r:raise ValueError("Open Siddur registry drift")
            return payload
    raise ValueError("missing Open Siddur witness")
