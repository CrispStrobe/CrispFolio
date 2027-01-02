"""Historical translations transcribed by EIW, kept separate from Arabic rights."""
import csv
import hashlib
import io
import json
from pathlib import Path
import re
from lxml import html
from mirror_eiw import BASE, fetch, dump, sha

DETAILS = {
 'constitution-of-medina': ('Muir, William (1894), The Life of Mahomet, pp. 177–178 (abridged)', 'https://archive.org/details/lifeofmahometfro0000muir', 'Muir 1894', 'abridged'),
 'farewell-sermon': ('Lane-Poole, Stanley (1882), The Speeches & Table-Talk of the Prophet Mohammad, pp. xlviii–xlix (selection)', 'https://archive.org/details/speechestabletal00lane', 'Lane-Poole 1882', 'selection'),
 'banat-suad': ('Redhouse, J. W. (1881), Ka’b’s Poem of the Mantle, pp. 311–318', 'https://archive.org/details/arabianpoetryfo00clougoog', 'Redhouse 1881', 'complete translation of its recension'),
}

def tsv(rows):
    if len({k for k,_ in rows})!=len(rows): raise ValueError('duplicate refs')
    return ''.join(k+'\t'+' '.join(t.split())+'\n' for k,t in rows).encode()

def stage(cache, output):
    output.mkdir(parents=True,exist_ok=True)
    metadata=[]
    for slug,(credit,print_source,edition,extent) in DETAILS.items():
        local=cache/(slug+'.html')
        source=local.read_bytes() if local.exists() else fetch(BASE+'texts/'+slug)
        doc=html.fromstring(source)
        statement=' '.join(doc.text_content().split())
        if 'Public domain' not in statement or edition.split()[0].rstrip(',') not in statement:
            raise ValueError('rights or edition evidence missing '+slug)
        english=[]; arabic=[]; edges=[]
        if slug!='banat-suad':
            paras=doc.xpath('//section[contains(concat(" ",@class," ")," en ")]/p')
            expected=14 if slug=='constitution-of-medina' else 7
            if len(paras)!=expected: raise ValueError('unexpected paragraph count')
            english=[(str(i),x.text_content().strip()) for i,x in enumerate(paras,1)]
        else:
            if 'CC BY-NC-SA 4.0' not in statement or 'OpenITI' not in statement: raise ValueError('Arabic rights changed')
            for n,row in enumerate(doc.xpath('//div[@class="bil-row"]'),1):
                e,a=[x.text_content().strip() for x in row.xpath('./p')]
                m=re.match(r'^(\d+)\.\s*(.*)',e,re.S)
                en_ref=m[1] if m else None
                if m:
                    english.append((en_ref,re.sub(r'\s*\[This line is not in the Arabic recension shown here\.\]\s*$', '', m[2])))
                ar_ref=(en_ref or 'extra-'+str(n)) if re.search(r'[\u0621-\u064A]',a) else None
                if ar_ref: arabic.append((ar_ref,a))
                edges.append(dict(source_row=n,en=en_ref,ar=ar_ref,relation='source-paired-recension' if en_ref and ar_ref else 'unmatched'))
            if [k for k,_ in english]!=[str(i) for i in range(1,59)] or len(arabic)!=58 or sum(e['relation']=='unmatched' for e in edges)!=2:
                raise ValueError('poem row inventory changed')
        for lang,rows,licence in [('en',english,'LicenseRef-Public-Domain'),('ar',arabic,'CC-BY-NC-SA-4.0')]:
            if not rows: continue
            root=f'{slug}/{lang}'; b=tsv(rows)
            p=output/root/'readings.tsv';p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b)
            attribution=dict(work=slug,language=lang,licence=licence,credit=credit+'; Early Islamic Works transcription' if lang=='en' else 'OpenITI; Ibn Hishām, al-Sīra ed. al-Saqqā et al., vol. 2 pp. 503–513; EIW: reordered to match Redhouse, two typing errors corrected',source=BASE+'texts/'+slug,print_source=print_source if lang=='en' else 'https://openiti.org/documentation/',edition=edition if lang=='en' else 'EIW/OpenITI Ibn Hishām recension, EIW row order',extent=extent if lang=='en' else '58 displayed Arabic lines',source_sha256=sha(source),sha256=sha(b),bytes=len(b),passages=len(rows),quality='historical digital transcription; independent print collation pending')
            (p.parent/'attribution.json').write_bytes(dump(attribution));metadata.append(attribution)
        if edges:
            (output/slug/'alignment.json').write_bytes(dump(dict(source=BASE+'texts/'+slug,certainty='source-provided pairing of nonidentical recensions; not independently adjudicated',edges=edges)))
    (output/'receipt.json').write_bytes(dump(metadata))
    return metadata

if __name__=='__main__':
    import argparse
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('cache',type=Path);p.add_argument('output',type=Path); a=p.parse_args()
    print(json.dumps(stage(a.cache,a.output),ensure_ascii=False))
