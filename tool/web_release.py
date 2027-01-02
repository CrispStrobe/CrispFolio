"""Write a digest list for the web reader and check a staged or published release."""

import argparse
import hashlib
import json
from pathlib import Path
import re
from urllib.request import urlopen


NLP_RUNTIME = {'crispnlp/crispnlp.mjs', 'crispnlp/crispnlp.wasm', 'crispnlp/LICENSE.txt'}
SPEECH_RUNTIME = {'assets/assets/crispasr.json', 'read_aloud.js', 'crispasr/reader.js', 'crispasr/libwhisper.js',
                  'crispasr/libwhisper.wasm', 'crispasr/LICENSE', 'crispasr/THIRD_PARTY_NOTICES.txt'}
UI_LANGUAGES = {'assets/ui-fr.json', 'assets/ui-de.json'}
RECOVERY = {'readings/update/index.html', 'readings/update/recover.mjs', 'readings/update/standby.js'}
# Guard against accidentally re-inlining giant deferred data tables into the
# initial web shell (e.g. via constant-folded string concatenation or eager
# imports of generated lexicons/pages).
MAX_MAIN_JS_BYTES = 15 * 1024 * 1024
MAX_MAIN_WASM_BYTES = 15 * 1024 * 1024
REQUIRED = NLP_RUNTIME | UI_LANGUAGES | RECOVERY | {
    'crisp_nlp_worker.mjs',
    'index.html', 'flutter_bootstrap.js', 'main.dart.js', 'main.dart.wasm',
    'worker_bootstrap.js', 'worker.js', 'worker.wasm', 'worker.mjs', 'worker.support.js',
    'model-inventory.json', 'version.json', 'sw.js', 'manifest.json',
    'assets/reader-index.tsv.gz', 'dataset-index/catalog.json', 'dataset-index/summary.json',
    'dataset-index/index.html', 'dataset-index/work-gaps.json',
}


def validate_inventory(data):
    entries = json.loads(data)['models']
    ids = set()
    for entry in entries:
        name = entry['id']
        if not name or name in ids or not all(entry[k] for k in ('tasks', 'source', 'licence')):
            raise ValueError(f'Incomplete or duplicate model {name}')
        if 'sha256' in entry and not re.fullmatch('[a-f0-9]{64}', entry['sha256']):
            raise ValueError(f'Invalid model digest for {name}')
        ids.add(name)
    if not {'statistical', 'links', 'links-ugarit', 'links-awesome'} <= ids:
        raise ValueError('Missing word alignment methods')
    return len(ids)


def check_bundle_sizes(
    site,
    *,
    max_js_bytes=MAX_MAIN_JS_BYTES,
    max_wasm_bytes=MAX_MAIN_WASM_BYTES,
):
    """Verify initial JS/Wasm shell bundles stay within budget and report deferred parts."""
    sizes = {}
    for name, limit in (
        ('main.dart.js', max_js_bytes),
        ('main.dart.wasm', max_wasm_bytes),
    ):
        path = site / name
        if not path.is_file():
            raise ValueError(f'Missing web bundle {name}')
        size = path.stat().st_size
        if size <= 0:
            raise ValueError(f'Empty web bundle {name}')
        sizes[name] = size
        if size > limit:
            raise ValueError(
                f'{name} is {size / (1024 * 1024):.2f} MiB, '
                f'exceeding budget of {limit / (1024 * 1024):.2f} MiB'
            )
    parts = [p for p in site.glob('main.dart.js_*.part.js') if p.is_file()]
    modules = [p for p in site.glob('main.dart_module*.wasm') if p.is_file()]
    sizes['js_parts'] = len(parts)
    sizes['js_parts_bytes'] = sum(p.stat().st_size for p in parts)
    sizes['wasm_modules'] = len(modules)
    sizes['wasm_modules_bytes'] = sum(p.stat().st_size for p in modules)
    return sizes


def make(site):
    commit = json.loads((site / 'version.json').read_bytes())['commit']
    names = REQUIRED | SPEECH_RUNTIME | {p.name for p in site.glob('main.dart*') if p.is_file()}
    manifest = {'commit': commit, 'models': validate_inventory((site / 'model-inventory.json').read_bytes())}
    digests = manifest['sha256'] = {}
    for name in sorted(names):
        data = (site / name).read_bytes()
        if not data:
            raise ValueError(f'Empty release file {name}')
        digests[name] = hashlib.sha256(data).hexdigest()
    (site / 'reader-release.json').write_text(json.dumps(manifest, indent=2) + '\n')


def check(read, commit):
    version = json.loads(read('version.json'))
    manifest = json.loads(read('reader-release.json'))
    snapshot = json.loads(read('dataset-index/summary.json'))
    if (snapshot['revision'] != version.get('datasetRevision') or
            snapshot['readerCommit'] != commit):
        raise ValueError('Different dataset index revision')
    if version['commit'] != commit or manifest['commit'] != commit:
        raise ValueError('Different reader revision')
    if not REQUIRED <= set(manifest['sha256']):
        raise ValueError('Incomplete release')
    for name, digest in manifest['sha256'].items():
        if name not in REQUIRED | SPEECH_RUNTIME and (not re.fullmatch(r'[A-Za-z0-9_.-]+', name) or name in ('.', '..')):
            raise ValueError('Invalid asset name')
        data = read(name)
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f'Stale or damaged asset {name}')
        if name == 'model-inventory.json' and validate_inventory(data) != manifest['models']:
            raise ValueError('Model inventory changed')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('site', help='Build directory or deployed HTTPS site')
    parser.add_argument('--check', metavar='COMMIT', help='Verify against a full commit ID')
    parser.add_argument(
        '--check-sizes',
        action='store_true',
        help='Verify initial main.dart.js and main.dart.wasm stay within bundle size budgets',
    )
    args = parser.parse_args()
    if args.check_sizes:
        info = check_bundle_sizes(Path(args.site))
        mib = 1024 * 1024
        print(
            f"Web bundle sizes OK: main.dart.js={info['main.dart.js'] / mib:.2f} MiB "
            f"(+{info['js_parts']} deferred parts, {info['js_parts_bytes'] / mib:.2f} MiB), "
            f"main.dart.wasm={info['main.dart.wasm'] / mib:.2f} MiB "
            f"(+{info['wasm_modules']} deferred modules, {info['wasm_modules_bytes'] / mib:.2f} MiB)"
        )
    elif args.check:
        if not re.fullmatch('[0-9a-f]{40}', args.check):
            parser.error('Supply a full commit ID')

        def read(name):
            if args.site.startswith('https://'):
                with urlopen(f"{args.site.rstrip('/')}/{name}?v={args.check}", timeout=60) as response:
                    return response.read()
            return (Path(args.site) / name).read_bytes()

        check(read, args.check)
        print(f'Checked web assets and catalogue for {args.check}')
    else:
        make(Path(args.site))
