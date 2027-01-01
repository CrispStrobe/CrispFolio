#!/usr/bin/env python3
"""Exclude lines wholly inside a reviewed outer scan band from a PAGE layout."""

import argparse
from hashlib import file_digest
import json
from pathlib import Path
import tempfile
import xml.etree.ElementTree as ET


def file_hash(path):
    with path.open('rb') as stream:
        return file_digest(stream, 'sha256').hexdigest()


def prune_layout(layout, image, output, side, fraction):
    from PIL import Image

    if side not in ('left', 'right') or not 0 < fraction < 0.5:
        raise ValueError('Choose an outer side and a band fraction between zero and one half')
    if layout.resolve() == output.resolve():
        raise ValueError('Use a separate output path for the filtered layout')

    tree = ET.parse(layout)
    page = tree.find('./{*}Page')
    if page is None:
        raise ValueError('Expected a PAGE XML document')
    with Image.open(image) as scan:
        width, height = scan.size
    if (str(width), str(height)) != (page.get('imageWidth'), page.get('imageHeight')):
        raise ValueError('The PAGE layout and source scan dimensions differ')

    boundary = fraction * width if side == 'left' else (1 - fraction) * width
    removed = []
    detected = 0
    for parent in page.iter():
        for line in parent.findall('./{*}TextLine'):
            detected += 1
            coords = line.find('./{*}Coords')
            if coords is None or not coords.get('points'):
                continue
            points = [tuple(map(int, point.split(','))) for point in coords.get('points').split()]
            xs, ys = zip(*points)
            inside = max(xs) <= boundary if side == 'left' else min(xs) >= boundary
            if inside:
                removed.append({
                    'line_id': line.get('id'),
                    'bbox': [min(xs), min(ys), max(xs), max(ys)],
                })
                parent.remove(line)

    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as staging:
        staged = Path(staging) / output.name
        tree.write(staged, encoding='utf-8', xml_declaration=True)
        staged.replace(output)
    return {
        'input_layout_sha256': file_hash(layout),
        'image_sha256': file_hash(image),
        'output_layout_sha256': file_hash(output),
        'image_size': [width, height],
        'side': side,
        'fraction': fraction,
        'boundary_x': boundary,
        'detected_lines': detected,
        'retained_lines': detected - len(removed),
        'excluded_lines': removed,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('layout', type=Path)
    parser.add_argument('image', type=Path)
    parser.add_argument('--out', type=Path, required=True)
    parser.add_argument('--side', choices=('left', 'right'), required=True)
    parser.add_argument('--fraction', type=float, required=True, help='Fraction of width from the outer edge')
    args = parser.parse_args()
    try:
        receipt = prune_layout(args.layout, args.image, args.out, args.side, args.fraction)
    except (OSError, ValueError, ET.ParseError) as error:
        parser.exit(1, f'{error}\n')
    print(json.dumps(receipt, indent=2))


if __name__ == '__main__':
    main()
