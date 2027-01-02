#!/usr/bin/env python3
"""Deterministic Wave 4 Reformed & Puritan library builder and HF publisher.

Adds the final 46 individually CC0-verified Tier A classics from Text Creation
Partnership (EEBO-TCP and Evans-TCP) without touching Waves 1–3:
  - Puritan & Elizabethan landmarks: Isaac Ambrose (Looking unto Jesus),
    John Lightfoot (Works), Thomas Adams (2 Peter), Henry Smith (Sermons),
    Arthur Hildersham (Psalm 51 & John 4), Richard Greenham (Workes),
    Richard Rogers (Seven Treatises), John Dod & Robert Cleaver (Proverbs),
    George Swinnock (Christian-Man's Calling & Incomparableness of God),
    William Bates (Four Last Things), John Howe (Redeemer's Tears), Thomas
    Taylor (Titus), Joseph Caryl (Job Ch. 32–34), Thomas Gataker, Thomas Case.
  - Continental & British Reformers: Johannes Wollebius (Abridgment of Christian
    Divinitie), Philippe de Mornay (Trewnesse of the Christian Religion),
    Martin Luther (Galatians 1575 & Psalms of Degrees 1577), Heinrich Bullinger
    (Hundred Sermons on the Apocalypse), Thomas Cranmer (Catechismus 1548),
    John Bradford, John Hooper, William Whitaker (Answere to Campian).
  - Additional Puritan & Colonial American works: Thomas Goodwin, Stephen
    Charnock (Divine Providence), John Bunyan (Solomon's Temple), John Flavel
    (Navigation Spiritualiz'd), Richard Sibbes (Evangelicall Sacrifices),
    Jeremiah Burroughs (Gospel-Remission), John Owen (Animadversions on Fiat Lux),
    Richard Baxter (Paraphrase on the New Testament), John Cotton (Canticles),
    Thomas Hooker (Soules Vocation), Thomas Shepard (Select Cases Resolved),
    Increase Mather (Order of the Gospel), Cotton Mather (Parentator, Ratio
    Disciplinae, Wonders of the Invisible World), Robert Rollock, David
    Calderwood, Samuel Rutherford, William Bridge, and Robert Baron (Latin
    Metaphysica Generalis, 1658).
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))

from licence_tiers import tier_index
from reformed_library import (
    REPO,
    TCP_PAGE,
    TCP_RAW,
    catalog_record,
    convert_eebo_xml,
    fetch_url,
    sha256_bytes,
)
from reformed_library_wave2 import _tcp_corpus_meta, verify_tcp_cc0

REGISTRY_WAVE4 = ROOT / 'reformed_library_wave4_release.json'

# (tcp_id, lang, author_id, author_name, work_id, title, year, edition)
WAVE4_TCP_WORKS = [
    ('A25241', 'en', 'isaac-ambrose', 'Isaac Ambrose', 'looking-unto-jesus', 'Looking unto Jesus: A View of the Everlasting Gospel', '1680', 'London, 1680'),
    ('A48431', 'en', 'john-lightfoot', 'John Lightfoot', 'works-of-john-lightfoot', 'The Works of the Reverend and Learned John Lightfoot', '1684', 'London, 1684'),
    ('A00665', 'en', 'thomas-adams', 'Thomas Adams', 'commentary-upon-2-peter', 'A Commentary or Exposition upon the Divine Second Epistle General of St. Peter', '1633', 'London, 1633'),
    ('A12406', 'en', 'henry-smith', 'Henry Smith', 'sermons-of-henry-smith', 'The Sermons of Maister Henrie Smith Gathered into One Volume', '1593', 'London, 1593'),
    ('A03343', 'en', 'arthur-hildersham', 'Arthur Hildersham', 'lectures-upon-psalm-51', 'CLII Lectures upon Psalm LI', '1635', 'London, 1635'),
    ('A03342', 'en', 'arthur-hildersham', 'Arthur Hildersham', 'lectures-upon-john-4', 'CVIII Lectures upon the Fourth of John', '1632', 'London, 1632'),
    ('A02178', 'en', 'richard-greenham', 'Richard Greenham', 'workes-of-richard-greenham', 'The Workes of the Reverend and Faithfull Servant of Jesus Christ Richard Greenham', '1612', 'London, 1612'),
    ('A10945', 'en', 'richard-rogers', 'Richard Rogers', 'seven-treatises', 'Seven Treatises Leading and Guiding to True Happinesse', '1603', 'London, 1603'),
    ('A18960', 'en', 'john-dod-robert-cleaver', 'John Dod & Robert Cleaver', 'explanation-of-proverbs', 'A Briefe Explanation of the Whole Booke of the Proverbs of Salomon', '1615', 'London, 1615'),
    ('A94156', 'en', 'george-swinnock', 'George Swinnock', 'christian-mans-calling', 'The Christian-Mans Calling: A Treatise of Making Religion Ones Business', '1662', 'London, 1662'),
    ('A62054', 'en', 'george-swinnock', 'George Swinnock', 'incomparableness-of-god', 'A Treatise of the Incomparableness of God in His Being, Attributes, Works and Word', '1672', 'London, 1672'),
    ('A26786', 'en', 'william-bates', 'William Bates', 'the-four-last-things', 'The Four Last Things: Death, Judgment, Heaven, Hell', '1691', 'London, 1691'),
    ('A44688', 'en', 'john-howe', 'John Howe', 'redeemers-tears-wept-over-lost-souls', 'The Redeemers Tears Wept over Lost Souls (Luke 19:41–42)', '1684', 'London, 1684'),
    ('A13535', 'en', 'thomas-taylor', 'Thomas Taylor', 'commentarie-upon-titus', 'A Commentarie upon the Epistle of S. Paul Written to Titus', '1612', 'Cambridge, 1612'),
    ('A66823', 'en', 'johannes-wollebius', 'Johannes Wollebius', 'abridgment-of-christian-divinitie', 'The Abridgment of Christian Divinitie (tr. Alexander Ross)', '1660', 'London, 1660, tr. Alexander Ross'),
    ('A07769', 'en', 'philippe-de-mornay', 'Philippe de Mornay', 'trewnesse-of-the-christian-religion', 'A Woorke Concerning the Trewnesse of the Christian Religion (tr. Philip Sidney & Arthur Golding)', '1587', 'London, 1587, tr. Philip Sidney & Arthur Golding'),
    ('A06492', 'en', 'martin-luther', 'Martin Luther', 'commentarie-upon-galatians-1575', 'A Commentarie of M. Doctor Martin Luther upon the Epistle of S. Paul to the Galathians', '1575', 'London, 1575'),
    ('A06500', 'en', 'martin-luther', 'Martin Luther', 'commentarie-upon-psalms-of-degrees', 'A Commentarie upon the Fifteene Psalmes, Called Psalmi Graduum (Psalms 120–134)', '1577', 'London, 1577, tr. Henry Bull'),
    ('B11837', 'en', 'heinrich-bullinger', 'Heinrich Bullinger', 'hundred-sermons-upon-the-apocalypse', 'A Hundred Sermons upon the Apocalips of Jesu Christe', '1561', 'London, 1561, tr. John Daus'),
    ('A19564', 'en', 'thomas-cranmer', 'Thomas Cranmer', 'catechismus-1548', 'Catechismus: A Shorte Instruction into Christian Religion', '1548', 'London, 1548'),
    ('A17154', 'en', 'john-bradford', 'John Bradford', 'christian-praiers-and-holie-meditations', 'Christian Praiers and Holie Meditations', '1596', 'London, 1596'),
    ('A03622', 'en', 'john-hooper', 'John Hooper', 'declaration-of-the-ten-commandments', 'A Declaration of the Ten Holy Commandementes of Allmygthye God', '1549', 'Zurich, 1549'),
    ('A41527', 'en', 'thomas-goodwin', 'Thomas Goodwin', 'patience-and-its-perfect-work', 'Patience and Its Perfect Work under Sudden & Sore Tryals', '1666', 'London, 1666'),
    ('A79420', 'en', 'stephen-charnock', 'Stephen Charnock', 'discourse-of-divine-providence', 'A Discourse of Divine Providence', '1684', 'London, 1684'),
    ('A30206', 'en', 'john-bunyan', 'John Bunyan', 'solomons-temple-spiritualized', 'Solomons Temple Spiritualizd: Gospel-Light Fetcht Out of the Temple at Jerusalem', '1688', 'London, 1688'),
    ('A39673', 'en', 'john-flavel', 'John Flavel', 'navigation-spiritualized', 'Navigation Spiritualizd: A New Compass for Seamen', '1698', 'London, 1698'),
    ('A12182', 'en', 'richard-sibbes', 'Richard Sibbes', 'evangelicall-sacrifices', 'Evangelicall Sacrifices in XIX Sermons', '1640', 'London, 1640'),
    ('A30582', 'en', 'jeremiah-burroughs', 'Jeremiah Burroughs', 'gospel-remission', 'Gospel Remission: True Blessedness Consists in Pardon of Sin', '1668', 'London, 1668'),
    ('A53665', 'en', 'john-owen', 'John Owen', 'animadversions-on-fiat-lux', 'Animadversions on a Treatise Intituled Fiat Lux', '1662', 'London, 1662'),
    ('A26981', 'en', 'richard-baxter', 'Richard Baxter', 'paraphrase-on-the-new-testament', 'A Paraphrase on the New Testament with Notes, Doctrinal and Practical', '1685', 'London, 1685'),
    ('A34663', 'en', 'john-cotton', 'John Cotton', 'brief-exposition-of-canticles', 'A Brief Exposition of the Whole Book of Canticles, or Song of Solomon', '1642', 'London, 1642'),
    ('A03615', 'en', 'thomas-hooker', 'Thomas Hooker', 'soules-vocation-or-effectual-calling', 'The Soules Vocation or Effectual Calling to Christ', '1638', 'London, 1638'),
    ('N04855', 'en', 'thomas-shepard', 'Thomas Shepard', 'some-select-cases-resolved', 'Some Select Cases Resolved (With First Principles of the Oracles of God)', '1747', 'Boston, 1747'),
    ('N00779', 'en', 'increase-mather', 'Increase Mather', 'the-order-of-the-gospel', 'The Order of the Gospel, Professed and Practised by the Churches of Christ in New-England', '1700', 'Boston, 1700'),
    ('N02149', 'en', 'cotton-mather', 'Cotton Mather', 'parentator-life-of-increase-mather', 'Parentator: Memoirs of Remarkables in the Life and Death of Dr. Increase Mather', '1724', 'Boston, 1724'),
    ('N02341', 'en', 'cotton-mather', 'Cotton Mather', 'ratio-disciplinae-fratrum-nov-anglorum', 'Ratio Disciplinae Fratrum Nov-Anglorum (Church Discipline of New England)', '1726', 'Boston, 1726'),
    ('N00530', 'en', 'cotton-mather', 'Cotton Mather', 'wonders-of-the-invisible-world', 'The Wonders of the Invisible World', '1692', 'Boston, 1692'),
    ('A11012', 'en', 'robert-rollock', 'Robert Rollock', 'lectures-upon-the-passion-resurrection-ascension', 'Lectures upon the History of the Passion, Resurrection, and Ascension of Our Lord Jesus Christ', '1616', 'Edinburgh, 1616'),
    ('A05535', 'en', 'david-calderwood', 'David Calderwood', 'true-narration-of-the-perth-assembly', 'A True Narration of All the Passages of the Proceedings in the Generall Assembly at Perth (1618)', '1621', 'Amsterdam, 1621'),
    ('A57981', 'en', 'samuel-rutherford', 'Samuel Rutherford', 'survey-of-the-survey-of-church-discipline', 'A Survey of the Survey of That Summe of Church-Discipline Penned by Mr. Thomas Hooker', '1658', 'London, 1658'),
    ('A77355', 'en', 'william-bridge', 'William Bridge', 'works-of-william-bridge-vol-1', 'The Works of William Bridge, Vol. 1 (Great Gospel Mystery of the Saints Comfort & Holiness)', '1649', 'London, 1649'),
    ('A35538', 'en', 'joseph-caryl', 'Joseph Caryl', 'exposition-upon-job-ch-32-to-34', 'An Exposition with Practical Observations upon the Book of Job (Ch. 32–34)', '1653', 'London, 1653'),
    ('A01545', 'en', 'thomas-gataker', 'Thomas Gataker', 'of-the-nature-and-use-of-lots', 'Of the Nature and Use of Lots: A Treatise Historicall and Theologicall', '1619', 'London, 1619'),
    ('A81235', 'en', 'thomas-case', 'Thomas Case', 'correction-instruction-treatise-of-afflictions', 'Correction, Instruction: A Treatise of Afflictions', '1652', 'London, 1652'),
    ('A15057', 'en', 'william-whitaker', 'William Whitaker', 'answere-to-the-ten-reasons-of-campian', 'An Answere to the Ten Reasons of Edmund Campian the Jesuit', '1606', 'London, 1606'),
    ('A31015', 'la', 'robert-baron', 'Robert Baron', 'metaphysica-generalis', 'Metaphysica Generalis (Accedunt nunc primum quae supererant ex parte speciali)', '1658', 'London, 1658'),
]


def build_wave4(cache: Path | None, output: Path, pinned: dict | None = None) -> tuple[list[dict], list[dict]]:
    pinned_by_slug = {w['slug']: w for w in pinned['works']} if pinned else None
    manifest_rows: list[dict] = []
    catalog_rows: list[dict] = []

    def _fetch_tcp(entry: tuple) -> tuple[str, bytes]:
        tcp = entry[0]
        url = TCP_RAW.format(tcp=tcp)
        cpath = (cache / 'tcp_wave4' / f'{tcp}.xml') if cache else None
        return tcp, fetch_url(url, cpath)

    raw_by_tcp: dict[str, bytes] = {}
    with ThreadPoolExecutor(max_workers=8) as ex:
        for tcp, data in ex.map(_fetch_tcp, WAVE4_TCP_WORKS):
            raw_by_tcp[tcp] = data

    for tcp, lang, aid, author, wid, title, year, edition in WAVE4_TCP_WORKS:
        url = TCP_RAW.format(tcp=tcp)
        raw = raw_by_tcp[tcp]
        verify_tcp_cc0(tcp, raw)
        src_sha = sha256_bytes(raw)
        tei, stats = convert_eebo_xml(tcp, title, author, edition, raw, lang=lang)
        tei_sha = sha256_bytes(tei)
        source_kind, sid_prefix, publisher, slug_prefix = _tcp_corpus_meta(tcp)
        tcp_clean = re.sub(r'[^a-z0-9]+', '-', tcp.lower()).strip('-')
        slug = f'{slug_prefix}-{aid}-{wid}'
        corpus_label = source_kind.upper()
        row = dict(
            slug=slug,
            tcp=tcp,
            language=lang,
            source_kind=source_kind,
            author_id=aid,
            author=author,
            work_id=wid,
            source_id=f'{sid_prefix}-{tcp_clean}',
            title=title,
            edition=f'{edition}; {corpus_label} {tcp}',
            year=year,
            publisher=publisher,
            licence='CC0-1.0',
            tier='A',
            credit=f'{author} ({year}); {publisher} ({tcp}), CC0 1.0',
            source_url=url,
            source_page=TCP_PAGE.format(tcp=tcp),
            source_sha256=src_sha,
            source_bytes=len(raw),
            tei_sha256=tei_sha,
            tei_bytes=len(tei),
            quality=f'{source_kind}-hand-keyed',
            notes=(
                f'Hand-keyed historical print from {corpus_label} (CC0 1.0); '
                'original spelling kept with long s and EOL hyphens normalized.'
            ),
            rights_basis=(
                f'Historical print ({year}); {corpus_label} XML dedicated to public domain '
                f'under CC0 1.0 ({TCP_PAGE.format(tcp=tcp)}).'
            ),
            commercial_training_candidate=True,
            **stats,
        )
        if pinned_by_slug is not None:
            exp = pinned_by_slug[row['slug']]
            if exp['source_sha256'] != src_sha or exp['tei_sha256'] != tei_sha or exp['tei_bytes'] != len(tei):
                raise ValueError(f"Checksum mismatch for {row['slug']}: src={src_sha[:12]} tei={tei_sha[:12]}")
        rec = catalog_record(row)
        dest = output / rec['variants']['path']
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(tei)
        manifest_rows.append(row)
        catalog_rows.append(rec)
        print(f"  [{source_kind:8s}/{lang}] {tcp:10s} {row['slug']:48s} {stats['sections']:4d} sec | {stats['words']:7d} w", flush=True)

    return manifest_rows, catalog_rows


def publish_wave4(output: Path, catalog_rows: list[dict], audit_bytes: bytes) -> str:
    """Publish verified Wave 4 TEI payloads, merged catalogs, audit receipt and tier index in one atomic HF commit."""
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    from mirror_dcgas_arabic import merge
    from mirror_hq_etext import TABLES, jsonl, load_jsonl

    api = HfApi(token=os.environ['HF_TOKEN'])

    def remote(path: str, rev: str) -> bytes:
        return Path(hf_hub_download(REPO, path, repo_type='dataset', revision=rev, token=api.token)).read_bytes()

    rev = ''
    payloads: dict[str, bytes] = {}
    for attempt in range(3):
        rev = api.repo_info(REPO, repo_type='dataset', revision='main').sha
        existing = set(api.list_repo_files(REPO, repo_type='dataset', revision=rev))
        tables = {t: load_jsonl(remote(f'catalog/{t}.jsonl', rev)) for t in TABLES}
        manifest = load_jsonl(remote('manifest.jsonl', rev))
        merge(tables, manifest, catalog_rows)
        payloads = {f'catalog/{t}.jsonl': jsonl(tables[t]) for t in TABLES}
        payloads['manifest.jsonl'] = jsonl(manifest)
        payloads[f'audit/reformed-library-wave4-{sha256_bytes(audit_bytes)}.json'] = audit_bytes
        tiers_bytes = tier_index(manifest)
        payloads[f'audit/licence-tiers-{sha256_bytes(tiers_bytes)[:16]}.jsonl'] = tiers_bytes
        for rec in catalog_rows:
            v = rec['variants']
            data = (output / v['path']).read_bytes()
            if len(data) != v['bytes'] or sha256_bytes(data) != v['sha256']:
                raise ValueError('Local payload mismatch: ' + v['path'])
            payloads[v['path']] = data
        ops = []
        for path, data in payloads.items():
            if path in existing:
                if remote(path, rev) == data:
                    continue
                if path.startswith(('authors/', 'audit/')):
                    raise ValueError('Immutable remote collision: ' + path)
            ops.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))
        try:
            if ops:
                rev = api.create_commit(
                    repo_id=REPO,
                    repo_type='dataset',
                    revision='main',
                    parent_commit=rev,
                    operations=ops,
                    commit_message='Reformed & Puritan library Wave 4 (46 Tier A EEBO/Evans-TCP classics, incl. Latin Metaphysica)',
                ).oid
            break
        except HfHubHTTPError as err:
            if attempt == 2 or err.response is None or err.response.status_code not in (409, 412):
                raise
            time.sleep(2 ** attempt)

    for path, data in payloads.items():
        if sha256_bytes(remote(path, rev)) != sha256_bytes(data):
            raise ValueError('Remote readback mismatch: ' + path)
    print('Verified HF revision:', rev, flush=True)
    return rev


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--cache', type=Path, default=None)
    ap.add_argument('--output', type=Path, required=True)
    ap.add_argument('--registry', type=Path, default=REGISTRY_WAVE4)
    ap.add_argument('--build-registry', action='store_true')
    ap.add_argument('--publish', action='store_true')
    args = ap.parse_args()

    if args.build_registry:
        rows, _ = build_wave4(args.cache, args.output, pinned=None)
        doc = {
            'schema': 1,
            'wave': 4,
            'audit_prefix': 'reformed-library-wave4',
            'checked': '2026-12-29',
            'summary': {
                'total_works': len(rows),
                'tier_a_works': sum(1 for r in rows if r['tier'] == 'A'),
                'tier_b_works': sum(1 for r in rows if r['tier'] == 'B'),
                'total_sections': sum(r['sections'] for r in rows),
                'total_paragraphs': sum(r['paragraphs'] for r in rows),
                'total_words': sum(r['words'] for r in rows),
                'total_tei_bytes': sum(r['tei_bytes'] for r in rows),
            },
            'works': rows,
        }
        args.registry.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
        print('Wrote Wave 4 registry:', args.registry, doc['summary'])
        return 0

    audit_bytes = args.registry.read_bytes()
    pinned = json.loads(audit_bytes)
    rows, catalog_rows = build_wave4(args.cache, args.output, pinned=pinned)
    print(f"Verified {len(rows)} Wave 4 Reformed library TEI witnesses ({sum(r['tei_bytes'] for r in rows):,} bytes, {sum(r['words'] for r in rows):,} words)")
    if args.publish:
        publish_wave4(args.output, catalog_rows, audit_bytes)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
