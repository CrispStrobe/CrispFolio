"""Generate app/assets/crispasr.json using two reviewed upstream sources.

Run from the root with --refresh to resolve mutable URLs to current HF snapshots.
Without --refresh the checked-in manifest is the metadata lock for repeat runs.
Only small non-LFS companions (under 4 MiB) are retrieved for hashing. --cache stores public HF metadata only.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import sys
import time
from urllib.error import HTTPError, URLError
from urllib.parse import unquote
from urllib.request import urlopen

ASR = 'cd2f78105ee9827ca272aa4cca5dd2d010f4d02f'
WEAVER = 'b0de1d074844237d85ac0b7c260161e43d60bddf'
HF = 'https://huggingface.co/'
RESOLVE = re.compile(r'https://huggingface\.co/(datasets/)?([^/]+/[^/]+)/resolve/([^/]+)/(.+)')
SHA = re.compile(r'[a-f0-9]{64}')


def metadata(key, cache):
    family, repo, revision = key
    url = f'{HF}api/{family or "models/"}{repo}/revision/{revision}?blobs=true'
    file = cache / (hashlib.sha256(url.encode()).hexdigest() + '.json')
    if file.exists():
        return json.loads(file.read_bytes())
    for attempt in range(3):
        time.sleep(0.35 + attempt * 3)
        try:
            with urlopen(url, timeout=16) as res:
                raw = res.read()
            result = json.loads(raw)
            file.write_bytes(raw)
            return result
        except (URLError, TimeoutError, ValueError) as error:
            if isinstance(error, HTTPError) and error.code == 429:
                time.sleep(30)
            elif attempt < 2 and getattr(error, 'code', 500) >= 500:
                continue
            print(f'{url}: {error}', file=sys.stderr)
            break
    return {}


def lookup(urls, cache):
    cache.mkdir(parents=True, exist_ok=True)
    keys = sorted({m.groups()[:3] for url in urls if (m := RESOLVE.fullmatch(url))},
                  key=lambda k: (k[0] or '', k[1], k[2]))
    with ThreadPoolExecutor(max_workers=2) as pool:
        return dict(zip(keys, pool.map(lambda key: metadata(key, cache), keys)))


def registry(cpp):
    """Read all literal rows, including concatenated licence strings and shared extras."""
    # A C++ comment may contain example rows or URLs, and a string may contain //.
    literal = r'"(?:\\.|[^"\\])*"'
    cpp = re.sub(f'({literal})|//[^\n]*', lambda m: m[1] or '', cpp)

    def array(name):
        body = re.search(r'\b' + name + r'\[\]\s*=\s*\{(.*?)\};', cpp, re.S)[1]
        records = re.findall(r'\{([^{}]*)\}', body)
        if not records or len(records) != body.count('{'):
            raise ValueError(f'Unsupported C++ array {name}')
        for record in records:
            values = []
            for group in re.findall(rf'(?:{literal}\s*)+|\w+|,', record):
                if group == ',':
                    continue
                if group.startswith('"'):
                    group = ''.join(json.loads(s) for s in re.findall(literal, group))
                values.append('' if group == 'nullptr' else group)
            if values[0]:
                yield values

    for row in array('k_registry'):
        if not 4 <= len(row) <= 9 or not row[2].startswith('https://'):
            raise ValueError(f'Unexpected model row {row}')
        backend, filename, url, _, companion, other = (row + ['', ''])[:6]
        yield backend, filename, url, row[7] if len(row) > 7 else '', False
        if companion:
            yield backend, companion, other, '', True
    for backend, name in array('k_extras'):
        for filename, url in array(name):
            yield backend, filename, url, '', True


def model_kind(backend, filename, companion):
    name = filename.lower().split('/')[-1]
    if companion:
        if name.startswith(('license', 'notice', 'original-publisher', 'validation-evidence')) or name.endswith(('.txt', '.zip')):
            return 'documentation'
        if name.startswith('kokoro-de-'):
            return 'tts'
        if 'diarization' in name:
            return 'diarize'
        if '-voice' in name or name.startswith('voice') or '-ref.' in name:
            return 'voice'
        if 'tokenizer' in name:
            return 'tokenizer'
        if 'silero' in name:
            return 'vad'
        if any(s in name for s in ('codec', 'vae', 'vocoder', 'dac-', 'snac', 'vocos')):
            return 'codec'
        return 'companion'
    if 'aligner' in backend or backend == 'qwen3-fa':
        return 'align'
    if backend.startswith(('index-echo', 'opus-mt-', 'hy-mt', 'm2m100', 'madlad', 'marian', 'hikari')) or 'translate' in backend:
        return 'translate'
    if backend.startswith('truecaser'):
        return 'punc'
    if backend.startswith('lid-'):
        return 'lid'
    if backend == 'meanvc2':
        return 'conversion'
    if backend.startswith(('sidon', 'mtsidon', 'voice-isolator', 'mel-band', 'mini-bs', 'htdemucs')):
        return 'separation'
    if backend.startswith(('btc-', 'tabcnn', 'beat-this', 'crepe', 'hft-', 'onsets-', 'piano-', 'basic-pitch', 'mt3')):
        return 'music'
    if backend in {'wespeaker', 'titanet'}:
        return 'speaker'
    if backend in {'miocodec', 'voxcpm2-vae'}:
        return 'codec'
    if backend == 'audioseal':
        return 'watermark'
    if backend.startswith('moss-diarize'):
        return 'diarize'
    if 'tts' in backend or backend.startswith((
        'kokoro', 'piper', 'kugelaudio', 'orpheus', 'tada', 'omnivoice',
        'lex-au-', 'kartoffel', 'chatterbox', 'lahgtna-', 'dia', 'phonon-31m',
        'raon-1b', 'supertonic', 'bark', 'csm', 'fastpitch', 'zonos',
        'moss-voicegenerator',
    )) or backend == 'raon':
        return 'tts'
    return 'asr'


def languages(backend, name, card):
    if backend.startswith('opus-mt-'):
        return backend.split('-')[2:]
    if backend.startswith(('fastconformer-', 'wav2vec2-aligner-', 'truecaser-', 'pocket-tts-')):
        codes = re.findall(r'(?<=-)[a-z]{2}(?=-|$)', backend)
        if codes:
            return ['uk' if code == 'ua' else code for code in codes if code != 'pc']
    if name.startswith('piper-'):
        return [name[6:8]]
    if name.split('/')[-1].startswith('kitten-'):
        return ['en']
    if name.startswith('kokoro-de-'):
        return ['de']
    if backend in ('moonshine-onnx', 'moonshine-de') or backend.startswith('moonshine-') and '-de' in backend:
        return ['de']
    # Explicit capabilities in the C++ registry where the HF card has no tags.
    fallback = {
        'phonon-31m-en': ['en'], 'oruk-fourier-2b': ['en'], 'audar-asr-v1-flash': ['ar'],
        'gigaam-v4': ['ru', 'en'], 'jais-asr': ['ar', 'en'], 'hojo-asr-v1': ['en'],
        'parakeet-redux': ['en', 'de'], 'raon-1b': ['ko', 'en'],
    }
    codes = card.get('language') or fallback.get(backend, [])
    if isinstance(codes, str):
        codes = [codes]
    return [s for s in codes if isinstance(s, str) and re.fullmatch(r'[a-z]{2,3}(-[A-Za-z0-9]+)*', s)]


# The non-LFS dictionary checksums were computed over the exact published bytes.
# Git blob IDs in HF metadata are NOT the SHA-256 of those bytes.
DICTS = 'datasets/cstr/g2p-dicts/resolve/c593a1cb0743ae1f9938b49f6b67646264299a4c/'
MODEL = 'cstr/kokoro-82m-GGUF/resolve/ab19534a3b5cc12bc2741478e9790eadb328654a/'
VOICES = 'cstr/kokoro-voices-GGUF/resolve/1c98db113c69e3feef9644cf0aaec5c0bea02a8e/'
DICTIONARIES = {
    'cmudict.dict': ('81917843c7f44ce2b094ac63873c2c7a4cf802040792c455ba3ca406891c3d22', 'BSD'),
    'olaph_de.txt': ('aa70d85ce245c8a8f1db2cc109a0f3da6594eaba5b414a61bcd28f1ccc40ca46', 'MIT'),
    'olaph_es.txt': ('75633a402f9d77442e6ff66e240c96f7676e33300e521ee876d3243a63e8b098', 'MIT'),
    'olaph_fr.txt': ('2c17c30496e50a6a92912dad79513b69746e40cd01087b5c9ec8f3e8f3618fcb', 'MIT'),
    'espeak_de.tsv': ('190b62f1ddcf6616b62214173f05b09804635b170f75b9877eceab20b1624dbf', ''),
    'espeak_es.tsv': ('8a0d1770b65b9d80aa549df1187f691daa728c7b1a94685623d8bc2f87717738', ''),
    'espeak_fr.tsv': ('29c93519367f95232e6e7bffebe666eb81b9277d4ec149d75eee0659b22cc4be', ''),
}


PIPER_REVIEWED = {'piper-en_GB-cori-medium-f16.gguf': {'url': 'https://huggingface.co/cstr/piper-voices-GGUF/resolve/e1c43ca8996facbc317bc8f058f27c09e6d4a5fa/piper-en_GB-cori-medium-f16.gguf',
                                      'bytes': 31419552,
                                      'sha256': 'aa66b20f43f2107ae646a89d5e98c2fe995230799a4487af32ea62223fc4f0c7',
                                      'license': 'MIT (upstream collection tag); CC-BY-4.0 dataset: Hi-Fi TTS, SLR109',
                                      'languages': ['en']},
 'piper-de_DE-thorsten_emotional-medium-f16.gguf': {'url': 'https://huggingface.co/cstr/piper-voices-GGUF/resolve/e1c43ca8996facbc317bc8f058f27c09e6d4a5fa/piper-de_DE-thorsten_emotional-medium-f16.gguf',
                                                    'bytes': 38205312,
                                                    'sha256': 'cefdb20c93c8e3f64abbd38200dc3b7683d66d1cc8440e5329e787b90463aafc',
                                                    'license': 'MIT (upstream collection tag); CC0 dataset: '
                                                               'Thorsten-Voice / rdh',
                                                    'languages': ['de']},
 'piper-de_DE-mls-medium-f16.gguf': {'url': 'https://huggingface.co/cstr/piper-voices-GGUF/resolve/e1c43ca8996facbc317bc8f058f27c09e6d4a5fa/piper-de_DE-mls-medium-f16.gguf',
                                     'bytes': 38440928,
                                     'sha256': '0e93cef771a0330de3d87cf1ce209787af498c35ec8e5960d0dc30e78c825112',
                                     'license': 'MIT (upstream collection tag); CC-BY-4.0 dataset: MLS, SLR94',
                                     'languages': ['de']}}

# The GGUF card omits the upstream v1.5 language table.
# https://huggingface.co/OpenMOSS-Team/MOSS-TTS-v1.5
MOSS_15 = 'ar cs da de el en es fa fi fr he hi hu it ja ko mk ms nl pl pt ro ru sv sw th tl tr vi yue zh'.split()
TINY_VOCA = 'cstr/tiny-voca-GGUF/resolve/07a864d19b3adbe2b486c9d8602e40e2803f6510/'
TINY_FILES = {
    'tiny-voca-f16.gguf': (13222624, '1925f109f5be806c73bbdcc62768c97c9c9a2a2e2bcb22d068531fa2725b416e'),
    'tiny-voca-f32.gguf': (22239776, '8cec8315fa61dc481e4b3eeb3ec987899308026d39af1043f54bb9c2022bf089'),
    'tiny-voca-q4_0.gguf': (13589088, '74e38dc7eae86ba4cd79e4bb10ce88796ff6581c3287360df33289639dbbcd7b'),
}


def tiny_voca():
    for name, (size, digest) in TINY_FILES.items():
        yield dict(url=HF + TINY_VOCA + name, title=name, backend='tiny-voca', kind='tts',
                   languages=['ar', 'en'], bytes=size, sha256=digest, license='apache-2.0')


def records(cpp, weaver):
    yield from tiny_voca()
    # The upstream collection tag does not express per-voice training rights.
    # Only the exact, source-bound December conversions are offered. Do not
    # permit a refreshed repo listing to introduce an unreviewed voice.
    for name, reviewed in PIPER_REVIEWED.items():
        yield dict(reviewed, title=name, backend='piper', kind='tts')

    for entry in weaver:
        if entry['backend'] == 'piper':
            continue
        yield dict(url=entry['url'], title=entry['displayName'], backend=entry['backend'],
                   kind=entry['kind'], languages=entry.get('languages', []),
                   bytes=entry['sizeBytes'], sha256=entry.get('checksum') or '',
                   license=entry.get('license', ''))
    for backend, name, url, license, companion in registry(cpp):
        if backend == 'piper':
            continue
        yield dict(url=url, title=name, backend=backend,
                   kind=model_kind(backend, name, companion), languages=[],
                   bytes=0, sha256='', license=license)
    for name, (digest, license) in DICTIONARIES.items():
        yield dict(url=HF+DICTS+name, title=name, backend='kokoro', kind='dictionary',
                   languages=['de', 'en', 'es', 'fr'] if name == 'cmudict.dict'
                   else [name.split('_')[1][:2]], bytes=0, sha256=digest, license=license)


def resolve(row, repos):
    row = dict(row, languages=list(row['languages']))
    url = row['url']
    match = RESOLVE.fullmatch(url)
    if not match:
        return row
    family, repo, revision, path = match.groups()
    hf = repos.get((family, repo, revision), {})
    sibling = next((s for s in hf.get('siblings', []) if s['rfilename'] == unquote(path)), {})
    if sibling:
        if not re.fullmatch('[a-f0-9]{40}', hf['sha']):
            raise ValueError(f'Invalid revision for {repo}')
        row['url'] = url.replace(f'/resolve/{revision}/', f'/resolve/{hf["sha"]}/')
        row['bytes'] = sibling.get('size') or row['bytes']
        digest = sibling.get('lfs', {}).get('sha256', '')
        if digest:
            if not SHA.fullmatch(digest) or row['sha256'] and row['sha256'] != digest:
                raise ValueError(f'Unexpected checksum for {url}')
            row['sha256'] = digest
    card = hf.get('cardData') or {}
    tags = languages(row['backend'], path, card)
    if repo == 'cstr/moss-tts-v1.5-GGUF' and row['kind'] == 'tts':
        row['languages'] = MOSS_15.copy()
    if repo == 'cstr/qwen3-tts-1.7b-customvoice-GGUF' and row['kind'] == 'tts':
        # https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice
        row['languages'] = sorted(set(row['languages'] or tags) | {'ru'})
    if row['backend'] == 'vibevoice-tts':
        # The legacy Emma alias is the exact same English speaker as en-Emma_woman.
        if path.endswith('/vibevoice-voice-emma.gguf') or path == 'vibevoice-voice-emma.gguf':
            tags = ['en']
        names = {'jp': 'ja', 'kr': 'ko', 'sp': 'es'}
        tags = [names.get(tag, tag) for tag in tags]
        row['languages'] = [names.get(tag, tag) for tag in row['languages']]
    if not row['languages'] and row['kind'] not in ('documentation', 'music', 'vad', 'watermark'):
        row['languages'] = tags
    elif row['kind'] in {'asr', 'tts', 'align'} and 'zh' in row['languages'] and 'yue' in tags:
        # The source catalogue sometimes collapses Mandarin and Cantonese.
        row['languages'].append('yue')
    if not row['license'] and row['kind'] != 'dictionary':
        row['license'] = card.get('license') or ''
    return row


def combine(rows, repos, cache):
    assets = {}
    for original in rows:
        row = resolve(original, repos)
        source_url = row.pop('original', original['url'])
        url = row['url']
        entry = assets.setdefault(url, row)
        if entry['sha256'] and row['sha256'] and entry['sha256'] != row['sha256']:
            raise ValueError(f'Conflicting digests for {url}')
        if entry['backend'] != row['backend']:
            entry.setdefault('aliases', set()).add(row['backend'])
        if url != source_url:
            entry.setdefault('sourceUrls', set()).add(source_url)
        # The curated per-voice/per-model list takes precedence over broad repo tags.
        if not entry['languages']:
            entry['languages'] = row['languages']
        if not entry['license'] or len(row['license']) > len(entry['license']):
            entry['license'] = row['license']
        entry['sha256'] = entry['sha256'] or row['sha256']
        entry['bytes'] = entry['bytes'] or row['bytes']
    physical = {}
    for entry in assets.values():
        small_file(entry, cache)
        original = physical.setdefault(entry['sha256'] or entry['url'], entry)
        if original is not entry:
            if original['bytes'] != entry['bytes']:
                raise ValueError(f'Inconsistent size for {entry["url"]}')
            original.setdefault('mirrors', set()).add(entry['url'])
            original.setdefault('sourceUrls', set()).update(entry.get('sourceUrls', ()))
            original.setdefault('aliases', set()).update({entry['backend'], *entry.get('aliases', ())})
            original['aliases'].discard(original['backend'])
            original['languages'].extend(entry['languages'])
    for entry in physical.values():
        for key in ('languages', 'aliases', 'sourceUrls', 'mirrors'):
            if key in entry:
                entry[key] = sorted(set(entry[key]))
    return sorted(physical.values(), key=lambda e: (e['kind'], e['backend'], e['url']))


def small_file(row, cache):
    """Hash small non-LFS companions and licence files, never large weights."""
    url = row['url']
    limit = 4 * 1024 * 1024
    if row['sha256'] or row['bytes'] > limit or '/main/' in url:
        return
    file = cache / (hashlib.sha256(url.encode()).hexdigest() + '.digest')
    if not file.exists():
        time.sleep(0.35)
        try:
            with urlopen(url, timeout=30) as response:
                data = response.read(limit + 1)
        except (URLError, TimeoutError) as error:
            print(f'{url}: {error}', file=sys.stderr)
            return
        if not 0 < len(data) <= limit or row['bytes'] and row['bytes'] != len(data):
            raise ValueError(f'Unexpected length for {url}')
        file.write_text(f'{len(data)} {hashlib.sha256(data).hexdigest()}')
    size, row['sha256'] = file.read_text().split()
    row['bytes'] = int(size)


def pinned(rows, previous):
    """Reuse the exact HF snapshots recorded in the previous manifest."""
    # When a rolling URL and a specific revision coexist, the explicit revision
    # already appears in the source. It must not replace the rolling URL's pin.
    fixed = {row['url'] for row in rows if '/resolve/main/' not in row['url']}
    versions = {}
    for entry in previous:
        for url in [entry['url'], *entry.get('mirrors', ())]:
            key = re.sub(r'/resolve/[0-9a-f]{40}/', '/resolve/main/', url)
            if url not in fixed or key not in versions:
                versions[key] = url
    for row in rows:
        row['original'] = row['url']
        row['url'] = versions.get(row['url'], row['url'])
        if previous and '/resolve/main/' in row['url']:
            raise ValueError(f'No previous pin for {row["url"]}')
        if row['url'].endswith('/kokoro-82m-q8_0.gguf'):
            row['url'] = HF + MODEL + 'kokoro-82m-q8_0.gguf'
        if '/kokoro-voices-GGUF/' in row['url']:
            row['url'] = HF + VOICES + row['url'].split('/')[-1]


def source(path, repo, revision, filename, digest):
    if path:
        raw = path.read_bytes()
    else:
        with urlopen(f'https://raw.githubusercontent.com/CrispStrobe/{repo}/{revision}/{filename}',
                     timeout=45) as response:
            raw = response.read()
    if hashlib.sha256(raw).hexdigest() != digest:
        raise ValueError(f'{repo} source does not match {revision}')
    return raw.decode()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--registry', type=Path)
    parser.add_argument('--weaver', type=Path)
    parser.add_argument('--cache', type=Path, default=Path('build/crispasr-metadata'))
    parser.add_argument('--output', type=Path, default=Path('app/assets/crispasr.json'))
    parser.add_argument('--refresh', action='store_true', help='Resolve mutable URLs again (use fresh cache)')
    args = parser.parse_args()
    cpp = source(args.registry, 'CrispASR', ASR, 'src/crispasr_model_registry.cpp',
                 'a36b679f2cbb6c073e07578ccfd2a33d1959eb23d05375b03b58548798df8640')
    catalogue = source(args.weaver, 'CrisperWeaver', WEAVER, 'assets/models/catalog.json',
                       '57d20eae8b2342f072e8a47db9c895f4830bb8f9011bd73b9b1cbcb360c97e55')
    rows = list(records(cpp, json.loads(catalogue)))
    previous = [] if args.refresh else json.loads(args.output.read_bytes())
    pinned(rows, previous)
    repos = lookup([r['url'] for r in rows], args.cache)
    if previous and not all(repos.values()):
        raise ValueError('Could not reproduce pinned metadata')
    output = combine(rows, repos, args.cache)
    print(f'{len(rows)} references, {len(output)} assets, '
          f'{sum(bool(a["sha256"]) for a in output)} SHA-256 digests')
    args.output.write_text('[\n' + ',\n'.join(json.dumps(a, ensure_ascii=False, separators=(',', ':'))
                                             for a in output) + '\n]\n', encoding='utf-8')


if __name__ == '__main__':
    main()
