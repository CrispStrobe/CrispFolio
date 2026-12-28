#!/usr/bin/env python3
"""Verify exact source section IDs across independently pinned VN languages.

The old source cache contains `<slug>.xml` files read at --old-revision. The
receipt holds the old digest and path; no inference from translated headings,
paragraph counts or guessed lexical correspondence is accepted.
"""
import argparse
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from vetera_catalogue import HERE, NS, ID, LANG, digest
from publish_vetera_library import REGISTRY, alignment


def sections(raw, language):
    root=ET.fromstring(raw);body=root.find(NS+'text/'+NS+'body')
    if body is None:raise ValueError('missing TEI body')
    ids=[]
    for parent in body.iter(NS+'div'):
        for el in parent:
            if el.tag==NS+'div' and el.get('type') in ('edition','translation') and el.get(LANG)==language:
                ref=parent.get(ID)
                if not ref or ref in ids:raise ValueError('missing/duplicate section in old witness')
                ids.append(ref)
    if not ids:raise ValueError('old witness has no stable section IDs')
    return ids


def compare(reg,original,cache,old_revision):
    old={x['slug']:x for x in original['works']};rows=[]
    for row in reg['works']:
        if row['language']==row['original_language']:continue
        o=old[row['slug']];raw=(cache/(o['slug']+'.xml')).read_bytes()
        if len(raw)!=o['bytes'] or digest(raw)!=o['sha256']:raise ValueError('old witness digest mismatch '+o['slug'])
        result=alignment(sections(raw,o['language']),row['metadata']['section_ids'])
        rows.append(dict(slug=row['slug'],language=row['language'],original_language=o['language'],old_file=o['file'],
                         old_revision=old_revision,old_sha256=o['sha256'],new_sha256=row['metadata']['sha256'],
                         state='structural comparison',**result))
    return rows


def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--cache',type=Path,required=True);ap.add_argument('--old-revision',required=True);ap.add_argument('--output',type=Path,required=True);args=ap.parse_args()
    reg=json.loads(REGISTRY.read_text());old=json.loads((HERE/'vetera_novis_works.json').read_text());result=compare(reg,old,args.cache,args.old_revision)
    args.output.write_text(json.dumps({'checked':reg['checked'],'policy':'Exact section ID intersection against digest-verified older original. No lexical or sentence gold.','pairs':result},indent=2,ensure_ascii=False)+'\n')
    print(len(result),'pairs;',sum(len(r['shared']) for r in result),'exact section-ID matches;',sum(r['ordered'] for r in result),'with identical shared order')

if __name__=='__main__':main()
