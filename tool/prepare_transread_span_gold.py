"""Prepare two local-only, fixed TransRead literary sentence gold panels.

Inputs are the exact reviewed CES files from the pinned repository revision.
No external payload is included or fetched. The underlying editions are
historical PD; annotations/database are CC BY-SA 4.0 (retain attribution).
Never infer absence merely from an out-of-panel or missing counterpart.
"""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from semantic_span_gold_eval import require
from span_prediction_input import manifest, verify_gold

REPOSITORY = 'https://github.com/fyvo/TransReadAlignments'
REVISION = '12efc3bab7667da6a2757bf14d4025452a1bc31f'
# Prefixes of each side independently; deliberately small null-containing
# diagnostic samples, not random representative literary/Latin/Arabic data.
PANELS = {
    'development': dict(title='JaneEyre', work='Charlotte Brontë: Jane Eyre',
                        translator='Noëmi Lesbazeilles-Souvestre', limit=32,
                        editions=('PG1260 Brontë 1847', 'PG16235 Lesbazeilles-Souvestre 1854 translation'),
                        files=((182094, '91e15a69a2bc382ae7b6c24703049c2c0fd93aa74a15c8affb3121925721d277'),
                               (185412, 'b7d85139b5cda2b101905381ffeb208b0aeaf6ff75e3fc255215b35729d8acb0'),
                               (7974, '95e2d89010cf42dde0e1b24c79e4177396161268d47b842f159afa43bca19c2c'))),
    'qualification': dict(title='VoyageAuCentreDeLaTerre', work='Jules Verne: Voyage au centre de la Terre',
                          translator='Frederick Amadeus Malleson', limit=64,
                          editions=('PG3748 Malleson 1877 translation', 'PG4791 Verne 1864'),
                          files=((489419, '451db4e613c68e93afff9c876822a771c0265efbf1005b9ae7e1f200a27c5c61'),
                                 (468837, 'f5d75e834354fa2381562353c152fccc46f2304592f966b4f4fcaddf8d92bb0b'),
                                 (31445, 'b5b3bbdf0967696122f7be86e22f46cc037ac160dba8492b419ffbd6116c164f'))),
}


def checked(path, expected):
    size, digest = expected
    require(path.stat().st_size == size, f'Wrong edition size: {path.name}')
    raw = path.read_bytes()
    require(hashlib.sha256(raw).hexdigest() == digest, f'Wrong edition digest: {path.name}')
    return ET.fromstring(raw)


def sentences(root):
    units = {}
    require(root.tag == 'text', 'Wrong tokenized text root')
    for sentence in root.iter('s'):
        ident = sentence.get('id')
        require(bool(ident) and ident not in units and len(sentence) > 0, 'Invalid sentence ID')
        require(all(w.tag == 'w' and w.text and len(w) == 0 for w in sentence), 'Invalid token sequence')
        units[ident] = ' '.join(w.text for w in sentence)
    require(bool(units), 'Empty text')
    return units


def gold_links(root, documents, limit):
    """CES groups are correspondences, not automatically Cartesian sure edges.

    Positive 1:1 edges are sure. Multi-unit groups yield possible-only edges.
    Count explicit one-sided groups as absent. At a clipped boundary, a
    positive partial group is partial; a wholly outside match is unknown.
    Require all cut sentence IDs covered exactly once by the reviewed groups.
    """
    require(root.tag == 'cesAlign', 'Invalid alignment root')
    selected = [list(d)[:limit] for d in documents]
    selected_sets = [set(d) for d in selected]
    statuses = [{k: 'unknown' for k in s} for s in selected]
    seen = [set(), set()]
    sure, possible = [], []
    for link in root.iter('link'):
        parts = link.get('xtargets', '').split(';')
        require(len(parts) == 2, 'Invalid CES link')
        groups = [part.split() for part in parts]
        require(any(groups), 'Empty CES link')
        filtered = []
        for i, group in enumerate(groups):
            require(len(set(group)) == len(group) and not seen[i].intersection(group) and
                    all(k in documents[i] for k in group), 'Overlapping or unknown CES sentence')
            seen[i].update(group)
            filtered.append([k for k in group if k in selected_sets[i]])
        for i, group in enumerate(filtered):
            for k in group:
                opposite = groups[1-i]
                if not opposite:
                    statuses[i][k] = 'absent'
                elif filtered[1-i]:
                    statuses[i][k] = 'covered' if len(filtered[1-i]) == len(opposite) else 'partial'
        edges = [[a, b] for a in filtered[0] for b in filtered[1]]
        (sure if all(len(g) == 1 for g in groups) else possible).extend(edges)
    require(all(set(doc) == seen[i] for i, doc in enumerate(documents)), 'Incomplete CES review coverage')
    return selected, statuses, sure, possible


def prepare(panel, directory):
    spec = PANELS[panel]
    title = spec['title']
    filenames = [f'cut_{title}_{lang}.xml' for lang in ('en', 'fr')] + [f'{title}_sent_align_en-fr.xml']
    roots = [checked(directory / name, digest) for name, digest in zip(filenames, spec['files'])]
    require(roots[2].get('fromDoc') == f'{title}_en.xml' and roots[2].get('toDoc') == f'{title}_fr.xml', 'CES edition mismatch')
    documents = [sentences(r) for r in roots[:2]]
    selected, statuses, sure, possible = gold_links(roots[2], documents, spec['limit'])
    source = {'schema': 'span-input-v1'}
    # Distinct coordinate IDs on each side. The predictor receives only text.
    ids = [{k: f'{lang}-{i}' for i, k in enumerate(keys)} for lang, keys in zip(('en', 'fr'), selected)]
    for i, (side, lang) in enumerate((('source', 'en'), ('target', 'fr'))):
        source[side] = dict(edition=spec['editions'][i], language=lang, licence='Public domain underlying text; CC BY-SA 4.0 corpus',
                            revision=f'{REVISION}:{spec["files"][i][1]}',
                            units=[dict(id=ids[i][k], text=documents[i][k]) for k in selected[i]])
    raw = json.dumps(source, ensure_ascii=False, indent=2).encode('utf-8')
    identity = manifest(raw)
    gold = dict(schema='span-gold-v1', work=spec['work'], translator=spec['translator'], split=panel,
                annotationSource=f'{REPOSITORY}/tree/{REVISION}/dat/novels/{title}_EN-FR (Xu and Yvon 2016)',
                annotationRevision=f'{REVISION}:{spec["files"][2][1]}', annotationLicence='CC BY-SA 4.0',
                reviewScope='exhaustive-within-reviewed-units',
                sure=[[ids[0][a], ids[1][b]] for a, b in sure],
                possible=[[ids[0][a], ids[1][b]] for a, b in possible])
    for i, side in enumerate(('source', 'target')):
        gold[side] = {k: v for k, v in identity[side].items() if k != 'unitIds'}
        gold[side]['units'] = [dict(id=ids[i][k], status=statuses[i][k]) for k in selected[i]]
    verify_gold(identity, gold)
    return raw, gold


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('panel', choices=PANELS)
    parser.add_argument('directory', type=Path, help='Local directory containing the three exact CES XML files')
    parser.add_argument('out', type=Path, help='Local scratch output directory outside store assets')
    args = parser.parse_args()
    raw, gold = prepare(args.panel, args.directory)
    args.out.mkdir(parents=True, exist_ok=True)
    with (args.out / 'input.json').open('xb') as f:
        f.write(raw)
    with (args.out / 'gold.json').open('x', encoding='utf-8') as f:
        json.dump(gold, f, ensure_ascii=False, indent=2)


if __name__ == '__main__':
    main()
