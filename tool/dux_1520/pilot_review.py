#!/usr/bin/env python3
"""Build an editable TEI review copy and source/candidate ledger for the Dux pilot."""

import argparse
import json
import re
import unicodedata
from pathlib import Path
from urllib.parse import quote
from xml.etree import ElementTree as ET

TEI_NS = 'http://www.tei-c.org/ns/1.0'
XML_NS = 'http://www.w3.org/XML/1998/namespace'
SOURCE_READER = 'https://crispstrobe.github.io/CrispFolio/#/read/maimonides-dux-1520-'
SOURCE_WITNESSES = ('bamberg', 'munich', 'regensburg')
REVIEW_ID = 'maimonides-dux-1520-pilot-review'
LICENSE = 'LicenseRef-NoC-NC-1.0'


def _element(parent, tag, body=None, **attributes):
    node = ET.SubElement(parent, tag, attributes)
    node.text = body
    return node


def _word_character(character):
    return unicodedata.category(character)[0] in 'LMN'


def _word_span(text, word):
    if not word:
        return None
    pattern = re.compile(re.escape(word))
    spans = [(match.start(), match.end()) for match in pattern.finditer(text)
             if (match.start() == 0 or not _word_character(text[match.start() - 1]))
             and (match.end() == len(text) or not _word_character(text[match.end()]))]
    return spans[0] if len(spans) == 1 else None


def _overlaps(span, other):
    return other is not None and span[0] < other[1] and other[0] < span[1]


def _line(node, draft, candidates):
    spans = [_word_span(draft, c['before'])
             if c['before'] != c['after'] and c['kind'] not in {'join', 'boundary'} else None
             for c in candidates]
    anchored = []
    for i, span in enumerate(spans):
        if span is not None and not any(_overlaps(span, other)
                                        for j, other in enumerate(spans) if j != i):
            anchored.append((*span, i))

    tail = node[-1] if len(node) else None
    cursor = 0
    for start, end, index in sorted(anchored):
        candidate = candidates[index]
        if tail is None:
            node.text = draft[cursor:start]
        else:
            tail.tail = draft[cursor:start]
        tail = _element(node, 'app', type=candidate['kind'])
        _element(tail, 'lem', draft[start:end])
        candidate_id = f"{node.get(f'{{{XML_NS}}}id')}-proposal-{index + 1}"
        _element(tail, 'rdg', candidate['after'], resp='#pilot', type='machine-candidate',
                 cert='low', **{f'{{{XML_NS}}}id': candidate_id})
        _element(tail, 'note', f"Unreviewed pilot {candidate['kind']} proposal ({candidate['status']}).",
                 target=f'#{candidate_id}')
        candidate['presentation'] = 'apparatus'
        cursor = end
    if tail is None:
        node.text = draft[cursor:]
    else:
        tail.tail = draft[cursor:]

    for candidate in candidates:
        if candidate.get('presentation') == 'apparatus':
            continue
        candidate['presentation'] = 'note'
        detail = f"{candidate['before']} → {candidate['after']}" if candidate['before'] else candidate['after']
        if target := candidate.get('targetRef'):
            detail += f' [{target}]'
        if evidence := candidate.get('joinEvidence'):
            rank = 'Priority review' if evidence['priority'] else 'Review'
            reason = evidence['reason'].replace('-', ' ')
            detail += f' {rank}. {reason.capitalize()}.'
            if evidence.get('joinedPages') is not None:
                detail += f" Joined form seen on {evidence['joinedPages']} out-of-panel pages."
        _element(node, 'note', f"Unreviewed pilot {candidate['kind']} proposal ({candidate['status']}). {detail}",
                 type=f"pilot-{candidate['kind']}", resp='#pilot')


def _candidates(line, next_line):
    changes = [dict(c) for c in line.get('changes', [])]
    if ('v2Before' not in line and line.get('joinsNext')
            and not any(c['kind'] in {'join', 'boundary'} for c in changes)):
        changes.append({'kind': 'join', 'before': '', 'after': 'Join to the following source line.',
                        'status': 'proposed'})
    for change in changes:
        change.pop('presentation', None)
        if change['kind'] in {'join', 'boundary'} and next_line is not None:
            change.setdefault('targetRef', next_line['sourceRef'])
        change.setdefault('status', 'proposed')
        change.setdefault('before', '')
        change.setdefault('after', '')
    return changes


def build_review(pages, *, edition_id=REVIEW_ID, source_witness='bamberg', title=None):
    """Use each sourceRef as the editable passage reference of the derived pack."""
    if source_witness not in SOURCE_WITNESSES:
        raise ValueError(f'Unsupported pilot source witness: {source_witness!r}')
    witness_name = source_witness.title()
    reader = SOURCE_READER + source_witness
    if not re.fullmatch(r'[a-z][a-z0-9_-]*', edition_id):
        raise ValueError(f'Invalid TEI edition id: {edition_id!r}')
    if not pages:
        raise ValueError('The pilot contains no pages')

    tei = ET.Element('TEI', {'xmlns': TEI_NS, f'{{{XML_NS}}}id': edition_id})
    header = _element(tei, 'teiHeader')
    file_desc = _element(header, 'fileDesc')
    title_stmt = _element(file_desc, 'titleStmt')
    restored = any(line.get('restoredFrom') for page in pages for line in page['lines'])
    default_title = 'Dux neutrorum (1520) · pilot review' + (' · restored layout' if restored else '')
    _element(title_stmt, 'title', title or default_title)
    _element(title_stmt, 'author', 'Moses Maimonides')
    resp_stmt = _element(title_stmt, 'respStmt', **{f'{{{XML_NS}}}id': 'pilot'})
    _element(resp_stmt, 'resp', 'Unreviewed machine proposals')
    _element(resp_stmt, 'name', 'CrispFolio Dux pilot')
    publication = _element(file_desc, 'publicationStmt')
    availability = _element(publication, 'availability')
    _element(availability, 'licence', 'No Copyright – Non-Commercial Use Only', target=LICENSE)
    source_desc = _element(file_desc, 'sourceDesc')
    source = _element(source_desc, 'p', f'Derived from {witness_name} line references of the 1520 print. ')
    if source_witness == 'munich':
        _element(source_desc, 'p', 'Bayerische Staatsbibliothek, 2 A.hebr. 180, via the Munich Digitization Center (MDZ).')
    _element(source, 'ref', f'CrispFolio {witness_name} diplomatic text', target=reader)

    facsimile = _element(tei, 'facsimile')
    body = _element(_element(tei, 'text', **{f'{{{XML_NS}}}lang': 'la'}), 'body')
    ledger = {'editionId': edition_id, 'sourceWitness': source_witness,
              'sourceEditionUrl': reader, 'pages': []}
    references = set()
    page_ids = set()
    for page_index, page in enumerate(pages, start=1):
        page_id = page['id']
        if page_id in page_ids:
            raise ValueError(f'Duplicate pilot page id: {page_id!r}')
        page_ids.add(page_id)
        witness = page['witnesses'][source_witness]
        scan = str(witness['scan'])
        printed_folio = witness.get('printedFolio')
        folio = str(printed_folio or scan)
        surface_id = f'{source_witness}-page-{page_index}'
        surface = _element(facsimile, 'surface', n=folio, **{f'{{{XML_NS}}}id': surface_id})
        if canvas := witness.get('canvas'):
            surface.set('corresp', canvas)
        if image := witness.get('image'):
            _element(surface, 'graphic', url=image)
        _element(surface, 'desc', scan, type='scan')
        if printed_folio:
            _element(surface, 'desc', folio, type='printed-folio')
        if witness.get('url'):
            _element(_element(surface, 'desc', type='source'), 'ref', f'{witness_name} scan', target=witness['url'])
        ledger_page = {**page, 'lines': []}
        ledger['pages'].append(ledger_page)
        lines = page['lines']
        if not lines:
            raise ValueError(f'Pilot page {page_id!r} contains no lines')
        for i, line in enumerate(lines):
            reference = line['sourceRef']
            if not isinstance(reference, str) or not re.fullmatch(r'\d+\.\d+', reference):
                raise ValueError(f'Invalid {witness_name} line reference: {reference!r}')
            if reference in references:
                raise ValueError(f'Duplicate {witness_name} line reference: {reference}')
            references.add(reference)
            if not line['reading'].strip():
                raise ValueError(f'Editable reading is empty at {witness_name} {reference}')
            restoration = line.get('restoredFrom')
            source_url = witness['url'] if restoration else f'{reader}/{quote(reference)}'
            node = _element(body, 'ab', n=reference, source=source_url,
                            **{f'{{{XML_NS}}}id': f'{source_witness}-line-{reference}'})
            if i == 0:
                _element(node, 'pb', n=folio, facs=f'#{surface_id}')
            candidates = _candidates(line, lines[i + 1] if i + 1 < len(lines) else None)
            _line(node, line['reading'], candidates)
            if restoration:
                note = _element(node, 'note', f"Image-reviewed body line restored from {restoration['sourceLine']}. ",
                                type='pilot-layout-restoration')
                _element(note, 'ref', 'Source facsimile', target=source_url)
                if review := restoration.get('transcriptionReview'):
                    confidence = 'low' if review['unclear'] else 'medium'
                    message = ('Unresolved glyphs. ' if review['unclear'] else '')
                    message += 'Provisional agent transcription from the image. '
                    _element(node, 'note', (message + review['notes']).strip(),
                             type='transcription-review', cert=confidence)
            if line['diplomatic'] != line['reading'] or candidates:
                _element(node, 'note', f"{witness_name} {reference} diplomatic reading: {line['diplomatic']}",
                         type='pilot-source')
            ledger_page['lines'].append({**line, 'sourceUrl': source_url, 'changes': candidates})
    return tei, ledger


def build_continuous(pages, *, source_witness, edition_id='maimonides-dux-1520-pilot-reading'):
    """Use the frozen baseline reflow while linking each fragment to its source."""
    tei, _ = build_review(pages, edition_id=edition_id, source_witness=source_witness)
    title = tei.find('./teiHeader/fileDesc/titleStmt/title')
    title.text = title.text.replace('pilot review', 'continuous pilot reading')
    body = tei.find('./text/body')
    markers = [child.find('pb') for child in body if child.find('pb') is not None]
    for child in list(body):
        body.remove(child)
    for page, marker in zip(pages, markers, strict=True):
        paragraph = None
        previous = None
        for index, line in enumerate(page['lines']):
            mode = line.get('readingBefore', line['v2Before'])
            if mode not in ('b', 's', 'i', 'd', 'h'):
                raise ValueError(f"Unknown v2 boundary at {line['sourceRef']}")
            ref = line['sourceRef']
            witness_url = page['witnesses'][source_witness]['url']
            source = witness_url if line.get('restoredFrom') else f'{SOURCE_READER}{source_witness}/{quote(ref)}'
            if paragraph is None or mode == 'b':
                paragraph = _element(body, 'ab', n=ref, source=source)
                if index == 0:
                    marker.tail = None
                    paragraph.append(marker)
            elif mode == 's':
                previous.tail = ' '
            elif mode in ('d', 'h'):
                previous.text = previous.text[:-1]
            previous = _element(paragraph, 'seg', line['reading'].strip(), corresp=source, n=ref)
    return tei


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('panel', type=Path, help='JSON array of pilot pages or object with a pages array')
    parser.add_argument('outdir', type=Path)
    parser.add_argument('--id', default=REVIEW_ID, help='ID for the derived editable edition')
    parser.add_argument('--source-witness', choices=SOURCE_WITNESSES,
                        help='Source of sourceRef; defaults to sourceWitness in the JSON, then Bamberg')
    parser.add_argument('--continuous', action='store_true', help='Also export the continuous reading with the pinned v2 boundaries')
    parser.add_argument('--reading-id', default='maimonides-dux-1520-pilot-reading', help='ID for the continuous draft')
    args = parser.parse_args(argv)
    data = json.loads(args.panel.read_text(encoding='utf-8'))
    panel = data if isinstance(data, dict) else {'pages': data}
    tei, ledger = build_review(panel['pages'], edition_id=args.id,
                               source_witness=args.source_witness or panel.get('sourceWitness', 'bamberg'))
    args.outdir.mkdir(parents=True, exist_ok=True)
    ET.ElementTree(tei).write(args.outdir / f'{args.id}.xml', encoding='utf-8', xml_declaration=True)
    if args.continuous:
        continuous = build_continuous(panel['pages'], source_witness=ledger['sourceWitness'], edition_id=args.reading_id)
        ET.ElementTree(continuous).write(args.outdir / f'{args.reading_id}.xml',
                                         encoding='utf-8', xml_declaration=True)
    (args.outdir / 'review.json').write_text(
        json.dumps(ledger, ensure_ascii=False, indent=2) + '\n', encoding='utf-8',
    )


if __name__ == '__main__':
    main()
