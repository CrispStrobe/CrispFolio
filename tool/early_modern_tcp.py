#!/usr/bin/env python3
"""Deterministic Early Modern Philosophy & Natural Philosophy (TCP) builder and HF publisher.

Acquires 72 landmark 17th- and 18th-century philosophy, natural philosophy,
epistemology, ethics, and political theory classics (70 English, 2 Latin) from
Text Creation Partnership (EEBO-TCP and ECCO-TCP), verifying explicit CC0 1.0
dedication in every upstream TEI XML header before conversion.

Collection: early-modern-tcp (Tier A, CC0-1.0, store-eligible).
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

REGISTRY = ROOT / 'early_modern_tcp_release.json'
PIN = ROOT / 'early_modern_tcp_revision.json'

# (tcp_id, lang, group, author_id, author_name, work_id, title, year, edition)
EARLY_MODERN_TCP_WORKS = [
    # Francis Bacon (4)
    ('A01516', 'en', 'British Empiricism & Enlightenment', 'francis-bacon', 'Francis Bacon', 'advancement-of-learning', 'The Twoo Bookes of Francis Bacon: Of the Proficience and Advancement of Learning', '1605', 'London, 1605'),
    ('A28200', 'en', 'British Empiricism & Enlightenment', 'francis-bacon', 'Francis Bacon', 'essays-civil-and-moral', 'The Essays, or Councils, Civil and Moral (with The Wisdom of the Ancients)', '1696', 'London, 1696'),
    ('A28309', 'en', 'British Empiricism & Enlightenment', 'francis-bacon', 'Francis Bacon', 'novum-organum-epitomized', 'The Novum Organum of Sir Francis Bacon, Epitomized', '1676', 'London, 1676, tr. M. D.'),
    ('A28291', 'en', 'British Empiricism & Enlightenment', 'francis-bacon', 'Francis Bacon', 'new-atlantis', 'New Atlantis: A Work Unfinished', '1658', 'London, 1658'),

    # John Locke (6)
    ('A48874', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'essay-concerning-humane-understanding', 'An Essay Concerning Humane Understanding', '1690', 'London, 1690'),
    ('A48901', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'two-treatises-of-government-1690', 'Two Treatises of Government (First & Second Treatises, 1690 Edition)', '1690', 'London, 1690'),
    ('A48884', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'letter-concerning-toleration', 'A Letter Concerning Toleration', '1689', 'London, 1689, tr. William Popple'),
    ('A48891', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'second-letter-concerning-toleration', 'A Second Letter Concerning Toleration', '1690', 'London, 1690'),
    ('A48888', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'reasonableness-of-christianity', 'The Reasonableness of Christianity, as Delivered in the Scriptures', '1695', 'London, 1695'),
    ('A48896', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'some-thoughts-concerning-education', 'Some Thoughts Concerning Education', '1693', 'London, 1693'),

    # George Berkeley (5)
    ('K064770.000', 'en', 'British Empiricism & Enlightenment', 'george-berkeley', 'George Berkeley', 'new-theory-of-vision', 'An Essay Towards a New Theory of Vision', '1709', 'Dublin, 1709'),
    ('K064766.000', 'en', 'British Empiricism & Enlightenment', 'george-berkeley', 'George Berkeley', 'principles-of-human-knowledge', 'A Treatise Concerning the Principles of Human Knowledge', '1710', 'Dublin, 1710'),
    ('K064763.000', 'en', 'British Empiricism & Enlightenment', 'george-berkeley', 'George Berkeley', 'three-dialogues-hylas-philonous', 'Three Dialogues Between Hylas and Philonous', '1713', 'London, 1713'),
    ('K070362.001', 'en', 'British Empiricism & Enlightenment', 'george-berkeley', 'George Berkeley', 'alciphron-vol-1', 'Alciphron: or, The Minute Philosopher, Volume 1', '1732', 'London, 1732'),
    ('K070362.002', 'en', 'British Empiricism & Enlightenment', 'george-berkeley', 'George Berkeley', 'alciphron-vol-2', 'Alciphron: or, The Minute Philosopher, Volume 2', '1732', 'London, 1732'),

    # David Hume (8)
    ('K022115.001', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'treatise-of-human-nature-vol-1', 'A Treatise of Human Nature, Volume 1: Of the Understanding', '1739', 'London, 1739'),
    ('K022115.002', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'treatise-of-human-nature-vol-2', 'A Treatise of Human Nature, Volume 2: Of the Passions', '1739', 'London, 1739'),
    ('K022115.003', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'treatise-of-human-nature-vol-3', 'A Treatise of Human Nature, Volume 3: Of Morals', '1740', 'London, 1740'),
    ('K022135.000', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'enquiry-concerning-human-understanding', 'Philosophical Essays Concerning Human Understanding (First Enquiry)', '1748', 'London, 1748'),
    ('K022123.000', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'enquiry-concerning-principles-of-morals', 'An Enquiry Concerning the Principles of Morals', '1751', 'London, 1751'),
    ('K022124.000', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'four-dissertations-natural-history-of-religion', 'Four Dissertations: The Natural History of Religion, Of the Passions, Of Tragedy, Of the Standard of Taste', '1757', 'London, 1757'),
    ('K111900.000', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'dialogues-concerning-natural-religion', 'Dialogues Concerning Natural Religion', '1779', 'London, 1779'),
    ('K022117.000', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'essays-moral-and-political', 'Essays, Moral and Political', '1741', 'Edinburgh, 1741'),

    # Thomas Hobbes (5)
    ('A43987', 'en', '17th-Century Political & Moral Philosophy', 'thomas-hobbes', 'Thomas Hobbes', 'elements-of-philosophy-de-corpore', 'Elements of Philosophy: The First Section, Concerning Body (De Corpore)', '1656', 'London, 1656'),
    ('A86417', 'en', '17th-Century Political & Moral Philosophy', 'thomas-hobbes', 'Thomas Hobbes', 'philosophicall-rudiments-de-cive', 'Philosophicall Rudiments Concerning Government and Society (De Cive)', '1651', 'London, 1651'),
    ('A44010', 'en', '17th-Century Political & Moral Philosophy', 'thomas-hobbes', 'Thomas Hobbes', 'questions-concerning-liberty-necessity-chance', 'The Questions Concerning Liberty, Necessity, and Chance (Debate with John Bramhall)', '1656', 'London, 1656'),
    ('A43995', 'en', '17th-Century Political & Moral Philosophy', 'thomas-hobbes', 'Thomas Hobbes', 'humane-nature-elements-of-policy', 'Humane Nature: or, The Fundamental Elements of Policy', '1684', 'London, 1684'),
    ('A43972', 'en', '17th-Century Political & Moral Philosophy', 'thomas-hobbes', 'Thomas Hobbes', 'behemoth-civil-wars-of-england', 'Behemoth: or, An Epitome of the Civil Wars of England (1640–1660)', '1679', 'London, 1679'),

    # Cambridge Platonists & Early Modern Rationalism (14)
    ('A35345', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'ralph-cudworth', 'Ralph Cudworth', 'true-intellectual-system-of-the-universe', 'The True Intellectual System of the Universe', '1678', 'London, 1678'),
    ('A51284', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'henry-more', 'Henry More', 'antidote-against-atheisme', 'An Antidote Against Atheisme', '1653', 'London, 1653'),
    ('A51304', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'henry-more', 'Henry More', 'immortality-of-the-soul', 'The Immortality of the Soul, Demonstrable from the Knowledge of Nature and the Light of Reason', '1659', 'London, 1659'),
    ('A51294', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'henry-more', 'Henry More', 'divine-dialogues', 'Divine Dialogues Concerning the Attributes and Providence of God', '1668', 'London, 1668'),
    ('A51282', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'henry-more', 'Henry More', 'account-of-virtue-enchiridion-ethicum', 'An Account of Virtue (Enchiridion Ethicum)', '1690', 'London, 1690, tr. Edward Southwell'),
    ('A65628', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'benjamin-whichcote', 'Benjamin Whichcote', 'select-sermons', 'Select Sermons of Dr. Whichcote (Preface by Lord Shaftesbury)', '1698', 'London, 1698'),
    ('A60487', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'john-smith-cambridge', 'John Smith (Cambridge Platonist)', 'select-discourses', 'Select Discourses (with Simon Patrick’s Funeral Sermon)', '1660', 'London, 1660'),
    ('A35416', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'nathanael-culverwel', 'Nathanael Culverwel', 'discourse-of-the-light-of-nature', 'An Elegant and Learned Discourse of the Light of Nature', '1652', 'London, 1652'),
    ('A81352', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'rene-descartes', 'René Descartes', 'passions-of-the-soule', 'The Passions of the Soule in Three Books', '1650', 'London, 1650'),
    ('A51674', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'nicolas-malebranche', 'Nicolas Malebranche', 'search-after-truth', 'Treatise Concerning the Search After Truth (Complete, tr. Thomas Taylor)', '1700', 'London, 1700, tr. Thomas Taylor'),
    ('A51685', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'nicolas-malebranche', 'Nicolas Malebranche', 'treatise-of-morality', 'A Treatise of Morality in Two Parts', '1699', 'London, 1699, tr. James Shipton'),
    ('A51689', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'nicolas-malebranche', 'Nicolas Malebranche', 'treatise-of-nature-and-grace', 'A Treatise of Nature and Grace', '1695', 'London, 1695'),
    ('A52412', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'john-norris', 'John Norris', 'account-of-reason-and-faith', 'An Account of Reason and Faith in Relation to the Mysteries of Christianity', '1697', 'London, 1697'),
    ('A42813', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'joseph-glanvill', 'Joseph Glanvill', 'essays-in-philosophy-and-religion', 'Essays on Several Important Subjects in Philosophy and Religion', '1676', 'London, 1676'),
    ('A03054', 'la', 'Cambridge Platonists & Early Modern Rationalism', 'edward-herbert-of-cherbury', 'Edward Herbert of Cherbury', 'de-veritate', 'De Veritate, prout distinguitur a revelatione, a verisimili, a possibili, et a falso', '1633', 'London, 1633'),

    # Early Modern Women Philosophers (6)
    ('A34395', 'en', 'Early Modern Women Philosophers', 'anne-conway', 'Anne Conway', 'principles-of-ancient-and-modern-philosophy', 'The Principles of the Most Ancient and Modern Philosophy', '1692', 'London, 1692'),
    ('A26092', 'en', 'Early Modern Women Philosophers', 'mary-astell', 'Mary Astell', 'serious-proposal-to-the-ladies', 'A Serious Proposal to the Ladies, for the Advancement of Their True and Greatest Interest', '1694', 'London, 1694'),
    ('A26097', 'en', 'Early Modern Women Philosophers', 'mary-astell', 'Mary Astell', 'some-reflections-upon-marriage', 'Some Reflections Upon Marriage', '1700', 'London, 1700'),
    ('A52424', 'en', 'Early Modern Women Philosophers', 'mary-astell-john-norris', 'Mary Astell & John Norris', 'letters-concerning-the-love-of-god', 'Letters Concerning the Love of God', '1695', 'London, 1695'),
    ('A53049', 'en', 'Early Modern Women Philosophers', 'margaret-cavendish', 'Margaret Cavendish', 'observations-upon-experimental-philosophy', 'Observations Upon Experimental Philosophy (with The Description of a New Blazing World)', '1666', 'London, 1666'),
    ('A53045', 'en', 'Early Modern Women Philosophers', 'margaret-cavendish', 'Margaret Cavendish', 'grounds-of-natural-philosophy', 'Grounds of Natural Philosophy', '1668', 'London, 1668'),

    # Natural Philosophy & Scientific Revolution (6)
    ('A52251', 'la', 'Natural Philosophy & Scientific Revolution', 'isaac-newton', 'Isaac Newton', 'philosophiae-naturalis-principia-mathematica', 'Philosophiae Naturalis Principia Mathematica (1687 First Edition)', '1687', 'London, 1687'),
    ('A28982', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'free-enquiry-into-notion-of-nature', 'A Free Enquiry Into the Vulgarly Receiv’d Notion of Nature', '1686', 'London, 1686'),
    ('A28945', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'the-christian-virtuoso', 'The Christian Virtuoso', '1690', 'London, 1690'),
    ('A77179', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'disquisition-about-final-causes', 'A Disquisition About the Final Causes of Natural Things', '1688', 'London, 1688'),
    ('A28958', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'discourse-of-things-above-reason', 'A Discourse of Things Above Reason', '1681', 'London, 1681'),
    ('A29017', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'origine-of-formes-and-qualities', 'The Origine of Formes and Qualities (According to the Corpuscular Philosophy)', '1666', 'Oxford, 1666'),

    # Moral, Political, Literary & Apologetic Classics (17)
    ('A56258', 'en', '17th-Century Political & Moral Philosophy', 'samuel-pufendorf', 'Samuel von Pufendorf', 'whole-duty-of-man-law-of-nature', 'The Whole Duty of Man According to the Law of Nature', '1691', 'London, 1691, tr. Andrew Tooke'),
    ('A64084', 'en', '17th-Century Political & Moral Philosophy', 'richard-cumberland', 'Richard Cumberland', 'brief-disquisition-of-the-law-of-nature', 'A Brief Disquisition of the Law of Nature (ed. James Tyrrell)', '1692', 'London, 1692'),
    ('A45613', 'en', '17th-Century Political & Moral Philosophy', 'james-harrington', 'James Harrington', 'common-wealth-of-oceana', 'The Common-Wealth of Oceana', '1656', 'London, 1656'),
    ('A41308', 'en', '17th-Century Political & Moral Philosophy', 'robert-filmer', 'Robert Filmer', 'patriarcha-natural-power-of-kings', 'Patriarcha: or, The Natural Power of Kings', '1680', 'London, 1680'),
    ('A60214', 'en', '17th-Century Political & Moral Philosophy', 'algernon-sidney', 'Algernon Sidney', 'discourses-concerning-government', 'Discourses Concerning Government', '1698', 'London, 1698'),
    ('A29868', 'en', '17th-Century Political & Moral Philosophy', 'thomas-browne', 'Thomas Browne', 'religio-medici', 'Religio Medici', '1642', 'London, 1642'),
    ('A29860', 'en', '17th-Century Political & Moral Philosophy', 'thomas-browne', 'Thomas Browne', 'hydriotaphia-urn-burial', 'Hydriotaphia: Urn-Burial (with The Garden of Cyrus)', '1669', 'London, 1669'),
    ('A17310', 'en', '17th-Century Political & Moral Philosophy', 'robert-burton', 'Robert Burton', 'anatomy-of-melancholy', 'The Anatomy of Melancholy', '1621', 'Oxford, 1621'),
    ('A59472', 'en', 'British Empiricism & Enlightenment', 'shaftesbury-anthony-ashley-cooper', 'Anthony Ashley Cooper, 3rd Earl of Shaftesbury', 'inquiry-concerning-virtue', 'An Inquiry Concerning Virtue, in Two Discourses', '1699', 'London, 1699'),
    ('A62844', 'en', 'British Empiricism & Enlightenment', 'john-toland', 'John Toland', 'christianity-not-mysterious', 'Christianity Not Mysterious', '1696', 'London, 1696'),
    ('K059833.000', 'en', 'British Empiricism & Enlightenment', 'henry-home-lord-kames', 'Henry Home, Lord Kames', 'principles-of-morality-and-natural-religion', 'Essays on the Principles of Morality and Natural Religion', '1751', 'Edinburgh, 1751'),
    ('K063225.000', 'en', 'British Empiricism & Enlightenment', 'adam-ferguson', 'Adam Ferguson', 'essay-on-the-history-of-civil-society', 'An Essay on the History of Civil Society', '1767', 'Edinburgh, 1767'),
    ('K041358.000', 'en', 'British Empiricism & Enlightenment', 'edmund-burke', 'Edmund Burke', 'sublime-and-beautiful', 'A Philosophical Enquiry Into the Origin of Our Ideas of the Sublime and Beautiful', '1757', 'London, 1757'),
    ('K043880.000', 'en', 'British Empiricism & Enlightenment', 'edmund-burke', 'Edmund Burke', 'reflections-on-the-revolution-in-france', 'Reflections on the Revolution in France', '1790', 'London, 1790'),
    ('K064499.001', 'en', 'British Empiricism & Enlightenment', 'william-paley', 'William Paley', 'evidences-of-christianity-vol-1', 'A View of the Evidences of Christianity, Volume 1', '1794', 'London, 1794'),
    ('K064499.002', 'en', 'British Empiricism & Enlightenment', 'william-paley', 'William Paley', 'evidences-of-christianity-vol-2', 'A View of the Evidences of Christianity, Volume 2', '1794', 'London, 1794'),
    ('K066227.000', 'en', 'British Empiricism & Enlightenment', 'william-paley', 'William Paley', 'horae-paulinae', 'Horae Paulinae: or, The Truth of the Scripture History of St. Paul Evinced', '1790', 'London, 1790'),
]


def build_all(cache: Path | None, output: Path, pinned: dict | None = None) -> tuple[list[dict], list[dict]]:
    pinned_by_slug = {w['slug']: w for w in pinned['works']} if pinned else None
    manifest_rows: list[dict] = []
    catalog_rows: list[dict] = []

    def _fetch_tcp(entry: tuple) -> tuple[str, bytes]:
        tcp = entry[0]
        url = TCP_RAW.format(tcp=tcp)
        cpath = (cache / 'tcp_early_modern' / f'{tcp}.xml') if cache else None
        return tcp, fetch_url(url, cpath)

    raw_by_tcp: dict[str, bytes] = {}
    with ThreadPoolExecutor(max_workers=8) as ex:
        for tcp, data in ex.map(_fetch_tcp, EARLY_MODERN_TCP_WORKS):
            raw_by_tcp[tcp] = data

    for tcp, lang, group, aid, author, wid, title, year, edition in EARLY_MODERN_TCP_WORKS:
        url = TCP_RAW.format(tcp=tcp)
        raw = raw_by_tcp[tcp]
        verify_tcp_cc0(tcp, raw)
        src_sha = sha256_bytes(raw)
        tei, stats = convert_eebo_xml(tcp, title, author, edition, raw, lang=lang)
        tei_sha = sha256_bytes(tei)
        source_kind, sid_prefix, publisher, slug_prefix = _tcp_corpus_meta(tcp)
        tcp_clean = re.sub(r'[^a-z0-9]+', '-', tcp.lower()).strip('-')
        slug = f'em-{slug_prefix}-{aid}-{wid}'
        corpus_label = source_kind.upper()
        row = dict(
            slug=slug,
            tcp=tcp,
            language=lang,
            group=group,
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
        print(f"  [{source_kind:8s}/{lang}] {tcp:11s} {row['slug']:54s} {stats['sections']:4d} sec | {stats['words']:7d} w", flush=True)

    return manifest_rows, catalog_rows


def publish(output: Path, catalog_rows: list[dict], audit_bytes: bytes) -> str:
    """Publish verified Early Modern Philosophy TEI payloads, merged catalogs, audit receipt and tier index."""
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
        payloads[f'audit/early-modern-tcp-{sha256_bytes(audit_bytes)}.json'] = audit_bytes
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
                    commit_message='Early Modern Philosophy & Natural Philosophy (72 Tier A EEBO/ECCO-TCP classics, 70 en + 2 la)',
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
    ap.add_argument('--registry', type=Path, default=REGISTRY)
    ap.add_argument('--build-registry', action='store_true')
    ap.add_argument('--publish', action='store_true')
    args = ap.parse_args()

    if args.build_registry:
        rows, _ = build_all(args.cache, args.output, pinned=None)
        doc = {
            'schema': 1,
            'audit_prefix': 'early-modern-tcp',
            'checked': '2026-12-29',
            'summary': {
                'total_works': len(rows),
                'tier_a_works': sum(1 for r in rows if r['tier'] == 'A'),
                'tier_b_works': sum(1 for r in rows if r['tier'] == 'B'),
                'english_works': sum(1 for r in rows if r['language'] == 'en'),
                'latin_works': sum(1 for r in rows if r['language'] == 'la'),
                'total_sections': sum(r['sections'] for r in rows),
                'total_paragraphs': sum(r['paragraphs'] for r in rows),
                'total_words': sum(r['words'] for r in rows),
                'total_tei_bytes': sum(r['tei_bytes'] for r in rows),
            },
            'works': rows,
        }
        args.registry.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
        print('Wrote Early Modern TCP registry:', args.registry, doc['summary'])
        return 0

    audit_bytes = args.registry.read_bytes()
    pinned = json.loads(audit_bytes)
    rows, catalog_rows = build_all(args.cache, args.output, pinned=pinned)
    print(f"Verified {len(rows)} Early Modern Philosophy TEI witnesses ({sum(r['tei_bytes'] for r in rows):,} bytes, {sum(r['words'] for r in rows):,} words)")
    if args.publish:
        publish(args.output, catalog_rows, audit_bytes)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
