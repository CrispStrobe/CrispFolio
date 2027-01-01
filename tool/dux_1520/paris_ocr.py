"""Resume the BnF A-588 print run on CPU or Colab CUDA. No credentials required."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

from paris_images import acquire, ARK

BOOK = 'bpt6k8703449v'
MODELS = {'small': '49c249bf81d95ab2c5f699638d066f7935da6f16',
          'medium': 'f7fd70f3fd22b615f41bada4674ac2462f938339'}


def prepare(root, scan):
    folder = root / 'intake' / BOOK
    image = folder / f'{scan:05d}.jpg'
    meta = json.loads(image.with_suffix('.json').read_bytes())
    if meta['scan'] != scan or hashlib.sha256(image.read_bytes()).hexdigest() != meta['sha256']:
        raise ValueError(f'Bad cache for {scan}')
    hocr = image.with_suffix('.hocr')
    if not hocr.exists():
        r = subprocess.run(['tesseract', str(image), 'stdout', '-l', 'eng', '--psm', '3', 'hocr'],
                           check=True, capture_output=True)
        tmp = hocr.with_suffix('.tmp')
        tmp.write_bytes(r.stdout)
        tmp.replace(hocr)
    return meta, (image, hocr, 'Tesseract layout')


def run(root, scans, size, device):
    from huggingface_hub import hf_hub_download
    from recognize import (RecognitionTaskModel, RecognitionInferenceConfig, to_ptl_device,
                           crop_page, recognize, dump)
    weights = Path(hf_hub_download(f'small-models-for-glam/kraken-ppocrv6-{size}',
                                   f'{size}.safetensors', revision=MODELS[size], token=False))
    digest = hashlib.sha256(weights.read_bytes()).hexdigest()
    if size == 'small' and digest != '3108259779f5abfed3908a1c9eafba64d17e4a2a169368c539ecfeff04c018f3':
        raise ValueError('Dux reference model mismatch')
    model = RecognitionTaskModel.load_model(weights)
    accelerator, devices = to_ptl_device(device)
    model.net.prepare_for_inference(model.resolve_config(RecognitionInferenceConfig(
        accelerator=accelerator, device=devices, batch_size=8, num_line_workers=0, bidi_reordering='L')))
    out = root / 'out' / size / BOOK
    out.mkdir(parents=True, exist_ok=True)
    for scan in scans:
        meta, files = prepare(root, scan)
        dest = out / f'{scan:05d}.json'
        pins = dict(witness=BOOK, scan=scan, canvas=meta['canvas'], image_url=meta['url'],
                    local_image=meta['supplied'],
                    source_url=f'https://gallica.bnf.fr/{ARK}/f{scan}.item',
                    image_sha256=meta['sha256'], model_sha256=digest, model_revision=MODELS[size],
                    model_name=f'Kraken PP-OCRv6 {size}', layout_mode='adaptive',
                    hocr_sha256=hashlib.sha256(files[1].read_bytes()).hexdigest())
        if dest.exists():
            old = json.loads(dest.read_bytes())
            if not all(old.get(k) == v for k, v in pins.items()):
                raise ValueError(f'Changed provenance for {scan}')
            continue
        diagnostics = {}
        records, image_sha, dimensions = crop_page(BOOK, scan, files, 'adaptive', diagnostics)
        if image_sha != pins['image_sha256']:
            raise ValueError('Changed image')
        lines = recognize(model, files[0], records)
        dump(dest, dict(**pins, image_size=dimensions, layout=files[2], lines=lines,
                        layout_diagnostics=diagnostics))
        print(size, scan, len(lines), diagnostics['flags'], flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    parser.add_argument('first', type=int)
    parser.add_argument('last', type=int)
    parser.add_argument('--size', choices=MODELS, default='small')
    parser.add_argument('--device', default='cuda:0')
    args = parser.parse_args()
    if not 1 <= args.first <= args.last <= 264:
        parser.error('Expected 1 <= first <= last <= 264')
    scans = range(args.first, args.last + 1)
    acquire(args.root, scans)
    run(args.root, scans, args.size, args.device)
