"""Validate the reviewed Arabic-only volume bundle before publishing."""
import json
import unicodedata
from pathlib import Path
from mirror_arabic_vocalized import WORD, csv_bytes, publish, sha, stats
from screen_tusi import COUNTS

EXPECTED = {
    "authors/al-tusi/works/tahdhib-al-ahkam/thaqalayn/ar-vol-1-vocalized.csv": "65143f76e65918cba15fbc3de4e0016297afa67f778b674b3ff6451a249fe433",
    "authors/al-tusi/works/tahdhib-al-ahkam/thaqalayn/source-reports.json": "b9e8e257c55b8ba3eb7b52654667d25b6b5676d4b98e06f5c68c079aed5c2021",
    "authors/al-tusi/works/tahdhib-al-ahkam/thaqalayn/LICENCE.txt": "91dcb0afdf9bc718191c331165112156abb9346cbc790e9f41d61bf2b23169cc",
    "audit/arabic-vocalized.json": "c028a8a99bce569808dd041bc85564346a95fc501d6f1c98fca8358c3d3cb6f0"
}
SAMPLES = {
    "/hadith/41/1/4/1": "d0fb63d7c466c0ff8cfdeab13f07151ee03d50504bff1f66efaac3761d8b03a5",
    "/hadith/41/1/1/1": "d779d1357784271fd892d82d9d163f3c037989beb5ea69b7678c7c4518d25916",
    "/hadith/41/1/1/11": "a7725dfc4a8a9f8e65c71d3bc6cff83f1859c965bd366be2ecd3f3fb0609686f",
    "/hadith/41/1/23/1": "84e0bcddf8cf6b47356bfd5d18ae8ef50bdc9b977a6aa71a4295003d1223a337",
    "/hadith/41/1/13/1": "24e5b4bb4fcb82d192e508b91b225e3b9062560ce1ad96578e9a4b56369b0597"
}


def verify(folder):
    files = {path: (folder / path).read_bytes() for path in EXPECTED}
    for path, digest in EXPECTED.items():
        if sha(files[path]) != digest:
            raise ValueError(f'wrong input hash: {path}')
    audit = files.pop('audit/arabic-vocalized.json')
    record, = json.loads(audit)['records']
    v = record['variants']
    csv = files.pop(v['path'])
    source = files[v['path'].rsplit('/', 1)[0] + '/source-reports.json']
    if v['licence'] != 'CC-BY-4.0' or v['source_sha256'] != sha(source) or v['sha256'] != sha(csv):
        raise ValueError('inconsistent provenance')
    entries = json.loads(source)
    refs = [f'/hadith/41/1/{n}/{i}' for n, (count, _) in enumerate(COUNTS) for i in range(1, count+1)]
    if [e['reference'] for e in entries] != refs or len(refs) != 1541:
        raise ValueError('incorrect report inventory')
    rows = []
    for e in entries:
        ref, raw = e['reference'], e['arabic']
        if sha(raw.encode()) != e['sha256'] or e['url'] != 'https://thaqalayn.com' + ref:
            raise ValueError(ref)
        text = ' '.join(raw.split())
        tokens = WORD.findall(unicodedata.normalize('NFC', text))
        if not tokens or (ref in SAMPLES and sha(' '.join(tokens).encode()) != SAMPLES[ref]):
            raise ValueError(f'check against individual report: {ref}, words={len(tokens)}')
        rows.append((ref.removeprefix('/hadith/').replace('/', '.'), text))
    if csv_bytes(rows) != csv or stats(rows) != v['coverage']:
        raise ValueError('CSV does not replay')
    print(v['coverage'], flush=True)
    return {v['path']: csv}, [record], audit, files


if __name__ == '__main__':
    data, records, audit, auxiliary = verify(Path('review-tusi'))
    publish(data, records, audit, tier_metadata=True, auxiliary=auxiliary)
