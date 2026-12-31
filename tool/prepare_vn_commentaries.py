#!/usr/bin/env python3
"""Prepare independent, cleared witnesses for the VN commentary lane.

Inputs are the pinned First1K Greek Hayduck TEI and the public Plato Scroll
Taylor (1804) plain-text edition; no Vetera Novis full-text API is used.
This is a lossless structural split, not a new Greek transcription.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

NS = 'http://www.tei-c.org/ns/1.0'
Q = lambda tag: f'{{{NS}}}{tag}'
XML_LANG = '{http://www.w3.org/XML/1998/namespace}lang'
HAYDUCK = 'https://raw.githubusercontent.com/OpenGreekAndLatin/First1KGreek/7d1ceb0a8849a07f79705836bd573917432bd173/data/tlg0732/tlg004/tlg0732.tlg004.1st1K-grc1.xml'
TAYLOR = 'https://plato-scroll.com/text/taylor-plato-notes-2.txt'
HAYDUCK_SHA = '430f501b4730b324bb5cfdc19d67e15f80e1d824bf0982f7a96c825d54ca5f9c'
TAYLOR_SHA = 'aea6ffd09c036577e575dba6e133f9d59ce8f61f0db32748bd8b4573e9161792'
CC = 'CC-BY-SA-4.0'
PD = 'LicenseRef-Public-Domain'
ET.register_namespace('', NS)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def checked(path, expected):
    raw = Path(path).read_bytes()
    if sha(raw) != expected:
        raise ValueError(f'Input revision changed: {path}')
    return raw


def hayduck_slices(raw):
    """Keep the original chapter subtree, including printed page/line marks."""
    root = ET.fromstring(raw)
    if not any(x.get('target') == 'https://creativecommons.org/licenses/by-sa/4.0/'
               for x in root.iter(Q('licence'))):
        raise ValueError('Missing source licence')
    edition = root.find(f'.//{Q("body")}/{Q("div")}')
    chapters = [x for x in edition if x.tag == Q('div')]
    if [x.get('n') for x in chapters] != list(map(str, range(1, 15))):
        raise ValueError('Unexpected book divisions')
    for first, last, author, aid, wid, title in [
        (1, 5, 'Alexander of Aphrodisias', 'alexander-of-aphrodisias', 'metaphysics-commentary-i-v',
         'In Aristotelis Metaphysica commentaria I–V'),
        (6, 14, 'Pseudo-Alexander (traditionally Michael of Ephesus)', 'pseudo-alexander',
         'metaphysics-commentary-vi-xiv', 'In Aristotelis Metaphysica commentaria VI–XIV'),
    ]:
        tree = ET.fromstring(raw)
        div = tree.find(f'.//{Q("body")}/{Q("div")}')
        for child in list(div):
            if child.tag == Q('div') and not first <= int(child.get('n')) <= last:
                div.remove(child)
        # Keep the original bibliographic statement: it identifies the combined
        # print volume. A new revision note records the change in selection.
        header = tree.find(Q('teiHeader'))
        rev = header.find(Q('revisionDesc'))
        if rev is None:
            rev = ET.SubElement(header, Q('revisionDesc'))
        ET.SubElement(rev, Q('change'), {'when':'2026-12-28'}).text = (
            f'CrispFolio split the combined First1K Greek Hayduck edition into books {first}–{last}. '
            f'Attribution of this selection: {author}. No Greek chapter text changed. Source: {HAYDUCK}')
        selected = [x for x in div if x.tag == Q('div')]
        if [ET.tostring(x) for x in selected] != [ET.tostring(x) for x in chapters[first-1:last]]:
            raise ValueError('Unexpected chapter modification')
        credit = ('Michael Hayduck, CAG I (Berlin: Reimer, 1891); First1K Greek / OpenGreekAndLatin, '
                  'Digital Divide Data and University of Leipzig; CC BY-SA 4.0. '
                  f'CrispFolio edition split, books {first}–{last}; unchanged chapter text.')
        yield dict(id='greek-commentary.'+wid, author=author, author_id=aid, work_id=wid,
                   title=title, edition=f'Hayduck 1891 · First1K Greek · books {first}–{last}',
                   licence=CC, language='grc', source_url=HAYDUCK, source_sha256=sha(raw),
                   credit=credit, books=list(range(first,last+1)), quality='corrected upstream TEI; structural partition'), ET.tostring(tree, encoding='utf-8', xml_declaration=True)


SUP = str.maketrans('⁰¹²³⁴⁵⁶⁷⁸⁹','0123456789')


def taylor_slice(raw):
    """Historical extracts only, preserving the translator's own notes."""
    lines = raw.decode('utf-8').splitlines()
    start = lines.index('## Additional Notes on the Cratylus')
    end = lines.index('## Notes', start)
    body = [x.strip() for x in lines[start+1:end] if x.strip()]
    notes = {}
    note_id = None
    for line in lines[end+1:]:
        if not line.strip():
            continue
        m = re.fullmatch(r'\[(\d+)\] (.+)', line)
        if m:
            note_id = int(m[1])
            if note_id in notes:
                raise ValueError('Duplicate note number')
            notes[note_id] = m[2]
        elif note_id is not None:
            notes[note_id] += '\n' + line
        else:
            raise ValueError('Unexpected note structure')
    all_refs = set(int(x.translate(SUP)) for line in body for x in re.findall('[⁰¹²³⁴⁵⁶⁷⁸⁹]+',line))
    if not all_refs or not all_refs <= notes.keys():
        raise ValueError('Missing notes')
    root = ET.Element(Q('TEI'))
    h = ET.SubElement(root,Q('teiHeader'))
    f = ET.SubElement(h,Q('fileDesc'))
    t = ET.SubElement(f,Q('titleStmt'))
    ET.SubElement(t,Q('title')).text='Additional Notes on the Cratylus (extracts from Proclus)'
    ET.SubElement(t,Q('author')).text='Proclus'
    ET.SubElement(t,Q('editor'),{'role':'translator'}).text='Thomas Taylor'
    p = ET.SubElement(f,Q('publicationStmt'))
    ET.SubElement(ET.SubElement(p,Q('availability')),Q('licence')).text='Public domain: Thomas Taylor (1758–1835), published 1804.'
    ET.SubElement(ET.SubElement(f,Q('sourceDesc')),Q('p')).text=(
        'Thomas Taylor, The Works of Plato, vol. V (London, 1804), pp. 641–720. '
        'Plain-text transcription by Plato Scroll; https://plato-scroll.com/about; '+TAYLOR)
    text = ET.SubElement(root,Q('text'),{XML_LANG:'en'})
    div = ET.SubElement(ET.SubElement(text,Q('body')),Q('div'),{'type':'edition'})
    for i,line in enumerate(body,1):
        p = ET.SubElement(div,Q('p'),{'n':str(i)})
        p.text=line
    # Retain exactly the footnotes referenced in the selected historical witness;
    # neither neighbouring dialogues nor modern supplements are included.
    foot=ET.SubElement(div,Q('div'),{'type':'notes','n':'notes'})
    ET.SubElement(foot,Q('head')).text='Thomas Taylor’s notes'
    for i in sorted(all_refs):
        ET.SubElement(foot,Q('p'),{'n':str(i)}).text=f'[{i}] {notes[i]}'
    credit='Thomas Taylor (1804), Works of Plato V, pp. 641–720; newly typed historical text from Plato Scroll; public domain. No Vetera Novis supplements.'
    return dict(id='greek-commentary.proclus-cratylus-taylor',author='Proclus',author_id='proclus',
                work_id='proclus-in-platonis-cratylum',title='Additional Notes on the Cratylus (extracts)',
                edition='Thomas Taylor (1804) · historical extracts',licence=PD,language='en',
                translator='Thomas Taylor',source_url=TAYLOR,source_sha256=sha(raw),credit=credit,
                paragraphs=len(body),notes=len(all_refs),quality='typed historical translation; incomplete relative to Pasquali Greek edition'), ET.tostring(root, encoding='utf-8', xml_declaration=True)


def prepare(hayduck, taylor, out):
    out=Path(out)
    result=[]
    for meta, raw in [*hayduck_slices(checked(hayduck,HAYDUCK_SHA)),taylor_slice(checked(taylor,TAYLOR_SHA))]:
        path=f'authors/{meta["author_id"]}/works/{meta["work_id"]}/commentary-editions/{meta["language"]}-tei.xml'
        target=out/path
        target.parent.mkdir(parents=True,exist_ok=True)
        target.write_bytes(raw)
        result.append(dict(meta,path=path,sha256=sha(raw),bytes=len(raw)))
    return result


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--hayduck',required=True)
    p.add_argument('--taylor',required=True)
    p.add_argument('--output',required=True)
    args=p.parse_args()
    rows=prepare(args.hayduck,args.taylor,args.output)
    dest=Path(args.output)/'audit/vn_commentary_editions.json'
    dest.parent.mkdir(parents=True,exist_ok=True)
    dest.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(rows,ensure_ascii=False,indent=2))
