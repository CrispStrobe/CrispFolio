"""Enumerate EIW OpenITI link leads; no automatic identity or licence clearance."""
from argparse import ArgumentParser
from collections import Counter, defaultdict
from pathlib import Path
from urllib.parse import urlsplit
import gzip
import json
import re


def audit(rows):
    leads = []
    by_uri = defaultdict(set)
    for work in rows:
        for link in work.get('links', []):
            url = urlsplit(link['url'])
            if url.netloc != 'raw.githubusercontent.com' or not url.path.startswith('/OpenITI/'):
                continue
            parts = url.path.split('/')
            name = parts[-1]
            if not re.fullmatch(r'\d{4}[^/]+\.[^.]+\.[^/]+', name):
                continue
            uri = '.'.join(name.split('.')[:2])
            by_uri[uri].add(work['id'])
            leads.append({'work_id':work['id'], 'eiw_title':work['title'],
                          'attestation':work.get('attestation'), 'link_label':link['label'],
                          'source_url':link['url'], 'openiti_work_uri':uri,
                          'openiti_version':name})
    for lead in leads:
        flags = ['edition-identity-review', 'licence-review', 'immutable-release-check']
        if len(by_uri[lead['openiti_work_uri']]) > 1:
            flags.append('shared-openiti-work-uri')
        if lead['openiti_work_uri']=='0385IbnNadim.Fihrist':
            flags.append('bibliographic-or-quotation-witness')
        if lead['openiti_work_uri']=='1408CabdSalamHarun.NawadirMakhtutat':
            flags.append('collection-or-excerpt-witness')
        label = lead['link_label'] + ' ' + (lead['attestation'] or '')
        if re.search(r'fragment|excerpt|quot[ea]|lost|attribut|inventor|mention|surviv|partial|uncertain', label, re.I):
            flags.append('indirect-or-uncertain-evidence')
        lead['review_flags'] = flags
        lead['state'] = 'candidate-only'
    return {'source':'Early Islamic Works (CC BY 4.0 metadata); linked texts separately licensed',
            'disclaimer':'A linked OpenITI work can contain a quotation or bibliographic reference rather than the named EIW work. Never ingest automatically.',
            'counts':{'links':len(leads),'eiw_works':len({x['work_id'] for x in leads}),
                      'openiti_work_uris':len(by_uri),'shared_uris':sum(len(v)>1 for v in by_uri.values()),
                      'flags':dict(Counter(f for x in leads for f in x['review_flags']))},
            'leads':sorted(leads,key=lambda x:(x['work_id'],x['openiti_version']))}


def main():
    parser=ArgumentParser(description=__doc__)
    parser.add_argument('works',type=Path)
    parser.add_argument('output',type=Path)
    args=parser.parse_args()
    with gzip.open(args.works,'rt') as f:
        result=audit(map(json.loads,f))
    args.output.write_text(json.dumps(result,ensure_ascii=False,sort_keys=True,separators=(',',':'))+'\n')
    print(json.dumps(result['counts']))


if __name__=='__main__':
    main()
