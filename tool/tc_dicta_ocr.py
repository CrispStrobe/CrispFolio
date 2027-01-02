"""Reproduce the Tier B page witnesses for Panim Yafot and Siftei Kohen.

Run python tool/tc_dicta_ocr.py --output /tmp/tc-dicta
Pass --prepare only to generate fresh registry after explicit per-edition review.
"""
from argparse import ArgumentParser
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json

from otzar_acquire import (DICTA_GRANT, DICTA_MANIFEST, dicta_payload, dump, get,
                           pair_info, safe_pages, sha)
from otzar_publish import validate, verify_bytes

REGISTRY = Path(__file__).with_name("tc_dicta_ocr_editions.json")
README_SHA = "fa9940fe3c38b010a4db161bcf7709b257478b853afbd22b76cc8bcecc245729"
MANIFEST_SHA = "87d8141b6bf8f8a15e3d8f1dc048b63300f3391904ca904413e49c1078447804"
# Each volume was checked separately against Dicta's 1,205-record release.
# Gaps identify source archive numbers. Their contents are unknown.
VOLUMES = {
    # provider ID: title, stable work ID, Hebrew title, last source page, absent IDs
    "panimyafotbershit": ("Panim Yafot on Genesis", "panim-yafot-on-genesis", "פנים יפות בראשית", 108, [1,2]),
    "sifteikohenbereshit": ("Siftei Kohen on Genesis", "siftei-kohen-on-genesis", "שפתי כהן בראשית", 152, [1,2]),
    "sifteikohenshemot": ("Siftei Kohen on Exodus", "siftei-kohen-on-exodus", "שפתי כהן שמות", 251, [1,2]),
    "sifteikohenvayikra": ("Siftei Kohen on Leviticus", "siftei-kohen-on-leviticus", "שפתי כהן ויקרא", 142, [1,2]),
    "sifteikohenbamidbar": ("Siftei Kohen on Numbers", "siftei-kohen-on-numbers", "שפתי כהן במדבר", 179, [1,2]),
    "sifteikohendevarim": ("Siftei Kohen on Deuteronomy", "siftei-kohen-on-deuteronomy", "שפתי כהן דברים", 178, [1,2,175,176]),
}

def release(url, expected, local):
    if local is None:
        raw = get(url.replace("https://github.com/", "https://raw.githubusercontent.com/").replace("/blob/","/"),
                  "raw.githubusercontent.com")
    else:
        raw = local.read_bytes()
    if sha(raw) != expected:
        raise ValueError("reviewed Dicta release changed")
    return raw

def source_info(book, record):
    title, work, hebrew, _, _ = VOLUMES[book]
    if book == "panimyafotbershit":
        author, name = "pinchas-halevi-horowitz", "Pinchas Halevi Horowitz"
        place, year, expected = "Kleinwardein (Kisvarda)", 1941, "Rabbi Pinchas HaLevi Horowitz"
    else:
        author, name = "mordechai-cohen2", "Mordechai ha-Kohen of Safed"
        place, year, expected = "Warsaw", 1884, "Mordechai haCohen"
    if (record["fileName"], record["displayName"], record["authorEnglish"],
            record["printLocationEnglish"], record["printYear"]) != (book, hebrew, expected, place, year):
        raise ValueError("Dicta witness identity changed")
    return title, work, hebrew, author, name, place, year

def check_pair(book, a, b):
    pair = pair_info(a, b)
    _, _, _, last, missing = VOLUMES[book]
    if pair["last_source_page"] != last or pair["missing_page_numbers"] != missing:
        raise ValueError("unreviewed page inventory")
    if pair["equal_hebrew_letter_pages"] != pair["source_pages"]:
        raise ValueError("paired Hebrew letters changed")
    return pair

def acquire(record, out, cache):
    book = record["fileName"]
    title, work, hebrew, author, name, place, year = source_info(book, record)
    pair_rows = []
    for pointed, key, suffix in [(False,"textFileURL","text_files"), (True,"nikudMetegFileURL","nikud_meteg_files")]:
        url = record[key]
        if url != f"https://files.dicta.org.il/library-1-0/{book}/{book}__{suffix}.zip":
            raise ValueError("unexpected archive URL")
        raw = get(url,"files.dicta.org.il") if cache is None else (cache/"dicta-zips"/(book+"-"+key+".zip")).read_bytes()
        pages = safe_pages(raw,book,pointed)
        gaps = ", ".join(str(p) for p in VOLUMES[book][-1])
        form = "pointed" if pointed else "plain"
        mark = "machine-generated vowels and meteg" if pointed else "unpointed OCR"
        notes = (f"Dicta OCR, with separate machine-pointed derivative. No independent proofreading. Source IDs {gaps} absent. "
                 "Source page numbering retained. Completeness of the print edition unverified. "
                 + ("Genesis volume only." if book=="panimyafotbershit" else
                    "Dicta assigns Warsaw 1884. Sefaria's Warsaw 1883 export has a separate version label. No independent print collation."))
        source_id = f"dicta-{book}-{year}"
        variant = "he-"+form+"-json"
        r = dict(provider="dicta",provider_id=book,pointed=pointed,id="dicta-"+book+"-"+form,
                 author=author,author_name=name,work=work,source_id=source_id,variant=variant,
                 title=title,heTitle=hebrew,language="he",licence="CC-BY-SA-4.0",tier="B",
                 version=f"{place}, {year} · Dicta OCR",source_url=url,
                 source_archive_sha256=sha(raw),source_archive_bytes=len(raw),
                 rights_evidence=DICTA_GRANT,rights_manifest=DICTA_MANIFEST,
                 edition_review=(f"Dicta identifies {record['authorEnglish']}, {record['displayNameEnglish']}, "
                                 f"{place} {year}. CC BY-SA 4.0 for the supplied Dicta text downloads. "
                                 "No facsimile or third-party OCR HTML included."),
                 categories=[record["categoryEnglish"],record["subcategoryEnglish"]],
                 quality="ocr",pointing_provenance="machine-generated" if pointed else "unpointed OCR source",
                 credit=(f"{name}, {title}, {place} {year}. Dicta – Israel Center for Text Analysis, "
                         f"CC BY-SA 4.0, https://creativecommons.org/licenses/by-sa/4.0/ . "
                         f"{url} . Converted to page-indexed JSON retaining supplied {mark}."),
                 scope=notes,path=f"authors/{author}/works/{work}/{source_id}/{variant}.json")
        payload, pointing = dicta_payload(r,raw)
        n = sum(bool(t.strip()) for t in pages.values())
        r.update(bytes=len(payload),sha256=sha(payload),pointing=pointing,nonempty_segments=n,
                 empty_segments=max(pages)-n)
        validate(r)
        verify_bytes(r,payload)
        pair_rows.append((r,pages,payload))
    info = check_pair(book,pair_rows[0][1],pair_rows[1][1])
    for row,_,payload in pair_rows:
        row.update(info)
        path=out/row["path"]
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_bytes(payload)
    return [r for r,_,_ in pair_rows]

def build(out,cache=None):
    grant=release(DICTA_GRANT,README_SHA,cache/"dicta_readme.md" if cache else None)
    if b"https://creativecommons.org/licenses/by-sa/4.0/" not in grant:
        raise ValueError("Dicta licence missing")
    manifest = json.loads(release(DICTA_MANIFEST,MANIFEST_SHA,cache/"dicta.json" if cache else None))
    selected = [r for r in manifest if r["fileName"] in VOLUMES]
    if len(selected)!=len(VOLUMES) or {r["fileName"] for r in selected}!=set(VOLUMES):
        raise ValueError("missing/ambiguous Dicta witness")
    selected.sort(key=lambda r:list(VOLUMES).index(r["fileName"]))
    with ThreadPoolExecutor(max_workers=4) as pool:
        rows=[r for pair in pool.map(lambda x:acquire(x,out,cache),selected) for r in pair]
    if len({r["sha256"] for r in rows})!=len(rows) or len({r["path"] for r in rows})!=len(rows):
        raise ValueError("duplicate exact witness payload")
    return dict(schema=1,works=rows)

if __name__=="__main__":
    p=ArgumentParser(description=__doc__)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--prepare",action="store_true")
    p.add_argument("--cache",type=Path,help="Local source cache for offline verification")
    args=p.parse_args()
    result=build(args.output,args.cache)
    if args.prepare:
        REGISTRY.write_bytes(dump(result))
    elif REGISTRY.read_bytes()!=dump(result):
        raise ValueError("reviewed registry differs")
    rows=result["works"]
    print(len(rows),"Tier B variants,",sum(r["source_pages"] for r in rows if not r["pointed"]),"paired pages")
