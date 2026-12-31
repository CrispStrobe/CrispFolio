"""Generate reader rows only after verified immutable HF readback."""
import hashlib, json, re, runpy
from pathlib import Path
ROOT=Path(__file__).resolve().parent
COLLECTIONS={"otzar-etext-a","otzar-etext-b","otzar-dicta"}
BATCHES=("otzar","otzar_followup","otzar_alternatives","tc_dicta_ocr","otzar_rabbinic","otzar_thought","otzar_recursive","otzar_section","otzar_biur","otzar_gap","otzar_next","otzar_radak","otzar_historical","otzar_licensed","otzar_tosefta","otzar_beeri","otzar_beeri_odf","otzar_commentary_recovery","otzar_commentary_followup")
def rows(collection,root=ROOT):
    if collection not in COLLECTIONS:raise ValueError("unknown Otzar collection")
    rights=runpy.run_path(str(ROOT/"judaica_rights_holds.py"))
    held=rights["holds"](root)
    seen=set()
    for batch in BATCHES:
        receipt=root/(batch+"_revision.json")
        if not receipt.exists():continue
        reg=(root/(batch+"_editions.json")).read_bytes()
        pin=json.loads(receipt.read_text())
        if pin.get("registry_sha256")!=hashlib.sha256(reg).hexdigest() or not re.fullmatch(r"[a-f0-9]{40}",pin.get("revision","")):
            raise ValueError("invalid publication receipt")
        records=json.loads(reg)["works"]
        if pin.get("verified_files")!=len(records)+6:raise ValueError("incomplete publication receipt")
        for r in records:
            if r["id"] in seen:raise ValueError("duplicate Otzar edition across published batches")
            seen.add(r["id"])
        yield from batch_rows(collection,records,pin,held,rights["pinned_held"])

def batch_rows(collection,records,pin,held=None,is_held=None):
    for r in records:
        if r.get("reader_registered"):continue
        typ="otzar-dicta" if r["provider"]=="dicta" else "otzar-etext-"+r["tier"].lower()
        if typ!=collection:continue
        if is_held and is_held(held,collection+"."+r["id"],r):continue
        point=r["pointing"];total=point["hebrew_script_words"]
        ocr=r["provider"]=="sefaria" and bool(re.search(r"\bOCR\b",r.get("version_notes",""),re.I))
        quality="ocr" if ocr else r["quality"]
        pointing="source-supplied OCR; not independently reviewed" if ocr else r["pointing_provenance"]
        description=f"{r['scope']} Quality: {quality}; niqqud: {pointing}. "
        if total:description+=f"Vowel-marked Hebrew-script words: {point['marked_vowel_words']}/{total} ({100*point['marked_vowel_words']/total:.2f}%)."
        if r["provider"]=="dicta":description+=f" {r['source_pages']} source pages; generated marks are not reference gold."
        edition=r["version"]+(" · "+("pointed" if r["pointed"] else "unpointed") if r["provider"]=="dicta" else "")
        fields=[collection+"."+r["id"],r["language"],str(max(1,round(r["bytes"]/1000))),r["author_name"],r.get("reader_title",r["title"]),edition,
                "|".join((r["path"],pin["revision"],r["sha256"])),r["licence"],r["credit"],"plain","","",r["categories"][0],description,r["source_url"]]
        cells=[re.sub(r"[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+"," ",str(c)).strip() for c in fields]
        if "'''" in "\t".join(cells):raise ValueError("unsafe index content")
        yield cells
