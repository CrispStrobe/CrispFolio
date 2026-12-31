"""Verify the immutable independent release and generate reader rows and links."""
import argparse
import json
from pathlib import Path
import re
import sys
import urllib.request
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from mirror_neoplatonic_witnesses import PREFIX, REGISTRY, Q, record, sha
from vn_legacy_holds import HOLDS

PIN = HERE / 'neoplatonic_revision.json'
DEST = HERE.parent / 'packages/folio_import/lib/src/neoplatonic_links.g.dart'
BASE = 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
REV = re.compile(r'[0-9a-f]{40}\Z')
IDS = {
    'elements': 'elements-taylor', 'timaeus': 'timaeus-taylor',
    'alcibiades': 'alcibiades-taylor', 'cratylus': 'cratylus-taylor',
    'creuzer-1822-wroot': 'elements-creuzer',
    'bardenhewer-1882-wroot-la': 'causis-la',
    'bardenhewer-1882-wroot-ar': 'causis-ar',
}


def key(r):
    return IDS[r['source_id'] if r['parser'] == 'wroot' else r['parser']]


def verify(raw, read):
    if read(f'audit/{PREFIX}-{sha(raw)}.json') != raw:
        raise ValueError('independent release audit mismatch')
    tables = {}
    for name in ('authors', 'works', 'sources', 'variants', 'manifest'):
        path = 'manifest.jsonl' if name == 'manifest' else 'catalog/' + name + '.jsonl'
        index = {}
        for line in read(path).splitlines():
            if line.strip():
                item = json.loads(line)
                if item['id'] in index:
                    raise ValueError('duplicate index key in ' + name)
                index[item['id']] = item
        tables[name] = index
    seen = set()
    for r in json.loads(raw)['works']:
        rec = record(r)
        s, v = rec['sources'], rec['variants']
        a = tables['authors'].get(rec['authors']['id'])
        w = tables['works'].get(rec['works']['id'])
        if not a or not w or w['author'] != a['id']:
            raise ValueError('missing or inconsistent catalogue parents')
        if key(r) in seen or v['id'] in {h[0] for h in HOLDS.values()}:
            raise ValueError('duplicate or held edition')
        seen.add(key(r))
        expected = dict(id=v['id'], author=a, work=w, source=s,
                        variant={k:x for k,x in v.items() if k not in ('author','work','source')})
        if (tables['variants'].get(v['id']) != v or tables['sources'].get(s['id']) != s
                or tables['manifest'].get(v['id']) != expected):
            raise ValueError('catalogue or manifest mismatch: ' + v['id'])
        payload = read(v['path'])
        if len(payload) != v['bytes'] or sha(payload) != v['sha256']:
            raise ValueError('HF payload mismatch: ' + v['id'])
        xml = ET.fromstring(payload)
        if xml.find(Q('text')).get('{http://www.w3.org/XML/1998/namespace}lang') != v['language']:
            raise ValueError('TEI language mismatch')
    if seen != set(IDS.values()):
        raise ValueError('incomplete independent edition set')
    return len(seen)


def rows(root=HERE):
    pin = root / PIN.name
    if not pin.exists():
        return
    raw = (root / REGISTRY.name).read_bytes()
    p = json.loads(pin.read_bytes())
    if p.get('registry_sha256') != sha(raw) or not REV.fullmatch(p.get('hf_revision','')):
        raise ValueError('independent edition pin mismatch')
    for r in json.loads(raw)['works']:
        v = record(r)['variants']
        if v['licence'] not in ('LicenseRef-Public-Domain','CC-BY-4.0'):
            raise ValueError('unexpected independent edition licence')
        scope = r['scope']
        if key(r) == 'elements-creuzer':
            scope = ('Selected Greek propositions. Proofs 12, 57 and 171 are incomplete in this digital source. '
                     'The reader preserves the supplied lemmas, proofs and print locations.')
        cells = ['neoplatonic.' + key(r), v['language'], max(1, round(v['bytes']/1000)),
                 r['author'], r['work_title'], r['title'].split(' — ')[-1],
                 '|'.join((v['path'],p['hf_revision'],v['sha256'])), v['licence'], v['credit'],
                 'plain','','','',scope,r['source_url']]
        yield [re.sub(r'\s+',' ',str(c)).strip() for c in cells]


def link_rows(reg, alignment):
    """Emit only reviewed relationships, keeping the section and paragraph views distinct."""
    crat = next(w for w in reg['works'] if key(w) == 'cratylus-taylor')
    if alignment['right']['sha256'] != crat['sha256']:
        raise ValueError('Taylor extract changed')
    links = []
    def add(a, x, b, y, kind):
        links.append((a,str(x),b,str(y),kind))
    a = reg['alignment']
    for n in a['elements']['propositions']:
        add('elements-creuzer',n,'elements-taylor',n,'proposition')
    for n in a['arabic_latin']['propositions']:
        add('causis-ar',n,'causis-la',n,'proposition')
    for link in a['reception']['links']:
        for kind in ('primary','compare'):
            for n in link[kind]:
                if n not in a['elements']['propositions'] or link['ldc'] not in a['arabic_latin']['propositions']:
                    raise ValueError('unavailable reception endpoint')
                for src in ('causis-ar','causis-la'):
                    add(src,link['ldc'],'elements-creuzer',n,kind)
    section_edges = set()
    for pair in alignment['pairs']:
        if not pair.get('evidence') or not pair['left'] or not pair['right']:
            raise ValueError('incomplete excerpt correspondence')
        for left in pair['left']:
            for right in pair['right']:
                if left in alignment['abstentions']['left'] or right in alignment['abstentions']['right']:
                    raise ValueError('abstained passage linked')
                add(alignment['left']['id'],left,'cratylus-taylor',right,'excerpt')
                section = alignment['section_view']['refs'][left]
                # Multiple paragraphs of a single chapter can share one excerpt.
                if (section, right) not in section_edges:
                    add(alignment['section_view']['id'],section,'cratylus-taylor',right,'excerpt')
                    section_edges.add((section, right))
    if len(set(links)) != len(links):
        raise ValueError('duplicate correspondence')
    return "// Generated by tool/neoplatonic_index.py. Source and target references are edition-specific.\n\nconst neoplatonicRows = r'''\n" + '\n'.join('\t'.join(row) for row in links) + "\n''';\n"


def cratylus_refs(greek, alignment, pin):
    left = alignment['left']
    if sha(greek) != left['sha256']:
        raise ValueError('Greek commentary digest mismatch')
    root = ET.fromstring(greek)
    refs = {}
    wanted = {ref for pair in alignment['pairs'] for ref in pair['left']}
    for div in root.findall('.//'+Q('body')+'/'+Q('div')):
        head = div.findtext(Q('head'),'')
        if head != 'Caput '+str(div.get('n')):
            continue
        for i, _ in enumerate(div.findall(Q('div')+'/'+Q('p')),1):
            ref = f"{div.get('n')}.{i}"
            if ref in wanted:
                refs[ref] = div.attrib['{http://www.w3.org/XML/1998/namespace}id']
    if set(refs) != wanted:
        raise ValueError('Greek section lookup incomplete')
    alignment['section_view'] = dict(id='vetera-commentaries-a.proclus-in-platonis-cratylum-grc',refs=refs)
    alignment['right'].update(reader_id='neoplatonic.cratylus-taylor',revision=pin['hf_revision'],
                              publication='Verified HF payload, catalogue and manifest',
                              refs='Numbered Taylor paragraphs and separate notes.N references')
    return alignment


def continuation_data():
    from verify_creuzer_variants import SUPPLEMENT, PAGES, digest, line_map, print_lines
    layout = line_map()
    supplements = json.loads(SUPPLEMENT.read_bytes())['continuations']
    if [r['proposition'] for r in supplements] != list(PAGES):
        raise ValueError('unexpected continuation set')
    lines = ["// Generated from tool/creuzer_continuations.json by tool/neoplatonic_index.py.",
             "// Public-domain Creuzer 1822 print, independently transcribed by CrispFolio.",
             "const creuzerNotes = <String, (String, String, String)>{"]
    for row in supplements:
        n = row['proposition']
        if (row['page'],row['leaf']) != PAGES[n] or digest(row['text']) != row['text_sha256']:
            raise ValueError('incorrect print continuation')
        lines.append(f"  '{n}': (")
        lines.append(f"    '{row['base_text_sha256']}',")
        spans = print_lines(row['text'], layout[str(n)]['supplement'])
        if {s['page'] for s in spans} != {row['page']}:
            raise ValueError('incorrect supplement page')
        citation = f"p. {row['page']}, ll. {spans[0]['line']}–{spans[-1]['line']}"
        lines.append(f"    '{citation}',")
        lines.append("    " + json.dumps(row['text'],ensure_ascii=False) + ",")
        lines.append("  ),")
    return "\n".join(lines+["};",""])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--revision',required=True)
    opt = parser.parse_args()
    if not REV.fullmatch(opt.revision):
        raise ValueError('immutable HF revision required')
    def read(rev,path):
        request = urllib.request.Request(BASE+rev+'/'+path,headers={'User-Agent':'CrispFolio independent reader check'})
        with urllib.request.urlopen(request,timeout=120) as res:
            return res.read()
    raw = REGISTRY.read_bytes()
    count = verify(raw,lambda path:read(opt.revision,path))
    pin = dict(hf_revision=opt.revision,registry_sha256=sha(raw))
    if PIN.exists() and json.loads(PIN.read_bytes()) != pin:
        raise ValueError('existing immutable release pin differs')
    path = HERE/'vn_taylor_alignment.json'
    alignment = json.loads(path.read_bytes())
    original = next(o for o in json.loads((HERE/'vetera_novis_works.json').read_bytes())['works']
                    if o['slug']=='proclus-in-platonis-cratylum' and o['language']=='grc')
    greek = read(alignment['left']['revision'],original['file'])
    alignment = cratylus_refs(greek,alignment,pin)
    data = link_rows(json.loads(raw),alignment)
    path.write_text(json.dumps(alignment,ensure_ascii=False,indent=2)+'\n')
    DEST.write_text(data)
    DEST.with_name('creuzer_notes.g.dart').write_text(continuation_data())
    PIN.write_text(json.dumps(pin,indent=2)+'\n')
    print('Verified',count,'independent editions at',opt.revision)


if __name__ == '__main__':
    main()
