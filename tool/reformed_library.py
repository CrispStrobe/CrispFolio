#!/usr/bin/env python3
"""Acquire, verify and convert cleared Reformed Books Online Tier A & B works to TEI P5.

Three audited source families:
  1. rbo-pdf: 17 individually cleared exclusive PDFs on reformedbooksonline.com
     (16 unconditional Public Domain + 1 CC-BY-4.0; 37 CC BY-ND 4.0, 3 copyrighted/
     unstated, and 1 conditional-PD PDF are explicitly excluded).
  2. eebo-tcp: 48 landmark Reformed & Puritan texts indexed by Reformed Books Online,
     acquired directly from Early English Books Online Text Creation Partnership
     (CC0 1.0 Public Domain hand-keyed TEI XML).
  3. biblia-americana: 7 Open Access volumes of Cotton Mather's Biblia Americana
     (Mohr Siebeck critical edition, CC BY-SA 4.0, Tier B; optional downloads,
     excluded from store builds, commercial_training_candidate=False).

Usage:
    python3 tool/reformed_library.py --cache SCRATCH --output OUT --build-registry
    python3 tool/reformed_library.py --cache SCRATCH --output OUT [--publish]
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from early_english_tei import Words, clean as eebo_clean, initial as eebo_initial, inline as eebo_inline, kind as eebo_kind
from early_tei import escape
from licence_tiers import tier, tier_index

REGISTRY = HERE / 'reformed_library_release.json'
PIN = HERE / 'reformed_library_revision.json'
REPO = 'cstr/crispfolio-sources'
NS = '{http://www.tei-c.org/ns/1.0}'

RBO_BASE = 'https://reformedbooksonline.com/wp-content/uploads/'
TCP_RAW = 'https://raw.githubusercontent.com/textcreationpartnership/{tcp}/master/{tcp}.xml'
TCP_PAGE = 'https://github.com/textcreationpartnership/{tcp}'

# ---------------------------------------------------------------------------
# Curated & rights-audited source catalog (65 Tier A + 7 Tier B = 72 works)
# ---------------------------------------------------------------------------

RBO_PDFS = [
    dict(
        slug='alexander-lecture-notes-1818',
        author_id='archibald-alexander',
        author='Archibald Alexander',
        work_id='lecture-notes-systematic-theology',
        title='God, Creation & Human Rebellion: Lecture Notes on Systematic Theology (1818)',
        year='1818',
        edition='Princeton Seminary lecture notes transcribed by Charles Hodge (Jan. 1818); RBO public-domain edition by Travis Fentiman (2023), omitting 2019 third-party foreword and introduction',
        licence='LicenseRef-Public-Domain',
        credit='Archibald Alexander (1818), transcribed by Charles Hodge; edited and placed in the public domain by Travis Fentiman, Reformed Books Online (2023)',
        url=RBO_BASE + '2023/12/Alexander-Archibald-God-Creation-and-Human-Rebellion.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=33,
        heading_re=r'^Chapter\s+\d+\b',
        rights_basis='Title verso (p. 2): "This work and its format has been placed in the public domain by Travis Fentiman (2023), the previous copyright holder." Third-party 2019 foreword (Maurice Roberts) and introduction (James M. Garretson) on PDF pp. 1–32 are excluded; only the 1818 lecture notes (pp. 33–215) are imported.',
    ),
    dict(
        slug='perez-epistle-of-consolation',
        author_id='juan-perez-de-pineda',
        author='Juan Pérez de Pineda',
        work_id='epistle-of-consolation',
        title='The Epistle of Consolation to Those Imprisoned by the Inquisition',
        year='1560',
        edition='Translated from the 1874 Madrid Spanish edition by Charles F. Johnson (Reformed Books Online, 2019)',
        licence='CC-BY-4.0',
        credit='Juan Pérez de Pineda (1560); English translation by Charles F. Johnson (Reformed Books Online, 2019), CC BY 4.0',
        url=RBO_BASE + '2019/04/Perez-Juan-The-Epistle-of-Consolation.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=4,
        heading_re=r'^(?:Biographical Preface|Dedicatory Epistle|\d+\.\s+[A-Z])',
        rights_basis='Front matter (p. 2): "This translation is licensed under the very sharing-friendly: Creative Commons Attribution 4.0 International License." Translated from the public-domain 1874 Madrid edition.',
    ),
    dict(
        slug='english-puritans-refutation-separatists',
        author_id='english-puritans',
        author='English Puritan Ministers',
        work_id='refutation-of-the-errors-of-separatists',
        title='A Refutation of the Errors of Separatists (c. 1604–1609)',
        year='1604',
        edition='A Most Grave and Modest Confutation of the Errors of the Sect commonly called Brownists (c. 1604–1609), with editor’s introduction by Travis Fentiman (Reformed Books Online, 2025)',
        licence='LicenseRef-Public-Domain',
        credit='English Puritan Ministers (c. 1604–1609); edited and placed wholly in the public domain by Travis Fentiman, Reformed Books Online (2025)',
        url=RBO_BASE + '2025/06/English-Puritans-A-Refutation-of-the-Errors-of-Separatists.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=3,
        heading_re=r'^(?:Part\s+\d+|Chapter\s+\d+|Section\s+\d+|Extended\s+Editor|A\s+Refutation|Introduction\b)',
        rights_basis='Front matter: "This edition of the work, with the Extended Introduction and all prefatory material, has been placed wholly in the public domain, 2025."',
    ),
    dict(
        slug='baxter-worship-and-catholicity',
        author_id='richard-baxter',
        author='Richard Baxter',
        work_id='worship-and-catholicity-against-separatism',
        title='On Worship and Catholicity against Separatism and John Owen (1684)',
        year='1684',
        edition='Minimally edited from Richard Baxter, An Account of the Reasons why the Twelve Arguments… (1684), by Travis Fentiman (Reformed Books Online, 2024)',
        licence='LicenseRef-Public-Domain',
        credit='Richard Baxter (1684); edited and placed in the public domain by Travis Fentiman, Reformed Books Online (2024)',
        url=RBO_BASE + '2024/12/Baxter-Richard-Baxter-on-Worship-and-Catholicity-against-Separatism-and-Owen.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=3,
        heading_re=r'^(?:Intro\b|Preface\b|Positions\b|\d+\.\s+[A-Z])',
        rights_basis='Page 3 footnote 1: "Baxter’s work has been minimally edited (2024). The whole of this work is in the public domain."',
    ),
    dict(
        slug='dyke-quenching-the-spirit',
        author_id='jeremiah-dyke',
        author='Jeremiah Dyke',
        work_id='of-quenching-and-not-quenching-the-spirit',
        title='Of Quenching and Not Quenching of the Spirit (1 Thess. 5:19)',
        year='1620',
        edition='Contemporary public-domain edition from Divers Select Sermons (d. 1620), Reformed Books Online (2018)',
        licence='LicenseRef-Public-Domain',
        credit='Jeremiah Dyke (d. 1620); edited and placed in the public domain by Reformed Books Online (2018)',
        url=RBO_BASE + '2018/08/Dyke-Jeremiah-Of-Quenching-and-Not-Quenching-of-the-Spirit.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=r'^(?:Introduction|Sermon|Use\s+\d+|Point\s+\d+|[IVX]+\.\s+[A-Z])',
        rights_basis='Front matter: "This contemporary version of this public domain work is in the public domain."',
    ),
    dict(
        slug='westminster-author-of-sin-1645',
        author_id='westminster-assembly',
        author='Westminster Assembly',
        work_id='short-declaration-god-not-author-of-sin',
        title='A Short Declaration by Way of Detestation of the Doctrine that God is the Author of Sin (1645)',
        year='1645',
        edition='Edited from The Presbyterian Review (1885) compared with the 1645 London print; Reformed Books Online (2020)',
        licence='LicenseRef-Public-Domain',
        credit='Westminster Assembly (1645); public-domain edition by Reformed Books Online (2020)',
        url=RBO_BASE + '2020/12/Westminster-God-is-Not-the-Author-of-Sin.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=None,
        rights_basis='Page 2: "This work is in the public domain, 2020."',
    ),
    dict(
        slug='trelcatius-principles-of-sacred-divinity',
        author_id='lucas-trelcatius-jr',
        author='Lucas Trelcatius, Jr.',
        work_id='of-the-principles-of-sacred-divinity',
        title='Of the Principles of Sacred Divinity (1610)',
        year='1610',
        edition='From A Brief Institution of the Common Places of Sacred Divinity (1610), pp. 1–11; Reformed Books Online (2018)',
        licence='LicenseRef-Public-Domain',
        credit='Lucas Trelcatius, Jr. (1610); public-domain edition by Reformed Books Online (2018)',
        url=RBO_BASE + '2018/12/Trelcatius-Lucas-Of-the-Principles-of-Sacred-Divinity.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=None,
        rights_basis='Front matter: "This work is in the public domain."',
    ),
    dict(
        slug='johnson-stand-up-christian-belief',
        author_id='thomas-johnson',
        author='Thomas Johnson',
        work_id='stand-up-to-your-christian-belief',
        title='Stand Up to Your Christian Belief: Combat between Satan and a Christian (1640)',
        year='1640',
        edition='Dialogue poem on the Apostles’ Creed (1640); Reformed Books Online public-domain edition (2022)',
        licence='LicenseRef-Public-Domain',
        credit='Thomas Johnson (1640); public-domain edition by Reformed Books Online (2022)',
        url=RBO_BASE + '2022/06/Johnson-Thomas-Stand-up-to-your-Christian-Belief.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=None,
        rights_basis='Colophon: "The RBO edition of this work, 2022, is public domain."',
    ),
    dict(
        slug='burgess-on-vain-disputing',
        author_id='anthony-burgess',
        author='Anthony Burgess',
        work_id='on-vain-disputing',
        title='On Vain Disputing (Spiritual Refining, Sermons 2 & 51)',
        year='1652',
        edition='Updated English edition from Spiritual Refining (1652); Reformed Books Online (2014)',
        licence='LicenseRef-Public-Domain',
        credit='Anthony Burgess (1652); public-domain edition by Reformed Books Online (2014)',
        url=RBO_BASE + '2014/07/burgess-anthony-on-vain-disputing.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=r'^Sermon\s+\d+',
        rights_basis='Front matter: "The contents and the specific version of this book are in the public domain and are not under any copyright restrictions."',
    ),
    dict(
        slug='burgess-professing-christians-covenant',
        author_id='anthony-burgess',
        author='Anthony Burgess',
        work_id='professing-christians-externally-in-covenant',
        title='Professing Christians are Externally in Covenant with God (Spiritual Refining, Sermon 64)',
        year='1652',
        edition='Updated English edition from Spiritual Refining (1652), pp. 394–396; Reformed Books Online (2015)',
        licence='LicenseRef-Public-Domain',
        credit='Anthony Burgess (1652); public-domain edition by Reformed Books Online (2015)',
        url=RBO_BASE + '2015/04/burgess-anthony-professing-christians-are-externally-in-covenant-with-god.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=None,
        rights_basis='Front matter: "The contents and the specific version of this book are in the public domain and are not under any copyright restrictions."',
    ),
    dict(
        slug='roberts-moral-and-judicial-law',
        author_id='francis-roberts',
        author='Francis Roberts',
        work_id='on-the-moral-law-and-judicial-law',
        title='On the Moral Law and Judicial Law (Mystery and Marrow of the Bible, 1675)',
        year='1675',
        edition='Book 3, Chapter 4, Aphorism 1, Question 2, Section 3; Reformed Books Online public-domain edition (2015)',
        licence='LicenseRef-Public-Domain',
        credit='Francis Roberts (1675); public-domain edition by Reformed Books Online (2015)',
        url=RBO_BASE + '2014/07/roberts-francis-on-the-moral-law-and-judicial-law.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=3,
        heading_re=r'^(?:I+\.|Section\s+\d+|Question\s+\d+)',
        rights_basis='Front matter: "The contents and the specific version of this book are in the public domain and are not under any copyright restrictions."',
    ),
    dict(
        slug='roberts-moral-law-and-law-of-nature',
        author_id='francis-roberts',
        author='Francis Roberts',
        work_id='on-the-moral-law-and-law-of-nature',
        title='On the Moral Law and the Law of Nature (Mystery and Marrow of the Bible, 1675)',
        year='1675',
        edition='Book 3, Chapter 4, Aphorism 1, Question 6; Reformed Books Online public-domain edition (2015)',
        licence='LicenseRef-Public-Domain',
        credit='Francis Roberts (1675); public-domain edition by Reformed Books Online (2015)',
        url=RBO_BASE + '2015/03/roberts-francis-on-the-moral-law-and-the-law-of-nature.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=None,
        rights_basis='Front matter: "The contents and the specific version of this book are in the public domain and are not under any copyright restrictions."',
    ),
    dict(
        slug='roberts-directions-singing-psalms',
        author_id='francis-roberts',
        author='Francis Roberts',
        work_id='directions-for-right-singing-of-psalms',
        title='Directions for the Right Singing of Scripture Psalms (1675)',
        year='1675',
        edition='From The Key of the Bible (1675), pp. 128–131; Reformed Books Online public-domain edition (2025)',
        licence='LicenseRef-Public-Domain',
        credit='Francis Roberts (1675); public-domain edition by Reformed Books Online (2025)',
        url=RBO_BASE + '2025/07/Roberts-Francis-Directions-for-the-Right-Singing-of-Psalms.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=3,
        heading_re=r'^\d+\.\s+[A-Z]',
        rights_basis='Title page: "This work is in the public domain."',
    ),
    dict(
        slug='rogers-sweet-meditation-poem',
        author_id='richard-rogers',
        author='Richard Rogers',
        work_id='a-sweet-meditation',
        title='A Sweet Meditation: A Poem (1612)',
        year='1612',
        edition='Updated English public-domain edition, Reformed Books Online (2014)',
        licence='LicenseRef-Public-Domain',
        credit='Richard Rogers (1612); public-domain edition by Reformed Books Online (2014)',
        url=RBO_BASE + '2014/07/rogers-richard-a-sweet-meditation-poem.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=None,
        rights_basis='Front matter: "The contents and the specific version of this book are in the public domain and are not under any copyright restrictions."',
    ),
    dict(
        slug='rogers-two-sermons-isaiah-55',
        author_id='richard-rogers',
        author='Richard Rogers',
        work_id='two-sermons-on-conversion-isaiah-55',
        title='Two Sermons on Conversion from Isaiah 55:1–2 (1612)',
        year='1612',
        edition='Updated English public-domain edition, Reformed Books Online (2014)',
        licence='LicenseRef-Public-Domain',
        credit='Richard Rogers (1612); public-domain edition by Reformed Books Online (2014)',
        url=RBO_BASE + '2014/07/rogers-richard-two-sermons-on-conversion-from-isaiah-55.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=r'^(?:Preface|First Sermon|Second Sermon|Sermon\s+[12I])',
        rights_basis='Front matter: "The contents and the specific version of this book are in the public domain and are not under any copyright restrictions."',
    ),
    dict(
        slug='rutherford-baptism-children-of-adherents',
        author_id='samuel-rutherford',
        author='Samuel Rutherford',
        work_id='on-baptism-of-children-of-adherents',
        title='On the Baptism of the Children of Adherents (1642)',
        year='1642',
        edition='Chapter 12 of A Peaceable and Temperate Plea for Paul’s Presbytery in Scotland (1642); Reformed Books Online public-domain edition (2014)',
        licence='LicenseRef-Public-Domain',
        credit='Samuel Rutherford (1642); public-domain edition by Reformed Books Online (2014)',
        url=RBO_BASE + '2014/07/rutherford-samuel-on-baptism-of-the-children-of-adherents.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=None,
        rights_basis='Front matter: "The contents and the specific version of this book are in the public domain and are not under any copyright restrictions."',
    ),
    dict(
        slug='rutherford-defense-church-of-scotland',
        author_id='samuel-rutherford',
        author='Samuel Rutherford',
        work_id='defense-of-the-church-of-scotland',
        title='A Defense of the Church of Scotland (1644)',
        year='1644',
        edition='Updated English public-domain edition, Reformed Books Online (2015)',
        licence='LicenseRef-Public-Domain',
        credit='Samuel Rutherford (1644); public-domain edition by Reformed Books Online (2015)',
        url=RBO_BASE + '2015/02/rutherford-samuel-defense-of-the-church-of-scotland.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        start_page=2,
        heading_re=None,
        rights_basis='Front matter: "The contents and the specific version of this book are in the public domain and are not under any copyright restrictions."',
    ),
]

EEBO_WORKS = [
    ('A34242', 'westminster-assembly', 'Westminster Assembly', 'confession-and-catechisms', 'The Confession of Faith, Larger and Shorter Catechisms', '1671', 'London/Edinburgh, 1671'),
    ('A09339', 'william-perkins', 'William Perkins', 'a-golden-chaine', 'A Golden Chaine, or The Description of Theologie', '1600', 'Cambridge, 1600'),
    ('A09365', 'william-perkins', 'William Perkins', 'cases-of-conscience', 'The Whole Treatise of the Cases of Conscience', '1606', 'Cambridge, 1606'),
    ('A09453', 'william-perkins', 'William Perkins', 'a-reformed-catholike', 'A Reformed Catholike', '1598', 'Cambridge, 1598'),
    ('A25291', 'william-ames', 'William Ames', 'marrow-of-sacred-divinity', 'The Marrow of Sacred Divinity', '1642', 'London, 1642'),
    ('A69129', 'william-ames', 'William Ames', 'conscience-power-and-cases', 'Conscience with the Power and Cases Thereof', '1639', 'London, 1639'),
    ('A53686', 'john-owen', 'John Owen', 'doctrine-of-justification', 'The Doctrine of Justification by Faith', '1677', 'London, 1677'),
    ('A53720', 'john-owen', 'John Owen', 'pneumatologia', 'Pneumatologia, or A Discourse Concerning the Holy Spirit', '1676', 'London, 1676'),
    ('A53713', 'john-owen', 'John Owen', 'communion-with-god', 'Of Communion with God the Father, Sonne, and Holy Ghost', '1657', 'Oxford, 1657'),
    ('A53715', 'john-owen', 'John Owen', 'mortification-of-sin', 'Of the Mortification of Sin in Believers', '1668', 'London, 1668'),
    ('A53712', 'john-owen', 'John Owen', 'indwelling-sin', 'The Nature, Power, Deceit, and Prevalency of Indwelling-Sin in Believers', '1675', 'London, 1675'),
    ('A53707', 'john-owen', 'John Owen', 'glory-of-christ', 'Meditations and Discourses Concerning the Glory of Christ', '1691', 'London, 1691'),
    ('A57975', 'samuel-rutherford', 'Samuel Rutherford', 'lex-rex', 'Lex, Rex: The Law and the Prince', '1644', 'London, 1644'),
    ('A57969', 'samuel-rutherford', 'Samuel Rutherford', 'due-right-of-presbyteries', 'The Due Right of Presbyteries', '1644', 'London, 1644'),
    ('A57970', 'samuel-rutherford', 'Samuel Rutherford', 'joshua-redivivus-letters', 'Joshua Redivivus, or Mr. Rutherfoord’s Letters', '1664', 'Rotterdam, 1664'),
    ('A57980', 'samuel-rutherford', 'Samuel Rutherford', 'survey-of-spirituall-antichrist', 'A Survey of the Spirituall Antichrist', '1648', 'London, 1648'),
    ('A42757', 'george-gillespie', 'George Gillespie', 'aarons-rod-blossoming', 'Aaron’s Rod Blossoming, or The Divine Ordinance of Church-Government Vindicated', '1646', 'London, 1646'),
    ('A42763', 'george-gillespie', 'George Gillespie', 'cxi-propositions', 'CXI Propositions Concerning the Ministerie and Government of the Church', '1647', 'Edinburgh, 1647'),
    ('A01760', 'george-gillespie', 'George Gillespie', 'english-popish-ceremonies', 'A Dispute Against the English-Popish Ceremonies', '1637', 'Leiden, 1637'),
    ('A27017', 'richard-baxter', 'Richard Baxter', 'saints-everlasting-rest', 'The Saints Everlasting Rest', '1650', 'London, 1650'),
    ('A26932', 'richard-baxter', 'Richard Baxter', 'gildas-salvianus-reformed-pastor', 'Gildas Salvianus: The Reformed Pastor', '1656', 'London, 1656'),
    ('A26892', 'richard-baxter', 'Richard Baxter', 'a-christian-directory', 'A Christian Directory, or A Summ of Practical Theologie and Cases of Conscience', '1673', 'London, 1673'),
    ('A12171', 'richard-sibbes', 'Richard Sibbes', 'bruised-reede-and-smoaking-flax', 'The Bruised Reede, and Smoaking Flax', '1630', 'London, 1630'),
    ('A12198', 'richard-sibbes', 'Richard Sibbes', 'soules-conflict', 'The Soules Conflict with It Selfe', '1635', 'London, 1635'),
    ('A65285', 'thomas-watson', 'Thomas Watson', 'body-of-practical-divinity', 'A Body of Practical Divinity', '1692', 'London, 1692'),
    ('A65276', 'thomas-watson', 'Thomas Watson', 'art-of-divine-contentment', 'Autarkeia, or The Art of Divine Contentment', '1654', 'London, 1654'),
    ('A39663', 'john-flavel', 'John Flavel', 'fountain-of-life-opened', 'The Fountain of Life Opened', '1673', 'London, 1673'),
    ('A39659', 'john-flavel', 'John Flavel', 'mystery-of-providence', 'Divine Conduct, or The Mysterie of Providence', '1678', 'London, 1678'),
    ('A30598', 'jeremiah-burroughs', 'Jeremiah Burroughs', 'rare-jewel-of-christian-contentment', 'The Rare Jewel of Christian Contentment', '1649', 'London, 1649'),
    ('A01902', 'thomas-goodwin', 'Thomas Goodwin', 'returne-of-prayers', 'The Returne of Prayers', '1636', 'London, 1636'),
    ('A17183', 'heinrich-bullinger', 'Heinrich Bullinger', 'decades-1-2', 'Fiftie Godlie and Learned Sermons (Decades 1–2)', '1577', 'London, 1577; Decades 1–2 (20 sermons)'),
    ('A03590', 'richard-hooker', 'Richard Hooker', 'lawes-of-ecclesiasticall-politie', 'Of the Lawes of Ecclesiasticall Politie (Books 1–4)', '1604', 'London, 1604; Books 1–4'),
    ('A64622', 'james-ussher', 'James Ussher', 'body-of-divinitie', 'A Body of Divinitie, or The Summe and Substance of Christian Religion', '1645', 'London, 1645'),
    ('A30170', 'john-bunyan', 'John Bunyan', 'pilgrims-progress', 'The Pilgrim’s Progress', '1678', 'London, 1678'),
    ('A57385', 'francis-roberts', 'Francis Roberts', 'mysterium-et-medulla-bibliorum', 'Mysterium & Medulla Bibliorum: The Mysterie and Marrow of the Bible', '1657', 'London, 1657'),
    ('A30243', 'anthony-burgess', 'Anthony Burgess', 'spiritual-refining', 'Spiritual Refining, or A Treatise of Grace and Assurance', '1652', 'London, 1652'),
    ('A68107', 'william-gouge', 'William Gouge', 'of-domesticall-duties', 'Of Domesticall Duties: Eight Treatises', '1622', 'London, 1622'),
    ('A47625', 'edward-leigh', 'Edward Leigh', 'systeme-or-body-of-divinity', 'A Systeme or Body of Divinity', '1654', 'London, 1654'),
    ('A35955', 'david-dickson', 'David Dickson', 'therapeutica-sacra', 'Therapeutica Sacra', '1664', 'Edinburgh, 1664'),
    ('A35959', 'david-dickson', 'David Dickson', 'truths-victory-over-error', 'Truths Victory over Error', '1684', 'Edinburgh, 1684'),
    ('A37046', 'james-durham', 'James Durham', 'the-law-unsealed', 'The Law Unsealed: A Practical Exposition of the Ten Commandments', '1676', 'Glasgow, 1676'),
    ('A59685', 'thomas-shepard', 'Thomas Shepard', 'the-sound-beleever', 'The Sound Beleever: A Treatise of Evangelicall Conversion', '1645', 'London, 1645'),
    ('A68595', 'theodore-beza', 'Theodore Beza', 'briefe-and-pithie-summe', 'A Briefe and Pithie Summe of the Christian Faith', '1565', 'London, 1565; tr. Robert Fyll'),
    ('A19571', 'thomas-cranmer', 'Thomas Cranmer', 'defence-true-catholike-doctrine', 'A Defence of the True and Catholike Doctrine of the Sacrament', '1550', 'London, 1550'),
    ('A04459', 'john-jewel', 'John Jewel', 'apologie-of-the-church-of-england', 'An Apologie or Answere in Defence of the Churche of Englande', '1564', 'London, 1564; tr. Ann Bacon'),
    ('A14144', 'william-tyndale', 'William Tyndale', 'parable-of-the-wicked-mammon', 'The Parable of the Wicked Mammon', '1528', 'Antwerp, 1528'),
    ('A04928', 'john-knox', 'John Knox', 'first-blast-of-the-trumpet', 'The First Blast of the Trumpet Against the Monstruous Regiment of Women', '1558', 'Geneva, 1558'),
    ('A17705', 'john-calvin', 'John Calvin', 'sermons-on-ephesians', 'Sermons upon the Epistle of S. Paule to the Ephesians', '1577', 'London, 1577; tr. Arthur Golding'),
]

BIBLIA_AMERICANA = [
    dict(
        slug='biblia-americana-vol-01-genesis',
        work_id='biblia-americana-vol-01-genesis',
        title='Biblia Americana, Vol. 1: Genesis',
        editor='Reiner Smolinski',
        year='2010',
        eisbn='978-3-16-163498-7',
        url=RBO_BASE + '2026/10/Biblia-1-Gen.pdf',
        mohr_url='https://www.mohrsiebeck.com/en/multi-volume-work/biblia-americana-9783162007452/',
    ),
    dict(
        slug='biblia-americana-vol-02-exodus-deuteronomy',
        work_id='biblia-americana-vol-02-exodus-deuteronomy',
        title='Biblia Americana, Vol. 2: Exodus–Deuteronomy',
        editor='Reiner Smolinski',
        year='2019',
        eisbn='978-3-16-163499-4',
        url=RBO_BASE + '2026/10/Biblia-2-Ex-to-Deut.pdf',
        mohr_url='https://www.mohrsiebeck.com/en/book/exodus-deuteronomy-9783161634994/',
    ),
    dict(
        slug='biblia-americana-vol-03-joshua-2-chronicles',
        work_id='biblia-americana-vol-03-joshua-2-chronicles',
        title='Biblia Americana, Vol. 3: Joshua–2 Chronicles',
        editor='Kenneth P. Minkema',
        year='2013',
        eisbn='978-3-16-163500-7',
        url=RBO_BASE + '2026/10/Biblia-3-Josh-to-2-Chron.pdf',
        mohr_url='https://www.mohrsiebeck.com/en/book/joshua-2-chronicles-9783161635007/',
    ),
    dict(
        slug='biblia-americana-vol-04-ezra-psalms',
        work_id='biblia-americana-vol-04-ezra-psalms',
        title='Biblia Americana, Vol. 4: Ezra–Psalms',
        editor='Harry Clark Maddux',
        year='2014',
        eisbn='978-3-16-163501-4',
        url=RBO_BASE + '2026/10/Biblia-4-Ezr-to-Psalms.pdf',
        mohr_url='https://www.mohrsiebeck.com/en/book/ezra-psalms-9783161635014/',
    ),
    dict(
        slug='biblia-americana-vol-05-proverbs-jeremiah',
        work_id='biblia-americana-vol-05-proverbs-jeremiah',
        title='Biblia Americana, Vol. 5: Proverbs–Jeremiah',
        editor='Jan Stievermann',
        year='2015',
        eisbn='978-3-16-163502-1',
        url=RBO_BASE + '2026/10/Biblia-5-Prov-to-Jer.pdf',
        mohr_url='https://www.mohrsiebeck.com/en/multi-volume-work/biblia-americana-9783162007452/',
    ),
    dict(
        slug='biblia-americana-vol-09-romans-philemon',
        work_id='biblia-americana-vol-09-romans-philemon',
        title='Biblia Americana, Vol. 9: Romans–Philemon',
        editor='Robert E. Brown',
        year='2018',
        eisbn='978-3-16-163503-8',
        url=RBO_BASE + '2026/10/Biblia-9-Rom-Philem.pdf',
        mohr_url='https://www.mohrsiebeck.com/en/book/romans-philemon-9783161635038/',
    ),
    dict(
        slug='biblia-americana-vol-10-hebrews-revelation',
        work_id='biblia-americana-vol-10-hebrews-revelation',
        title='Biblia Americana, Vol. 10: Hebrews–Revelation',
        editor='Jan Stievermann',
        year='2023',
        eisbn='978-3-16-163504-5',
        url=RBO_BASE + '2026/10/Biblia-10-Heb-Rev.pdf',
        mohr_url='https://www.mohrsiebeck.com/en/book/hebrews-revelation-9783161635045/',
    ),
]

RBO_EXCLUDED_AUDIT = {
    'audited_total_pdfs': 58,
    'admitted_tier_a': 17,
    'excluded_cc_by_nd': 37,
    'excluded_copyright_or_unstated': 3,
    'held_conditional_pd': [
        'Alting-Henry-On-the-Light-of-Nature.pdf (places translation in public domain "to be used only for godly [purposes]"; held out of Tier A due to field-of-use condition)',
    ],
    'note': 'All 58 PDFs on https://reformedbooksonline.com/exclusive-books-to-rbo/ were individually downloaded and inspected on 2026-12-28. RBO uses CC BY-ND 4.0 on 37 files (including modernized historical editions such as Rutherford and Calderwood), which CrispFolio excludes under noDerivatives.',
}


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def fetch_url(url: str, cache_path: Path | None = None) -> bytes:
    if cache_path and cache_path.is_file():
        return cache_path.read_bytes()
    req = urllib.request.Request(url, headers={'User-Agent': 'CrispFolio-Reformed-Library/1.0'})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=120) as resp:
                data = resp.read()
            if cache_path:
                cache_path.parent.mkdir(parents=True, exist_ok=True)
                cache_path.write_bytes(data)
            return data
        except (urllib.error.HTTPError, urllib.error.URLError, TimeoutError) as err:
            if attempt == 2:
                raise
            time.sleep(3 * (attempt + 1))
    raise RuntimeError('unreachable')


def xml_clean(text: str) -> str:
    # Remove illegal XML 1.0 control characters.
    return re.sub(r'[\x00-\x08\x0b\x0c\x0e-\x1f\x7f-\x9f]', '', text)


def format_tei_inline(text: str) -> str:
    """Convert CrispFolio \\x02..\\x03 italic markers into <hi rend="italic"> safely."""
    parts = []
    pos = 0
    for m in re.finditer(r'\x02([^\x02\x03]+)\x03', text):
        parts.append(escape(xml_clean(text[pos:m.start()])))
        parts.append(f'<hi rend="italic">{escape(xml_clean(m.group(1)))}</hi>')
        pos = m.end()
    parts.append(escape(xml_clean(text[pos:])))
    return ''.join(parts)


def make_tei(title: str, author: str, licence_id: str, licence_uri: str, source_bibl: str,
             encoding_note: str, sections: list[tuple[str, str, list[str]]],
             editor: str | None = None, xml_lang: str = 'eng') -> bytes:
    """Build deterministic TEI P5 XML with verified non-empty textpart sections."""
    if not sections:
        raise ValueError(f'No sections produced for {title}')
    ed_xml = f'<editor>{escape(xml_clean(editor))}</editor>' if editor else ''
    lines = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<TEI xmlns="http://www.tei-c.org/ns/1.0">',
        '<teiHeader><fileDesc>',
        f'<titleStmt><title>{escape(xml_clean(title))}</title><author>{escape(xml_clean(author))}</author>{ed_xml}</titleStmt>',
        f'<publicationStmt><availability><licence target="{escape(licence_uri)}">{escape(licence_id)}</licence></availability></publicationStmt>',
        f'<sourceDesc><bibl>{escape(xml_clean(source_bibl))}</bibl></sourceDesc>',
        '</fileDesc>',
        f'<encodingDesc><p>{escape(xml_clean(encoding_note))}</p></encodingDesc>',
        '</teiHeader>',
        f'<text xml:lang="{escape(xml_lang)}"><body>',
        f'<div type="edition" xml:lang="{escape(xml_lang)}">',
    ]
    seen_ids = set()
    for sec_id, heading, paras in sections:
        if sec_id in seen_ids:
            raise ValueError(f'Duplicate section id {sec_id} in {title}')
        seen_ids.add(sec_id)
        cleaned_paras = [p.strip() for p in paras if p and p.strip()]
        if not cleaned_paras:
            continue
        lines.append(f'<div type="textpart" subtype="section" n="{escape(sec_id)}">')
        if heading and heading.strip():
            lines.append(f'<head>{escape(xml_clean(heading.strip()))}</head>')
        for p in cleaned_paras:
            lines.append(f'<p>{format_tei_inline(p)}</p>')
        lines.append('</div>')
    lines.append('</div>')
    lines.append('</body></text>')
    lines.append('</TEI>')
    out = ('\n'.join(lines) + '\n').encode('utf-8')
    # Verify XML parses cleanly.
    ET.fromstring(out)
    return out


# ---------------------------------------------------------------------------
# 1. RBO PDF -> TEI P5 converter (deterministic via pinned PyMuPDF)
# ---------------------------------------------------------------------------

def _clean_pdf_page_lines(raw_text: str, is_rbo: bool = True) -> list[str]:
    lines = []
    for line in raw_text.splitlines():
        s = unicodedata.normalize('NFKC', line).strip()
        if not s:
            lines.append('')
            continue
        if is_rbo:
            if re.fullmatch(r'(?:Page\s+)?\d+(?:\s+\d+)?', s):
                continue
            if re.fullmatch(r'(?:Reformed\s+Books\s+Online|ReformedBooksOnline\.com)', s, re.I):
                continue
        lines.append(s)
    return lines


def _lines_to_paragraphs(lines: list[str]) -> list[str]:
    paras: list[str] = []
    buf: list[str] = []

    def flush():
        if not buf:
            return
        joined = ''
        for piece in buf:
            if not joined:
                joined = piece
            elif joined.endswith('-') and not joined.endswith('--') and piece and piece[0].islower():
                joined = joined[:-1] + piece
            else:
                joined = joined + ' ' + piece
        joined = re.sub(r'\s+', ' ', joined).strip()
        if joined:
            paras.append(joined)
        buf.clear()

    for line in lines:
        if not line:
            flush()
        else:
            buf.append(line)
    flush()
    return paras


def convert_rbo_pdf(spec: dict, raw_pdf: bytes) -> tuple[bytes, dict]:
    import fitz

    doc = fitz.open(stream=raw_pdf, filetype='pdf')
    # Verify licence notice inside PDF front/back matter.
    front_text = '\n'.join(doc[i].get_text('text') for i in range(min(5, len(doc))))
    tail_text = '\n'.join(doc[i].get_text('text') for i in range(max(0, len(doc) - 2), len(doc)))
    lic_check = (front_text + '\n' + tail_text).lower()
    if 'noderivatives' in lic_check or 'no-derivatives' in lic_check or 'by-nd' in lic_check:
        raise ValueError(f"Refusing CC BY-ND file: {spec['slug']}")
    if spec['licence'] == 'CC-BY-4.0':
        if 'creative commons attribution 4.0' not in lic_check:
            raise ValueError(f"Missing CC BY 4.0 notice in {spec['slug']}")
    else:
        if 'public domain' not in re.sub(r'\s+', ' ', lic_check):
            raise ValueError(f"Missing public domain notice in {spec['slug']}")

    start_idx = max(0, spec.get('start_page', 2) - 1)
    all_lines: list[str] = []
    for idx in range(start_idx, len(doc)):
        page = doc[idx]
        # Extract blocks sorted in reading order to preserve natural paragraph breaks.
        blocks = sorted(page.get_text('blocks'), key=lambda b: (round(b[1], 1), round(b[0], 1)))
        for b in blocks:
            if b[6] != 0:  # text block only
                continue
            b_lines = _clean_pdf_page_lines(b[4], is_rbo=True)
            b_paras = _lines_to_paragraphs(b_lines)
            for p in b_paras:
                all_lines.append(p)
                all_lines.append('')
    raw_paras = [p for p in all_lines if p]

    # Segment into sections by heading regex if provided, else chunk cleanly by ~15 paragraphs.
    heading_re = re.compile(spec['heading_re']) if spec.get('heading_re') else None
    sections: list[tuple[str, str, list[str]]] = []
    if heading_re:
        cur_head = ''
        cur_paras: list[str] = []
        sec_num = 0
        for p in raw_paras:
            if len(p) <= 140 and heading_re.match(p):
                if cur_paras:
                    sec_num += 1
                    sections.append((str(sec_num), cur_head, cur_paras))
                    cur_paras = []
                cur_head = p
            else:
                cur_paras.append(p)
        if cur_paras:
            sec_num += 1
            sections.append((str(sec_num), cur_head, cur_paras))

    # Fallback if heading split produced < 2 sections on a multi-page work, or > 80 sections.
    if not sections or (len(sections) == 1 and len(raw_paras) > 25):
        sections = []
        chunk = 15
        for i in range(0, len(raw_paras), chunk):
            sec_num = i // chunk + 1
            sections.append((str(sec_num), '', raw_paras[i:i + chunk]))

    licence_uri = (
        'https://creativecommons.org/licenses/by/4.0/'
        if spec['licence'] == 'CC-BY-4.0'
        else 'https://creativecommons.org/publicdomain/mark/1.0/'
    )
    tei = make_tei(
        title=spec['title'],
        author=spec['author'],
        licence_id=spec['licence'],
        licence_uri=licence_uri,
        source_bibl=f"{spec['edition']}. Source PDF: {spec['url']}",
        encoding_note=(
            'Extracted deterministically from the cleared Reformed Books Online PDF via '
            'tool/reformed_library.py (PyMuPDF). Running page numbers and site banners removed.'
        ),
        sections=sections,
    )
    paras_count = sum(len(s[2]) for s in sections)
    words_count = sum(len(p.split()) for s in sections for p in s[2])
    return tei, dict(sections=len(sections), paragraphs=paras_count, words=words_count)


# ---------------------------------------------------------------------------
# 2. EEBO-TCP XML -> TEI P5 converter (CC0 1.0, hand-keyed early modern texts)
# ---------------------------------------------------------------------------

EEBO_SKIP_DIVS = {
    'title_page', 'half_title', 'table_of_contents', 'index', 'errata',
    'illustration', 'illustrations', 'imprimatur', 'license', 'colophon',
    'publishers_advertisement', 'list', 'frontispiece',
}


def convert_eebo_xml(tcp: str, title: str, author: str, edition: str, raw_xml: bytes,
                     lang: str = 'en') -> tuple[bytes, dict]:
    raw_str = raw_xml.decode('utf-8', 'replace')
    words_src = re.sub(r'<g ref="char:EOL(?:un)?hyphen"/>', '', raw_str)
    words_src = re.sub(r'\w*<g ref="char:cmb[^>]*>[^<]*</g>\w*|<[^>]*>', ' ', words_src)
    words = Words([words_src])

    root = ET.fromstring(raw_xml)
    body = root.find(f'.//{NS}text/{NS}body')
    if body is None:
        raise ValueError(f'Missing <body> in EEBO-TCP {tcp}')

    sections: list[tuple[str, str, list[str]]] = []

    def extract_paras(elem: ET.Element) -> list[str]:
        out: list[str] = []
        for child in elem:
            k = eebo_kind(child)
            if k == 'div':
                continue
            if k in ('head', 'pb', 'milestone', 'fw', 'note', 'figure', 'trailer', 'argument'):
                continue
            if k == 'p':
                s = eebo_clean(eebo_inline(child), words)
                if s:
                    out.append(eebo_initial(s))
            elif k in ('lg', 'q', 'list', 'sp', 'opener', 'closer', 'postscript', 'signed', 'salute', 'table', 'floatingText'):
                sub = []
                for desc in child:
                    dk = eebo_kind(desc)
                    if dk in ('l', 'p', 'item', 'row', 'signed', 'salute'):
                        s = eebo_clean(eebo_inline(desc), words)
                        if s:
                            sub.append(s)
                if sub:
                    out.append('\n'.join(sub) if k == 'lg' else ' '.join(sub))
                else:
                    s = eebo_clean(eebo_inline(child), words)
                    if s:
                        out.append(s)
            elif k == 'l':
                s = eebo_clean(eebo_inline(child), words)
                if s:
                    out.append(s)
        return out

    def get_head(elem: ET.Element) -> str:
        heads = []
        for h in elem.findall(f'{NS}head'):
            s = re.sub(r'[\x02\x03]', '', eebo_clean(eebo_inline(h), words)).strip()
            if s:
                heads.append(s)
        return ' — '.join(heads)[:220]

    def walk_div(div: ET.Element, ancestors: list[str]):
        dtype = (div.get('type') or '').lower()
        if dtype in EEBO_SKIP_DIVS:
            return
        head = get_head(div)
        trail = [*ancestors, head] if head else list(ancestors)
        own_paras = extract_paras(div)
        child_divs = [c for c in div if eebo_kind(c) == 'div' and (c.get('type') or '').lower() not in EEBO_SKIP_DIVS]

        if own_paras:
            full_head = ' · '.join(t for t in trail if t)[-240:]
            # Split very large single-block treatises (e.g. Pilgrim's Progress) into readable chunks of ~20 paragraphs.
            if not child_divs and len(own_paras) > 60:
                for i in range(0, len(own_paras), 20):
                    sec_head = full_head if i == 0 else ''
                    sections.append((str(len(sections) + 1), sec_head, own_paras[i:i + 20]))
            else:
                sections.append((str(len(sections) + 1), full_head, own_paras))

        for c in child_divs:
            walk_div(c, trail if len(trail) <= 2 else trail[-2:])

    # Walk direct body content and divs.
    top_paras = extract_paras(body)
    if top_paras:
        sections.append(('1', title, top_paras))
    for d in body.findall(f'{NS}div'):
        walk_div(d, [])

    if not sections:
        raise ValueError(f'No readable sections extracted from EEBO-TCP {tcp}')

    tei = make_tei(
        title=title,
        author=author,
        licence_id='CC0-1.0',
        licence_uri='https://creativecommons.org/publicdomain/zero/1.0/',
        source_bibl=(
            f'{edition}. Typed from the print by the Early English Books Online Text Creation '
            f'Partnership: {TCP_PAGE.format(tcp=tcp)}'
        ),
        encoding_note=(
            'Converted from EEBO-TCP CC0 TEI XML by tool/reformed_library.py. Original early-modern '
            'spelling is preserved; long s is normalized to s, vv to w, EOL hyphens joined and '
            'standard abbreviations expanded. Marginal notes and title pages are omitted.'
        ),
        sections=sections,
        xml_lang='lat' if lang == 'la' else 'eng',
    )
    paras_count = sum(len(s[2]) for s in sections)
    words_count = sum(len(p.split()) for s in sections for p in s[2])
    return tei, dict(sections=len(sections), paragraphs=paras_count, words=words_count)


# ---------------------------------------------------------------------------
# 3. Cotton Mather Biblia Americana (Mohr Siebeck CC BY-SA 4.0) -> TEI P5
# ---------------------------------------------------------------------------

def convert_biblia_americana(spec: dict, raw_pdf: bytes) -> tuple[bytes, dict]:
    import fitz

    doc = fitz.open(stream=raw_pdf, filetype='pdf')
    imprint = '\n'.join(doc[i].get_text('text') for i in range(min(8, len(doc))))
    imprint_norm = re.sub(r'\s+', ' ', imprint)
    if 'CC BY-SA 4.0' not in imprint_norm or 'creativecommons.org/licenses/by-sa/4.0' not in imprint_norm.lower():
        raise ValueError(f"Missing verified Mohr Siebeck CC BY-SA 4.0 notice in {spec['slug']}")

    toc = doc.get_toc()
    if not toc:
        raise ValueError(f"Missing PDF outline TOC in {spec['slug']}")

    # Locate Part 2: The Text through the end of Mather's text (before Appendices / Bibliography / Index).
    p2_idx = next((i for i, row in enumerate(toc) if re.search(r'Part\s+2\b', row[1], re.I)), None)
    if p2_idx is None:
        raise ValueError(f"Could not find Part 2 bookmark in {spec['slug']}")
    end_idx = next(
        (i for i in range(p2_idx + 1, len(toc))
         if toc[i][0] == 1 and re.search(r'Appendix|Bibliography|Index', toc[i][1], re.I)),
        len(toc),
    )
    end_page_1based = toc[end_idx][2] if end_idx < len(toc) else len(doc) + 1

    # Collect leaf/chapter entries inside Part 2.
    entries = toc[p2_idx + 1:end_idx]
    # Keep distinct (title, page) entries in order; deduplicate duplicate consecutive page targets.
    slices: list[tuple[str, int, int]] = []
    for i, (_, label, start_p) in enumerate(entries):
        next_p = entries[i + 1][2] if i + 1 < len(entries) else end_page_1based
        if start_p >= end_page_1based:
            continue
        if next_p <= start_p:
            # Skip container heading that shares exact start page with its first child chapter.
            if i + 1 < len(entries) and entries[i + 1][2] == start_p:
                continue
            next_p = start_p + 1
        clean_label = re.sub(r'\s+', ' ', unicodedata.normalize('NFKC', label)).strip()
        slices.append((clean_label, start_p, min(next_p, end_page_1based)))

    sections: list[tuple[str, str, list[str]]] = []
    for sec_title, p_start, p_end in slices:
        paras: list[str] = []
        for pno in range(p_start - 1, p_end - 1):
            page = doc[pno]
            page_h = page.rect.height
            # Skip running header in the top margin (y1 < 58pt) and stray bottom page numbers.
            blocks = sorted(page.get_text('blocks'), key=lambda b: (round(b[1], 1), round(b[0], 1)))
            for bi, b in enumerate(blocks):
                if b[6] != 0:
                    continue
                if b[1] > page_h - 32.0:
                    continue
                raw_block = b[4].strip()
                # Mohr Siebeck running headers sit in the top margin (y1 < 56pt on Vols. 2–4/9–10,
                # y1 < 78pt on Vols. 1/5) and carry a page number with a short running title.
                if b[3] < 57.0 or (
                    bi == 0 and b[3] < 80.0 and len(raw_block) < 100
                    and (re.match(r'^\d+\s+\S', raw_block) or re.search(r'\s\d+$', raw_block))
                ):
                    continue
                b_lines = _clean_pdf_page_lines(b[4], is_rbo=False)
                for p in _lines_to_paragraphs(b_lines):
                    if re.fullmatch(r'\d+', p):
                        continue
                    paras.append(p)
        if paras:
            sections.append((str(len(sections) + 1), sec_title, paras))

    if not sections:
        raise ValueError(f"No sections extracted from {spec['slug']}")

    tei = make_tei(
        title=spec['title'],
        author='Cotton Mather',
        editor=spec['editor'],
        licence_id='CC-BY-SA-4.0',
        licence_uri='https://creativecommons.org/licenses/by-sa/4.0/',
        source_bibl=(
            f"Cotton Mather, {spec['title']}, ed. {spec['editor']} (Tübingen: Mohr Siebeck, "
            f"{spec['year']}; unchanged OA ebook 2024, eISBN {spec['eisbn']}; licensed CC BY-SA 4.0 since 05/2026)."
        ),
        encoding_note=(
            'Part 2 (Cotton Mather’s commentary text and accompanying scholarly notes) extracted '
            'deterministically by publisher PDF bookmarks via tool/reformed_library.py (PyMuPDF). '
            'Tier B optional open edition under CC BY-SA 4.0; Mohr Siebeck reserves TDM under § 44b UrhG; '
            'not store-eligible and not a commercial/model training grant.'
        ),
        sections=sections,
    )
    paras_count = sum(len(s[2]) for s in sections)
    words_count = sum(len(p.split()) for s in sections for p in s[2])
    return tei, dict(sections=len(sections), paragraphs=paras_count, words=words_count)


# ---------------------------------------------------------------------------
# Catalog record generation & verification
# ---------------------------------------------------------------------------

def catalog_record(row: dict) -> dict:
    a, w, sid = row['author_id'], row['work_id'], row['source_id']
    lang = row.get('language', 'en')
    vid = f'{lang}-tei'
    lic = row['licence']
    t = tier(lic)
    if t not in ('A', 'B'):
        raise ValueError(f'Excluded licence {lic} for {row["slug"]}')
    collection = 'reformed-library-' + t.lower()
    path = f'authors/{a}/works/{w}/{sid}/{vid}.xml'
    commercial_ok = (t == 'A') and bool(row.get('commercial_training_candidate', True))
    common = dict(
        licence=lic,
        tier=t,
        credit=row['credit'],
        quality=row['quality'],
        notes=row['notes'],
        commercial_training_candidate=commercial_ok,
    )
    source = dict(
        id=f'{a}/{w}/{sid}',
        author=a,
        work=w,
        source=sid,
        title=row['title'],
        publisher=row['publisher'],
        year=row['year'],
        url=row['source_page'],
        download_url=row['source_url'],
        collection=collection,
        rights={'basis': row['rights_basis'], 'source_sha256': row['source_sha256']},
        **common,
    )
    variant = dict(
        id=f'{a}/{w}/{sid}/{vid}',
        author=a,
        work=w,
        source=sid,
        variant=vid,
        path=path,
        language=lang,
        format='xml',
        source_url=row['source_url'],
        sections=row['sections'],
        paragraphs=row['paragraphs'],
        words=row['words'],
        sha256=row['tei_sha256'],
        bytes=row['tei_bytes'],
        **common,
    )
    return dict(
        authors=dict(id=a, name=row['author'], works_path=f'authors/{a}/works'),
        works=dict(id=f'{a}/{w}', author=a, work=w, title=row['title'], directory=f'authors/{a}/works/{w}'),
        sources=source,
        variants=variant,
    )


def _cache_file(cache: Path | None, kind: str, name: str) -> Path | None:
    if cache is None:
        return None
    if kind == 'rbo-pdf':
        return cache / 'rbo_exclusives' / name
    if kind == 'eebo-tcp':
        return cache / 'eebo_reformed' / name
    if kind == 'biblia-americana':
        return cache / 'biblia_americana' / name
    return cache / name


def build_all(cache: Path | None, output: Path, pinned: dict | None = None) -> tuple[list[dict], list[dict]]:
    """Convert all 72 works; if pinned registry is provided, verify exact source & TEI SHA-256."""
    pinned_by_slug = {w['slug']: w for w in pinned['works']} if pinned else None
    manifest_rows = []
    catalog_rows = []

    # 1. 17 RBO cleared exclusive PDFs
    for spec in RBO_PDFS:
        fname = spec['url'].split('/')[-1]
        raw = fetch_url(spec['url'], _cache_file(cache, 'rbo-pdf', fname))
        src_sha = sha256_bytes(raw)
        tei, stats = convert_rbo_pdf(spec, raw)
        tei_sha = sha256_bytes(tei)
        row = dict(
            slug=spec['slug'],
            source_kind='rbo-pdf',
            author_id=spec['author_id'],
            author=spec['author'],
            work_id=spec['work_id'],
            source_id='rbo-cleared',
            title=spec['title'],
            edition=spec['edition'],
            year=spec['year'],
            publisher='Reformed Books Online',
            licence=spec['licence'],
            tier=tier(spec['licence']),
            credit=spec['credit'],
            source_url=spec['url'],
            source_page=spec['page'],
            source_sha256=src_sha,
            source_bytes=len(raw),
            tei_sha256=tei_sha,
            tei_bytes=len(tei),
            quality='cleared-rbo-digital-edition',
            notes=(
                'Individually rights-verified Reformed Books Online exclusive edition. '
                + ('2019 third-party foreword and introduction omitted; 1818 lecture notes only.' if spec['slug'] == 'alexander-lecture-notes-1818' else 'Converted from born-digital PDF.')
            ),
            rights_basis=spec['rights_basis'],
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
        print(f"  [rbo-pdf] {row['slug']:42s} {stats['sections']:4d} sec | {stats['words']:7d} w | {row['licence']}", flush=True)

    # 2. 48 EEBO-TCP Reformed & Puritan classics
    for tcp, aid, author, wid, title, year, edition in EEBO_WORKS:
        url = TCP_RAW.format(tcp=tcp)
        raw = fetch_url(url, _cache_file(cache, 'eebo-tcp', f'{tcp}.xml'))
        src_sha = sha256_bytes(raw)
        tei, stats = convert_eebo_xml(tcp, title, author, edition, raw)
        tei_sha = sha256_bytes(tei)
        slug = f'eebo-{aid}-{wid}'
        row = dict(
            slug=slug,
            tcp=tcp,
            source_kind='eebo-tcp',
            author_id=aid,
            author=author,
            work_id=wid,
            source_id=f'eebo-tcp-{tcp.lower()}',
            title=title,
            edition=f'{edition}; EEBO-TCP {tcp}',
            year=year,
            publisher='Early English Books Online Text Creation Partnership',
            licence='CC0-1.0',
            tier='A',
            credit=f'{author} ({year}); Early English Books Online Text Creation Partnership ({tcp}), CC0 1.0',
            source_url=url,
            source_page=TCP_PAGE.format(tcp=tcp),
            source_sha256=src_sha,
            source_bytes=len(raw),
            tei_sha256=tei_sha,
            tei_bytes=len(tei),
            quality='eebo-tcp-hand-keyed',
            notes='Hand-keyed early-modern print from EEBO-TCP (CC0 1.0); original spelling kept with long s and EOL hyphens normalized.',
            rights_basis=f'Pre-1701 print ({year}); EEBO-TCP Phase I/II XML dedicated to public domain under CC0 1.0 ({TCP_PAGE.format(tcp=tcp)}).',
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
        print(f"  [eebo]    {tcp} {row['slug']:42s} {stats['sections']:4d} sec | {stats['words']:7d} w | CC0-1.0", flush=True)

    # 3. 7 Cotton Mather Biblia Americana OA volumes (Tier B, CC BY-SA 4.0)
    for spec in BIBLIA_AMERICANA:
        fname = spec['url'].split('/')[-1]
        raw = fetch_url(spec['url'], _cache_file(cache, 'biblia-americana', fname))
        src_sha = sha256_bytes(raw)
        tei, stats = convert_biblia_americana(spec, raw)
        tei_sha = sha256_bytes(tei)
        row = dict(
            slug=spec['slug'],
            source_kind='biblia-americana',
            author_id='cotton-mather',
            author='Cotton Mather',
            work_id=spec['work_id'],
            source_id='mohr-siebeck-oa',
            title=spec['title'],
            edition=f"ed. {spec['editor']} (Mohr Siebeck, {spec['year']}; OA ebook 2024, eISBN {spec['eisbn']})",
            year=spec['year'],
            publisher='Mohr Siebeck',
            licence='CC-BY-SA-4.0',
            tier='B',
            credit=f"Cotton Mather (1693–1728), {spec['title']}, ed. {spec['editor']}, Mohr Siebeck ({spec['year']}/2024, eISBN {spec['eisbn']}), CC BY-SA 4.0",
            source_url=spec['url'],
            source_page=spec['mohr_url'],
            source_sha256=src_sha,
            source_bytes=len(raw),
            tei_sha256=tei_sha,
            tei_bytes=len(tei),
            quality='scholarly-oa-edition',
            notes=(
                'Part 2 (Mather’s commentary and scholarly notes) from Mohr Siebeck Open Access CC BY-SA 4.0 edition '
                '(licensed since 05/2026). Optional Tier B download, excluded from store builds; publisher reserves '
                'text and data mining under § 44b UrhG (not for commercial use or model training).'
            ),
            rights_basis=(
                f"Copyright page of {fname} (eISBN {spec['eisbn']}): \"This publication is licensed since 05/2026 under "
                "the license 'Creative Commons Attribution – ShareAlike 4.0 International' (CC BY-SA 4.0).\" "
                "Includes § 44b UrhG TDM reservation; kept strictly Tier B with commercial_training_candidate=False."
            ),
            commercial_training_candidate=False,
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
        print(f"  [mather]  {row['slug']:42s} {stats['sections']:4d} sec | {stats['words']:7d} w | CC-BY-SA-4.0 (Tier B)", flush=True)

    return manifest_rows, catalog_rows


def publish(output: Path, catalog_rows: list[dict], audit_bytes: bytes) -> str:
    """Publish verified TEI payloads, merged catalogs, audit receipt and tier index in one atomic HF commit."""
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
        payloads[f'audit/reformed-library-{sha256_bytes(audit_bytes)}.json'] = audit_bytes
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
                    commit_message='Reformed Books Online cleared Tier A (EEBO-TCP + RBO) and Tier B (Biblia Americana) library',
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
            'checked': '2026-12-28',
            'pymupdf_version': '1.25.5',
            'summary': {
                'total_works': len(rows),
                'tier_a_works': sum(1 for r in rows if r['tier'] == 'A'),
                'tier_b_works': sum(1 for r in rows if r['tier'] == 'B'),
                'total_sections': sum(r['sections'] for r in rows),
                'total_paragraphs': sum(r['paragraphs'] for r in rows),
                'total_words': sum(r['words'] for r in rows),
                'total_tei_bytes': sum(r['tei_bytes'] for r in rows),
            },
            'rbo_exclusive_audit': RBO_EXCLUDED_AUDIT,
            'works': rows,
        }
        args.registry.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
        print('Wrote registry:', args.registry, doc['summary'])
        return 0

    audit_bytes = args.registry.read_bytes()
    pinned = json.loads(audit_bytes)
    rows, catalog_rows = build_all(args.cache, args.output, pinned=pinned)
    print(f"Verified {len(rows)} Reformed library TEI witnesses ({sum(r['tei_bytes'] for r in rows):,} bytes, {sum(r['words'] for r in rows):,} words)")
    if args.publish:
        publish(args.output, catalog_rows, audit_bytes)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
