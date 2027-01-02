"""Bind independent gold to exact, label-free ordered model input.

The manifest output has no passage text. This helper checks identifiers and
segmentation only, not whether an annotation is correct or appropriately
licensed. Run it before prediction on each separately reviewed excerpt.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct

from semantic_span_gold_eval import require, validate_gold

PREFIX = b'crispfolio-span-segmentation-v1\n'
MAX_BYTES = 8388608
MAX_UNITS = 256
EDITION_FIELDS = {'edition', 'language', 'licence', 'revision'}


def segmentation_digest(units):
    require(isinstance(units, list) and 0 < len(units) <= MAX_UNITS, 'Invalid unit count')
    h = hashlib.sha256(PREFIX)
    ids = set()
    for unit in units:
        require(isinstance(unit, dict) and set(unit) == {'id', 'text'}, 'Unexpected unit fields')
        for field in ('id', 'text'):
            value = unit[field]
            require(isinstance(value, str) and bool(value.strip()), 'Empty or invalid unit field')
            encoded = value.encode('utf-8', errors='strict')
            require(len(encoded) <= MAX_BYTES, 'Unit field byte budget exceeded')
            h.update(struct.pack('>I', len(encoded)))
            h.update(encoded)
        require(unit['id'] not in ids, 'Duplicate unit ID')
        ids.add(unit['id'])
    return h.hexdigest()


def manifest(raw):
    require(len(raw) <= MAX_BYTES, 'Input byte budget exceeded')
    data = json.loads(raw.decode('utf-8', errors='strict'))
    require(isinstance(data, dict) and set(data) == {'schema', 'source', 'target'} and
            data['schema'] == 'span-input-v1', 'Invalid label-free input schema')
    result = {'schema': 'span-input-identity-v1', 'inputSha256': hashlib.sha256(raw).hexdigest()}
    for name in ('source', 'target'):
        side = data[name]
        require(isinstance(side, dict) and set(side) == EDITION_FIELDS | {'units'}, 'Unexpected side fields')
        for field in EDITION_FIELDS:
            require(isinstance(side[field], str) and bool(side[field].strip()), 'Empty edition field')
        result[name] = {field: side[field] for field in sorted(EDITION_FIELDS)}
        result[name].update(segmentationSha256=segmentation_digest(side['units']),
                            unitIds=[u['id'] for u in side['units']])
    return result


def verify_gold(identity, gold):
    validate_gold(gold)
    for name in ('source', 'target'):
        expected = identity[name]
        observed = gold[name]
        for field in EDITION_FIELDS | {'segmentationSha256'}:
            require(expected[field] == observed[field], f'Gold {name} {field} mismatch')
        require(expected['unitIds'] == [u['id'] for u in observed['units']], f'Gold {name} order mismatch')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('input')
    parser.add_argument('--gold', help='Check gold provenance and ordered segmentation separately from the model')
    args = parser.parse_args()
    path = Path(args.input)
    require(path.stat().st_size <= MAX_BYTES, 'Input byte budget exceeded')
    result = manifest(path.read_bytes())
    if args.gold:
        verify_gold(result, json.loads(Path(args.gold).read_text(encoding='utf-8')))
    print(json.dumps(result, indent=2, ensure_ascii=False))


if __name__ == '__main__':
    main()
