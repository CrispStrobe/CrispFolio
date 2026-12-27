"""Pin the Wroot reader only after validating the exact publication receipt."""
import argparse
import concurrent.futures
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import urllib.request

from integrate_medieval_followup import verified_batches, HF

ROOT=Path(__file__).resolve().parent.parent
TOOL=ROOT/'tool'
REGISTRY=TOOL/'wroot_bonaventure_acquisition.json'
WORKS=TOOL/'wroot_bonaventure_works.json'
PINS=TOOL/'wroot_bonaventure_published.json'


def checked_receipt(raw, revision, receipt):
    if f'audit/medieval_{hashlib.sha256(raw).hexdigest()}.json'!=receipt or not re.fullmatch('[0-9a-f]{40}',revision):
        raise ValueError('receipt identity mismatch')
    r=json.loads(raw); registry=json.loads(REGISTRY.read_text()); works=json.loads(WORKS.read_text())
    if r['registry']!=registry or len(r['published'])!=115:
        raise ValueError('Wroot source registry or payload count mismatch')
    expected={f"wroot-bonaventure.{w['id_prefix'].lower()}-{lang}":(w,lang,details) for w in works for lang,details in w['expected'].items()}
    pins=[]; paths=set(); archive=None
    for v in r['published']:
        if (v['path'] in paths or v['licence']!='CC-BY-NC-4.0' or v['tier']!='B' or v['bytes']<=0 or not re.fullmatch('[0-9a-f]{64}',v['sha256'])):
            raise ValueError('Wroot payload rights, identity or size mismatch')
        paths.add(v['path'])
        if v['quality']=='source-archive':
            if archive or v['format']!='zip' or v['components']!=registry['chunks']:
                raise ValueError('archive coverage mismatch')
            archive=v;continue
        w,lang,details=expected.pop(v['reader_id'])
        if v['quality']!='working-draft-tei' or v['language']!=lang or v['components']!=w['components'] or v['attribution']!=w['attribution'] or any(v[k]!=details[k] for k in details):
            raise ValueError('Wroot prepared TEI differs from verified publication: '+v['path'])
        pins.append(dict(id=v['reader_id'],language=lang,author='Bonaventure' if not w['attribution'] else 'Pseudo-Bonaventure (doubtful attribution)',title=w['title'],edition=f"Wroot Press / Quaracchi tome {w['tome']} (working draft)",licence=v['licence'],credit=v['credit'],url='https://bonaventure.wrootpress.com/'+w['slug'],notes=v['notes'],path=v['path'],bytes=v['bytes'],sha256=v['sha256'],components=v['components']))
    if expected or archive is None:
        raise ValueError('missing TEI or archive')
    return dict(revision=revision,receipt=receipt,files=pins,archive=archive)


def verify_payload(revision,v):
    h=hashlib.sha256(); size=0
    with urllib.request.urlopen(f'{HF}/{revision}/{v["path"]}',timeout=120) as response:
        while block:=response.read(1024*1024): h.update(block); size+=len(block)
    if size!=v['bytes'] or h.hexdigest()!=v['sha256']:
        raise ValueError('independent pin verification failed: '+v['path'])
    print('Verified',v['path'],size,h.hexdigest(),flush=True)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('log',type=Path);a=p.parse_args()
    registry=json.loads(REGISTRY.read_text())
    for revision,receipt,count in verified_batches(a.log.read_text()):
        if count!=115: continue
        raw=urllib.request.urlopen(f'{HF}/{revision}/{receipt}',timeout=120).read()
        if json.loads(raw)['registry']!=registry: continue
        pins=checked_receipt(raw,revision,receipt)
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            list(pool.map(lambda v:verify_payload(revision,v),pins['files']+[pins['archive']]))
        if PINS.exists() and json.loads(PINS.read_text())!=pins:
            raise ValueError('refusing to overwrite existing Wroot pins')
        PINS.write_text(json.dumps(pins,ensure_ascii=False,indent=2)+'\n')
        subprocess.run([sys.executable,str(TOOL/'generate_works.py'),'.','wroot-bonaventure'],cwd=ROOT,check=True)
        return
    raise SystemExit('No independently verified Wroot publication receipt in job log')


if __name__=='__main__':main()
