#!/usr/bin/env python3
"""Plan, run, and package a private OCR draft for one physical witness."""

import argparse
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import tempfile
import time
from urllib.parse import urlparse
from urllib.request import Request, urlopen
from xml.etree import ElementTree as ET

from dux_1520.export import export
from htr_benchmark import parse_iiif_manifest


SCHEMA = 'crispfolio.witness-ocr.v1'
ROOT = Path(__file__).resolve().parent
PIN = re.compile(r'[0-9a-f]{64}')
ID = re.compile(r'[a-z0-9][a-z0-9._-]*')


def sha(data):
    return hashlib.sha256(data).hexdigest()


def write_json(path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as output:
        scratch = Path(output.name)
        output.write((json.dumps(obj, ensure_ascii=False, indent=2) + '\n').encode())
    try:
        scratch.replace(path)
    finally:
        scratch.unlink(missing_ok=True)


def web_url(value):
    parsed = urlparse(value)
    if parsed.scheme != 'https' or not parsed.hostname or parsed.username or parsed.password:
        raise ValueError(f'Expected an HTTPS library URL: {value}')
    return value


def identifier_url(value):
    # IIIF v2 canvas identifiers and historical rights URIs can retain HTTP.
    parsed = urlparse(value)
    if parsed.scheme not in ('http', 'https') or not parsed.hostname or parsed.username or parsed.password:
        raise ValueError(f'Expected a library identifier: {value}')
    return value


def download(url, limit):
    with urlopen(Request(web_url(url), headers={'User-Agent': 'CrispFolio witness OCR/1'}),
                 timeout=25) as response:
        web_url(response.geturl())
        data = response.read(limit + 1)
    if not data or len(data) > limit:
        raise ValueError(f'Unexpected download size at {url}')
    return data


def selected_scans(spec, count):
    if not spec:
        return list(range(1, count + 1))
    scans = set()
    for interval in spec.split(','):
        ends = [int(value) for value in interval.split('-')]
        if len(ends) > 2 or not 1 <= ends[0] <= ends[-1] <= count:
            raise ValueError(f'Invalid scan interval {interval} for {count} canvases')
        scans.update(range(ends[0], ends[-1] + 1))
    return sorted(scans)


def make_plan(args):
    spec = json.loads(args.spec.read_bytes())
    manifest_url = web_url(spec['manifest']['url'])
    data = args.manifest_file.read_bytes() if args.manifest_file else download(manifest_url, 24 << 20)
    parsed = parse_iiif_manifest(json.loads(data), args.max_height)
    canvases = parsed['canvases']
    scans = selected_scans(args.scans, len(canvases))
    reviewed = spec.pop('printed_folios', {})
    folios = spec.pop('folio_labels', {})
    pages = []
    for scan in scans:
        canvas = canvases[scan - 1]
        printed = reviewed.get(str(scan))
        page = {'id': f'canvas-{scan:05}', 'scan': scan, 'reference': folios.get(str(scan), str(scan)),
                'canvas': identifier_url(canvas['canvas_id']), 'image': web_url(canvas['image_url']),
                'label': canvas['label']}
        if printed:
            page['printed_folio'] = printed
        pages.append(page)
    spec['manifest'] = {'url': manifest_url, 'sha256': sha(data),
                        'rights': identifier_url(spec['manifest'].get('rights') or parsed['rights'])}
    if spec['recipe']['id'] == 'gallica-alto':
        spec['recipe']['recognizer']['sha256'] = sha(data)
    plan = {'schema': SCHEMA, **spec, 'pages': pages}
    validate(plan)
    write_json(args.output, plan)
    print(f'{plan["witness"]["id"]}: {len(pages)} of {len(canvases)} manifest canvases')


def read_plan(path):
    raw = path.read_bytes()
    plan = json.loads(raw)
    validate(plan)
    return raw, plan


def validate(plan):
    if plan['schema'] != SCHEMA or 'result' in plan:
        raise ValueError('Expected an unexecuted CrispFolio witness OCR plan')
    recipe = plan['recipe']
    if not (ID.fullmatch(plan['witness']['id']) and PIN.fullmatch(plan['manifest']['sha256'])
            and ID.fullmatch(recipe['recognizer']['name']) and PIN.fullmatch(recipe['recognizer']['sha256'])):
        raise ValueError('Invalid witness ID, model basename or checksum')
    web_url(plan['manifest']['url'])
    identifier_url(plan['manifest']['rights'])
    pages = plan['pages']
    scans = [page['scan'] for page in pages]
    if (not scans or scans != sorted(set(scans)) or scans[0] < 1
            or len({p['reference'] for p in pages}) != len(scans)
            or len({p['canvas'] for p in pages}) != len(scans)):
        raise ValueError('Expected distinct pages in increasing scan order')
    for page in pages:
        if page['id'] != f'canvas-{page["scan"]:05}':
            raise ValueError('Page ID must match its scan position')
        identifier_url(page['canvas'])
        web_url(page['image'])


def artifact(path, format, pages):
    data = path.read_bytes()
    return {'format': format, 'pages': pages, 'sha256': sha(data), 'xml': data.decode('utf-8')}


def seal(raw, plan, artifacts, output):
    expected = [page['id'] for page in plan['pages']]
    if [page for entry in artifacts for page in entry['pages']] != expected:
        raise ValueError('The result must cover the selected pages in order')
    write_json(output, {**plan, 'result': {'plan_sha256': sha(raw), 'artifacts': artifacts}})
    print(f'{len(expected)} pages packaged in {output}', flush=True)


def seal_alto(raw, plan, alto, receipt, output):
    details = json.loads(receipt.read_bytes())
    if details['model_sha256'] != [plan['recipe']['recognizer']['sha256']]:
        raise ValueError('ALTO recognition model differs from plan')
    if [page['scan'] for page in plan['pages']] != [p['scan'] for p in details['page_sources']]:
        raise ValueError('ALTO receipt does not cover the planned scans')
    if details['witness'] != plan['recipe']['provider_id']:
        raise ValueError('ALTO receipt belongs to a different witness')
    seal(raw, plan, [artifact(alto, 'alto', [p['id'] for p in plan['pages']])], output)


def compact_page_xml(artifact):
    tree = ET.fromstring(artifact['xml'])

    def named(node, name):
        return node.tag.rsplit('}', 1)[-1] == name

    for line in (e for e in tree.iter() if named(e, 'TextLine')):
        if any((value.text or '').strip() for text in line if named(text, 'TextEquiv')
               for value in text if named(value, 'Unicode')):
            for child in list(line):
                if named(child, 'Word') or named(child, 'Glyph'):
                    line.remove(child)
    xml = ET.tostring(tree, encoding='unicode')
    return {**artifact, 'source_sha256': artifact['sha256'], 'sha256': sha(xml.encode()), 'xml': xml}


def seal_kraken(raw, plan, reports, output, compact=False):
    artifacts = []
    recipe = plan['recipe']
    models = [recipe['recognizer']['sha256']]
    if recipe.get('comparison'):
        models.append(recipe['comparison']['sha256'])
    for page in plan['pages']:
        directory = reports / page['id']
        result = json.loads((directory / 'report.json').read_bytes())
        source = result['source']
        if source.get('canvas') != page['canvas'] or source.get('image_url') != page['image']:
            raise ValueError(f'{page["id"]} belongs to a different canvas or derivative')
        if [model['sha256'] for model in result['config']['models']] != models:
            raise ValueError(f'{page["id"]} uses different recognition models')
        entry = artifact(directory / 'page.xml', 'page', [page['id']])
        if entry['sha256'] != result['page_sha256']:
            raise ValueError(f'{page["id"]} PAGE XML failed its checksum')
        if any('layout_repair' in line['review'] for line in result['lines']):
            entry['layout_repair'] = True
        artifacts.append(compact_page_xml(entry) if compact else entry)
    seal(raw, plan, artifacts, output)


def execute(*command):
    child = subprocess.Popen(command)
    try:
        code = child.wait()
        if code:
            raise subprocess.CalledProcessError(code, command)
    except BaseException:
        if child.poll() is None:
            child.terminate()
            try:
                child.wait(timeout=5)
            except subprocess.TimeoutExpired:
                child.kill()
                child.wait()
        raise


def checked_weight(directory, entry):
    name = entry['name']
    if not ID.fullmatch(name) or not PIN.fullmatch(entry['sha256']):
        raise ValueError('Expected a pinned weight basename')
    path = directory / name
    with path.open('rb') as stream:
        if hashlib.file_digest(stream, 'sha256').hexdigest() != entry['sha256']:
            raise ValueError(f'{name} differs from the planned weights')
    return path


def run_kraken(raw, plan, root, model, weights, output):
    recipe = plan['recipe']
    layout = checked_weight(weights, recipe['layout_model'])
    images = root / 'images'
    images.mkdir(exist_ok=True)
    rows = []
    missing = []
    for page in plan['pages']:
        path = images / f'{page["id"]}.jpg'
        receipt = images / f'{page["id"]}.sha256'
        if not receipt.exists() or not path.exists():
            try:
                data = download(page['image'], 24 << 20)
            except (OSError, ValueError) as error:
                print(f'{page["id"]} intake failed: {error}', flush=True)
                missing.append(page['id'])
                continue
            path.write_bytes(data)
            receipt.write_text(sha(data))
            print(f'Prepared {page["id"]}', flush=True)
            time.sleep(0.7)
        rows.append({'id': page['id'], 'image': str(path.relative_to(root)),
                     'image_url': page['image'], 'canvas': page['canvas'],
                     'leaf': page['reference'], 'sha256': receipt.read_text()})
        reviewed = root / 'reviewed' / f'{page["id"]}.xml'
        if reviewed.is_file():
            rows[-1]['layout_xml'] = str(reviewed.relative_to(root))
            # Keep machine output from the first pass under its original revision.
            rows[-1]['layout_sha256'] = sha(reviewed.read_bytes())
    page_map = root / 'pages.json'
    if not rows:
        raise ValueError('No scan was available for recognition')
    write_json(page_map, {'pages': rows})
    layouts = [root / 'reviewed' / f'{page["id"]}.xml' for page in plan['pages']]
    revision = sha(json.dumps([sha(p.read_bytes()) if p.is_file() else None for p in layouts]).encode())[:16]
    reports = root / 'recognition' / revision
    comparison = ('--compare', checked_weight(weights, recipe['comparison'])) if recipe.get('comparison') else ()
    execute(sys.executable, ROOT / 'manuscript_htr.py', page_map, '--out', reports,
            '--layout', layout, '--model', model, '--direction', recipe.get('direction', 'ltr'),
            '--device', os.environ.get('FOLIO_OCR_DEVICE', 'cpu'),
            '--threads', os.environ.get('FOLIO_OCR_THREADS', '2'), *comparison)
    if missing:
        raise ValueError(f'{len(missing)} source scans could not be downloaded; recognized pages are cached')
    seal_kraken(raw, plan, reports, output, compact=True)


def run_mdz(raw, plan, root, model, output):
    provider = plan['recipe']['provider_id']
    if not re.fullmatch(r'bsb[0-9]+', provider) or provider not in plan['manifest']['url'].split('/'):
        raise ValueError('MDZ job must pin the corresponding MDZ manifest')
    scans = [p['scan'] for p in plan['pages']]
    first, last = scans[0], scans[-1]
    if scans != list(range(first, last + 1)):
        raise ValueError('Use a contiguous scan range for the MDZ print recipe')
    execute(sys.executable, ROOT / 'dux_1520' / 'recognize.py', '--root', root, '--weights', model,
            '--device', os.environ.get('FOLIO_OCR_DEVICE', 'cpu'),
            '--layout-mode', 'adaptive', f'{provider}:{first}:{last}')
    out = root / 'export'
    export(root / 'out' / 'stock' / provider, out, provider, first, last, page_xml=root / 'page-xml')
    seal_alto(raw, plan, out / f'dux-1520-{provider}.alto.xml', out / f'dux-1520-{provider}.json', output)


def run_gallica(raw, plan, root, output):
    url = plan['manifest']['url']
    if (urlparse(url).hostname != 'openapi.bnf.fr' or not url.endswith('/manifest.json')
            or '/presentation/iiif/gallica/' not in url):
        raise ValueError('This recipe requires the BnF Gallica OpenAPI IIIF manifest')
    if plan['recipe']['recognizer']['sha256'] != plan['manifest']['sha256']:
        raise ValueError('Gallica OCR is pinned to the provider manifest')
    provider = root / 'provider-alto'
    provider.mkdir(exist_ok=True)
    artifacts = []
    missing = []
    next_request = 0.0
    for page in plan['pages']:
        scan = page['scan']
        source = f'{url.removesuffix("/manifest.json")}/f{scan}/alto.xml'
        path = provider / f'{page["id"]}.xml'
        try:
            if not path.exists():
                time.sleep(max(0, next_request - time.monotonic()))
                next_request = time.monotonic() + 13.0
                data = download(source, 12 << 20)
                ET.fromstring(data)
                path.write_bytes(data)
            data = path.read_bytes()
            tree = ET.fromstring(data)
            parsed = [p for p in tree.iter() if p.tag.rsplit('}', 1)[-1] == 'Page']
            if len(parsed) != 1:
                raise ValueError('Expected one provider ALTO page')
            parsed[0].set('PRINTED_IMG_NR', str(scan))
            xml = ET.tostring(tree, encoding='unicode')
            artifacts.append({'format': 'alto', 'pages': [page['id']], 'sha256': sha(xml.encode()),
                              'source': source, 'source_sha256': sha(data), 'xml': xml})
            print(f'Gallica {page["id"]}', flush=True)
        except (OSError, ValueError, ET.ParseError) as error:
            missing.append(scan)
            print(f'Gallica {page["id"]} unavailable: {error}', flush=True)
    if missing:
        raise ValueError(f'No provider OCR for {len(missing)} selected scans: {missing}')
    seal(raw, plan, artifacts, output)


def run(plan_path, output):
    raw, plan = read_plan(plan_path)
    base = Path(os.environ.get('FOLIO_OCR_CACHE', Path.home() / '.cache' / 'crispfolio-witness-ocr'))
    weights = Path(os.environ.get('FOLIO_OCR_WEIGHTS_DIR', base / 'weights')).resolve()
    root = base / sha(raw)
    root.mkdir(parents=True, exist_ok=True)
    with (root / '.worker.lock').open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        manifest = root / 'manifest.json'
        data = manifest.read_bytes() if manifest.exists() else download(plan['manifest']['url'], 24 << 20)
        if sha(data) != plan['manifest']['sha256']:
            raise ValueError('Library manifest differs from the pinned job')
        canvases = parse_iiif_manifest(json.loads(data))['canvases']
        if any(page['scan'] > len(canvases) or page['canvas'] != canvases[page['scan'] - 1]['canvas_id']
               for page in plan['pages']):
            raise ValueError('Planned canvases do not match the pinned manifest')
        manifest.write_bytes(data)
        recipe = plan['recipe']['id']
        print(f'{plan["witness"]["id"]}: {len(plan["pages"])} scans in {root}', flush=True)
        if recipe == 'gallica-alto':
            run_gallica(raw, plan, root, output)
            return
        model = checked_weight(weights, plan['recipe']['recognizer'])
        if recipe == 'kraken-page':
            run_kraken(raw, plan, root, model, weights, output)
        elif recipe == 'mdz-dux-print':
            run_mdz(raw, plan, root, model, output)
        else:
            raise ValueError(f'Unknown witness OCR recipe: {recipe}')


def main(argv):
    if len(argv) == 2 and argv[0].endswith('.json'):
        # Desktop/CLI worker contract. The file names are supplied by CrispFolio.
        run(Path(argv[0]), Path(argv[1]))
        return
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_subparsers(dest='mode', required=True)
    plan = modes.add_parser('plan')
    plan.add_argument('spec', type=Path)
    plan.add_argument('output', type=Path)
    plan.add_argument('--manifest-file', type=Path)
    plan.add_argument('--scans', help='Ordinal scan positions, e.g. 13-470 or 8,12-15')
    plan.add_argument('--max-height', type=int, default=1900)
    recognition = modes.add_parser('run')
    recognition.add_argument('plan', type=Path)
    recognition.add_argument('output', type=Path)
    alto = modes.add_parser('seal-alto')
    for name in ('plan', 'alto', 'receipt', 'output'):
        alto.add_argument(name, type=Path)
    page = modes.add_parser('seal-page')
    for name in ('plan', 'reports', 'output'):
        page.add_argument(name, type=Path)
    page.add_argument('--compact', action='store_true', help='Keep line geometry and text in the reading bundle')
    args = parser.parse_args(argv)
    if args.mode == 'plan':
        make_plan(args)
    elif args.mode == 'run':
        run(args.plan, args.output)
    else:
        raw, plan = read_plan(args.plan)
        if args.mode == 'seal-alto':
            seal_alto(raw, plan, args.alto, args.receipt, args.output)
        else:
            seal_kraken(raw, plan, args.reports, args.output, compact=args.compact)


if __name__ == '__main__':
    def interrupt(_signal, _frame):
        raise KeyboardInterrupt

    signal.signal(signal.SIGTERM, interrupt)
    try:
        main(sys.argv[1:])
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error)) from error
