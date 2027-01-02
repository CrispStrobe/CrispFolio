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

ASR = '988f11ce67e33c673b18d8544b554aa839306d16'
WEAVER = '084adb00294400f8e3a32244f9081d2d7d0cf6d3'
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
        if any(s in name for s in ('codec', 'vae', 'vocoder', 'dac-', 'snac', 'vocos', 's3gen', 'redae')):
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
        'moss-voicegenerator', 'tiny-voca',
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

# Some conversion cards omit languages or assign the entire repo's language
# list to monolingual downloads. Include the model's required companions when
# filtering, even when the codec itself is language independent.
# https://huggingface.co/OpenMOSS-Team/MOSS-TTS-v1.5
# https://huggingface.co/OpenMOSS-Team/MOSS-TTS-Local-Transformer-v1.5
MOSS_15 = 'ar cs da de el en es fa fi fr he hi hu it ja ko mk ms nl pl pt ro ru sv sw th tl tr vi yue zh'.split()
# https://huggingface.co/Qwen/Qwen3-TTS-12Hz-0.6B-CustomVoice
# https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice
QWEN_12HZ = 'de en es fr it ja ko pt ru zh'.split()
SYNTHESIS_LANGUAGES = {
    'cstr/moss-tts-v1.5-GGUF': MOSS_15,
    'cstr/moss-tts-local-v1.5-GGUF': MOSS_15,
    'cstr/qwen3-tts-0.6b-customvoice-GGUF': QWEN_12HZ,
    'cstr/qwen3-tts-1.7b-customvoice-GGUF': QWEN_12HZ,
    'cstr/qwen3-tts-voices-GGUF': QWEN_12HZ,  # Designed packs for Qwen3 Base.
    'cstr/miocodec-v2-44k-GGUF': ['en', 'ja'],  # MioTTS 0.6B
    # https://huggingface.co/OpenMOSS-Team/MOSS-VoiceGenerator
    'cstr/MOSS-VoiceGenerator-GGUF': ['en', 'zh'],
    # https://huggingface.co/FireRedTeam/FireRedTTS3
    'cstr/fireredtts3-GGUF': 'ar cs de el en es fi fr hi id it ja ko nl pl pt ro ru th tr uk vi yue zh'.split(),
}


def records(cpp, weaver):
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
    if repo in SYNTHESIS_LANGUAGES and row['kind'] in {'tts', 'voice', 'codec'}:
        row['languages'] = SYNTHESIS_LANGUAGES[repo].copy()
    if repo == 'cstr/bananamind-tts-GGUF' and row['kind'] == 'tts':
        if language := re.match(r'bananamind-tts-(de|en)-', path):
            row['languages'] = [language[1]]
    if repo == 'cstr/moss-tts-local-v1.5-GGUF' and not row['license']:
        row['license'] = 'Apache-2.0 (upstream MOSS-TTS-Local-Transformer-v1.5 and MOSS-Audio-Tokenizer-v2)'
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


# The C++ registry usually lists the default quantization, not every file.
# Include reviewed variants from the *same immutable revision* as that default.
# Never import arbitrary repository siblings, reference recordings or test files.
QUANTIZATIONS = {
    'arktts-q4_k': 'f16 q8_0',
    'bananamind-tts-de-q8_0': 'f32',
    'bananamind-tts-en-q8_0': 'f32',
    'breeze-tts-2-q4_k': 'f16 q8_0',
    'chatterbox-v3-t3-q8_0': 'f16 q4_k',
    'chatterbox-v3-s3gen-q8_0': 'f16 q4_k',
    'chatterbox-finnish-nano-v0.1.3-t3-q8_0': 'f16 q4_k',
    'chatterbox-nano-t3-q8_0': 'f16 q4_k',
    'confucius4-tts-bigvgan-22k-f16': 'q8_0',
    'confucius4-tts-s2a-q4_k': 'f16 q8_0',
    'confucius4-tts-t2s-q4_k': 'f16 q8_0',
    'cosyvoice3-flow-q8_0': 'f16',
    'cosyvoice3-s3tok-f16': 'q4_k',
    'dots-tts-soar-f16': 'q4_k q8_0',
    'dots-tts-soar-vocoder-f16': 'q4_k q8_0',
    'fireredtts3-base-q4_k': 'f16',
    'irodori-tts-500m-v3-q4_k': 'f16 q8_0',
    'irodori-tts-600m-v3-voicedesign-q4_k': 'f16',
    'kokoro-de-hui-base-q8_0': 'f16',
    'miocodec-v2-44k-q8_0': 'f16 q4_k',
    'miotts-0.6b-q8_0': 'f16 q4_k',
    'moss-tts-v1.5-q4_k': 'f16 q6_k q8_0',
    'moss-tts-local-v1.5-f16': 'q4_k q6_k q8_0',
    'moss-voicegenerator-f16': 'q4_k q8_0',
    'omnivoice-f16': 'q4_k q8_0',
    'omnivoice-tokenizer-f16': 'q8_0',
    'orpheus-3b-0.1-ft-q8_0': 'f16 q4_k',
    'parler-tts-mini-v1.1-q8_0': 'f16 q4_k',
    'pocket-tts-french_24l-q8_0': 'f16',
    'pocket-tts-german-q8_0': 'f16',
    'pocket-tts-italian-q8_0': 'f16',
    'pocket-tts-portuguese-q8_0': 'f16',
    'pocket-tts-spanish-q8_0': 'f16',
    'voxtral-4b-tts-q4_k': 'f16 q8_0',
}


def speech_siblings(name, row):
    stem = name.removesuffix('.gguf')
    for quant in QUANTIZATIONS.get(stem, '').split():
        yield f"{stem.rsplit('-', 1)[0]}-{quant}.gguf", row['kind'], row['languages']
    if name == 'kitten-tts-nano-0.8-f16.gguf':
        for voice in 'bella bruno hugo jasper kiki leo luna rosie'.split():
            yield f'voices/kitten-voice-{voice}.gguf', 'voice', ['en']
    elif name == 'miotts-0.6b-q8_0.gguf':
        for code, language in [('en', 'en'), ('jp', 'ja')]:
            for voice in ['female', 'male']:
                yield f'{code}_{voice}.emb.gguf', 'voice', [language]
    elif name == 'speecht5-tts-f16.gguf':
        yield 'speecht5-german-f16.gguf', 'tts', ['de']
    elif name == 'moss-tts-local-v1.5-f16.gguf':
        yield 'moss-tts-local-v1.5-codec-enc.gguf', 'codec', row['languages']
    elif name == 'tada-tts-3b-ml-q4_k.gguf':
        for code in 'ar ch de en es fr it ja pl pt'.split():
            yield f'tada-aligner-{code}.gguf', 'align', ['zh' if code == 'ch' else code]
        yield 'tada-encoder-f16.gguf', 'companion', row['languages']


def add_speech_siblings(assets, repos):
    # During --refresh repos may be keyed by a moving branch. Use the same
    # immutable snapshot as the resolved registry entry for all its siblings.
    snapshots = {(family, repo, meta['sha']): meta
                 for (family, repo, _), meta in repos.items() if meta.get('sha')}
    for item in list(assets.values()):
        match = RESOLVE.fullmatch(item['url'])
        if not match or match[1] or not match[2].startswith(('cstr/', 'JJarvinen/')):
            continue
        base = item['url'].removesuffix(match[4])
        for filename, kind, codes in speech_siblings(match[4], item):
            url = base + filename
            if url in assets:
                continue
            row = resolve(dict(url=url, title=filename.split('/')[-1], backend=item['backend'],
                               kind=kind, languages=codes, bytes=0, sha256='', license=item['license']), snapshots)
            if row['bytes'] <= 0 or row['url'] != url:
                raise ValueError(f'No matching pinned file for {url}')
            assets[url] = row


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
    add_speech_siblings(assets, repos)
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


def omni_languages(header):
    """Use the language rows and usual ISO aliases from the pinned runtime."""
    table = header.split('static const char list[] =', 1)[1].split(';', 1)[0]
    rows = re.findall(r'\b[a-z]{3}_[A-Z][a-z]{3}\w*', table)
    if len(rows) != 1693 or len(set(rows)) != len(rows):
        raise ValueError('Review the OmniASR language table')
    aliases = header.split('static const char usual[] =', 1)[1].split(';', 1)[0]
    names = {}
    for short, key in re.findall(r'\b([a-z]{2})=([a-z]{3}_\w+)', aliases):
        if key in rows:
            names.setdefault(key[:3], short)
    # The reader filters by primary code. Collapse script variants and prefer
    # the runtime's two-letter names where available, keeping grc distinct from el.
    return sorted({names.get(key[:3], key[:3]) for key in rows})


def apply_omni_languages(assets, header):
    codes = omni_languages(header)
    for asset in assets:
        if asset['kind'] == 'asr' and asset['backend'] in {'omniasr', 'omniasr-llm', 'omniasr-llm-unlimited'}:
            asset['languages'] = codes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--omni-languages', type=Path)
    parser.add_argument('--registry', type=Path)
    parser.add_argument('--weaver', type=Path)
    parser.add_argument('--cache', type=Path, default=Path('build/crispasr-metadata'))
    parser.add_argument('--output', type=Path, default=Path('app/assets/crispasr.json'))
    parser.add_argument('--refresh', action='store_true', help='Resolve mutable URLs again (use fresh cache)')
    args = parser.parse_args()
    cpp = source(args.registry, 'CrispASR', ASR, 'src/crispasr_model_registry.cpp',
                 '5a2f5a1642b6b8b5a09c7197e59aa56a3716350fa4fcb9ea92576292b92ea68e')
    catalogue = source(args.weaver, 'CrisperWeaver', WEAVER, 'assets/models/catalog.json',
                       'dd7b1edfa251d22e2cba46532151917e13c87bbc2da7a0863ceecb59036a0979')
    rows = list(records(cpp, json.loads(catalogue)))
    previous = [] if args.refresh else json.loads(args.output.read_bytes())
    pinned(rows, previous)
    repos = lookup([r['url'] for r in rows], args.cache)
    if not all(repos.values()):
        raise ValueError('Could not reproduce pinned metadata')
    output = combine(rows, repos, args.cache)
    header = source(args.omni_languages, 'CrispASR', ASR, 'src/core/omniasr_langs.h',
                    '53de1cda28db068fb0a9c794cee387298db10a5653b8c0b2a4f1b6d50231eb5f')
    apply_omni_languages(output, header)
    for asset in output:
        if asset['bytes'] <= 0 or not SHA.fullmatch(asset['sha256']):
            raise ValueError(f'Incomplete download metadata for {asset["url"]}')
        for url in (asset['url'], *asset.get('mirrors', ())):
            if (match := RESOLVE.fullmatch(url)) and not re.fullmatch('[a-f0-9]{40}', match[3]):
                raise ValueError(f'Unpinned download URL {url}')
    print(f'{len(rows)} references, {len(output)} assets, '
          f'{sum(bool(a["sha256"]) for a in output)} SHA-256 digests')
    args.output.write_text('[\n' + ',\n'.join(json.dumps(a, ensure_ascii=False, separators=(',', ':'))
                                             for a in output) + '\n]\n', encoding='utf-8')


if __name__ == '__main__':
    main()
