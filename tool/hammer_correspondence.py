#!/usr/bin/env python3
"""Audit and verify original Graz Hammer-Purgstall letter TEI (no images).

Audit only explicitly selected public correspondent contexts. Metadata-only
records remain in the audit, never in the published catalogue. Source XML and
all scholarly credit remain unchanged. The combined author publisher merges these records into the central HF indexes using the standard lease.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import re
import urllib.request
import xml.etree.ElementTree as ET


NS = '{http://www.tei-c.org/ns/1.0}'
XML = '{http://www.w3.org/XML/1998/namespace}'
RIGHTS = 'https://creativecommons.org/licenses/by-nc/4.0/'
DOC = 'https://gams.uni-graz.at/archive/objects/context:hpe/methods/sdef:Context/get?mode=documentation'
BASE = 'https://gams.uni-graz.at/'
LICENCE = 'CC-BY-NC-4.0'
REGISTRY = Path(__file__).with_name('hammer_correspondence_audit.json')
CONTEXTS = (121, 353, 366, 655, 661, 677, 860, 1160, 1227)
SENDERS = {
    'Mohl Julius': ('julius-mohl', 'Julius Mohl'),
    'Frähn Christian Martin': ('christian-martin-fraehn', 'Christian Martin Frähn'),
    'Hammer-Purgstall Joseph von': ('joseph-von-hammer-purgstall', 'Joseph von Hammer-Purgstall'),
    'Jenisch Bernhard von Freiherr': ('bernhard-von-jenisch', 'Bernhard von Jenisch'),
    'Humboldt Wilhelm von': ('wilhelm-von-humboldt', 'Wilhelm von Humboldt'),
    'Rückert Friedrich': ('friedrich-rueckert', 'Friedrich Rückert'),
    'Schlegel August Wilhelm von': ('august-wilhelm-von-schlegel', 'August Wilhelm von Schlegel'),
    'Flügel Gustav Leberecht': ('gustav-leberecht-fluegel', 'Gustav Leberecht Flügel'),
    'Klaproth Julius Heinrich': ('julius-heinrich-klaproth', 'Julius Heinrich Klaproth'),
    'Fleischer Heinrich Leberecht': ('heinrich-leberecht-fleischer', 'Heinrich Leberecht Fleischer'),
    'Kremer Alfred von': ('alfred-von-kremer', 'Alfred von Kremer'),
    'Humboldt Alexander von': ('alexander-von-humboldt', 'Alexander von Humboldt'),
    'Sprenger Aloys': ('aloys-sprenger', 'Aloys Sprenger'),
}
PROJECT = 'Walter Höflechner, Martina Scholger, Alexandra Wagner, Sabrina Strutz, Elisabeth Steiner (eds.), Joseph von Hammer-Purgstall: Korrespondenz, Universität Graz / GAMS'
NOTES = 'Scholarly letter transcription; full original TEI with editorial notes and provenance. Letter date and extent follow the source; no claim of completeness. Noncommercial only.'


def norm(text):
    return ' '.join(text.split())


def content(element):
    """Count original letter text, not scholarly annotation; retain note tails."""
    return (element.text or '') + ''.join(
        ('' if child.tag in {NS+'note', NS+'fw', NS+'figure'} else content(child)) + (child.tail or '')
        for child in element
    )


def audit_one(ident, raw):
    if not re.fullmatch(r'[1-9][0-9]*', ident):
        raise ValueError('invalid letter ID')
    if re.search(rb"<!DOCTYPE|<!ENTITY", raw, re.I):
        raise ValueError("unsafe XML declaration")
    root = ET.fromstring(raw)
    if root.tag != NS+'TEI' or root.get(XML+'id') != 'L_'+ident:
        raise ValueError('wrong TEI identity')
    header = root.find(NS+'teiHeader')
    if header is None:
        raise ValueError('no TEI header')
    grants = {(x.get('target') or '').replace('http:', 'https:').rstrip('/')+'/'
              for x in header.findall('.//'+NS+'licence')}
    if grants != {RIGHTS}:
        raise ValueError('missing or conflicting licence')
    titles = header.findall('.//'+NS+'titleStmt/'+NS+'title')
    title = next(norm(''.join(x.itertext())) for x in titles if x.get('type')=='main' and x.get(XML+'lang')=='de')
    date = next(norm(''.join(x.itertext())) for x in titles if x.get('type')=='sub' and x.get(XML+'lang')=='de')
    languages = sorted({x.get('ident') for x in header.findall('.//'+NS+'langUsage/'+NS+'language') if x.get('ident')})
    body = root.find(NS+'text/'+NS+'body')
    if body is None:
        raise ValueError('no letter body')
    chars = len(norm(content(body)))
    sender = header.find('.//'+NS+'correspAction[@type="sent"]/'+NS+'persName')
    sender_name = norm(' '.join(sender.itertext())) if sender is not None else ''
    base = dict(id=ident, title=title, date=date, sender=sender_name, languages=languages,
                source_url=BASE+'o:hpe.letter.'+ident, download_url=BASE+'o:hpe.letter.'+ident+'/TEI_SOURCE',
                licence=LICENCE, rights_uri=RIGHTS, bytes=len(raw), sha256=hashlib.sha256(raw).hexdigest(),
                letter_characters=chars)
    if chars == 0:
        return dict(base, decision='metadata-only')
    if sender_name not in SENDERS or not languages:
        raise ValueError('unreviewed sender or language')
    author_id, author = SENDERS[sender_name]
    # The body language is German for the multilingual Rückert letters; retain all declared languages.
    language = 'de' if 'de' in languages else 'fr' if languages == ['fr'] else None
    if not language:
        raise ValueError('unreviewed primary language')
    work = 'hammer-purgstall-correspondence-letter-'+ident
    source = 'gams-hpe'
    credit = PROJECT + '. ' + '; '.join(norm(' '.join(x.itertext())) for x in header.findall('.//'+NS+'titleStmt/'+NS+'respStmt'))
    return dict(base,decision='publish-tier-b',author_id=author_id,author=author,language=language,
                work=work,source=source,credit=credit,tier='B',quality='scholarly-letter-tei',
                path=f'authors/{author_id}/works/{work}/{source}/{language}-tei.xml')


def registry(cache):
    ids = set()
    contexts = []
    for i in CONTEXTS:
        raw = (cache/f'hpe-corresp-{i}.html').read_bytes()
        found = sorted(set(x.decode() for x in re.findall(rb'o:hpe\.letter\.([0-9]+)',raw)), key=int)
        if not found:
            raise ValueError('empty correspondent context')
        contexts.append(dict(id=i,url=BASE+f'context:hpe.letters.{i}',letters=found))
        ids.update(found)
    rows = [audit_one(i,(cache/f'letter-{i}.xml').read_bytes()) for i in sorted(ids,key=int)]
    return dict(schema=1,checked='2026-12-28',documentation=DOC,licence=LICENCE,contexts=contexts,editions=rows)


def records(row, raw):
    if row['decision'] != 'publish-tier-b' or audit_one(row['id'],raw) != {k:v for k,v in row.items()}:
        raise ValueError('not the reviewed source bytes')
    a,w,s = (row[k] for k in ('author_id','work','source'))
    wid, sid = f'{a}/{w}', f'{a}/{w}/{s}'
    vid = row['language']+'-tei'
    common = [dict(id=a,name=row['author'],works_path=f'authors/{a}/works'),
              dict(id=wid,author=a,work=w,title=row['title'],directory=f'authors/{a}/works/{w}'),
              dict(id=sid,author=a,work=w,source=s,title=row['title']+' · '+row['date'],publisher=PROJECT,
                   licence=LICENCE,credit=row['credit'],url=row['source_url'],quality=row['quality'],notes=NOTES,
                   collection='hammer-correspondence',rights=dict(uri=RIGHTS,evidence=DOC))]
    variant = dict(id=f'{sid}/{vid}',author=a,work=w,source=s,variant=vid,path=row['path'],
                   language=row['language'],languages=row['languages'],format='xml',licence=LICENCE,
                   tier='B',credit=row['credit'],bytes=row['bytes'],sha256=row['sha256'],quality=row['quality'],
                   notes=NOTES,source_url=row['download_url'])
    return common,variant,raw



def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cache',type=Path,required=True)
    args=p.parse_args()
    REGISTRY.write_text(json.dumps(registry(args.cache),ensure_ascii=False,indent=2)+'\n')

if __name__=='__main__':
    main()
