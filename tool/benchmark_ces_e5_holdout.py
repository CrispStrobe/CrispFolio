"""Replay frozen E5 rejection policies on three independent CES witness pairs."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path

from benchmark_ces_lexical_residual import FRESH, PINS, REVISION, read_work
from benchmark_natural_boundary_gold import (
    candidates, fallback_report, gate_report, load, truth,
)
from confirm_ces_lexical_full import CONFIRM_PINS, WORK

LIMIT = 96
MAX_WORDS = 96
DECOYS = dict(zip(FRESH, ('JaneEyre', WORK, 'VoyageAuCentreDeLaTerre')))
POLICY_SOURCE = Path(__file__).with_name('ari06_natural_boundary_receipt.json')


def prepare(source, out):
    inputs, gold, witnesses, clipped_inputs = {}, {}, {}, {}
    for work in dict.fromkeys((*FRESH, *DECOYS.values())):
        editions, groups, hashes = read_work(source, work, PINS | CONFIRM_PINS)
        witnesses.update(hashes)
        for lang, sentences in zip(('en', 'fr'), editions):
            key = f'{work}:{lang}'
            words = [text.split() for text in sentences[:LIMIT]]
            clipped_inputs[key] = sum(len(tokens) > MAX_WORDS for tokens in words)
            views = [' '.join(tokens[:MAX_WORDS]) for tokens in words]
            inputs[key] = {'rows': [{'source': text, 'target': text} for text in views]}
        if work not in FRESH:
            continue
        clipped = []
        for original in groups:
            units = tuple(tuple(i for i in side if i < LIMIT) for side in original)
            if not any(units):
                continue
            status = ('absent' if not all(original) else
                      'covered' if original == units else 'partial' if all(units) else 'unknown')
            clipped.append(dict(units=units, status=status))
        gold[work] = dict(groups=clipped, decoy=DECOYS[work])

    out.mkdir(parents=True, exist_ok=True)
    raw = json.dumps(dict(revision=REVISION, pairs=inputs), ensure_ascii=False).encode()
    (out / 'inputs.json').write_bytes(raw)
    (out / 'gold.json').write_text(json.dumps(dict(
        revision=REVISION, inputs_sha256=hashlib.sha256(raw).hexdigest(),
        witnesses=witnesses, works=gold, clipped_inputs=clipped_inputs,
    ), indent=2) + '\n')


def measure(out):
    panels, gold, vectors = load(out)
    policy_raw = POLICY_SOURCE.read_bytes()
    policies = json.loads(policy_raw)['results']
    per_work = {}
    for work, record in gold.items():
        groups = record['groups']
        decoy = record['decoy']
        rows = []
        for axis in (0, 1):
            labels = truth(groups, axis)
            for scenario, roster in (
                ('present', [decoy, work]),
                ('focused_decoy', [decoy]),
            ):
                rows.extend(candidates(panels, work, axis, roster, labels, scenario))
        per_work[work] = dict(
            focused_decoy=decoy,
            groups=dict(Counter(group['status'] for group in groups)),
            closed_splits=sum(group['status'] == 'covered' and
                              any(len(side) > 1 for side in group['units']) for group in groups),
            gate=gate_report(rows, policies['gate_policy']),
            **fallback_report(rows, policies['fallback_policy']),
        )
    provenance = json.loads((out / 'gold.json').read_bytes())
    print(json.dumps(dict(
        revision=provenance['revision'], units_per_side=LIMIT, max_words=MAX_WORDS,
        clipped_inputs=provenance['clipped_inputs'],
        policy_sha256=hashlib.sha256(policy_raw).hexdigest(),
        input_sha256=provenance['inputs_sha256'], vector_sha256=vectors,
        witnesses=provenance['witnesses'], results=per_work,
    ), indent=2))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Pinned CES dat/novels directory')
    parser.add_argument('output', type=Path, help='Local-only input and vector directory')
    parser.add_argument('--score', action='store_true', help='Score the existing E5 vector cache')
    args = parser.parse_args()
    if args.score:
        measure(args.output)
    else:
        prepare(args.source, args.output)
