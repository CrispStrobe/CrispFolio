#!/usr/bin/env python3
"""Generate the VN language-edition exclusion register; no network or publication."""
import argparse
import collections
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
REASONS = {
    'hold': ('rights-hold', 'Obtain explicit source rights, identity and attribution; otherwise seek an independent edition.'),
    'access-denied': ('access-blocked', 'Do not retry or bypass VN access. Seek a separately authorized export or independent source.'),
    'export-error': ('export-invalid', 'Request a corrected source-attributed export; otherwise find an independent edition.'),
    'rights-review': ('rights-review', 'Check the exact edition, translator, copyright and redistribution grant before acquisition.'),
    'incomplete': ('incomplete', 'Find a complete independent witness or register only demonstrably cleared partial coverage.'),
}
LEGACY = {
    ('elementatio-theologica-proclus', 'grc'): {
        'category': 'legacy-reader-hold',
        'reason': 'Dodds 1933/1963 source credit specifies propositions 1–65, whereas the previously mirrored TEI has 211. Rights for 66–211 are not evidenced; withhold the entire original reader offer pending a separately verified scope-limited witness.',
        'next_action': 'Obtain explicit scope rights or independently clear a 1–65-only witness. Review historical HF catalogue/raw exposure separately; preserve immutable audit history.',
        'hf_revision': 'ddcb4899a1c22bb6ebe4d3b75502f6021de8b0d2',
        'sha256': 'e5557ba3ed23191a2ef12b68ba4b96987f0ccf990cceaaa46caed298a4dbf297',
    },
    ('proclus-in-platonis-cratylum', 'en'): {
        'category': 'legacy-reader-hold',
        'reason': 'Taylor 1804 historical translation contains modern VN bracketed supplements with no separately evidenced grant. Existing reader exclusion retained.',
        'next_action': 'Use a separately cleared historical Taylor witness; retain the immutable receipt and review historical HF catalogue/raw exposure separately.',
        'sha256': '855e9b765b8652b04c691fba27f836db7c300a01bd5aae692cec25773510d583',
    },
}
PARTIAL = {
    ('caietani-commentaria-in-primam-partem', 'es'): (281, 586),
    ('caietani-quaestiones-de-sacramentis', 'en'): (1, 31),
}


def load(name):
    return json.loads((ROOT / name).read_text())


def build():
    inv = load('vetera_library_inventory.json')
    alternatives = load('vn_alternative_sources.json')
    originals = {w['slug']: w for w in load('vetera_novis_works.json')['works']
                 if w['language'] in w['available_languages']}
    records, partial, states = [], [], collections.Counter()
    seen = set()
    for w in inv['rows']:
        key = w['slug'], w['language']
        assert key not in seen, key
        seen.add(key)
        info = w.get('inspection', {})
        state = info.get('state', w['status'])
        states[state] += 1
        base = {k: w[k] for k in ('slug', 'language', 'author', 'title', 'work_url')}
        base['catalogue_state'] = state
        coverage = info.get('coverage') or {}
        if key in PARTIAL or (state == 'published-verified' and coverage.get('scope') == 'partial'
                              and coverage.get('original_only', 0) > 0):
            got, total = PARTIAL[key] if key in PARTIAL else (
                coverage['shared'], coverage['shared'] + coverage['original_only'])
            assert state == 'published-verified', key
            partial.append(dict(base, published_sections=got, original_sections=total,
                                missing_sections=total-got,
                                next_action='Seek a separately cleared witness for missing sections; never infer or silently fill them.'))
        if key in LEGACY:
            rec = dict(base, **LEGACY[key])
        elif state in REASONS:
            category, action = REASONS[state]
            reason = info.get('reason') or (
                'Catalogue marks this language/work incomplete; missing coverage has not been measured.'
                if state == 'incomplete' else
                'Exact edition rights not yet established; not a redistribution grant.')
            rec = dict(base, category=category, reason=reason, next_action=action)
        else:
            continue
        if info.get('licence'):
            rec['reported_licence'] = info['licence']
        if info.get('sources'):
            rec['reported_sources'] = info['sources']
        if rec['category'] == 'access-blocked':
            rec['vn_retry_allowed'] = False
        orig = originals.get(w['slug'])
        if orig and orig['language'] != w['language']:
            rec['existing_vn_original'] = {k: orig[k] for k in ('language', 'licence', 'file', 'sha256')}
            rec['existing_vn_original']['note'] = 'Already mirrored VN original, not an independent replacement or clearance of this translation.'
            if orig['slug'].startswith('cursus-philosophicus-thomisticus'):
                rec['existing_vn_original']['note'] += ' Reiser underlying edition rights still require audit before new reuse.'
        rec['alternatives'] = alternatives.get(':'.join(key), [])
        rec['alternative_status'] = 'leads-recorded' if rec['alternatives'] else 'unresolved'
        records.append(rec)
    assert set(LEGACY).issubset(seen) and set(PARTIAL).issubset(seen)
    assert set(alternatives).issubset({r['slug']+':'+r['language'] for r in records})
    counts = dict(sorted(collections.Counter(r['category'] for r in records).items()))
    records.sort(key=lambda r: (r['category'], r['slug'], r['language']))
    return {'schema': 1, 'checked': inv['checked'],
            'policy': 'Per-language exclusions. Incomplete and unreviewed are not a finding of copyright restriction. No blocked access bypass; no new use of uncertain rights. Alternative leads are not acquisition permits.',
            'inventory_rows': len(seen), 'inventory_states': dict(sorted(states.items())),
            'uninspected_candidates': states['candidate'], 'counts': counts,
            'records': records, 'partial_published': partial,
            'legacy_exposure': load('vn_legacy_exposure.json')}


def esc(value):
    return str(value).replace('|', '\\|').replace('\n', ' ')


def markdown(d):
    lines = ['# Vetera Novis: withheld editions and independent-source queue', '',
             'Generated by `python tool/generate_vn_withheld.py` from the official catalogue snapshot, inspection records, earlier receipts, and curated independent-source leads.',
             '', d['policy'], '',
             'Tier A: PD/CC0/permissive. Tier B: explicit SA/NC/GPL grants, opt-in. No ND, research-only, unknown, permission-limited or unverified component rights.',
             '', f"**{d['inventory_rows']} language rows; {len(d['records'])} exclusion records, {len(d['partial_published'])} additional partial published witnesses, {d['uninspected_candidates']} untouched candidates**. Untouched candidates are not rights holds; inspect them separately.",
             '', '| Category | Rows |', '|---|---:|']
    for k,v in d['counts'].items():
        lines.append(f'| {k} | {v} |')
    lines += ['', '## Edition-level register', '',
              '| Work / language | Category | Evidence / reason | Alternative-source status |',
              '|---|---|---|---|']
    for r in d['records']:
        name = f"[{r['author']}: {r['title']}]({r['work_url']}) · `{r['language']}`"
        leads = '; '.join(a['status'] for a in r['alternatives']) or 'Unresolved'
        lines.append('| '+' | '.join(map(esc,[name,r['category'],r['reason'],leads]))+' |')
    lines += ['', '## Independent-source leads', '',
              'Existing reader items are distinct witnesses, not evidence that the VN edition is cleared. Historical scan/catalogue leads are not HQ digital acquisitions. Verify the precise licence and edition before copying. The existing VN originals preserved in the JSON are **not independent alternatives** and never establish translation rights.', '']
    for r in d['records']:
        if not r['alternatives']:
            continue
        lines.append(f"### {r['author']}: {r['title']} ({r['language']})")
        for a in r['alternatives']:
            label = a['status']
            if a.get('url'): label = f"[{label}]({a['url']})"
            lic = a.get('licence') or 'rights not newly cleared'
            ids = a.get('reader_ids',[]) + ([a['reader_id']] if a.get('reader_id') else [])
            lines.append(f"- {label}; {lic}; {a['coverage']}." + (' Reader: '+', '.join('`'+i+'`' for i in ids)+'.' if ids else ''))
        lines.append('')
    lines += ['## Published partial coverage (not full translations)', '',
              '| Work/language | Published / original sections | Missing |',
              '|---|---:|---:|']
    for r in d['partial_published']:
        lines.append(f"| {esc(r['title'])} ({r['language']}) | {r['published_sections']}/{r['original_sections']} | {r['missing_sections']} |")
    lines += ['', '## Historical raw HF exposure', '',
              'Two previously published composites/scope-mismatched witnesses are recorded as legacy reader holds. Both are excluded from generated reader offers. The exact two legacy files and their variant/manifest records were confirmed active at HF revision 5b80c02da41c3074e8b9d6c62952dbba4d87b460. See tool/vn_legacy_exposure.json. The rebuild and reacquisition guards exclude them; python tool/vn_legacy_holds.py --publish is prepared for the next VN job to remove only these exact active paths and catalogue entries with digest/parent checks. Remote quarantine is pending; historical immutable receipts remain intact. Do not treat an immutable historical URL as permission to redistribute.', '',
              'See `tool/vn_withheld_editions.json` for machine-readable reasons, reported source declarations, prior original references, alternative leads, and per-edition next actions.', '']
    return '\n'.join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    d = build()
    outputs = {ROOT / 'vn_withheld_editions.json': json.dumps(d, ensure_ascii=False, indent=2)+'\n',
               ROOT.parent / 'docs/VN-WITHHELD-EDITIONS.md': markdown(d)}
    for path, data in outputs.items():
        if args.check:
            if not path.exists() or path.read_text() != data:
                raise SystemExit(f'Stale generated file: {path}')
        else:
            path.write_text(data)
    print(f"{len(d['records'])} exclusions; {len(d['partial_published'])} partial published; {d['uninspected_candidates']} uninspected")


if __name__ == '__main__':
    main()
