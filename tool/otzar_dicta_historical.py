"""Edition-specific historical Dicta fallback for unresolved Otzar commentary gaps.

Acquire the paired text files, not facsimiles or OCR HTML. The historical
print labels and exact manifest grant are pinned; machine niqqud is not gold.
"""
from argparse import ArgumentParser
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import json,re
from otzar_acquire import (DICTA_GRANT, DICTA_MANIFEST, dicta_payload, dump, get,
                           bare, pair_info, safe_pages, sha)
from otzar_publish import validate, verify_bytes
from tc_dicta_ocr import README_SHA, MANIFEST_SHA, release

# Explicit historical authors and print variants, reviewed against original
# release manifest. Separate page-addressed editions, not inferred daf links.
TARGETS = {
    "chidusheiharimbavabatra":("yitzchak-meir-rotenberg-alter","Yitzchak Meir Rothenberg Alter","chiddushei-harim-on-bava-batra",1880),
    "chidusheiharimbavakamma":("yitzchak-meir-rotenberg-alter","Yitzchak Meir Rothenberg Alter","chiddushei-harim-on-bava-kamma",1880),
    "chidusheiharimbavametzia":("yitzchak-meir-rotenberg-alter","Yitzchak Meir Rothenberg Alter","chiddushei-harim-on-bava-metzia",1880),
    "chidusheiharimgittin":("yitzchak-meir-rotenberg-alter","Yitzchak Meir Rothenberg Alter","chiddushei-harim-on-gittin",1877),
    "chidusheiharimketubot":("yitzchak-meir-rotenberg-alter","Yitzchak Meir Rothenberg Alter","chiddushei-harim-on-ketubot",1877),
    "chidusheiharimkiddushin":("yitzchak-meir-rotenberg-alter","Yitzchak Meir Rothenberg Alter","chiddushei-harim-on-kiddushin",1875),
    "chidusheiharimshevuot":("yitzchak-meir-rotenberg-alter","Yitzchak Meir Rothenberg Alter","chiddushei-harim-on-shevuot",1877),
    "yamshelshlomobeitzah":("solomon-luria","Solomon Luria","yam-shel-shelomoh-on-beitzah",1861),
    "yamshelshlomochullin":("solomon-luria","Solomon Luria","yam-shel-shelomoh-on-chullin",1861),
    "yamshelshlomogittin":("solomon-luria","Solomon Luria","yam-shel-shelomoh-on-gittin",1861),
    "yamshelshlomoketubot":("solomon-luria","Solomon Luria","yam-shel-shelomoh-on-ketubot",1861),
    "yamshelshlomokiddushin":("solomon-luria","Solomon Luria","yam-shel-shelomoh-on-kiddushin",1861),
    "yamshelshlomoyevamot":("solomon-luria","Solomon Luria","yam-shel-shelomoh-on-yevamot",1862),
    "tzlachberakhot":("ezekiel-landau","Ezekiel Landau","tziyyun-lenefesh-chayyah-on-berakhot",1828),
    "tzlachbeitzah":("ezekiel-landau","Ezekiel Landau","tziyyun-lenefesh-chayyah-on-beitzah",1857),
    "tzlachpesachim":("ezekiel-landau","Ezekiel Landau","tziyyun-lenefesh-chayyah-on-pesachim",1856),
    "rimigashbavabatra":("joseph-ibn-migash","Joseph ibn Migash","chiddushei-ri-migash-on-bava-batra",1884),
    "rimigashshevuot":("joseph-ibn-migash","Joseph ibn Migash","chiddushei-ri-migash-on-shevuot",1826),
    "reahketubot":("aaron-halevi","Aaron ha-Levi of Barcelona","chiddushei-haraah-on-ketubot",1923),
    "maharamchalavapesachim":("moses-halava","Moses Halava","chiddushei-maharam-halava-on-pesachim",1873),
    "noamyerushalamimoed":("joshua-isaac-shapira","Joshua Isaac Shapira","noam-yerushalmi-moed",1869),
    "noamyerushalaminashim":("joshua-isaac-shapira","Joshua Isaac Shapira","noam-yerushalmi-nashim",1869),
    "noamyerushalaminezikin":("joshua-isaac-shapira","Joshua Isaac Shapira","noam-yerushalmi-nezikin",1869),
    "noamyerushalamizeraim":("joshua-isaac-shapira","Joshua Isaac Shapira","noam-yerushalmi-zeraim",1869),
}
AUTHORS = {
    "yitzchak-meir-rotenberg-alter":"Rabbi Yitzchak Meir Alter (Rotenberg) of Gur",
    "solomon-luria":"Solomon Luria",
    "ezekiel-landau":"Rabbi Yechezkel HaLevi Landau (the Noda BiYehuda)",
    "joseph-ibn-migash":"Yosef ben Meir haLevi Even Migash",
    "aaron-halevi":"Rabbi Aharon HaLevi (the Ra'ah)",
    "moses-halava":"Rabbi Moshe Chalava",
    "joshua-isaac-shapira":"Rabbi Yehoshua Eizik Shapira (Reb Eisel Charif)",
}

def build_pair(record, archives, targets=TARGETS, authors=AUTHORS, partial=None):
    book=record["fileName"]
    author,name,work,year=targets[book]
    if (record["authorEnglish"]!=authors[author] or record["printYear"]!=year
        or not record["displayName"] or not record["printLocationEnglish"]):
        raise ValueError("reviewed manifest identity changed")
    pages=[safe_pages(raw,book,pointed) for raw,pointed in zip(archives,(False,True),strict=True)]
    full_pages=pages
    if partial is not None:
        # A partial witness may only retain the reviewed same-number pages
        # whose Hebrew letters agree. Require exact full inventories and losses.
        expected_full,expected_omitted=partial
        if [sorted(p) for p in pages]!=expected_full:
            raise ValueError("reviewed partial archive inventory changed")
        shared=set(pages[0])&set(pages[1])
        retained=sorted(n for n in shared if bare(pages[0][n])==bare(pages[1][n]))
        if [sorted(set(p)-set(retained)) for p in pages]!=expected_omitted:
            raise ValueError("reviewed partial exclusions changed")
        pages=[{n:p[n] for n in retained} for p in pages]
    info=pair_info(*pages)
    if info["equal_hebrew_letter_pages"]!=info["source_pages"]:
        raise ValueError("Hebrew letters differ across pointed/plain pages")
    rows=[]
    for raw,source_pages,pointed,key,form in zip(archives,pages,(False,True),("textFileURL","nikudMetegFileURL"),("plain","pointed"),strict=True):
        url=record[key]
        suffix="nikud_meteg_files" if pointed else "text_files"
        if url!=f"https://files.dicta.org.il/library-1-0/{book}/{book}__{suffix}.zip":
            raise ValueError("unexpected source archive identity")
        sid=f"dicta-{book}-{year}"
        variant=f"he-{form}-json"
        title=record["displayNameEnglish"]
        place=record["printLocationEnglish"]
        scope=(f"Historical print, {place} {year}; {info['source_pages']} supplied page IDs; "
               f"{len(info['missing_page_numbers'])} missing numeric IDs. "
               "OCR transcription, not independently proofread; no claim of print completeness or daf alignment. "
               "Machine vocalization is not reference gold.")
        r=dict(provider="dicta",provider_id=book,pointed=pointed,id=f"dicta-{book}-{form}",
               author=author,author_name=name,work=work,source_id=sid,variant=variant,title=title,
               heTitle=record["displayName"],language="he",licence="CC-BY-SA-4.0",tier="B",
               version=f"{place}, {year}; Dicta OCR",source_url=url,source_archive_sha256=sha(raw),
               source_archive_bytes=len(raw),rights_evidence=DICTA_GRANT,rights_manifest=DICTA_MANIFEST,
               edition_review=f"Dicta explicitly identifies {record['authorEnglish']}, {title}, {place} {year}; pinned CC BY-SA 4.0 text grant; no image or OCR HTML.",
               categories=[record["categoryEnglish"],record["subcategoryEnglish"]],quality="ocr",
               pointing_provenance="machine-generated" if pointed else "unpointed OCR source",
               credit=f"{name}; {title}; {place} {year}; Dicta – Israel Center for Text Analysis; CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/); {url}; converted to page-indexed JSON.",
               scope=scope,path=f"authors/{author}/works/{work}/{sid}/{variant}.json",**info)
        if partial is not None:
            full=sorted(full_pages[int(pointed)])
            keep=sorted(source_pages)
            excluded=sorted(set(full)-set(keep))
            r["dicta_page_selection"]=dict(archive_page_ids=full,retained_page_ids=keep,excluded_page_ids=excluded)
            r["scope"]+=(" Partial matched witness: retained only same-number Hebrew-letter-matching pages; "
                          f"plain exclusions {partial[1][0]}, pointed exclusions {partial[1][1]}.")
        payload,pointing=dicta_payload(r,raw)
        n=sum(bool(t.strip()) for t in source_pages.values())
        if pointing["hebrew_script_words"]<1000 or n<5:
            raise ValueError("insubstantial OCR witness")
        if pointed and pointing["marked_vowel_words"]<pointing["hebrew_script_words"]*0.7:
            raise ValueError("unexpectedly sparse pointed layer")
        # No unreviewed replacement/control codepoints in supplied text.
        if any(re.search(r"[\ufffd\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f]", t) for t in source_pages.values()):
            raise ValueError("invalid replacement/control character")
        r.update(bytes=len(payload),sha256=sha(payload),pointing=pointing,
                 nonempty_segments=n,empty_segments=max(source_pages)-n)
        validate(r);verify_bytes(r,payload)
        rows.append((r,payload))
    return rows

def stage(manifest,output,cache,registry,audit,remote_catalog=None,targets=TARGETS,authors=AUTHORS,partials=None):
    partials=partials or {}
    records=[r for r in manifest if r["fileName"] in targets]
    if len(records)!=len(targets) or {r["fileName"] for r in records}!=set(targets):
        raise ValueError("incomplete or ambiguous review inventory")
    cache.mkdir(parents=True,exist_ok=True)
    known_ids=set();known_hashes=set();known_urls=set()
    if remote_catalog:
        for row in map(json.loads,remote_catalog.open()):
            known_ids.add(row["id"]);known_hashes.add(row["sha256"]);known_urls.add(row.get("source_url"))
    def obtain(record):
        book=record["fileName"]
        try:
            archives=[]
            for key in ("textFileURL","nikudMetegFileURL"):
                path=cache/(book+"-"+key+".zip")
                if not path.exists():
                    path.write_bytes(get(record[key],"files.dicta.org.il"))
                archives.append(path.read_bytes())
            pair=build_pair(record,archives,targets,authors,partials.get(book))
            return record,pair,None
        except Exception as e:
            return record,[],str(e)[:300]
    rows=[];decisions=[]
    with ThreadPoolExecutor(max_workers=5) as pool:
        for record,pair,error in pool.map(obtain,records):
            book=record["fileName"]
            if not error and any(f"{r['author']}/{r['work']}/{r['source_id']}/{r['variant']}" in known_ids or r["sha256"] in known_hashes or r["source_url"] in known_urls for r,_ in pair):
                error="existing exact variant or payload digest"
            decision=dict(provider_id=book,title=record["displayNameEnglish"],edition_year=record["printYear"])
            if error:decision.update(status="held",reason=error)
            else:
                for r,raw in pair:
                    known_hashes.add(r["sha256"]);known_urls.add(r["source_url"])
                    p=output/r["path"];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw);rows.append(r)
                decision.update(status="staged",source_pages=pair[0][0]["source_pages"],missing_page_numbers=pair[0][0]["missing_page_numbers"])
            decisions.append(decision)
            print(book,decision["status"],error or pair[0][0]["source_pages"],flush=True)
            registry.write_bytes(dump(dict(schema=1,works=rows)))
            audit.write_bytes(dump(dict(schema=1,manifest_sha256=MANIFEST_SHA,decisions=decisions)))
    return rows

if __name__=="__main__":
    p=ArgumentParser()
    for k in ("output","cache","registry","audit"):p.add_argument("--"+k,type=Path,required=True)
    p.add_argument("--catalog",type=Path)
    p.add_argument("--manifest",type=Path)
    a=p.parse_args()
    grant=release(DICTA_GRANT,README_SHA,None)
    if b"https://creativecommons.org/licenses/by-sa/4.0/" not in grant:raise ValueError("Dicta licence missing")
    manifest=json.loads(release(DICTA_MANIFEST,MANIFEST_SHA,a.manifest))
    stage(manifest,a.output,a.cache,a.registry,a.audit,a.catalog)
