"""Arabic commentaries and Qurʾānic studies. Offline preparation precedes publication."""
import argparse
import collections
import html
import json
from pathlib import Path
import re
import sqlite3
import time
import unicodedata
from urllib.request import urlopen

from mirror_arabic_vocalized import WORD, MARK, csv_bytes, git_blob, sha
from licence_tiers import tier

HERE = Path(__file__).resolve().parent
CENTER = 'dbbfa77518a724a10e72d8d7fd48d2d36a50fa9e'
DB = '10e61f615ab5e6a3440e8ecc8ba1dc2273d12cd9048752760fe53a44d191cc27'
URL = 'https://huggingface.co/datasets/tafsircenter/tafsir-mcp-data'
A, B = 'CC-BY-4.0', 'CC-BY-NC-SA-4.0'
LENGTHS = [int(n) for n in re.findall(
    r"Sura\._\(\d+, .*?, .*?, (\d+),", (HERE.parent / 'packages/folio_core/lib/src/quran.dart').read_text())]
KEYS = [(i, n) for i, size in enumerate(LENGTHS, 1) for n in range(1, size+1)]
if len(KEYS) != 6236 or len(LENGTHS) != 114:
    raise ValueError('unexpected sura inventory')
VALID = set(KEYS)


def dump(value):
    return (json.dumps(value, ensure_ascii=False, sort_keys=True) + '\n').encode()


def fetch(url):
    for attempt in range(3):
        try:
            with urlopen(url, timeout=150) as r:
                return r.read()
        except OSError:
            if attempt == 2:
                raise
            time.sleep(3)


def fold(text):
    return ' '.join(text.replace('\ufeff', '').split())


def center_rows(entries, *, omit=()):
    if [(s, a) for s, a, _ in entries] != KEYS:
        raise ValueError('incorrect verse inventory')
    result = []
    for s, a, text in entries:
        body = fold(html.unescape(re.sub(r'</?(?:br|div|p)\b[^>]*>', ' ', text, flags=re.I)))
        if (s, a) in omit:
            continue
        if not WORD.search(body) or re.search(r'</?[A-Za-z]', body):
            raise ValueError(f'empty or unknown markup at {s}.{a}')
        result.append((f'{s}.{a}', body))
    return result


def openiti_rows(raw, aligned):
    data = raw.decode('utf-8-sig')
    if not data.startswith('######OpenITI#') or '#META#Header#End#' not in data:
        raise ValueError('invalid OpenITI file')
    body = data.split('#META#Header#End#', 1)[1]
    body = re.sub(r'\bms\d+\b|PageV\d+P\d+', ' ', body)
    body = re.sub(r'(?m)^~~', ' ', body)
    if not aligned:
        rows = [fold(p) for p in re.split(r'(?m)^#+\s*\|*\s*', body) if WORD.search(p)]
        return [(str(i), t) for i, t in enumerate(rows, 1)], {}
    rows, skipped, seen = [], [], set()
    parts = re.split(r'(?m)^###\s*\|+([^\n]*)', body)
    if WORD.search(parts[0]):
        raise ValueError('unexpected text before verse headings')
    for heading, block in zip(parts[1::2], parts[2::2]):
        text = fold(re.sub(r'(?m)^# +', '', block))
        label = heading.strip()
        m = re.fullmatch(r'\[(\d+)\.(\d+)(?:-(\d+))?\]', label)
        if not m:
            if text or not re.match(r'^\[\d+\s*-', label):
                skipped.append(label[:80])
            continue
        s, a, b = int(m[1]), int(m[2]), int(m[3] or m[2])
        if (s, a) not in VALID or (s, b) not in VALID or a > b or not WORD.search(text):
            skipped.append(label)
            continue
        key = f'{s}.{a}' + (f'-{b}' if b != a else '')
        if key in seen:
            skipped.append(label)
            continue
        seen.add(key)
        rows.append((key, text))
    if not rows or len(skipped) > max(10, len(rows) // 20):
        raise ValueError(f'unresolved headings: {len(skipped)}, {skipped[:5]}')
    return rows, {'omitted_headings': skipped}


def measure(rows, aligned, fingerprints):
    covered, seen = set(), set()
    words = marked = repeated = overlaps = 0
    for ref, text in rows:
        if aligned:
            s, rest = ref.split('.')
            bounds = rest.split('-')
            covered.update((int(s), n) for n in range(int(bounds[0]), int(bounds[-1])+1))
        clean = re.sub(r'¬[^¥]*¥|\{[^{}]*\}|﴿[^﴾]*﴾|۞[^۞]*۞', ' ', text)
        tokens = WORD.findall(unicodedata.normalize('NFC', clean))
        if not tokens:
            continue
        key = sha(' '.join(MARK.sub('', t) for t in tokens).encode())
        if key in seen:
            repeated += 1
            continue
        seen.add(key)
        if key in fingerprints:
            overlaps += 1
        words += len(tokens)
        marked += sum(bool(MARK.search(t)) for t in tokens)
    fingerprints.update(seen)
    return dict(verses=len(covered) if aligned else None, unique_prose_words=words,
                marked_prose_words=marked, repeat_blocks=repeated, shared_blocks=overlaps,
                missing=[f'{s}.{a}' for s, a in KEYS if (s, a) not in covered] if aligned else [])


def study_tables(db, add):
    author = 'Tafsir Center for Quranic Studies'
    for table, field, title, wid in [
        ('ayah_content_irab', 'irabAyah1', 'Iʿrāb · Verse syntax', 'verse-syntax'),
        ('ayah_content_nozool', 'nozoolInfo', 'Asbāb al-nuzūl · Occasions of revelation', 'occasions'),
    ]:
        query = f'select surahNo,ayahNo,{field} from {table} order by 1,2'
        entries = db.execute(query).fetchall()
        if len(entries) != (201 if wid == 'occasions' else 6236):
            raise ValueError(table)
        rows = [(f'{s}.{a}', fold(re.sub(r'<br *?/?>', ' ', t, flags=re.I))) for s,a,t in entries
                if (s,a) in VALID and WORD.search(t)]
        if len(rows) != len(entries):
            raise ValueError('bad study reference')
        add(['tafsir-center', author, wid, title, 21, 'Verse study'], rows, dump(entries),
            'original.json', URL, CENTER, A, True, dict(database_sha256=DB, query=query))
    for table, field, wid, title in [
        ('word_content_meaning','meaning','lexicon','Glosses and roots'),
        ('word_content_sarf','sarf','morphology','Ṣarf · Morphology and roots'),
        ('word_content_irab','irabMushakkal','word-syntax','Iʿrāb · Word syntax and roots'),
        ('qeraat_info','content','readings','Qirāʾāt · Variant readings'),
    ]:
        note = ', t.note' if wid == 'readings' else ', NULL'
        query = (f'select w.surahNo,w.ayahNo,w.wordNoInAyah,w.wordText,w.root,t.{field}{note} '
                 f'from word_statistics w join {table} t using(surahNo,ayahNo,wordNo) order by 1,2,3,6')
        entries = db.execute(query).fetchall()
        groups = collections.defaultdict(list)
        gaps = {(43,20),(50,35)} if wid == 'readings' else set()
        for s,a,n,word,root,body,remark in entries:
            if (s,a) in gaps:
                continue
            group = groups[s,a]
            if n != len(group)+1:
                raise ValueError(f'word ordering {s}.{a}.{n}')
            group.append(f'{n}. {word} [{root}] ' + fold(body) + (' '+fold(remark) if remark else ''))
        if list(groups) != [k for k in KEYS if k not in gaps] or len(entries) != 77432:
            raise ValueError('incomplete word join')
        rows = [(f'{s}.{a}', ' • '.join(parts)) for (s,a),parts in groups.items()]
        add(['tafsir-center', author, wid, title, 21, 'Word study'], rows, dump(entries),
            'original.json', URL, CENTER, A, True, dict(database_sha256=DB, query=query))


def supplement(db, add):
    def layer(key, title, query, aligned, topic):
        entries = db.execute(query).fetchall()
        groups = collections.defaultdict(list)
        for row in entries:
            if aligned:
                s,a = row[:2]
                if (s,a) not in VALID:
                    raise ValueError('bad reference')
                ref = f'{s}.{a}'
                body = row[-1]
                if not body or not WORD.search(body):
                    continue
                if key == 'rasm':
                    body = f'{row[2]}. {row[3]} — {body}'
            else:
                ref = str(row[0])
                body = ' • '.join(x for x in row[1:] if isinstance(x,str) and WORD.search(x))
            body = body.replace('<br>', ' ')
            if not body or re.search(r'</?[a-zA-Z]', body):
                raise ValueError((key,ref,body[:70]))
            groups[ref].append(fold(body))
        rows = [(r,' • '.join(parts)) for r,parts in groups.items()]
        if not aligned and list(groups) != [str(i) for i in range(1,605 if key=='fawaid' else 115)]:
            raise ValueError('incomplete source')
        add(['tafsir-center','Tafsir Center for Quranic Studies',key,title,21,topic],
            rows,dump(entries),'original.json',URL,CENTER,A,aligned,
            dict(database_sha256=DB,query=query,source_rows=len(entries)))
    layer('tajwid','Taǧwīd · Recitation rules',
          'select surahNo,ayahNo,tajweed from ayah_content_tajweed order by 1,2',True,'Recitation')
    layer('rasm','Rasm · Qurʾānic orthography',
          'select surahNo,ayahNo,row_number() over (partition by surahNo,ayahNo order by id),word,rasm from word_content_rasm order by 1,2,3',True,'Orthography')
    layer('suras','Sura introductions and aims',
          'select * from surah_content order by surahNo',False,'Sura numbers')
    layer('fawaid','al-Muḫtaṣar · Fawāʾid',
          'select page,content from mokhtasar_fawaed order by page,rowid',False,'Page numbers')


def prepare(out, cache=None, *, extra_layers=False):
    source = (cache / 'local.db').read_bytes() if cache else fetch(f'{URL}/resolve/{CENTER}/quran.db')
    if sha(source) != DB:
        raise ValueError('database hash mismatch')
    out.mkdir(exist_ok=True, parents=True)
    (out / 'quran.db').write_bytes(source)
    del source
    db = sqlite3.connect((out / 'quran.db').resolve().as_uri() + '?mode=ro&immutable=1', uri=True)
    records, fingerprints, rejected = [], set(), []

    def add(meta, rows, raw, original, url, revision, licence, aligned, extra):
        author_id, author, work, title, century, topic = meta
        sid = 'tafsir-center' if licence == A else 'openiti-tafsir'
        key = f'{author_id}/{work}/{sid}'
        root = f'authors/{author_id}/works/{work}/{sid}'
        path = root + '/ar.csv'
        data = csv_bytes(rows)
        if not rows or len({r for r, _ in rows}) != len(rows):
            raise ValueError('invalid row inventory')
        stats = measure(rows, aligned, fingerprints)
        source_name = ('Tafsir Center for Quranic Studies (https://tafsir.net)' if licence == A
                       else 'OpenITI · ' + url.split('/')[-1])
        credit = f'{author}, {title}. {source_name}. {url}. {licence}. Layout and whitespace normalized.'
        notes = (f'{century}th c. · {topic}. ' if century != 21 else f'21st c. · {topic}. ')
        notes += (f"{stats['verses']}/6236 verse keys. " if aligned else '' if extra_layers else 'Paragraph references. ')
        if licence == B:
            notes += 'Tier B. Noncommercial, share alike. '
            if aligned:
                notes += 'Partial OpenITI witness. Print pagination unavailable. '
        else:
            notes += 'Source may include editorial notes. '
            if work == 'readings':
                notes += 'Q 43:20 and 50:35 omitted for missing and duplicate word keys. '
            if work == 'maalim':
                notes += 'Four apparently truncated passages omitted. '
            if work == 'jami-al-bayan':
                notes += 'Seven markup-only entries omitted. '
        notes += 'Vocalization unverified.'
        source_row = dict(id=key, author=author_id, work=work, source=sid, title=title,
                          licence=licence, credit=credit, url=url, notes=notes,
                          quality='source-etext', collection='tafsir' if aligned else 'quran-studies')
        v = dict(id=key+'/ar', author=author_id, work=work, source=sid, variant='ar',
                 path=path, format='csv', language='ar', licence=licence, credit=credit,
                 source_revision=revision, source_sha256=sha(raw), source_url=url, notes=notes,
                 bytes=len(data), sha256=sha(data), passages=len(rows), licence_tier=tier(licence),
                 store_eligible=licence == A, commercial_training_candidate=False,
                 split='unassigned', quality='source-etext')
        record = dict(authors=dict(id=author_id, name=author, works_path=f'authors/{author_id}/works'),
                      works=dict(id=author_id+'/'+work, author=author_id, work=work, title=title,
                                 directory=f'authors/{author_id}/works/{work}'),
                      sources=source_row, variants=v)
        attribution = dict(credit=credit, source=url, revision=revision, original=original,
                           rights=URL+'/blob/'+CENTER+'/README.md' if licence == A else
                           'https://doi.org/10.5281/zenodo.10007820', **extra)
        cc = 'by' if licence == A else 'by-nc-sa'
        files = {path: data, root+'/'+original: raw, root+'/attribution.json': dump(attribution),
                 root+'/LICENCE.txt': (credit+f'\nhttps://creativecommons.org/licenses/{cc}/4.0/\n').encode()}
        for name, payload in files.items():
            dest = out / name
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(payload)
        records.append(dict(record=record, stats=stats, files={k: sha(v) for k,v in files.items()}))
        print('ACCEPT', key, len(rows), stats['verses'], stats['unique_prose_words'],
              stats['marked_prose_words'], len(extra.get('omitted_headings', [])), flush=True)

    if extra_layers:
        supplement(db, add)
        db.close()
        (out/'audit.json').write_bytes(dump(dict(items=records, held=[])))
        return
    for src, *meta in json.loads((HERE/'tafsir_center.json').read_text()):
        query = ('select surahNo,ayahNo,Mukhtasarar from QuranTafseer' if src == 'mukhtasar'
                 else f'select sura,aya,tafsir from tafsir_{src}')
        entries = db.execute(query+' order by 1,2').fetchall()
        gaps = {(s,a) for s,a,t in entries if t == '<br>' or len(t) == 32767}
        known = {'tabary': {(4,168),(26,16),(26,205),(37,25),(37,62),(37,103),(50,13)},
                 'baghawy': {(4,43),(17,4),(18,10),(33,9)}}
        if gaps != known.get(src, set()):
            raise ValueError('unexpected gaps')
        add(meta, center_rows(entries, omit=gaps), dump(entries), 'original.json', URL, CENTER, A, True,
            dict(database_sha256=DB, query=query+' order by 1,2',
                 possible_truncation=[f'{s}.{a}' for s,a,t in entries if len(t)==32767]))
    study_tables(db, add)
    db.close()
    for x in json.loads((HERE/'tafsir_openiti.json').read_text()):
        url = f"https://github.com/{x['repo']}/blob/{x['revision']}/{x['path']}"
        try:
            raw = (cache / 'raw' / Path(x['path']).name).read_bytes() if cache else fetch(url.replace('github.com/', 'raw.githubusercontent.com/').replace('/blob/', '/'))
            if len(raw) != x['bytes'] or git_blob(raw) != x['blob']:
                raise ValueError('wrong source bytes')
            rows, extra = openiti_rows(raw, x['aligned'])
            add([x[k] for k in ('author_id','author','work_id','title','century','topic')],
                rows, raw, 'original.txt', url, x['revision'], B, x['aligned'], extra)
        except (ValueError, OSError) as exc:
            print('HELD', x['path'], str(exc)[:240], flush=True)
            rejected.append(x['path'])
    (out/'audit.json').write_bytes(dump(dict(items=records, held=rejected)))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path)
    parser.add_argument('--cache', type=Path)
    parser.add_argument('--supplement', action='store_true')
    args = parser.parse_args()
    prepare(args.folder, args.cache, extra_layers=args.supplement)
