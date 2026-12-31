#!/usr/bin/env python3
"""Compare the cleared English historical e-text to print OCR (not a gold score)."""
import argparse
import difflib
import json
from pathlib import Path
import re
from mirror_vn_replacements import REGISTRY, extract, canonical, sha

def compare(html, print_ocr):
    r=json.loads(REGISTRY.read_text())['works'][0]
    sections=extract(html)
    if sha(canonical(sections))!=r['body_sha256'] or sha(print_ocr)!=r['comparison']['ocr_sha256']:
        raise ValueError('Comparator or text hash changed')
    raw=print_ocr.decode()
    start=raw.index("In the beginning ' I invoke")
    end=raw.index('Amen and Amen.',start)+len('Amen and Amen.')
    def tokens(t):
        return re.findall(r'[a-z]+',re.sub(r'-\s*\n\s*','',t).lower())
    a=tokens(' '.join(p for s in sections for p in s))
    b=tokens(raw[start:end])
    m=difflib.SequenceMatcher(None,a,b,autojunk=False)
    result={'normalized_etext_tokens':len(a),'normalized_ocr_tokens':len(b),
            'sequence_matching_tokens':sum(block.size for block in m.get_matching_blocks()),
            'sequence_match_ratio':m.ratio()}
    if any(v!=r['comparison'][k] for k,v in result.items()):raise ValueError('Comparison receipt differs')
    return result

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('html',type=Path);p.add_argument('print_ocr',type=Path);a=p.parse_args()
    print(json.dumps(compare(a.html.read_bytes(),a.print_ocr.read_bytes()),indent=2))
