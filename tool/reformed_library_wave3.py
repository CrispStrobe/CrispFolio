#!/usr/bin/env python3
"""Deterministic Wave 3 Reformed & Puritan library builder and HF publisher.

Adds 120 individually CC0-verified Tier A works from Text Creation Partnership
(EEBO-TCP and Evans-TCP) without touching Wave 1 (b9db5272) or Wave 2 (01a9f4e4):
  - Whole-Bible & major Puritan commentaries: Matthew Poole (Vols. 1–2), John Trapp
    (5 volumes covering Ezra–Revelation), Robert Leighton (1 Peter Vols. 1–2),
    Thomas Manton (190 Sermons on Psalm 119 + Vols. 2 & 4 + 2 Thess. 2), David
    Dickson (All St. Paul's Epistles), Alexander Nisbet, James Fergusson, Paul
    Baynes, Nicholas Byfield.
  - John Owen (8 more -> 21 total), Richard Baxter (8 more), John Bunyan (5 more),
    William Perkins (6 more), William Ames (3 more), Anthony Burgess (5), Edward
    Reynolds (3), James Ussher (Annals of the World), John Calvin (1561 Norton
    Institution, Romans, Joshua), William Tyndale (2), John Jewel, John Foxe
    (Actes and Monuments 1583), Samuel Rutherford (3 more), George & Patrick
    Gillespie (3 more), John Brown of Wamphray (3), Henry Scougal, Robert Bolton,
    John Downame, Obadiah Sedgwick, Christopher Love, Thomas Vincent, John Howe,
    David Clarkson, Edward Polhill, William Twisse, John Davenant.
  - 18th-century Colonial American & Scottish classics: Jonathan Edwards (4 more ->
    13 total), Cotton Mather (Bonifacius, Manuductio), Philip Doddridge (Rise and
    Progress), Thomas Halyburton (Memoirs), John Witherspoon, Thomas Doolittle,
    Isaac Watts (Psalms Imitated).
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

REGISTRY_WAVE3 = ROOT / 'reformed_library_wave3_release.json'

# (tcp_id, author_id, author_name, work_id, title, year, edition)
WAVE3_TCP_WORKS = [
    # Major Puritan Bible Commentaries & Devotional Classics
    ('A55363', 'matthew-poole', 'Matthew Poole', 'annotations-upon-the-holy-bible-vol-1', 'Annotations upon the Holy Bible, Vol. 1 (Genesis–Isaiah)', '1683', 'London, 1683'),
    ('A55368', 'matthew-poole', 'Matthew Poole', 'annotations-upon-the-holy-bible-vol-2', 'Annotations upon the Holy Bible, Vol. 2 (Jeremiah–Revelation)', '1685', 'London, 1685'),
    ('A55387', 'matthew-poole', 'Matthew Poole', 'nullity-of-the-romish-faith', 'The Nullity of the Romish Faith (A Blow at the Root of the Romish Church)', '1666', 'Oxford, 1666'),
    ('A63066', 'john-trapp', 'John Trapp', 'commentary-ezra-to-psalms', 'A Commentary or Exposition upon Ezra, Nehemiah, Esther, Job, and Psalms', '1657', 'London, 1657'),
    ('A63069', 'john-trapp', 'John Trapp', 'commentary-proverbs-to-daniel', 'A Commentary or Exposition upon Proverbs, Ecclesiastes, Song of Songs, Isaiah, Jeremiah, Lamentations, Ezekiel, and Daniel', '1660', 'London, 1660'),
    ('A63068', 'john-trapp', 'John Trapp', 'commentary-twelve-minor-prophets', 'A Commentary or Exposition upon the XII. Minor Prophets', '1654', 'London, 1654'),
    ('A63067', 'john-trapp', 'John Trapp', 'commentary-gospels-and-acts', 'A Commentary or Exposition upon the Four Evangelists, and the Acts of the Apostles', '1647', 'London, 1647'),
    ('A63065', 'john-trapp', 'John Trapp', 'commentary-epistles-and-revelation', 'A Commentary or Exposition upon All the Epistles, and the Revelation', '1647', 'London, 1647'),
    ('A47642', 'robert-leighton', 'Robert Leighton', 'practical-commentary-1-peter-vol-1', 'A Practical Commentary upon the First Epistle General of St. Peter, Vol. 1 (Ch. 1–2)', '1693', 'York, 1693'),
    ('A47643', 'robert-leighton', 'Robert Leighton', 'practical-commentary-1-peter-vol-2', 'A Practical Commentary upon the First Epistle General of St. Peter, Vol. 2 (Ch. 3–5)', '1694', 'London, 1694'),
    ('A47646', 'robert-leighton', 'Robert Leighton', 'sermons', 'Sermons Preached by Dr. Robert Leighton', '1692', 'London, 1692'),
    ('A58838', 'henry-scougal', 'Henry Scougal', 'life-of-god-in-the-soul-of-man', 'The Life of God in the Soul of Man', '1677', 'London, 1677'),
    ('A51842', 'thomas-manton', 'Thomas Manton', 'sermons-on-psalm-119', 'One Hundred and Ninety Sermons on the Hundred and Nineteenth Psalm', '1681', 'London, 1681'),
    ('A51846', 'thomas-manton', 'Thomas Manton', 'second-volume-of-sermons', 'A Second Volume of Sermons (Matthew 25, John 17, Romans 6 & 8, 2 Corinthians 5)', '1684', 'London, 1684'),
    ('A51840', 'thomas-manton', 'Thomas Manton', 'fourth-volume-of-sermons', 'A Fourth Volume Containing One Hundred and Fifty Sermons on Several Texts of Scripture', '1693', 'London, 1693'),
    ('A51839', 'thomas-manton', 'Thomas Manton', 'sermons-on-2-thessalonians-2', 'XVIII Sermons on the Second Chapter of the 2d Epistle to the Thessalonians', '1679', 'London, 1679'),
    ('A51838', 'thomas-manton', 'Thomas Manton', 'christs-temptation-and-transfiguration', 'Christs Temptation and Transfiguration Practically Explained and Improved', '1685', 'London, 1685'),
    # John Owen (8 more classics)
    ('A53732', 'john-owen', 'John Owen', 'true-nature-of-a-gospel-church', 'The True Nature of a Gospel Church and Its Government', '1689', 'London, 1689'),
    ('A53726', 'john-owen', 'John Owen', 'the-reason-of-faith', 'The Reason of Faith (Wherefore We Believe the Scripture to Be the Word of God)', '1677', 'London, 1677'),
    ('A53731', 'john-owen', 'John Owen', 'dominion-of-sin-and-grace', 'A Treatise of the Dominion of Sin and Grace', '1688', 'London, 1688'),
    ('A90280', 'john-owen', 'John Owen', 'divine-originall-of-the-scriptures', 'Of the Divine Originall, Authority, Self-Evidencing Light, and Power of the Scriptures', '1659', 'Oxford, 1659'),
    ('A53704', 'john-owen', 'John Owen', 'enquiry-into-evangelical-churches', 'An Enquiry into the Original, Nature, Institution, Power, Order and Communion of Evangelical Churches', '1681', 'London, 1681'),
    ('A90276', 'john-owen', 'John Owen', 'of-schisme', 'Of Schisme: The True Nature of It Discovered and Considered', '1657', 'Oxford, 1657'),
    ('A53689', 'john-owen', 'John Owen', 'eshcol-rules-for-fellowship', 'Eshcol: A Cluster of the Fruit of Canaan (Rules of Direction for Walking in Fellowship)', '1648', 'London, 1648'),
    ('A53678', 'john-owen', 'John Owen', 'exposition-on-hebrews-ch-6-to-10', 'A Continuation of the Exposition of the Epistle to the Hebrews (Ch. 6–10)', '1680', 'London, 1680'),
    # Reformers (Calvin, Tyndale, Jewel, Foxe)
    ('A17662', 'john-calvin', 'John Calvin', 'institution-of-christian-religion-norton-1561', 'The Institution of Christian Religion (tr. Thomas Norton, 1561)', '1561', 'London, 1561, tr. Thomas Norton'),
    ('A17643', 'john-calvin', 'John Calvin', 'commentarie-upon-romans', 'A Commentarie upon the Epistle of Saint Paul to the Romanes', '1583', 'London, 1583, tr. Christopher Rosdell'),
    ('A17638', 'john-calvin', 'John Calvin', 'commentarie-upon-joshua', 'A Commentarie upon the Booke of Josue', '1578', 'London, 1578, tr. W. F.'),
    ('A14136', 'william-tyndale', 'William Tyndale', 'obedience-of-a-christen-man', 'The Obedience of a Christen Man', '1528', 'Antwerp, 1528'),
    ('A14151', 'william-tyndale', 'William Tyndale', 'practyse-of-prelates', 'The Practyse of Prelates', '1548', 'London, 1548'),
    ('A04468', 'john-jewel', 'John Jewel', 'defence-of-the-apologie', 'A Defence of the Apologie of the Churche of Englande', '1567', 'London, 1567'),
    ('A67926', 'john-foxe', 'John Foxe', 'actes-and-monuments-1583', 'Actes and Monuments (Foxes Book of Martyrs, 1583)', '1583', 'London, 1583'),
    # Richard Baxter (8 more classics)
    ('A27004', 'richard-baxter', 'Richard Baxter', 'reasons-of-the-christian-religion', 'The Reasons of the Christian Religion', '1667', 'London, 1667'),
    ('A26951', 'richard-baxter', 'Richard Baxter', 'the-life-of-faith', 'The Life of Faith in Three Parts', '1670', 'London, 1670'),
    ('A27053', 'richard-baxter', 'Richard Baxter', 'treatise-of-self-denial', 'A Treatise of Self-Denial', '1675', 'London, 1675'),
    ('A26919', 'richard-baxter', 'Richard Baxter', 'the-divine-life', 'The Divine Life in Three Treatises', '1664', 'London, 1664'),
    ('A26906', 'richard-baxter', 'Richard Baxter', 'cure-of-church-divisions', 'The Cure of Church-Divisions', '1670', 'London, 1670'),
    ('A26883', 'richard-baxter', 'Richard Baxter', 'catholick-theologie', 'Catholick Theologie: Plain, Pure, Peaceable, for Pacification of the Dogmatical Word-Warriours', '1675', 'London, 1675'),
    ('A26983', 'richard-baxter', 'Richard Baxter', 'reformed-liturgy-petition-for-peace', 'A Petition for Peace with the Reformation of the Liturgy (Savoy Liturgy)', '1661', 'London, 1661'),
    ('A26967', 'richard-baxter', 'Richard Baxter', 'now-or-never', 'Now or Never: The Holy, Serious, Diligent Believer Justified, Encouraged, Excited, and Directed', '1662', 'London, 1662'),
    # John Bunyan (5 more classics)
    ('A30164', 'john-bunyan', 'John Bunyan', 'life-and-death-of-mr-badman', 'The Life and Death of Mr. Badman', '1680', 'London, 1680'),
    ('A30141', 'john-bunyan', 'John Bunyan', 'doctrine-of-the-law-and-grace-unfolded', 'The Doctrine of the Law and Grace Unfolded', '1685', 'London, 1685'),
    ('A30160', 'john-bunyan', 'John Bunyan', 'the-jerusalem-sinner-saved', 'The Jerusalem-Sinner Saved (Good News for the Vilest of Men)', '1689', 'London, 1689'),
    ('A30118', 'john-bunyan', 'John Bunyan', 'the-acceptable-sacrifice', 'The Acceptable Sacrifice: The Excellency of a Broken Heart', '1689', 'London, 1689'),
    ('A30209', 'john-bunyan', 'John Bunyan', 'the-strait-gate', 'The Strait Gate: Or Great Difficulty of Going to Heaven', '1676', 'London, 1676'),
    # William Perkins (6 more classics)
    ('A09466', 'william-perkins', 'William Perkins', 'estate-of-damnation-or-grace', 'A Treatise Tending unto a Declaration Whether a Man Be in the Estate of Damnation or in the Estate of Grace', '1590', 'London, 1590'),
    ('A09432', 'william-perkins', 'William Perkins', 'exposition-of-sermon-in-the-mount', 'A Godly and Learned Exposition of Christs Sermon in the Mount', '1608', 'Cambridge, 1608'),
    ('A09442', 'william-perkins', 'William Perkins', 'lectures-upon-revelation-1-to-3', 'Lectures upon the Three First Chapters of the Revelation', '1604', 'London, 1604'),
    ('A09434', 'william-perkins', 'William Perkins', 'exposition-upon-jude', 'A Godlie and Learned Exposition upon the Whole Epistle of Jude', '1606', 'London, 1606'),
    ('A09461', 'william-perkins', 'William Perkins', 'salve-for-a-sicke-man', 'A Salve for a Sicke Man (The Right Manner of Dying Well)', '1611', 'Cambridge, 1611'),
    ('A09418', 'william-perkins', 'William Perkins', 'foundation-of-christian-religion', 'The Foundation of Christian Religion Gathered into Sixe Principles', '1591', 'London, 1591'),
    # William Ames, Anthony Burgess, Edward Reynolds & James Ussher
    ('A19142', 'william-ames', 'William Ames', 'fresh-suit-against-human-ceremonies', 'A Fresh Suit against Human Ceremonies in Gods Worship', '1633', 'Amsterdam, 1633'),
    ('A25280', 'william-ames', 'William Ames', 'analytical-exposition-of-1-and-2-peter', 'An Analyticall Exposition of Both the Epistles of the Apostle Peter', '1641', 'London, 1641'),
    ('A25294', 'william-ames', 'William Ames', 'substance-of-christian-religion', 'The Substance of Christian Religion (Heidelberg Catechism Lectures)', '1659', 'London, 1659'),
    ('A30249', 'anthony-burgess', 'Anthony Burgess', 'vindiciae-legis', 'Vindiciae Legis: A Vindication of the Morall Law and the Covenants', '1647', 'London, 1647'),
    ('A30248', 'anthony-burgess', 'Anthony Burgess', 'true-doctrine-of-justification', 'The True Doctrine of Justification Asserted and Vindicated', '1651', 'London, 1651'),
    ('A30247', 'anthony-burgess', 'Anthony Burgess', 'treatise-of-original-sin', 'A Treatise of Original Sin', '1658', 'London, 1658'),
    ('A30241', 'anthony-burgess', 'Anthony Burgess', 'sermons-upon-john-17', 'CXLV Expository Sermons upon the Whole 17th Chapter of John', '1656', 'London, 1656'),
    ('A30238', 'anthony-burgess', 'Anthony Burgess', 'expository-comment-upon-2-corinthians-1', 'An Expository Comment upon the Whole First Chapter of 2 Corinthians', '1661', 'London, 1661'),
    ('A10663', 'edward-reynolds', 'Edward Reynolds', 'treatise-of-the-passions', 'A Treatise of the Passions and Faculties of the Soule of Man', '1640', 'London, 1640'),
    ('A57143', 'edward-reynolds', 'Edward Reynolds', 'israels-prayer-hosea-14', 'Israels Prayer in Time of Trouble (Explication of Hosea 14)', '1649', 'London, 1649'),
    ('A10659', 'edward-reynolds', 'Edward Reynolds', 'three-treatises', 'Three Treatises: Vanity of the Creature, Sinfulnesse of Sinne, Life of Christ', '1631', 'London, 1631'),
    ('A64619', 'james-ussher', 'James Ussher', 'annals-of-the-world', 'The Annals of the World Deduced from the Origin of Time', '1658', 'London, 1658'),
    # Burroughs, Sibbes, Goodwin, Brooks, Watson, Flavel
    ('A30572', 'jeremiah-burroughs', 'Jeremiah Burroughs', 'exposition-of-hosea', 'An Exposition of the Prophesie of Hosea', '1652', 'London, 1652'),
    ('A17286', 'jeremiah-burroughs', 'Jeremiah Burroughs', 'excellency-of-a-gracious-spirit', 'The Excellency of a Gracious Spirit (Treatise upon Numbers 14:24)', '1639', 'London, 1639'),
    ('A12186', 'richard-sibbes', 'Richard Sibbes', 'light-from-heaven', 'Light from Heaven: The Fountaine Opened, Angels Acclamations, Churches Riches, Rich Poverty', '1638', 'London, 1638'),
    ('A12185', 'richard-sibbes', 'Richard Sibbes', 'glorious-feast-of-the-gospel', 'A Glance of Heaven: A Pretious Taste of a Glorious Feast', '1638', 'London, 1638'),
    ('A12184', 'richard-sibbes', 'Richard Sibbes', 'exposition-of-philippians-3', 'An Exposition of the Third Chapter of the Epistle to the Philippians', '1639', 'London, 1639'),
    ('A60194', 'richard-sibbes', 'Richard Sibbes', 'commentary-upon-2-corinthians-1', 'A Learned Commentary or Exposition upon the First Chapter of 2 Corinthians', '1655', 'London, 1655'),
    ('A12183', 'richard-sibbes', 'Richard Sibbes', 'excellencie-of-the-gospell-above-the-law', 'The Excellencie of the Gospell above the Law', '1639', 'London, 1639'),
    ('A85434', 'thomas-goodwin', 'Thomas Goodwin', 'encouragements-to-faith', 'Encouragements to Faith', '1645', 'London, 1645'),
    ('A01894', 'thomas-goodwin', 'Thomas Goodwin', 'aggravation-of-sinne', 'Aggravation of Sinne and Sinning against Knowledge and Mercie', '1637', 'London, 1637'),
    ('A29676', 'thomas-brooks', 'Thomas Brooks', 'apples-of-gold', 'Apples of Gold for Young Men and Women, and a Crown of Glory for Old Men and Women', '1657', 'London, 1657'),
    ('A29703', 'thomas-brooks', 'Thomas Brooks', 'privie-key-of-heaven', 'The Privie Key of Heaven: Twenty Arguments for Closet-Prayer', '1665', 'London, 1665'),
    ('A29689', 'thomas-brooks', 'Thomas Brooks', 'golden-key-to-open-hidden-treasures', 'A Golden Key to Open Hidden Treasures', '1675', 'London, 1675'),
    ('A65299', 'thomas-watson', 'Thomas Watson', 'heaven-taken-by-storm', 'Heaven Taken by Storm: The Holy Violence a Christian Is to Put Forth', '1670', 'London, 1670'),
    ('A65303', 'thomas-watson', 'Thomas Watson', 'the-mischief-of-sinne', 'The Mischief of Sinne', '1671', 'London, 1671'),
    ('A65294', 'thomas-watson', 'Thomas Watson', 'duty-of-self-denial', 'The Duty of Self-Denial Briefly Opened and Urged', '1675', 'London, 1675'),
    ('A65300', 'thomas-watson', 'Thomas Watson', 'the-holy-eucharist', 'The Holy Eucharist: The Mystery of the Lords Supper Briefly Explained', '1668', 'London, 1668'),
    ('A39695', 'john-flavel', 'John Flavel', 'touchstone-of-sincerity', 'The Touchstone of Sincerity: Signs of Grace and Symptomes of Hypocrisie', '1698', 'London, 1698'),
    ('A39690', 'john-flavel', 'John Flavel', 'token-for-mourners', 'A Token for Mourners', '1674', 'London, 1674'),
    ('A39680', 'john-flavel', 'John Flavel', 'sacramental-meditations', 'Sacramental Meditations upon Divers Select Places of Scripture', '1679', 'London, 1679'),
    ('A39660', 'john-flavel', 'John Flavel', 'englands-duty', 'Englands Duty under the Present Gospel Liberty (Revelation 3:20)', '1689', 'London, 1689'),
    # Scottish Covenanters & Divines
    ('A92138', 'samuel-rutherford', 'Samuel Rutherford', 'divine-right-of-church-government', 'The Divine Right of Church-Government and Excommunication', '1646', 'London, 1646'),
    ('A92140', 'samuel-rutherford', 'Samuel Rutherford', 'free-disputation-against-pretended-liberty-of-conscience', 'A Free Disputation against Pretended Liberty of Conscience', '1649', 'London, 1649'),
    ('A92141', 'samuel-rutherford', 'Samuel Rutherford', 'influences-of-the-life-of-grace', 'Influences of the Life of Grace', '1659', 'London, 1659'),
    ('A42758', 'george-gillespie', 'George Gillespie', 'assertion-of-the-government-of-the-church-of-scotland', 'An Assertion of the Government of the Church of Scotland', '1641', 'Edinburgh, 1641'),
    ('A42771', 'george-gillespie', 'George Gillespie', 'treatise-of-miscellany-questions', 'A Treatise of Miscellany Questions', '1649', 'Edinburgh, 1649'),
    ('A42773', 'patrick-gillespie', 'Patrick Gillespie', 'ark-of-the-covenant-opened', 'The Ark of the Covenant Opened: A Treatise of the Covenant of Redemption', '1677', 'London, 1677'),
    ('A35951', 'david-dickson', 'David Dickson', 'exposition-of-all-st-pauls-epistles', 'An Exposition of All St. Pauls Epistles (with James, Peter, John, and Jude)', '1659', 'London, 1659'),
    ('A37045', 'james-durham', 'James Durham', 'heaven-upon-earth', 'Heaven upon Earth in the Serene Tranquillity of a Good Conscience', '1685', 'Edinburgh, 1685'),
    ('A52356', 'alexander-nisbet', 'Alexander Nisbet', 'exposition-upon-ecclesiastes', 'An Exposition with Practical Observations upon the Book of Ecclesiastes', '1694', 'Edinburgh, 1694'),
    ('A41197', 'james-fergusson', 'James Fergusson', 'exposition-of-galatians-and-ephesians', 'A Brief Exposition of the Epistles of Paul to the Galatians and Ephesians', '1659', 'Edinburgh, 1659'),
    ('A29748', 'john-brown-of-wamphray', 'John Brown of Wamphray', 'christ-the-way-the-truth-and-the-life', 'Christ, the Way, and the Truth, and the Life', '1677', 'Rotterdam, 1677'),
    ('A29752', 'john-brown-of-wamphray', 'John Brown of Wamphray', 'life-of-justification-opened', 'The Life of Justification Opened (Galatians 2:11)', '1695', 'Rotterdam, 1695'),
    ('A69644', 'john-brown-of-wamphray', 'John Brown of Wamphray', 'life-of-faith-in-times-of-trial', 'The Life of Faith in Times of Trial and Affliction (Hebrews 10:38)', '1679', 'Rotterdam, 1679'),
    # English Puritan Classics & Reformed Scholastic Polemics
    ('A05995', 'paul-baynes', 'Paul Baynes', 'commentarie-upon-ephesians-1', 'A Commentarie upon the First Chapter of the Epistle of Saint Paul to the Ephesians', '1618', 'London, 1618'),
    ('A17384', 'nicholas-byfield', 'Nicholas Byfield', 'commentary-upon-1-peter-2', 'A Commentary or Sermons upon the Second Chapter of the First Epistle of Saint Peter', '1623', 'London, 1623'),
    ('A16338', 'robert-bolton', 'Robert Bolton', 'comfortable-walking-with-god', 'Some Generall Directions for a Comfortable Walking with God', '1626', 'London, 1626'),
    ('A16330', 'robert-bolton', 'Robert Bolton', 'comforting-afflicted-consciences', 'Instructions for a Right Comforting Afflicted Consciences', '1631', 'London, 1631'),
    ('A20752', 'john-downame', 'John Downame', 'the-christian-warfare', 'The Christian Warfare', '1604', 'London, 1604'),
    ('A59035', 'obadiah-sedgwick', 'Obadiah Sedgwick', 'bowels-of-tender-mercy', 'The Bowels of Tender Mercy Sealed in the Everlasting Covenant', '1661', 'London, 1661'),
    ('A49244', 'christopher-love', 'Christopher Love', 'grace-truth-and-growth', 'Grace: The Truth and Growth and Different Degrees Thereof', '1652', 'London, 1652'),
    ('A64986', 'thomas-vincent', 'Thomas Vincent', 'explicatory-catechism', 'An Explicatory Catechism: An Explanation of the Assemblies Shorter Catechism', '1675', 'London, 1675'),
    ('A44666', 'john-howe', 'John Howe', 'blessednesse-of-the-righteous', 'The Blessednesse of the Righteous Discoursed from Psalm 17:15', '1668', 'London, 1668'),
    ('A33360', 'david-clarkson', 'David Clarkson', 'discourse-concerning-liturgies', 'A Discourse Concerning Liturgies', '1689', 'London, 1689'),
    ('A55306', 'edward-polhill', 'Edward Polhill', 'precious-faith', 'Precious Faith Considered in Its Nature, Working, and Growth', '1675', 'London, 1675'),
    ('A64002', 'william-twisse', 'William Twisse', 'riches-of-gods-love', 'The Riches of Gods Love unto the Vessells of Mercy', '1653', 'Oxford, 1653'),
    ('A81961', 'john-davenant', 'John Davenant', 'animadversions-on-gods-love-to-mankind', 'Animadversions upon a Treatise Intitled, Gods Love to Mankind', '1641', 'Cambridge, 1641'),
    # 18th-Century Colonial American & Scottish Evans-TCP Classics (CC0 1.0)
    ('N03831', 'jonathan-edwards', 'Jonathan Edwards', 'distinguishing-marks', 'The Distinguishing Marks of a Work of the Spirit of God', '1741', 'Boston, 1741'),
    ('N05035', 'jonathan-edwards', 'Jonathan Edwards', 'humble-inquiry-communion', 'An Humble Inquiry into the Rules of the Word of God Concerning Qualifications for Full Communion', '1749', 'Boston, 1749'),
    ('N04757', 'jonathan-edwards', 'Jonathan Edwards', 'humble-attempt-extraordinary-prayer', 'An Humble Attempt to Promote Explicit Agreement and Visible Union in Extraordinary Prayer', '1748', 'Boston, 1748'),
    ('N05272', 'jonathan-edwards', 'Jonathan Edwards', 'farewell-sermon-northampton', 'A Farewel-Sermon Preached at the First Precinct in Northampton', '1751', 'Boston, 1751'),
    ('N01223', 'cotton-mather', 'Cotton Mather', 'bonifacius-essays-to-do-good', 'Bonifacius: An Essay upon the Good, That Is to Be Devised and Designed', '1710', 'Boston, 1710'),
    ('N02338', 'cotton-mather', 'Cotton Mather', 'manuductio-ad-ministerium', 'Manuductio ad Ministerium: Directions for a Candidate of the Ministry', '1726', 'Boston, 1726'),
    ('N00755', 'thomas-doolittle', 'Thomas Doolittle', 'treatise-concerning-the-lords-supper', 'A Treatise Concerning the Lords Supper', '1700', 'Boston, 1700'),
    ('N16402', 'philip-doddridge', 'Philip Doddridge', 'rise-and-progress-of-religion-in-the-soul', 'The Rise and Progress of Religion in the Soul', '1788', 'Boston, 1788'),
    ('N23098', 'thomas-halyburton', 'Thomas Halyburton', 'memoirs-of-thomas-halyburton', 'Memoirs of the Reverend, Learned, and Pious Mr. Thomas Halyburton', '1796', 'Philadelphia, 1796'),
    ('N12065', 'john-witherspoon', 'John Witherspoon', 'dominion-of-providence-over-the-passions-of-men', 'The Dominion of Providence over the Passions of Men', '1776', 'Philadelphia, 1776'),
    ('N14926', 'isaac-watts', 'Isaac Watts', 'psalms-of-david-imitated', 'Doctor Watts’s Imitation of the Psalms of David', '1785', 'Hartford, 1785'),
]


def build_wave3(cache: Path | None, output: Path, pinned: dict | None = None) -> tuple[list[dict], list[dict]]:
    pinned_by_slug = {w['slug']: w for w in pinned['works']} if pinned else None
    manifest_rows: list[dict] = []
    catalog_rows: list[dict] = []

    def _fetch_tcp(entry: tuple) -> tuple[str, bytes]:
        tcp = entry[0]
        url = TCP_RAW.format(tcp=tcp)
        cpath = (cache / 'tcp_wave3' / f'{tcp}.xml') if cache else None
        return tcp, fetch_url(url, cpath)

    raw_by_tcp: dict[str, bytes] = {}
    with ThreadPoolExecutor(max_workers=8) as ex:
        for tcp, data in ex.map(_fetch_tcp, WAVE3_TCP_WORKS):
            raw_by_tcp[tcp] = data

    for tcp, aid, author, wid, title, year, edition in WAVE3_TCP_WORKS:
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
        print(f"  [{source_kind:8s}] {tcp:11s} {row['slug']:52s} {stats['sections']:4d} sec | {stats['words']:7d} w", flush=True)

    return manifest_rows, catalog_rows


def publish_wave3(output: Path, catalog_rows: list[dict], audit_bytes: bytes) -> str:
    """Publish verified Wave 3 TEI payloads, merged catalogs, audit receipt and tier index in one atomic HF commit."""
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
        payloads[f'audit/reformed-library-wave3-{sha256_bytes(audit_bytes)}.json'] = audit_bytes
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
                    commit_message='Reformed & Puritan library Wave 3 (120 Tier A EEBO/Evans-TCP commentaries & classics)',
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
    ap.add_argument('--registry', type=Path, default=REGISTRY_WAVE3)
    ap.add_argument('--build-registry', action='store_true')
    ap.add_argument('--publish', action='store_true')
    args = ap.parse_args()

    if args.build_registry:
        rows, _ = build_wave3(args.cache, args.output, pinned=None)
        doc = {
            'schema': 1,
            'wave': 3,
            'audit_prefix': 'reformed-library-wave3',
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
        print('Wrote Wave 3 registry:', args.registry, doc['summary'])
        return 0

    audit_bytes = args.registry.read_bytes()
    pinned = json.loads(audit_bytes)
    rows, catalog_rows = build_wave3(args.cache, args.output, pinned=pinned)
    print(f"Verified {len(rows)} Wave 3 Reformed library TEI witnesses ({sum(r['tei_bytes'] for r in rows):,} bytes, {sum(r['words'] for r in rows):,} words)")
    if args.publish:
        publish_wave3(args.output, catalog_rows, audit_bytes)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
