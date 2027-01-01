"""Transfer a PAGE XML line layout between verified copies of the same printed leaf."""

import argparse
import hashlib
import json
from pathlib import Path
from xml.etree import ElementTree as ET

import cv2
import numpy as np


def register(reference, page_xml, target):
    source = cv2.imread(str(reference), cv2.IMREAD_GRAYSCALE)
    dest = cv2.imread(str(target), cv2.IMREAD_GRAYSCALE)
    if source is None or dest is None:
        raise ValueError('Both scan images must be readable')
    width, height = dest.shape[::-1]
    page = ET.parse(page_xml).find('.//{*}Page')
    if page is None or (int(page.get('imageWidth')), int(page.get('imageHeight'))) != source.shape[::-1]:
        raise ValueError('PAGE XML dimensions differ from the reference scan')

    working_height = min(height, 1600)
    reference_scale = working_height / source.shape[0]
    target_scale = working_height / height
    sift = cv2.SIFT_create(nfeatures=6500, contrastThreshold=0.027)
    matcher = cv2.BFMatcher()

    def features(image, scale):
        resized = cv2.resize(image, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA)
        return sift.detectAndCompute(resized, None)

    def good_matches(first, second):
        return {items[0].queryIdx: items[0].trainIdx
                for items in matcher.knnMatch(first, second, k=2)
                if len(items) == 2 and items[0].distance < 0.77 * items[1].distance}

    src_points, src_descr = features(source, reference_scale)
    dst_points, dst_descr = features(dest, target_scale)
    if src_descr is None or dst_descr is None:
        raise ValueError('No text features on one of the scans')
    backward = good_matches(dst_descr, src_descr)
    pairs = [(i, j) for i, j in good_matches(src_descr, dst_descr).items() if backward.get(j) == i]
    if len(pairs) < 60:
        raise ValueError('Too few reciprocal image matches')
    first = np.float32([src_points[i].pt for i, _ in pairs])
    second = np.float32([dst_points[j].pt for _, j in pairs])
    matrix, mask = cv2.findHomography(first, second, cv2.USAC_MAGSAC, 3.0)
    if matrix is None:
        raise ValueError('No consistent page transform')

    def project(points):
        return cv2.perspectiveTransform(points.reshape(-1, 1, 2), matrix).reshape(-1, 2)

    inliers = mask[:, 0].astype(bool)
    residuals = np.linalg.norm(project(first)[inliers] - second[inliers], axis=1)
    if len(residuals) < max(60, len(pairs) * 0.35):
        raise ValueError('Too few consistent image matches')
    p50, p95 = (float(value) for value in np.percentile(residuals, [50, 95]))
    if p95 > 3 or np.ptp(second[inliers], axis=0).min() < working_height * 0.2:
        raise ValueError('Image matches do not cover the page reliably')

    lines = []
    for region in page.findall('{*}TextRegion'):
        kind = region.get('custom', '')
        if 'MainZone' in kind:
            label = 'body'
        elif 'RunningTitle' in kind:
            label = 'running-head'
        else:
            continue
        for line in region.findall('{*}TextLine'):
            points = np.float32([tuple(map(float, item.split(',')))
                                 for item in line.find('{*}Coords').get('points').split()])
            polygon = project(points * reference_scale) / target_scale
            x, y, w, h = cv2.boundingRect(polygon)
            if w <= 0 or h <= 0 or x < 0 or y < 0 or x + w > width or y + h > height:
                raise ValueError(f'Transformed text line is outside the target page: {line.get("id")}')
            lines.append({'id': line.get('id'), 'region': label,
                          'bbox': [max(0, x - 5), max(0, y - 1), min(width, x + w + 9), min(height, y + h + 1)]})
    if not any(row['region'] == 'body' for row in lines):
        raise ValueError('No body lines in the reference layout')
    lines.sort(key=lambda row: (row['bbox'][1], row['bbox'][0]))
    return {
        'reference_image_sha256': hashlib.sha256(reference.read_bytes()).hexdigest(),
        'reference_layout_sha256': hashlib.sha256(page_xml.read_bytes()).hexdigest(),
        'reference_source': page.get('imageFilename'),
        'image_sha256': hashlib.sha256(target.read_bytes()).hexdigest(),
        'image_size': [width, height],
        'homography': matrix.tolist(),
        'reference_scale': reference_scale, 'target_scale': target_scale,
        'inliers': len(residuals), 'p50_working_pixels': p50, 'p95_working_pixels': p95,
        'lines': lines,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('reference', type=Path)
    parser.add_argument('page_xml', type=Path)
    parser.add_argument('target', type=Path)
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    cv2.setNumThreads(2)
    data = register(args.reference, args.page_xml, args.target)
    args.output.write_text(json.dumps(data, indent=2) + '\n')


if __name__ == '__main__':
    main()
