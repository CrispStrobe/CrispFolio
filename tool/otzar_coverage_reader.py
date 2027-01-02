"""Reconcile discovery export paths with HF and actually generated direct reader offers.

Discovery HTML is an ephemeral input; publish only aggregate counts, never
the third party catalogue. None of the counts substitute for rights review.
"""
import argparse,json,collections
from pathlib import Path
from urllib.parse import unquote
from otzar_acquire import canonical,edition_source_paths,sha,dump
from otzar_edition_audit import title_links

def classify(path,remote,direct,held):
    if path in held:return "held"
    if path in remote:return "exact HF catalog"
    if path in direct:return "direct reader only"
    return "unreconciled"

def run(page,books_raw,repo,catalog,hf_revision,github_revision):
    links=title_links(page.decode());books=json.loads(books_raw)["books"]
    generated={}
    for p in (repo/"packages/folio_import/lib/src/works").glob("*.g.dart"):
        for line in p.open():
            fields=line.rstrip("\n").split("\t")
            if len(fields)>8:generated[fields[0]]=fields[6]
    holds={r["reader_id"]:r for r in json.loads((repo/"tool/judaica_rights_holds.json").read_bytes())["items"]}
    direct=set();held=set()
    for data in holds.values():
        if data["kind"]=="direct":held.add(unquote(data["path"]))
        if data.get("legacy_catalog_source"):held.add(canonical(data["legacy_catalog_source"]))
    for p in (repo/"tool").glob("sefaria_*_works.json"):
        for w in json.loads(p.read_bytes()).get("works",[]):
            if not isinstance(w,dict) or "collection" not in w:continue
            reader_id=w["collection"]+"."+str(w.get("id",w.get("work_id","")))
            if reader_id not in generated or reader_id in holds:continue
            for f in w.get("files",{}).values():
                path=f.get("path","")
                if path and path in generated[reader_id]:direct.add(unquote(path))
            if w.get("source_url"):direct.update(edition_source_paths(w))
    remote=set()
    sources={x["id"]:x for x in map(json.loads,(catalog/"sources.jsonl").open())}
    for v in map(json.loads,(catalog/"variants.jsonl").open()):
        paths=edition_source_paths(v)
        s=sources.get(v["id"].rsplit("/",1)[0],{})
        if v.get("rights_hold") or s.get("rights_hold") or s.get("rights",{}).get("pass") is False:
            held.update(paths)
        else:remote.update(paths)
    counts=collections.defaultdict(collections.Counter)
    titles=collections.defaultdict(set)
    for b in books:
        if b["title"] not in links or b["versionTitle"]=="merged":continue
        p=canonical(b["json_url"])
        if not p:raise ValueError("unexpected official export path")
        category=b["categories"][0];status=classify(p,remote,direct,held)
        counts[category][status]+=1; titles[status].add(b["title"])
    totals=sum(counts.values(),collections.Counter())
    all_titles=set.union(*titles.values())
    active=titles["exact HF catalog"]|titles["direct reader only"]
    return dict(schema=1,discovery_sha256=sha(page),export_index_sha256=sha(books_raw),hf_revision=hf_revision,github_revision=github_revision,
        discovery_targets=len(links),matched_titles=len(all_titles),source_version_records=sum(totals.values()),category_counts={k:dict(v) for k,v in sorted(counts.items())},
        totals=dict(totals),distinct_titles_with_active_exact_path=len(active),distinct_titles_without_active_exact_path=len(all_titles-active),
        note="Exact source-path classification, not a title completeness or licence proof. A mirrored path is not necessarily a reader offer. Held paths take precedence; direct reader count verifies generated feed inclusion. Unreconciled versions may be duplicates, unknown-rights, unavailable, or accessible through a different witness.")

if __name__=="__main__":
    p=argparse.ArgumentParser()
    for k in ("page","books","repo","catalog","output"):p.add_argument("--"+k,type=Path,required=True)
    p.add_argument("--hf-revision",required=True);p.add_argument("--github-revision",required=True)
    a=p.parse_args();d=run(a.page.read_bytes(),a.books.read_bytes(),a.repo,a.catalog,a.hf_revision,a.github_revision)
    a.output.write_bytes(dump(d));print(json.dumps(d["totals"],indent=2));print({k:d[k] for k in ("matched_titles","distinct_titles_with_active_exact_path","distinct_titles_without_active_exact_path")})
