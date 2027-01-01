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


def stage_linux(bundle, work):
    # Use the system GCC runtimes (libgomp1 and libgfortran5 with libquadmath0).
    # OpenBLAS and c2pa resolve via the helper's existing $ORIGIN runpath.
    target = unpack('linux-x86_64', work, ('libc2pa_c.so', 'libopenblas.so.0'))
    fetch(C2PA_LICENSE, target / 'c2pa.LICENSE', C2PA_SHA)
    check_helper(target / 'crispasr', work)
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
