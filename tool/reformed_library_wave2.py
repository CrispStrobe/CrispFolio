#!/usr/bin/env python3
"""Deterministic Wave 2 Reformed & Puritan library builder and HF publisher.

Adds 119 individually verified Tier A works without modifying Wave 1
(tool/reformed_library_release.json at b9db52725ebdcfbdcf326e04d8820ea8a55b251b):
  - 2 newly audited Reformed Books Online public-domain PDFs (Thomas Boston,
    Robert L. Dabney).
  - 117 hand-keyed CC0 1.0 TEI XML classics from Text Creation Partnership
    (EEBO-TCP, Evans-TCP, and ECCO-TCP), including Jonathan Edwards, Samuel
    Willard, Thomas Boston, Stephen Charnock, John Owen, Samuel Rutherford,
    James Durham, David Dickson, George Hutcheson, Thomas Brooks, Jeremiah
    Burroughs, Thomas Goodwin, Richard Sibbes, Thomas Watson, John Flavel,
    William Perkins, John Preston, Thomas Hooker, Thomas Shepard, John Cotton,
    Zacharias Ursinus, Peter Martyr Vermigli, John Calvin (tr. Golding et al.),
    Hugh Latimer, John Knox, Savoy Declaration (1659), and Second London
    Baptist Confession (1677).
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

from licence_tiers import tier, tier_index
from reformed_library import (
    REPO,
    TCP_PAGE,
    TCP_RAW,
    catalog_record,
    convert_eebo_xml,
    convert_rbo_pdf,
    fetch_url,
    sha256_bytes,
)

REGISTRY_WAVE2 = ROOT / 'reformed_library_wave2_release.json'

WAVE2_RBO_PDFS = [
    dict(
        slug='boston-experimental-knowledge-of-christ',
        author_id='thomas-boston',
        author='Thomas Boston',
        work_id='experimental-knowledge-of-christ',
        title='A Discourse on the Experimental Knowledge of Christ (Phil. 3:10)',
        year='1715',
        edition='Thomas Boston (c. 1712–1715); Reformed Books Online (2025)',
        licence='LicenseRef-Public-Domain',
        credit='Thomas Boston (c. 1712–1715); Reformed Books Online (2025), public domain',
        url='https://reformedbooksonline.com/wp-content/uploads/2025/07/Boston-Thomas-A-Discourse-on-the-Experimental-Knowledge-of-Christ.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        rights_basis='PDF p. 1 explicitly states: "This work is public domain. 2025".',
        start_page=5,
        heading_re=r'^(?:[IVX]+\.\s|Experimental Religion|Uses\b|Application\b)',
    ),
    dict(
        slug='dabney-vindicatory-justice-essential-to-god',
        author_id='robert-lewis-dabney',
        author='Robert L. Dabney',
        work_id='vindicatory-justice-essential-to-god',
        title='Vindicatory Justice Essential to God',
        year='1881',
        edition='Discussions, vol. 1 (1890), pp. 466–481; Southern Pulpit (April 1881); tr. Paul Barth / Reformed Books Online (2018)',
        licence='LicenseRef-Public-Domain',
        credit='Robert L. Dabney (1881); transcribed by Paul Barth, Reformed Books Online (2018), public domain',
        url='https://reformedbooksonline.com/wp-content/uploads/2018/05/Dabney-Robert-Vindicatory-Justice-Essential-to-God.pdf',
        page='https://reformedbooksonline.com/exclusive-books-to-rbo/',
        rights_basis='PDF p. 1 explicitly states: "This work is in the public domain." (1881/1890 public-domain print).',
        start_page=2,
        heading_re=None,
    ),
]

# (tcp_id, author_id, author_name, work_id, title, year, edition)
WAVE2_TCP_WORKS = [
    # Jonathan Edwards (9 — Evans-TCP CC0 1.0)
    ('N05663', 'jonathan-edwards', 'Jonathan Edwards', 'freedom-of-will', 'Freedom of Will (A Careful and Strict Enquiry)', '1754', 'Boston, 1754'),
    ('N04635', 'jonathan-edwards', 'Jonathan Edwards', 'religious-affections', 'A Treatise Concerning Religious Affections', '1746', 'Boston, 1746'),
    ('N06399', 'jonathan-edwards', 'Jonathan Edwards', 'original-sin-defended', 'The Great Christian Doctrine of Original Sin Defended', '1758', 'Boston, 1758'),
    ('N07809', 'jonathan-edwards', 'Jonathan Edwards', 'two-dissertations-end-of-creation-true-virtue', 'Two Dissertations: The End for Which God Created the World & The Nature of True Virtue', '1765', 'Boston, 1765'),
    ('N13864', 'jonathan-edwards', 'Jonathan Edwards', 'history-of-the-work-of-redemption', 'A History of the Work of Redemption', '1782', 'Boston, 1782'),
    ('N04004', 'jonathan-edwards', 'Jonathan Edwards', 'thoughts-on-the-revival', 'Some Thoughts Concerning the Present Revival of Religion in New-England', '1742', 'Boston, 1742'),
    ('N03467', 'jonathan-edwards', 'Jonathan Edwards', 'discourses-on-justification', 'Discourses on Various Important Subjects (Including Justification by Faith Alone)', '1738', 'Boston, 1738'),
    ('N05034', 'jonathan-edwards', 'Jonathan Edwards', 'life-of-david-brainerd', 'An Account of the Life of the Late Reverend Mr. David Brainerd', '1749', 'Boston, 1749'),
    ('N03833', 'jonathan-edwards', 'Jonathan Edwards', 'sinners-in-the-hands-of-an-angry-god', 'Sinners in the Hands of an Angry God', '1741', 'Boston, 1741'),
    # 18th-century Scottish, English & Colonial American Reformed/Puritan (Evans-TCP & ECCO-TCP CC0 1.0)
    ('N34404', 'thomas-boston', 'Thomas Boston', 'human-nature-in-its-fourfold-state', 'Human Nature in Its Fourfold State', '1787', 'Philadelphia, 1787'),
    ('N02384', 'samuel-willard', 'Samuel Willard', 'compleat-body-of-divinity', 'A Compleat Body of Divinity (250 Lectures on the Shorter Catechism)', '1726', 'Boston, 1726'),
    ('N00802', 'samuel-willard', 'Samuel Willard', 'the-truly-blessed-man', 'The Truly Blessed Man (Exposition of Psalm 32)', '1700', 'Boston, 1700'),
    ('N05136', 'joseph-bellamy', 'Joseph Bellamy', 'true-religion-delineated', 'True Religion Delineated (With a Preface by Jonathan Edwards)', '1750', 'Boston, 1750'),
    ('N04493', 'jonathan-dickinson', 'Jonathan Dickinson', 'familiar-letters', 'Familiar Letters to a Gentleman upon Important Subjects in Religion', '1745', 'Boston, 1745'),
    ('N00357', 'solomon-stoddard', 'Solomon Stoddard', 'safety-of-appearing-at-the-day-of-judgement', 'The Safety of Appearing at the Day of Judgement, in the Righteousness of Christ', '1687', 'Boston, 1687'),
    ('N00296', 'increase-mather', 'Increase Mather', 'illustrious-providences', 'An Essay for the Recording of Illustrious Providences', '1684', 'Boston, 1684'),
    ('N01640', 'cotton-mather', 'Cotton Mather', 'psalterium-americanum', 'Psalterium Americanum (The Book of Psalms with Illustrations)', '1718', 'Boston, 1718'),
    ('N03789', 'george-whitefield', 'George Whitefield', 'sermons-on-various-subjects', 'Sermons on Various Subjects', '1740', 'Philadelphia, 1740'),
    ('N04442', 'gilbert-tennent', 'Gilbert Tennent', 'sermons-upon-the-chief-end-of-man', 'Twenty Three Sermons upon the Chief End of Man', '1744', 'Philadelphia, 1744'),
    ('N06193', 'john-gill', 'John Gill', 'free-grace-of-god-displayed', 'The Free Grace of God Displayed in the Salvation of Men', '1757', 'Boston, 1757'),
    ('K102523.001', 'john-brown-of-haddington', 'John Brown of Haddington', 'history-of-the-british-churches-vol-1', 'A Compendious History of the British Churches, Vol. 1', '1784', 'Glasgow, 1784'),
    ('K102523.002', 'john-brown-of-haddington', 'John Brown of Haddington', 'history-of-the-british-churches-vol-2', 'A Compendious History of the British Churches, Vol. 2', '1784', 'Glasgow, 1784'),
    ('K077667.000', 'philip-doddridge', 'Philip Doddridge', 'hymns-founded-on-scripture', 'Hymns Founded on Various Texts in the Holy Scriptures', '1755', 'Salop, 1755'),
    ('K067329.000', 'isaac-watts', 'Isaac Watts', 'horae-lyricae', 'Horæ Lyricæ: Poems Chiefly of the Lyric Kind', '1706', 'London, 1706'),
    # Historic Confessions (EEBO-TCP CC0 1.0)
    ('A52591', 'savoy-assembly', 'Savoy Assembly', 'savoy-declaration-1659', 'A Declaration of the Faith and Order Owned and Practiced in the Congregational Churches in England (Savoy Declaration)', '1659', 'London, 1659'),
    ('A34255', 'particular-baptists', 'Particular Baptists', 'second-london-baptist-confession-1677', 'A Confession of Faith Put Forth by the Elders and Brethren of Many Congregations (Second London Confession)', '1677', 'London, 1677'),
    # Continental & British Reformers (EEBO-TCP CC0 1.0)
    ('A64611', 'zacharias-ursinus', 'Zacharias Ursinus', 'summe-of-christian-religion', 'The Summe of Christian Religion (Commentary on the Heidelberg Catechism)', '1645', 'London, 1645, tr. Henry Parry'),
    ('A14350', 'peter-martyr-vermigli', 'Peter Martyr Vermigli', 'the-common-places', 'The Common Places of Peter Martyr', '1583', 'London, 1583, tr. Anthonie Marten'),
    ('A69056', 'john-calvin', 'John Calvin', 'sermons-upon-job', 'Sermons upon the Booke of Job', '1574', 'London, 1574, tr. Arthur Golding'),
    ('A17698', 'john-calvin', 'John Calvin', 'sermons-upon-deuteronomie', 'Sermons upon the Fifth Booke of Moses Called Deuteronomie', '1583', 'London, 1583, tr. Arthur Golding'),
    ('A17706', 'john-calvin', 'John Calvin', 'sermons-upon-galatians', 'Sermons upon the Epistle of Saincte Paule to the Galathians', '1574', 'London, 1574, tr. Arthur Golding'),
    ('A16078', 'john-calvin', 'John Calvin', 'harmonie-upon-the-three-evangelists', 'A Harmonie upon the Three Evangelists, Matthew, Mark and Luke (with John)', '1584', 'London, 1584, tr. Eusebius Pagit & Christopher Fetherstone'),
    ('A17642', 'john-calvin', 'John Calvin', 'commentaries-upon-acts', 'Commentaries upon the Actes of the Apostles', '1585', 'London, 1585, tr. Christopher Fetherstone'),
    ('A05143', 'hugh-latimer', 'Hugh Latimer', 'twenty-seven-sermons', '27 Sermons Preached by the Ryght Reverende Father in God Hugh Latimer', '1562', 'London, 1562'),
    ('A47584', 'john-knox', 'John Knox', 'historie-of-the-reformation-of-scotland', 'The Historie of the Reformation of the Church of Scotland', '1644', 'London, 1644'),
    # John Owen (7 more major works — EEBO-TCP CC0 1.0)
    ('A90293', 'john-owen', 'John Owen', 'display-of-arminianism', 'Theomachia Autexousiastike: A Display of Arminianisme', '1643', 'London, 1643'),
    ('A90278', 'john-owen', 'John Owen', 'of-the-death-of-christ', 'Of the Death of Christ, the Price He Paid, and the Purchase He Made', '1650', 'London, 1650'),
    ('A53688', 'john-owen', 'John Owen', 'doctrine-of-the-saints-perseverance', 'The Doctrine of the Saints Perseverance Explained and Confirmed', '1654', 'Oxford, 1654'),
    ('A90277', 'john-owen', 'John Owen', 'of-temptation', 'Of Temptation: The Nature and Power of It', '1658', 'Oxford, 1658'),
    ('A53721', 'john-owen', 'John Owen', 'exposition-on-psalm-130', 'A Practical Exposition on the 130th Psalm', '1669', 'London, 1669'),
    ('A53669', 'john-owen', 'John Owen', 'vindication-of-the-trinity', 'A Brief Declaration and Vindication of the Doctrine of the Trinity', '1669', 'London, 1669'),
    ('A53696', 'john-owen', 'John Owen', 'exercitations-on-hebrews', 'Exercitations on the Epistle to the Hebrews', '1668', 'London, 1668'),
    # English & Scottish Puritan Classics (EEBO-TCP CC0 1.0)
    ('A32723', 'stephen-charnock', 'Stephen Charnock', 'existence-and-attributes-of-god', 'Several Discourses upon the Existence and Attributes of God', '1682', 'London, 1682'),
    ('A85783', 'william-gurnall', 'William Gurnall', 'christian-in-compleat-armour', 'The Christian in Compleat Armour: A Treatise of the Saints War against the Devil', '1655', 'London, 1655'),
    ('A89503', 'thomas-manton', 'Thomas Manton', 'commentary-on-jude', 'A Practical Commentary, or an Exposition with Notes on the Epistle of Jude', '1657', 'London, 1657'),
    ('A77614', 'thomas-brooks', 'Thomas Brooks', 'precious-remedies-against-satans-devices', 'Precious Remedies against Satans Devices', '1658', 'London, 1658'),
    ('A77608', 'thomas-brooks', 'Thomas Brooks', 'heaven-on-earth', 'Heaven on Earth: A Serious Discourse Touching a Wel-Grounded Assurance', '1654', 'London, 1654'),
    ('A77593', 'thomas-brooks', 'Thomas Brooks', 'unsearchable-riches-of-christ', 'The Unsearchable Riches of Christ', '1657', 'London, 1657'),
    ('A01898', 'thomas-goodwin', 'Thomas Goodwin', 'childe-of-light-walking-in-darknesse', 'A Childe of Light Walking in Darknesse', '1636', 'London, 1636'),
    ('A85428', 'thomas-goodwin', 'Thomas Goodwin', 'christ-set-forth', 'Christ Set Forth in His Death, Resurrection, Ascension, Sitting at Gods Right Hand, Intercession', '1642', 'London, 1642'),
    ('A77988', 'jeremiah-burroughs', 'Jeremiah Burroughs', 'gospel-worship', 'Gospel-Worship: The Right Manner of Sanctifying the Name of God', '1647', 'London, 1647'),
    ('A30579', 'jeremiah-burroughs', 'Jeremiah Burroughs', 'gospel-conversation', 'Gospel-Conversation: How the Conversation of Believers Must Be Above What Could Be by the Light of Nature', '1650', 'London, 1650'),
    ('A30592', 'jeremiah-burroughs', 'Jeremiah Burroughs', 'moses-his-choice', 'Moses His Choice with His Eye Fixed upon Heaven', '1650', 'London, 1650'),
    ('A77976', 'jeremiah-burroughs', 'Jeremiah Burroughs', 'evil-of-evils', 'The Evil of Evils: Or the Exceeding Sinfulness of Sin', '1654', 'London, 1654'),
    ('A30587', 'jeremiah-burroughs', 'Jeremiah Burroughs', 'irenicum', 'Irenicum, to the Lovers of Truth and Peace: Heart-Divisions Opened', '1653', 'London, 1653'),
    ('A12167', 'richard-sibbes', 'Richard Sibbes', 'bowels-opened', 'Bowels Opened: A Discovery of the Neere and Deere Love, Union and Communion betwixt Christ and the Church (Song of Solomon)', '1639', 'London, 1639'),
    ('A12190', 'richard-sibbes', 'Richard Sibbes', 'returning-backslider', 'The Returning Backslider: A Commentarie upon the Whole XIV. Chapter of Hosea', '1639', 'London, 1639'),
    ('A68733', 'richard-sibbes', 'Richard Sibbes', 'a-fountain-sealed', 'A Fountain Sealed: The Duty of the Sealed to the Spirit', '1637', 'London, 1637'),
    ('A65292', 'thomas-watson', 'Thomas Watson', 'a-divine-cordial', 'A Divine Cordial (All Things Work Together for Good)', '1663', 'London, 1663'),
    ('A96093', 'thomas-watson', 'Thomas Watson', 'the-beatitudes', 'The Beatitudes: A Discourse upon Part of Christs Famous Sermon on the Mount', '1660', 'London, 1660'),
    ('A65293', 'thomas-watson', 'Thomas Watson', 'doctrine-of-repentance', 'The Doctrine of Repentance, Useful for These Times', '1668', 'London, 1668'),
    ('A65296', 'thomas-watson', 'Thomas Watson', 'godly-mans-picture', 'The Godly Mans Picture Drawn with a Scripture-Pensil', '1666', 'London, 1666'),
    ('A39682', 'john-flavel', 'John Flavel', 'a-saint-indeed', 'A Saint Indeed: The Great Work of a Christian (Keeping the Heart)', '1668', 'London, 1668'),
    ('A39665', 'john-flavel', 'John Flavel', 'husbandry-spiritualized', 'Husbandry Spiritualized: The Heavenly Use of Earthly Things', '1674', 'London, 1674'),
    ('A39669', 'john-flavel', 'John Flavel', 'method-of-grace', 'The Method of Grace, in Bringing Home the Eternal Redemption', '1681', 'London, 1681'),
    ('A39675', 'john-flavel', 'John Flavel', 'pneumatologia-treatise-of-the-soul', 'Pneumatologia: A Treatise of the Soul of Man', '1685', 'London, 1685'),
    ('A57963', 'samuel-rutherford', 'Samuel Rutherford', 'christ-dying-and-drawing-sinners', 'Christ Dying and Drawing Sinners to Himself', '1647', 'London, 1647'),
    ('A57982', 'samuel-rutherford', 'Samuel Rutherford', 'tryal-and-triumph-of-faith', 'The Tryal & Triumph of Faith', '1652', 'London, 1652'),
    ('A57966', 'samuel-rutherford', 'Samuel Rutherford', 'covenant-of-life-opened', 'The Covenant of Life Opened: A Treatise of the Covenant of Grace', '1655', 'Edinburgh, 1655'),
    ('A57976', 'samuel-rutherford', 'Samuel Rutherford', 'peaceable-plea-for-pauls-presbyterie', 'A Peaceable and Temperate Plea for Pauls Presbyterie in Scotland', '1642', 'London, 1642'),
    ('A42363', 'william-guthrie', 'William Guthrie', 'christians-great-interest', 'The Christians Great Interest', '1681', 'London, 1681'),
    ('A28171', 'hugh-binning', 'Hugh Binning', 'common-principles-of-christian-religion', 'The Common Principles of Christian Religion Clearly Proved and Singularly Improved', '1667', 'Glasgow, 1667'),
    ('A28173', 'hugh-binning', 'Hugh Binning', 'the-sinners-sanctuary', 'The Sinners Sanctuary: Forty Sermons upon the Eighth Chapter of Romans', '1670', 'Edinburgh, 1670'),
    ('A17571', 'david-calderwood', 'David Calderwood', 'altar-of-damascus', 'The Altar of Damascus, or the Patern of the English Hierarchie and Church-Policie Obtruded upon the Church of Scotland', '1621', 'Amsterdam, 1621'),
    ('A17587', 'david-calderwood', 'David Calderwood', 're-examination-of-the-five-articles-of-perth', 'A Re-examination of the Five Articles Enacted at Perth Anno 1618', '1636', 'Amsterdam, 1636'),
    ('A11010', 'robert-rollock', 'Robert Rollock', 'lectures-upon-thessalonians', 'Lectures upon the First and Second Epistles of Paul to the Thessalonians', '1606', 'Edinburgh, 1606'),
    ('A37035', 'james-durham', 'James Durham', 'commentarie-upon-revelation', 'A Commentarie upon the Book of the Revelation', '1658', 'Edinburgh, 1658'),
    ('A81890', 'james-durham', 'James Durham', 'christ-crucified-isaiah-53', 'Christ Crucified: The Marrow of the Gospel in LXXII Sermons on Isaiah 53', '1683', 'Edinburgh, 1683'),
    ('A37032', 'james-durham', 'James Durham', 'clavis-cantici-song-of-solomon', 'Clavis Cantici: An Exposition of the Song of Solomon', '1668', 'Edinburgh, 1668'),
    ('A37042', 'james-durham', 'James Durham', 'dying-mans-testament-on-scandal', 'The Dying Mans Testament to the Church of Scotland: A Treatise Concerning Scandal', '1659', 'Edinburgh, 1659'),
    ('A35941', 'david-dickson', 'David Dickson', 'explication-of-psalms-1-50', 'A Brief Explication of the First Fifty Psalms', '1655', 'London, 1655'),
    ('A35945', 'david-dickson', 'David Dickson', 'explication-of-psalms-51-100', 'A Brief Explication of the Other Fifty Psalmes (51–100)', '1653', 'London, 1653'),
    ('A35943', 'david-dickson', 'David Dickson', 'explication-of-psalms-101-150', 'A Brief Explication of the Last Fifty Psalmes (101–150)', '1654', 'London, 1654'),
    ('A35949', 'david-dickson', 'David Dickson', 'brief-exposition-of-matthew', 'A Brief Exposition of the Evangel of Jesus Christ According to Matthew', '1651', 'London, 1651'),
    ('A45241', 'george-hutcheson', 'George Hutcheson', 'exposition-of-john', 'An Exposition of the Gospel of Jesus Christ, According to John', '1657', 'London, 1657'),
    ('A86936', 'george-hutcheson', 'George Hutcheson', 'exposition-of-the-twelve-minor-prophets', 'A Brief Exposition on the XII. Smal Prophets', '1654', 'London, 1654'),
    ('A45240', 'george-hutcheson', 'George Hutcheson', 'exposition-of-job', 'An Exposition of the Book of Job', '1669', 'London, 1669'),
    ('A30143', 'john-bunyan', 'John Bunyan', 'grace-abounding', 'Grace Abounding to the Chief of Sinners', '1666', 'London, 1666'),
    ('A30130', 'john-bunyan', 'John Bunyan', 'come-and-welcome-to-jesus-christ', 'Come & Welcome to Jesus Christ', '1678', 'London, 1678'),
    ('A30214', 'john-bunyan', 'John Bunyan', 'work-of-jesus-christ-as-an-advocate', 'The Work of Jesus Christ as an Advocate Clearly Explained', '1688', 'London, 1688'),
    ('A26872', 'richard-baxter', 'Richard Baxter', 'call-to-the-unconverted', 'A Call to the Unconverted to Turn and Live', '1658', 'London, 1658'),
    ('A26921', 'richard-baxter', 'Richard Baxter', 'dying-thoughts', 'Richard Baxters Dying Thoughts upon Phil. 1:23', '1683', 'London, 1683'),
    ('A26905', 'richard-baxter', 'Richard Baxter', 'crucifying-of-the-world', 'The Crucifying of the World by the Cross of Christ', '1658', 'London, 1658'),
    ('A09449', 'william-perkins', 'William Perkins', 'arte-of-prophecying', 'The Arte of Prophecying: A Treatise Concerning the Sacred and Onely True Manner and Methode of Preaching', '1607', 'London, 1607'),
    ('A09411', 'william-perkins', 'William Perkins', 'exposition-of-the-apostles-creed', 'An Exposition of the Symbole or Creed of the Apostles', '1595', 'Cambridge, 1595'),
    ('A09383', 'william-perkins', 'William Perkins', 'commentarie-upon-galatians', 'A Commentarie or Exposition upon the Five First Chapters of the Epistle to the Galatians', '1604', 'Cambridge, 1604'),
    ('A09950', 'john-preston', 'John Preston', 'breast-plate-of-faith-and-love', 'The Breast-Plate of Faith and Love', '1630', 'London, 1630'),
    ('A09977', 'john-preston', 'John Preston', 'life-eternall', 'Life Eternall: A Treatise of the Knowledge of the Divine Essence and Attributes', '1631', 'London, 1631'),
    ('A09990', 'john-preston', 'John Preston', 'the-new-covenant', 'The New Covenant, or the Saints Portion', '1629', 'London, 1629'),
    ('A10010', 'john-preston', 'John Preston', 'the-saints-qualification', 'The Saints Qualification: Humiliation, Sanctification, and Communion with Christ', '1633', 'London, 1633'),
    ('A30345', 'john-ball', 'John Ball', 'treatise-of-the-covenant-of-grace', 'A Treatise of the Covenant of Grace', '1645', 'London, 1645'),
    ('A03064', 'john-ball', 'John Ball', 'treatise-of-faith', 'A Treatise of Faith Divided into Two Parts', '1631', 'London, 1631'),
    ('A77360', 'william-bridge', 'William Bridge', 'christ-and-the-covenant', 'Christ and the Covenant: The Work and Way of Meditation', '1667', 'London, 1667'),
    ('A29371', 'william-bridge', 'William Bridge', 'scripture-light', 'Scripture-Light the Most Sure Light', '1656', 'London, 1656'),
    ('A03611', 'thomas-hooker', 'Thomas Hooker', 'soules-preparation-for-christ', 'The Soules Preparation for Christ: A Treatise of Contrition', '1632', 'London, 1632'),
    ('A03605', 'thomas-hooker', 'Thomas Hooker', 'soules-humiliation', 'The Soules Humiliation', '1637', 'London, 1637'),
    ('A44342', 'thomas-hooker', 'Thomas Hooker', 'application-of-redemption', 'The Application of Redemption by the Effectual Work of the Word and Spirit of Christ', '1656', 'London, 1656'),
    ('B20727', 'john-cotton', 'John Cotton', 'keyes-of-the-kingdom-of-heaven', 'The Keyes of the Kingdom of Heaven, and Power Thereof, According to the Word of God', '1644', 'London, 1644'),
    ('A80625', 'john-cotton', 'John Cotton', 'milk-for-babes', 'Milk for Babes, Drawn Out of the Breasts of Both Testaments', '1646', 'London, 1646'),
    ('A59669', 'thomas-shepard', 'Thomas Shepard', 'the-sincere-convert', 'The Sincere Convert: Discovering the Paucity of True Beleevers', '1641', 'London, 1641'),
    ('A59665', 'thomas-shepard', 'Thomas Shepard', 'parable-of-the-ten-virgins', 'The Parable of the Ten Virgins Opened & Applied', '1660', 'London, 1660'),
    ('A26682', 'joseph-alleine', 'Joseph Alleine', 'alarme-to-unconverted-sinners', 'An Alarme to Unconverted Sinners', '1672', 'London, 1672'),
    ('A50480', 'matthew-mead', 'Matthew Mead', 'the-almost-christian-discovered', 'The Almost Christian Discovered, or the False Professor Tryed and Cast', '1662', 'London, 1662'),
    ('A44683', 'john-howe', 'John Howe', 'the-living-temple', 'The Living Temple: That a Good Man Is the Temple of God', '1675', 'London, 1675'),
    ('A44697', 'john-howe', 'John Howe', 'treatise-of-delighting-in-god', 'A Treatise of Delighting in God from Psalm 37:4', '1674', 'London, 1674'),
    ('A26796', 'william-bates', 'William Bates', 'harmony-of-the-divine-attributes', 'The Harmony of the Divine Attributes in the Contrivance and Accomplishment of Mans Redemption', '1674', 'London, 1674'),
    ('A41670', 'william-gouge', 'William Gouge', 'commentary-on-hebrews', 'A Learned and Very Useful Commentary on the Whole Epistle to the Hebrews', '1655', 'London, 1655'),
]


def _tcp_corpus_meta(tcp: str) -> tuple[str, str, str, str]:
    """Return (source_kind, source_id_prefix, publisher, slug_prefix) for EEBO/Evans/ECCO TCP ID."""
    if tcp.startswith('N'):
        return ('evans-tcp', 'evans-tcp', 'Evans Early American Imprints Text Creation Partnership', 'evans')
    if tcp.startswith('K'):
        return ('ecco-tcp', 'ecco-tcp', 'Eighteenth Century Collections Online Text Creation Partnership', 'ecco')
    return ('eebo-tcp', 'eebo-tcp', 'Early English Books Online Text Creation Partnership', 'eebo')


def verify_tcp_cc0(tcp: str, raw_xml: bytes) -> None:
    head = raw_xml[:12000].decode('utf-8', 'replace').lower()
    if not (
        'creative commons 0 1.0' in head
        or 'waived all copyright' in head
        or 'publicdomain/zero/1.0' in head
    ):
        raise ValueError(f'Missing verified CC0 1.0 availability statement in TCP {tcp}')


def build_wave2(cache: Path | None, output: Path, pinned: dict | None = None) -> tuple[list[dict], list[dict]]:
    pinned_by_slug = {w['slug']: w for w in pinned['works']} if pinned else None
    manifest_rows: list[dict] = []
    catalog_rows: list[dict] = []

    # 1. 2 newly audited RBO public-domain PDFs
    for spec in WAVE2_RBO_PDFS:
        fname = spec['url'].split('/')[-1]
        cpath = (cache / 'rbo_extra_pdfs' / fname) if cache else None
        raw = fetch_url(spec['url'], cpath)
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
            notes='Individually rights-verified Reformed Books Online public-domain edition. Converted from born-digital PDF.',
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
        print(f"  [rbo-pdf] {row['slug']:48s} {stats['sections']:4d} sec | {stats['words']:7d} w", flush=True)

    # 2. Prefetch all 117 TCP XMLs concurrently when downloading from GitHub
    def _fetch_tcp(entry: tuple) -> tuple[str, bytes]:
        tcp = entry[0]
        url = TCP_RAW.format(tcp=tcp)
        cpath = (cache / 'tcp_wave2' / f'{tcp}.xml') if cache else None
        return tcp, fetch_url(url, cpath)

    raw_by_tcp: dict[str, bytes] = {}
    with ThreadPoolExecutor(max_workers=8) as ex:
        for tcp, data in ex.map(_fetch_tcp, WAVE2_TCP_WORKS):
            raw_by_tcp[tcp] = data

    for tcp, aid, author, wid, title, year, edition in WAVE2_TCP_WORKS:
        url = TCP_RAW.format(tcp=tcp)
        raw = raw_by_tcp[tcp]
        verify_tcp_cc0(tcp, raw)
        src_sha = sha256_bytes(raw)
        tei, stats = convert_eebo_xml(tcp, title, author, edition, raw)
        tei_sha = sha256_bytes(tei)
        source_kind, sid_prefix, publisher, slug_prefix = _tcp_corpus_meta(tcp)
        tcp_clean = re.sub(r'[^a-z0-9]+', '-', tcp.lower()).strip('-')
        slug = f'{slug_prefix}-{aid}-{wid}'
        corpus_label = source_kind.upper()
        row = dict(
            slug=slug,
            tcp=tcp,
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
        print(f"  [{source_kind:8s}] {tcp:11s} {row['slug']:46s} {stats['sections']:4d} sec | {stats['words']:7d} w", flush=True)

    return manifest_rows, catalog_rows


def publish_wave2(output: Path, catalog_rows: list[dict], audit_bytes: bytes) -> str:
    """Publish verified Wave 2 TEI payloads, merged catalogs, audit receipt and tier index in one atomic HF commit."""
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
        payloads[f'audit/reformed-library-wave2-{sha256_bytes(audit_bytes)}.json'] = audit_bytes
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
                    commit_message='Reformed & Puritan library Wave 2 (119 Tier A EEBO/Evans/ECCO-TCP & RBO works)',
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
    ap.add_argument('--registry', type=Path, default=REGISTRY_WAVE2)
    ap.add_argument('--build-registry', action='store_true')
    ap.add_argument('--publish', action='store_true')
    args = ap.parse_args()

    if args.build_registry:
        rows, _ = build_wave2(args.cache, args.output, pinned=None)
        doc = {
            'schema': 1,
            'wave': 2,
            'audit_prefix': 'reformed-library-wave2',
            'checked': '2026-12-29',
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
            'works': rows,
        }
        args.registry.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
        print('Wrote Wave 2 registry:', args.registry, doc['summary'])
        return 0

    audit_bytes = args.registry.read_bytes()
    pinned = json.loads(audit_bytes)
    rows, catalog_rows = build_wave2(args.cache, args.output, pinned=pinned)
    print(f"Verified {len(rows)} Wave 2 Reformed library TEI witnesses ({sum(r['tei_bytes'] for r in rows):,} bytes, {sum(r['words'] for r in rows):,} words)")
    if args.publish:
        publish_wave2(args.output, catalog_rows, audit_bytes)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
