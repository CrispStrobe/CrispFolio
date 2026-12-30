"""Non-reproducing independent collation evidence for RBT Latin reading tracks.

Compares normalized Latin words from separately obtained witnesses. No reference
text is included in the output or copied into the published RBT derivative.
A high match rate is not proof of completeness or exact manuscript collation.
"""
import argparse
from difflib import SequenceMatcher
import hashlib
import json
from pathlib import Path
import re
import unicodedata
from xml.etree import ElementTree as ET

from mirror_scholarly_etexts import NS, XML_LANG, xml


def tokens(text):
    text = unicodedata.normalize('NFKD', text.casefold().replace('æ', 'ae')
                                .replace('œ', 'oe').replace('j', 'i').replace('v', 'u'))
    return re.findall('[a-z]+', ''.join(c for c in text if not unicodedata.combining(c)))


def tracks(reference, source):
    r = xml(reference, 'rbt')
    s = xml(source, 'rbt')
    rb = r.find(NS+'text/'+NS+'body')
    sb = s.find(NS+'text/'+NS+'body')
    if rb is None or sb is None:
        raise ValueError('missing TEI body')
    rnodes=[]
    def visit(x, in_p=False):
        if x.tag==NS+'note':
            return
        in_p=in_p or x.tag==NS+'p'
        if x.tag==NS+'w' and in_p:
            rnodes.append(''.join(x.itertext()))
        else:
            for child in x:
                visit(child,in_p)
    visit(rb)
    snodes=[]
    for x in sb.iter():
        if x.get(XML_LANG)!='la':
            continue
        if x.tag==NS+'seg' and x.get('type')=='source':
            snodes.append(''.join(x.itertext()))
        elif x.tag==NS+'div' and x.get('type')=='reading-text':
            snodes.extend(''.join(p.itertext()) for p in x.findall(NS+'p'))
    return tokens(' '.join(rnodes)), tokens(' '.join(snodes))


def compare(reference, source):
    a,b=tracks(reference,source)
    if not a or not b:
        raise ValueError('empty collation track')
    matches=SequenceMatcher(None,a,b,autojunk=False).get_matching_blocks()
    total=sum(x.size for x in matches)
    gaps=[]
    pa=pb=ps=0
    for m in matches:
        ga,gb=m.a-pa-ps,m.b-pb-ps
        if max(ga,gb)>=20:
            gaps.append(dict(reference_offset=pa+ps,source_offset=pb+ps,
                             reference_words=ga,source_words=gb))
        pa,pb,ps=m
    return dict(reference_sha256=hashlib.sha256(reference).hexdigest(),
                source_sha256=hashlib.sha256(source).hexdigest(),
                reference_words=len(a),source_words=len(b),matched_words=total,
                reference_match_fraction=total/len(a),source_match_fraction=total/len(b),
                large_gaps=gaps)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('reference',type=Path)
    parser.add_argument('source',type=Path)
    args=parser.parse_args()
    print(json.dumps(compare(args.reference.read_bytes(),args.source.read_bytes()),indent=2))


if __name__=='__main__':
    main()
