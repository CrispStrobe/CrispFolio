"""Reproducible, text-only extraction from explicitly licensed historical source pages."""
from lxml import html
import re
def extract(provider, raw):
    d=html.fromstring(raw)
    if provider=='wiki-rendered':
        chunks=d.xpath('//*[contains(concat(" ",normalize-space(@class)," ")," prp-pages-output ")]')
        if not chunks: raise ValueError('missing Wikisource ProofreadPage text')
        # Preserve text, edition footnotes, and paragraph breaks. Remove navigation page numbers.
        for chunk in chunks:
            for n in chunk.xpath('.//*[contains(concat(" ",normalize-space(@class)," ")," pagenum ") or contains(concat(" ",normalize-space(@class)," ")," ws-pagenum ") or contains(concat(" ",normalize-space(@class)," ")," mw-editsection ")]'):
                n.drop_tree()
        blocks=[' '.join(el.text_content().split()) for c in chunks for el in c if el.text_content().strip()]
    elif provider=='adfontes':
        txt=d.text_content().lower()
        if 'license: public domain' not in txt or 'baeumker, 1916' not in txt: raise ValueError('explicit historical edition/PD statement missing')
        blocks=[]
        for el in d.xpath('//article//*[@id and starts-with(@id,"la-s") and (self::p or self::h2)]'):
            if el.tag=='h2':
                for a in el.xpath('.//a|.//button'):a.drop_tree()
            s=' '.join(el.text_content().split())
            if s: blocks.append(s)
    else: raise ValueError('unsupported extraction')
    result=('\n\n'.join(blocks)+'\n').encode()
    if len(result)<1000: raise ValueError('unexpectedly short extraction')
    return result
