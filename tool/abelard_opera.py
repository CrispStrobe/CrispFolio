"""Public-domain 1849 and 1859 Cousin volumes. Independent Robarts scan OCR."""
import hashlib
import json
from pathlib import Path
from hammer_archive import get

from scholastic_readings import _read

VOLUMES = (
    ('operahactenusseo01abeluoft', '1', '1849', 'TOMUS PRIOR', 'MDCCCXLIX',
     2442395, '59db965bce2fc2e30187f80a193e55d1abb1d992',
     'e19695d477f2b4d70b195b9ac8351000fd62515199ee92cb75029335f0741357',
     'Letters of Héloïse and Peter Abelard, Problemata Heloissae, sermons, expositions and other texts. '
     'The appendix includes Fulco, Hilarius, Peter the Venerable, Héloïse, epitaphs and papal documents.'),
    ('operahactenusseo00abeluoft', '2', '1859', 'TOMUS POSTERIOR', 'MDCCCLIX',
     2722215, '59a3fb7683a32a65002f6d1ff30e0187b2f9eb9a',
     'd5c1116133db3a8ab321aa81cdea3052382feede7ca39ff14add3645c3212d20',
     'Introductio ad theologiam, commentary on Romans, Theologia Christiana, Ethica, Dialogus, '
     'Tractatus de intellectibus, Glossulae super Porphyrium, other attributed texts and editorial indices.'),
)


def _volume(cached, spec):
    ident, volume, year, tome, imprint, size, sha1, digest, contents = spec
    evidence = 'https://archive.org/metadata/'+ident
    name = ident+'_djvu.txt'
    url = f'https://archive.org/download/{ident}/{name}'
    if cached is not None:
        record = json.loads((Path(cached)/f'alt-{ident}.json').read_bytes())
    else:
        record = json.loads(get(evidence))
    item = record['metadata']
    if (item['identifier'] != ident or item['title'] != 'Opera hactenus seorsim edita'
            or item['date'] != '1849-1859' or item['publisher'] != 'Paris : Aug. Durand'
            or item['contributor'] != 'Robarts - University of Toronto'
            or item['possible-copyright-status'] != 'NOT_IN_COPYRIGHT'
            or item.get('rights') or item.get('licenseurl') or item.get('access-restricted-item') == 'true'
            or item.get('volume', volume) != volume):
        raise ValueError('Unreviewed edition or rights change: '+ident)
    derivative, = [f for f in record['files'] if f['name'] == name]
    if int(derivative['size']) != size or derivative['sha1'] != sha1:
        raise ValueError('Unexpected OCR derivative: '+ident)
    raw = _read(cached, name, url, size, digest)
    text = raw.decode('utf-8')
    opening = ' '.join(text[:1050].split())
    if (hashlib.sha1(raw).hexdigest() != sha1 or tome not in opening or imprint not in opening
            or 'VICTOR COUSIN' not in opening or 'DURAND' not in opening):
        raise ValueError('OCR or printed volume mismatch: '+ident)
    title = f'Opera hactenus seorsim edita · vol. {volume} (OCR)'
    editors = 'Victor Cousin with Charles Jourdain' + (' and Eugène Despois' if volume == '1' else '')
    credit = (f'Petri Abaelardi Opera, vol. {volume}, ed. {editors}, Paris, Auguste Durand, {year}. '
              'Robarts Library, University of Toronto. OCR from Internet Archive, '+ident+'.')
    notes = (contents+' Complete OCR derivative of a historical edition with mixed authorship. '
             'Historical attributions only. Uncorrected OCR includes recognition errors, running headers, '
             'notes and library matter. '
             'Print volume and date verified on the title leaf. Internet Archive metadata records NOT_IN_COPYRIGHT.')
    source = 'https://archive.org/details/'+ident
    meta = dict(author_id='abelard-heloise-and-others' if volume=='1' else 'peter-abelard', author='Peter Abelard, Héloïse et al.' if volume=='1' else 'Peter Abelard',
                work='opera-cousin-vol-'+volume, source='ia-'+ident, title=title,
                edition=f'Cousin, Paris {year} · Robarts Library OCR', year=year, credit=credit,
                source_url=source, rights_uri=evidence, rights_evidence=evidence,
                licence='LicenseRef-Public-Domain', language='la', tier='A', quality='raw-ocr',
                notes=notes, download_url=url, source_sha256=digest, source_bytes=size,
                provider_sha1=sha1)
    return meta, raw


def acquire(cached=None):
    """Fetch only bibliographic metadata and OCR, preserving every OCR byte unchanged."""
    return [_volume(cached, spec) for spec in VOLUMES]
