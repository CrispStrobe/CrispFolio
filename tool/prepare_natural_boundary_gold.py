"""Local-only TransRead experiment; encoder inputs contain no CES labels.

Xu & Yvon (LREC 2016), annotations CC BY-SA 4.0. Underlying edition
provenance is documented separately. Do not redistribute prepared payloads.
"""
import argparse
import hashlib
import json
from pathlib import Path

from prepare_transread_span_gold import PANELS, REVISION, checked, sentences
from semantic_span_gold_eval import require

# Fixed prefix independently on each side, not cropped to gold boundaries.
# Full CES files are checked before slicing. French-only Verne is a decoy;
# its modern English translation is neither used nor distributed.
SPECS = {
    'JaneEyre': ('development', 64, PANELS['development']['files']),
    'VoyageAuCentreDeLaTerre': ('development', 64, PANELS['qualification']['files']),
    'Emma': ('qualification', 96, (
        (191487, '05de815e860990598b6846f4ac72eea61eb2ad42c399ec6a845942057f870e93'),
        (133842, '424e629c6e2575c5e2f02894fcf9c5686d1227f5ff2002fe66a95097b2096e01'),
        (7320, '10305458a98f3ef2d77f4ca24c49a5e733532e3a51f4ffebc76fbccf44e90cf5'),
    )),
    'LesTravailleursDeLaMer': ('qualification', 96, (
        (263708, 'eecce4ec2aaa62fbd89ccbc582ecba46bc8e4f0c205c867d49b7cb5e663cc079'),
        (228505, '7e8a63caccafaa478af29a68a9fd186220a166196aeead284a09e531e8cfb262'),
        (15922, '89fe7b961a093861638d7eb37dd1b1804db7957f7721a1428fea95124a8bc764'),
    )),
}
CONFIRMATION = {'AlicesAdventuresInWonderland': ('confirmation', 64, (
    (645779, '5055d94603c99269b80b043fd84cc34fbf16e77a43a1cf32490e873fdf0799e1'),
    (657506, 'f397fd5160d17da82f7d2aa5f8ad8c0ad8ea7637a975e29b59d5d8d85a007c5f'),
    (33493, '45d43292d1c0c4f4f721d46afd4c724654bb9f9bca8c47519874df92f4f7e01d'),
))}
DECOY = 'VingtMilleLieuesSousLesMers'
DECOY_FILE = (547877, 'fe8dec43cb788168114c597da7d4be42baa46fea90288dc89a802e8374852e6d')


def groups(root, docs, limit):
    """Keep exact natural groups, one-sided nulls and clipped/unknown apart."""
    positions = [{key: i for i, key in enumerate(doc)} for doc in docs]
    seen = [set(), set()]
    result = []
    for link in root.iter('link'):
        sides = link.get('xtargets', '').split(';')
        require(len(sides) == 2 and any(sides), 'Invalid CES group')
        full = []
        for side, keys in enumerate(sides):
            ids = keys.split()
            require(len(ids) == len(set(ids)) and not seen[side].intersection(ids), 'Overlapping CES ids')
            require(all(key in positions[side] for key in ids), 'Unknown CES id')
            seen[side].update(ids)
            full.append([positions[side][key] for key in ids])
        require(any(full), 'Empty CES group')
        clipped = [[i for i in side if i < limit] for side in full]
        if any(clipped):
            status = ('absent' if not all(full) else
                      'covered' if full == clipped else 'partial' if all(clipped) else 'unknown')
            result.append(dict(units=clipped, status=status))
    require(all(set(doc) == seen[i] for i, doc in enumerate(docs)), 'Incomplete CES coverage')
    return result


def prepare(source, output, confirmation=False):
    data = {'revision': REVISION, 'pairs': {}}
    gold = {'revision': REVISION, 'works': {}}
    for work, (split, limit, hashes) in (CONFIRMATION if confirmation else SPECS).items():
        directory = source / f'{work}_EN-FR'
        docs = [sentences(checked(directory / f'cut_{work}_{lang}.xml', spec))
                for lang, spec in zip(('en', 'fr'), hashes[:2])]
        root = checked(directory / f'{work}_sent_align_en-fr.xml', hashes[2])
        require(root.tag == 'cesAlign' and root.get('fromDoc') == f'{work}_en.xml'
                and root.get('toDoc') == f'{work}_fr.xml', 'CES edition mismatch')
        gold['works'][work] = dict(split=split, groups=groups(root, docs, limit))
        for lang, doc in zip(('en', 'fr'), docs):
            # Each record repeats one sentence; it does not reveal counterpart,
            # annotation order, absence or group size to the encoder.
            data['pairs'][f'{work}:{lang}'] = {'rows': [dict(source=t, target=t)
                                                        for t in list(doc.values())[:limit]]}
    if not confirmation:
        decoy = sentences(checked(source / f'{DECOY}_EN-FR' / f'cut_{DECOY}_fr.xml', DECOY_FILE))
        data['pairs'][f'{DECOY}:fr'] = {'rows': [dict(source=t, target=t)
                                                 for t in list(decoy.values())[:64]]}
    output.mkdir(parents=True, exist_ok=True)
    raw = json.dumps(data, ensure_ascii=False, indent=2).encode()
    (output / 'inputs.json').write_bytes(raw)
    gold['inputs_sha256'] = hashlib.sha256(raw).hexdigest()
    (output / 'gold.json').write_text(json.dumps(gold, indent=2) + '\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Pinned dat/novels directory')
    parser.add_argument('output', type=Path, help='Local-only output directory')
    parser.add_argument('--confirmation', action='store_true')
    args = parser.parse_args()
    prepare(args.source, args.output, args.confirmation)
