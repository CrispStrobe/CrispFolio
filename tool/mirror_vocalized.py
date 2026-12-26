#!/usr/bin/env python3
"""Verify edition-level Arabic and Hebrew witnesses, then atomically merge HF catalog."""
import argparse
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
import hashlib
import io
import json
import os
from pathlib import Path
import tempfile
from urllib.request import urlopen, Request
from zipfile import ZipFile

from build_hf_catalog import Catalog, add_sefaria
from mirror_medieval_texts import TABLES, load_jsonl, jsonl
from mirror_sefaria_vocalized import verified

ROOT = Path(__file__).parent
ARABIC = ROOT / "arabic_vocalized_works.json"
HEBREW = ROOT / "sefaria_vocalized_works.json"
REPO = "cstr/crispfolio-sources"


def sha(data):
    return hashlib.sha256(data).hexdigest()


def fetch(url):
    with urlopen(Request(url, headers={"User-Agent": "CrispFolio vocalized corpus mirror/1.0"}), timeout=180) as response:
        return response.read()


def verify(row, data):
    if len(data) != row["bytes"] or sha(data) != row["sha256"]:
        raise ValueError("edition changed: " + row["file"])
    if row["language"] == "he":
        verified(row, data)
    elif row["licence"] not in ("LicenseRef-Public-Domain", "CC-BY-4.0", "LicenseRef-Tanzil-Verbatim"):
        raise ValueError("uncleared Arabic edition")


def add_arabic(c, registry):
    for w in registry["works"]:
        aid, wid, sid, vid = (w[k] for k in ("author_id", "work_id", "source_id", "variant_id"))
        data = (Path(c.out)/w["file"]).read_bytes()
        verify(w, data)
        c.add_author(aid, w["author"])
        c.add_work(aid, wid, w["title"])
        c.add_source(aid, wid, sid, dict(title=w["edition_title"], licence=w["licence"],
                     credit=w["credit"], url=w["source_url"], notes=w["notes"],
                     quality=w["quality"], collection="arabic-vocalized"))
        c.add_variant(aid, wid, sid, vid, dict(path=w["file"], language="ar", format=w["format"],
                      licence=w["licence"], credit=w["credit"], bytes=len(data), sha256=sha(data),
                      quality=w["quality"], notes=w["notes"], source_url=w["source_url"]))


def acquire(ar, he, output, local=False):
    rows = ar["works"] + he["works"]
    assert len({r["file"] for r in rows}) == len(rows)
    def write(row, raw):
        verify(row, raw)
        path = output / row["file"]
        if path.exists() and path.read_bytes() != raw:
            raise ValueError("local collision " + row["file"])
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(raw)
    if local:
        for row in rows:
            verify(row, (output/row["file"]).read_bytes())
        return
    books = [r for r in ar["works"] if r["source_id"] == "ebible-van-dyck"]
    with ZipFile(io.BytesIO(fetch(books[0]["source_url"]))) as z:
        rights = z.read("arb-vd_about.htm")
        vpl = z.read("arb-vd_vpl.txt")
    if b"public domain" not in rights.lower():
        raise ValueError("Van Dyck rights statement changed")
    if sha(vpl) != ar["source_archives"]["van_dyck_vpl_sha256"]:
        raise ValueError("Van Dyck VPL changed")
    slices = defaultdict(list)
    for line in vpl.splitlines(keepends=True):
        slices[line.split(b" ",1)[0].decode()].append(line)
    assert len(books) == len(slices) == 66
    for row in books:
        write(row,b"".join(slices[row["work_id"].split("-")[-1].upper()]))
    nahw = next(r for r in ar["works"] if r["source_id"] == "nahw-ai")
    raw = fetch(nahw["source_url"])
    if sha(raw) != ar["source_archives"]["nahw_parquet_sha256"]:
        raise ValueError("Nahw pinned parquet changed")
    import pyarrow.parquet as pq
    table = pq.read_table(io.BytesIO(raw), columns=["transcription","sentence","speaker_id"])
    data = "".join(json.dumps({"row":i,**row},ensure_ascii=False)+"\n"
                   for i,row in enumerate(table.to_pylist())).encode()
    write(nahw, data)
    quran = next(r for r in ar["works"] if r["source_id"] == "tanzil-simple")
    write(quran,fetch(quran["source_url"]))
    old_paths = {'authors/yonah-of-gerona/works/sha-arei-teshuvah/sefaria-vocalized/he-json.json', 'authors/kalonymus-kalman-shapira/works/bnei-machshava-tova/sefaria-vocalized/he-json.json', 'authors/rashi/works/rashi-on-jonah/sefaria-vocalized/he-json.json', 'authors/apocrypha/works/the-wisdom-of-solomon/sefaria-vocalized/he-json.json', 'authors/rashi/works/rashi-on-amos/sefaria-vocalized/he-json.json', 'authors/moshe-chaim-luzzatto/works/mesillat-yesharim/sefaria-vocalized/he-json.json', 'authors/saadia-gaon/works/sefer-hamitzvot-of-rasag/sefaria-vocalized/he-json.json', 'authors/mordechai-leiner/works/mei-hashiloach/sefaria-vocalized/he-json.json', 'authors/jewish-liturgy/works/pesach-haggadah/sefaria-vocalized/he-json.json', 'authors/hayyim-ibn-attar/works/or-hachaim-on-leviticus/sefaria-vocalized/he-json.json', 'authors/bahya-ibn-paquda/works/duties-of-the-heart/sefaria-vocalized/he-json.json', 'authors/obadiah-sforno/works/sforno-on-deuteronomy/sefaria-vocalized/he-json.json', 'authors/midrash/works/sifrei-devarim/sefaria-vocalized/he-json.json', 'authors/sefer-hachinukh/works/sefer-hachinukh/sefaria-vocalized/he-json.json', 'authors/midrash/works/pirkei-derabbi-eliezer/sefaria-vocalized/he-json.json', 'authors/david-kimhi/works/radak-on-genesis/sefaria-vocalized/he-json.json', 'authors/solomon-ibn-gabirol/works/keter-malkhut/sefaria-vocalized/he-json.json', 'authors/rashi/works/rashi-on-job/sefaria-vocalized/he-json.json', 'authors/nahmanides/works/ramban-on-genesis/sefaria-vocalized/he-json.json', 'authors/solomon-ibn-gabirol/works/azharot-of-solomon-ibn-gabirol/sefaria-vocalized/he-json.json', 'authors/solomon-ephraim-luntschitz/works/kli-yakar-on-exodus/sefaria-vocalized/he-json.json'}
    def get_he(row):
        if row["file"] in old_paths:
            raw = fetch("https://huggingface.co/datasets/" + REPO + "/resolve/2e6d641fd030eb4ae9c2b1310571420bce3fb36f/" + row["file"])
            verified(row,raw)
        else:
            raw = fetch(row["source_url"])
            verified(row,raw,json.loads(fetch(row["rights"]["api"])))
        write(row,raw)
    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(get_he,he["works"]))


def merge(c, tables, manifest):
    for table in TABLES:
        for key,row in getattr(c,table).items():
            if key in tables[table] and table in ("sources","variants") and tables[table][key] != row:
                prior=tables[table][key]
                # Older publication stored null for the export commit; retain
                # its exact catalog record rather than replacing it.
                if not (table == "sources" and row.get("source") == "sefaria-vocalized"
                        and prior.get("sefaria_export_commit") is None
                        and {**row,"sefaria_export_commit":None} == prior):
                    raise ValueError("catalog collision " + key)
            tables[table].setdefault(key,row)
    for key,v in c.variants.items():
        a,w,s = (v[k] for k in ("author","work","source"))
        nested = dict(id=key,author=tables["authors"][a],work=tables["works"][f"{a}/{w}"],
                      source=tables["sources"][f"{a}/{w}/{s}"],
                      variant={k:x for k,x in v.items() if k not in ("author","work","source")})
        if key in manifest and manifest[key] != nested:
            raise ValueError("manifest collision " + key)
        manifest[key] = nested


def publish(ar,he,out,historical=None):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    token = os.environ["HF_TOKEN"]
    api = HfApi(token=token)
    revision = api.repo_info(REPO,repo_type="dataset",revision="main").sha
    existing = set(api.list_repo_files(REPO,repo_type="dataset",revision=revision))
    def remote(path,rev=revision):
        return Path(hf_hub_download(REPO,path,repo_type="dataset",revision=rev,token=token)).read_bytes()
    ops = []
    def add(path,data,replace=False):
        if path in existing:
            if remote(path) == data: return
            if not replace: raise ValueError("refusing replacement " + path)
        ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=data))
    c = Catalog(str(out))
    add_arabic(c,ar)
    add_sefaria(c,he)
    if historical is not None:
        from mirror_historical_islamic import add_historical, rows as historical_rows, HISTORICAL
        add_historical(c,historical)
        extra = historical_rows(historical)
    else:
        extra = []
    tables = {t:load_jsonl(remote(f"catalog/{t}.jsonl")) for t in TABLES}
    manifest = load_jsonl(remote("manifest.jsonl"))
    merge(c,tables,manifest)
    for row in ar["works"] + he["works"]:
        add(row["file"],(out/row["file"]).read_bytes())
    for row in extra:
        add(row["path"],(out/row["path"]).read_bytes())
    registries = (ARABIC,HEBREW) + ((HISTORICAL,) if historical is not None else ())
    for reg in registries:
        data = reg.read_bytes()
        name = "audit/" + reg.name
        if name in existing and remote(name) != data:
            # Only replace an edition registry if every preceding record is unchanged.
            prior,current = json.loads(remote(name)),json.loads(data)
            if reg not in (ARABIC,HEBREW):
                raise ValueError("historical registry changed; use a new version")
            before = {r["file"]:r for r in prior["works"]}
            after = {r["file"]:r for r in current["works"]}
            if any(after.get(k)!=v for k,v in before.items()):
                raise ValueError("registry collision "+name)
        add(name,data,replace=True)
    catalogs = {f"catalog/{t}.jsonl":rows for t,rows in tables.items()}
    catalogs["manifest.jsonl"] = manifest
    for path,rows in catalogs.items():
        add(path,jsonl(rows),replace=True)
    if ops:
        result = api.create_commit(repo_id=REPO,repo_type="dataset",revision="main",
                                   parent_commit=revision,operations=ops,
                                   commit_message="Add vocalized Arabic and Hebrew editions")
        revision = result.oid
    for row in ar["works"]+he["works"]:
        verify(row,remote(row["file"],revision))
    for path,rows in catalogs.items():
        if load_jsonl(remote(path,revision)) != rows: raise ValueError("catalog mismatch "+path)
    if historical is not None:
        from mirror_historical_islamic import verify as verify_historical
        for row in extra:
            verify_historical(row,remote(row["path"],revision))
    for reg in registries:
        if remote("audit/"+reg.name,revision)!=reg.read_bytes():raise ValueError("registry mismatch")
    print("Verified HF revision:",revision,flush=True)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"],"a") as f:
            print(f"Verified {len(ar['works'])} Arabic + {len(he['works'])} Hebrew files at {revision}",file=f)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--local",action="store_true")
    p.add_argument("--publish",action="store_true")
    p.add_argument("--historical",action="store_true")
    args=p.parse_args()
    ar,he=(json.loads(p.read_bytes()) for p in (ARABIC,HEBREW))
    acquire(ar,he,args.output,args.local)
    c=Catalog(str(args.output))
    add_arabic(c,ar)
    add_sefaria(c,he)
    print("Verified",len(c.variants),"editions",flush=True)
    historical = None
    if args.historical:
        from mirror_historical_islamic import HISTORICAL, acquire as acquire_historical, add_historical
        historical=json.loads(HISTORICAL.read_bytes())
        acquire_historical(historical,args.output,args.local)
        add_historical(c,historical)
        print("Verified",len(c.variants),"total variants",flush=True)
    if args.publish:publish(ar,he,args.output,historical)

if __name__=="__main__":
    main()
