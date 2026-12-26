"""Reproduce the two Belgian Sentences fragments without refreshing other corpora."""
import argparse
import json
import re
from urllib.request import HTTPRedirectHandler, Request, build_opener
from pathlib import Path
from urllib.parse import urlsplit

import medieval_acquire as iiif
import mirror_medieval_texts as mirror

RECORDS = Path(__file__).with_name('medieval_belgian_fragments.json')
PRIMARY = {
    'f-lv10': 'https://lib.is/IE2237427/manifest',
    'f-wpad': 'https://adore.ugent.be/IIIF/manifests/archive.ugent.be:A0A284B8-774F-11EE-889F-0901F6BF3E46',
}


def checked_images(witness, rows, raw, institution):
    key = witness['id']
    if (witness['status'] != 'cleared' or witness['image_rights'] != mirror.PDM + '/'
            or witness['rights_evidence'] != PRIMARY[key]
            or iiif.sha(raw) != witness['manifest_sha256']):
        raise ValueError('unreviewed or changed fragment')
    pages = iiif.page_records(witness, json.loads(raw))
    leuven = key == 'f-lv10'
    if leuven:
        terms = institution['metadata'][0]['value']['none'][0]
        if not terms.startswith('This object is available as open data'):
            raise ValueError('Leuven rights changed')
    else:
        terms = institution['requiredStatement']['value']['none'][0]
        if not terms.startswith('PUBLIC DOMAIN') or 'even for commercial purposes' not in terms:
            raise ValueError('Ghent rights changed')
    if any(r not in iiif.LICENSES for r in iiif.explicit_rights(institution)):
        raise ValueError('conflicting image rights')
    for row, page, canvas in zip(rows, pages, institution['items'], strict=True):
        mirror.validate_path(row)
        body = canvas['items'][0]['items'][0]['body']
        if leuven:
            url = body['id']
            if url != page['url'] or urlsplit(url).hostname != 'lib.is':
                raise ValueError('wrong Leuven painting')
        else:
            url = body['service'][0]['id'] + '/full/full/0/default.jpg'
            if (not url.startswith('https://eu-img02.ext.exlibrisgroup.com/iiif/2/')
                    or (canvas['width'], canvas['height']) != (page['width'], page['height'])):
                raise ValueError('wrong Ghent image service or size')
        expected = dict(path=f"digitizations/fragmentarium/{key}/{page['index']:05d}.jpg",
                        label=page['label'], canvas=page['canvas'], institution_canvas=canvas['id'],
                        institution_manifest=PRIMARY[key], source_url=witness['source'],
                        width=canvas['width'], height=canvas['height'], credit=witness['credit'],
                        rights_uri=witness['image_rights'], rights_evidence=witness['manifest'],
                        manifest_sha256=witness['manifest_sha256'])
        if any(row[k] != v for k, v in expected.items()) or url != row['download_url']:
            raise ValueError('changed image identity, size or attribution')
        yield row, url


class GhentCache(HTTPRedirectHandler):
    """The Ghent Image API returns a signed redirect for cached originals."""
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        target = urlsplit(newurl)
        if (code != 303 or req.origin_req_host != 'eu-img02.ext.exlibrisgroup.com'
                or urlsplit(req.full_url).hostname != req.origin_req_host
                or target.scheme != 'https' or target.netloc != 's3.eu-central-1.amazonaws.com'
                or not re.fullmatch(r'/eu-st01[.]ext[.]exlibrisgroup[.]com/iiif-cache/'
                                    r'(?:[a-f0-9]{2}/){16}default[.]jpg', target.path)):
            raise ValueError('unexpected Ghent cache redirect')
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def image_bytes(row, url):
    if urlsplit(url).hostname == 'lib.is':
        data = mirror.fetch(url, 'lib.is')
    else:
        if not url.startswith('https://eu-img02.ext.exlibrisgroup.com/iiif/2/'):
            raise ValueError('unexpected image server')
        request = Request(url, headers={'User-Agent': 'CrispFolio historical text mirror/1.0'})
        with build_opener(GhentCache()).open(request, timeout=90) as response:
            data = response.read(row['bytes'] + 1)
    mirror.verify_bytes(row, data)
    return data


def acquire(output, publish=False):
    catalog = json.loads(iiif.REGISTRY.read_bytes())
    iiif.validate_registry(catalog)
    audit = RECORDS.read_bytes()
    batch = json.loads(audit)
    checked = []
    for key, url in PRIMARY.items():
        w, = [w for w in catalog['witnesses'] if w['id'] == key]
        raw = mirror.manifest_bytes(w['manifest'])
        host = 'lib.is' if key == 'f-lv10' else 'ugent.be'
        source = json.loads(mirror.fetch(url, host))
        rows = [r for r in batch['images'] if r['institution_manifest'] == url]
        for row, image in checked_images(w, rows, raw, source):
            print(row["path"], flush=True)
            data = image_bytes(row, image)
            path = output / row['path']
            path.parent.mkdir(parents=True, exist_ok=True)
            iiif.write_atomic(path, data)
            checked.append(row)
    if checked != mirror.payloads(batch) or len(checked) != 8:
        raise ValueError('incomplete or unexpected payloads')
    if publish:
        mirror.publish(batch, output, audit)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--publish', action='store_true')
    args = parser.parse_args()
    acquire(args.output, args.publish)
