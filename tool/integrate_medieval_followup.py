"""Integrate only immutable HF receipts with independent read-back evidence in the job log."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import urllib.request

ROOT = Path(__file__).resolve().parent.parent
REGISTRY = ROOT / 'tool/medieval_followup_acquisition.json'
PINS = ROOT / 'tool/medieval_witness_published.json'
HF = 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve'


def verified_batches(log):
    """Only a receipt followed by successful independent read-back is eligible."""
    receipt = revision = None
    for line in log.splitlines():
        if m := re.search(r'Receipt: (audit/medieval_[0-9a-f]{64}\.json)', line):
            receipt, revision = m[1], None
        elif m := re.search(r'Verified HF revision: ([0-9a-f]{40})', line):
            revision = m[1]
        elif m := re.search(r'Independent verification passed (\d+) ([0-9a-f]{40})', line):
            if not receipt or revision != m[2]:
                raise ValueError('missing or inconsistent publication receipt')
            yield revision, receipt, int(m[1])
            receipt = revision = None


def checked_batch(registry, revision, receipt, count, raw):
    if f'audit/medieval_{hashlib.sha256(raw).hexdigest()}.json' != receipt:
        raise ValueError('receipt checksum mismatch')
    data = json.loads(raw)
    if data['registry'] != registry or len(data['published']) != count:
        raise ValueError('receipt registry or coverage mismatch')
    published = data['published']
    blb = {m['source']:m for m in registry['blb']['candidates']}
    berlin = {m['work']:m for m in registry['berlin']}
    scta = {'scta-'+m['id'].lower():m for m in registry['scta']}
    files = []; used = set()
    for v in published:
        path = v['path']
        if path in used or not re.fullmatch(r'[0-9a-f]{64}', v['sha256']) or v['bytes'] <= 0:
            raise ValueError('duplicate or invalid payload '+path)
        used.add(path)
        if path != f"authors/{v['author']}/works/{v['work']}/{v['source']}/{v['variant']}.{v['format']}":
            raise ValueError('inconsistent path '+path)
        extra = {}
        if v['source'] in blb:
            if v['quality'] != 'raw-ocr' or v['licence'] != 'public_domain' or v['tier'] != 'A':
                raise ValueError('OCR grant or quality mismatch')
            if v['variant'].endswith('-alto'):
                if not any(w['source']==v['source'] and w['variant'].endswith('-ocr') for w in published):
                    raise ValueError('orphan ALTO')
                continue
            m = blb[v['source']]
            matches = [w for w in published if w['source']==v['source'] and w['variant'].endswith('-alto')]
            if not v['variant'].endswith('-ocr') or len(matches)!=1:
                raise ValueError('missing OCR/ALTO pair')
            extra['alto'] = {k:matches[0][k] for k in ('path','bytes','sha256')}
            key = 'medieval-ocr.' + v['source']; licence = 'LicenseRef-Public-Domain'
            title, edition, url = m['title'], m['edition']+' · raw OCR', m['source_url']
        elif v['work'] in berlin:
            m = berlin[v['work']]
            if v['licence'] != 'CC0-1.0' or v['tier'] != 'A' or v['sha256'] != m['sha256'] or v['bytes'] != m['bytes']:
                raise ValueError('Berlin payload mismatch')
            key = 'medieval-tei.berlin-' + m['work'].removeprefix('berlin-sbb-').removesuffix('-excerpts')
            licence, title, edition, url = v['licence'], m['title'], m['edition']+' · partial transcription', m['url']
        elif v['work'] in scta:
            m = scta[v['work']]
            suffix = '-by-sa' if v['licence'] == 'CC-BY-SA-4.0' else ''
            key = 'scta.' + m['id'].lower() + suffix; licence = v['licence']
            grant = 'https://creativecommons.org/licenses/' + ('by-sa/4.0' if suffix else 'by-nc-sa/4.0')
            total = sum(m['coverage'].values()) + len(m['held'])
            if (licence not in ('CC-BY-SA-4.0','CC-BY-NC-SA-4.0') or v['tier'] != 'B' or v['reader_id'] != key
                    or v['components'] != m['coverage'].get(grant) or v['total_components'] != total):
                raise ValueError('SCTA grant or coverage mismatch')
            if v['components'] == total and (v['sha256'] != m['sha256'] or v['bytes'] != m['bytes']):
                raise ValueError('complete SCTA payload mismatch')
            title = m['title'] + (' (eligible components)' if v['components'] != total else '')
            if suffix:
                title += ' (CC BY-SA)'
            edition = f"SCTA reading text ({v['components']}/{total} components)"
            url = 'https://scta.info/resource/' + m['id']
        else:
            raise ValueError('unreviewed payload '+path)
        files.append(dict(id=key, language=v['language'], author=m['author'], title=title, edition=edition,
                          licence=licence, credit=v['credit'], url=url, notes=v['notes'], path=path,
                          bytes=v['bytes'], sha256=v['sha256'], **extra))
    return dict(revision=revision, receipt=receipt, files=files)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('log', type=Path, help='completed publication job log')
    args = parser.parse_args()
    registry = json.loads(REGISTRY.read_text())
    batches = json.loads(PINS.read_text())
    seen = {w['id']:w for b in batches for w in b['files']}
    added = []
    for revision, receipt, count in verified_batches(args.log.read_text()):
        with urllib.request.urlopen(f'{HF}/{revision}/{receipt}', timeout=120) as response:
            raw = response.read()
        batch = checked_batch(registry, revision, receipt, count, raw)
        new = []
        for w in batch['files']:
            if w['id'] in seen:
                if seen[w['id']] != w:
                    raise ValueError('refusing to alter existing pin '+w['id'])
                continue
            seen[w['id']] = w
            new.append(w)
        if new:
            added.append(dict(batch, files=new))
    if not added:
        raise SystemExit('No newly verified pins')
    PINS.write_text(json.dumps(batches+added, ensure_ascii=False, indent=2)+'\n')
    subprocess.run([sys.executable, str(ROOT/'tool/generate_works.py'), '.', 'medieval-ocr', 'medieval-tei', 'scta'], cwd=ROOT, check=True)
    # The collection tests assert exact generated counts. Update only those
    # counts after verified receipts, retaining the existing URL assertions.
    work_dir = ROOT/'packages/folio_import/lib/src/works'
    def rows(name):
        return [line.split('\t') for line in (work_dir/(name+'.g.dart')).read_text().splitlines() if '\t' in line]
    ocr, tei, scta_rows = rows('medieval_ocr'), rows('medieval_tei'), rows('scta')
    test = ROOT/'packages/folio_import/test/collections_test.dart'
    source = test.read_text()
    for pattern, value in [(r'(expect\(works, hasLength\()\d+(\)\);\n    expect\(works\.map\(\(w\) => w\.place\))', len(ocr)),
                           (r'(expect\(works\.map\(\(w\) => w\.place\)\.toSet\(\), hasLength\()\d+(\)\);)', len({w[6] for w in ocr})),
                           (r'(expect\(prints, hasLength\()\d+(\)\);)', sum(w[0].startswith('medieval-ocr.blb-') for w in ocr)),
                           (r'(expect\(works, hasLength\(store \? )\d+( : 49\)\);)', len(tei)),
                           (r'(expect\(scta, hasLength\()\d+(\)\);)', len(scta_rows))]:
        source, n = re.subn(pattern, lambda m: m[1]+str(value)+m[2], source)
        if n != 1:
            raise ValueError('collection count assertion not found or duplicated')
    test.write_text(source)
    print('Added', sum(len(b['files']) for b in added), 'reader entries')


if __name__ == '__main__':
    main()
