"""Independently cleared residual Sefaria witnesses, including partial translations.

Do not retrieve the unknown-licence Hebrew Chomat Anakh or Paaneach Raza.
The exact JSON and current version grant must agree; author identity is checked
against the raw index. Translation content is explicitly unreviewed and never
a gold alignment dataset.
"""
import json
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
from urllib.parse import quote

from kaufmann_mishnah import digest
from mirror_hq_hebrew import get, stats
from mirror_torahcloud_discovery import checked, segments, LICENCES

ALNAKAWA = "yisrael-ben-yosef-alnaqua"
ROSANES = "judah-rosanes"
AZULAI = "hayyim-joseph-david-azulai"
RAZA = "yitzchak-bar-yehudah-halevi"
COMMUNITY = "Sefaria Community Translation"

# title, author ID, name, stable work ID, exact categories
WORKS = [
    ("Menorat HaMaor", ALNAKAWA, "Israel ben Joseph Alnakawa", "menorat-hamaor",
     ["Musar","Rishonim"]),
    ("Parashat Derakhim", ROSANES, "Judah Rosanes", "parashat-derakhim",
     ["Jewish Thought","Acharonim"]),
    ("Paaneach Raza", RAZA, "Isaac ben Judah ha-Levi", "paaneach-raza",
     ["Tanakh","Rishonim on Tanakh"]),
]
for part, shelf in (("Torah",None),("Joshua","Prophets"),("II Samuel","Prophets"),
                    ("Isaiah","Prophets"),("Esther","Writings"),("Daniel","Writings")):
    WORKS.append(("Chomat Anakh on "+part,AZULAI,"Hayyim Joseph David Azulai",
                  "chomat-anakh-on-"+part.lower().replace(" ","-"),
                  ["Tanakh","Acharonim on Tanakh","Chida","Chomat Anakh"]+([shelf] if shelf else [])))

HEBREW = {
    "Menorat HaMaor": ("Menorat HaMaor, Alnakawa, H.G. Enelow ed. N.Y. 1929-1934",
                      "Public Domain", "Enelow edition, 1929–1934, version-level PD label; distinct from Isaac Aboab's homonymous work. Historical text and editorial material as supplied. No independent collation."),
    "Parashat Derakhim": ("Jerusalem, 2005","CC-BY-NC",
                         "Modern Jerusalem 2005 edition, explicitly CC BY-NC; includes introductions/editorial material. Digitization method unspecified. Not the OCR-labelled Wikisource witness. Tier B only; noncommercial use."),
}
TRANSLATION_SCOPE = ("Explicitly incomplete CC0 Sefaria community translation, source-native references retained; "
                     "translator identities and translation method not independently established. "
                     "No alignment, semantic accuracy or completeness claim. Never gold training data.")
def api(endpoint,title):
    return "https://www.sefaria.org/api/"+endpoint+"/"+quote(title.replace(" ","_"),safe="")
def make_rows(spec,out):
    title,author,name,work,categories=spec
    versions_url=api("texts/versions",title)
    index_url=api("v2/raw/index",title)
    versions=json.loads(get(versions_url,{"www.sefaria.org","sefaria.org"}))
    idx=json.loads(get(index_url,{"www.sefaria.org","sefaria.org"}))
    if idx.get("title")!=title or idx.get("authors")!=[author] or idx.get("categories")!=categories:
        raise ValueError("residual work identity/categories drift: "+title)
    sel=[("en",COMMUNITY,"CC0",TRANSLATION_SCOPE)]
    if title in HEBREW:sel.insert(0,("he",*HEBREW[title]))
    rows=[]
    for lang,version,grant,scope in sel:
        v=[x for x in versions if x.get("versionTitle")==version and x.get("language")==lang]
        if len(v)!=1 or v[0].get("license")!=grant or (v[0].get("actualLanguage") or lang)!=lang:
            raise ValueError("residual exact edition rights/language drift: "+title)
        v=v[0]
        u="https://storage.googleapis.com/sefaria-export/"+quote("/".join(
            ["json"]+categories+[title,{"he":"Hebrew","en":"English"}[lang],version+".json"]),safe="/")
        raw=get(u,{"storage.googleapis.com"});j=json.loads(raw)
        ss=list(segments(j["text"]))
        present=[s for s in ss if re.sub(r"<[^>]*>","",s).strip()]
        if not present:raise ValueError("empty residual edition")
        n=len(present);words=sum(len(re.sub(r"<[^>]*>","",s).split()) for s in present)
        source_id="sefaria-tc-"+digest((title+"|"+version+"|"+lang).encode())[:12]
        variant=lang+"-json";path=f"authors/{author}/works/{work}/{source_id}/{variant}.json"
        lic=LICENCES[grant]
        display=(title+" (Alnakawa)" if title=="Menorat HaMaor" else title)+(" — partial English" if lang=="en" else "")
        credit=f"{name}, {title}; {version}; Sefaria and edition contributors; {lic}; {v.get('versionSource')}; {u}; exact source JSON."
        row=dict(id=source_id+"-"+lang,kind="sefaria-exact",title=title,display_title=display,
                 author=author,author_name=name,work=work,source_id=source_id,variant=variant,language=lang,
                 export_language=lang,licence=lic,tier="B" if "-NC" in lic else "A",path=path,sha256=digest(raw),
                 bytes=len(raw),credit=credit,source_url=u,version=version,api=versions_url,source_license=grant,
                 version_source=v.get("versionSource"),version_notes=v.get("versionNotes",""),heTitle=j["heTitle"],
                 categories=j["categories"],pointing=stats(j),nonempty_segments=n,empty_segments=len(ss)-n,
                 scope=scope+f" {n} nonempty source segments, {words} source whitespace-delimited words.",
                 authors_api=index_url,word_count=words,
                 quality="unreviewed-community-translation" if lang=="en" else "source-etext")
        checked(row,raw,versions)
        dst=out/path;dst.parent.mkdir(parents=True,exist_ok=True);dst.write_bytes(raw)
        rows.append(row)
    return rows

def build(out):
    with ThreadPoolExecutor(max_workers=4) as pool:
        return [r for result in pool.map(lambda spec:make_rows(spec,Path(out)),WORKS) for r in result]
