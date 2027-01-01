#!/usr/bin/env python3
"""Exclude lines wholly inside a reviewed outer scan band from a PAGE layout."""

import argparse
from hashlib import file_digest
import json
from math import ceil, floor
from pathlib import Path
from statistics import median
import tempfile
import xml.etree.ElementTree as ET


def file_hash(path):
    with path.open('rb') as stream:
        return file_digest(stream, 'sha256').hexdigest()


def scan_band_profile(scan, side, fraction):
    """Measure a dark separator between the outer scale and the manuscript leaf."""
    from PIL import Image, ImageOps

    width, height = 240, 300
    image = scan.convert('L').resize((width, height), Image.Resampling.BOX)
    if side == 'right':
        image = ImageOps.mirror(image)
    pixels = image.load()

    def strip(row, left, right):
        start = round(width * left)
        stop = max(start + 1, round(width * right))
        return median(pixels[x, row] for x in range(start, stop))

    rows = range(32, 268)
    dark = [strip(row, fraction, fraction + 0.017) < 70 for row in range(height)]
    dark_fraction = sum(dark[row] for row in rows) / len(rows)
    scale = median(strip(row, fraction * 0.35, fraction * 0.65) for row in rows)
    leaf = median(strip(row, fraction + 0.06, fraction + 0.11) for row in rows)
    return {
        'separator_dark_fraction': dark_fraction,
        'scale_median_gray': scale,
        'leaf_median_gray': leaf,
        'matches_profile': dark_fraction >= 0.99 and scale >= 130 and leaf >= 145,
    }, dark


def has_separator(dark_rows, first_y, last_y, scan_height):
    scale = len(dark_rows) / scan_height
    start = max(0, floor(first_y * scale))
    end = min(len(dark_rows), ceil((last_y + 1) * scale))
    return start < end and all(dark_rows[start:end])


def prune_layout(layout, image, output, side, fraction, *, verify_separator=False):
    from PIL import Image

    if side not in ('left', 'right') or not 0 < fraction < 0.5:
        raise ValueError('Choose an outer side and a band fraction between zero and one half')
    if layout.resolve() == output.resolve():
        raise ValueError('Use a separate output path for the filtered layout')

    tree = ET.parse(layout)
    page = tree.find('./{*}Page')
    if page is None:
        raise ValueError('Expected a PAGE XML document')
    profile = None
    with Image.open(image) as scan:
        width, height = scan.size
        if (str(width), str(height)) != (page.get('imageWidth'), page.get('imageHeight')):
            raise ValueError('The PAGE layout and source scan dimensions differ')
        if verify_separator:
            profile, dark_rows = scan_band_profile(scan, side, fraction)

    boundary = fraction * width if side == 'left' else (1 - fraction) * width
    removed = []
    unverified = []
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
            if not inside:
                continue
            evidence = {'line_id': line.get('id'), 'bbox': [min(xs), min(ys), max(xs), max(ys)]}
            if profile is not None and (
                not profile['matches_profile'] or not has_separator(dark_rows, min(ys), max(ys), height)
            ):
                unverified.append(evidence)
                continue
            removed.append(evidence)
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
        'scan_profile': profile,
        'retained_unverified_in_band': unverified,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('layout', type=Path)
    parser.add_argument('image', type=Path)
    parser.add_argument('--out', type=Path, required=True)
    parser.add_argument('--side', choices=('left', 'right'), required=True)
    parser.add_argument('--fraction', type=float, required=True, help='Fraction of width from the outer edge')
    parser.add_argument('--verify-separator', action='store_true',
                        help='Require the Oxford scan-scale profile and a dark gap at each excluded line')
    args = parser.parse_args()
    try:
        receipt = prune_layout(
            args.layout, args.image, args.out, args.side, args.fraction, verify_separator=args.verify_separator,
        )
    except (OSError, ValueError, ET.ParseError) as error:
        parser.exit(1, f'{error}\n')
    print(json.dumps(receipt, indent=2))


if __name__ == '__main__':
    main()
