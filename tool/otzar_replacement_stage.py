"""Reviewed independent CC BY-SA alternatives to held Sefaria PD witnesses.

The groups are pinned to explicit source index revisions. Only substantive
text pages are selected. Do not copy the candidate index contents as text.
"""
import argparse,json
from pathlib import Path
from otzar_acquire import dump,sha,marks
from otzar_wikisource import reviewed_page,payload,page_url,EVIDENCE,LICENSE

def stage(cache,output):
    groups=json.loads((Path(__file__).resolve().parent/"otzar_replacement_groups.json").read_text())
    def page(name):return json.loads((cache/(sha(name.encode())+".json")).read_text())
    specs=[
        ('ספר שפת יתר','abraham-ibn-ezra','Abraham ibn Ezra','sefat-yeter','Sefat Yeter',2870535,
         'Hebrew Wikisource; partial entries 1–90','Reference',
         [n for n in groups['ספר שפת יתר'] if n!='ספר שפת יתר'],
         'Partial: 90 numbered entries present, despite the final linked page label 76–112. Entries 91–162 and author’s introduction not imported. Digital base edition not established.'),
        ('הגדה של פסח ריטב"א','yom-tov-ishbili','Yom Tov ben Abraham Ishbili (Ritva)','ritva-passover-haggadah','Ritva Commentary on the Passover Haggadah',956330,
         'Hebrew Wikisource; single-page transcription','Liturgy',['הגדה של פסח ריטב"א'],
         'Single extended continuous commentary from the direct historical work page; base print and independent completeness not established.'),
        ('נועם אלימלך','elimelech-of-lizhensk','Elimelech of Lizhensk','noam-elimelekh','Noam Elimelekh',2835735,
         'Lvov 1788 first print, Hebrew Wikisource','Chasidut',
         [n for n in groups['נועם אלימלך'] if not n.endswith(('/אגרות','/להורדה'))],
         'The source states the first Lvov 1788 print and identifies the Torah text as complete; all linked textual Torah portions are included. Explicit no-commentary portions are not fabricated. Includes approbations, son’s apology and separately named historical appendices; excludes wiki editor preface, download navigation and the appendix of miscellaneous letters explicitly marked unproofread OCR.'),
        ('יהל אור','vilna-gaon','Vilna Gaon','yahel-ohr','Yahel Ohr',1038292,
         'Vilna historical print, edited by Samuel Luria; Hebrew Wikisource','Kabbalah',groups['יהל אור'],
         'Title page and 12 source divisions, including Zohar Hadash. The index cites Vilna 1882 and 1913 scans but does not state an unambiguous single base scan. Retains Luria’s arrangement and notes; the separate Nefesh David appendix is excluded. No independent proofread or complete critical edition claim.'),
        ('מטה אפרים','ephraim-zalman-margolioth','Ephraim Zalman Margolioth','mateh-efrayim','Mateh Efrayim',2797933,
         'Hebrew Wikisource; Warsaw 1906 linked, partial chapters','Halakhah',
         [n.replace('תקץ','תקצ') if n.endswith('תקץ') else n for n in groups['מטה אפרים']],
         'Partial independent transcription: 40 text-bearing chapter pages from Orach Chayim 581–625; missing redlinked chapters are excluded. The index links Warsaw 1906, but the base transcription is not independently established. Redirect to chapter 590 resolved to its actual page.'),
    ]
    rows=[]
    for index,author,name,work,title,rev,version,category,names,scope in specs:
        idx=page(index)
        if idx['revid']!=rev or len(names)!=len(set(names)):raise ValueError("reviewed index changed")
        expected={'ספר שפת יתר':3,'הגדה של פסח ריטב"א':1,'נועם אלימלך':56,'יהל אור':13,'מטה אפרים':40}[index]
        if len(names)!=expected:raise ValueError("reviewed page count changed")
        rawpages=[];pages=[];allblocks=[]
        for n in names:
            p=page(n);key=n.removeprefix(index+"/").removeprefix(index+" ") if n!=index else "פירוש"
            r,blocks=reviewed_page(p,key)
            if r['words']<100 and not (n=='מטה אפרים אורח חיים תקצד' and r['words']==94 and len(blocks)==3):raise ValueError("potential navigation-only page "+n)
            pages.append(r);rawpages.append(p);allblocks.extend(blocks)
        url=page_url(index,rev)
        row=dict(id=work+"-wikisource-reviewed",author=author,author_name=name,work=work,source_id="hewikisource-otz-replacement",variant="he-json",title=title,heTitle=index,
                 version=version,provider="wikisource",language="he",licence=LICENSE,tier="B",quality="transcription",categories=[category],
                 scope=scope,edition_review=scope+" Direct CC BY-SA 4.0 source with individual page revisions and contributor-history links; source-normalized text only.",
                 source_url=url,index_title=index,index_revision=rev,rights_evidence=EVIDENCE,
                 credit=f"{name}; Hebrew Wikisource contributors, CC BY-SA 4.0, {url}. Individual revision and contributor history links in sourcePages; text normalized and resegmented.",
                 pages=pages,pointing=marks(allblocks),pointing_provenance="source editorial/partial markings, not machine generated or independently verified",
                 nonempty_segments=len(allblocks),empty_segments=0,path=f"authors/{author}/works/{work}/hewikisource-otz-replacement/he-json.json")
        raw=payload(row,rawpages);row.update(sha256=sha(raw),bytes=len(raw))
        p=output/row["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw);rows.append(row)
    return rows

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--cache",type=Path,required=True);p.add_argument("--output",type=Path,required=True);p.add_argument("--registry",type=Path,required=True)
    a=p.parse_args();rows=stage(a.cache,a.output);a.registry.write_bytes(dump({"schema":1,"works":rows}))
    for r in rows:print(r['title'],r['bytes'],r['pointing']['hebrew_script_words'],r['nonempty_segments'],len(r['pages']))
