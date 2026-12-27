"""Stage pinned, same-origin Tesseract.js LSTM runtime and fast language data."""

import argparse
import hashlib
from pathlib import Path
import subprocess
import tempfile

from web_scan_codecs import files

REVISION = '87416418657359cb625c412a48b6e1d6d41c29bd'
DATA = {
    'LICENSE': 'cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30',
    'ara.traineddata': 'e3206d3dc87fd50c24a0fb9f01838615911d25168f4e64415244b67d2bb3e729',
    'deu.traineddata': '19d219bbb6672c869d20a9636c6816a81eb9a71796cb93ebe0cb1530e2cdb22d',
    'deu_latf.traineddata': '7cd1b541e9d3884b9546a7d292c4f349cdb45ff646b4b43166dfc5099a8ad1a1',
    'ell.traineddata': '4fba8a0b461038d51f1c20d043d4f2ac38c4e778f1b90830847f7bd8fa3ba726',
    'eng.traineddata': '7d4322bd2a7749724879683fc3912cb542f19906c83bcc1a52132556427170b2',
    'fas.traineddata': 'db1c0a91208aff00d3cf1ed2c1d23f76419afd5f024688b4f71adc3f2ce4a505',
    'fra.traineddata': 'ced037562e8c80c13122dece28dd477d399af80911a28791a66a63ac1e3445ca',
    'grc.traineddata': '57b735557eeb67503803cf9f99786dd0b62417931352601952a0b1a23b6c4759',
    'heb.traineddata': '11f9e43ab227f786352a50f75c94c2e9906f1baba86d93276da19da7ce0904db',
    'ita.traineddata': 'b8f89e1e785118dac4d51ae042c029a64edb5c3ee42ef73027a6d412748d8827',
    'lat.traineddata': '3859d8ba60404f4b79830622625bbc76fb4ee2808eac1ad360ffa77f0a533328',
    'por.traineddata': 'c4932b937207a9514b7514d518b931a99938c02a28a5a5a553f8599ed58b7deb',
    'spa.traineddata': '6f2e04d02774a18f01bed44b1111f2cd7f3ba7ac9dc4373cd3f898a40ea6b464',
    'syr.traineddata': '7435b43466da8343619bdc43c4da8dc8581f21aab3337fa1bd22ed8a8c10af04',
}


def trained_data(name, digest, cache_dir=Path('build/ocr-browser/cache')):
    cache = cache_dir / name
    if cache.is_file():
        data = cache.read_bytes()
        if hashlib.sha256(data).hexdigest() == digest:
            return data
    # Raw GitHub can return sustained 503s during parallel release builds.
    # Both origins must return identical bytes from the same commit.
    urls = [
        f'https://cdn.jsdelivr.net/gh/tesseract-ocr/tessdata_fast@{REVISION}/{name}',
        f'https://raw.githubusercontent.com/tesseract-ocr/tessdata_fast/{REVISION}/{name}',
    ]
    for url in urls:
        try:
            data = subprocess.check_output([
                'curl', '-fsSL', '--retry', '2', '--connect-timeout', '15',
                '--max-time', '90', '--max-filesize', '16777216', url,
            ])
        except subprocess.CalledProcessError:
            if url == urls[-1]:
                raise
            continue
        if hashlib.sha256(data).hexdigest() != digest:
            continue
        cache.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(dir=cache.parent, delete=False) as f:
            f.write(data)
        Path(f.name).replace(cache)
        return data
    raise ValueError(f'Unexpected digest for {name}')


def stage(target):
    def runtime(package, digest, names):
        for name, data in files(package, '7.0.0', digest):
            if name in names:
                (target / Path(name).name).write_bytes(data)
                names.remove(name)
        if names:
            raise ValueError(f'Missing {package} assets {names}')

    target.mkdir(parents=True, exist_ok=True)
    runtime('tesseract.js', '9a93bf51c3387f945d10a24bf8b3a4bf2e45c7c7161b8242aafbaf9d3c4b606a',
            {'dist/tesseract.esm.min.js', 'dist/tesseract.min.js.LICENSE.txt', 'LICENSE.md',
             'dist/worker.min.js', 'dist/worker.min.js.LICENSE.txt'})
    runtime('tesseract.js-core', 'ba584355515eaff877552022853c0e71f2cb70466e759d1d6940484929718ee0',
            {'LICENSE', 'tesseract-core-lstm.wasm.js', 'tesseract-core-simd-lstm.wasm.js',
             'tesseract-core-relaxedsimd-lstm.wasm.js'})
    langs = target / REVISION
    langs.mkdir(exist_ok=True)
    for name, digest in DATA.items():
        (langs / name).write_bytes(trained_data(name, digest))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('target', type=Path)
    stage(parser.parse_args().target)
