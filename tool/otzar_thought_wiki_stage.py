"""Stage page-pinned historical thought and Musar alternatives.

Input is an official Hebrew Wikisource rendered-page cache. Do not copy
index navigation, duplicate vocalized views, or non-existent title pages.
"""
import argparse,json
from pathlib import Path
from otzar_acquire import dump,sha,marks
from otzar_wikisource import reviewed_page,payload,page_url,EVIDENCE,LICENSE

def stage(cache,output):
    groups=json.loads((cache/"groups.json").read_text())
    def page(t):return json.loads((cache/(sha(t.encode())+".json")).read_text())
    specs=[
        ('שבט מוסר','elijah-ben-solomon-ha-kohen','Elijah ben Solomon Abraham ha-Kohen of Smyrna','shevet-musar','Shevet Musar','Shevet Musar; Hebrew Wikisource, base print not established','Musar',53,
         'All 52 chapters and source author preface; publisher prefaces and approbations absent from source, subject index not imported. The index lists several historical editions but does not establish a base print. Not independently proofread.'),
        ('ספר הבהיר','anonymous','Anonymous','sefer-habahir','Sefer HaBahir','Amsterdam 1651; Hebrew Wikisource unvocalized text','Kabbalah',5,
         'The index identifies Amsterdam 1651 and five unvocalized parts. Retain the source division; alternate pointed/aggregate views excluded. No independent proofread or critical edition claim.'),
        ('אורחות צדיקים','anonymous','Anonymous','orchot-tzadikim','Orchot Tzadikim','Hebrew Wikisource, manuscript-corrected community edition','Musar',29,
         'The preface and all 28 topical gates of the printed-order table. Source explicitly says not fully proofread and includes documented manuscript corrections. Alternative reconstructed order not imported.'),
        ('אגרת הגר"א','vilna-gaon','Vilna Gaon','iggeret-hagra','Iggeret HaGra','Hebrew Wikisource; direct community text','Musar',1,
         'Single source letter with textual variants and editorial punctuation. The Sefaria PD label conflicts with the Hebrew Wikisource source; retain the independently checked CC BY-SA 4.0 edition and history instead.'),
    ]
    rows=[]
    for index,author,name,work,title,edition,category,count,scope in specs:
        names=groups[index]
        if len(names)!=count or len(set(names))!=count:raise ValueError("unexpected contents "+index)
        idx=page(index);pages=[];rawpages=[];allblocks=[]
        for n in names:
            key=n.removeprefix(index+"/").removeprefix(index+" ") if n!=index else "אגרת"
            p=page(n);r,blocks=reviewed_page(p,key)
            pages.append(r);rawpages.append(p);allblocks.extend(blocks)
        url=page_url(index,idx["revid"])
        row=dict(id=work+"-wikisource",author=author,author_name=name,work=work,source_id="hewikisource-otz",variant="he-json",title=title,heTitle=index,
                 version=edition,provider="wikisource",language="he",licence=LICENSE,tier="B",quality="transcription",categories=[category],
                 scope=scope,edition_review=scope+" Direct CC BY-SA 4.0 source, individually pinned pages.",
                 source_url=url,index_title=index,index_revision=idx["revid"],rights_evidence=EVIDENCE,
                 credit=f"{name}; Hebrew Wikisource contributors, CC BY-SA 4.0, {url}. Individual revision and contributor history links in sourcePages; text normalized and resegmented.",
                 pages=pages,pointing=marks(allblocks),pointing_provenance="source editorial/partial marking, not machine generated or independently verified",
                 nonempty_segments=len(allblocks),empty_segments=0,path=f"authors/{author}/works/{work}/hewikisource-otz/he-json.json")
        raw=payload(row,rawpages);row.update(sha256=sha(raw),bytes=len(raw))
        p=output/row["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
        rows.append(row)
    return rows

if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--cache",required=True,type=Path);p.add_argument("--output",required=True,type=Path);p.add_argument("--registry",required=True,type=Path)
    a=p.parse_args();rows=stage(a.cache,a.output);a.registry.write_bytes(dump({"schema":1,"works":rows}))
    for r in rows:print(r["id"],r["bytes"],r["pointing"]["hebrew_script_words"],len(r["pages"]),r["nonempty_segments"])
