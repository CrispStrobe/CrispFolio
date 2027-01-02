#!/usr/bin/env python3
"""Publish prepared Dux e-text packs and verify the immutable Hugging Face release."""

import argparse
import gzip
import hashlib
import json
from pathlib import Path
import re
import time

from publish_assets import INDEX, REPO, index_row, merged_index, sha256_file


def prepared_release(folder):
    rows = json.loads((folder / 'release-metadata.json').read_text(encoding='utf-8'))
    if not rows or len({row['id'] for row in rows}) != len(rows):
        raise ValueError('Expected distinct Dux e-texts')
    root = folder / 'publish'
    files = {}
    index = []
    locators = []
    for row in rows:
        if not re.fullmatch(r'maimonides-dux-[a-z0-9-]+', row['id']):
            raise ValueError(f"Invalid Dux ID {row['id']}")
        path = f"packs/{row['id']}.folio.gz"
        pack = root / path
        entry = index_row(pack)
        if (row['pack_path'], row['pack_bytes'], row['pack_sha256'], row['licence']) != (
            path, entry['bytes'], entry['sha256'], entry['licence'],
        ):
            raise ValueError(f'Prepared pack metadata differs for {path}')
        files[path] = pack
        index.append(entry)
        if row.get('tei_path'):
            tei = row['tei_path']
            if tei != (
                'authors/maimonides/dux-neutrorum/maimonides-dux-i30-reviewed-apparatus/edition.tei.xml'
            ) or row['kind'] != 'apparatus':
                raise ValueError(f'Unexpected supplemental TEI {tei}')
            if sha256_file(root / tei) != row['tei_sha256']:
                raise ValueError(f'Prepared TEI does not match {tei}')
            files[tei] = root / tei
            provenance_path = str(Path(tei).with_name('provenance.md'))
            provenance = root / provenance_path
            provenance.write_text(
                '# Dux neutrorum I.30 §2\n\n'
                'CrispFolio checked one word against the Saint-Omer, Sorbonne and Graz '
                'manuscripts and the Bamberg copy of the 1520 print. The TEI links the '
                'four scans and expands the abbreviations at this locus. The reading '
                'chosen as the lemma agrees with Diana Di Segni’s edition.\n\n'
                'CC BY 4.0 covers CrispFolio’s original annotation and markup. '
                'The [Di Segni article](https://doi.org/10.4000/yod.4061), consulted '
                'for comparison, is separately licensed CC BY-NC 4.0. The sample '
                'contains three historical word forms and a short CrispFolio note. '
                'It distributes no article text, PDF, or facsimile images. '
                '[Article license record](https://api.crossref.org/works/10.4000/yod.4061)\n',
                encoding='utf-8',
            )
            files[provenance_path] = provenance
            row['provenance'] = {
                'path': provenance_path,
                'sha256': sha256_file(provenance),
            }
        # The OCR archive is evidence for how the pack was built. This release
        # distributes the reader text and its locators.
        row.pop('ocr_path', None)
        row.pop('ocr_sha256', None)
        if 'canvases' in row:
            job = json.loads((folder / 'sealed' / f"{row['id']}.witness-ocr.json").read_bytes())
            if (job['witness']['id'] != row['id'] or len(job['pages']) != row['canvases']
                    or job['manifest']['url'] != row['manifest']):
                raise ValueError(f"Canvas inventory disagrees for {row['id']}")
            pages = [{
                key: page[key] for key in ('scan', 'reference', 'canvas', 'printed_folio') if key in page
            } for page in job['pages']]
            locators.append({'id': row['id'], 'manifest': row['manifest'], 'pages': pages})

    locator_bytes = gzip.compress(
        json.dumps(locators, ensure_ascii=False, separators=(',', ':')).encode(), mtime=0
    )
    locator_sha = hashlib.sha256(locator_bytes).hexdigest()
    locator_path = f'authors/maimonides/dux-neutrorum/canvases-{locator_sha[:16]}.json.gz'
    locators_file = root / locator_path
    locators_file.parent.mkdir(parents=True, exist_ok=True)
    locators_file.write_bytes(locator_bytes)
    files[locator_path] = locators_file
    receipt = {
        'work': 'Dux neutrorum', 'author': 'Moses Maimonides',
        'scope': 'E-texts and external facsimile locators', 'witnesses': rows,
        'canvas_inventory': {'path': locator_path, 'sha256': locator_sha},
    }
    raw = (json.dumps(receipt, ensure_ascii=False, indent=2) + '\n').encode()
    path = f"audit/dux-witnesses-{hashlib.sha256(raw).hexdigest()[:16]}.json"
    audit = root / path
    audit.parent.mkdir(exist_ok=True)
    audit.write_bytes(raw)
    files[path] = audit
    return files, index, path, receipt


def publish(files, index, commit_message='Add Dux neutrorum Latin witness e-texts'):
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
    from huggingface_hub.utils import HfHubHTTPError

    api = HfApi()

    def download(path, revision):
        return Path(hf_hub_download(REPO, path, repo_type='dataset', revision=revision))

    for attempt in range(5):
        parent = api.dataset_info(REPO).sha
        old_index = download(INDEX, parent).read_text(encoding='utf-8')
        operations = []
        existing = {info.path for info in api.get_paths_info(
            REPO, list(files), repo_type='dataset', revision=parent
        )}
        for name, local in files.items():
            if name in existing:
                if sha256_file(download(name, parent)) != sha256_file(local):
                    raise ValueError(f'An existing asset has different bytes at {name}')
            else:
                operations.append(CommitOperationAdd(path_in_repo=name, path_or_fileobj=local))
        new_index = merged_index(old_index, index)
        if new_index != old_index:
            operations.append(CommitOperationAdd(path_in_repo=INDEX, path_or_fileobj=new_index.encode()))
        try:
            revision = api.create_commit(
                REPO, repo_type='dataset', operations=operations, parent_commit=parent,
                commit_message=commit_message,
            ).oid if operations else parent
            break
        except HfHubHTTPError as error:
            if error.response.status_code not in (409, 412) or attempt == 4:
                raise
            time.sleep(attempt + 1)

    persisted = {row['path']: row for row in map(
        json.loads, filter(str.strip, download(INDEX, revision).read_text(encoding='utf-8').splitlines())
    )}
    for row in index:
        if persisted.get(row['path']) != row:
            raise ValueError(f"Dataset index was not updated for {row['path']}")
    for path, target in files.items():
        if sha256_file(download(path, revision)) != sha256_file(target):
            raise ValueError(f'Readback digest differs for {path}')
        print(f'Verified {path}', flush=True)
    return revision


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path)
    parser.add_argument('--upload', action='store_true')
    parser.add_argument('--pins', type=Path)
    args = parser.parse_args()
    files, index, path, receipt = prepared_release(args.folder)
    print(f'{len(index)} packs and {len(files) - len(index)} supporting files, '
          f'{sum(p.stat().st_size for p in files.values()):,} bytes', flush=True)
    if args.upload:
        revision = publish(files, index)
        if args.pins:
            args.pins.write_text(json.dumps({
                'dataset': REPO, 'revision': revision, 'audit': path, **receipt,
            }, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        print(revision, flush=True)


if __name__ == '__main__':
    main()
