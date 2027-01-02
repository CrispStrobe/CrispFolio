"""Stage pinned offline CrispASR helpers for direct desktop distribution."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile


ROOT = Path(__file__).resolve().parents[1]
BASE = 'https://github.com/CrispStrobe/CrispASR/releases/download/v0.8.61/'
ARCHIVES = {
    'linux-x86_64': 'f1ada06d9b60820d5367df9b1b4f53aca3197000c2228821a9faa93cc8de474b',
    'macos-arm64': 'd01952d298a0e9f865b0bb73fb83996acc9e54119445e6582405fdc6068f3e5e',
    'macos-x86_64': 'd6b3e562658f5e87e3ca7925cce2685f22867e7545665e671523013403de6409',
}
# The v0.8.61 build uses this version in cmake/CrispasrC2pa.cmake.
C2PA_LICENSE = 'https://raw.githubusercontent.com/contentauth/c2pa-rs/c2pa-v0.89.3/LICENSE-MIT'
C2PA_SHA = '89375a50de90d2dcaa04406086da832ad452ebcaf6ab402ef3d51b8401a67c71'
NOTICES = ('LICENSE', 'THIRD_PARTY_NOTICES.txt')


def fetch(url, destination, expected):
    subprocess.run(['curl', '-fsSL', '--retry', '3', '--max-time', '180',
                    '-o', destination, url], check=True)
    digest = hashlib.sha256()
    with destination.open('rb') as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b''):
            digest.update(chunk)
    if digest.hexdigest() != expected:
        raise ValueError(f'Unexpected SHA-256 for {url}')


def unpack(arch, work, libraries):
    prefix = f'crispasr-{arch}'
    path = work / f'{prefix}.tar.gz'
    fetch(BASE + path.name, path, ARCHIVES[arch])
    target = work / arch
    target.mkdir()
    with tarfile.open(path, 'r:gz') as archive:
        for name in ('crispasr', *libraries, *NOTICES):
            member = archive.getmember(f'{prefix}/{name}')
            if not member.isfile() or not member.size:
                raise ValueError(f'Invalid release member {member.name}')
            with archive.extractfile(member) as source, (target / name).open('wb') as output:
                shutil.copyfileobj(source, output)
    (target / 'crispasr').chmod(0o755)
    return target


def check_helper(executable, work):
    # Exercise the same response-file interface used for private reading text.
    args = work / 'speech.rsp'
    args.write_text('--list-backends-json\n', encoding='utf-8')
    data = subprocess.check_output([executable, f'@{args}'], timeout=30)
    available = {entry['name'] for entry in json.loads(data)['backends']}
    missing = {'qwen3-tts', 'moss-tts', 'chatterbox'} - available
    if missing:
        raise ValueError(f'Missing speech backends: {sorted(missing)}')


# Compile just the optional CPU voice until it ships in the main helper.
GREEK_COMMIT = '4ec16f442afdaf52e4662c449b687e33199fee07'
GREEK_SOURCE = {
    'src/mms_grc.h': '63f1a69871fb2f870b3f7a46d54735d016c90552a324871ec362b24a53e5490c',
    'src/mms_grc.cpp': '56c33f378d7f389e56d8f608ca581de8dd48faa9d4d9cf73f7da1c067b770381',
    'src/core/unicode_categ.h': '19dbdfcc50b671b94d3ed5a9ce92ae72c4c40ef96cb8b44c9c59b61f297a2d5c',
    'examples/grc-voice/tensor.h': 'e411a72ccdfaf9e3e23aabdcc8696c5215c47a7d3d87ff26851cd00dc6af721a',
    'examples/grc-voice/vocoder.h': '0ab0025ab81ca90697cf3d58a232756fe8d4929477e51d8f0dac708cd5b62e2b',
    'examples/grc-voice/synthesis.h': '5b5596fcade60680401c4ff5dd956a6a176c36d27a71916f61711d05395da3f0',
    'LICENSE': 'aa918fb53ff1948e12cdae8136e045210fb6db222a1f6f0c14bad48e6de2100e',
}


def build_greek(work, target, notices, *, mac=False):
    source = work / 'grc'
    for name, digest in GREEK_SOURCE.items():
        path = source / name
        path.parent.mkdir(parents=True, exist_ok=True)
        fetch(f'https://raw.githubusercontent.com/CrispStrobe/CrispASR/{GREEK_COMMIT}/{name}',
              path, digest)
    arch = ['-arch', 'arm64', '-arch', 'x86_64', '-mmacosx-version-min=11.0'] if mac else []
    subprocess.run(['c++', '-std=c++17', '-O2', *arch, '-I', source / 'src',
                    '-I', source / 'examples/grc-voice', ROOT / 'tool/grc_reader.cpp',
                    source / 'src/mms_grc.cpp', '-o', target], check=True)
    shutil.copyfile(source / 'LICENSE', notices / 'mms-grc.LICENSE')
    if mac:
        subprocess.run(['lipo', target, '-verify_arch', 'arm64', 'x86_64'], check=True)
        sign(target, 'CrispNLP.entitlements')


def stage_linux(bundle, work):
    # Use the system GCC runtimes (libgomp1 and libgfortran5 with libquadmath0).
    # OpenBLAS and c2pa resolve via the helper's existing $ORIGIN runpath.
    target = unpack('linux-x86_64', work, ('libc2pa_c.so', 'libopenblas.so.0'))
    fetch(C2PA_LICENSE, target / 'c2pa.LICENSE', C2PA_SHA)
    check_helper(target / 'crispasr', work)
    build_greek(work, target / 'crispasr-grc', target)
    shutil.copytree(target, bundle / 'crispasr-tools')


def sign(path, entitlements=None):
    command = ['codesign', '--force', '--sign', '-', '--timestamp=none']
    if entitlements:
        command.extend(['--entitlements', ROOT / 'app/macos/Runner' / entitlements])
    subprocess.run([*command, path], check=True)
    subprocess.run(['codesign', '--verify', '--strict', path], check=True)


def stage_mac(bundle, work):
    archs = ('arm64', 'x86_64')
    parts = [unpack('macos-' + arch, work, ('libc2pa_c.dylib',)) for arch in archs]
    notices = bundle / 'Contents/Resources/CrispASR'
    notices.mkdir()
    for name in NOTICES:
        if (parts[0] / name).read_bytes() != (parts[1] / name).read_bytes():
            raise ValueError(f'Architecture-specific notices differ: {name}')
        shutil.copyfile(parts[0] / name, notices / name)
    fetch(C2PA_LICENSE, notices / 'c2pa.LICENSE', C2PA_SHA)

    # The helper resolves libc2pa_c.dylib via @loader_path.
    helpers = bundle / 'Contents/Helpers'
    helpers.mkdir(exist_ok=True)
    for name in ('libc2pa_c.dylib', 'crispasr'):
        target = helpers / name
        subprocess.run(['lipo', '-create', *(part / name for part in parts),
                        '-output', target], check=True)
        subprocess.run(['lipo', target, '-verify_arch', *archs], check=True)
        target.chmod(0o755)
        sign(target)
    helper = helpers / 'crispasr'
    # Standalone smoke first. The signed child later inherits the parent sandbox.
    check_helper(helper, work)
    sign(helper, 'CrispNLP.entitlements')
    build_greek(work, helpers / 'crispasr-grc', notices, mac=True)
    sign(bundle, 'Release.entitlements')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('platform', choices=['linux', 'macos'])
    parser.add_argument('bundle', type=Path)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as work:
        stage = stage_mac if args.platform == 'macos' else stage_linux
        stage(args.bundle.resolve(), Path(work))


if __name__ == '__main__':
    main()
