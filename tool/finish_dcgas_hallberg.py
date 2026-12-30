#!/usr/bin/env python3
"""One consolidated release: immutable readback, mixed publication, guarded reader data."""
import collections
import concurrent.futures
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path.cwd()
sys.path.insert(0, str(ROOT / 'tool'))
DC_REV = 'f741f5efa17713bfb068ea528b233fa56a5db841'
DC_RELEASE = '33f690f3d32938cea5a7ac70b23e92ca08ae7c5fe7f9ee4da0216b54457de1a2'
DC_AUDIT = '92fa71301614abd1183a7a6ce95d6aab67257a9ee42a35fcf51cbc44586cfdbd'
MIX_AUDIT = '5a1204d8297c01668906292bed7032536fb872bf7506d085a1af08f48ff1c787'
MIX_BASE = 'a06b41115199ae97a6176890d811d475a18bc0e2'
MIX_PATH = 'audit/hallberg-mixed-' + MIX_AUDIT + '.json'
REPO = 'cstr/crispfolio-sources'
MIX_IDS = {'hq-arabic.60808479', 'hq-arabic.69241384', 'hq-arabic.79150957', 'hq-arabic.97027908'}
MIX_B = MIX_IDS - {'hq-arabic.60808479'}

def require(ok, message):
    if not ok:
        raise ValueError(message)

def sha(data):
    return hashlib.sha256(data).hexdigest()

def raw(path, rev):
    from huggingface_hub import hf_hub_download
    return Path(hf_hub_download(REPO, path, repo_type='dataset', revision=rev)).read_bytes()

def local(work, name, data):
    p = work / name
    p.write_bytes(data)
    return p

def read_lines(data):
    return [json.loads(x) for x in data.splitlines()]

def exact_catalogue(records, data):
    catalogue = read_lines(data)
    table = {v['id']: v for v in catalogue}
    require(len(table) == len(catalogue), 'duplicate variant IDs')
    require(all(table.get(r['variants']['id']) == r['variants'] for r in records), 'variant catalogue mismatch')

def verify_payloads(records, rev):
    expected = {}
    for rec in records:
        v = rec['variants']
        require(v['path'] not in expected, 'duplicate witness path')
        expected[v['path']] = (v['bytes'], v['sha256'])
        if 'original_path' in v:
            require(v['original_path'] not in expected, 'duplicate preserved original')
            expected[v['original_path']] = (v['original_bytes'], v['original_sha256'])
    def one(item):
        path, pin = item
        b = raw(path, rev)
        require((len(b), sha(b)) == pin, 'object byte/hash mismatch: ' + path)
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        list(pool.map(one, expected.items()))
    print('Independent object SHA-256/size checks:', len(expected), 'revision:', rev, flush=True)
    return expected

def verify_dc(work):
    require(sha((ROOT / 'tool/dcgas_full_pins.json').read_bytes()) == DC_RELEASE, 'reviewed pin registry changed')
    p = 'audit/dcgas-full-publication-' + DC_RELEASE + '.json'
    receipt = raw(p, DC_REV)
    d = json.loads(receipt)
    require(d['release_id'] == DC_RELEASE and d['count'] == 308, 'wrong DCGAS receipt')
    require(d['audit'] == 'audit/dcgas-full-audit-' + DC_AUDIT + '.json', 'wrong full audit path')
    audit = raw(d['audit'], DC_REV)
    require(sha(audit) == DC_AUDIT, 'full audit SHA mismatch')
    a = json.loads(audit)
    records = d['records']
    require(records == a['records'] and len(records) == 308, 'full audit records differ')
    require(len({r['variants']['id'] for r in records}) == 308, 'duplicate DCGAS IDs')
    require(collections.Counter(r['variants']['language'] for r in records) == {'grc':216,'ar':92}, 'DCGAS language counts')
    require(collections.Counter(r['variants']['tier'] for r in records) == {'B':307,'A':1}, 'DCGAS tier counts')
    combined = []
    for batch in d['batch_receipts']:
        b = raw(batch['path'], DC_REV)
        require(sha(b) == batch['sha256'], 'batch receipt hash')
        part = json.loads(b)
        require(part['release_id'] == DC_RELEASE, 'batch release mismatch')
        combined.extend(part['records'])
    require(len(d['batch_receipts']) == 5 and combined == records, 'batch coverage mismatch')
    coverage = raw(d['coverage'], DC_REV)
    require(d['coverage'] == 'audit/dcgas-full-coverage-' + sha(coverage) + '.jsonl', 'coverage hash mismatch')
    require(read_lines(coverage) == a['coverage'] and len(a['coverage']) == 92, 'coverage records mismatch')
    cat = raw('catalog/variants.jsonl', DC_REV)
    exact_catalogue(records, cat)
    pins = verify_payloads(records, DC_REV)
    original = [v for v in pins.values() if v[1] == 'a87c5d90db09460dcef0378f430728d0898f05bb18b998da42dc3479266f96fd']
    require(len(pins) == 309 and original == [(8314,'a87c5d90db09460dcef0378f430728d0898f05bb18b998da42dc3479266f96fd')], 'original repair evidence missing')
    local(work, 'dc-receipt.json', receipt)
    local(work, 'dc-variants.jsonl', cat)
    local(work, 'dc-coverage.jsonl', coverage)
    print('Verified DCGAS receipt SHA-256', sha(receipt), flush=True)

def verify_publish_mixed(work):
    from huggingface_hub import HfApi
    review = ROOT / 'tool/hallberg_mixed_review.json'
    require(sha(review.read_bytes()) == MIX_AUDIT, 'mixed reviewed audit changed')
    api = HfApi()
    rev = api.repo_info(REPO, repo_type='dataset', revision='main').sha
    if MIX_PATH not in set(api.list_repo_files(REPO, repo_type='dataset', revision=rev)):
        base = work / 'hallberg-baseline'
        cache = work / 'hallberg-cache'
        out = work / 'hallberg-output'
        for p in (base,cache,out): p.mkdir(exist_ok=True)
        for t in ('authors','variants'):
            local(base,t+'.jsonl',raw('catalog/'+t+'.jsonl', MIX_BASE))
        result = subprocess.run([sys.executable,'tool/hallberg_mixed.py',str(cache),str(base),str(out),str(review),'--publish'],check=False,text=True,capture_output=True)
        print(result.stdout, flush=True)
        if result.returncode:
            print(result.stderr, file=sys.stderr, flush=True)
            result.check_returncode()
        m = re.findall(r'Verified HF revision:\s*([0-9a-f]{40})',result.stdout)
        require(len(m) == 1, 'no immutable mixed publication revision')
        rev = m[0]
    else:
        print('Existing mixed audit present; no upload', rev, flush=True)
    receipt = raw(MIX_PATH, rev)
    require(receipt == review.read_bytes() and sha(receipt) == MIX_AUDIT, 'mixed audit readback mismatch')
    d = json.loads(receipt)
    require(d['baseline'] == MIX_BASE and len(d['records']) == 4, 'mixed baseline/count mismatch')
    require(collections.Counter(r['variants']['tier'] for r in d['records']) == {'A':1,'B':3}, 'mixed tiers')
    for r in d['records']:
        v,s = r['variants'],r['sources']
        require(v['original_licence'] == s['rights']['original_licence'] and v['original_licence_uri'] == s['rights']['original_uri'], 'original grant lost')
        require(v['original_licence_uri'] in v['credit'] and v['licence'] in v['credit'], 'dual credit missing')
    cat = raw('catalog/variants.jsonl', rev)
    exact_catalogue(d['records'], cat)
    require(len(verify_payloads(d['records'], rev)) == 4, 'mixed object count')
    local(work,'mix-receipt.json',receipt)
    local(work,'mix-variants.jsonl',cat)
    local(work,'mix-revision.txt',rev.encode())
    print('Verified mixed audit', MIX_AUDIT, 'revision', rev, flush=True)

def replace_once(path, old, new):
    p = ROOT / path
    s = p.read_text(encoding='utf-8')
    require(s.count(old) == 1, 'concurrent change or unexpected source: ' + path + ': ' + old[:80])
    p.write_text(s.replace(old,new,1), encoding='utf-8')

def materialize(work):
    from dcgas_full_reader import materialize as dc_materialize
    from hallberg_mixed_reader import materialize as mix_materialize
    from hq_reader_files import generated_rows
    from dcgas_index import rows as dc_rows
    from hq_etext_index import rows as hq_rows
    from arabic_coverage import generate, catalogue_rows
    from hallberg_reader_index import reader_id
    mix_rev = (work/'mix-revision.txt').read_text()
    require(re.fullmatch(r'[0-9a-f]{40}',mix_rev), 'invalid mixed revision')
    require(sha((ROOT/'tool/dcgas_full_pins.json').read_bytes()) == DC_RELEASE and sha((ROOT/'tool/hallberg_mixed_review.json').read_bytes()) == MIX_AUDIT, 'review changed on fresh main')
    old_dc = generated_rows('dcgas')
    old_hq = generated_rows('hq-arabic')
    require(len(old_dc) == 22 and len(old_hq) == 1589, 'main reader counts changed; reconcile instead of overwriting')
    require(not (ROOT/'tool/dcgas_full_reader.json').exists() and not (ROOT/'tool/hallberg_mixed_reader.json').exists(), 'reader registry already exists; reconcile')
    require(dc_materialize(work/'dc-receipt.json',DC_REV,work/'dc-variants.jsonl',work/'dc-coverage.jsonl') == 308, 'DC materialization count')
    require(mix_materialize(work/'mix-receipt.json',mix_rev,work/'mix-variants.jsonl') == 4, 'mixed materialization count')
    subprocess.run([sys.executable,'tool/generate_works.py','.','dcgas','hq-arabic'],check=True)
    generate()
    if __import__('shutil').which('dart'):
        subprocess.run(['dart','format','packages/folio_import/lib/src/arabic_coverage.g.dart'],check=True)
    dc = generated_rows('dcgas')
    hq = generated_rows('hq-arabic')
    expected_dc = ['\t'.join(r).rstrip('\t') for r in dc_rows()]
    expected_hq = ['\t'.join(r).rstrip('\t') for r in hq_rows('hq-arabic')]
    require(dc == expected_dc and hq == expected_hq, 'generated split reader rows differ')
    require(len(dc) == 330 and len(hq) == 1593 and set(old_dc) <= set(dc) and set(old_hq) <= set(hq), 'existing pins not preserved')
    drows = [x.split('\t') for x in dc]
    hrows = [x.split('\t') for x in hq]
    require(len({r[0] for r in drows}) == 330 and len({r[0] for r in hrows}) == 1593, 'duplicate reader IDs')
    require(collections.Counter(r[1] for r in drows) == {'grc':220,'ar':110}, 'DCGAS final languages')
    require(collections.Counter(r[7] for r in drows) == {'CC-BY-SA-4.0':329,'CC-BY-4.0':1}, 'DCGAS final rights')
    require(sum(r[6].endswith('|'+DC_REV) for r in drows) == 308, 'DCGAS final revision count')
    mix = {r[0]:r for r in hrows if r[0] in MIX_IDS}
    require(set(mix) == MIX_IDS and all(r[6].endswith('|'+mix_rev) for r in mix.values()), 'mixed reader revision')
    require({k for k,r in mix.items() if r[7] != 'CC-BY-4.0'} == MIX_B, 'mixed store tier')
    all_cv = list(catalogue_rows())
    cv = {r['reader']:r for r in all_cv}
    require(len(cv) == len(all_cv), 'duplicate Arabic evidence')
    require(sum(r['reader'] in cv for r in read_lines((work/'dc-coverage.jsonl').read_bytes())) == 92, 'DCGAS Arabic evidence count')
    for r in drows+hrows:
        if r[1] == 'ar' and (r[6].endswith('|'+DC_REV) or r[0] in MIX_IDS):
            path,digest,_ = r[6].split('|')
            require((cv[r[0]]['path'],cv[r[0]]['sha256']) == (path,digest), 'generated Arabic evidence mismatch '+r[0])
    fam = ROOT/'tool/dcgas_full_work_families.json'
    f = json.loads(fam.read_bytes())
    published = {r['variants']['id']:r['variants'] for r in json.loads((work/'dc-receipt.json').read_bytes())['records']}
    n=0
    for family in f['families']:
        for member in family['members']:
            if member['status'] == 'reviewed-staged':
                require(published[member['id']]['path'] == member['path'], 'work family source mismatch')
                member['status']='verified-published'
                member['revision']=DC_REV
                n+=1
    require(n == 78 and len(f['families']) == 33, 'work-family coverage mismatch')
    f['note']='Verified work-level source-family candidates only; never inferred passage links. Newly published members pin the exact HF revision.'
    fam.write_text(json.dumps(f,ensure_ascii=False,sort_keys=True,separators=(',',':'))+'\n',encoding='utf-8')
    c='packages/folio_import/lib/src/collections.dart'
    replace_once(c,'22 scholarly TEI editions (18 Arabic, 4 Greek): Aristotle, Galen, Proclus, Porphyry, Ḥunayn and the Fihrist','330 scholarly TEI editions (110 Arabic, 220 Greek): Greek philosophy, medicine and Arabic translations')
    replace_once(c,"      'Optional Tier B downloads; not offered in store builds.',\n      'Original TEI, including editions with deliberately removed pointing.',","      '329 optional Tier B editions excluded from store builds; one Tier A edition. See individual licences.',\n      'Original TEI, including editions with deliberately removed pointing; one reviewed repair retains its original.',")
    replace_once(c,"notes: const ['Vowel marks vary by edition. Some books include modern introductions.'],","notes: const ['Vowel marks vary by edition. Some books include modern introductions.', 'Four separately licensed modern translations retain both grants; three are optional Tier B.'],")
    p='packages/folio_import/test/collections_test.dart'
    replace_once(p,"('hq-arabic', 140 + 1449),","('hq-arabic', 140 + 1449 + 4),")
    replace_once(p,"('dcgas', 22),","('dcgas', 330),")
    replace_once(p,"expect(works.map((w) => w.id).toSet(), hasLength(22));","expect(works.map((w) => w.id).toSet(), hasLength(330));")
    replace_once(p,"expect(works.where((w) => w.language == 'grc'), hasLength(4));","expect(works.where((w) => w.language == 'grc'), hasLength(220));\n        expect(works.where((w) => w.language == 'ar'), hasLength(110));\n        expect(works.where((w) => w.licence == 'CC-BY-4.0'), hasLength(1));\n        expect(works.where((w) => w.licence == 'CC-BY-SA-4.0'), hasLength(329));\n        expect(works.where((w) => w.place.endsWith('|"+DC_REV+"')), hasLength(308));")
    replace_once(p,"            additions.contains(work.id)\n                ? '28097b188caa1bbda270974d8320280b7fda93f0'\n                : '7780b56659e0eac7a17d02d2bcab84089e188b96',","            revision == '"+DC_REV+"'\n                ? '"+DC_REV+"'\n                : additions.contains(work.id)\n                ? '28097b188caa1bbda270974d8320280b7fda93f0'\n                : '7780b56659e0eac7a17d02d2bcab84089e188b96',")
    replace_once(p,"expect(work.language, work.id.endsWith('-gr1') ? 'grc' : 'ar');","expect(work.language, RegExp(r'-gr\d+$').hasMatch(work.id) ? 'grc' : 'ar');")
    replace_once(p,"          expect(path, endsWith('/${work.language}-tei.xml'));\n          expect(entry.info().licence.corpusTier, CorpusTier.b);\n          expect(entry.info().licence.storeSafe, isFalse);","          expect(path, endsWith('/${work.language}-tei.xml'));\n          final permissive = work.licence == 'CC-BY-4.0';\n          expect(entry.info().licence.corpusTier, permissive ? CorpusTier.a : CorpusTier.b);\n          expect(entry.info().licence.storeSafe, permissive);")
    p='packages/folio_import/test/hq_etext_test.dart'
    replace_once(p,"('hq-arabic', 140 + 1449)","('hq-arabic', 140 + 1449 + 4)")
    replace_once(p,"        expect(additions, hasLength(1449));","        expect(additions, hasLength(1449));\n        final mixed = works.where((w) => w.place.endsWith('|"+mix_rev+"'));\n        expect(mixed.map((w) => w.id).toSet(), "+str(sorted(MIX_IDS)).replace('[','{').replace(']','}')+");")
    replace_once(p,"        expect(entry.info().licence.storeSafe, isTrue);","        const mixedTierB = {'hq-arabic.69241384', 'hq-arabic.79150957', 'hq-arabic.97027908'};\n        expect(entry.info().licence.storeSafe, !mixedTierB.contains(work.id));")
    p='tool/test_dcgas_index.py'
    replace_once(p,"self.assertEqual(len(reader), 22)","self.assertEqual(len(reader), 330)")
    replace_once(p,"self.assertEqual(len({r[0] for r in reader}), 22)","self.assertEqual(len({r[0] for r in reader}), 330)\n        self.assertEqual(sum(r[1]=='ar' for r in reader),110)\n        self.assertEqual(sum(r[1]=='grc' for r in reader),220)\n        self.assertEqual(sum(r[7]=='CC-BY-4.0' for r in reader),1)")
    replace_once(p,"self.assertEqual(reader[len(items):], supplement)","self.assertEqual(reader[len(items):22], supplement)")
    # Replace the exact known three-line block without matching unrelated tests.
    pp=ROOT/p
    ss=pp.read_text()
    i=ss.index("        generated = ROOT/'packages/folio_import/lib/src/works/dcgas.g.dart'")
    j=ss.index('\n\n    def test_coverage_matches_all_pins',i)
    pp.write_text(ss[:i]+"        from hq_reader_files import generated_rows\n        self.assertEqual(generated_rows('dcgas'), ['\\t'.join(r).rstrip('\\t') for r in reader])"+ss[j:])
    p='tool/test_hq_etext_index.py'
    replace_once(p,"        self.assertEqual(len(extra_books), 1449)","        self.assertEqual(len(extra_books), 1449)\n        mixed=json.loads((index.ROOT/'tool/hallberg_mixed_reader.json').read_text())\n        self.assertEqual(len(mixed['records']),4)\n        extra_books += [dict(r['variants'],revision=mixed['revision']) for r in mixed['records']]")
    replace_once(p,"140+1449),","140+1449+4),")
    replace_once(p,'            self.assertTrue(all(r[7] in ("CC-BY-4.0","LicenseRef-Public-Domain") and r[8] for r in rows))','            mixed_b={"hq-arabic.69241384":"CC-BY-NC-SA-4.0","hq-arabic.79150957":"CC-BY-NC-4.0","hq-arabic.97027908":"CC-BY-SA-4.0"}\n            self.assertTrue(all(r[8] and (r[7]==mixed_b[r[0]] if r[0] in mixed_b else r[7] in ("CC-BY-4.0","LicenseRef-Public-Domain")) for r in rows))')
    p='PLAN.md'
    replace_once(p,'  - [ ] Publish verified HF batches, pin full reader and coverage after object readback, verify collection tests; preserve previous editions and shared catalogue writes.','  - [x] Publish verified HF batches, pin full reader and coverage after object readback; preserve 22 previous editions. 330 total (220 Greek, 110 Arabic), HF '+DC_REV+'. Passage-level alignment remains separate.')
    replace_once(p,'- [ ] **HALL-MIXED**','- [x] **HALL-MIXED**')
    replace_once(p,'Publish with next corpus batch after the two current writer jobs; pin separate reader/mark evidence.','Published in the consolidated release; separate reader/mark evidence pinned at HF '+mix_rev+'.')
    for name,old,append in (
        ('docs/dcgas-full-expansion.md','Publication remains pending until verified.','Verified immutable HF revision '+DC_REV+'. Independently rehashed all 308 reader objects plus the separate original repaired TEI, exact audit, five batch receipts and 92 coverage rows. Reader catalogue contains 330 editions (220 Greek, 110 Arabic; 329 Tier B and 1 Tier A); 22 previous pins retained. Work-family candidate status is publication-only, not passage alignment.'),
        ('docs/hallberg-mixed-translation-review.md','Four eligible additional records are staged; no reader pin until exact immutable HF receipt, source byte/hash and variant-catalogue equality checks.','Four additional editions are verified and pinned at immutable HF revision '+mix_rev+'. Exact audit SHA-256 '+MIX_AUDIT+'; four source byte/hash and variant-catalogue readbacks passed. Both grants retained and three Tier B editions excluded from store builds.')):
        replace_once(name,old,append)
    replace_once('docs/hallberg-mixed-translation-review.md','Publish as part of the next consolidated corpus job rather than consume another hosted run while the Hallberg/SCTA and DCGAS writers are queued.','The preceding Hallberg/SCTA and DCGAS jobs completed before this consolidated publication; no duplicate uploads were required.')
    print('Reader counts and all split catalogue rows verified; 22 older DCGAS and 1589 previous HQ Arabic rows preserved.',flush=True)

if __name__ == '__main__':
    phase,folder=sys.argv[1:]
    work=Path(folder).resolve()
    work.mkdir(parents=True,exist_ok=True)
    if phase=='verify-publish':
        verify_dc(work)
        verify_publish_mixed(work)
    elif phase=='materialize':
        materialize(work)
    else:
        raise SystemExit('unknown phase')
