#!/usr/bin/env python3
"""Deterministic Early Modern Philosophy & Theology Wave 3 (TCP, CC0) + Creeds & Confessions builder.

Acquires 76 landmark works from EEBO/ECCO/Evans-TCP (verifying explicit CC0 1.0
dedication in every upstream TEI XML header before conversion):
  - 68 works for `early-modern-tcp` (Tier A, CC0-1.0): medieval/scholastic Latin & English
    (Bradwardine *De Causa Dei*, Ockham *Disputatio* Latin & English, Julian of Norwich 1670,
    Walter Hilton *Scale of Perfection* 1494, Richard Rolle, Nicholas Love *Speculum Vite Cristi*,
    Thomas More *Dialogue of Comfort*), scientific Latin (Galileo *Systema Cosmicum* & *Sidereus
    Nuncius*, Hobbes *Problemata Physica* & *Vita*, Selden *Fleta*), Reformation & 17th-century
    divines (Hooker complete 8 books, Tyndale/Frith/Barnes *Whole Workes*, Ridley & Latimer,
    Lancelot Andrewes *XCVI Sermons* & *Devotions*, John Donne *LXXX Sermons*, *Fifty Sermons*,
    *Devotions*, *Biathanatos*, *Pseudo-Martyr*, *Poems*, George Herbert *The Temple* & *Country
    Parson*, Thomas Traherne *Christian Ethicks*, Joseph Hall *Contemplations* 1–4, Johann
    Gerhard *Meditations*, Spenser *Faerie Queene*, Hooke *Of Spring*, Boyle, Cudworth, More,
    Milton), and 18th-century Enlightenment (Gibbon *Decline and Fall* Vols. 1–6 + *Vindication*,
    Hume *History of England* Vols. 1–4, Berkeley *The Analyst*, *Querist*, *Passive Obedience*,
    Boswell *Life of Johnson* Vols. 1–2, Samuel Johnson *The Rambler* Vols. 1–6 & *Rasselas*,
    Addison, William Robertson, John Wesley, William Law).
  - 8 foundational Reformation & Anglican confessional standards for `creeds-and-councils`
    (Tier A, CC0-1.0): *Harmony of the Confessions* (1586), Melanchthon *Augsburg Confession &
    Apology* (1536), Zwingli *Fidei Ratio* (1548), 1549 *Book of Common Prayer*, 1571 *Thirty-Nine
    Articles*, First & Second *Books of Homilies* (1547/1571), and 1640 *Constitutions and Canons*.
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

REGISTRY = ROOT / 'early_modern_tcp_wave3_release.json'
PIN = ROOT / 'early_modern_tcp_revision.json'

# (collection, tcp_id, lang, group, author_id, author_name, work_id, title, year, edition)
WAVE3_TCP_WORKS = [
    # --- Creeds, Catechisms & Conciliar Sources (+8 -> 12 works total) ---
    ('creeds-and-councils', 'A18640', 'en', 'Reformation Confessions & Synods', 'salnar-simon-goulart', 'Salnar & Simon Goulart (eds.)', 'harmony-of-the-confessions-1586', 'An Harmony of the Confessions of the Faith of the Christian and Reformed Churches (Augsburg, Helvetic, Basle, Bohemian, French, Belgic, Scottish, English, Saxon, Württemberg)', '1586', 'Cambridge, 1586'),
    ('creeds-and-councils', 'A22612', 'en', 'Reformation Confessions & Synods', 'philipp-melanchthon', 'Philipp Melanchthon', 'augsburg-confession-and-apology-1536', 'The Confessyon of the Fayth of the Germaynes (Augsburg Confession and Apology)', '1536', 'London, 1536, tr. Richard Taverner'),
    ('creeds-and-councils', 'A15877', 'en', 'Reformation Confessions & Synods', 'huldrych-zwingli', 'Huldrych Zwingli', 'fidei-ratio-rekenynge-of-the-fayth-1548', 'The Rekenynge and Declaracion of the Fayth and Belefe of Huldrike Zwyngly (Fidei Ratio)', '1548', 'Zurich/London, 1548'),
    ('creeds-and-councils', 'A72693', 'en', 'Anglican Formularies & Liturgy', 'church-of-england', 'Church of England', 'book-of-common-prayer-1549', 'The Booke of the Common Prayer and Administracion of the Sacramentes (1549 First Prayer Book of Edward VI)', '1549', 'London, 1549'),
    ('creeds-and-councils', 'A72013', 'en', 'Anglican Formularies & Liturgy', 'church-of-england', 'Church of England', 'thirty-nine-articles-1571', 'Articles, Whereupon It Was Agreed by the Archbishoppes and Bishoppes (The Thirty-Nine Articles)', '1571', 'London, 1571'),
    ('creeds-and-councils', 'A03519', 'en', 'Anglican Formularies & Liturgy', 'thomas-cranmer', 'Thomas Cranmer et al.', 'first-book-of-homilies-1547', 'Certayne Sermons, or Homelies Appoynted by the Kynges Maiestie (First Book of Homilies)', '1547', 'London, 1547'),
    ('creeds-and-councils', 'A03549', 'en', 'Anglican Formularies & Liturgy', 'john-jewel', 'John Jewel et al.', 'second-tome-of-homilies-1571', 'The Second Tome of Homilees (Second Book of Homilies)', '1571', 'London, 1571'),
    ('creeds-and-councils', 'A00089', 'en', 'Anglican Formularies & Liturgy', 'church-of-england', 'Church of England', 'constitutions-and-canons-ecclesiasticall-1640', 'Constitutions and Canons Ecclesiasticall', '1640', 'London, 1640'),

    # --- Medieval Scholastic, Mystical & Latin Scientific Classics (13) ---
    ('early-modern-tcp', 'A16626', 'la', 'Medieval & Scholastic Sources', 'thomas-bradwardine', 'Thomas Bradwardine', 'de-causa-dei-contra-pelagium', 'De Causa Dei, contra Pelagium, et de Virtute Causarum (ed. Henry Savile)', '1618', 'London, 1618'),
    ('early-modern-tcp', 'A02379', 'la', 'Medieval & Scholastic Sources', 'william-of-ockham', 'William of Ockham', 'disputatio-inter-clericum-et-militem-la', 'Disputatio inter Clericum et Militem super Potestate Prelatis Ecclesiae atque Principibus Terrarum Commissa', '1531', 'London, 1531'),
    ('early-modern-tcp', 'A02381', 'en', 'Medieval & Scholastic Sources', 'william-of-ockham', 'William of Ockham', 'dialogue-betwene-a-knyght-and-a-clerke', 'A Dialogue Betwene a Knyght and a Clerke Concernynge the Power Spiritual and Temporal', '1533', 'London, 1533, tr. John Trevisa'),
    ('early-modern-tcp', 'B20816', 'en', 'Medieval & Scholastic Sources', 'julian-of-norwich', 'Julian of Norwich', 'xvi-revelations-of-divine-love-1670', 'XVI Revelations of Divine Love (1670 First Printed Edition, ed. Serenus Cressy)', '1670', 'London, 1670'),
    ('early-modern-tcp', 'A03935', 'en', 'Medieval & Scholastic Sources', 'walter-hilton', 'Walter Hilton', 'scala-perfectionis-1494', 'Scala Perfectionis (The Scale of Perfection, 1494 Wynkyn de Worde Edition)', '1494', 'Westminster, 1494'),
    ('early-modern-tcp', 'A10990', 'en', 'Medieval & Scholastic Sources', 'richard-rolle', 'Richard Rolle of Hampole', 'contemplations-of-dread-and-love-of-god', 'Contemplacyons of the Drede and Loue of God', '1506', 'London, 1506'),
    ('early-modern-tcp', 'A16347', 'en', 'Medieval & Scholastic Sources', 'nicholas-love', 'Nicholas Love (after Pseudo-Bonaventure)', 'speculum-vite-cristi-1494', 'Speculum Vite Cristi (The Mirror of the Blessed Life of Jesus Christ)', '1494', 'Westminster, 1494'),
    ('early-modern-tcp', 'A07696', 'en', '17th-Century Theology & Religious Liberty', 'thomas-more', 'Thomas More', 'dialogue-of-comfort-against-tribulation', 'A Dialoge of Comfort Against Tribulacion (1553 First Edition)', '1553', 'London, 1553'),
    ('early-modern-tcp', 'A41890', 'la', 'Natural Philosophy & Scientific Revolution', 'galileo-galilei', 'Galileo Galilei', 'systema-cosmicum-1663', 'Systema Cosmicum (Dialogue Concerning the Two Chief World Systems, Latin)', '1663', 'London, 1663, tr. Matthias Bernegger'),
    ('early-modern-tcp', 'A41880', 'la', 'Natural Philosophy & Scientific Revolution', 'galileo-galilei', 'Galileo Galilei & Johannes Kepler', 'sidereus-nuncius-with-kepler-dioptrice', 'Sidereus Nuncius (with Johannes Kepler’s Dioptrice)', '1653', 'London, 1653'),
    ('early-modern-tcp', 'A44008', 'la', 'Natural Philosophy & Scientific Revolution', 'thomas-hobbes', 'Thomas Hobbes', 'problemata-physica', 'Problemata Physica (with Two Propositions on Geometry)', '1662', 'London, 1662'),
    ('early-modern-tcp', 'A44022', 'la', '17th-Century Political & Moral Philosophy', 'thomas-hobbes', 'Thomas Hobbes', 'philosophi-vita-latin', 'Thomae Hobbes Angli Malmesburiensis Philosophi Vita', '1681', 'Carolopoli/London, 1681'),
    ('early-modern-tcp', 'A39778', 'la', '17th-Century Political & Moral Philosophy', 'john-selden', 'John Selden (ed.)', 'fleta-seu-commentarius-juris-anglicani', 'Fleta, seu Commentarius Juris Anglicani (with Selden’s Dissertatio Historica)', '1647', 'London, 1647'),

    # --- Reformation & 17th-Century Divines, Poets & Philosophers (32) ---
    ('early-modern-tcp', 'A44334', 'en', '17th-Century Theology & Religious Liberty', 'richard-hooker', 'Richard Hooker', 'works-in-eight-books-1666', 'The Works of Mr. Richard Hooker, in Eight Books of Ecclesiastical Polity (Complete Edition with Life by Izaak Walton)', '1666', 'London, 1666'),
    ('early-modern-tcp', 'A68831', 'en', '17th-Century Theology & Religious Liberty', 'william-tyndale', 'William Tyndale, John Frith & Robert Barnes', 'whole-workes-1573', 'The Whole Workes of W. Tyndall, Iohn Frith, and Doct. Barnes (ed. John Foxe)', '1573', 'London, 1573'),
    ('early-modern-tcp', 'A10777', 'en', '17th-Century Theology & Religious Liberty', 'nicholas-ridley-hugh-latimer', 'Nicholas Ridley & Hugh Latimer', 'godly-learned-and-comfortable-conferences', 'Certeyn Godly, Learned, and Comfortable Conferences Between Nicholas Ridley and Hugh Latimer', '1556', 'Emden, 1556'),
    ('early-modern-tcp', 'A49701', 'en', '17th-Century Theology & Religious Liberty', 'hugh-latimer', 'Hugh Latimer', 'the-preaching-bishop', 'The Preaching Bishop Reproving Unpreaching Prelates (Selected Sermons)', '1661', 'London, 1661'),
    ('early-modern-tcp', 'A19625', 'en', '17th-Century Theology & Religious Liberty', 'lancelot-andrewes', 'Lancelot Andrewes', 'xcvi-sermons-1629', 'XCVI Sermons (Edited by William Laud and John Buckeridge)', '1629', 'London, 1629'),
    ('early-modern-tcp', 'A19616', 'en', '17th-Century Theology & Religious Liberty', 'lancelot-andrewes', 'Lancelot Andrewes', 'scala-coeli-nineteen-sermons-prayer', 'Scala Coeli: Nineteen Sermons Concerning Prayer', '1611', 'London, 1611'),
    ('early-modern-tcp', 'A25385', 'en', '17th-Century Theology & Religious Liberty', 'lancelot-andrewes', 'Lancelot Andrewes', 'holy-devotions', 'Holy Devotions, with Directions to Pray', '1663', 'London, 1663'),
    ('early-modern-tcp', 'A25390', 'en', '17th-Century Theology & Religious Liberty', 'lancelot-andrewes', 'Lancelot Andrewes', 'manual-visitation-of-the-sicke', 'A Manuall of Directions for the Visitation of the Sicke', '1642', 'London, 1642'),
    ('early-modern-tcp', 'A20637', 'en', '17th-Century Theology & Religious Liberty', 'john-donne', 'John Donne', 'lxxx-sermons-1640', 'LXXX Sermons (with Life by Izaak Walton)', '1640', 'London, 1640'),
    ('early-modern-tcp', 'A36296', 'en', '17th-Century Theology & Religious Liberty', 'john-donne', 'John Donne', 'fifty-sermons-1649', 'Fifty Sermons (The Second Volume)', '1649', 'London, 1649'),
    ('early-modern-tcp', 'A20631', 'en', '17th-Century Theology & Religious Liberty', 'john-donne', 'John Donne', 'devotions-upon-emergent-occasions', 'Devotions Upon Emergent Occasions (Meditations, Expostulations, and Prayers)', '1624', 'London, 1624'),
    ('early-modern-tcp', 'A36292', 'en', '17th-Century Theology & Religious Liberty', 'john-donne', 'John Donne', 'biathanatos', 'Biathanatos: A Declaration of That Paradoxe or Thesis That Selfe-Homicide Is Not So Naturally Sinne', '1644', 'London, 1644'),
    ('early-modern-tcp', 'A20647', 'en', '17th-Century Theology & Religious Liberty', 'john-donne', 'John Donne', 'pseudo-martyr', 'Pseudo-Martyr', '1610', 'London, 1610'),
    ('early-modern-tcp', 'A69225', 'en', '17th-Century Theology & Religious Liberty', 'john-donne', 'John Donne', 'poems-1633', 'Poems, by J. D., with Elegies on the Author’s Death (1633 First Edition)', '1633', 'London, 1633'),
    ('early-modern-tcp', 'A03058', 'en', '17th-Century Theology & Religious Liberty', 'george-herbert', 'George Herbert', 'the-temple-1633', 'The Temple: Sacred Poems and Private Ejaculations (1633 First Edition)', '1633', 'Cambridge, 1633'),
    ('early-modern-tcp', 'A43381', 'en', '17th-Century Theology & Religious Liberty', 'george-herbert', 'George Herbert', 'a-priest-to-the-temple', 'A Priest to the Temple: or, The Country Parson, His Character, and Rule of Holy Life', '1652', 'London, 1652'),
    ('early-modern-tcp', 'A63047', 'en', '17th-Century Theology & Religious Liberty', 'thomas-traherne', 'Thomas Traherne', 'christian-ethicks', 'Christian Ethicks: or, Divine Morality Opening the Way to Blessedness', '1675', 'London, 1675'),
    ('early-modern-tcp', 'A63048', 'en', '17th-Century Theology & Religious Liberty', 'thomas-traherne', 'Thomas Traherne', 'roman-forgeries', 'Roman Forgeries: or, A True Account of False Records', '1673', 'London, 1673'),
    ('early-modern-tcp', 'A63049', 'en', '17th-Century Theology & Religious Liberty', 'thomas-traherne', 'Thomas Traherne', 'serious-and-pathetical-contemplation', 'A Serious and Pathetical Contemplation of the Mercies of God (Thanksgivings)', '1699', 'London, 1699'),
    ('early-modern-tcp', 'A02525', 'en', '17th-Century Theology & Religious Liberty', 'joseph-hall', 'Joseph Hall', 'contemplations-vol-1', 'Contemplations Upon the Principall Passages of the Holy Storie, Volume 1', '1612', 'London, 1612'),
    ('early-modern-tcp', 'A02526', 'en', '17th-Century Theology & Religious Liberty', 'joseph-hall', 'Joseph Hall', 'contemplations-vol-2', 'Contemplations Upon the Principal Passages of the Holy Story, Volume 2', '1614', 'London, 1614'),
    ('early-modern-tcp', 'A02527', 'en', '17th-Century Theology & Religious Liberty', 'joseph-hall', 'Joseph Hall', 'contemplations-vol-3', 'Contemplations Upon the Principal Passages of the Holie Historie, Volume 3', '1615', 'London, 1615'),
    ('early-modern-tcp', 'A02528', 'en', '17th-Century Theology & Religious Liberty', 'joseph-hall', 'Joseph Hall', 'contemplations-vol-4', 'Contemplations Upon the Principal Passages of the Holy Story, Volume 4', '1618', 'London, 1618'),
    ('early-modern-tcp', 'A01645', 'en', '17th-Century Theology & Religious Liberty', 'johann-gerhard', 'Johann Gerhard', 'gerards-meditations-1638', 'Gerards Meditations (Meditationes Sacrae)', '1638', 'Cambridge, 1638, tr. Ralph Winterton'),
    ('early-modern-tcp', 'A43983', 'en', 'Natural Philosophy & Scientific Revolution', 'thomas-hobbes', 'Thomas Hobbes', 'decameron-physiologicum', 'Decameron Physiologicum: or, Ten Dialogues of Natural Philosophy', '1678', 'London, 1678'),
    ('early-modern-tcp', 'A44011', 'en', 'Natural Philosophy & Scientific Revolution', 'thomas-hobbes', 'Thomas Hobbes', 'seven-philosophical-problems', 'Seven Philosophical Problems, and Two Propositions of Geometry', '1682', 'London, 1682'),
    ('early-modern-tcp', 'A43970', 'en', '17th-Century Political & Moral Philosophy', 'thomas-hobbes', 'Thomas Hobbes', 'answer-to-bramhall-catching-leviathan', 'An Answer to a Book Published by Dr. Bramhall, Called The Catching of the Leviathan', '1682', 'London, 1682'),
    ('early-modern-tcp', 'A44322', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-hooke', 'Robert Hooke', 'lectures-de-potentia-restitutiva', 'Lectures de Potentia Restitutiva, or Of Spring (Hooke’s Law)', '1678', 'London, 1678'),
    ('early-modern-tcp', 'A29001', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'new-experiments-touching-cold', 'New Experiments and Observations Touching Cold', '1665', 'London, 1665'),
    ('early-modern-tcp', 'A28961', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'effects-of-languid-motion', 'An Essay of the Great Effects of Even Languid and Unheeded Motion', '1685', 'London, 1685'),
    ('early-modern-tcp', 'A28968', 'en', 'Natural Philosophy & Scientific Revolution', 'robert-boyle', 'Robert Boyle', 'experimenta-et-observationes-physicae', 'Experimenta & Observationes Physicae', '1691', 'London, 1691'),
    ('early-modern-tcp', 'A35340', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'ralph-cudworth', 'Ralph Cudworth', 'true-notion-of-the-lords-supper', 'A Discourse Concerning the True Notion of the Lords Supper', '1642', 'London, 1642'),
    ('early-modern-tcp', 'A35343', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'ralph-cudworth', 'Ralph Cudworth', 'sermon-house-of-commons-1647', 'A Sermon Preached Before the Honourable House of Commons (31 March 1647)', '1647', 'Cambridge, 1647'),
    ('early-modern-tcp', 'A35344', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'ralph-cudworth', 'Ralph Cudworth', 'sermon-lincolns-inne-1664', 'A Sermon Preached to the Honourable Society of Lincolns-Inne', '1664', 'London, 1664'),
    ('early-modern-tcp', 'A51313', 'en', 'Cambridge Platonists & Early Modern Rationalism', 'henry-more', 'Henry More', 'remarks-upon-two-late-ingenious-discourses', 'Remarks Upon Two Late Ingenious Discourses (Gravitation and the Torricellian Experiment)', '1676', 'London, 1676'),
    ('early-modern-tcp', 'A50893', 'en', '17th-Century Political & Moral Philosophy', 'john-milton', 'John Milton', 'defence-of-the-people-of-england', 'A Defence of the People of England (In Answer to Salmasius)', '1692', 'Amsterdam/London, 1692, tr. Joseph Washington'),
    ('early-modern-tcp', 'A12777', 'en', '17th-Century Political & Moral Philosophy', 'edmund-spenser', 'Edmund Spenser', 'faerie-queene-books-1-3-1590', 'The Faerie Queene, Books I–III (1590 First Edition)', '1590', 'London, 1590'),
    ('early-modern-tcp', 'A12778', 'en', '17th-Century Political & Moral Philosophy', 'edmund-spenser', 'Edmund Spenser', 'faerie-queene-books-4-6-1596', 'The Second Part of the Faerie Queene, Books IV–VI (1596 First Edition)', '1596', 'London, 1596'),

    # --- 18th-Century Enlightenment: Gibbon, Hume, Berkeley, Johnson, Boswell, Wesley, Law (30) ---
    ('early-modern-tcp', 'K065082.001', 'en', 'British Empiricism & Enlightenment', 'edward-gibbon', 'Edward Gibbon', 'decline-and-fall-vol-1', 'The History of the Decline and Fall of the Roman Empire, Volume 1', '1783', 'London, 1783'),
    ('early-modern-tcp', 'K065082.002', 'en', 'British Empiricism & Enlightenment', 'edward-gibbon', 'Edward Gibbon', 'decline-and-fall-vol-2', 'The History of the Decline and Fall of the Roman Empire, Volume 2', '1783', 'London, 1783'),
    ('early-modern-tcp', 'K065082.003', 'en', 'British Empiricism & Enlightenment', 'edward-gibbon', 'Edward Gibbon', 'decline-and-fall-vol-3', 'The History of the Decline and Fall of the Roman Empire, Volume 3', '1783', 'London, 1783'),
    ('early-modern-tcp', 'K065082.004', 'en', 'British Empiricism & Enlightenment', 'edward-gibbon', 'Edward Gibbon', 'decline-and-fall-vol-4', 'The History of the Decline and Fall of the Roman Empire, Volume 4', '1783', 'London, 1783'),
    ('early-modern-tcp', 'K065082.005', 'en', 'British Empiricism & Enlightenment', 'edward-gibbon', 'Edward Gibbon', 'decline-and-fall-vol-5', 'The History of the Decline and Fall of the Roman Empire, Volume 5', '1783', 'London, 1783'),
    ('early-modern-tcp', 'K065082.006', 'en', 'British Empiricism & Enlightenment', 'edward-gibbon', 'Edward Gibbon', 'decline-and-fall-vol-6', 'The History of the Decline and Fall of the Roman Empire, Volume 6', '1783', 'London, 1783'),
    ('early-modern-tcp', 'K046563.000', 'en', 'British Empiricism & Enlightenment', 'edward-gibbon', 'Edward Gibbon', 'vindication-chapters-15-16', 'A Vindication of Some Passages in the Fifteenth and Sixteenth Chapters of the Decline and Fall', '1779', 'London, 1779'),
    ('early-modern-tcp', 'K067383.001', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'history-of-england-caesar-henry-vii-vol-1', 'The History of England, from the Invasion of Julius Caesar to the Accession of Henry VII, Volume 1', '1762', 'London, 1762'),
    ('early-modern-tcp', 'K067383.002', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'history-of-england-caesar-henry-vii-vol-2', 'The History of England, from the Invasion of Julius Caesar to the Accession of Henry VII, Volume 2', '1762', 'London, 1762'),
    ('early-modern-tcp', 'K070022.001', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'history-of-england-tudor-vol-1', 'The History of England Under the House of Tudor, Volume 1', '1759', 'London, 1759'),
    ('early-modern-tcp', 'K070022.002', 'en', 'British Empiricism & Enlightenment', 'david-hume', 'David Hume', 'history-of-england-tudor-vol-2', 'The History of England Under the House of Tudor, Volume 2', '1759', 'London, 1759'),
    ('early-modern-tcp', 'K030714.000', 'en', 'British Empiricism & Enlightenment', 'george-berkeley', 'George Berkeley', 'the-analyst', 'The Analyst: or, A Discourse Addressed to an Infidel Mathematician', '1734', 'London, 1734'),
    ('early-modern-tcp', 'K042183.000', 'en', 'British Empiricism & Enlightenment', 'george-berkeley', 'George Berkeley', 'passive-obedience', 'Passive Obedience: or, The Christian Doctrine of Not Resisting the Supreme Power', '1712', 'London, 1712'),
    ('early-modern-tcp', 'K043640.000', 'en', 'British Empiricism & Enlightenment', 'george-berkeley', 'George Berkeley', 'the-querist', 'The Querist, Containing Several Queries Proposed to the Consideration of the Public', '1735', 'Dublin, 1735'),
    ('early-modern-tcp', 'K075014.000', 'en', 'British Empiricism & Enlightenment', 'george-berkeley', 'George Berkeley', 'letter-on-siris', 'A Letter to T. P., Esq., from the Author of Siris', '1744', 'Dublin, 1744'),
    ('early-modern-tcp', 'K055619.001', 'en', 'British Empiricism & Enlightenment', 'james-boswell', 'James Boswell', 'life-of-samuel-johnson-vol-1', 'The Life of Samuel Johnson, LL.D., Volume 1 (1791 First Edition)', '1791', 'London, 1791'),
    ('early-modern-tcp', 'K055619.002', 'en', 'British Empiricism & Enlightenment', 'james-boswell', 'James Boswell', 'life-of-samuel-johnson-vol-2', 'The Life of Samuel Johnson, LL.D., Volume 2 (1791 First Edition)', '1791', 'London, 1791'),
    ('early-modern-tcp', 'K008295.001', 'en', 'British Empiricism & Enlightenment', 'samuel-johnson', 'Samuel Johnson', 'the-rambler-vol-1', 'The Rambler, Volume 1', '1752', 'London, 1752'),
    ('early-modern-tcp', 'K008295.002', 'en', 'British Empiricism & Enlightenment', 'samuel-johnson', 'Samuel Johnson', 'the-rambler-vol-2', 'The Rambler, Volume 2', '1752', 'London, 1752'),
    ('early-modern-tcp', 'K008295.003', 'en', 'British Empiricism & Enlightenment', 'samuel-johnson', 'Samuel Johnson', 'the-rambler-vol-3', 'The Rambler, Volume 3', '1752', 'London, 1752'),
    ('early-modern-tcp', 'K008295.004', 'en', 'British Empiricism & Enlightenment', 'samuel-johnson', 'Samuel Johnson', 'the-rambler-vol-4', 'The Rambler, Volume 4', '1752', 'London, 1752'),
    ('early-modern-tcp', 'K008295.005', 'en', 'British Empiricism & Enlightenment', 'samuel-johnson', 'Samuel Johnson', 'the-rambler-vol-5', 'The Rambler, Volume 5', '1752', 'London, 1752'),
    ('early-modern-tcp', 'K008295.006', 'en', 'British Empiricism & Enlightenment', 'samuel-johnson', 'Samuel Johnson', 'the-rambler-vol-6', 'The Rambler, Volume 6', '1752', 'London, 1752'),
    ('early-modern-tcp', 'N08554', 'en', 'British Empiricism & Enlightenment', 'samuel-johnson', 'Samuel Johnson', 'rasselas-prince-of-abissinia', 'The History of Rasselas, Prince of Abissinia', '1768', 'Philadelphia, 1768'),
    ('early-modern-tcp', 'K062844.000', 'en', 'British Empiricism & Enlightenment', 'joseph-addison', 'Joseph Addison', 'evidences-of-the-christian-religion', 'The Evidences of the Christian Religion', '1730', 'London, 1730'),
    ('early-modern-tcp', 'K072424.000', 'en', 'British Empiricism & Enlightenment', 'joseph-addison', 'Joseph Addison', 'notes-upon-paradise-lost', 'Notes Upon the Twelve Books of Paradise Lost (from The Spectator)', '1719', 'London, 1719'),
    ('early-modern-tcp', 'N09284', 'en', 'British Empiricism & Enlightenment', 'william-robertson', 'William Robertson', 'history-of-charles-v', 'The History of the Reign of the Emperor Charles the Fifth', '1771', 'Philadelphia, 1771'),
    ('early-modern-tcp', 'N03929', 'en', '17th-Century Theology & Religious Liberty', 'john-wesley', 'John Wesley', 'free-grace-sermon', 'Free Grace: A Sermon Preached at Bristol', '1741', 'Philadelphia, 1741'),
    ('early-modern-tcp', 'K028112.000', 'en', 'Natural Philosophy & Scientific Revolution', 'john-wesley', 'John Wesley', 'the-desideratum-electricity', 'The Desideratum: or, Electricity Made Plain and Useful', '1760', 'London, 1760'),
    ('early-modern-tcp', 'K034809.000', 'en', '17th-Century Theology & Religious Liberty', 'john-charles-wesley', 'John Wesley & Charles Wesley', 'hymns-and-sacred-poems-1739', 'Hymns and Sacred Poems (1739 First Edition)', '1739', 'London, 1739'),
    ('early-modern-tcp', 'N13302', 'en', '17th-Century Theology & Religious Liberty', 'william-law', 'William Law', 'spirit-of-prayer', 'An Extract from a Treatise on the Spirit of Prayer', '1780', 'Philadelphia, 1780'),
    ('early-modern-tcp', 'N15506', 'en', '17th-Century Theology & Religious Liberty', 'william-law', 'William Law', 'humble-address-to-the-clergy', 'An Humble, Earnest, and Affectionate Address to the Clergy', '1786', 'Philadelphia, 1786'),
    ('early-modern-tcp', 'K012749.000', 'en', '17th-Century Theology & Religious Liberty', 'william-law', 'William Law', 'second-letter-bishop-of-bangor', 'A Second Letter to the Bishop of Bangor', '1717', 'London, 1717'),
]


def build_all(cache: Path | None, output: Path, pinned: dict | None = None) -> tuple[list[dict], list[dict]]:
    pinned_by_slug = {w['slug']: w for w in pinned['works']} if pinned else None
    manifest_rows: list[dict] = []
    catalog_rows: list[dict] = []

    def _fetch_tcp(entry: tuple) -> tuple[str, bytes]:
        tcp = entry[1]
        url = TCP_RAW.format(tcp=tcp)
        cpath = (cache / 'tcp_early_modern_w3' / f'{tcp}.xml') if cache else None
        return tcp, fetch_url(url, cpath)

    raw_by_tcp: dict[str, bytes] = {}
    with ThreadPoolExecutor(max_workers=8) as ex:
        for tcp, data in ex.map(_fetch_tcp, WAVE3_TCP_WORKS):
            raw_by_tcp[tcp] = data

    for collection, tcp, lang, group, aid, author, wid, title, year, edition in WAVE3_TCP_WORKS:
        url = TCP_RAW.format(tcp=tcp)
        raw = raw_by_tcp[tcp]
        verify_tcp_cc0(tcp, raw)
        src_sha = sha256_bytes(raw)
        tei, stats = convert_eebo_xml(tcp, title, author, edition, raw, lang=lang)
        tei_sha = sha256_bytes(tei)
        source_kind, sid_prefix, publisher, slug_prefix = _tcp_corpus_meta(tcp)
        tcp_clean = re.sub(r'[^a-z0-9]+', '-', tcp.lower()).strip('-')
        slug = f'em3-{slug_prefix}-{aid}-{wid}'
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

    return manifest_rows, catalog_rows


def publish(output: Path, catalog_rows: list[dict], audit_bytes: bytes) -> str:
    """Publish verified Wave 3 Early Modern TCP + Creeds & Confessions payloads to HF."""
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
        payloads[f'audit/early-modern-tcp-wave3-{sha256_bytes(audit_bytes)}.json'] = audit_bytes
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
                        f'Early Modern Philosophy/Theology Wave 3 + Creeds & Confessions '
                        f'({len(catalog_rows)} Tier A CC0 works)'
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
            'audit_prefix': 'early-modern-tcp-wave3',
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
        print('Wrote Wave 3 registry:', args.registry, doc['summary'])
        return 0

    audit_bytes = args.registry.read_bytes()
    pinned = json.loads(audit_bytes)
    rows, catalog_rows = build_all(args.cache, args.output, pinned=pinned)
    print(f"Verified {len(rows)} Wave 3 TEI witnesses ({sum(r['tei_bytes'] for r in rows):,} bytes, {sum(r['words'] for r in rows):,} words)")
    if args.publish:
        publish(args.output, catalog_rows, audit_bytes)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
