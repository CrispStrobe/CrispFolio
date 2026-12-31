#!/usr/bin/env python3
"""Mirror public-domain English biblical commentaries from Project Gutenberg.

    python3 tool/mirror_commentaries.py --output build/hf-crispfolio-sources

Four batches select Expositor's Bible volumes and classic expositions whose
authors died before 1956 and whose editions appeared before 1931, so the texts
are public domain in the US and EU/UK. Raw Project Gutenberg e-texts are
mirrored verbatim with the PG License retained. The snapshot with per-item
clearance is tool/commentary_works.json.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "commentary_works.json")
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"
CHECKED = "2026-12-30"

# pg, author_id, author, work_id, title, year, edition_note, rights_basis
PG = [
    (39395, "marcus-dods", "Marcus Dods", "expositors-bible-genesis",
     "The Expositor's Bible: The Book of Genesis", "19th century",
     "The Expositor's Bible: The Book of Genesis (1888); Project Gutenberg eBook #39395",
     "Marcus Dods (1834–1909) died 1909; this exposition appeared in the 19th century. Public domain in the US and EU/UK."),
    (33151, "marcus-dods", "Marcus Dods", "expositors-bible-john-vol-1",
     "The Expositor's Bible: The Gospel of St. John, Vol. I", "1891",
     "The Expositor's Bible: The Gospel of St. John, Vol. I (1891); Project Gutenberg eBook #33151",
     "Marcus Dods (1834–1909) died 1909; the volume appeared in 1891. Public domain in the US and EU/UK."),
    (33288, "marcus-dods", "Marcus Dods", "expositors-bible-john-vol-2",
     "The Expositor's Bible: The Gospel of St. John, Vol. II", "1892",
     "The Expositor's Bible: The Gospel of St. John, Vol. II (1892); Project Gutenberg eBook #33288",
     "Marcus Dods (1834–1909) died 1909; the volume appeared in 1892. Public domain in the US and EU/UK."),
    (42319, "william-garden-blaikie", "William Garden Blaikie", "expositors-bible-joshua",
     "The Expositor's Bible: The Book of Joshua", "1893",
     "The Expositor's Bible: The Book of Joshua (1893); Project Gutenberg eBook #42319",
     "William Garden Blaikie (1820–1899) died 1899; the volume appeared in 1893. Public domain in the US and EU/UK."),
    (39394, "william-garden-blaikie", "William Garden Blaikie", "expositors-bible-1-samuel",
     "The Expositor's Bible: The First Book of Samuel", "1888",
     "The Expositor's Bible: The First Book of Samuel (1888); Project Gutenberg eBook #39394",
     "William Garden Blaikie (1820–1899) died 1899; the volume appeared in 1888. Public domain in the US and EU/UK."),
    (44619, "william-garden-blaikie", "William Garden Blaikie", "expositors-bible-2-samuel",
     "The Expositor's Bible: The Second Book of Samuel", "1898",
     "The Expositor's Bible: The Second Book of Samuel (1898); Project Gutenberg eBook #44619",
     "William Garden Blaikie (1820–1899) died 1899; the volume appeared in 1898. Public domain in the US and EU/UK."),
    (33420, "george-alexander-chadwick", "George Alexander Chadwick", "expositors-bible-exodus",
     "The Expositor's Bible: The Book of Exodus", "1890",
     "The Expositor's Bible: The Book of Exodus (1890); Project Gutenberg eBook #33420",
     "George Alexander Chadwick (1840–1923) died 1923; the volume appeared in 1890. Public domain in the US and EU/UK."),
    (39196, "george-gillanders-findlay", "George Gillanders Findlay", "expositors-bible-ephesians",
     "The Expositor's Bible: The Epistle to the Ephesians", "1898",
     "The Expositor's Bible: The Epistle to the Ephesians (1898); Project Gutenberg eBook #39196",
     "George Gillanders Findlay (1849–1919) died 1919; the volume appeared in 1898. Public domain in the US and EU/UK."),
    (42645, "george-gillanders-findlay", "George Gillanders Findlay", "expositors-bible-galatians",
     "The Expositor's Bible: The Epistle to the Galatians", "1893",
     "The Expositor's Bible: The Epistle to the Galatians (1893); Project Gutenberg eBook #42645",
     "George Gillanders Findlay (1849–1919) died 1919; the volume appeared in 1893. Public domain in the US and EU/UK."),
    (44103, "frederic-william-farrar", "Frederic William Farrar", "expositors-bible-daniel",
     "The Expositor's Bible: The Book of Daniel", "1895",
     "The Expositor's Bible: The Book of Daniel (1895); Project Gutenberg eBook #44103",
     "Frederic William Farrar (1831–1903) died 1903; the volume appeared in 1895. Public domain in the US and EU/UK."),
    (42891, "frederic-william-farrar", "Frederic William Farrar", "expositors-bible-1-kings",
     "The Expositor's Bible: The First Book of Kings", "1893",
     "The Expositor's Bible: The First Book of Kings (1893); Project Gutenberg eBook #42891",
     "Frederic William Farrar (1831–1903) died 1903; the volume appeared in 1893. Public domain in the US and EU/UK."),
    (42027, "frederic-william-farrar", "Frederic William Farrar", "expositors-bible-2-kings",
     "The Expositor's Bible: The Second Book of Kings", "19th century",
     "The Expositor's Bible: The Second Book of Kings (19th century); Project Gutenberg eBook #42027",
     "Frederic William Farrar (1831–1903) died 1903; the exposition appeared in the 19th century. Public domain in the US and EU/UK."),
    (41893, "william-henry-bennett", "William Henry Bennett", "expositors-bible-jeremiah-21-52",
     "Expositor's Bible: The Book of Jeremiah, Chapters XXI.-LII.", "1895",
     "The Expositor's Bible: The Book of Jeremiah, Chapters XXI.-LII. (1895); Project Gutenberg eBook #41893",
     "William Henry Bennett (1855–1920) died 1920; the volume appeared in 1895. Public domain in the US and EU/UK."),
    (40235, "william-henry-bennett", "William Henry Bennett", "expositors-bible-chronicles",
     "The Expositor's Bible: The Books of Chronicles", "19th century",
     "The Expositor's Bible: The Books of Chronicles (19th century); Project Gutenberg eBook #40235",
     "William Henry Bennett (1855–1920) died 1920; the exposition appeared in the 19th century. Public domain in the US and EU/UK."),
    (42601, "charles-james-ball", "Charles James Ball", "expositors-bible-jeremiah",
     "The Expositor's Bible: The Prophecies of Jeremiah", "1890",
     "The Expositor's Bible: The Prophecies of Jeremiah (1890); Project Gutenberg eBook #42601",
     "Charles James Ball (1851–1924) died 1924; the volume appeared in 1890. Public domain in the US and EU/UK."),
    (39913, "samuel-cox", "Samuel Cox", "expositors-bible-ecclesiastes",
     "Expositor's Bible: The Book of Ecclesiastes", "1890",
     "The Expositor's Bible: The Book of Ecclesiastes (1890); Project Gutenberg eBook #39913",
     "Samuel Cox (1826–1893) died 1893; the volume appeared in 1890. Public domain in the US and EU/UK."),
    (42753, "james-denney", "James Denney", "expositors-bible-thessalonians",
     "The Expositor's Bible: The Epistles to the Thessalonians", "19th century",
     "The Expositor's Bible: The Epistles to the Thessalonians (19th century); Project Gutenberg eBook #42753",
     "James Denney (1856–1917) died 1917; the exposition appeared in the 19th century. Public domain in the US and EU/UK."),
    (32968, "thomas-charles-edwards", "Thomas Charles Edwards", "expositors-bible-hebrews",
     "The Expositor's Bible: The Epistle to the Hebrews", "1904",
     "The Expositor's Bible: The Epistle to the Hebrews (1904); Project Gutenberg eBook #32968",
     "Thomas Charles Edwards (1837–1900) died 1900; the volume appeared in 1904. Public domain in the US and EU/UK."),
    (40811, "john-monro-gibson", "John Monro Gibson", "expositors-bible-matthew",
     "Expositor's Bible: The Gospel of Matthew", "1890",
     "The Expositor's Bible: The Gospel of Matthew (1890); Project Gutenberg eBook #40811",
     "John Monro Gibson (1838–1921) died 1921; the volume appeared in 1890. Public domain in the US and EU/UK."),
    (39856, "henry-burton", "Henry Burton", "expositors-bible-luke",
     "Expositor's Bible: The Gospel of St Luke", "19th century",
     "The Expositor's Bible: The Gospel of St Luke (19th century); Project Gutenberg eBook #39856",
     "Henry Burton (1840–1930) died 1930; the exposition appeared in the 19th century. Public domain in the US and EU/UK."),
    (32016, "charles-gore", "Charles Gore", "gore-ephesians",
     "St. Paul's Epistle to the Ephesians: A Practical Exposition", "1902",
     "St. Paul's Epistle to the Ephesians: A Practical Exposition (1902); Project Gutenberg eBook #32016",
     "Charles Gore (1853–1932) died 1932; the exposition appeared in 1902. Public domain in the US and EU/UK."),
    (32673, "charles-gore", "Charles Gore", "gore-romans-vol-1",
     "St. Paul's Epistle to the Romans: A Practical Exposition. Vol. I", "1902",
     "St. Paul's Epistle to the Romans: A Practical Exposition, Vol. I (1902); Project Gutenberg eBook #32673",
     "Charles Gore (1853–1932) died 1932; the volume appeared in 1902. Public domain in the US and EU/UK."),
    (32674, "charles-gore", "Charles Gore", "gore-romans-vol-2",
     "St. Paul's Epistle to the Romans: A Practical Exposition. Vol. II", "1901",
     "St. Paul's Epistle to the Romans: A Practical Exposition, Vol. II (1901); Project Gutenberg eBook #32674",
     "Charles Gore (1853–1932) died 1932; the volume appeared in 1901. Public domain in the US and EU/UK."),
    (57722, "charles-gore", "Charles Gore", "gore-sermon-on-the-mount",
     "The Sermon on the Mount: A Practical Exposition", "1912",
     "The Sermon on the Mount: A Practical Exposition (1912); Project Gutenberg eBook #57722",
     "Charles Gore (1853–1932) died 1932; the exposition appeared in 1912. Public domain in the US and EU/UK."),
    (75543, "lyman-abbott", "Lyman Abbott", "abbott-gospel-of-john",
     "An Illustrated Commentary on the Gospel According to St. John", "1879",
     "An Illustrated Commentary on the Gospel According to St. John (1879); Project Gutenberg eBook #75543",
     "Lyman Abbott (1835–1922) died 1922; the commentary appeared in 1879. Public domain in the US and EU/UK."),
    (72761, "thomas-pelham-dale", "Thomas Pelham Dale", "dale-ecclesiastes",
     "A Commentary on Ecclesiastes", "1873",
     "A Commentary on Ecclesiastes (1873); Project Gutenberg eBook #72761",
     "Thomas Pelham Dale (1821–1892) died 1892; the commentary appeared in 1873. Public domain in the US and EU/UK."),
    (17273, "john-boys", "John Boys", "boys-last-psalme-1615",
     "An Exposition of the Last Psalme", "1615",
     "An Exposition of the Last Psalme (1615); Project Gutenberg eBook #17273",
     "John Boys (1571–1625) died 1625; the exposition appeared in 1615. Public domain in the US and EU/UK."),
    (40775, "william-alexander", "William Alexander", "alexander-epistles-of-st-john",
     "Expositor's Bible: The Epistles of St. John", "1896",
     "The Expositor's Bible: The Epistles of St. John (1896); Project Gutenberg eBook #40775",
     "William Alexander (1824–1911), Archbishop of Armagh, died 1911; the volume appeared in 1896. Public domain in the US and EU/UK."),
    (37345, "alexander-maclaren", "Alexander Maclaren", "maclaren-colossians-philemon",
     "The Expositor's Bible: The Epistles of St. Paul to the Colossians and Philemon", "1902",
     "The Expositor's Bible: The Epistles of St. Paul to the Colossians and Philemon (1902); Project Gutenberg eBook #37345",
     "Alexander Maclaren (1826–1910) died 1910; the volume appeared in 1902. Public domain in the US and EU/UK."),
    (44027, "alexander-maclaren", "Alexander Maclaren", "maclaren-psalms-vol-3",
     "The Expositor's Bible: The Psalms, Vol. 3", "1894",
     "The Expositor's Bible: The Psalms, Vol. 3 (1894); Project Gutenberg eBook #44027",
     "Alexander Maclaren (1826–1910) died 1910; the volume appeared in 1894. Public domain in the US and EU/UK."),
    (42189, 'robert-forman-horton', 'Robert Forman Horton', 'the-expositor-s-bible-the-book-of-proverbs-42189', "The Expositor's Bible: The Book of Proverbs", '1891', "The Expositor's Bible: The Book of Proverbs (1891); Project Gutenberg eBook #42189", 'Robert Forman Horton (1855–1934) died 1934; this exposition appeared in 1891. Public domain in the US and EU/UK.'),
    (42334, 'samuel-henry-kellogg', 'Samuel Henry Kellogg', 'the-expositor-s-bible-the-book-of-leviticus-42334', "The Expositor's Bible: The Book of Leviticus", '1906', "The Expositor's Bible: The Book of Leviticus (1906); Project Gutenberg eBook #42334", 'Samuel Henry Kellogg (1839–1899) died 1899; this exposition appeared in 1906. Public domain in the US and EU/UK.'),
    (65247, 'george-frederick-maclear', 'George Frederick Maclear', 'a-class-book-of-new-testament-history-65247', 'A Class-Book of New Testament History', '1866', 'A Class-Book of New Testament History (1866); Project Gutenberg eBook #65247', 'George Frederick Maclear (1833–1902) died 1902; this exposition appeared in 1866. Public domain in the US and EU/UK.'),
    (63528, 'george-frederick-maclear', 'George Frederick Maclear', 'a-class-book-of-old-testament-history-63528', 'A Class-Book of Old Testament History', '1894', 'A Class-Book of Old Testament History (1894); Project Gutenberg eBook #63528', 'George Frederick Maclear (1833–1902) died 1902; this exposition appeared in 1894. Public domain in the US and EU/UK.'),
    (41362, 'frederick-denison-maurice', 'Frederick Denison Maurice', 'the-gospel-of-st-john-a-series-of-discourses-41362', 'The Gospel of St. John: A Series of Discourses', '1882', 'The Gospel of St. John: A Series of Discourses (1882); Project Gutenberg eBook #41362', 'Frederick Denison Maurice (1805–1872) died 1872; this exposition appeared in 1882. Public domain in the US and EU/UK.'),
    (22376, 'frederick-brotherton-meyer', 'Frederick Brotherton Meyer', 'love-to-the-uttermost-expositions-of-john-xiiixxi-22376', 'Love to the Uttermost: Expositions of John XIII–XXI', '1899', 'Love to the Uttermost: Expositions of John XIII–XXI (1899); Project Gutenberg eBook #22376', 'Frederick Brotherton Meyer (1847–1929) died 1929; this exposition appeared in 1899. Public domain in the US and EU/UK.'),
    (42251, 'william-milligan', 'William Milligan', 'the-expositor-s-bible-the-book-of-revelation-42251', "The Expositor's Bible: The Book of Revelation", '19th century', "The Expositor's Bible: The Book of Revelation (19th century); Project Gutenberg eBook #42251", 'William Milligan (1821–1893) died 1893; this exposition appeared in the 19th century. Public domain in the US and EU/UK.'),
    (25221, 'handley-carr-glyn-moule', 'Handley Carr Glyn Moule', 'philippian-studies-lessons-in-faith-and-love-from-st-25221', "Philippian Studies: Lessons in Faith and Love from St. Paul's Epistle to the Philippians", '1900', "Philippian Studies: Lessons in Faith and Love from St. Paul's Epistle to the Philippians (1900); Project Gutenberg eBook #25221", 'Handley Carr Glyn Moule (1841–1920) died 1920; this exposition appeared in 1900. Public domain in the US and EU/UK.'),
    (39628, 'alfred-plummer', 'Alfred Plummer', 'the-expositor-s-bible-the-pastoral-epistles-39628', "The Expositor's Bible: The Pastoral Epistles", '1888', "The Expositor's Bible: The Pastoral Epistles (1888); Project Gutenberg eBook #39628", 'Alfred Plummer (1841–1926) died 1926; this exposition appeared in 1888. Public domain in the US and EU/UK.'),
    (39788, 'robert-rainy', 'Robert Rainy', 'the-expositor-s-bible-the-epistle-to-the-philippians-39788', "The Expositor's Bible: The Epistle to the Philippians", '1900', "The Expositor's Bible: The Epistle to the Philippians (1900); Project Gutenberg eBook #39788", 'Robert Rainy (1826–1906) died 1906; this exposition appeared in 1900. Public domain in the US and EU/UK.'),
    (46975, 'john-skinner', 'John Skinner', 'the-expositor-s-bible-the-book-of-ezekiel-46975', "The Expositor's Bible: The Book of Ezekiel", '1895', "The Expositor's Bible: The Book of Ezekiel (1895); Project Gutenberg eBook #46975", 'John Skinner (1851–1925) died 1925; this exposition appeared in 1895. Public domain in the US and EU/UK.'),
    (39767, 'george-adam-smith', 'George Adam Smith', 'the-expositor-s-bible-the-book-of-isaiah-volume-1-of-39767', "The Expositor's Bible: The Book of Isaiah, Volume 1 (of 2)", '1910', "The Expositor's Bible: The Book of Isaiah, Volume 1 (of 2) (1910); Project Gutenberg eBook #39767", 'George Adam Smith (1856–1942) died 1942; this exposition appeared in 1910. Public domain in the US and EU/UK.'),
    (43672, 'george-adam-smith', 'George Adam Smith', 'the-expositor-s-bible-the-book-of-isaiah-volume-2-of-43672', "The Expositor's Bible: The Book of Isaiah, Volume 2 (of 2)", '1890', "The Expositor's Bible: The Book of Isaiah, Volume 2 (of 2) (1890); Project Gutenberg eBook #43672", 'George Adam Smith (1856–1942) died 1942; this exposition appeared in 1890. Public domain in the US and EU/UK.'),
    (43847, 'george-adam-smith', 'George Adam Smith', 'the-expositor-s-bible-the-book-of-the-twelve-prophet-43847', "The Expositor's Bible: The Book of the Twelve Prophets, Vol. 1", '1906', "The Expositor's Bible: The Book of the Twelve Prophets, Vol. 1 (1906); Project Gutenberg eBook #43847", 'George Adam Smith (1856–1942) died 1942; this exposition appeared in 1906. Public domain in the US and EU/UK.'),
    (50747, 'george-adam-smith', 'George Adam Smith', 'the-expositor-s-bible-the-book-of-the-twelve-prophet-50747', "The Expositor's Bible: The Book of the Twelve Prophets, Vol. 2", '1898', "The Expositor's Bible: The Book of the Twelve Prophets, Vol. 2 (1898); Project Gutenberg eBook #50747", 'George Adam Smith (1856–1942) died 1942; this exposition appeared in 1898. Public domain in the US and EU/UK.'),
    (42258, 'george-thomas-stokes', 'George Thomas Stokes', 'the-expositor-s-bible-the-acts-of-the-apostles-vol-1-42258', "The Expositor's Bible: The Acts of the Apostles, Vol. 1", '1891', "The Expositor's Bible: The Acts of the Apostles, Vol. 1 (1891); Project Gutenberg eBook #42258", 'George Thomas Stokes (1843–1898) died 1898; this exposition appeared in 1891. Public domain in the US and EU/UK.'),
    (42303, 'george-thomas-stokes', 'George Thomas Stokes', 'the-expositor-s-bible-the-acts-of-the-apostles-vol-2-42303', "The Expositor's Bible: The Acts of the Apostles, Vol. 2", '1892', "The Expositor's Bible: The Acts of the Apostles, Vol. 2 (1892); Project Gutenberg eBook #42303", 'George Thomas Stokes (1843–1898) died 1898; this exposition appeared in 1892. Public domain in the US and EU/UK.'),
    (40470, 'robert-alexander-watson', 'Robert Alexander Watson', 'expositor-s-bible-the-book-of-job-40470', "Expositor's Bible: The Book of Job", '1900', "Expositor's Bible: The Book of Job (1900); Project Gutenberg eBook #40470", 'Robert Alexander Watson (1845–1921) died 1921; this exposition appeared in 1900. Public domain in the US and EU/UK.'),
    (39727, 'robert-alexander-watson', 'Robert Alexander Watson', 'the-expositor-s-bible-judges-and-ruth-39727', "The Expositor's Bible: Judges and Ruth", '1900', "The Expositor's Bible: Judges and Ruth (1900); Project Gutenberg eBook #39727", 'Robert Alexander Watson (1845–1921) died 1921; this exposition appeared in 1900. Public domain in the US and EU/UK.'),
    (42639, 'robert-alexander-watson', 'Robert Alexander Watson', 'the-expositor-s-bible-the-book-of-numbers-42639', "The Expositor's Bible: The Book of Numbers", '19th century', "The Expositor's Bible: The Book of Numbers (19th century); Project Gutenberg eBook #42639", 'Robert Alexander Watson (1845–1921) died 1921; this exposition appeared in the 19th century. Public domain in the US and EU/UK.'),
    (50857, 'joseph-barber-lightfoot', 'Joseph Barber Lightfoot', 'st-paul-s-epistles-to-the-colossians-and-to-philemon-50857', "St. Paul's Epistles to the Colossians and to Philemon", '1875', "St. Paul's Epistles to the Colossians and to Philemon (1875); Project Gutenberg eBook #50857", 'Joseph Barber Lightfoot (1828–1889) died 1889; this exposition appeared in 1875. Public domain in the US and EU/UK.'),
    (16878, 'isaac-newton', 'Isaac Newton', 'observations-upon-the-prophecies-of-daniel-and-the-a-16878', 'Observations upon the Prophecies of Daniel, and the Apocalypse of St. John', '1733', 'Observations upon the Prophecies of Daniel, and the Apocalypse of St. John (1733); Project Gutenberg eBook #16878', 'Isaac Newton (1643–1727) died 1727; this exposition appeared in 1733. Public domain in the US and EU/UK.'),
    (24890, 'william-tyndale', 'William Tyndale', 'the-prophete-ionas-with-an-introduccion-24890', 'The Prophete Ionas with an Introduccion', '1531', 'The Prophete Ionas with an Introduccion (1531); Project Gutenberg eBook #24890', 'William Tyndale (1494–1536) died 1536; this exposition appeared in 1531. Public domain in the US and EU/UK.'),
    (4732, 'julius-wellhausen', 'Julius Wellhausen', 'prolegomena-to-the-history-of-israel-4732', 'Prolegomena to the History of Israel', '1885', 'Prolegomena to the History of Israel (1885); Project Gutenberg eBook #4732', 'Julius Wellhausen (1844–1918) died 1918; this exposition appeared in 1885. Public domain in the US and EU/UK.'),
    (79727, 'charles-haddon-spurgeon', 'Charles Haddon Spurgeon', 'the-treasury-of-david-volume-2-psalms-2757-79727', 'The Treasury of David, Volume 2 (Psalms 27–57)', '1872', 'The Treasury of David, Volume 2 (Psalms 27–57) (1872); Project Gutenberg eBook #79727', 'Charles Haddon Spurgeon (1834–1892) died 1892; this exposition appeared in 1872. Public domain in the US and EU/UK.'),
    (24674, 'alexander-maclaren', 'Alexander Maclaren', 'expositions-of-holy-scripture-ephesians-24674', 'Expositions of Holy Scripture: Ephesians', '1909', 'Expositions of Holy Scripture: Ephesians (1909); Project Gutenberg eBook #24674', 'Alexander Maclaren (1826–1910) died 1910; this exposition appeared in 1909. Public domain in the US and EU/UK.'),
    (8381, 'alexander-maclaren', 'Alexander Maclaren', 'expositions-of-holy-scripture-st-john-chaps-xvxxi-8381', 'Expositions of Holy Scripture: St. John, Chaps. XV–XXI', '19th century', 'Expositions of Holy Scripture: St. John, Chaps. XV–XXI (19th century); Project Gutenberg eBook #8381', 'Alexander Maclaren (1826–1910) died 1910; this exposition appeared in the 19th century. Public domain in the US and EU/UK.'),
    (42445, 'alexander-maclaren', 'Alexander Maclaren', 'the-expositor-s-bible-the-psalms-vol-1-42445', "The Expositor's Bible: The Psalms, Vol. 1", '19th century', "The Expositor's Bible: The Psalms, Vol. 1 (19th century); Project Gutenberg eBook #42445", 'Alexander Maclaren (1826–1910) died 1910; this exposition appeared in the 19th century. Public domain in the US and EU/UK.'),
    (42488, 'alexander-maclaren', 'Alexander Maclaren', 'the-expositor-s-bible-the-psalms-vol-2-42488', "The Expositor's Bible: The Psalms, Vol. 2", '19th century', "The Expositor's Bible: The Psalms, Vol. 2 (19th century); Project Gutenberg eBook #42488", 'Alexander Maclaren (1826–1910) died 1910; this exposition appeared in the 19th century. Public domain in the US and EU/UK.'),
    (46337, 'joseph-macrory', 'Joseph MacRory', 'the-gospel-of-st-john-46337', 'The Gospel of St. John', '1897', 'The Gospel of St. John (1897); Project Gutenberg eBook #46337', 'Joseph MacRory (1861–1945) died 1945; this exposition appeared in 1897. Public domain in the US and EU/UK.'),
    (41571, 'charles-henry-mackintosh', 'Charles Henry Mackintosh', 'notes-on-the-book-of-deuteronomy-volume-i-41571', 'Notes on the Book of Deuteronomy, Volume I', '1880', 'Notes on the Book of Deuteronomy, Volume I (1880); Project Gutenberg eBook #41571', 'Charles Henry Mackintosh (1820–1896) died 1896; this exposition appeared in 1880. Public domain in the US and EU/UK.'),
    (41584, 'charles-henry-mackintosh', 'Charles Henry Mackintosh', 'notes-on-the-book-of-deuteronomy-volume-ii-41584', 'Notes on the Book of Deuteronomy, Volume II', '1880', 'Notes on the Book of Deuteronomy, Volume II (1880); Project Gutenberg eBook #41584', 'Charles Henry Mackintosh (1820–1896) died 1896; this exposition appeared in 1880. Public domain in the US and EU/UK.'),
    (40596, 'charles-henry-mackintosh', 'Charles Henry Mackintosh', 'notes-on-the-book-of-exodus-40596', 'Notes on the Book of Exodus', '1858', 'Notes on the Book of Exodus (1858); Project Gutenberg eBook #40596', 'Charles Henry Mackintosh (1820–1896) died 1896; this exposition appeared in 1858. Public domain in the US and EU/UK.'),
    (37915, 'charles-henry-mackintosh', 'Charles Henry Mackintosh', 'notes-on-the-book-of-genesis-37915', 'Notes on the Book of Genesis', '1863', 'Notes on the Book of Genesis (1863); Project Gutenberg eBook #37915', 'Charles Henry Mackintosh (1820–1896) died 1896; this exposition appeared in 1863. Public domain in the US and EU/UK.'),
    (40610, 'charles-henry-mackintosh', 'Charles Henry Mackintosh', 'notes-on-the-book-of-leviticus-40610', 'Notes on the Book of Leviticus', '1860', 'Notes on the Book of Leviticus (1860); Project Gutenberg eBook #40610', 'Charles Henry Mackintosh (1820–1896) died 1896; this exposition appeared in 1860. Public domain in the US and EU/UK.'),
    (76552, 'charles-henry-mackintosh', 'Charles Henry Mackintosh', 'notes-on-the-book-of-numbers-76552', 'Notes on the Book of Numbers', '1869', 'Notes on the Book of Numbers (1869); Project Gutenberg eBook #76552', 'Charles Henry Mackintosh (1820–1896) died 1896; this exposition appeared in 1869. Public domain in the US and EU/UK.'),
    (48193, 'martin-luther', 'Martin Luther', 'commentary-on-genesis-vol-1-luther-on-the-creation-48193', 'Commentary on Genesis, Vol. 1: Luther on the Creation', '1904', 'Commentary on Genesis, Vol. 1: Luther on the Creation (1904); Project Gutenberg eBook #48193', 'Martin Luther (1483–1546) died 1546; the English translation is by John Nicholas Lenker (1858–1929), and this volume appeared in 1904. Public domain in the US and EU/UK.'),
    (27978, 'martin-luther', 'Martin Luther', 'commentary-on-genesis-vol-2-luther-on-sin-and-the-27978', 'Commentary on Genesis, Vol. 2: Luther on Sin and the Flood', '1910', 'Commentary on Genesis, Vol. 2: Luther on Sin and the Flood (1910); Project Gutenberg eBook #27978', 'Martin Luther (1483–1546) died 1546; the English translation is by John Nicholas Lenker (1858–1929), and this volume appeared in 1910. Public domain in the US and EU/UK.'),
    (43685, 'john-gresham-machen', 'John Gresham Machen', 'the-literature-and-history-of-new-testament-times-43685', 'The Literature and History of New Testament Times', '1915', 'The Literature and History of New Testament Times (1915); Project Gutenberg eBook #43685', 'John Gresham Machen (1881–1937) died 1937; this exposition appeared in 1915. Public domain in the US and EU/UK.'),
    (43070, 'george-aaron-barton', 'George Aaron Barton', 'archology-and-the-bible-43070', 'Archæology and the Bible', '1916', 'Archæology and the Bible (1916); Project Gutenberg eBook #43070', 'George Aaron Barton (1859–1942) died 1942; this exposition appeared in 1916. Public domain in the US and EU/UK.'),
    (65866, 'thomas-kelly-cheyne', 'Thomas Kelly Cheyne', 'job-and-solomon-or-the-wisdom-of-the-old-testament-65866', 'Job and Solomon: Or, The Wisdom of the Old Testament', '1887', 'Job and Solomon: Or, The Wisdom of the Old Testament (1887); Project Gutenberg eBook #65866', 'Thomas Kelly Cheyne (1841–1915) died 1915; this exposition appeared in 1887. Public domain in the US and EU/UK.'),
    (41115, 'moncure-daniel-conway', 'Moncure Daniel Conway', 'solomon-and-solomonic-literature-41115', 'Solomon and Solomonic Literature', '1899', 'Solomon and Solomonic Literature (1899); Project Gutenberg eBook #41115', 'Moncure Daniel Conway (1832–1907) died 1907; this exposition appeared in 1899. Public domain in the US and EU/UK.'),
    (61241, 'henry-cowles', 'Henry Cowles', 'the-pentateuch-in-its-progressive-revelations-of-g-61241', 'The Pentateuch, in Its Progressive Revelations of God to Men', '1874', 'The Pentateuch, in Its Progressive Revelations of God to Men (1874); Project Gutenberg eBook #61241', 'Henry Cowles (1803–1881) died 1881; this exposition appeared in 1874. Public domain in the US and EU/UK.'),
    (75434, 'william-oscar-emil-oesterley', 'William Oscar Emil Oesterley', 'the-books-of-the-apocrypha-their-origin-teaching-a-75434', 'The Books of the Apocrypha: Their Origin, Teaching and Contents', '1914', 'The Books of the Apocrypha: Their Origin, Teaching and Contents (1914); Project Gutenberg eBook #75434', 'William Oscar Emil Oesterley (1866–1950) died 1950; this exposition appeared in 1914. Public domain in the US and EU/UK.'),
    (41602, 'jesse-lyman-hurlbut', 'Jesse Lyman Hurlbut', 'outline-studies-in-the-new-testament-for-bible-tea-41602', 'Outline Studies in the New Testament for Bible Teachers', '1906', 'Outline Studies in the New Testament for Bible Teachers (1906); Project Gutenberg eBook #41602', 'Jesse Lyman Hurlbut (1843–1930) died 1930; this exposition appeared in 1906. Public domain in the US and EU/UK.'),
    (39014, 'jesse-lyman-hurlbut', 'Jesse Lyman Hurlbut', 'outline-studies-in-the-old-testament-for-bible-tea-39014', 'Outline Studies in the Old Testament for Bible Teachers', '1905', 'Outline Studies in the Old Testament for Bible Teachers (1905); Project Gutenberg eBook #39014', 'Jesse Lyman Hurlbut (1843–1930) died 1930; this exposition appeared in 1905. Public domain in the US and EU/UK.'),
    (36444, 'jesse-lyman-hurlbut', 'Jesse Lyman Hurlbut', 'studies-in-old-testament-history-36444', 'Studies in Old Testament History', '1890', 'Studies in Old Testament History (1890); Project Gutenberg eBook #36444', 'Jesse Lyman Hurlbut (1843–1930) died 1930; this exposition appeared in 1890. Public domain in the US and EU/UK.'),
    (49708, 'george-hodges', 'George Hodges', 'the-garden-of-eden-stories-from-the-first-nine-boo-49708', 'The Garden of Eden: Stories from the First Nine Books of the Old Testament', '1909', 'The Garden of Eden: Stories from the First Nine Books of the Old Testament (1909); Project Gutenberg eBook #49708', 'George Hodges (1856–1919) died 1919; this exposition appeared in 1909. Public domain in the US and EU/UK.'),
    (15185, 'samuel-dickey-gordon', 'Samuel Dickey Gordon', 'quiet-talks-on-john-s-gospel-15185', "Quiet Talks on John's Gospel", '1915', "Quiet Talks on John's Gospel (1915); Project Gutenberg eBook #15185", 'Samuel Dickey Gordon (1859–1936) died 1936; this exposition appeared in 1915. Public domain in the US and EU/UK.'),
    (22459, 'leighton-pullan', 'Leighton Pullan', 'the-books-of-the-new-testament-22459', 'The Books of the New Testament', '1912', 'The Books of the New Testament (1912); Project Gutenberg eBook #22459', 'Leighton Pullan (1865–1940) died 1940; this exposition appeared in 1912. Public domain in the US and EU/UK.'),
    (36264, 'archibald-thomas-robertson', 'Archibald Thomas Robertson', 'a-harmony-of-the-gospels-for-students-of-the-life-36264', 'A Harmony of the Gospels for Students of the Life of Christ', '1922', 'A Harmony of the Gospels for Students of the Life of Christ (1922); Project Gutenberg eBook #36264', 'Archibald Thomas Robertson (1863–1934) died 1934; this exposition appeared in 1922. Public domain in the US and EU/UK.'),
    (28536, 'edward-walter-maunder', 'Edward Walter Maunder', 'the-astronomy-of-the-bible-28536', 'The Astronomy of the Bible', '1908', 'The Astronomy of the Bible (1908); Project Gutenberg eBook #28536', 'Edward Walter Maunder (1851–1928) died 1928; this exposition appeared in 1908. Public domain in the US and EU/UK.'),
    (38732, 'theophilus-goldridge-pinches', 'Theophilus Goldridge Pinches', 'the-old-testament-in-the-light-of-the-historical-r-38732', 'The Old Testament in the Light of the Historical Records and Legends of Assyria and Babylonia', '1908', 'The Old Testament in the Light of the Historical Records and Legends of Assyria and Babylonia (1908); Project Gutenberg eBook #38732', 'Theophilus Goldridge Pinches (1856–1934) died 1934; this exposition appeared in 1908. Public domain in the US and EU/UK.'),
    (27351, 'george-adam-smith', 'George Adam Smith', 'jeremiah-being-the-baird-lecture-for-1922-27351', 'Jeremiah: Being the Baird Lecture for 1922', '1924', 'Jeremiah: Being the Baird Lecture for 1922 (1924); Project Gutenberg eBook #27351', 'George Adam Smith (1856–1942) died 1942; this exposition appeared in 1924. Public domain in the US and EU/UK.'),
    (60559, 'george-smith', 'George Smith', 'the-chaldean-account-of-genesis-60559', 'The Chaldean Account of Genesis', '1881', 'The Chaldean Account of Genesis (1881); Project Gutenberg eBook #60559', 'George Smith (1840–1876) died 1876; this exposition appeared in 1881. Public domain in the US and EU/UK.'),
    (9880, 'elizabeth-cady-stanton', 'Elizabeth Cady Stanton', 'the-womans-bible-9880', 'The Woman’s Bible', '1898', 'The Woman’s Bible (1898); Project Gutenberg eBook #9880', 'Elizabeth Cady Stanton (1815–1902) died 1902; this exposition appeared in 1898. Public domain in the US and EU/UK.'),
    (26172, 'james-hudson-taylor', 'James Hudson Taylor', 'union-and-communion-26172', 'Union and Communion', '1893', 'Union and Communion (1893); Project Gutenberg eBook #26172', 'James Hudson Taylor (1832–1905) died 1905; this exposition appeared in 1893. Public domain in the US and EU/UK.'),
    (39288, 'benjamin-wisner-bacon', 'Benjamin Wisner Bacon', 'the-making-of-the-new-testament-39288', 'The Making of the New Testament', '1912', 'The Making of the New Testament (1912); Project Gutenberg eBook #39288', 'Benjamin Wisner Bacon (1860–1932) died 1932; this exposition appeared in 1912. Public domain in the US and EU/UK.'),
    (74370, 'a-l-o-e', 'A. L. O. E. (Charlotte Maria Tucker)', 'house-beautiful-or-the-bible-museum-74370', 'House Beautiful; or, The Bible Museum', '1868', 'House Beautiful; or, The Bible Museum (1868); Project Gutenberg eBook #74370', 'A. L. O. E. (Charlotte Maria Tucker) (1821–1893) died 1893; this exposition appeared in 1868. Public domain in the US and EU/UK.'),
    (36216, 'arno-clemens-gaebelein', 'Arno Clemens Gaebelein', 'studies-in-zechariah-36216', 'Studies in Zechariah', '1911', 'Studies in Zechariah (1911); Project Gutenberg eBook #36216', 'Arno Clemens Gaebelein (1861–1945) died 1945; this exposition appeared in 1911. Public domain in the US and EU/UK.'),
    (46050, 'claude-hermann-walter-johns', 'Claude Hermann Walter Johns', 'the-relations-between-the-laws-of-babylonia-and-th-46050', 'The Relations between the Laws of Babylonia and the Laws of the Hebrew Peoples', '1914', 'The Relations between the Laws of Babylonia and the Laws of the Hebrew Peoples (1914); Project Gutenberg eBook #46050', 'Claude Hermann Walter Johns (1857–1920) died 1920; this exposition appeared in 1914. Public domain in the US and EU/UK.'),
    (66884, 'william-king-tweedie', 'William King Tweedie', 'joseph-and-his-brethren-66884', 'Joseph and His Brethren', '1872', 'Joseph and His Brethren (1872); Project Gutenberg eBook #66884', 'William King Tweedie (1803–1863) died 1863; this exposition appeared in 1872. Public domain in the US and EU/UK.'),
    (42360, 'john-ross-macduff', 'John Ross Macduff', 'the-hart-and-the-water-brooks-a-practical-expositi-42360', 'The Hart and the Water-Brooks: A Practical Exposition of the Forty-Second Psalm', '1860', 'The Hart and the Water-Brooks: A Practical Exposition of the Forty-Second Psalm (1860); Project Gutenberg eBook #42360', 'John Ross Macduff (1818–1895) died 1895; this exposition appeared in 1860. Public domain in the US and EU/UK.'),
    (36857, 'arno-clemens-gaebelein', 'Arno Clemens Gaebelein', 'the-prophet-ezekiel-an-analytical-exposition-36857', 'The Prophet Ezekiel - An Analytical Exposition', '1918', 'The Prophet Ezekiel - An Analytical Exposition (1918); Project Gutenberg eBook #36857', 'Arno Clemens Gaebelein (1861–1945) died 1945; this exposition appeared in 1918. Public domain in the US and EU/UK.'),
    (49045, 'andrew-harper', 'Andrew Harper', 'the-expositor-s-bible-the-book-of-deuteronomy-49045', "The Expositor's Bible - The Book of Deuteronomy", '1895', "The Expositor's Bible - The Book of Deuteronomy (1895); Project Gutenberg eBook #49045", "Andrew Harper (1844–1936) died 1936; this Expositor's Bible volume appeared in 1895, edited by W. Robertson Nicoll (1851–1923). Public domain in the US and EU/UK."),
    (39967, 'carl-safford-patton', 'Carl Safford Patton', 'sources-of-the-synoptic-gospels-39967', 'Sources of the Synoptic Gospels', '1915', 'Sources of the Synoptic Gospels (1915); Project Gutenberg eBook #39967', 'Carl Safford Patton (1866–1939) died 1939; this exposition appeared in 1915. Public domain in the US and EU/UK.'),
    (79498, 'ellen-gould-white', 'Ellen Gould White', 'the-story-of-patriarchs-and-prophets-the-conflict-of-79498', 'The story of patriarchs and prophets - The conflict of the ages illustrated in the lives of holy men of old', '1890', 'The story of patriarchs and prophets - The conflict of the ages illustrated in the lives of holy men of old (1890); Project Gutenberg eBook #79498', 'Ellen Gould White (1827–1915) died 1915; this exposition appeared in 1890. Public domain in the US and EU/UK.'),
    (8193, 'emile-joseph-dillon', 'Emile Joseph Dillon', 'the-sceptics-of-the-old-testament-job-koheleth-agur-8193', 'The Sceptics of the Old Testament - Job - Koheleth - Agur', '1895', 'The Sceptics of the Old Testament - Job - Koheleth - Agur (1895); Project Gutenberg eBook #8193', 'Emile Joseph Dillon (1855–1933) died 1933; this exposition appeared in 1895. Public domain in the US and EU/UK.'),
    (13353, 'george-adam-smith', 'George Adam Smith', 'four-psalms-xxiii-xxxvi-lii-cxxi-13353', 'Four Psalms XXIII. XXXVI. LII. CXXI', '19th century', 'Four Psalms XXIII. XXXVI. LII. CXXI (19th century); Project Gutenberg eBook #13353', 'George Adam Smith (1856–1942) died 1942; this exposition appeared in the 19th century. Public domain in the US and EU/UK.'),
    (40173, 'george-foot-moore', 'George Foot Moore', 'the-literature-of-the-old-testament-40173', 'The Literature of the Old Testament', '20th century', 'The Literature of the Old Testament (20th century); Project Gutenberg eBook #40173', 'George Foot Moore (1851–1931) died 1931; this exposition appeared in the 20th century before 1931. Public domain in the US and EU/UK.'),
    (43533, 'james-oscar-boyd', 'James Oscar Boyd', 'a-brief-bible-history-43533', 'A Brief Bible History', '1922', 'A Brief Bible History (1922); Project Gutenberg eBook #43533', 'James Oscar Boyd (1874–1947) died 1947; this edition appeared in 1922. Public domain in the US and EU/UK.'),
    (26384, 'james-hudson-taylor', 'James Hudson Taylor', 'separation-and-service-26384', 'Separation and Service', '1898', 'Separation and Service (1898); Project Gutenberg eBook #26384', 'James Hudson Taylor (1832–1905) died 1905; this exposition appeared in 1898. Public domain in the US and EU/UK.'),
    (54914, 'james-white', 'James White', 'his-glorious-appearing-an-exposition-of-matthew-twen-54914', 'His Glorious Appearing - An Exposition of Matthew Twenty-Four', '1895', 'His Glorious Appearing - An Exposition of Matthew Twenty-Four (1895); Project Gutenberg eBook #54914', 'James White (1821–1881) died 1881; this exposition appeared in 1895. Public domain in the US and EU/UK.'),
    (16290, 'josiah-blake-tidwell', 'Josiah Blake Tidwell', 'the-bible-book-by-book-16290', 'The Bible Book by Book', '1916', 'The Bible Book by Book (1916); Project Gutenberg eBook #16290', 'Josiah Blake Tidwell (1870–1946) died 1946; this exposition appeared in 1916. Public domain in the US and EU/UK.'),
    (15771, 'josiah-blake-tidwell', 'Josiah Blake Tidwell', 'the-bible-period-by-period-15771', 'The Bible Period by Period', '1916', 'The Bible Period by Period (1916); Project Gutenberg eBook #15771', 'Josiah Blake Tidwell (1870–1946) died 1946; this exposition appeared in 1916. Public domain in the US and EU/UK.'),
    (1493, 'louis-ginzberg', 'Louis Ginzberg', 'the-legends-of-the-jews-volume-1-tr-henrietta-szold-1493', 'The Legends of the Jews, Volume 1 (tr. Henrietta Szold)', '1909', 'The Legends of the Jews, Volume 1 (tr. Henrietta Szold) (1909); Project Gutenberg eBook #1493', 'Louis Ginzberg (1872–1953) died 1953; this translation is by Henrietta Szold (1860–1945), and the volume appeared in 1909. Public domain in the US and EU/UK.'),
    (1494, 'louis-ginzberg', 'Louis Ginzberg', 'the-legends-of-the-jews-volume-2-tr-henrietta-szold-1494', 'The Legends of the Jews, Volume 2 (tr. Henrietta Szold)', '1910', 'The Legends of the Jews, Volume 2 (tr. Henrietta Szold) (1910); Project Gutenberg eBook #1494', 'Louis Ginzberg (1872–1953) died 1953; this translation is by Henrietta Szold (1860–1945), and the volume appeared in 1910. Public domain in the US and EU/UK.'),
    (75892, 'martin-luther', 'Martin Luther', 'a-manual-of-the-book-of-psalms-75892', 'A Manual of the Book of Psalms', '1837', 'A Manual of the Book of Psalms (1837); Project Gutenberg eBook #75892', 'Martin Luther (1483–1546) died 1546; this translation is by Henry Cole (1792–1858), and the edition appeared in 1837. Public domain in the US and EU/UK.'),
    (75038, 'robert-cleaver-chapman', 'Robert Cleaver Chapman', 'choice-sayings-being-notes-of-expositions-of-the-scr-75038', 'Choice sayings - Being notes of expositions of the Scriptures', '19th century', 'Choice sayings - Being notes of expositions of the Scriptures (19th century); Project Gutenberg eBook #75038', 'Robert Cleaver Chapman (1803–1902) died 1902; this exposition appeared in the 19th century. Public domain in the US and EU/UK.'),
    (72268, 'sabine-baring-gould', 'S. Baring-Gould', 'legends-of-old-testament-characters-from-the-talmud-72268', 'Legends of Old Testament characters, from the Talmud and other sources', '1871', 'Legends of Old Testament characters, from the Talmud and other sources (1871); Project Gutenberg eBook #72268', 'S. Baring-Gould (1834–1924) died 1924; this exposition appeared in 1871. Public domain in the US and EU/UK.'),
    (26639, 'sylvester-bliss', 'Sylvester Bliss', 'a-brief-commentary-on-the-apocalypse-26639', 'A Brief Commentary on the Apocalypse', '1853', 'A Brief Commentary on the Apocalypse (1853); Project Gutenberg eBook #26639', 'Sylvester Bliss (1814–1863) died 1863; this exposition appeared in 1853. Public domain in the US and EU/UK.'),
    (37494, 'walter-richard-cassels', 'Walter Richard Cassels', 'the-gospel-according-to-peter-a-study-37494', 'The Gospel According to Peter - A Study', '1894', 'The Gospel According to Peter - A Study (1894); Project Gutenberg eBook #37494', 'Walter Richard Cassels (1826–1907) died 1907; this exposition appeared in 1894. Public domain in the US and EU/UK.'),
    (30561, 'william-eleazar-barton', 'William E. Barton', 'his-last-week-30561', 'His Last Week', '1905', 'His Last Week (1905); Project Gutenberg eBook #30561', 'William E. Barton (1861–1930) died 1930; this exposition appeared in 1905. Public domain in the US and EU/UK.'),
    (16184, 'william-eleazar-barton', 'William E. Barton', 'his-life-a-complete-story-in-the-words-of-the-four-g-16184', 'His Life - A Complete Story in the Words of the Four Gospels', '1906', 'His Life - A Complete Story in the Words of the Four Gospels (1906); Project Gutenberg eBook #16184', 'William E. Barton (1861–1930) died 1930; this exposition appeared in 1906. Public domain in the US and EU/UK.'),
    (7168, 'john-edgar-mcfadyen', 'John Edgar McFadyen', 'introduction-to-the-old-testament-7168', 'Introduction to the Old Testament', '20th century', 'Introduction to the Old Testament (20th century); Project Gutenberg eBook #7168', 'John Edgar McFadyen (1870–1933) died 1933; this exposition appeared in the 20th century before 1931. Public domain in the US and EU/UK.'),
    (7482, 'isaac-landman', 'Isaac Landman', 'stories-of-the-prophets-before-the-exile-7482', 'Stories of the Prophets (Before the Exile)', '20th century', 'Stories of the Prophets (Before the Exile) (20th century); Project Gutenberg eBook #7482', 'Isaac Landman (1880–1946) died 1946; this exposition appeared in the 20th century before 1931. Public domain in the US and EU/UK.'),
]


def sha256_bytes(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


def fetch(url: str, tries: int = 4) -> bytes:
    last = None
    for attempt in range(1, tries + 1):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=180) as r:
                return r.read()
        except Exception as e:  # noqa: BLE001
            last = e
            if attempt < tries:
                time.sleep(2 * attempt)
    raise RuntimeError(f"could not download {url}: {last}")


def make_snapshot() -> dict:
    works = []
    for pg, aid, author, wid, title, year, edition, basis in PG:
        works.append({
            "id": f"pg{pg}",
            "author_id": aid,
            "author": author,
            "work_id": wid,
            "title": title,
            "language": "en",
            "source_id": "project-gutenberg",
            "variant_id": f"en-pg{pg}",
            "source_title": f"Project Gutenberg eBook #{pg}",
            "edition_title": edition,
            "translator": "",
            "translator_dates": "",
            "year": year,
            "source_kind": "project_gutenberg",
            "source_page": f"https://www.gutenberg.org/ebooks/{pg}",
            "source_url": f"https://www.gutenberg.org/ebooks/{pg}.txt.utf-8",
            "mirror_path": f"authors/{aid}/works/{wid}/project-gutenberg/en-pg{pg}.txt",
            "licence": "LicenseRef-Public-Domain",
            "credit": f"Project Gutenberg eBook #{pg}; public-domain English biblical commentary; PG License retained verbatim",
            "rights_basis": basis + " The Project Gutenberg e-text is used under the Project Gutenberg License, retained verbatim in the raw file.",
            "quality": "plain text (Project Gutenberg; transcription errors possible)",
            "notes": "Raw Project Gutenberg text kept verbatim, including its header and licence. English biblical exposition; no editorial apparatus from later critical editions is added.",
            "bytes": 0,
            "sha256": "",
        })
    return {
        "collection_id": "christian-commentaries",
        "collection_title": "Biblical commentaries and expositions",
        "collection_description": "Public-domain English expositions of Scripture: Expositor's Bible volumes and classic commentaries by Dods, Blaikie, Chadwick, Findlay, Farrar, Bennett, Ball, Cox, Denney, Edwards, Gibson, Burton, Gore, Alexander, Maclaren, Horton, Kellogg, Maclear, Maurice, Meyer, Milligan, Moule, Plummer, Rainy, Skinner, George Adam Smith, Stokes, Watson, Lightfoot, Newton, Tyndale, Wellhausen, Spurgeon, MacRory, Mackintosh, Luther, Machen, Barton, Cheyne, Conway, Cowles, Oesterley, Hurlbut, Hodges, Gordon, Pullan, Robertson, Maunder, Pinches, George Smith, Stanton, Hudson Taylor, Bacon, A. L. O. E., Gaebelein, Johns, Tweedie, Macduff, Lyman Abbott, Thomas Pelham Dale, John Boys, Andrew Harper, George Foot Moore, Louis Ginzberg, Robert Cleaver Chapman, S. Baring-Gould, Sylvester Bliss, Walter Richard Cassels, John Edgar McFadyen, Isaac Landman and William E. Barton.",
        "source": "Project Gutenberg",
        "checked": CHECKED,
        "note": "Public-domain English biblical commentaries from Project Gutenberg. Each author died before 1956 and each selected edition appeared before 1931, so the works are public domain in the US and EU/UK; raw files are mirrored verbatim with the PG License.",
        "works": works,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    ap.add_argument("--refresh-metadata", action="store_true")
    args = ap.parse_args()
    snapshot = make_snapshot() if args.refresh_metadata or not os.path.exists(SNAPSHOT) else json.load(open(SNAPSHOT, encoding="utf-8"))
    existing = {w["id"]: w for w in snapshot["works"]}
    for w in make_snapshot()["works"]:
        existing.setdefault(w["id"], w)
    snapshot["works"] = [existing[w["id"]] for w in make_snapshot()["works"]]
    for k in ("collection_id", "collection_title", "collection_description", "source", "checked", "note"):
        snapshot[k] = make_snapshot()[k]

    os.makedirs(args.output, exist_ok=True)
    for w in snapshot["works"]:
        dest = os.path.join(args.output, w["mirror_path"])
        if os.path.exists(dest) and w.get("sha256"):
            with open(dest, "rb") as f:
                cached = f.read()
            if sha256_bytes(cached) == w["sha256"]:
                w["bytes"] = len(cached)
                continue
        raw = fetch(w["source_url"])
        if b"Project Gutenberg" not in raw[:5000]:
            raise RuntimeError(f"not a Project Gutenberg text: {w['id']}")
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        with open(dest, "wb") as f:
            f.write(raw)
        w["bytes"] = len(raw)
        w["sha256"] = sha256_bytes(raw)
        print(f"{w['id']}: {len(raw)/1000:.0f} kB")
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Mirrored {len(snapshot['works'])} commentary works, {sum(w['bytes'] for w in snapshot['works'])/1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
