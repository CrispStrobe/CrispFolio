"""Compare licensed digilibLT originals with annotated Textor derivatives.

Compare complete ordered normalized readings. A second comparison removes only
explicit numeric/Stephanus labels in Textor, not numbers in prose. Retain the
unfiltered counts and number of labels removed; agreement is not accuracy.
"""
import re
import xml.etree.ElementTree as ET
from compare_textor_mgh import pages, selected, NS
from compare_textor_continuous import align

def compare(reference, textor):
    def tokens(raw):
        p,_,_=pages(raw)
        return [t for ts in p.values() for t in ts]
    a,b=tokens(reference),tokens(textor)
    raw=align(a,b)
    root=ET.fromstring(textor)
    labels=0
    for body in selected(root):
        for el in body.iter(NS+'label'):
            if len(el)==0 and re.fullmatch(r'\s*\d+[A-Ea-e]?\s*',el.text or ''):
                labels+=1
                el.text=' '
    c=tokens(ET.tostring(root,encoding='utf-8'))
    reading=align(a,c)
    return dict(raw=raw,labels_removed=labels,reading=reading,
        ref_agreement=1-reading.get('changed_ref',0)/reading['ref_tokens'],
        textor_agreement=1-reading.get('changed_textor',0)/reading['textor_tokens'])
