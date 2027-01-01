"""Frozen outside-pool addition-only method on further verse editions.

Independent of prior excerpt ranges and target editions, but displacement is
synthetic. Verse IDs are explicit reference compatibility, not sure bilingual
word/span gold. Reject-only lane is disabled after its transfer failures.
"""
import argparse
import json
from pathlib import Path

import benchmark_ces_blind_windows as prior
from benchmark_ces_lexical_residual import require
from benchmark_alibi_semantic_residual import MODEL_PINS, digest
from benchmark_alibi_leaf_corroboration import MINILM_PINS
from benchmark_semantic_window_expansion import development_receipt_digest, fixed_plans, prepare, frozen_policies, full_pool
from benchmark_verse_window_expansion import read_edition, excerpt, PINS as FIRST_PINS, GREEK, REVISION
from benchmark_window_expansion_refinement import report

PINS={GREEK:FIRST_PINS[GREEK],
 'Tyndale':('8a656638b0b12015d60090eb4f8d4f01e58af8e2','f710bb9ed199ce7f8f6f404bc921e84af416d746b137baf72d06137ea7a216f4'),
 'Darby':('6e5450042f2110729c3727264901b2deca3f46c6','5c5c723ecb1f475d5c73d6b50f5ad88209a0500e7e7bcbc1677cf812e00a4400'),
 'FreStapfer1889':('919c4d4a307cae9fec3fb3ef5568d61d376b3988','7ec55e9ca61d1c550237bfc97d5e29de7eb2c05f745a231a84c324dbb3813c70'),
 'GerElb1871':('cd494a5c96a388d4a9cd2dd1c632ad8b54c2ef9d','3321ae097f855875b4cfa7873934b2077a0d9280e217886b449ed496b55cc990'),
 'SpaRV1865':('0701594af94e978a1bf6d2fb1876ca02bf61d98d','68c65de84f8a13a740e89b8ab0995e80be9f812a3a1634746cfdc64cae25db83'),
}
WORKS={'Tyndale':('Mark',(8,9),(11,12)), 'Darby':('John',(10,11),(13,14)), 'FreStapfer1889':('Luke',(10,11),(14,15)), 'GerElb1871':('Matthew',(13,14),(18,19)), 'SpaRV1865':('Acts',(9,10),(13,14))}


def shifted_plans(records):
    p,extra=fixed_plans(records);by={(w,g,d,n):L for w,g,d,n,L in p};stress=[]
    for w,g,d,n,L in p:
        if n!='projected':continue
        r=records[w];center=L[0][1];panel=r['panels'][1-d];require(len(panel)>1,'No displaced window available')
        # Deterministic displacement independent of text/labels. Retain true
        # projected, far and foreign-only scenarios as controls.
        one=center+1 if center+1 in panel else center-1
        two=center+2 if center+2 in panel else center-2 if center-2 in panel else one
        decoy=[x for x in by[w,g,d,'mixed'] if x[0]!=w]
        a=[(w,one,k) for k in range(len(panel[one]))];b=[(w,two,k) for k in range(len(panel[two]))]
        stress.extend([(w,g,d,'projected',L),(w,g,d,'shifted_one',a),(w,g,d,'shifted_two_mixed',b+decoy),(w,g,d,'withheld',a),(w,g,d,'far',by[w,g,d,'far'])])
    return stress,extra


def main():
    p=argparse.ArgumentParser(description=__doc__)
    for k in ('source','alibi','e5','minilm','cache','guard','rescue','parent','refined'):p.add_argument(k,type=Path)
    p.add_argument('--threads',type=int,default=4);a=p.parse_args();gp,rp,gs,rs=frozen_policies(a)
    raw=a.parent.read_bytes();ref=a.refined.read_bytes();f=json.loads(raw);t=json.loads(ref)
    require(f['stage']=='development' and t['stage']=='development' and t['parentSha256']==development_receipt_digest(raw) and t['additionPolicy']==f['selected']['addition'] and f['guardSha256']==gs and f['rescueSha256']==rs and f['e5Pins']==MODEL_PINS and f['minilmPins']==MINILM_PINS,'Wrong frozen receipts')
    greek,gpin=read_edition(a.source,GREEK,PINS);records={};pins={GREEK:gpin};plan=[];extra=[]
    for w,(book,*spans) in WORKS.items():
        text,pin=read_edition(a.source,w,PINS);pins[w]=pin;pair={}
        for lo,hi in spans:pair[f'{w}:{book}:{lo}-{hi}']=excerpt(greek,text,book,lo,hi,{GREEK:gpin,w:pin})
        records.update(pair);pp,ee=shifted_plans(pair);plan.extend(pp);extra.extend(ee)
    cs,_,audit=prepare(records,plan,extra,a,gp,rp)
    print(json.dumps(dict(stage='qualification',sourceRevision=REVISION,sourcePins=pins,reference='same book/chapter/verse number; variant absence unknown; synthetic displacement',sourceLicense='StatResGNT CC BY 4.0; targets Public Domain per source metadata',coverage={w:r['counts'] for w,r in records.items()},parentSha256=development_receipt_digest(raw),refinedSha256=digest(ref),guardSha256=gs,rescueSha256=rs,e5Pins=MODEL_PINS,minilmPins=MINILM_PINS,additionPolicy=t['additionPolicy'],vetoPolicy=None,additionRestriction='post-collision outside original pool only',encodings=audit,report=report(cs,None,t['additionPolicy'],True),readerPromotion=False),indent=2))


if __name__=='__main__':main()
