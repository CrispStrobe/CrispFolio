#!/usr/bin/env python3
"""Build Tier B TEI P5 dictionary XMLs from the pinned CAMENA Thesaurus Eruditionis mirror.

Reads verbatim CC BY-SA 4.0 TEI P4 XML files already mirrored in
``cstr/crispfolio-sources/camena/thesaurus/`` (verified by per-file SHA-256 from
``tool/camena_works.json``), decodes CAMENA Greek Beta Code inside
``<foreign lang="GR">`` to NFC polytonic Unicode, and emits clean TEI P5
``<entry>`` dictionaries ready for ``importTeiDictionary``.

Usage:
    python3 tool/camena_lexicons.py [--cache DIR] [--output DIR] [--only ID ...]
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import unicodedata
import urllib.request
from pathlib import Path
from xml.etree import ElementTree as ET
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
SNAPSHOT = ROOT / "tool" / "camena_works.json"
DEFAULT_HF_REV = "7104a14374108bde5769e45ce9579567b8c4379c"
HF_RAW_BASE = "https://huggingface.co/datasets/cstr/crispfolio-sources/raw"

# Exact definitions of the 8 Tier B CAMENA Thesaurus dictionaries.
DICTIONARIES: dict[str, dict] = {
    "camena-gesner-1749": {
        "title": "Novus Linguae et Eruditionis Romanae Thesaurus (Estienne / Gesner, 1749)",
        "author": "Robert Estienne; Johann Matthias Gesner",
        "edition": "Leipzig 1749 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Robert Estienne and Johann Matthias Gesner, Novus Linguae et Eruditionis "
            "Romanae Thesaurus (Leipzig: Caspar Fritsch Witwe & Bernhard Chr. Breitkopf, 1749). "
            "Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive "
            "by Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. "
            "TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/gesner.html",
        "parser": "gesner",
        "files": [
            "camena/thesaurus/Estienne-Gesner_thesaurus_1-a1.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_1-a2.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_1-b.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_1-c1.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_1-c2.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_1-c3.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_2-d.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_2-e.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_2-f-h.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_2-i-k.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_3-l.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_3-m.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_3-n-o.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_3-p1.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_3-p2.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_4-q-r.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_4-s.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_4-t.xml",
            "camena/thesaurus/Estienne-Gesner_thesaurus_4-v-z.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Arranged etymologically as in the 1749 print; CAMENA notes that some secondary headwords lack <emph> markup and Greek Beta Code has been converted to Unicode.",
        ],
    },
    "camena-nolte-1744": {
        "title": "Lexicon Latinae Linguae Antibarbarum Quadripartitum (Nolte, 1744)",
        "author": "Johann Friedrich Nolte",
        "edition": "Leipzig & Helmstedt 1744 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Johann Friedrich Nolte, Lexicon Latinae Linguae Antibarbarum Quadripartitum "
            "(Leipzig & Helmstedt: Weygand, 1744). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/nolte.html",
        "parser": "nolte",
        "files": [
            "camena/thesaurus/Nolte_lexicon_1.xml",
            "camena/thesaurus/Nolte_lexicon_2.xml",
            "camena/thesaurus/Nolte_lexicon_3-1.xml",
            "camena/thesaurus/Nolte_lexicon_3-2.xml",
            "camena/thesaurus/Nolte_lexicon_4-1.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Covers all four alphabetical parts (Orthographica, Prosodica, Etymologica, Syntactica) with early modern Latin–German style notes.",
        ],
    },
    "camena-junius-1606": {
        "title": "Nomenclator octilinguis (Hadrianus Junius, 1606)",
        "author": "Hadrianus Junius",
        "edition": "Paris 1606 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Hadrianus Junius, Nomenclator octilinguis: omnium rerum propria nomina continens "
            "(Paris, 1606). Digitized by CAMENA (Heidelberg University / University of Mannheim), "
            "XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/junus.html",
        "parser": "term_direct",
        "files": [
            "camena/thesaurus/Junius_nomenclator.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Topical 8-language vocabulary (Latin headwords with Greek, German AL., Dutch B., French G., Italian I., Spanish H., English A. glosses); chapter headings kept in notes.",
        ],
    },
    "camena-dausque-1677": {
        "title": "Orthographia Latini Sermonis Vetus et Nova · Vol. 2 (Dausque, 1677)",
        "author": "Claude Dausque",
        "edition": "Paris 1677 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Claude Dausque, Orthographia Latini Sermonis Vetus et Nova, Tom. 2 "
            "(Paris: Fredericus Leonard, 1677). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/dausque.html",
        "parser": "term_grouped",
        "files": [
            "camena/thesaurus/Dausque_orthographia_2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Alphabetical Latin orthographical lexicon (Volume 2 of Dausque 1677); Volume 1 treatise remains in the CAMENA reader collection.",
        ],
    },
    "camena-hackspan-1664": {
        "title": "Termini, Distinctiones et Divisiones Philosophico-Theologicae (Hackspan, 1664)",
        "author": "Theodor Hackspan",
        "edition": "Altdorf 1664 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Theodor Hackspan, Termini, Distinctiones et Divisiones Philosophico-Theologicae "
            "(Altdorf, 1664). Digitized by CAMENA (Heidelberg University / University of Mannheim), "
            "XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/hackspan.html",
        "parser": "term_grouped",
        "files": [
            "camena/thesaurus/Hackspan_termini_1.xml",
            "camena/thesaurus/Hackspan_termini_2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Early modern scholastic philosophical and theological terminology and distinctions.",
        ],
    },
    "camena-kahl-1612": {
        "title": "Lexicon Iuridicum Iuris Caesarei simul et Canonici · A–T excerpts (Kahl, 1612)",
        "author": "Johann Kahl (Johannes Calvinus)",
        "edition": "Geneva 1612 · CAMENA TEI A–T excerpts (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Johann Kahl (Johannes Calvinus), Lexicon Iuridicum Iuris Caesarei simul et Canonici "
            "(Geneva: Matthaeus Berjon, 1612). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/kahl.html",
        "parser": "kahl",
        "files": [
            f"camena/thesaurus/kahl1_{n}.xml"
            for n in [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19]
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Covers letters A–T only (U–Z are absent from the CAMENA XML archive), and entries preserve CAMENA's abbreviated legal headword/citation excerpts.",
        ],
    },
    "camena-hofmann-nomenclator-1698": {
        "title": "Lexicon Universale · Nomenclator Mixoglottos (Hofmann, 1698)",
        "author": "Johann Jacob Hofmann",
        "edition": "Leiden 1698 · Nomenclator index only, CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Johann Jacob Hofmann, Lexicon Universale — Nomenclator Mixoglottos (Leiden, 1698). "
            "Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive "
            "by Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. "
            "TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/hofmann.html",
        "parser": "hofmann_nomenclator",
        "files": [
            "camena/thesaurus/Hofmann_lexicon_nomenclator.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Multilingual vernacular-to-Latin proper-name, place-name and topical index (Nomenclator) from Tom. IV only; does not include the 4-volume main Lexicon Universale body.",
        ],
    },
    "camena-ducange-1710": {
        "title": "Glossarium Mediae et Infimae Latinitatis · 1710 partial excerpts (Du Cange / CAMENA)",
        "author": "Charles du Fresne, Sieur du Cange",
        "edition": "Frankfurt 1710 · CAMENA TEI partial excerpts (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Charles du Fresne, Sieur du Cange, Glossarium ad Scriptores Mediae et Infimae "
            "Latinitatis (Frankfurt am Main: Zunner / Jung, 1710). Digitized by CAMENA "
            "(Heidelberg University / University of Mannheim), XML archive by Neven Jovanović, "
            "CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary "
            "conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/ducange.html",
        "parser": "ducange_camena",
        "files": [
            "camena/thesaurus/DuCange_glossarium_a-c.xml",
            "camena/thesaurus/DuCange_glossarium_d-h.xml",
            "camena/thesaurus/DuCange_glossarium_i-n.xml",
            "camena/thesaurus/DuCange_glossarium_o-z.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "CAMENA 1710 transcription is partial: short articles marked '#' are complete, whereas longer articles marked '+' include only the opening excerpt. Consult the full 1710 print or Tier A OCR edition before citing.",
        ],
    },
    "camena-tixier-1607": {
        "title": "Epithetorum Opus Absolutissimum (Ravisius Textor / Tixier, 1607)",
        "author": "Jean Tixier de Ravisi (Ioannes Ravisius Textor)",
        "edition": "Douai 1607 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Jean Tixier de Ravisi (Ioannes Ravisius Textor), Epithetorum Opus Absolutissimum "
            "(Douai: Jean Bogard, 1607). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/tixier.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Tixier_epitheta_1.xml",
            "camena/thesaurus/Tixier_epitheta_2.xml",
            "camena/thesaurus/Tixier_epitheta_3.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Complete A–Z Neo-Latin dictionary of classical poetic epithets, mythological names, and verse citations.",
        ],
    },
    "camena-weinrich-1677": {
        "title": "Aerarium Poeticum · Latin–German Poetic Thesaurus (Weinrich, 1677)",
        "author": "Melchior Weinrich (ed. Joseph Clauder)",
        "edition": "Frankfurt 1677 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Melchior Weinrich, Aerarium Poeticum, ed. Joseph Clauder (Frankfurt am Main: "
            "Thomas Matthias Goetz Erben, 1677). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/weinrich.html",
        "parser": "weinrich_div3",
        "files": [
            "camena/thesaurus/Weinrich_aerarium_1.xml",
            "camena/thesaurus/Weinrich_aerarium_2.xml",
            "camena/thesaurus/Weinrich_aerarium_3.xml",
            "camena/thesaurus/Weinrich_aerarium_4.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Topical Latin–German poetic phrase and synonym thesaurus; German glosses from section headings are indexed as searchable variant forms.",
        ],
    },
    "camena-koenig-1678": {
        "title": "Bibliotheca Vetus et Nova · Author Lexicon (König, 1678)",
        "author": "Georg Matthias König",
        "edition": "Altdorf 1678 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Georg Matthias König, Bibliotheca Vetus et Nova (Altdorf: Endter / Meyer, 1678). "
            "Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive "
            "by Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. "
            "TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/koenig.html",
        "parser": "term_grouped",
        "files": [
            "camena/thesaurus/Koenig_bibliotheca_1.xml",
            "camena/thesaurus/Koenig_bibliotheca_2.xml",
            "camena/thesaurus/Koenig_bibliotheca_3.xml",
            "camena/thesaurus/Koenig_bibliotheca_4.xml",
            "camena/thesaurus/Koenig_bibliotheca_5.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Complete A–Z early modern bio-bibliographical lexicon of classical, patristic, medieval, Oriental, and humanist authors.",
        ],
    },
    "camena-manutius-adagia-1603": {
        "title": "Adagia Optimorum Utriusque Linguae Scriptorum (Erasmus / Manuzio, 1603)",
        "author": "Desiderius Erasmus; Paolo Manuzio",
        "edition": "Oberursel 1603 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Desiderius Erasmus and Paolo Manuzio, Adagia Optimorum Utriusque Linguae "
            "Scriptorum Omnia (Oberursel: Cornelius Sutor / Lazarus Zetzner, 1603). "
            "Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive "
            "by Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. "
            "TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/manutius.html",
        "parser": "div2_head",
        "files": [f"camena/thesaurus/Manutius_adagia_{n:02d}.xml" for n in range(1, 15)],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Complete 14-part Renaissance dictionary of classical Latin and Greek proverbs and idioms; embedded CAMENA Greek Beta Code is decoded to NFC polytonic Unicode.",
        ],
    },
    "camena-teissier-1686": {
        "title": "Catalogus Auctorum qui Librorum Catalogos scriptis consignarunt (Teissier, 1686)",
        "author": "Antoine Teissier",
        "edition": "Geneva 1686–1705 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Antoine Teissier, Catalogus Auctorum qui Librorum Catalogos, Indices, Bibliothecas, "
            "Virorum Litteratorum Elogia, Vitas, aut Orationes Funebres scriptis consignarunt "
            "(Geneva: Samuel De Tournes, 1686–1705). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/teissier.html",
        "parser": "term_grouped",
        "files": [
            "camena/thesaurus/Teissier_catalogus_1.xml",
            "camena/thesaurus/Teissier_catalogus_2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Complete A–Z early modern bibliographical lexicon of cataloguers, biographers, and library indices.",
        ],
    },
    "camena-alegambe-1643": {
        "title": "Bibliotheca Scriptorum Societatis Iesu (Alegambe, 1643)",
        "author": "Philippe Alegambe SJ",
        "edition": "Antwerp 1643 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Philippe Alegambe SJ, Bibliotheca Scriptorum Societatis Iesu (Antwerp: Joannes "
            "Meursius, 1643). Digitized by CAMENA (Heidelberg University / University of "
            "Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/alegambe.html",
        "parser": "term_grouped",
        "files": [
            "camena/thesaurus/Alegambe_bibliotheca_1.xml",
            "camena/thesaurus/Alegambe_bibliotheca_2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "A–Z bio-bibliographical lexicon of Jesuit theologians, philosophers, scientists, and humanist writers.",
        ],
    },
    "camena-lycosthenes-1602": {
        "title": "Apophthegmata ex Probatis Graecae Latinaeque Linguae Scriptoribus (Lycosthenes, 1602)",
        "author": "Conrad Lycosthenes (Konrad Wolffhart)",
        "edition": "Geneva 1602 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Conrad Lycosthenes, Apophthegmata ex Probatis Graecae Latinaeque Linguae Scriptoribus "
            "(Geneva: Iacobus Stoer, 1602). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/lycosthenes.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Lycosthenes_apophthegmata_1.xml",
            "camena/thesaurus/Lycosthenes_apophthegmata_2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Complete A–Z topical encyclopedia of classical Greek and Latin apophthegms (loci communes); embedded CAMENA Greek Beta Code is decoded to NFC polytonic Unicode.",
        ],
    },
    "camena-pena-lobel-1571": {
        "title": "Stirpium Adversaria Nova · Botanical Lexicon (Pena & L’Obel, 1571)",
        "author": "Pierre Pena; Matthias de L’Obel",
        "edition": "London 1571 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Pierre Pena and Matthias de L’Obel, Stirpium Adversaria Nova (London: Thomas "
            "Purfoot, 1571). Digitized by CAMENA (Heidelberg University / University of "
            "Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/pena.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Pena_adversaria_1.xml",
            "camena/thesaurus/Pena_adversaria_2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Renaissance botanical and pharmacological Latin/Greek plant encyclopedia referencing Dioscorides and classical naturalists; embedded CAMENA Greek Beta Code is decoded to NFC polytonic Unicode.",
        ],
    },
    "camena-giovio-1596": {
        "title": "Elogia Virorum Illustrium (Paolo Giovio, 1596)",
        "author": "Paolo Giovio (Paulus Iovius)",
        "edition": "Basel 1596 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Paolo Giovio, Elogia Virorum Bellica Virtute et Litteris Illustrium (Basel: "
            "Petrus Perna, 1596). Digitized by CAMENA (Heidelberg University / University of "
            "Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/giovio.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Giovio_elogia_1.xml",
            "camena/thesaurus/Giovio_elogia_2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Renaissance biographical lexicon and verse elogia of scholars, philosophers, poets, and military leaders.",
        ],
    },
    "camena-lycosthenes-parabolae-1602": {
        "title": "Parabolae sive Similitudines (Erasmus / Lycosthenes, 1602)",
        "author": "Desiderius Erasmus; Conrad Lycosthenes",
        "edition": "Geneva 1602 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Desiderius Erasmus and Conrad Lycosthenes, Parabolae sive Similitudines "
            "(Geneva: Iacobus Stoer, 1602). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/lycosthenes.html",
        "parser": "div3_head",
        "files": [
            "camena/thesaurus/Lycosthenes_parabolae.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "A–Z topical encyclopedia of classical similes and comparisons gathered from Plutarch, Seneca, Pliny, and Aristotle by Erasmus and arranged alphabetically by Lycosthenes.",
        ],
    },
    "camena-rossi-1645": {
        "title": "Pinacotheca Imaginum Illustrium (Gian Vittorio Rossi, 1645)",
        "author": "Gian Vittorio Rossi (Ianus Nicius Erythraeus)",
        "edition": "Amsterdam 1645 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Gian Vittorio Rossi (Ianus Nicius Erythraeus), Pinacotheca Imaginum Illustrium "
            "(Amsterdam: Jodocus Kalcovius, 1645). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/rossi.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Rossi_pinacotheca_1.xml",
            "camena/thesaurus/Rossi_pinacotheca_2.xml",
            "camena/thesaurus/Rossi_pinacotheca_3.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Three-part biographical lexicon of 16th- and 17th-century European scholars, jurists, poets, and theologians.",
        ],
    },
    "camena-lonitzer-1551": {
        "title": "Naturalis Historiae Opus Novum · Herbal & Naturalia (Lonitzer, 1551)",
        "author": "Adam Lonitzer (Adamus Lonicerus)",
        "edition": "Frankfurt 1551 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Adam Lonitzer, Naturalis Historiae Opus Novum (Frankfurt am Main: Christian "
            "Egenolph, 1551). Digitized by CAMENA (Heidelberg University / University of "
            "Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/lonitzer.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Lonitzer_historia_2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Early modern Latin herbal and natural-history reference lexicon covering trees, plants, and medicinal properties.",
        ],
    },
    "camena-cartari-1581": {
        "title": "Imagines Deorum qui ab Antiquis Colebantur (Cartari, 1581)",
        "author": "Vincenzo Cartari (tr. Antoine du Verdier)",
        "edition": "Lyon 1581 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Vincenzo Cartari, Imagines Deorum qui ab Antiquis Colebantur (Lyon: Barthélemy "
            "Honorat, 1581). Digitized by CAMENA (Heidelberg University / University of "
            "Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/cartari.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Cartari_imagines.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Renaissance mythographical reference encyclopedia on classical deities, rites, and iconography.",
        ],
    },
    "camena-dupuy-1634": {
        "title": "Nominum Propriorum Index (Dupuy / de Thou, 1634)",
        "author": "Jacques Dupuy (Iacobus Puteanus)",
        "edition": "Geneva 1634 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Jacques Dupuy (Iacobus Puteanus), Nominum Propriorum Virorum, Mulierum, Populorum "
            "quae in Jacobi Augusti Thuani Historiis leguntur Index (Geneva: Petrus Aubert, 1634). "
            "Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive by "
            "Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. "
            "TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/dupuy.html",
        "parser": "term_grouped",
        "files": [
            "camena/thesaurus/Dupuy_nomina.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Comprehensive A–Z Neo-Latin to vernacular historical onomasticon of personal, ethnic, and geographic names from Jacques-Auguste de Thou’s Historiae.",
        ],
    },
    "camena-pexenfelder-juridica-1704": {
        "title": "Apparatus Eruditionis · Juridica Vocabula (Pexenfelder, 1704)",
        "author": "Michael Pexenfelder, SJ",
        "edition": "Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Michael Pexenfelder, SJ, Apparatus Eruditionis tam Rerum quam Verborum — Juridica "
            "Vocabula (Sulzbach: Martin Endter, 1704). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/pexen/",
        "parser": "pexenfelder_juridica",
        "files": [
            "camena/thesaurus/pexenfelderindices.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "A–Z Latin–German legal glossary from the appendix to Michael Pexenfelder’s Apparatus Eruditionis.",
        ],
    },
    "camena-pexenfelder-de-la-1704": {
        "title": "Apparatus Eruditionis · Index Germanico-Latinus (Pexenfelder, 1704)",
        "author": "Michael Pexenfelder, SJ",
        "edition": "Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "de",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Michael Pexenfelder, SJ, Apparatus Eruditionis tam Rerum quam Verborum — Index V. "
            "Germanico-Latinus (Sulzbach: Martin Endter, 1704). Digitized by CAMENA (Heidelberg "
            "University / University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/pexen/",
        "parser": "pexenfelder_german",
        "files": [
            "camena/thesaurus/pexenfelderindices.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "A–Z Early New High German to Latin vocabulary from Index V of Michael Pexenfelder’s Apparatus Eruditionis.",
        ],
    },
    "camena-lauterbach-compendium": {
        "title": "Compendium Juris (Wolfgang Adam Lauterbach, c. 1697)",
        "author": "Wolfgang Adam Lauterbach (ed. Johann Jacob Schütz)",
        "edition": "Tübingen & Frankfurt c. 1697 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Wolfgang Adam Lauterbach, Compendium Juris (ed. Johann Jacob Schütz; Tübingen, "
            "Frankfurt am Main & Leipzig: Johann Georg Cotta / E. & J. R. Thurn, not before 1697). "
            "Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive by "
            "Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. "
            "TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/lauterbach.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Lauterbach_compendium_1.xml",
            "camena/thesaurus/Lauterbach_compendium_2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Systematic Roman-law reference compendium covering Digest/Pandect Books I–L with legal definitions and citations (Greek citations decoded to polytonic Unicode).",
        ],
    },
    "camena-lotichius-1625": {
        "title": "Bibliotheca Poetica (Johann Peter Lotichius, 1625–1628)",
        "author": "Johann Peter Lotichius",
        "edition": "Frankfurt 1625–1628 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Johann Peter Lotichius, Bibliotheca Poetica, Partes I–IV (Frankfurt am Main: Lucas "
            "Jennisius, 1625–1628). Digitized by CAMENA (Heidelberg University / University of "
            "Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/lotichius.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Lotichius_bibliotheca_1.xml",
            "camena/thesaurus/Lotichius_bibliotheca_3.xml",
            "camena/thesaurus/Lotichius_bibliotheca_4.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Four-part biographical lexicon of classical Greek, Roman, and Renaissance Neo-Latin poets (Part 1 XML contains Parts I, II, and the Poetriae appendix; epistolary appendix omitted).",
        ],
    },
    "camena-beze-1580": {
        "title": "Icones Virorum Doctrina Simul et Pietate Illustrium (Théodore de Bèze, 1580)",
        "author": "Théodore de Bèze",
        "edition": "Geneva 1580 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Théodore de Bèze, Icones, id est Verae Imagines Virorum Doctrina Simul et Pietate "
            "Illustrium, quibus adiectae sunt nonnullae picturae quas Emblemata vocant (Geneva: "
            "Joannes Laonius, 1580). Digitized by CAMENA (Heidelberg University / University of "
            "Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/beze.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Beze_icones.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Renaissance biographical gallery of European humanists and Reformers together with 44 Latin moral emblems.",
        ],
    },
    "camena-reusner-1719": {
        "title": "Icones sive Imagines Virorum Literis Illustrium (Nicolaus Reusner, 1719)",
        "author": "Nicolaus Reusner",
        "edition": "Frankfurt 1719 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Nicolaus Reusner, Icones sive Imagines Virorum Literis Illustrium (Frankfurt am Main: "
            "Balthasar Diehl, 1719). Digitized by CAMENA (Heidelberg University / University of "
            "Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/reusner.html",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Reusner_icones.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "A–Z biographical gallery of 90 German Renaissance scholars, jurists, physicians, and theologians.",
        ],
    },
    "camena-junius-appendix-1606": {
        "title": "Nomenclator · Greek–Latin Topical Appendix (Junius, 1606)",
        "author": "Hadrianus Junius",
        "edition": "Paris 1606 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Hadrianus Junius, Nomenclator octilinguis — Greek–Latin Appendix (Paris: David "
            "Douceur, 1606). Digitized by CAMENA (Heidelberg University / University of Mannheim), "
            "XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/junus.html",
        "parser": "junius_appendix",
        "files": [
            "camena/thesaurus/Junius_nomenclator_appendix.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Topical Latin–Greek bilingual glossary (51 chapters) from the appendix to Hadrianus Junius’s 1606 Nomenclator; polytonic Greek equivalents are decoded from Beta Code and indexed as searchable variants.",
        ],
    },
    "camena-kahl-appendix-1612": {
        "title": "Lexicon Iuridicum · Formulae Antiquae & De Verbis Feudalibus (Kahl, 1612)",
        "author": "Johann Kahl (Johannes Calvinus); François Hotman; Jacques Cujas",
        "edition": "Geneva 1612 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Johann Kahl (Johannes Calvinus), Lexicon Iuridicum — Formulae Antiquae Populi Romani "
            "& De Verbis Feudalibus (Geneva: Matthaeus Berjon, 1612). Digitized by CAMENA "
            "(Heidelberg University / University of Mannheim), XML archive by Neven Jovanović, "
            "CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/kahl.html",
        "parser": "kahl_appendix",
        "files": [
            "camena/thesaurus/kahl1_24.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Combines the Formulae Antiquae Populi Romani, ancient Roman statutory/Twelve Tables formulae, and the A–Z De Verbis Feudalibus glossary (Hotman, Cujas, Vulteius) appended to Kahl’s Lexicon Iuridicum.",
        ],
    },
    "camena-jonston-1650": {
        "title": "Historia Naturalis · Zoological Encyclopedia (Jonston, 1650–1653)",
        "author": "Johannes Jonston",
        "edition": "Frankfurt 1650–1653 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Johannes Jonston, Historiae Naturalis Libri (De Piscibus et Cetis, De Exanguibus "
            "Aquaticis, De Avibus, De Quadrupedibus, De Insectis, De Serpentibus et Draconibus; "
            "Frankfurt am Main: Matthias Merian Erben, 1650–1653). Digitized by CAMENA (Heidelberg "
            "University / University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/jonston.html",
        "parser": "jonston_leaves",
        "files": [
            "camena/thesaurus/Jonston_historia_naturalis_1.xml",
            "camena/thesaurus/Jonston_historia_naturalis_2.xml",
            "camena/thesaurus/Jonston_historia_naturalis_3.xml",
            "camena/thesaurus/Jonston_historia_naturalis_4.xml",
            "camena/thesaurus/Jonston_historia_naturalis_5.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Five-volume early modern zoological encyclopedia covering fishes, aquatic invertebrates, birds, quadrupeds, insects, and reptiles with classical Latin, Greek (decoded to polytonic Unicode), and vernacular names.",
        ],
    },
    "camena-sj-privilegia-1615": {
        "title": "Compendium Privilegiorum et Gratiarum Societatis Iesu (1615)",
        "author": "Societas Iesu (Collegium Romanum)",
        "edition": "Rome 1615 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Compendium Privilegiorum et Gratiarum Societatis Iesu (Rome: Collegium Romanum, 1615). "
            "Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive by "
            "Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. "
            "TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/societasjesu/",
        "parser": "sj_privilegia",
        "files": [
            "camena/thesaurus/SJ_compendium_privilegiorum.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "A–Z canon-law and ecclesiastical-privilege reference dictionary (Absolutio through Vota).",
        ],
    },
    "camena-bartholin-1660": {
        "title": "Anatomia Reformata · Anatomical Reference (Bartholin, 1660)",
        "author": "Thomas Bartholin; Caspar Bartholin",
        "edition": "The Hague 1660 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Thomas Bartholin, Anatomia ex Caspari Bartholini Parentis Institutionibus omniumque "
            "recentiorum et propriis observationibus tertium ad sanguinis circulationem reformata "
            "(The Hague: Adriaen Vlacq, 1660). Digitized by CAMENA (Heidelberg University / "
            "University of Mannheim), XML archive by Neven Jovanović, CC BY-SA 4.0 "
            "https://creativecommons.org/licenses/by-sa/4.0/. TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/bartholin/",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Bartholin_anatomia.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Comprehensive early modern Latin anatomical reference covering organs, muscles, vessels, nerves, and lymphatic circulation (plate captions omitted).",
        ],
    },
    "camena-pexenfelder-apparatus-1670": {
        "title": "Apparatus Eruditionis tam Rerum quam Verborum (Pexenfelder, 1670)",
        "author": "Michael Pexenfelder, SJ",
        "edition": "Nuremberg 1670 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Michael Pexenfelder, SJ, Apparatus Eruditionis tam Rerum quam Verborum per Omnes "
            "Artes et Scientias (Nuremberg: Michael & Johann Friedrich Endter, 1670). Digitized "
            "by CAMENA (Heidelberg University / University of Mannheim), XML archive by Neven "
            "Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. "
            "TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/pexen/",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Pexenfelder_apparatus_1.xml",
            "camena/thesaurus/Pexenfelder_apparatus_2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Topical 101-chapter Baroque encyclopedia of arts, sciences, natural history, geography, law, and emblems.",
        ],
    },
    "camena-zwinger-1724": {
        "title": "Compendium Medicinae Universae (Theodor Zwinger, 1724)",
        "author": "Theodor Zwinger",
        "edition": "Basel 1724 · CAMENA TEI (CC BY-SA 4.0)",
        "language": "la",
        "licence": "CC-BY-SA-4.0",
        "attribution": (
            "Theodor Zwinger, Compendium Medicinae Universae (Basel: E. & J. R. Thurnisius, 1724). "
            "Digitized by CAMENA (Heidelberg University / University of Mannheim), XML archive by "
            "Neven Jovanović, CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. "
            "TEI dictionary conversion by CrispFolio."
        ),
        "source": "https://mateo.uni-mannheim.de/camenaref/zwinger/",
        "parser": "div2_head",
        "files": [
            "camena/thesaurus/Zwinger_compendium_1-1.xml",
            "camena/thesaurus/Zwinger_compendium_1-2.xml",
            "camena/thesaurus/Zwinger_compendium_2-1.xml",
            "camena/thesaurus/Zwinger_compendium_2-2.xml",
        ],
        "notes": [
            "Tier B CC BY-SA 4.0: download-only, omitted from store builds.",
            "Early modern medical, chemical, pharmacological, and pathological reference encyclopedia with decoded polytonic Greek terminology.",
        ],
    },
}

# --- CAMENA TLG Greek Beta Code decoder ---
_BETA_LETTERS = {
    "a": "α", "b": "β", "g": "γ", "d": "δ", "e": "ε", "z": "ζ", "h": "η",
    "q": "θ", "i": "ι", "k": "κ", "l": "λ", "m": "μ", "n": "ν", "c": "ξ",
    "o": "ο", "p": "π", "r": "ρ", "s": "σ", "t": "τ", "u": "υ", "f": "φ",
    "x": "χ", "y": "ψ", "w": "ω", "v": "ϝ",
}
_BETA_DIACRITICS = {
    ")": "\u0313",  # smooth breathing
    "(": "\u0314",  # rough breathing
    "/": "\u0301",  # acute
    "\\": "\u0300", # grave
    "=": "\u0342",  # circumflex
    "+": "\u0308",  # diaeresis
    "|": "\u0345",  # iota subscript
}


def decode_camena_beta_code(text: str) -> str:
    """Convert CAMENA TLG-style Greek Beta Code (including s1/s2 sigma) to NFC Unicode."""
    out: list[str] = []
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        upper = False
        pre_diac = ""
        if ch == "*":
            upper = True
            i += 1
            while i < n and text[i] in _BETA_DIACRITICS:
                pre_diac += _BETA_DIACRITICS[text[i]]
                i += 1
            if i >= n:
                break
            ch = text[i]
        low = ch.lower()
        if low in _BETA_LETTERS:
            i += 1
            if low == "s" and i < n and text[i] in ("1", "2", "3"):
                sig_code = text[i]
                i += 1
                base = "Σ" if upper else ("ς" if sig_code == "2" else "σ")
            else:
                base = _BETA_LETTERS[low].upper() if upper else _BETA_LETTERS[low]
                if low == "s" and not upper:
                    # Final sigma if at end of word
                    if i >= n or not text[i].isalpha():
                        base = "ς"
            post_diac = ""
            while i < n and text[i] in _BETA_DIACRITICS:
                post_diac += _BETA_DIACRITICS[text[i]]
                i += 1
            # Put breathing/diaeresis before accent before iota subscript for clean NFC
            diac = pre_diac + post_diac
            order = {"\u0313": 0, "\u0314": 0, "\u0308": 1, "\u0301": 2, "\u0300": 2, "\u0342": 2, "\u0345": 3}
            diac = "".join(sorted(diac, key=lambda c: order.get(c, 9)))
            out.append(unicodedata.normalize("NFC", base + diac))
        else:
            out.append(ch)
            i += 1
    return unicodedata.normalize("NFC", "".join(out))


def collapse(text: str) -> str:
    return re.sub(r"\s+", " ", text or "").strip()


def elem_text(el: ET.Element) -> str:
    """Extract clean Unicode text from a CAMENA TEI P4 element, decoding Greek Beta Code."""
    parts: list[str] = []

    def walk(node: ET.Element, is_root: bool = False) -> None:
        tag = node.tag.split("}")[-1]
        if tag in ("pb", "milestone", "fw"):
            if not is_root and node.tail:
                parts.append(node.tail)
            return
        if tag == "gap":
            desc = (node.get("desc") or "").strip()
            if desc and desc not in ("blank space", "illustration", "frontispiz"):
                parts.append(f" [{desc}] ")
            if not is_root and node.tail:
                parts.append(node.tail)
            return
        if tag == "foreign" and (node.get("lang") or "").upper() in ("GR", "GRC", "GREEK"):
            raw_gr = "".join(node.itertext())
            parts.append(decode_camena_beta_code(raw_gr))
            if not is_root and node.tail:
                parts.append(node.tail)
            return
        if tag == "lb":
            parts.append(" ")
            if not is_root and node.tail:
                parts.append(node.tail)
            return
        if node.text:
            parts.append(node.text)
        for child in node:
            walk(child, False)
        if not is_root and node.tail:
            parts.append(node.tail)

    walk(el, True)
    return collapse("".join(parts))


def clean_headword(raw: str) -> tuple[str, str]:
    """Return (clean_headword, original_label). Strips trailing punctuation and [n] homograph markers."""
    label = collapse(raw).strip(" ,;.:")
    head = re.sub(r"\s*\[\d+\]\s*$", "", label).strip(" ,;.:")
    head = re.sub(r"\s+", " ", head)
    if re.fullmatch(r"\[[^\]]+\]", head):
        return "", ""
    return head, label


def leading_child(p: ET.Element, tag_names: set[str]) -> ET.Element | None:
    """Return first child element if it is at the start of <p> (ignoring whitespace/pb/milestone)."""
    if (p.text or "").strip():
        return None
    for child in p:
        t = child.tag.split("}")[-1]
        if t in ("pb", "milestone", "lb"):
            if (child.tail or "").strip():
                return None
            continue
        if t in tag_names:
            return child
        return None
    return None


def iter_body_paragraphs(root: ET.Element):
    """Yield (section_head, page_n, p_elem) across <body>."""
    body = root.find(".//body")
    if body is None:
        return
    section = ""
    page = ""

    def walk(node: ET.Element, cur_sec: str) -> None:
        nonlocal page
        tag = node.tag.split("}")[-1]
        if tag == "pb":
            page = node.get("n") or node.get("id") or page
            return
        if tag == "head":
            h = elem_text(node)
            if h:
                cur_sec = h[:120]
            return
        if tag == "p":
            for pb in node.findall(".//pb"):
                if pb.get("n") or pb.get("id"):
                    page = pb.get("n") or pb.get("id") or page
                    break
            yield (cur_sec, page, node)
            return
        sec_local = cur_sec
        for child in node:
            ctag = child.tag.split("}")[-1]
            if ctag == "head":
                h = elem_text(child)
                if h:
                    sec_local = h[:120]
            else:
                yield from walk(child, sec_local)

    yield from walk(body, section)


def parse_gesner(root: ET.Element, filename: str) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    xref_re = re.compile(r"^([A-Z][A-Z0-9\-\s,'\.]{1,45}?)(?:,\s*|\s+)(?:v\.|vid\.|vide)\s+", re.I)
    for sec, page, p in iter_body_paragraphs(root):
        full = elem_text(p)
        if not full:
            continue
        first = leading_child(p, {"emph"})
        if first is not None:
            raw_hw = elem_text(first)
            head, label = clean_headword(raw_hw)
            if head and len(head) <= 80:
                current = {
                    "headword": head,
                    "label": label,
                    "variants": [],
                    "parts": [full],
                    "note": f"Estienne–Gesner 1749 · {filename}" + (f" · p. {page}" if page else ""),
                }
                entries.append(current)
                continue
        # Handle un-marked uppercase cross-reference lines like "ABACTOR, ABIGO, v. ABIGO."
        m = xref_re.match(full)
        if m and m.group(1).isupper() and len(full) <= 180:
            head_tok = m.group(1).split(",")[0].strip(" .")
            if 2 <= len(head_tok) <= 45:
                current = {
                    "headword": head_tok,
                    "label": head_tok,
                    "variants": [],
                    "parts": [full],
                    "note": f"Estienne–Gesner 1749 · {filename}" + (f" · p. {page}" if page else ""),
                }
                entries.append(current)
                continue
        if current is not None:
            current["parts"].append(full)
    return entries


def parse_nolte(root: ET.Element, filename: str) -> list[dict]:
    part_map = {
        "Nolte_lexicon_1.xml": "Pars I (Orthographica)",
        "Nolte_lexicon_2.xml": "Pars II (Prosodica)",
        "Nolte_lexicon_3-1.xml": "Pars III (Etymologica, A–L)",
        "Nolte_lexicon_3-2.xml": "Pars III (Etymologica, M–Z)",
        "Nolte_lexicon_4-1.xml": "Pars IV (Syntactica)",
    }
    part_label = part_map.get(filename, filename)
    entries: list[dict] = []
    current: dict | None = None
    for sec, page, p in iter_body_paragraphs(root):
        full = elem_text(p)
        if not full:
            continue
        first = leading_child(p, {"emph"})
        if first is not None:
            head, label = clean_headword(elem_text(first))
            if head and len(head) <= 80:
                current = {
                    "headword": head,
                    "label": label,
                    "variants": [],
                    "parts": [full],
                    "note": f"Nolte 1744 · {part_label}" + (f" · p. {page}" if page else ""),
                }
                entries.append(current)
                continue
        if current is not None:
            current["parts"].append(full)
    return entries


def parse_term_direct(root: ET.Element, filename: str) -> list[dict]:
    entries: list[dict] = []
    for sec, page, p in iter_body_paragraphs(root):
        term_el = p.find(".//term")
        full = elem_text(p)
        if not full or term_el is None:
            continue
        head, label = clean_headword(elem_text(term_el))
        if not head or len(head) > 120:
            continue
        note = f"Junius 1606 · {sec}" if sec else f"Junius 1606 · {filename}"
        if page:
            note += f" · p. {page}"
        entries.append({
            "headword": head,
            "label": label,
            "variants": [],
            "parts": [full],
            "note": note,
        })
    return entries


def parse_term_grouped(root: ET.Element, filename: str) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    if "Dausque" in filename:
        work_tag = "Dausque 1677"
    elif "Koenig" in filename:
        work_tag = "König 1678"
    elif "Teissier" in filename:
        work_tag = "Teissier 1686"
    elif "Alegambe" in filename:
        work_tag = "Alegambe 1643"
    elif "Dupuy" in filename:
        work_tag = "Dupuy 1634"
    else:
        work_tag = "Hackspan 1664"
    for sec, page, p in iter_body_paragraphs(root):
        full = elem_text(p)
        if not full:
            continue
        first = leading_child(p, {"term"})
        if first is None:
            # Also check if <term> is the very first child inside <hi> or right after <pb>
            t_el = p.find("term")
            if t_el is not None and not (p.text or "").strip():
                first = t_el
        if first is not None:
            raw_hw = elem_text(first)
            # Split multi-headword labels like "ABAGIO, ABAGIVM" -> primary + variant
            pieces = [clean_headword(x)[0] for x in raw_hw.split(",") if clean_headword(x)[0]]
            if pieces and len(pieces[0]) <= 120:
                head = pieces[0]
                variants = [v for v in pieces[1:] if v and len(v) <= 80]
                current = {
                    "headword": head,
                    "label": clean_headword(raw_hw)[1],
                    "variants": variants,
                    "parts": [full],
                    "note": f"{work_tag} · {filename}" + (f" · p. {page}" if page else ""),
                }
                entries.append(current)
                continue
        if current is not None:
            current["parts"].append(full)
    return entries


def parse_kahl(root: ET.Element, filename: str) -> list[dict]:
    entries: list[dict] = []
    lead_caps_re = re.compile(r"^([A-Z][A-Z0-9\.\-\s]{1,50}?)(?:,|;|\.|\s+[a-z])")
    for sec, page, p in iter_body_paragraphs(root):
        full = elem_text(p)
        if not full or len(full) < 4:
            continue
        m = lead_caps_re.match(full)
        if m:
            cand = m.group(1).strip(" ,;.")
        else:
            # Fall back to first token before comma/space
            tok = re.split(r"[,;:\s]+", full, maxsplit=1)[0].strip(" .")
            cand = tok
        # Fix fused single-letter drop-caps like "ALitera" -> "A"
        if re.match(r"^[A-Z][A-Z][a-z]", full) and full[1:].lower().startswith("litera"):
            cand = full[0]
        head, label = clean_headword(cand)
        if not head or len(head) > 80:
            continue
        entries.append({
            "headword": head,
            "label": label,
            "variants": [],
            "parts": [full],
            "note": f"Kahl 1612 (A–T excerpt) · {filename}" + (f" · p. {page}" if page else ""),
        })
    return entries


def parse_hofmann_nomenclator(root: ET.Element, filename: str) -> list[dict]:
    entries: list[dict] = []
    for sec, page, p in iter_body_paragraphs(root):
        full = elem_text(p)
        if not full:
            continue
        first = leading_child(p, {"hi"})
        if first is not None:
            head, label = clean_headword(elem_text(first))
        else:
            head, label = clean_headword(full.split(",", 1)[0])
        if not head or len(head) > 100:
            continue
        entries.append({
            "headword": head,
            "label": label,
            "variants": [],
            "parts": [full],
            "note": f"Hofmann 1698 Nomenclator · {sec}" + (f" · p. {page}" if page else ""),
        })
    return entries


def parse_ducange_camena(root: ET.Element, filename: str) -> list[dict]:
    entries: list[dict] = []
    current: dict | None = None
    for sec, page, p in iter_body_paragraphs(root):
        full = elem_text(p)
        if not full:
            continue
        term_el = p.find("term")
        if term_el is not None:
            head, label = clean_headword(elem_text(term_el))
            if head and len(head) <= 100:
                variants = []
                for o in p.findall(".//orth"):
                    v, _ = clean_headword(elem_text(o))
                    if v and v.lower() != head.lower() and v not in variants and len(v) <= 80:
                        variants.append(v)
                status = "complete (#)" if "#" in full else ("opening excerpt only (+)" if "+" in full else "excerpt")
                current = {
                    "headword": head,
                    "label": label,
                    "variants": variants[:8],
                    "parts": [full],
                    "note": f"Du Cange 1710 (CAMENA) · {filename} · {status}" + (f" · p. {page}" if page else ""),
                }
                entries.append(current)
                continue
        if current is not None:
            current["parts"].append(full)
    return entries


def _div_body_parts(div: ET.Element) -> list[str]:
    parts: list[str] = []
    for child in div:
        tag = child.tag.split("}")[-1]
        if tag in ("head", "pb", "milestone"):
            continue
        txt = elem_text(child)
        if txt:
            parts.append(txt)
    return parts


def parse_div2_head(root: ET.Element, filename: str) -> list[dict]:
    """Parse <div2 type='section'> entries with <head> headwords."""
    entries: list[dict] = []
    body = root.find(".//body")
    if body is None:
        return entries
    if "Tixier" in filename:
        work_tag = "Tixier 1607"
    elif "Lycosthenes" in filename:
        work_tag = "Lycosthenes 1602"
    elif "Pena" in filename:
        work_tag = "Pena & L’Obel 1571"
    elif "Giovio" in filename:
        work_tag = "Giovio 1596"
    elif "Rossi" in filename:
        work_tag = "Rossi 1645"
    elif "Lonitzer" in filename:
        work_tag = "Lonitzer 1551"
    elif "Cartari" in filename:
        work_tag = "Cartari 1581"
    elif "Lauterbach" in filename:
        work_tag = "Lauterbach c. 1697"
    elif "Lotichius" in filename:
        work_tag = "Lotichius 1625–1628"
    elif "Beze" in filename:
        work_tag = "Bèze 1580"
    elif "Reusner" in filename:
        work_tag = "Reusner 1719"
    elif "Bartholin" in filename:
        work_tag = "Bartholin 1660"
    elif "Pexenfelder_apparatus" in filename:
        work_tag = "Pexenfelder 1670"
    elif "Zwinger" in filename:
        work_tag = "Zwinger 1724"
    else:
        work_tag = "Erasmus / Manuzio 1603"
    if "Zwinger" in filename:
        max_head_len = 240
    elif any(
        k in filename
        for k in ("Lauterbach", "Lotichius", "Beze", "Reusner", "Bartholin", "Pexenfelder_apparatus")
    ):
        max_head_len = 220
    else:
        max_head_len = 160
    skip_divs: set[ET.Element] = set()
    if "Lauterbach" in filename or "Lotichius" in filename:
        for d1 in body.findall("div1"):
            h1_el = d1.find("head")
            h1 = elem_text(h1_el).strip().upper() if h1_el is not None else ""
            if "Lauterbach" in filename and h1 == "INDEX.":
                skip_divs.update(d1.findall(".//div2"))
            elif "Lotichius" in filename and h1.startswith("EPISTOLAE"):
                skip_divs.update(d1.findall(".//div2"))
    page = ""
    for el in body.iter():
        tag = el.tag.split("}")[-1]
        if tag == "pb" and el.get("n"):
            page = el.get("n", "")
        elif tag == "div2":
            if el in skip_divs:
                continue
            head_el = el.find("head")
            if head_el is None:
                continue
            raw_head = elem_text(head_el)
            cleaned_raw = raw_head
            if "Rossi" in filename:
                cleaned_raw = re.sub(r"^[IVXLCDM]+\.\s+", "", cleaned_raw)
            elif "Lonitzer" in filename:
                cleaned_raw = re.sub(r"\.\s*Caput\s+[IVXLCDM0-9]+\.?$", "", cleaned_raw, flags=re.I)
            elif "Lauterbach" in filename:
                cleaned_raw = re.sub(r"^[IVXLCDM]+\.\s*\d+\.\s+", "", cleaned_raw)
            elif "Bartholin" in filename:
                up = cleaned_raw.strip().upper()
                if (
                    up.startswith("FIGURAE EXPLICATIO")
                    or up.startswith("FIG.")
                    or re.match(r"^CAP\.?\s*[IVXLCDM0-9]+\.?$", up)
                ):
                    continue
                cleaned_raw = re.sub(r"^CAP\.?\s*[IVXLCDM0-9]+\.\s+", "", cleaned_raw, flags=re.I)
            elif "Pexenfelder_apparatus" in filename:
                cleaned_raw = re.sub(r"^CAPUT\s+[IVXLCDM0-9]+\.\s+", "", cleaned_raw, flags=re.I)
            elif "Zwinger" in filename:
                cleaned_raw = re.sub(
                    r"^(?:CAPUT|SECT\.?)\s+[IVXLCDM0-9]+\.\s+", "", cleaned_raw, flags=re.I
                )
            head, label = clean_headword(cleaned_raw)
            if not head or len(head) > max_head_len:
                continue
            parts = _div_body_parts(el)
            if not parts:
                continue
            entries.append({
                "headword": head,
                "label": label,
                "variants": [],
                "parts": parts,
                "note": f"{work_tag} · {filename}" + (f" · p. {page}" if page else ""),
            })
    return entries


def parse_div3_head(root: ET.Element, filename: str) -> list[dict]:
    """Parse <div3> entries with <head> headwords under letter/topic <div2> sections."""
    entries: list[dict] = []
    body = root.find(".//body")
    if body is None:
        return entries
    work_tag = "Lycosthenes / Erasmus 1602" if "Lycosthenes" in filename else filename
    page = ""
    for div2 in body.findall(".//div2"):
        sec_el = div2.find("head")
        sec = elem_text(sec_el) if sec_el is not None else ""
        for el in div2.iter():
            tag = el.tag.split("}")[-1]
            if tag == "pb" and el.get("n"):
                page = el.get("n", "")
            elif tag == "div3":
                head_el = el.find("head")
                if head_el is None:
                    continue
                head, label = clean_headword(elem_text(head_el))
                if not head or len(head) > 160:
                    continue
                parts = _div_body_parts(el)
                if not parts:
                    continue
                note = f"{work_tag} · {sec}" if sec else f"{work_tag} · {filename}"
                if page:
                    note += f" · p. {page}"
                entries.append({
                    "headword": head,
                    "label": label,
                    "variants": [],
                    "parts": parts,
                    "note": note,
                })
    return entries


def parse_weinrich_div3(root: ET.Element, filename: str) -> list[dict]:
    """Parse Weinrich Aerarium Poeticum <div3 type='section'> with Latin + German <foreign lang='GE'>."""
    entries: list[dict] = []
    body = root.find(".//body")
    if body is None:
        return entries
    page = ""
    for div2 in body.findall(".//div2"):
        ch_el = div2.find("head")
        chapter = elem_text(ch_el) if ch_el is not None else ""
        for el in div2.iter():
            tag = el.tag.split("}")[-1]
            if tag == "pb" and el.get("n"):
                page = el.get("n", "")
            elif tag == "div3":
                head_el = el.find("head")
                if head_el is None:
                    continue
                full_head = elem_text(head_el)
                # Separate Latin headword from embedded <foreign lang="GE"> German glosses.
                ge_glosses: list[str] = []
                latin_buf: list[str] = []
                if head_el.text:
                    latin_buf.append(head_el.text)
                for ch in head_el:
                    ctag = ch.tag.split("}")[-1]
                    if ctag == "foreign" and (ch.get("lang") or "").upper() == "GE":
                        g = elem_text(ch)
                        if g:
                            ge_glosses.append(g)
                    else:
                        latin_buf.append(elem_text(ch))
                    if ch.tail:
                        latin_buf.append(ch.tail)
                latin_raw = re.sub(r"\s+", " ", "".join(latin_buf)).strip()
                head, label = clean_headword(latin_raw or full_head)
                if not head or len(head) > 140:
                    continue
                variants: list[str] = []
                for g in ge_glosses:
                    for piece in re.split(r"[,;]+", g):
                        v, _ = clean_headword(piece)
                        if v and v.lower() != head.lower() and v not in variants and len(v) <= 80:
                            variants.append(v)
                parts = _div_body_parts(el)
                if not parts:
                    continue
                if full_head and full_head != head:
                    parts = [full_head] + parts
                note = f"Weinrich 1677 · {chapter}" if chapter else f"Weinrich 1677 · {filename}"
                if page:
                    note += f" · p. {page}"
                entries.append({
                    "headword": head,
                    "label": label,
                    "variants": variants[:8],
                    "parts": parts,
                    "note": note,
                })
    return entries


def _parse_pexenfelder_section(
    root: ET.Element,
    filename: str,
    head_substr: str,
    sep_pattern: str,
    label_tag: str,
    max_head_len: int,
) -> list[dict]:
    """Parse one glossary <div1> from Pexenfelder's Apparatus Eruditionis indices."""
    entries: list[dict] = []
    body = root.find(".//body")
    if body is None:
        return entries
    sep_re = re.compile(sep_pattern)
    page = ""
    for d1 in body.findall("div1"):
        h1_el = d1.find("head")
        h1 = elem_text(h1_el) if h1_el is not None else ""
        if head_substr.lower() not in h1.lower():
            continue
        for d2 in d1.findall("div2"):
            sec_el = d2.find("head")
            sec = elem_text(sec_el) if sec_el is not None else ""
            for el in d2.iter():
                tag = el.tag.split("}")[-1]
                if tag == "pb" and el.get("n"):
                    page = el.get("n", "")
                elif tag == "p":
                    full = elem_text(el)
                    if not full:
                        continue
                    m = sep_re.search(full)
                    raw_hw = full[:m.start()] if m else full.split()[0]
                    head, label = clean_headword(raw_hw)
                    if not head or len(head) > max_head_len:
                        continue
                    note = f"Pexenfelder 1704 · {label_tag}"
                    if sec:
                        note += f" · {sec}"
                    if page:
                        note += f" · p. {page}"
                    entries.append({
                        "headword": head,
                        "label": label,
                        "variants": [],
                        "parts": [full],
                        "note": note,
                    })
    return entries


def parse_pexenfelder_juridica(root: ET.Element, filename: str) -> list[dict]:
    return _parse_pexenfelder_section(
        root, filename, "JURIDICA", r"[,;/]", "Juridica Vocabula", max_head_len=140
    )


def parse_pexenfelder_german(root: ET.Element, filename: str) -> list[dict]:
    return _parse_pexenfelder_section(
        root, filename, "Germanico-Latinus", r"[/,;]", "Index Germanico-Latinus", max_head_len=100
    )


def parse_junius_appendix(root: ET.Element, filename: str) -> list[dict]:
    """Parse Junius Nomenclator Greek-Latin Appendix (<text><front> with <div2> chapters)."""
    entries: list[dict] = []
    container = root.find(".//text")
    if container is None:
        return entries
    page = ""
    for d2 in container.findall(".//div2"):
        sec_el = d2.find("head")
        sec = elem_text(sec_el) if sec_el is not None else ""
        for el in d2.iter():
            tag = el.tag.split("}")[-1]
            if tag == "pb" and el.get("n"):
                page = el.get("n", "")
            elif tag == "p":
                term_el = el.find(".//term")
                full = elem_text(el)
                if not full or term_el is None:
                    continue
                head, label = clean_headword(elem_text(term_el))
                if not head or len(head) > 120:
                    continue
                variants: list[str] = []
                for gr in el.findall(".//foreign"):
                    if (gr.get("lang") or "").upper() == "GR":
                        gtxt = elem_text(gr)
                        for piece in re.split(r"[,;]+", gtxt):
                            v, _ = clean_headword(piece)
                            if v and v.lower() != head.lower() and v not in variants and len(v) <= 80:
                                variants.append(v)
                note = f"Junius 1606 Appendix · {sec}" if sec else f"Junius 1606 Appendix · {filename}"
                if page:
                    note += f" · p. {page}"
                entries.append({
                    "headword": head,
                    "label": label,
                    "variants": variants[:8],
                    "parts": [full],
                    "note": note,
                })
    return entries


def parse_kahl_appendix(root: ET.Element, filename: str) -> list[dict]:
    """Parse Kahl Lexicon Iuridicum Appendix (Formulae Antiquae + De Verbis Feudalibus)."""
    entries: list[dict] = []
    body = root.find(".//body")
    if body is None:
        return entries
    page = ""
    for d2 in body.findall(".//div2"):
        h2_el = d2.find("head")
        h2 = elem_text(h2_el).upper() if h2_el is not None else ""
        if "FORMULAE ANTIQUAE" in h2 or "DE VARIIS VERBORUM" in h2:
            sec_label = "Formulae Antiquae" if "FORMULAE ANTIQUAE" in h2 else "Formulae & Antiquitates"
            for el in d2.iter():
                tag = el.tag.split("}")[-1]
                if tag == "pb" and el.get("n"):
                    page = el.get("n", "")
                elif tag == "div3":
                    h3_el = el.find("head")
                    if h3_el is None:
                        continue
                    head, label = clean_headword(elem_text(h3_el))
                    if not head or len(head) > 180:
                        continue
                    parts = _div_body_parts(el)
                    if not parts:
                        continue
                    entries.append({
                        "headword": head,
                        "label": label,
                        "variants": [],
                        "parts": parts,
                        "note": f"Kahl 1612 · {sec_label}" + (f" · p. {page}" if page else ""),
                    })
        elif "VERBIS FEUDALIBUS" in h2:
            for d3 in d2.findall("div3"):
                letter_el = d3.find("head")
                letter = elem_text(letter_el) if letter_el is not None else ""
                for el in d3.iter():
                    tag = el.tag.split("}")[-1]
                    if tag == "pb" and el.get("n"):
                        page = el.get("n", "")
                    elif tag == "p":
                        full = elem_text(el)
                        if not full or len(full) < 4:
                            continue
                        m = re.match(r"^([^,;:.]{2,55}?)(?:,|;|:|\s+(?:etiam|quoque|est|dicitur|dictum|dicta|sive|vel|id|in|pro|qui|quae|quod)\b)", full, re.I)
                        raw_hw = m.group(1) if m else full.split()[0]
                        head, label = clean_headword(raw_hw)
                        if not head or len(head) > 80:
                            continue
                        note = "Kahl 1612 · De Verbis Feudalibus"
                        if letter:
                            note += f" · {letter}"
                        if page:
                            note += f" · p. {page}"
                        entries.append({
                            "headword": head,
                            "label": label,
                            "variants": [],
                            "parts": [full],
                            "note": note,
                        })
    return entries


def parse_jonston_leaves(root: ET.Element, filename: str) -> list[dict]:
    """Parse leaf species/taxon divs across Jonston's Historia Naturalis volumes."""
    entries: list[dict] = []
    body = root.find(".//body")
    if body is None:
        return entries
    vol_map = {
        "Jonston_historia_naturalis_1.xml": "De Piscibus et Cetis",
        "Jonston_historia_naturalis_2.xml": "De Exanguibus Aquaticis",
        "Jonston_historia_naturalis_3.xml": "De Avibus",
        "Jonston_historia_naturalis_4.xml": "De Quadrupedibus",
        "Jonston_historia_naturalis_5.xml": "De Insectis et Serpentibus",
    }
    vol_label = vol_map.get(filename, filename)
    prefix_re = re.compile(
        r"^(?:CAPUT|CAP\.?|TITULUS|TIT\.?|ARTICULUS|ART\.?|MEMBRUM|PUNCTUM|SECTIO|SECT\.?)"
        r"\s+(?:[IVXLCDM0-9]+|PRIMUM|SECUNDUM|TERTIUM|QUARTUM|QUINTUM|SEXTUM|SEPTIMUM|OCTAVUM|NONUM|DECIMUM)"
        r"\.?\s+",
        re.I,
    )
    page = ""
    for el in body.iter():
        tag = el.tag.split("}")[-1]
        if tag == "pb" and el.get("n"):
            page = el.get("n", "")
        elif tag in ("div2", "div3", "div4", "div5"):
            if any(ch.tag.split("}")[-1].startswith("div") for ch in el):
                continue
            head_el = el.find("head")
            if head_el is None:
                continue
            raw_head = elem_text(head_el)
            cleaned_raw = prefix_re.sub("", raw_head)
            head, label = clean_headword(cleaned_raw)
            if not head or len(head) > 180:
                continue
            parts = _div_body_parts(el)
            if not parts:
                continue
            entries.append({
                "headword": head,
                "label": label,
                "variants": [],
                "parts": parts,
                "note": f"Jonston 1650–1653 · {vol_label}" + (f" · p. {page}" if page else ""),
            })
    return entries


def parse_sj_privilegia(root: ET.Element, filename: str) -> list[dict]:
    """Parse A-Z canon-law articles from Compendium Privilegiorum Societatis Iesu."""
    entries: list[dict] = []
    current: dict | None = None
    for sec, page, p in iter_body_paragraphs(root):
        full = elem_text(p)
        if not full:
            continue
        emph_el = leading_child(p, {"emph"})
        if emph_el is not None:
            raw_hw = elem_text(emph_el)
            if raw_hw and not raw_hw.lstrip().startswith("§"):
                cleaned_raw = re.sub(r"\s*§\.?\s*\d+\.?$", "", raw_hw).strip()
                head, label = clean_headword(cleaned_raw)
                if head and len(head) <= 140:
                    current = {
                        "headword": head,
                        "label": label,
                        "variants": [],
                        "parts": [full],
                        "note": f"Compendium Privilegiorum SJ 1615 · {filename}" + (f" · p. {page}" if page else ""),
                    }
                    entries.append(current)
                    continue
        if current is not None:
            current["parts"].append(full)
    return entries


PARSERS = {
    "gesner": parse_gesner,
    "nolte": parse_nolte,
    "term_direct": parse_term_direct,
    "term_grouped": parse_term_grouped,
    "kahl": parse_kahl,
    "hofmann_nomenclator": parse_hofmann_nomenclator,
    "ducange_camena": parse_ducange_camena,
    "div2_head": parse_div2_head,
    "div3_head": parse_div3_head,
    "weinrich_div3": parse_weinrich_div3,
    "pexenfelder_juridica": parse_pexenfelder_juridica,
    "pexenfelder_german": parse_pexenfelder_german,
    "junius_appendix": parse_junius_appendix,
    "kahl_appendix": parse_kahl_appendix,
    "jonston_leaves": parse_jonston_leaves,
    "sj_privilegia": parse_sj_privilegia,
}


def load_expected_hashes() -> dict[str, tuple[int, str]]:
    data = json.loads(SNAPSHOT.read_text(encoding="utf-8"))
    return {w["mirror_path"]: (w["bytes"], w["sha256"]) for w in data["works"]}


def fetch_source(rel_path: str, cache_dir: Path, hf_rev: str, expected: dict[str, tuple[int, str]]) -> Path:
    dest = cache_dir / rel_path
    dest.parent.mkdir(parents=True, exist_ok=True)
    if not dest.exists():
        url = f"{HF_RAW_BASE}/{hf_rev}/{rel_path}"
        req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-camena-lexicons/1.0"})
        with urllib.request.urlopen(req, timeout=60) as resp:
            dest.write_bytes(resp.read())
    raw = dest.read_bytes()
    if rel_path in expected:
        exp_bytes, exp_sha = expected[rel_path]
        got_sha = hashlib.sha256(raw).hexdigest()
        if len(raw) != exp_bytes or got_sha != exp_sha:
            raise SystemExit(
                f"SHA-256 mismatch for {rel_path}: got {len(raw)} bytes / {got_sha}, "
                f"expected {exp_bytes} / {exp_sha}"
            )
    return dest


def write_tei_dictionary(dict_id: str, spec: dict, entries: list[dict], out_path: Path) -> tuple[int, str]:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    lang = spec["language"]
    lines: list[str] = [
        '<?xml version="1.0" encoding="UTF-8"?>\n',
        '<TEI xmlns="http://www.tei-c.org/ns/1.0">\n',
        "<teiHeader><fileDesc><titleStmt>",
        f"<title>{escape(spec['title'])}</title>",
        f"<author>{escape(spec['author'])}</author>",
        "</titleStmt><publicationStmt><availability><licence>",
        f"{escape(spec['licence'])}",
        "</licence></availability></publicationStmt><sourceDesc><p>",
        escape(spec["attribution"]),
        "</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n",
    ]
    for idx, e in enumerate(entries, 1):
        eid = f"{dict_id}-{idx}"
        label = e.get("label") or e["headword"]
        body_text = "\n".join(e["parts"])
        form_xml = f'<form><orth xml:lang="{lang}">{escape(e["headword"])}</orth>'
        for var in e.get("variants", []):
            form_xml += f'<orth type="variant" xml:lang="{lang}">{escape(var)}</orth>'
        form_xml += "</form>"
        lines.append(
            f'<entry xml:id="{escape(eid)}" n="{escape(label)}">'
            f"{form_xml}"
            f"<sense><def>{escape(body_text)}</def></sense>"
            f"<note>{escape(e['note'])}</note>"
            f"</entry>\n"
        )
    lines.append("</body></text></TEI>\n")
    payload = "".join(lines).encode("utf-8")
    out_path.write_bytes(payload)
    return len(payload), hashlib.sha256(payload).hexdigest()


def build_dictionary(dict_id: str, cache_dir: Path, out_dir: Path, hf_rev: str, expected: dict[str, tuple[int, str]]) -> dict:
    spec = DICTIONARIES[dict_id]
    parser = PARSERS[spec["parser"]]
    all_entries: list[dict] = []
    source_files = []
    for rel in spec["files"]:
        path = fetch_source(rel, cache_dir, hf_rev, expected)
        root = ET.fromstring(path.read_bytes())
        parsed = parser(root, Path(rel).name)
        all_entries.extend(parsed)
        raw = path.read_bytes()
        source_files.append({
            "path": rel,
            "bytes": len(raw),
            "sha256": hashlib.sha256(raw).hexdigest(),
            "entries": len(parsed),
        })
    if not all_entries:
        raise SystemExit(f"No entries extracted for {dict_id}")
    xml_path = out_dir / dict_id / f"{dict_id}.xml"
    xml_bytes, xml_sha = write_tei_dictionary(dict_id, spec, all_entries, xml_path)
    meta = {
        "id": dict_id,
        "title": spec["title"],
        "author": spec["author"],
        "edition": spec["edition"],
        "language": spec["language"],
        "tier": "B",
        "licence": spec["licence"],
        "attribution": spec["attribution"],
        "source": spec["source"],
        "notes": spec["notes"],
        "entries": len(all_entries),
        "tei_file": f"{dict_id}.xml",
        "tei_bytes": xml_bytes,
        "tei_sha256": xml_sha,
        "source_files": source_files,
        "samples": [
            {"headword": e["headword"], "preview": e["parts"][0][:140]}
            for e in all_entries[:5]
        ],
    }
    meta_path = out_dir / dict_id / "metadata.json"
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return meta


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--cache", type=Path, default=ROOT / "build" / "camena-cache")
    ap.add_argument("--output", type=Path, default=ROOT / "build" / "camena-lexicons")
    ap.add_argument("--hf-rev", default=DEFAULT_HF_REV)
    ap.add_argument("--only", nargs="*", help="Subset of dictionary IDs to build")
    args = ap.parse_args()

    expected = load_expected_hashes()
    targets = args.only or list(DICTIONARIES.keys())
    summary = []
    for dict_id in targets:
        if dict_id not in DICTIONARIES:
            raise SystemExit(f"Unknown CAMENA dictionary id: {dict_id}")
        meta = build_dictionary(dict_id, args.cache, args.output, args.hf_rev, expected)
        summary.append(meta)
        print(
            f"{dict_id:32s} | {meta['entries']:6,d} entries | "
            f"{meta['tei_bytes']/1e6:5.2f} MB TEI | sha256={meta['tei_sha256'][:12]}"
        )
    args.output.mkdir(parents=True, exist_ok=True)
    (args.output / "summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
