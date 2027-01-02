#!/usr/bin/env python3
"""Deterministic Early Modern Philosophy Wave 2 (TCP, CC0) + Creeds & Conciliar Sources builder.

Acquires:
  1. 98 additional landmark 17th- and 18th-century philosophy, natural philosophy,
     political theory, and theology works from EEBO/ECCO/Evans-TCP (explicitly CC0 1.0
     verified in every upstream TEI XML header) for `early-modern-tcp` (Tier A).
  2. 4 foundational creedal and conciliar sources for `creeds-and-councils` (Tier A):
     - Heinrich Denzinger & Clemens Bannwart, *Enchiridion Symbolorum, Definitionum et
       Declarationum de Rebus Fidei et Morum* (11th ed., Freiburg: Herder, 1911; Internet
       Archive scan `enchiridionsymbo00denz`, 100% Public Domain worldwide: Denzinger
       d. 1883, Bannwart d. 1934, US pre-1931 & EU/UK life+70 expired 2005).
     - Council of Trent *Roman Catechism* (*The Catechism for the Curats*, London, 1687,
       EEBO-TCP `A31329`, CC0 1.0).
     - Paolo Sarpi, *The Historie of the Councel of Trent* (London, 1629, tr. Nathaniel
       Brent, EEBO-TCP `A11516`, CC0 1.0).
     - George Carleton et al., *The Collegiat Suffrage of the Divines of Great Britaine*
       (Synod of Dort, London, 1629, EEBO-TCP `A20668`, CC0 1.0).
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
import time
import unicodedata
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
    make_tei,
    sha256_bytes,
)
from reformed_library_wave2 import _tcp_corpus_meta, verify_tcp_cc0

REGISTRY = ROOT / 'early_modern_tcp_wave2_release.json'
PIN = ROOT / 'early_modern_tcp_revision.json'

DENZINGER_1911_URL = 'https://archive.org/download/enchiridionsymbo00denz/enchiridionsymbo00denz_djvu.txt'
DENZINGER_1911_PAGE = 'https://archive.org/details/enchiridionsymbo00denz'

# (collection, tcp_id, lang, group, author_id, author_name, work_id, title, year, edition)
WAVE2_TCP_WORKS = [
    # --- Structured TEI first-edition upgrades over PG plain text (7) ---
    ('early-modern-tcp', 'A43998', 'en', '17th-Century Political & Moral Philosophy', 'thomas-hobbes', 'Thomas Hobbes', 'leviathan-1651', 'Leviathan, or, The Matter, Forme, and Power of a Common-Wealth Ecclesiasticall and Civill (1651 First Edition)', '1651', 'London, 1651'),
    ('early-modern-tcp', 'K111361.000', 'en', 'British Empiricism & Enlightenment', 'adam-smith', 'Adam Smith', 'theory-of-moral-sentiments-1759', 'The Theory of Moral Sentiments (1759 First Edition)', '1759', 'London, 1759'),
    ('early-modern-tcp', 'K077848.001', 'en', 'British Empiricism & Enlightenment', 'adam-smith', 'Adam Smith', 'wealth-of-nations-1776-vol-1', 'An Inquiry Into the Nature and Causes of the Wealth of Nations, Volume 1 (1776 First Edition)', '1776', 'London, 1776'),
    ('early-modern-tcp', 'K077848.002', 'en', 'British Empiricism & Enlightenment', 'adam-smith', 'Adam Smith', 'wealth-of-nations-1776-vol-2', 'An Inquiry Into the Nature and Causes of the Wealth of Nations, Volume 2 (1776 First Edition)', '1776', 'London, 1776'),
    ('early-modern-tcp', 'K046614.000', 'en', 'Early Modern Women Philosophers', 'mary-wollstonecraft', 'Mary Wollstonecraft', 'vindication-rights-of-woman-1792', 'A Vindication of the Rights of Woman (1792 First Edition)', '1792', 'London, 1792'),
    ('early-modern-tcp', 'K023278.000', 'en', 'British Empiricism & Enlightenment', 'thomas-paine', 'Thomas Paine', 'rights-of-man-part-1', 'Rights of Man: Being an Answer to Mr. Burke’s Attack on the French Revolution (Part 1)', '1791', 'London, 1791'),
    ('early-modern-tcp', 'K023287.000', 'en', 'British Empiricism & Enlightenment', 'thomas-paine', 'Thomas Paine', 'rights-of-man-part-2', 'Rights of Man, Part the Second: Combining Principle and Practice', '1792', 'London, 1792'),

    # --- Natural Philosophy & Scientific Revolution (21) ---
    ('early-modern-tcp', 'A44323', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-hooke', 'Robert Hooke', 'micrographia', 'Micrographia: or, Some Physiological Descriptions of Minute Bodies Made by Magnifying Glasses', '1665', 'London, 1665'),
    ('early-modern-tcp', 'A44315', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-hooke', 'Robert Hooke', 'attempt-to-prove-motion-of-the-earth', 'An Attempt to Prove the Motion of the Earth from Observations', '1674', 'London, 1674'),
    ('early-modern-tcp', 'A86079', 'en', 'Natural Philosophy & Scientific Revolution', 'william-harvey', 'William Harvey', 'anatomical-exercises-motion-of-heart', 'The Anatomical Exercises Concerning the Motion of the Heart and Blood (De Motu Cordis)', '1653', 'London, 1653'),
    ('early-modern-tcp', 'A43030', 'en', 'Natural Philosophy & Scientific Revolution', 'william-harvey', 'William Harvey', 'anatomical-exercitations-generation', 'Anatomical Exercitations Concerning the Generation of Living Creatures', '1653', 'London, 1653'),
    ('early-modern-tcp', 'A29024', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'the-sceptical-chymist', 'The Sceptical Chymist: or, Chymico-Physical Doubts and Paradoxes', '1661', 'London, 1661'),
    ('early-modern-tcp', 'A29003', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'spring-of-the-air', 'New Experiments Physico-Mechanicall, Touching the Spring of the Air', '1660', 'Oxford, 1660'),
    ('early-modern-tcp', 'A29031', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'usefulness-of-experimental-philosophy', 'Some Considerations Touching the Usefulness of Experimental Natural Philosophy', '1663', 'Oxford, 1663'),
    ('early-modern-tcp', 'A28975', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'experiments-touching-colours', 'Experiments and Considerations Touching Colours', '1664', 'London, 1664'),
    ('early-modern-tcp', 'A28966', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'excellency-of-theology', 'The Excellency of Theology Compar’d with Natural Philosophy', '1674', 'London, 1674'),
    ('early-modern-tcp', 'A58185', 'en', 'Natural Philosophy & Scientific Revolution', 'john-ray', 'John Ray', 'wisdom-of-god-in-creation', 'The Wisdom of God Manifested in the Works of the Creation', '1691', 'London, 1691'),
    ('early-modern-tcp', 'A58184', 'en', 'Natural Philosophy & Scientific Revolution', 'john-ray', 'John Ray', 'three-physico-theological-discourses', 'Three Physico-Theological Discourses (Chaos, Deluge, and Dissolution of the World)', '1693', 'London, 1693'),
    ('early-modern-tcp', 'A66045', 'en', 'Natural Philosophy & Scientific Revolution', 'john-wilkins', 'John Wilkins', 'real-character-philosophical-language', 'An Essay Towards a Real Character, and a Philosophical Language', '1668', 'London, 1668'),
    ('early-modern-tcp', 'A66053', 'en', 'Natural Philosophy & Scientific Revolution', 'john-wilkins', 'John Wilkins', 'principles-and-duties-of-natural-religion', 'Of the Principles and Duties of Natural Religion', '1675', 'London, 1675'),
    ('early-modern-tcp', 'A15363', 'en', 'Natural Philosophy & Scientific Revolution', 'john-wilkins', 'John Wilkins', 'discovery-of-a-world-in-the-moone', 'The Discovery of a World in the Moone', '1638', 'London, 1638'),
    ('early-modern-tcp', 'A61158', 'en', 'Natural Philosophy & Scientific Revolution', 'thomas-sprat', 'Thomas Sprat', 'history-of-the-royal-society', 'The History of the Royal-Society of London, for the Improving of Natural Knowledge', '1667', 'London, 1667'),
    ('early-modern-tcp', 'A42100', 'en', 'Natural Philosophy & Scientific Revolution', 'nehemiah-grew', 'Nehemiah Grew', 'anatomy-of-plants', 'The Anatomy of Plants, with an Idea of a Philosophical History of Plants', '1682', 'London, 1682'),
    ('early-modern-tcp', 'A35987', 'en', 'Natural Philosophy & Scientific Revolution', 'kenelm-digby', 'Kenelm Digby', 'two-treatises-nature-of-bodies-and-soule', 'Two Treatises: In the One of Which the Nature of Bodies, in the Other the Nature of Mans Soule Is Looked Into', '1644', 'Paris, 1644'),
    ('early-modern-tcp', 'A32712', 'en', 'Natural Philosophy & Scientific Revolution', 'walter-charleton', 'Walter Charleton', 'physiologia-epicuro-gassendo-charltoniana', 'Physiologia Epicuro-Gassendo-Charltoniana: A Fabrick of Science Natural Upon the Hypothesis of Atoms', '1654', 'London, 1654'),
    ('early-modern-tcp', 'A69728', 'en', 'Natural Philosophy & Scientific Revolution', 'walter-charleton', 'Walter Charleton', 'darknes-of-atheism-dispelled', 'The Darknes of Atheism Dispelled by the Light of Nature', '1652', 'London, 1652'),
    ('early-modern-tcp', 'A32696', 'en', 'Natural Philosophy & Scientific Revolution', 'walter-charleton', 'Walter Charleton', 'immortality-of-the-human-soul', 'The Immortality of the Human Soul, Demonstrated by the Light of Nature', '1657', 'London, 1657'),
    ('early-modern-tcp', 'A29861', 'en', 'Natural Philosophy & Scientific Revolution', 'thomas-browne', 'Thomas Browne', 'pseudodoxia-epidemica', 'Pseudodoxia Epidemica: or, Enquiries Into Very Many Received Tenents and Commonly Presumed Truths', '1646', 'London, 1646'),

    # --- Bacon, Locke-Stillingfleet-Burnet Debate & Epistemology (17) ---
    ('early-modern-tcp', 'A72146', 'en', 'British Empiricism & Enlightenment', 'francis-bacon', 'Francis Bacon', 'de-augmentis-nine-books', 'Of the Advancement and Proficience of Learning, or The Partitions of Sciences (Nine Books)', '1640', 'Oxford, 1640, tr. Gilbert Wats'),
    ('early-modern-tcp', 'A01454', 'en', 'British Empiricism & Enlightenment', 'francis-bacon', 'Francis Bacon', 'historie-of-life-and-death', 'Historie Naturall and Experimentall, of Life and Death', '1638', 'London, 1638'),
    ('early-modern-tcp', 'A28366', 'en', 'British Empiricism & Enlightenment', 'francis-bacon', 'Francis Bacon', 'preparatory-to-history-natural', 'A Preparatory to the History Natural and Experimental (Parasceve)', '1670', 'London, 1670'),
    ('early-modern-tcp', 'A48900', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'third-letter-for-toleration', 'A Third Letter for Toleration', '1692', 'London, 1692'),
    ('early-modern-tcp', 'A48890', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'reply-to-bishop-of-worcester-second-letter', 'Mr. Locke’s Reply to the Bishop of Worcester’s Answer to His Second Letter', '1699', 'London, 1699'),
    ('early-modern-tcp', 'A48904', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'vindication-reasonableness-of-christianity', 'A Vindication of the Reasonableness of Christianity', '1695', 'London, 1695'),
    ('early-modern-tcp', 'A48892', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'second-vindication-reasonableness', 'A Second Vindication of the Reasonableness of Christianity', '1697', 'London, 1697'),
    ('early-modern-tcp', 'A48895', 'en', 'British Empiricism & Enlightenment', 'john-locke', 'John Locke', 'considerations-lowering-of-interest', 'Some Considerations of the Consequences of the Lowering of Interest and Raising the Value of Money', '1692', 'London, 1692'),
    ('early-modern-tcp', 'A61580', 'en', 'British Empiricism & Enlightenment', 'edward-stillingfleet', 'Edward Stillingfleet', 'origines-sacrae', 'Origines Sacrae: or, A Rational Account of the Grounds of Christian Faith', '1662', 'London, 1662'),
    ('early-modern-tcp', 'A61548', 'en', 'British Empiricism & Enlightenment', 'edward-stillingfleet', 'Edward Stillingfleet', 'vindication-doctrine-of-trinity', 'A Discourse in Vindication of the Doctrine of the Trinity (with Answer to Locke)', '1697', 'London, 1697'),
    ('early-modern-tcp', 'A61522', 'en', 'British Empiricism & Enlightenment', 'edward-stillingfleet', 'Edward Stillingfleet', 'answer-to-lockes-letter', 'The Bishop of Worcester’s Answer to Mr. Locke’s Letter', '1697', 'London, 1697'),
    ('early-modern-tcp', 'A61523', 'en', 'British Empiricism & Enlightenment', 'edward-stillingfleet', 'Edward Stillingfleet', 'answer-to-lockes-second-letter', 'The Bishop of Worcester’s Answer to Mr. Locke’s Second Letter', '1698', 'London, 1698'),
    ('early-modern-tcp', 'A30490', 'en', 'Natural Philosophy & Scientific Revolution', 'thomas-burnet', 'Thomas Burnet', 'sacred-theory-of-the-earth', 'The Theory of the Earth (Four Books)', '1697', 'London, 1697'),
    ('early-modern-tcp', 'A30483', 'en', 'British Empiricism & Enlightenment', 'thomas-burnet', 'Thomas Burnet', 'remarks-upon-lockes-essay', 'Remarks Upon an Essay Concerning Humane Understanding', '1697', 'London, 1697'),
    ('early-modern-tcp', 'A30485', 'en', 'British Empiricism & Enlightenment', 'thomas-burnet', 'Thomas Burnet', 'second-remarks-upon-lockes-essay', 'Second Remarks Upon an Essay Concerning Humane Understanding', '1697', 'London, 1697'),
    ('early-modern-tcp', 'A30491', 'en', 'British Empiricism & Enlightenment', 'thomas-burnet', 'Thomas Burnet', 'third-remarks-upon-lockes-essay', 'Third Remarks Upon an Essay Concerning Humane Understanding', '1699', 'London, 1699'),
    ('early-modern-tcp', 'A38506', 'en', '17th-Century Political & Moral Philosophy', 'walter-charleton', 'Walter Charleton', 'epicurus-morals', 'Epicurus’s Morals, Collected Partly Out of His Owne Greek Text in Diogenes Laertius', '1656', 'London, 1656'),

    # --- Cambridge Platonists, Scepticism & Early Modern Rationalism (16) ---
    ('early-modern-tcp', 'A27428', 'en', 'Natural Philosophy & Scientific Revolution', 'richard-bentley', 'Richard Bentley', 'folly-and-unreasonableness-of-atheism', 'The Folly and Unreasonableness of Atheism (First Boyle Lectures, 1692)', '1699', 'London, 1699'),
    ('early-modern-tcp', 'A27425', 'en', '17th-Century Political & Moral Philosophy', 'richard-bentley', 'Richard Bentley', 'dissertation-epistles-of-phalaris', 'A Dissertation Upon the Epistles of Phalaris, Themistocles, Socrates, Euripides, and Aesop', '1697', 'London, 1697'),
    ('early-modern-tcp', 'A42833', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'joseph-glanvill', 'Joseph Glanvill', 'vanity-of-dogmatizing', 'The Vanity of Dogmatizing: or, Confidence in Opinions', '1661', 'London, 1661'),
    ('early-modern-tcp', 'A70185', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'joseph-glanvill', 'Joseph Glanvill', 'scepsis-scientifica', 'Scepsis Scientifica: or, Confest Ignorance, the Way to Science', '1665', 'London, 1665'),
    ('early-modern-tcp', 'A42822', 'en', 'Natural Philosophy & Scientific Revolution', 'joseph-glanvill', 'Joseph Glanvill', 'plus-ultra', 'Plus Ultra: or, The Progress and Advancement of Knowledge Since the Days of Aristotle', '1668', 'London, 1668'),
    ('early-modern-tcp', 'A42824', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'joseph-glanvill', 'Joseph Glanvill', 'saducismus-triumphatus', 'Saducismus Triumphatus: or, Full and Plain Evidence Concerning Witches and Apparitions', '1681', 'London, 1681'),
    ('early-modern-tcp', 'A51300', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'henry-more', 'Henry More', 'enthusiasmus-triumphatus', 'Enthusiasmus Triumphatus: or, A Discourse of the Nature, Causes, Kinds, and Cure of Enthusiasme', '1656', 'London, 1656'),
    ('early-modern-tcp', 'A89280', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'henry-more', 'Henry More', 'conjectura-cabbalistica', 'Conjectura Cabbalistica: Interpreting the Minde of Moses in the First Three Chapters of Genesis', '1653', 'London, 1653'),
    ('early-modern-tcp', 'A51302', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'henry-more', 'Henry More', 'grand-mystery-of-godliness', 'An Explanation of the Grand Mystery of Godliness', '1660', 'London, 1660'),
    ('early-modern-tcp', 'A52431', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'john-norris', 'John Norris', 'reason-and-religion', 'Reason and Religion: or, The Grounds and Measures of Devotion', '1689', 'London, 1689'),
    ('early-modern-tcp', 'A52437', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'john-norris', 'John Norris', 'theory-and-regulation-of-love', 'The Theory and Regulation of Love (with Letters Between Henry More and John Norris)', '1688', 'Oxford, 1688'),
    ('early-modern-tcp', 'A52415', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'john-norris', 'John Norris', 'christian-blessedness', 'Christian Blessedness: or, Discourses Upon the Beatitudes', '1690', 'London, 1690'),
    ('early-modern-tcp', 'A53058', 'en', 'Early Modern Women Philosophers', 'margaret-cavendish', 'Margaret Cavendish', 'philosophical-letters', 'Philosophical Letters: or, Modest Reflections Upon Some Opinions in Natural Philosophy (Hobbes, Descartes, More, Van Helmont)', '1664', 'London, 1664'),
    ('early-modern-tcp', 'A43366', 'la', 'Cambridge Platonists & Early Modern Rationalism', 'edward-herbert-of-cherbury', 'Edward Herbert of Cherbury', 'de-causis-errorum', 'De Causis Errorum (Pars Prima, cum Religione Laici)', '1645', 'London, 1645'),
    ('early-modern-tcp', 'A35748', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'rene-descartes', 'René Descartes', 'compendium-of-musick', 'Renatus Des-Cartes Excellent Compendium of Musick (with Animadversions by William Brouncker)', '1653', 'London, 1653'),
    ('early-modern-tcp', 'A51650', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'nicolas-malebranche', 'Nicolas Malebranche', 'christian-conferences', 'Christian Conferences Demonstrating the Truth of the Christian Religion and Morality', '1695', 'London, 1695'),

    # --- 17th-Century Latitudinarian, Anglican, Casuistic & Humanist Classics (21) ---
    ('early-modern-tcp', 'A18610', 'en', '17th-Century Theology & Religious Liberty', 'william-chillingworth', 'William Chillingworth', 'religion-of-protestants', 'The Religion of Protestants a Safe Way to Salvation', '1638', 'Oxford, 1638'),
    ('early-modern-tcp', 'A44419', 'en', '17th-Century Theology & Religious Liberty', 'john-hales', 'John Hales', 'golden-remains', 'Golden Remains of the Ever Memorable Mr. John Hales of Eton College', '1673', 'London, 1673'),
    ('early-modern-tcp', 'A64109', 'en', '17th-Century Theology & Religious Liberty', 'jeremy-taylor', 'Jeremy Taylor', 'holy-living', 'The Rule and Exercises of Holy Living', '1650', 'London, 1650'),
    ('early-modern-tcp', 'A64099', 'en', '17th-Century Theology & Religious Liberty', 'jeremy-taylor', 'Jeremy Taylor', 'holy-dying', 'The Rule and Exercises of Holy Dying', '1651', 'London, 1651'),
    ('early-modern-tcp', 'A64135', 'en', '17th-Century Theology & Religious Liberty', 'jeremy-taylor', 'Jeremy Taylor', 'liberty-of-prophesying', 'Treatises of the Liberty of Prophesying, Prayer Ex Tempore, and Episcopacie', '1648', 'London, 1648'),
    ('early-modern-tcp', 'A63844', 'en', '17th-Century Theology & Religious Liberty', 'jeremy-taylor', 'Jeremy Taylor', 'ductor-dubitantium', 'Ductor Dubitantium: or, The Rule of Conscience in All Her Generall Measures', '1660', 'London, 1660'),
    ('early-modern-tcp', 'A63950', 'en', '17th-Century Theology & Religious Liberty', 'jeremy-taylor', 'Jeremy Taylor', 'the-golden-grove', 'The Golden Grove: or, A Manuall of Daily Prayers and Letanies', '1655', 'London, 1655'),
    ('early-modern-tcp', 'A31089', 'en', '17th-Century Theology & Religious Liberty', 'isaac-barrow', 'Isaac Barrow', 'treatise-of-the-popes-supremacy', 'A Treatise of the Pope’s Supremacy (with A Discourse Concerning the Unity of the Church)', '1683', 'London, 1683'),
    ('early-modern-tcp', 'A62581', 'en', '17th-Century Theology & Religious Liberty', 'john-tillotson', 'John Tillotson', 'the-rule-of-faith', 'The Rule of Faith (with Stillingfleet’s Reply to John Sergeant)', '1676', 'London, 1676'),
    ('early-modern-tcp', 'A62648', 'en', '17th-Century Theology & Religious Liberty', 'john-tillotson', 'John Tillotson', 'wisdom-of-being-religious', 'The Wisdom of Being Religious', '1664', 'London, 1664'),
    ('early-modern-tcp', 'A61779', 'en', '17th-Century Theology & Religious Liberty', 'robert-sanderson', 'Robert Sanderson', 'de-juramento-obligation-of-oaths', 'De Juramento: Seven Lectures Concerning the Obligation of Promissory Oathes', '1655', 'London, 1655'),
    ('early-modern-tcp', 'A61980', 'en', '17th-Century Theology & Religious Liberty', 'robert-sanderson', 'Robert Sanderson', 'nine-cases-of-conscience', 'Nine Cases of Conscience Occasionally Determined', '1678', 'London, 1678'),
    ('early-modern-tcp', 'A59095', 'en', '17th-Century Political & Moral Philosophy', 'john-selden', 'John Selden', 'table-talk', 'Table-Talk: Being Discourses of John Selden, Esq.', '1696', 'London, 1696'),
    ('early-modern-tcp', 'A59088', 'en', '17th-Century Political & Moral Philosophy', 'john-selden', 'John Selden', 'mare-clausum-dominion-of-the-sea', 'Of the Dominion, or Ownership of the Sea (Mare Clausum)', '1652', 'London, 1652, tr. Marchamont Nedham'),
    ('early-modern-tcp', 'A68720', 'en', '17th-Century Theology & Religious Liberty', 'john-selden', 'John Selden', 'historie-of-tithes', 'The Historie of Tithes', '1618', 'London, 1618'),
    ('early-modern-tcp', 'A00363', 'en', '17th-Century Theology & Religious Liberty', 'desiderius-erasmus', 'Desiderius Erasmus', 'enchiridion-militis-christiani', 'Enchiridion Militis Christiani: The Manuell of the Christen Knyght', '1533', 'London, 1533'),
    ('early-modern-tcp', 'A38571', 'en', '17th-Century Political & Moral Philosophy', 'desiderius-erasmus', 'Desiderius Erasmus', 'twenty-two-select-colloquies', 'Twenty-Two Select Colloquies Out of Erasmus Roterodamus', '1689', 'London, 1689, tr. Roger L’Estrange'),
    ('early-modern-tcp', 'A42238', 'en', '17th-Century Theology & Religious Liberty', 'hugo-grotius', 'Hugo Grotius', 'truth-of-christian-religion', 'The Truth of Christian Religion in Six Books (De Veritate Religionis Christianae)', '1680', 'London, 1680, tr. Simon Patrick'),
    ('early-modern-tcp', 'A42221', 'en', '17th-Century Theology & Religious Liberty', 'hugo-grotius', 'Hugo Grotius', 'satisfaction-of-christ', 'A Defence of the Catholick Faith Concerning the Satisfaction of Christ', '1692', 'London, 1692, tr. W. H.'),
    ('early-modern-tcp', 'A56257', 'en', '17th-Century Political & Moral Philosophy', 'samuel-pufendorf', 'Samuel von Pufendorf', 'nature-and-qualification-of-religion', 'Of the Nature and Qualification of Religion in Reference to Civil Society', '1698', 'London, 1698, tr. Jodocus Crull'),
    ('early-modern-tcp', 'A61588', 'en', '17th-Century Theology & Religious Liberty', 'edward-stillingfleet', 'Edward Stillingfleet', 'rational-account-protestant-religion', 'A Rational Account of the Grounds of Protestant Religion', '1665', 'London, 1665'),

    # --- John Milton, Deism, Scottish & American Enlightenment (24) ---
    ('early-modern-tcp', 'A50883', 'en', '17th-Century Political & Moral Philosophy', 'john-milton', 'John Milton', 'areopagitica', 'Areopagitica: A Speech of Mr. John Milton for the Liberty of Unlicenc’d Printing', '1644', 'London, 1644'),
    ('early-modern-tcp', 'A70591', 'en', '17th-Century Political & Moral Philosophy', 'john-milton', 'John Milton', 'doctrine-and-discipline-of-divorce', 'The Doctrine and Discipline of Divorce', '1643', 'London, 1643'),
    ('early-modern-tcp', 'A89146', 'en', '17th-Century Political & Moral Philosophy', 'john-milton', 'John Milton', 'of-education', 'Of Education: To Master Samuel Hartlib', '1644', 'London, 1644'),
    ('early-modern-tcp', 'A50955', 'en', '17th-Century Political & Moral Philosophy', 'john-milton', 'John Milton', 'tenure-of-kings-and-magistrates', 'The Tenure of Kings and Magistrates', '1649', 'London, 1649'),
    ('early-modern-tcp', 'A50959', 'en', '17th-Century Theology & Religious Liberty', 'john-milton', 'John Milton', 'treatise-of-civil-power', 'A Treatise of Civil Power in Ecclesiastical Causes', '1659', 'London, 1659'),
    ('early-modern-tcp', 'A50919', 'en', '17th-Century Theology & Religious Liberty', 'john-milton', 'John Milton', 'paradise-lost-1667', 'Paradise Lost: A Poem Written in Ten Books (1667 First Edition)', '1667', 'London, 1667'),
    ('early-modern-tcp', 'A50931', 'en', '17th-Century Theology & Religious Liberty', 'john-milton', 'John Milton', 'paradise-regaind-samson-agonistes', 'Paradise Regain’d (in Four Books), to Which Is Added Samson Agonistes', '1671', 'London, 1671'),
    ('early-modern-tcp', 'A62675', 'en', 'British Empiricism & Enlightenment', 'matthew-tindal', 'Matthew Tindal', 'power-of-the-magistrate-in-religion', 'An Essay Concerning the Power of the Magistrate and the Rights of Mankind in Matters of Religion', '1697', 'London, 1697'),
    ('early-modern-tcp', 'A62670', 'en', 'British Empiricism & Enlightenment', 'matthew-tindal', 'Matthew Tindal', 'obedience-to-supreme-powers', 'An Essay Concerning Obedience to the Supreme Powers', '1694', 'London, 1694'),
    ('early-modern-tcp', 'A28430', 'en', 'British Empiricism & Enlightenment', 'charles-blount', 'Charles Blount', 'anima-mundi', 'Anima Mundi: or, An Historical Narration of the Opinions of the Ancients Concerning Man’s Soul After This Life', '1679', 'London, 1679'),
    ('early-modern-tcp', 'A28442', 'en', 'British Empiricism & Enlightenment', 'charles-blount', 'Charles Blount', 'miracles-no-violations', 'Miracles, No Violations of the Laws of Nature', '1683', 'London, 1683'),
    ('early-modern-tcp', 'A28444', 'en', 'British Empiricism & Enlightenment', 'charles-blount', 'Charles Blount', 'oracles-of-reason', 'The Oracles of Reason', '1693', 'London, 1693'),
    ('early-modern-tcp', 'K009363.000', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'abstract-treatise-of-human-nature', 'An Abstract of a Book Lately Published, Entituled A Treatise of Human Nature', '1740', 'London, 1740'),
    ('early-modern-tcp', 'K022120.000', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'political-discourses', 'Political Discourses', '1752', 'Edinburgh, 1752'),
    ('early-modern-tcp', 'K001770.000', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'essays-on-suicide-and-immortality', 'Essays on Suicide, and the Immortality of the Soul', '1783', 'London, 1783'),
    ('early-modern-tcp', 'K022270.000', 'en', 'British Empiricism & Enlightenment', 'edmund-burke', 'Edmund Burke', 'vindication-of-natural-society', 'A Vindication of Natural Society', '1756', 'London, 1756'),
    ('early-modern-tcp', 'K046245.000', 'en', 'British Empiricism & Enlightenment', 'edmund-burke', 'Edmund Burke', 'thoughts-on-present-discontents', 'Thoughts on the Cause of the Present Discontents', '1770', 'London, 1770'),
    ('early-modern-tcp', 'K112156.000', 'en', 'British Empiricism & Enlightenment', 'edmund-burke', 'Edmund Burke', 'speech-on-conciliation-with-colonies', 'Speech on Moving His Resolutions for Conciliation with the Colonies', '1775', 'London, 1775'),
    ('early-modern-tcp', 'K035616.001', 'en', 'British Empiricism & Enlightenment', 'henry-home-lord-kames', 'Henry Home, Lord Kames', 'elements-of-criticism-vol-1', 'Elements of Criticism, Volume 1', '1762', 'Edinburgh, 1762'),
    ('early-modern-tcp', 'K035616.002', 'en', 'British Empiricism & Enlightenment', 'henry-home-lord-kames', 'Henry Home, Lord Kames', 'elements-of-criticism-vol-2', 'Elements of Criticism, Volume 2', '1762', 'Edinburgh, 1762'),
    ('early-modern-tcp', 'K035616.003', 'en', 'British Empiricism & Enlightenment', 'henry-home-lord-kames', 'Henry Home, Lord Kames', 'elements-of-criticism-vol-3', 'Elements of Criticism, Volume 3', '1762', 'Edinburgh, 1762'),
    ('early-modern-tcp', 'N05418', 'en', 'British Empiricism & Enlightenment', 'samuel-johnson-connecticut', 'Samuel Johnson (of Connecticut)', 'elementa-philosophica-noetica-ethica', 'Elementa Philosophica: Noetica and Ethica (Printed by Benjamin Franklin)', '1752', 'Philadelphia, 1752'),
    ('early-modern-tcp', 'N04655', 'en', 'British Empiricism & Enlightenment', 'samuel-johnson-connecticut', 'Samuel Johnson (of Connecticut)', 'ethices-elementa', 'Ethices Elementa: or, The First Principles of Moral Philosophy', '1746', 'Boston, 1746'),
    ('early-modern-tcp', 'N04235', 'en', 'British Empiricism & Enlightenment', 'samuel-johnson-connecticut', 'Samuel Johnson (of Connecticut)', 'introduction-to-study-of-philosophy', 'An Introduction to the Study of Philosophy', '1743', 'New London, 1743'),
    ('early-modern-tcp', 'N11902', 'en', 'British Empiricism & Enlightenment', 'richard-price', 'Richard Price', 'observations-nature-of-civil-liberty', 'Observations on the Nature of Civil Liberty, the Principles of Government, and the War with America', '1776', 'Philadelphia, 1776'),
    ('early-modern-tcp', 'N17608', 'en', 'British Empiricism & Enlightenment', 'richard-price', 'Richard Price', 'discourse-love-of-our-country', 'A Discourse on the Love of Our Country (4 November 1789)', '1790', 'Boston, 1790'),
    ('early-modern-tcp', 'N14781', 'en', 'British Empiricism & Enlightenment', 'joseph-priestley', 'Joseph Priestley', 'appeal-to-professors-of-christianity', 'An Appeal to the Serious and Candid Professors of Christianity', '1784', 'Philadelphia, 1784'),
    ('early-modern-tcp', 'K041046.000', 'en', 'Natural Philosophy & Scientific Revolution', 'joseph-priestley', 'Joseph Priestley', 'observations-on-respiration', 'Observations on Respiration, and the Use of the Blood', '1776', 'London, 1776'),
    ('early-modern-tcp', 'K015773.000', 'en', 'British Empiricism & Enlightenment', 'thomas-paine', 'Thomas Paine', 'the-age-of-reason', 'The Age of Reason: Being an Investigation of True and Fabulous Theology', '1794', 'Paris/London, 1794'),
    ('early-modern-tcp', 'N16444', 'en', 'British Empiricism & Enlightenment', 'hamilton-madison-jay', 'Alexander Hamilton, James Madison & John Jay', 'the-federalist-1788', 'The Federalist: A Collection of Essays Written in Favour of the New Constitution', '1788', 'New York, 1788'),
    ('early-modern-tcp', 'N22746', 'en', 'British Empiricism & Enlightenment', 'jeremy-bentham', 'Jeremy Bentham', 'defence-of-usury', 'Defence of Usury: Shewing the Impolicy of the Present Legal Restraints on Pecuniary Bargains', '1796', 'Philadelphia, 1796'),
    ('early-modern-tcp', 'K023079.000', 'en', 'British Empiricism & Enlightenment', 'alexander-pope', 'Alexander Pope', 'an-essay-on-man', 'An Essay on Man: Being the First Book of Ethic Epistles', '1734', 'London, 1734'),
    ('early-modern-tcp', 'K023052.000', 'en', 'British Empiricism & Enlightenment', 'alexander-pope', 'Alexander Pope', 'an-essay-on-criticism', 'An Essay on Criticism', '1712', 'London, 1712'),

    # --- Creeds, Catechisms & Conciliar Sources (TCP CC0 companions to Denzinger 1911) (3) ---
    ('creeds-and-councils', 'A31329', 'en', 'Council of Trent & Roman Catechism', 'council-of-trent', 'Council of Trent', 'roman-catechism-1687', 'The Catechism for the Curats, Compos’d by the Decree of the Council of Trent (Roman Catechism)', '1687', 'London, 1687'),
    ('creeds-and-councils', 'A11516', 'en', 'Council of Trent & Roman Catechism', 'paolo-sarpi', 'Paolo Sarpi', 'historie-of-the-councel-of-trent', 'The Historie of the Councel of Trent (Eight Books)', '1629', 'London, 1629, tr. Nathaniel Brent'),
    ('creeds-and-councils', 'A20668', 'en', 'Reformation Confessions & Synods', 'synod-of-dort-british-divines', 'George Carleton, John Davenant, Samuel Ward, Thomas Goad & Walter Balcanquahall', 'collegiat-suffrage-synod-of-dort', 'The Collegiat Suffrage of the Divines of Great Britaine, Concerning the Five Articles Controverted in the Low Countries (Synod of Dort)', '1629', 'London, 1629'),
]


# ---------------------------------------------------------------------------
# Denzinger & Bannwart (1911, 11th ed., Freiburg: Herder) — 100% PD worldwide
# ---------------------------------------------------------------------------

_DENZ_POPE_RE = re.compile(
    r'^(?:S\.\s+)?[A-ZÆŒ][A-ZÆŒa-z\s\(\)IVXLCDM\.\-]{2,48}\s+\d{2,4}(?:\s*[—–\-]\s*\d{2,4})?(?:\s*\(\d+\))?\.?$'
)
_DENZ_SYM_RE = re.compile(
    r'^(?:SYMBOLUM\s+APOSTOLICUM|SYMBOLA\s+[A-Z]|DOCUMENTA\b|APPENDIX\.?$|CONCILIUM\s+[A-Z]|Coi?nc\.\s+[A-Z]|PIUS\s+X\s+ab\s+a\.\s+1903)'
)
_DENZ_RUNNING_HDR_RE = re.compile(
    r'^(?:\d{1,4}\s+[A-ZÆŒ\.\s,—\-]{4,}|[A-ZÆŒ\.\s,—\-]{4,}\s+\d{1,4}|\d{1,4}|—\s*\d+\s*—)$'
)


def _clean_denz_heading(h: str) -> str:
    s = re.sub(r'\s+', ' ', h).strip()
    s = re.sub(r'^Coiic\.', 'Conc.', s)
    s = re.sub(r'\blULIUS\b', 'IULIUS', s)
    s = re.sub(r'\bYATICANUM\b', 'VATICANUM', s)
    s = re.sub(r'\bSILYESTER\b', 'SILVESTER', s)
    s = re.sub(r'\bDIOXYSIUS\b', 'DIONYSIUS', s)
    s = re.sub(r'\bPIUS\s+y\b', 'PIUS V', s)
    s = re.sub(r'\bPIUS\s+YI\b', 'PIUS VI', s)
    s = re.sub(r'\bPIUS\s+yil\b', 'PIUS VII', s)
    s = re.sub(r'\bPIUS\s+YIII\b', 'PIUS VIII', s)
    s = re.sub(r'\bCLEMENS\s+YI\b', 'CLEMENS VI', s)
    s = re.sub(r'\bCLEMENS\s+YIII\b', 'CLEMENS VIII', s)
    s = re.sub(r'\bALEXANDER\s+YII\b', 'ALEXANDER VII', s)
    s = re.sub(r'\bALEXANDER\s+TIII\b', 'ALEXANDER VIII', s)
    s = re.sub(r'\bPAULUS\s+Y\b', 'PAULUS V', s)
    s = re.sub(r'\bINNOCENTIUS\s+YIII\b', 'INNOCENTIUS VIII', s)
    return s


def convert_denzinger_1911(raw_bytes: bytes) -> tuple[bytes, dict]:
    """Deterministically convert the 1911 Denzinger-Bannwart IA DjVu OCR text to TEI P5."""
    text = unicodedata.normalize('NFC', raw_bytes.decode('utf-8', errors='replace'))
    # Verify edition identity fail-closed.
    front = text[:80000].upper()
    if 'DENZINGER' not in front or 'BANNWART' not in front or '1911' not in front:
        raise ValueError('Denzinger 1911 edition verification failed in IA text front matter')

    lines = text.splitlines()
    start_idx = next(
        (i for i, ln in enumerate(lines) if 'SYMBOLUM' in ln.upper() and 'APOSTOLICUM' in ln.upper() and i > 1500),
        None,
    )
    end_idx = next(
        (i for i, ln in enumerate(lines) if ln.strip().upper().startswith('INDEX') and 'SYSTEMATICUS' in ln.upper() and i > 30000),
        None,
    )
    if start_idx is None or end_idx is None or end_idx <= start_idx:
        raise ValueError(f'Could not locate Denzinger 1911 body markers: start={start_idx}, end={end_idx}')

    sections: list[tuple[str, str, list[str]]] = []
    cur_head = 'SYMBOLUM APOSTOLICUM'
    cur_paras: list[str] = []
    buf: list[str] = []

    def flush_para():
        if not buf:
            return
        joined = ''
        for piece in buf:
            p = piece.strip()
            if not p:
                continue
            if joined.endswith('-') and len(joined) >= 2 and joined[-2].isalpha() and p[0].islower():
                joined = joined[:-1] + p
            elif joined:
                joined = joined + ' ' + p
            else:
                joined = p
        buf.clear()
        joined = re.sub(r'[ \t]+', ' ', joined).strip()
        if joined and not re.fullmatch(r'[\d\W]+', joined):
            cur_paras.append(joined)

    def flush_section():
        flush_para()
        if cur_paras:
            # Split very large sections (>120 paragraphs, e.g. Trent) into readable chunks.
            if len(cur_paras) > 120:
                for off in range(0, len(cur_paras), 80):
                    h = cur_head if off == 0 else f'{cur_head} (cont.)'
                    sections.append((str(len(sections) + 1), h, cur_paras[off:off + 80]))
            else:
                sections.append((str(len(sections) + 1), cur_head, list(cur_paras)))
            cur_paras.clear()

    for idx in range(start_idx + 1, end_idx):
        raw_ln = lines[idx]
        s = re.sub(r'[ \t]+', ' ', raw_ln.strip())
        if not s:
            flush_para()
            continue
        if _DENZ_RUNNING_HDR_RE.match(s):
            continue
        is_heading = (
            len(s) <= 95
            and not re.search(r'(?:^\d+\s|\s\d+$)', s)
            and (
                _DENZ_SYM_RE.match(s) is not None
                or (_DENZ_POPE_RE.match(s) is not None and sum(c.isupper() for c in s) >= 4)
            )
        )
        if is_heading:
            flush_section()
            cur_head = _clean_denz_heading(s)
            continue
        buf.append(s)

    flush_section()
    if len(sections) < 50:
        raise ValueError(f'Too few sections extracted from Denzinger 1911: {len(sections)}')

    tei = make_tei(
        title='Enchiridion Symbolorum, Definitionum et Declarationum de Rebus Fidei et Morum (11th Edition, 1911)',
        author='Heinrich Denzinger',
        editor='Clemens Bannwart, S.J.',
        licence_id='LicenseRef-Public-Domain',
        licence_uri='https://creativecommons.org/publicdomain/mark/1.0/',
        source_bibl=(
            'Heinrich Denzinger & Clemens Bannwart, S.J., Enchiridion Symbolorum, Definitionum et '
            'Declarationum de Rebus Fidei et Morum, editio undecima (Freiburg im Breisgau: Herder, 1911). '
            f'Internet Archive scan: {DENZINGER_1911_PAGE}'
        ),
        encoding_note=(
            'Converted deterministically from the Internet Archive DjVu OCR text of the 1911 '
            'Denzinger-Bannwart 11th edition (main body from Symbolum Apostolicum through Appendix, '
            'omitting front-matter indices and Index Systematicus). Unproofread 1911 OCR: Latin text '
            'is largely readable while embedded Greek passages and footnote markers contain OCR noise. '
            'Denzinger (1819-1883) and Bannwart (1873-1934) are both public domain worldwide '
            '(US pre-1931 and EU/UK life+70 expired 2005); excludes post-1963 Schoenmetzer (DS) copyright.'
        ),
        sections=sections,
        xml_lang='lat',
    )
    paras_count = sum(len(s[2]) for s in sections)
    words_count = sum(len(p.split()) for s in sections for p in s[2])
    return tei, dict(sections=len(sections), paragraphs=paras_count, words=words_count)


def build_all(cache: Path | None, output: Path, pinned: dict | None = None) -> tuple[list[dict], list[dict]]:
    pinned_by_slug = {w['slug']: w for w in pinned['works']} if pinned else None
    manifest_rows: list[dict] = []
    catalog_rows: list[dict] = []

    def _fetch_tcp(entry: tuple) -> tuple[str, bytes]:
        tcp = entry[1]
        url = TCP_RAW.format(tcp=tcp)
        cpath = (cache / 'tcp_early_modern_w2' / f'{tcp}.xml') if cache else None
        return tcp, fetch_url(url, cpath)

    raw_by_tcp: dict[str, bytes] = {}
    with ThreadPoolExecutor(max_workers=8) as ex:
        for tcp, data in ex.map(_fetch_tcp, WAVE2_TCP_WORKS):
            raw_by_tcp[tcp] = data

    for collection, tcp, lang, group, aid, author, wid, title, year, edition in WAVE2_TCP_WORKS:
        url = TCP_RAW.format(tcp=tcp)
        raw = raw_by_tcp[tcp]
        verify_tcp_cc0(tcp, raw)
        src_sha = sha256_bytes(raw)
        tei, stats = convert_eebo_xml(tcp, title, author, edition, raw, lang=lang)
        tei_sha = sha256_bytes(tei)
        source_kind, sid_prefix, publisher, slug_prefix = _tcp_corpus_meta(tcp)
        tcp_clean = re.sub(r'[^a-z0-9]+', '-', tcp.lower()).strip('-')
        slug = f'em2-{slug_prefix}-{aid}-{wid}'
        corpus_label = source_kind.upper()
        row = dict(
            collection=collection,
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
        print(f"  [{collection:19s}/{source_kind:8s}/{lang}] {tcp:11s} {row['slug']:54s} {stats['sections']:4d} sec | {stats['words']:7d} w", flush=True)

    # Denzinger & Bannwart (1911)
    denz_cache = (cache / 'denzinger' / 'enchiridionsymbo00denz_djvu.txt') if cache else None
    denz_raw = fetch_url(DENZINGER_1911_URL, denz_cache)
    denz_src_sha = sha256_bytes(denz_raw)
    denz_tei, denz_stats = convert_denzinger_1911(denz_raw)
    denz_tei_sha = sha256_bytes(denz_tei)
    denz_row = dict(
        collection='creeds-and-councils',
        slug='denzinger-bannwart-enchiridion-symbolorum-1911',
        language='la',
        group='Papal & Conciliar Magisterium',
        source_kind='ia-ocr',
        author_id='heinrich-denzinger',
        author='Heinrich Denzinger & Clemens Bannwart',
        work_id='enchiridion-symbolorum-1911',
        source_id='ia-enchiridionsymbo00denz-1911',
        title='Enchiridion Symbolorum, Definitionum et Declarationum de Rebus Fidei et Morum (11th Edition, 1911)',
        edition='Freiburg im Breisgau: Herder, 1911 (ed. Clemens Bannwart, S.J.); Internet Archive DjVu OCR',
        year='1911',
        publisher='Herder (1911) / Internet Archive',
        licence='LicenseRef-Public-Domain',
        tier='A',
        credit='Heinrich Denzinger (1819–1883) & Clemens Bannwart (1873–1934), 11th ed. (Freiburg: Herder, 1911); Internet Archive public-domain scan',
        source_url=DENZINGER_1911_URL,
        source_page=DENZINGER_1911_PAGE,
        source_sha256=denz_src_sha,
        source_bytes=len(denz_raw),
        tei_sha256=denz_tei_sha,
        tei_bytes=len(denz_tei),
        quality='ia-1911-ocr',
        notes=(
            'Unproofread Internet Archive DjVu OCR of the 1911 Denzinger-Bannwart 11th edition '
            '(Symbolum Apostolicum through Appendix; excludes copyrighted post-1963 DS revisions). '
            'Latin text is readable; embedded Greek and footnote markers retain OCR noise.'
        ),
        rights_basis=(
            'Public domain worldwide: Heinrich Denzinger (d. 1883) and Clemens Bannwart (d. 1934); '
            '11th ed. published Freiburg: Herder, 1911 (US pre-1931 PD and EU/UK life+70 expired 2005).'
        ),
        commercial_training_candidate=True,
        **denz_stats,
    )
    if pinned_by_slug is not None:
        exp = pinned_by_slug[denz_row['slug']]
        if exp['source_sha256'] != denz_src_sha or exp['tei_sha256'] != denz_tei_sha or exp['tei_bytes'] != len(denz_tei):
            raise ValueError(f"Checksum mismatch for {denz_row['slug']}")
    denz_rec = catalog_record(denz_row)
    denz_dest = output / denz_rec['variants']['path']
    denz_dest.parent.mkdir(parents=True, exist_ok=True)
    denz_dest.write_bytes(denz_tei)
    manifest_rows.append(denz_row)
    catalog_rows.append(denz_rec)
    print(f"  [creeds-and-councils/ia-ocr  /la] {'DENZ-1911':11s} {denz_row['slug']:54s} {denz_stats['sections']:4d} sec | {denz_stats['words']:7d} w", flush=True)

    return manifest_rows, catalog_rows


def publish(output: Path, catalog_rows: list[dict], audit_bytes: bytes) -> str:
    """Publish verified Wave 2 Early Modern TCP + Creeds/Denzinger 1911 payloads to HF."""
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
        payloads[f'audit/early-modern-tcp-wave2-{sha256_bytes(audit_bytes)}.json'] = audit_bytes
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
                    commit_message=(
                        f'Early Modern Philosophy TCP Wave 2 + Creeds & Denzinger 1911 '
                        f'({len(catalog_rows)} Tier A works)'
                    ),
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
            'audit_prefix': 'early-modern-tcp-wave2',
            'checked': '2026-12-30',
            'summary': {
                'total_works': len(rows),
                'early_modern_tcp_works': sum(1 for r in rows if r['collection'] == 'early-modern-tcp'),
                'creeds_and_councils_works': sum(1 for r in rows if r['collection'] == 'creeds-and-councils'),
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
        print('Wrote Wave 2 registry:', args.registry, doc['summary'])
        return 0

    audit_bytes = args.registry.read_bytes()
    pinned = json.loads(audit_bytes)
    rows, catalog_rows = build_all(args.cache, args.output, pinned=pinned)
    print(f"Verified {len(rows)} Wave 2 TEI witnesses ({sum(r['tei_bytes'] for r in rows):,} bytes, {sum(r['words'] for r in rows):,} words)")
    if args.publish:
        publish(args.output, catalog_rows, audit_bytes)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
