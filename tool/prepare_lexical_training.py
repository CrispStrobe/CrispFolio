"""Additional lexical-only training from already examined, pinned sources.

Reproduce previous audited preparers rather than scrape new sources or infer
pairs from the model. Output text stays local; the public receipt is hashes,
source credits, and selection metadata only. Excludes all new test works.
"""
import argparse
import json
from pathlib import Path
from benchmark_tatoeba_retrieval import digest,json_bytes
from prepare_alcorpus_paragraph_splits import prepare as prepare_paragraph
from prepare_natural_boundary_panels import prepare as prepare_natural
from prepare_causis_benchmark import read_chapters,REVISION,SHA

ROOT=Path(__file__).parent.parent/'docs'/'benchmarks'
PARAGRAPH={'development':('alcabitius-prior','alcabitius'),
 'qualification':('plants-prior','nicolaus'), 'chapter-confirmation':('albumasar-prior','albumasar'),
 'meteorology-confirmation':('meteorology-prior','aristotle')}
NATURAL={'zahel-elections':('zahel-prior','zahel'),'albat-stars':('albat-prior','albat')}


def pairs(data):
    a,b=data['ar'],data['la'];by={str(r['ref']):r for r in b}
    if len(by)!=len(b) or len(a)!=len(b) or {str(r['ref']) for r in a}!=set(by):raise ValueError('Non-unique aligned training references')
    return [dict(ref=str(r['ref']),ar=' '.join(r['windows']),la=' '.join(by[str(r['ref'])]['windows'])) for r in a]


def prepare(source):
    out={};audits={}
    for stage,(name,author) in PARAGRAPH.items():
        _,u,a=prepare_paragraph(source,stage);rows=pairs(json.loads(u))
        out[name]=dict(author=author,rows=rows)
        audits[name]=dict(author=author,units=len(rows),referenceType=a['referenceType'],source=a['work'],
              sourceUnitsSha256=digest(u),referenceIds=a['referenceIds'],witnessSha256=a['witnessSha256'],editionCredits=a['editionCredits'])
    for stage,(name,author) in NATURAL.items():
        _,u,a=prepare_natural(source,stage);rows=pairs(json.loads(u));out[name]=dict(author=author,rows=rows)
        if a['natural'] or len(a['referenceEdges'])!=len(rows):raise ValueError('Unexpected prior chapter alignment')
        audits[name]=dict(author=author,units=len(rows),referenceType=a['referenceType'],source=a['work'],
              sourceUnitsSha256=digest(u),referenceIds=[r['ref'] for r in rows],witnesses=a['witnesses'])
    # The source has a known genuine split of chapter IV. Merge only the
    # two independently recorded Latin constituents for lexical training.
    a=read_chapters(source/'alcorpus-ps-aris-caus.ar.xml','ar');b=read_chapters(source/'alcorpus-ps-aris-caus.la.xml','la')
    by={r['ref']:r for r in b};by['4']={**by['4'],'windows':by['4']['windows']+by.pop('4b')['windows']}
    rows=pairs(dict(ar=a,la=list(by.values())));out['causis-prior']=dict(author='ps-aristotle',rows=rows)
    audits['causis-prior']=dict(author='ps-aristotle',units=len(rows),source='alcorpus-ps-aris-caus',
        referenceType='Known chapter correspondence; Latin 4 and 4b joined for lexical training only',referenceIds=[r['ref'] for r in rows],
        witnessSha256=SHA,sourceUnitsSha256=digest(json_bytes(dict(ar=a,la=b))))
    data=json_bytes(out)
    return data,dict(source='Arabic and Latin Corpus v0.4.0',doi='10.5281/zenodo.21065898',licence='CC-BY-SA-4.0',
        mirrorRevision=REVISION,unitsSha256=digest(data),totalUnits=sum(len(x['rows']) for x in out.values()),works=audits)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('sources',type=Path);p.add_argument('output',type=Path)
    a=p.parse_args();u,r=prepare(a.sources);a.output.write_bytes(u);print(json.dumps(r,indent=2))

if __name__=='__main__':main()
