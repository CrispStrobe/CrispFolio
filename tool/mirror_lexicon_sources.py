#!/usr/bin/env python3
"""Mirror verified structured dictionary sources into cstr/crispfolio-sources.

The source bytes are preserved verbatim under `lexicons/` with a metadata record.
Publishing is guarded by the current parent, refuses to replace a different payload,
and verifies every uploaded file by read-back.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import socket
from pathlib import Path
from urllib.request import Request, urlopen

# On hosts where IPv6 is advertised but unreachable, Python prefers IPv6 and
# hangs while curl falls back to IPv4. Prefer IPv4 for this staging tool.
_orig_getaddrinfo = socket.getaddrinfo
socket.getaddrinfo = lambda *a, **k: [
    x for x in _orig_getaddrinfo(*a, **k) if x[0] == socket.AF_INET
]

ROOT = Path(__file__).resolve().parent.parent
STAGE = ROOT / "build/hf-crispfolio-sources"
REPO = "cstr/crispfolio-sources"
RECEIPT = ROOT / "tool/lexicon_sources_published.json"

SOURCES = {
    "abbott-smith": {
        "title": "Abbott-Smith, A Manual Greek Lexicon of the New Testament (1922)",
        "language": "grc",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": "G. Abbott-Smith, A Manual Greek Lexicon of the New Testament (Edinburgh 1922); TEI by the Translatable Exegetical Tools contributors; public domain",
        "repository": "translatable-exegetical-tools/Abbott-Smith",
        "revision": "8c00cb244761aa23659421a8cbbbf7a3b27b7d59",
        "file": "abbott-smith.tei.xml",
        "byte_length": 5698817,
        "sha256": "99821bee411626b4aa3e674040297b54b267eff86cb4f9b7ef69a8bdb18b6f90",
        "extra": [("README.md", "README.md")],
    },
    "hebrew-strong": {
        "title": "Open Scriptures HebrewStrong (Strong's Hebrew and Aramaic Dictionary)",
        "language": "hbo",
        "tier": "A",
        "licence": "CC-BY-4.0",
        "attribution": "Open Scriptures Hebrew Bible Project, CC BY 4.0; Strong's Hebrew Dictionary text public domain",
        "repository": "openscriptures/HebrewLexicon",
        "revision": "21c9add13bc727d3a951361778e97e3ff7afd1ce",
        "file": "HebrewStrong.xml",
        "byte_length": 2749042,
        "sha256": "a628f4f89f8bdaf2483fd3faf1abc8653cc6717758dfc9f24beb7571d9bdd0c4",
        "extra": [("readme.md", "README.md")],
    },
    "thayer-grc": {
        "title": "Thayer's Greek-English Lexicon of the New Testament (1889), digitized",
        "language": "grc",
        "tier": "A",
        "licence": "CC0-1.0",
        "attribution": "Joseph Henry Thayer, A Greek-English Lexicon of the New Testament (1889), public domain; digitization by Nigel M. Sipa and contributors, CC0 1.0",
        "repository": "nigelmsipa/thayers-greek-lexicon-dataset",
        "revision": "e4a42b1cea86c3cb592b3e87c350fac6e9c46b13",
        "file": "data/thayer_lexicon.jsonl",
        "name": "thayer_lexicon.jsonl",
        "byte_length": 15789792,
        "sha256": "837eceefc48f1a05b0f6aa031214c4c675536f3e4bfa0ea2b00dae1c22675526",
        "extra": [("README.md", "README.md")],
        "local_extra": [("tool/thayer_review.json", "thayer_review.json")],
    },
    "elyot-1538": {
        "title": "The Dictionary of Sir Thomas Elyot (1538), EEBO-TCP transcription",
        "language": "la",
        "tier": "A",
        "licence": "CC0-1.0",
        "attribution": "Sir Thomas Elyot, The Dictionary of syr Thomas Eliot knyght (1538); Text Creation Partnership EEBO-TCP A21313 transcription, CC0 1.0",
        "repository": "textcreationpartnership/A21313",
        "revision": "689a801203c938ac3384beca6c745b5fbbdf1fe5",
        "file": "A21313.xml",
        "byte_length": 4289921,
        "sha256": "b2b6b3eecc22041770e30b8156306e84b1ea9f74ed22364468385815ee4919dc",
    },
    "elementary-lewis": {
        "title": "An Elementary Latin Dictionary (1890), Perseus TEI",
        "language": "la",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Charlton T. Lewis, An Elementary Latin Dictionary (New York 1890); Perseus Digital Library, CC BY-SA 4.0",
        "repository": "PerseusDL/lexica",
        "revision": "1c34cdf756c63cf37db61bd366d733431dbd7aa0",
        "file": "CTS_XML_TEI/perseus/pdllex/lat/viaf2845558/viaf001/viaf2845558.viaf001.xml",
        "name": "elementary-lewis.xml",
        "byte_length": 14537285,
        "sha256": "f6087b2fcfc0d10d4a74a946bcbb45ded41b1e68ce112a39eb5b95817475195e",
        "extra": [("README.md", "README.md")],
    },
    "autenrieth": {
        "title": "Autenrieth, A Homeric Dictionary for Schools and Colleges (1891), Perseus/Alpheios TEI",
        "language": "grc",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Georg Autenrieth, A Homeric Dictionary for Schools and Colleges (New York: Harper and Brothers, 1891); TEI from the Perseus Digital Library, converted by the Alpheios Project, CC BY-SA 4.0",
        "repository": "alpheios-project/aut",
        "revision": "7c6322e1f7a9cca9c40f9ac9c12c844893744d79",
        "file": "db/lexica/grc/aut/uautenrieth.xml",
        "name": "uautenrieth.xml",
        "byte_length": 4286227,
        "sha256": "c08cd0fc2880328ae82bf04c9f62d7bec4cc39b63f7c2ec26a4bb0ef3c27e960",
        "notes": "Alpheios holds the Perseus dictionary TEI; the repository has no standalone LICENSE file, so Perseus's CC BY-SA 4.0 terms are recorded with the attribution.",
    },
    "sophocles": {
        "title": "E. A. Sophocles, A Greek Lexicon of the Roman and Byzantine Periods (from B.C. 146 to A.D. 1100) (New York, 1887; memorial edition 1914)",
        "language": "grc",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": "E. A. Sophocles, A Greek Lexicon of the Roman and Byzantine Periods (from B.C. 146 to A.D. 1100) (New York: Charles Scribner's Sons, 1887; memorial edition 1914), public domain; OCR/TEI by the Ionian University Sophocles Lexicon project, taken from open-greek/dilemma@6e56044; compiled by PatristicTextArchive/pta_lexika@7697f2df.",
        "repository": "PatristicTextArchive/pta_lexika",
        "revision": "7697f2df412ddd5386fc4902b13f50e702b34cba",
        "file": "Sophocles.json",
        "byte_length": 9631282,
        "sha256": "b920350c59ed427e393c8bd40b5902e95e6f3fe72c52e5bc417bc4071363a9f8",
        "extra": [("README.md", "README.md"), ("sources/README.md", "SOURCES_README.md")],
        "notes": "Underlying 1887 print and faithful OCR/TEI are public domain; the PTA repository has no standalone LICENSE file. Known machine OCR errors remain (e.g. ΤΙ for II in references); verification against scans is a follow-up.",
    },
    "jastrow": {
        "title": "Marcus Jastrow, A Dictionary of the Targumim, the Talmud Babli and Yerushalmi, and the Midrashic Literature (London: Luzac, 1903)",
        "language": "he",
        "tier": "A",
        "licence": "LicenseRef-Public-Domain",
        "attribution": "Marcus Jastrow, A Dictionary of the Targumim, the Talmud Babli and Yerushalmi, and the Midrashic Literature (London: Luzac, 1903), public domain; digitized by Sefaria (Public Domain); print-collated 2026-12-31 against London 1903 scans (Internet Archive dictionaryoftarg01jastuoft and dictionaryoftarg02jastuoft)",
        "source": "https://www.sefaria.org/Jastrow",
        "revision": "Sefaria small dump generation 1798681000843629",
        "local_main": "build/dictionaries/Jastrow-1903.xml",
        "file": "Jastrow-1903.xml",
        "byte_length": 22927222,
        "sha256": "055800054db19571724b0ab17f2069bb1be919237374f95ddf82d1b5fb98bf2b",
        "local_extra": [
            ("build/dictionaries/Jastrow-1903-collated.xml", "Jastrow-1903-collated.xml"),
            ("tool/jastrow/collation.json", "collation.json"),
            ("tool/jastrow/README.md", "README.md"),
        ],
        "notes": "Jastrow-1903.xml is the unchanged Sefaria snapshot conversion (32,512 ordered entries). Jastrow-1903-collated.xml applies tool/jastrow/collate.py using collation.json; six entries were checked against the London 1903 print scans, with two printed definitions recovered, two equivalences verified, and two bare printed headings documented without manufactured glosses.",
    },
    "ramminger-nlw": {
        "title": "Neulateinische Wortliste — Latin of Europe 1300–1600, German definitions",
        "language": "la",
        "tier": "B",
        "licence": "CC-BY-NC-SA-4.0",
        "attribution": "Johann Ramminger, Neulateinische Wortliste (NLW), data provided by the author; RDF conversion by Federica Iurescia, Eleonora Litta, Marco Passarotti, Matteo Pellegrini, Giovanni Moretti and Paolo Ruffolo (CIRCSE, Università Cattolica del Sacro Cuore / LiLa), CC BY-NC-SA 4.0",
        "repository": "CIRCSE/NeulateinischeWortliste",
        "revision": "b71eea21453af951dc0d91db6d4adbd08c8bff21",
        "file": "ttl/NLW.ttl",
        "name": "NLW.ttl",
        "byte_length": 45793720,
        "sha256": "e9a6eff5cf0da081c620778bdb3812a059c872e66ac8d6c4a24de302248f640b",
        "extra": [("README.md", "README.md")],
        "local_extra": [("build/lexicon-raw/nlw.jsonl", "nlw.jsonl")],
        "notes": "RDF metadata dct:license points to Wikidata Q42553662 = CC BY-NC-SA 4.0; README has conflicting badge/link text (BY-NC-SA 3.0 badge, BY-SA 4.0 sentence), so the stricter CC BY-NC-SA 4.0 is recorded. nlw.jsonl is generated by tool/import_ramminger.py from the raw TTL.",
    },
    "wikt-enm": {
        "title": "Wiktionary Middle English → English (kaikki/Wiktextract export)",
        "language": "enm",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Middle%20English/kaikki.org-dictionary-MiddleEnglish.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Middle%20English/kaikki.org-dictionary-MiddleEnglish.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-MiddleEnglish.jsonl.gz",
        "name": "wikt-enm.jsonl.gz",
        "byte_length": 8320451,
        "sha256": "e01228e2232a73f3f36e01272abd3a50a35507cc784e6a7be6c3d0b01360eed4",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-enm.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-dum": {
        "title": "Wiktionary Middle Dutch → English (kaikki/Wiktextract export)",
        "language": "dum",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Middle%20Dutch/kaikki.org-dictionary-MiddleDutch.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Middle%20Dutch/kaikki.org-dictionary-MiddleDutch.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-MiddleDutch.jsonl.gz",
        "name": "wikt-dum.jsonl.gz",
        "byte_length": 705874,
        "sha256": "850dedc9390db3914524e56fb060345ec14a5885a96161ea2a221ba2c8d8ad72",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-dum.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-el": {
        "title": "Wiktionary Modern Greek → English (kaikki/Wiktextract export)",
        "language": "el",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Greek/kaikki.org-dictionary-Greek.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Greek/kaikki.org-dictionary-Greek.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Greek.jsonl.gz",
        "name": "wikt-el.jsonl.gz",
        "byte_length": 25208708,
        "sha256": "cbf73c15005e143c496dc46c155a593e8d59880ef2059761d26e89fe2f96ff25",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-el.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-pi": {
        "title": "Wiktionary Pali → English (kaikki/Wiktextract export)",
        "language": "pi",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Pali/kaikki.org-dictionary-Pali.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Pali/kaikki.org-dictionary-Pali.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Pali.jsonl.gz",
        "name": "wikt-pi.jsonl.gz",
        "byte_length": 3372700,
        "sha256": "4bbc9a54511c1fa81361dd816dd6b956540630a3a5481d4556445cfeb273cb35",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-pi.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "qamus-ilc-pilot": {
        "title": "al-Qāmūs al-muḥīṭ — selected Arabic dictionary sections (ILC4CLARIN pilot)",
        "language": "ar",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Al-Fīrūzābādī, al-Qāmūs al-muḥīṭ; digital edition by Ouafae Nahli, Arsalane Zarghili and Mustapha Khalfi, ILC4CLARIN ILC-98, ILC-110, ILC-115 and ILC-128; selected Arabic articles reformatted by CrispFolio without automatic translation links, CC BY-SA 4.0",
        "source": "https://hdl.handle.net/20.500.11752/ILC-97",
        "revision": "ILC4CLARIN reviewed sections ILC-98, ILC-110, ILC-115, ILC-128 (2026-12-31 digests)",
        "local_main": "build/dictionaries/qamus.xml",
        "file": "qamus.xml",
        "byte_length": 4021913 ,
        "sha256": "f0417bf19b20fd15db492b462c5d22f02712d9954fc25e880a9fafbf6a190588",
        "local_extra": [
            ("build/qamus-sources/98.zip", "sources/ILC-98.zip"),
            ("build/qamus-sources/110.zip", "sources/ILC-110.zip"),
            ("build/qamus-sources/115.zip", "sources/ILC-115.zip"),
            ("build/qamus-sources/128.zip", "sources/ILC-128.zip"),
        ],
        "notes": "Tier B share-alike, download-only, omitted from store builds. qamus.xml is generated by tool/qamus.py from the four pinned raw ZIPs; the separate pack packs/qamus-ilc-pilot.folio.gz is built by tool/qamus_pack.dart. Automatic translation links are omitted; counts include homographs and incomplete XML records are skipped.",
    },
    "wikt-got": {
        "title": "Wiktionary Gothic → English (kaikki/Wiktextract export)",
        "language": "got",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Gothic/kaikki.org-dictionary-Gothic.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Gothic/kaikki.org-dictionary-Gothic.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Gothic.jsonl.gz",
        "name": "wikt-got.jsonl.gz",
        "byte_length": 4566798,
        "sha256": "0119b06123b0f663a7d7910e392fa18b2ce723b01113acbd23bd1088ca45d477",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-got.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-non": {
        "title": "Wiktionary Old Norse → English (kaikki/Wiktextract export)",
        "language": "non",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20Norse/kaikki.org-dictionary-OldNorse.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20Norse/kaikki.org-dictionary-OldNorse.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldNorse.jsonl.gz",
        "name": "wikt-non.jsonl.gz",
        "byte_length": 4391924,
        "sha256": "ac9074feab199424c751c42ad6fa7725fff513d1e6deafa67fb8f91fd0b959ea",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-non.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-fro": {
        "title": "Wiktionary Old French → English (kaikki/Wiktextract export)",
        "language": "fro",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Old%20French/kaikki.org-dictionary-OldFrench.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Old%20French/kaikki.org-dictionary-OldFrench.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-OldFrench.jsonl.gz",
        "name": "wikt-fro.jsonl.gz",
        "byte_length": 3717253,
        "sha256": "b440285db09798ee3970f8540fca5cb53fb220e587e4386afddd4242cfc90578",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-fro.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-frm": {
        "title": "Wiktionary Middle French → English (kaikki/Wiktextract export)",
        "language": "frm",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Middle%20French/kaikki.org-dictionary-MiddleFrench.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Middle%20French/kaikki.org-dictionary-MiddleFrench.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-MiddleFrench.jsonl.gz",
        "name": "wikt-frm.jsonl.gz",
        "byte_length": 1465224,
        "sha256": "4b6a02bcd8300e410842fe395b68b6ea0eda6f7f98a162fb4c41bb6e8e66cda7",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-frm.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-akk": {
        "title": "Wiktionary Akkadian → English (kaikki/Wiktextract export)",
        "language": "akk",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Akkadian/kaikki.org-dictionary-Akkadian.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Akkadian/kaikki.org-dictionary-Akkadian.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Akkadian.jsonl.gz",
        "name": "wikt-akk.jsonl.gz",
        "byte_length": 454941,
        "sha256": "eb788326ac16df24fe9bd1b9e393f69d14ec769abb670168638450e6914935aa",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-akk.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-sux": {
        "title": "Wiktionary Sumerian → English (kaikki/Wiktextract export)",
        "language": "sux",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Sumerian/kaikki.org-dictionary-Sumerian.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Sumerian/kaikki.org-dictionary-Sumerian.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Sumerian.jsonl.gz",
        "name": "wikt-sux.jsonl.gz",
        "byte_length": 276321,
        "sha256": "09d46e80c60361cc937fcc4660b67c4a8198e33ea8d85323ab758392c76c6451",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-sux.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-uga": {
        "title": "Wiktionary Ugaritic → English (kaikki/Wiktextract export)",
        "language": "uga",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Ugaritic/kaikki.org-dictionary-Ugaritic.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Ugaritic/kaikki.org-dictionary-Ugaritic.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Ugaritic.jsonl.gz",
        "name": "wikt-uga.jsonl.gz",
        "byte_length": 195100,
        "sha256": "a76e91f1b44f0dbfb915742803d176ee61addf86cf25185b38be253c16945d20",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-uga.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
    "wikt-sa": {
        "title": "Wiktionary Sanskrit → English (kaikki/Wiktextract export)",
        "language": "sa",
        "tier": "B",
        "licence": "CC-BY-SA-4.0",
        "attribution": "Contributors of the English Wiktionary, CC BY-SA 4.0; read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org",
        "source": "https://kaikki.org/dictionary/Sanskrit/kaikki.org-dictionary-Sanskrit.jsonl.gz",
        "url": "https://kaikki.org/dictionary/Sanskrit/kaikki.org-dictionary-Sanskrit.jsonl.gz",
        "revision": "kaikki.org export 2026-12-31",
        "file": "kaikki.org-dictionary-Sanskrit.jsonl.gz",
        "name": "wikt-sa.jsonl.gz",
        "byte_length": 16250755,
        "sha256": "4b3c033ca581e199c47018d0db9e1c4490a368e2763ded22065c25d0879bdd86",
        "notes": "Tier B, download-only, omitted from store builds. Raw kaikki JSONL gzip mirrored verbatim; the separate pack packs/wikt-sa.folio.gz uses the same CC BY-SA 4.0 terms.",
    },
}


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def fetch(url: str) -> bytes:
    req = Request(url, headers={"User-Agent": "CrispFolio-lexicon-mirror/1.0"})
    with urlopen(req, timeout=120) as r:
        return r.read()


def stage_one(key: str, meta: dict) -> list[tuple[str, bytes]]:
    if meta.get("local_main"):
        data = (ROOT / meta["local_main"]).read_bytes()
    elif meta.get("url"):
        data = fetch(meta["url"])
    else:
        raw_url = f"https://raw.githubusercontent.com/{meta['repository']}/{meta['revision']}/{meta['file']}"
        data = fetch(raw_url)
    if len(data) != meta["byte_length"] or sha(data) != meta["sha256"]:
        raise SystemExit(f"{key}: source bytes differ from pin")
    # Use the clean id as folder, not repository login, so paths are stable and readable.
    folder = f"lexicons/{meta['tier'].lower()}/{key}"
    source_name = meta.get("name", meta["file"])
    files = [(f"{folder}/{source_name}", data)]
    for remote_name, local_name in meta.get("extra", []):
        url = f"https://raw.githubusercontent.com/{meta['repository']}/{meta['revision']}/{remote_name}"
        files.append((f"{folder}/{local_name}", fetch(url)))
    derived = []
    for local_path, name in meta.get("local_extra", []):
        payload = (ROOT / local_path).read_bytes()
        path = f"{folder}/{name}"
        files.append((path, payload))
        derived.append({"path": path, "bytes": len(payload), "sha256": sha(payload)})
    source = meta.get("source") or meta.get("url") or f"https://github.com/{meta['repository']}"
    record = {
        "id": key,
        "title": meta["title"],
        "language": meta["language"],
        "tier": meta["tier"],
        "licence": meta["licence"],
        "attribution": meta["attribution"],
        "source": source,
        "revision": meta["revision"],
        "upstream_file": meta["file"],
        "path": f"{folder}/{source_name}",
        "bytes": len(data),
        "sha256": meta["sha256"],
        "checked": "2026-12-31",
        "warnings": {
            "thayer-grc": "Automated OCR extraction marked review_status needs_review; verify entries against the 1889 print before treating as critical text.",
        }.get(key, ""),
        **({"notes": meta["notes"]} if meta.get("notes") else {}),
        **({"derived": derived} if derived else {}),
    }
    files.append((f"{folder}/metadata.json", (json.dumps(record, ensure_ascii=False, indent=2) + "\n").encode()))
    for path, payload in files:
        out = STAGE / path
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(payload)
    return files


def publish(files: list[tuple[str, bytes]], receipt_path: Path) -> str:
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download

    token = os.environ.get("HF_TOKEN")
    if not token:
        raise SystemExit("HF_TOKEN is not set")
    api = HfApi(token=token)
    parent = api.dataset_info(REPO).sha
    ops = []
    missing = []
    for path, data in files:
        try:
            local = hf_hub_download(
                REPO, path, repo_type="dataset", revision=parent, token=token,
                local_dir=str(STAGE / ".remote" / parent),
            )
        except Exception:
            missing.append((path, data))
            continue
        existing = Path(local).read_bytes()
        if existing != data:
            raise SystemExit(f"refusing to replace differing remote payload {path}")
    if missing:
        for path, data in missing:
            ops.append(CommitOperationAdd(path, data))
        commit = api.create_commit(
            repo_id=REPO, operations=ops, repo_type="dataset", parent_commit=parent,
            commit_message=f"Add {len(ops)} verified dictionary source files",
        )
        revision = commit.oid
        for path, data in missing:
            got = Path(hf_hub_download(REPO, path, repo_type="dataset", revision=revision, token=token, local_dir=str(STAGE / ".verify" / revision))).read_bytes()
            if got != data:
                raise SystemExit(f"read-back mismatch: {path}")
    else:
        revision = parent
    old_files = {}
    if receipt_path.exists():
        try:
            old_files = json.loads(receipt_path.read_text(encoding="utf-8")).get("files", {})
        except Exception:
            old_files = {}
    merged_files = dict(old_files)
    merged_files.update({path: {"bytes": len(data), "sha256": sha(data)} for path, data in files})
    receipt = {
        "revision": revision,
        "parent": parent,
        "checked": "2026-12-31",
        "files": {path: merged_files[path] for path in sorted(merged_files)},
    }
    receipt_path.write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return revision


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--only", nargs="*", choices=sorted(SOURCES), default=sorted(SOURCES))
    ap.add_argument("--publish", action="store_true")
    args = ap.parse_args()
    files: list[tuple[str, bytes]] = []
    for key in args.only:
        files += stage_one(key, SOURCES[key])
        print(f"staged {key}: {len(files)} files")
    if args.publish:
        print("published", publish(files, RECEIPT))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
