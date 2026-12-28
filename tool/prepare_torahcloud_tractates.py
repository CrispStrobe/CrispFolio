#!/usr/bin/env python3
"""Build a version-specific Sefaria tractate payload audit and candidate registry.

The reviewed tractate list supplies exact base editions and API paths. Additional
translations and manuscript witnesses are selected by explicit names, never by
work-level license. No TorahCloud assets are used. A missing/mismatched export
is a recorded rejection, not a substituted edition.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
from urllib.parse import quote
from mirror_torahcloud_discovery import checked, segments, LICENCES, validate_row
from mirror_hq_hebrew import get, stats

BASE = "https://storage.googleapis.com/sefaria-export/json/"
ADDITIONAL = {
    "Mishnah Yomit by Dr. Joshua Kulp": {"CC-BY"},
    "Sefaria Community Translation": {"CC0"},
    "Tractate Berakot by A. Cohen, Cambridge University Press, 1921": {"Public Domain"},
    "The Saying of the Jewish Fathers: Gorfinkle 1913": {"Public Domain"},
    "Wikisource Talmud": {"CC-BY-SA"},
}
# Historically printed editions and independently licensed scholarly translations;
# exclude modern NC editions from this batch (existing Tier B base Bavli is SA).
def select(tractate, versions):
    result = []
    for v in versions:
        title = v.get("versionTitle")
        license_ = v.get("license")
        lang = v.get("language")
        actual = v.get("actualLanguage") or lang
        if title == tractate["edition"] and lang == "he" and license_ == tractate["current_license"]:
            result.append(("base", v))
        elif title in ADDITIONAL and license_ in ADDITIONAL[title] and actual in ("he", "en"):
            result.append(("alternate", v))
    return result

def make_row(tractate, role, v, raw, url):
    j = json.loads(raw)
    actual = v.get("actualLanguage") or v["language"]
    # Sefaria's he language field spans Hebrew and Aramaic; label mixed Bavli explicitly
    # rather than misrepresenting actualLanguage and failing live checks.
    slug = tractate["id"].split(".")[-1]
    mishnah = tractate["id"].split(".")[1] == "mishnah"
    author = "mishnah" if mishnah else "talmud"
    author_name = "Mishnah" if mishnah else "Talmud"
    work = ("mishnah-" if mishnah else "bavli-") + slug
    source = "sefaria-tc-" + hashlib.sha256((tractate["title"]+"|"+v["versionTitle"]+"|"+actual).encode()).hexdigest()[:12]
    variant = ("arc" if not mishnah and actual=="he" else actual)+"-json"
    source_lic = v["license"]
    lic = LICENCES[source_lic]
    ss = list(segments(j["text"]))
    count = sum(bool(re.sub(r"<[^>]*>", "", s).strip()) for s in ss)
    # top-level chapters / daf slots: the blank leading daf slots in Bavli are not missing content.
    top = j["text"]
    if not isinstance(top, list) or j.get("sectionNames") != (["Chapter", "Mishnah"] if mishnah else ["Daf", "Line"]):
        raise ValueError("unexpected tractate reference schema: "+str(j.get("sectionNames")))
    if any(not isinstance(node, list) for node in top):
        raise ValueError("unexpected chapter/daf node")
    scope = ("base reader edition" if role == "base" else "additional independent edition") + "; "
    scope += "mixed Hebrew/Aramaic" if (not mishnah and actual=="he") else actual
    scope += "; source chapter/daf numbering retained; completeness not independently established"
    if role == "alternate" and count < 10:
        raise ValueError("too sparse for useful alternate edition")
    credit = f"{author_name}, {tractate['title']}, {v['versionTitle']}; Sefaria and edition contributors; {lic}; {v.get('versionSource')}; {url}; source JSON unchanged."
    row = dict(id=source+"-"+variant.split("-")[0],title=tractate["title"],heTitle=j["heTitle"],author=author,
        author_name=author_name,work=work,source_id=source,variant=variant,language=("arc" if not mishnah and actual=="he" else actual),
        export_language=v["language"],licence=lic,tier="B" if "-NC" in lic or "-SA" in lic else "A",
        path=f"authors/{author}/works/{work}/{source}/{variant}.json",sha256=hashlib.sha256(raw).hexdigest(),
        bytes=len(raw),credit=credit,source_url=url,version=v["versionTitle"],api=tractate["rights_api"],
        source_license=source_lic,version_source=v.get("versionSource"),version_notes=v.get("versionNotes",""),
        categories=j["categories"],pointing=stats(j),nonempty_segments=count,empty_segments=len(ss)-count,scope=scope)
    if not mishnah and actual=="he":
        row["source_actual_language"] = actual
    if role=="base":
        row["base_reader_id"] = tractate["id"]
    validate_row(row)
    return row, dict(top_level_slots=len(top),nonempty_top_level_slots=sum(any(s.strip() for s in segments(n)) for n in top),
                     empty_leaf_slots=len(ss)-count,nonempty_leaf_slots=count,section_names=j["sectionNames"])

def acquire(tractate, output):
    rows, audit = [], []
    try:
        versions = json.loads(get(tractate["rights_api"], {"www.sefaria.org","sefaria.org"}))
        selected = select(tractate, versions)
        if not any(role=="base" for role,_ in selected):
            audit.append(dict(id=tractate["id"],role="base",version=tractate["edition"],status="rejected",reason="base grant changed or missing"))
        for role,v in selected:
            entry = dict(id=tractate["id"],role=role,version=v["versionTitle"],license=v["license"])
            try:
                prefix = tractate["path"].rsplit("/",2)[0]
                url = BASE+prefix+"/"+("Hebrew" if v["language"]=="he" else "English")+"/"+quote(v["versionTitle"],safe="")+".json"
                raw = get(url, {"storage.googleapis.com"})
                row,metrics = make_row(tractate,role,v,raw,url)
                checked(row, raw, versions)
                p = output/row["path"]; p.parent.mkdir(parents=True,exist_ok=True); p.write_bytes(raw)
                rows.append(row)
                entry.update(status="verified",metrics=metrics,sha256=row["sha256"],bytes=row["bytes"],path=row["path"])
            except Exception as e:
                entry.update(status="rejected",reason=f"{type(e).__name__}: {e}")
            audit.append(entry)
    except Exception as e:
        audit.append(dict(id=tractate["id"],role="base",version=tractate["edition"],status="rejected",reason=f"{type(e).__name__}: {e}"))
    return rows,audit

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rights",type=Path,default=Path(__file__).with_name("torahcloud_tractate_rights.json"))
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--registry",type=Path,required=True)
    parser.add_argument("--audit",type=Path,required=True)
    parser.add_argument("--workers",type=int,default=6)
    args=parser.parse_args()
    tractates=json.loads(args.rights.read_text())["tractates"]
    rows,audit=[],[]
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        for i,(r,a) in enumerate(pool.map(lambda t:acquire(t,args.output),tractates),1):
            rows.extend(r);audit.extend(a)
            if i%10==0 or i==len(tractates):print(f"{i}/{len(tractates)} tractates; {len(rows)} exact exports",flush=True)
    args.registry.write_text(json.dumps({"works":rows},ensure_ascii=False,indent=2)+"\n")
    args.audit.write_text(json.dumps({"scope":"edition-specific export and live-license audit; chapter/daf slots source-native, not independent completeness proof","entries":audit},ensure_ascii=False,indent=2)+"\n")
    print("verified",len(rows),"rejected",sum(e["status"]=="rejected" for e in audit),flush=True)

if __name__=="__main__":
    main()
