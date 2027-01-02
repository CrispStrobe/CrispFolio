/// Historical dictionary entries carrying structured edition, lemma, sense,
/// primary citation, attribution, and licence metadata (`SCH-08`).
///
/// Pure Dart, no `dart:io`.
library;

import 'dart:convert';

import 'package:crisp_language/latin_senses.dart' show latinSynsetPos, latinSynsets;

import 'fold.dart';
import 'lexical_structure.dart';
import 'pack.dart';
import 'reception_links.dart';
import 'scholarly_identity.dart';
import 'unicode.dart';
import 'term_concordance.dart';

part 'passage_echoes.dart';

/// Review provenance of a dictionary sense or citation record (`SCH-08`).
enum DictionarySenseStatus {
  /// Directly extracted from a printed or digitized historical edition.
  editorial,

  /// Checked by a human reviewer against the source edition.
  reviewed,

  /// Automatically parsed or candidate sense awaiting editorial check.
  candidate,
}

/// One literary or primary-source citation inside a historical dictionary sense.
class HistoricalDictionaryCitation {
  const HistoricalDictionaryCitation({
    required this.work,
    required this.ref,
    this.quote = '',
    this.edition = '',
  });

  /// Cited author or work abbreviation (e.g. `Cic. Tusc.`, `Hom. Il.`, `Gen.`).
  final String work;

  /// Passage locus within [work] (e.g. `1.12`, `1.1`).
  final String ref;

  /// Optional quoted wording from the cited locus.
  final String quote;

  /// Optional cited edition string when specified by the dictionary.
  final String edition;

  Map<String, Object?> toJson() => {
    'work': work,
    'ref': ref,
    if (quote.isNotEmpty) 'quote': quote,
    if (edition.isNotEmpty) 'edition': edition,
  };

  factory HistoricalDictionaryCitation.fromJson(Map<String, Object?> json) =>
      HistoricalDictionaryCitation(
        work: (json['work'] as String? ?? '').trim(),
        ref: (json['ref'] as String? ?? '').trim(),
        quote: (json['quote'] as String? ?? '').trim(),
        edition: (json['edition'] as String? ?? '').trim(),
      );
}

/// One numbered or labelled sense within a [HistoricalDictionaryEntry].
class HistoricalDictionarySense {
  const HistoricalDictionarySense({
    required this.id,
    required this.definition,
    this.gloss = '',
    this.domain = '',
    this.citations = const [],
    this.status = DictionarySenseStatus.editorial,
  });

  final String id;
  final String definition;
  final String gloss;
  final String domain;
  final List<HistoricalDictionaryCitation> citations;
  final DictionarySenseStatus status;

  Map<String, Object?> toJson() => {
    'id': id,
    'definition': definition,
    if (gloss.isNotEmpty) 'gloss': gloss,
    if (domain.isNotEmpty) 'domain': domain,
    if (citations.isNotEmpty) 'citations': [for (final c in citations) c.toJson()],
    'status': status.name,
  };

  factory HistoricalDictionarySense.fromJson(Map<String, Object?> json) =>
      HistoricalDictionarySense(
        id: (json['id'] as String? ?? '').trim(),
        definition: (json['definition'] as String? ?? '').trim(),
        gloss: (json['gloss'] as String? ?? '').trim(),
        domain: (json['domain'] as String? ?? '').trim(),
        citations: [
          for (final c in (json['citations'] as List? ?? const <Object?>[]))
            if (c is Map<String, Object?>) HistoricalDictionaryCitation.fromJson(c),
        ],
        status:
            DictionarySenseStatus.values.asNameMap()[json['status'] as String?] ??
            DictionarySenseStatus.editorial,
      );
}

/// Bibliographic edition record for a historical dictionary (`SCH-08`).
class HistoricalDictionaryEdition {
  const HistoricalDictionaryEdition({
    required this.id,
    required this.title,
    required this.author,
    required this.edition,
    required this.publicationYear,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.licence,
    required this.attribution,
    this.sourceUrl = '',
    this.aliases = const [],
  });

  final String id;
  final String title;
  final String author;
  final String edition;
  final String publicationYear;
  final String sourceLanguage;
  final String targetLanguage;
  final String licence;
  final String attribution;
  final String sourceUrl;
  final List<String> aliases;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'author': author,
    'edition': edition,
    'publicationYear': publicationYear,
    'sourceLanguage': sourceLanguage,
    'targetLanguage': targetLanguage,
    'licence': licence,
    'attribution': attribution,
    if (sourceUrl.isNotEmpty) 'sourceUrl': sourceUrl,
    if (aliases.isNotEmpty) 'aliases': aliases,
  };
}

/// Reviewed bibliographic metadata register for core historical dictionaries
/// used across CrispFolio (`SCH-08`).
const List<HistoricalDictionaryEdition> historicalDictionaryRegister = [
  HistoricalDictionaryEdition(
    id: 'lewis-short',
    title: 'A Latin Dictionary',
    author: 'Charlton T. Lewis & Charles Short',
    edition: 'Oxford: Clarendon Press, 1879',
    publicationYear: '1879',
    sourceLanguage: 'la',
    targetLanguage: 'en',
    licence: 'CC-BY-SA-3.0',
    attribution: 'Lewis & Short (1879), via Perseus Digital Library',
    sourceUrl: 'https://github.com/PerseusDL/lexica',
    aliases: ['L&S', 'Lewis and Short', 'Lewis & Short', 'lewis'],
  ),
  HistoricalDictionaryEdition(
    id: 'georges',
    title: 'Ausführliches lateinisch-deutsches Handwörterbuch',
    author: 'Karl Ernst Georges',
    edition: '8th ed., Hannover: Hahn, 1913–1918',
    publicationYear: '1913',
    sourceLanguage: 'la',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Karl Ernst Georges, revised by Heinrich Georges. Print edition only.',
    sourceUrl: 'https://www.zeno.org/Georges-1913',
    aliases: ['Georges 1913', 'Georges'],
  ),
  HistoricalDictionaryEdition(
    id: 'georges-1843',
    title: 'Lateinisch-deutsches Handwörterbuch',
    author: 'Karl Ernst Georges',
    edition: 'Leipzig: Hahn, 1843',
    publicationYear: '1843',
    sourceLanguage: 'la',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution:
        'Karl Ernst Georges, Leipzig 1843. ETH-Bibliothek Zürich, Rar 45845, Public Domain Mark 1.0.',
    sourceUrl: 'https://doi.org/10.3931/e-rara-102286',
    aliases: ['Georges 1843'],
  ),
  HistoricalDictionaryEdition(
    id: 'lewis-elementary',
    title: 'An Elementary Latin Dictionary',
    author: 'Charlton T. Lewis',
    edition: 'American Book Company, 1890',
    publicationYear: '1890',
    sourceLanguage: 'la',
    targetLanguage: 'en',
    licence: 'CC-BY-SA-4.0',
    attribution:
        'Charlton T. Lewis, An Elementary Latin Dictionary (1890). Perseus Digital Library, http://www.perseus.tufts.edu/.',
    sourceUrl:
        'https://github.com/PerseusDL/lexica/blob/1c34cdf756c63cf37db61bd366d733431dbd7aa0/CTS_XML_TEI/perseus/pdllex/lat/viaf2845558/viaf001/viaf2845558.viaf001.xml',
    aliases: ['Lewis 1890', 'Elementary Lewis', 'elementary-lewis'],
  ),
  HistoricalDictionaryEdition(
    id: 'elyot-1538',
    title: 'The Dictionary of Syr Thomas Eliot Knyght',
    author: 'Sir Thomas Elyot',
    edition: 'London: Thomas Berthelet, 1538 (EEBO-TCP Phase 1 TEI)',
    publicationYear: '1538',
    sourceLanguage: 'la',
    targetLanguage: 'en',
    licence: 'CC0-1.0',
    attribution:
        'Sir Thomas Elyot (1538; STC 7659 / ESTC S111493), keyed TEI by EEBO-TCP Phase 1 (DLPS A21313), CC0 1.0 Universal.',
    sourceUrl:
        'https://github.com/textcreationpartnership/A21313/blob/689a801203c938ac3384beca6c745b5fbbdf1fe5/A21313.xml',
    aliases: ['Elyot 1538', 'Eliot 1538', 'Elyot'],
  ),
  HistoricalDictionaryEdition(
    id: 'lsj',
    title: 'A Greek-English Lexicon',
    author: 'Henry George Liddell, Robert Scott & Henry Stuart Jones',
    edition: '9th ed., Oxford: Clarendon Press, 1940',
    publicationYear: '1940',
    sourceLanguage: 'grc',
    targetLanguage: 'en',
    licence: 'CC-BY-SA-3.0',
    attribution: 'Liddell-Scott-Jones (1940), via Perseus Digital Library',
    sourceUrl: 'https://github.com/PerseusDL/lexica',
    aliases: ['LSJ', 'lsj-full', 'Liddell-Scott', 'Liddell Scott Jones'],
  ),
  HistoricalDictionaryEdition(
    id: 'pape',
    title: 'Handwörterbuch der griechischen Sprache',
    author: 'Wilhelm Pape',
    edition: '3rd ed., Braunschweig: Vieweg, 1880',
    publicationYear: '1880',
    sourceLanguage: 'grc',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Wilhelm Pape (1880). Print edition only.',
    sourceUrl: 'https://www.zeno.org/Pape-1880',
    aliases: ['Pape 1880', 'Pape'],
  ),
  HistoricalDictionaryEdition(
    id: 'bdb',
    title: 'A Hebrew and English Lexicon of the Old Testament',
    author: 'Francis Brown, Samuel Rolles Driver & Charles A. Briggs',
    edition: 'Oxford: Clarendon Press, 1906',
    publicationYear: '1906',
    sourceLanguage: 'hbo',
    targetLanguage: 'en',
    licence: 'CC-BY-4.0',
    attribution: 'Brown-Driver-Briggs (1906), OpenScriptures',
    sourceUrl: 'https://github.com/openscriptures/HebrewLexicon',
    aliases: ['BDB', 'Brown-Driver-Briggs'],
  ),
  HistoricalDictionaryEdition(
    id: 'lane',
    title: 'An Arabic-English Lexicon',
    author: 'Edward William Lane',
    edition: 'London: Williams & Norgate, 1863–1893',
    publicationYear: '1863',
    sourceLanguage: 'ar',
    targetLanguage: 'en',
    licence: 'CC-BY-SA-3.0-US',
    attribution:
        'Edward William Lane (1863–1893), digitized by Perseus at Tufts and corrected by the Alpheios Project.',
    sourceUrl: 'https://github.com/alpheios-project/lan',
    aliases: ['lane-ar', 'Lane', "Lane's Lexicon", 'Lane’s Arabic–English Lexicon'],
  ),
  HistoricalDictionaryEdition(
    id: 'qamus-ar',
    title: 'al-Qāmūs al-muḥīṭ',
    author: 'Al-Fīrūzābādī',
    edition: 'ILC4CLARIN, selected Arabic articles from 26 sections',
    publicationYear: '2019',
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    licence: 'CC-BY-SA-4.0',
    attribution:
        'Al-Fīrūzābādī, digital edition by Ouafae Nahli, Arsalane Zarghili and Mustapha Khalfi',
    sourceUrl: 'https://hdl.handle.net/20.500.11752/ILC-97',
    aliases: ['al-Qamus al-Muhit', 'Qamus', 'القاموس المحيط'],
  ),
  HistoricalDictionaryEdition(
    id: 'lisan-ar',
    title: 'Lisān al-ʿArab',
    author: 'Ibn Manẓūr',
    edition: 'Beirut: Dār Ṣādir (1290 / OpenITI Shamela0001687)',
    publicationYear: '1290',
    sourceLanguage: 'ar',
    targetLanguage: 'ar',
    licence: 'CC-BY-NC-SA-4.0',
    attribution: 'Ibn Manẓūr, Lisān al-ʿArab (Dār Ṣādir via OpenITI)',
    sourceUrl:
        'https://github.com/OpenITI/0725AH/tree/1c14df8ff4ca37622d678a3a7e76f915848f3f88/'
        'data/0711IbnManzurIfriqi/0711IbnManzurIfriqi.LisanCarab',
    aliases: ['Lisan al-Arab', 'Lisan', 'لسان العرب'],
  ),
  HistoricalDictionaryEdition(
    id: 'abbott-smith',
    title: 'A Manual Greek Lexicon of the New Testament',
    author: 'George Abbott-Smith',
    edition: 'Edinburgh: T. & T. Clark, 1922',
    publicationYear: '1922',
    sourceLanguage: 'grc',
    targetLanguage: 'en',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'George Abbott-Smith (1922), public domain',
    sourceUrl: 'https://github.com/translatable-exegetical-tools/Abbott-Smith',
    aliases: ['Abbott-Smith'],
  ),
  HistoricalDictionaryEdition(
    id: 'hebrew-strong',
    title: 'Strong’s Hebrew and Aramaic Dictionary',
    author: 'James Strong',
    edition: 'Open Scriptures HebrewStrong XML',
    publicationYear: '1890',
    sourceLanguage: 'hbo',
    targetLanguage: 'en',
    licence: 'CC-BY-4.0',
    attribution: 'Open Scriptures Hebrew Bible Project',
    sourceUrl:
        'https://github.com/openscriptures/HebrewLexicon/blob/'
        '21c9add13bc727d3a951361778e97e3ff7afd1ce/HebrewStrong.xml',
    aliases: ['HebrewStrong'],
  ),
  HistoricalDictionaryEdition(
    id: 'du-cange',
    title: 'Glossarium mediae et infimae latinitatis',
    author: 'Charles du Fresne, sieur du Cange',
    edition: 'Niort: L. Favre, 1883–1887',
    publicationYear: '1883',
    sourceLanguage: 'la',
    targetLanguage: 'la',
    licence: 'CC-BY-NC-SA-3.0',
    attribution: 'Du Cange et al. (1883–1887), École nationale des chartes',
    sourceUrl: 'https://ducange.enc.sorbonne.fr/',
    aliases: ['Du Cange', 'DuCange', 'Glossarium'],
  ),
  HistoricalDictionaryEdition(
    id: 'sedra-syriac',
    title: 'Sedra Syriac Lexicon',
    author: 'George A. Kiraz & James Bennett (eds.)',
    edition: 'Sedra V · release 5.0 (Beth Mardutho, 2026)',
    publicationYear: '2026',
    sourceLanguage: 'syc',
    targetLanguage: 'en',
    licence: 'CC-BY-NC-4.0',
    attribution:
        'Sedra, edited by George A. Kiraz and James Bennett. Beth Mardutho: The Syriac Institute. Data release 5.0 (2026). CC BY-NC 4.0.',
    sourceUrl: 'https://sedra.bethmardutho.org/releases/v5.0/',
    aliases: ['SEDRA', 'Sedra V', 'Sedra Syriac'],
  ),
  HistoricalDictionaryEdition(
    id: 'whitaker-la',
    title: "Whitaker's WORDS",
    author: 'William A. Whitaker',
    edition: 'WORDS Latin Dictionary (1993–2007)',
    publicationYear: '1993',
    sourceLanguage: 'la',
    targetLanguage: 'en',
    licence: 'LicenseRef-WORDS',
    attribution: "Whitaker's WORDS by William A. Whitaker, under its permissive notice",
    sourceUrl: 'https://github.com/mk270/whitakers-words',
    aliases: ['WORDS', 'Whitaker'],
  ),
  HistoricalDictionaryEdition(
    id: 'bible-easton',
    title: 'Easton’s Bible Dictionary',
    author: 'Matthew George Easton',
    edition: '3rd ed., London: Thomas Nelson, 1897',
    publicationYear: '1897',
    sourceLanguage: 'en',
    targetLanguage: 'en',
    licence: 'CC-BY-4.0',
    attribution: 'Matthew George Easton (1897), via NEUU Bible Dictionary Dataset',
    sourceUrl: 'https://github.com/neuu-org/bible-dictionary-dataset',
    aliases: ['Easton', "Easton's Bible Dictionary"],
  ),
  HistoricalDictionaryEdition(
    id: 'bible-smith',
    title: 'Smith’s Bible Dictionary',
    author: 'William Smith',
    edition: 'London: John Murray, 1863',
    publicationYear: '1863',
    sourceLanguage: 'en',
    targetLanguage: 'en',
    licence: 'CC-BY-4.0',
    attribution: 'William Smith (1863), via NEUU Bible Dictionary Dataset',
    sourceUrl: 'https://github.com/neuu-org/bible-dictionary-dataset',
    aliases: ['Smith', "Smith's Bible Dictionary"],
  ),
  HistoricalDictionaryEdition(
    id: 'bible-hastings',
    title: 'Hastings’ Dictionary of the Bible',
    author: 'James Hastings',
    edition: 'Edinburgh: T. & T. Clark, 1898–1904',
    publicationYear: '1898',
    sourceLanguage: 'en',
    targetLanguage: 'en',
    licence: 'CC-BY-4.0',
    attribution: 'James Hastings (1898–1904), via NEUU Bible Dictionary Dataset',
    sourceUrl: 'https://github.com/neuu-org/bible-dictionary-dataset',
    aliases: ['Hastings', "Hastings' Dictionary of the Bible"],
  ),
  HistoricalDictionaryEdition(
    id: 'bible-schaff',
    title: 'Schaff’s Dictionary of the Bible',
    author: 'Philip Schaff',
    edition: 'Philadelphia: American Sunday-School Union, 1880',
    publicationYear: '1880',
    sourceLanguage: 'en',
    targetLanguage: 'en',
    licence: 'CC-BY-4.0',
    attribution: 'Philip Schaff (1880), via NEUU Bible Dictionary Dataset',
    sourceUrl: 'https://github.com/neuu-org/bible-dictionary-dataset',
    aliases: ['Schaff', "Schaff's Dictionary of the Bible"],
  ),
  HistoricalDictionaryEdition(
    id: 'bible-nave',
    title: 'Nave’s Topical Bible',
    author: 'Orville James Nave',
    edition: 'Lincoln: Topical Bible Publishing, 1896',
    publicationYear: '1896',
    sourceLanguage: 'en',
    targetLanguage: 'en',
    licence: 'CC-BY-4.0',
    attribution: 'Orville James Nave (1896), via BibleData',
    sourceUrl: 'https://github.com/bradystephenson/bible-data',
    aliases: ['Nave', "Nave's Topical Bible"],
  ),
  HistoricalDictionaryEdition(
    id: 'steingass-fa',
    title: 'A Comprehensive Persian-English Dictionary',
    author: 'Francis Joseph Steingass',
    edition: 'London: W. H. Allen / Routledge, 1892 (IA CC0 1.0 column OCR)',
    publicationYear: '1892',
    sourceLanguage: 'fa',
    targetLanguage: 'en',
    licence: 'CC0-1.0',
    attribution:
        'Francis Joseph Steingass (1892), Internet Archive CC0 1.0 scan/column OCR (independent of CC BY-NC-ND DSAL)',
    sourceUrl: 'https://archive.org/details/EkdF_persian-english-dictionary-f.-steingass',
    aliases: ['Steingass Persian', 'Steingass 1892', 'steingass-1892-ocr', 'steingass-1892-fa-ocr'],
  ),
  HistoricalDictionaryEdition(
    id: 'steingass-1882-en-ar-ocr',
    title: 'English-Arabic Dictionary for the Use of Both Travellers and Students',
    author: 'Francis Joseph Steingass',
    edition: 'London: W. H. Allen, 1882 (IA Public Domain eng+ara column OCR)',
    publicationYear: '1882',
    sourceLanguage: 'en',
    targetLanguage: 'ar',
    licence: 'LicenseRef-Public-Domain',
    attribution:
        'Francis Joseph Steingass (1882), Internet Archive NOT_IN_COPYRIGHT scan/column OCR',
    sourceUrl: 'https://archive.org/details/englisharabicdi00steigoog',
    aliases: ['Steingass English-Arabic', 'Steingass 1882'],
  ),
  HistoricalDictionaryEdition(
    id: 'radak-shorashim',
    title: 'Sefer HaShorashim (ספר השרשים)',
    author: 'Rabbi David Kimchi (Radak)',
    edition: 'Berlin 1847 · Sefaria Public Domain digitization',
    publicationYear: '1847',
    sourceLanguage: 'he',
    targetLanguage: 'he',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Rabbi David Kimchi (Radak), Berlin 1847, via Sefaria Public Domain',
    sourceUrl: 'https://www.sefaria.org/Sefer_HaShorashim',
    aliases: ['Radak', 'Sefer HaShorashim', 'Shorashim'],
  ),
  HistoricalDictionaryEdition(
    id: 'sefer-hearukh',
    title: 'Sefer HeArukh (הערוך)',
    author: 'Rabbi Natan ben Yehiel',
    edition: 'Lublin 1883 · Sefaria Public Domain digitization',
    publicationYear: '1883',
    sourceLanguage: 'he',
    targetLanguage: 'he',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Rabbi Natan ben Yehiel, Lublin 1883, via Sefaria Public Domain',
    sourceUrl: 'https://www.sefaria.org/Sefer_HeArukh',
    aliases: ['HeArukh', 'Arukh', 'Sefer HeArukh'],
  ),
  HistoricalDictionaryEdition(
    id: 'steingass-ar',
    title: 'The Student’s Arabic-English Dictionary',
    author: 'Francis Joseph Steingass',
    edition: 'London: W. H. Allen, 1884',
    publicationYear: '1884',
    sourceLanguage: 'ar',
    targetLanguage: 'en',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Francis Joseph Steingass (1884), Internet Archive PDM 1.0 scan/OCR',
    sourceUrl: 'https://archive.org/details/steingass-the-students-arabic-english-dictionary',
    aliases: ['Steingass Arabic', 'Steingass 1884', 'steingass-1884-ocr'],
  ),
  HistoricalDictionaryEdition(
    id: 'kazimirski-1860-ocr',
    title: 'Dictionnaire arabe-français',
    author: 'Albert de Biberstein-Kazimirski',
    edition: 'Paris: Maisonneuve, 1860 (2 vols., IA Public Domain OCR)',
    publicationYear: '1860',
    sourceLanguage: 'ar',
    targetLanguage: 'fr',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Albert de Biberstein-Kazimirski (1860), Internet Archive public domain scan/OCR',
    sourceUrl: 'https://archive.org/details/dictionnairearab01bibeuoft',
    aliases: ['Kazimirski', 'Kazimirski 1860', 'Biberstein-Kazimirski'],
  ),
  HistoricalDictionaryEdition(
    id: 'smith-hall-1871-ocr',
    title: 'A Copious and Critical English-Latin Dictionary',
    author: 'William Smith & Theophilus D. Hall',
    edition: 'New York: Harper & Brothers, 1871 (IA Public Domain OCR)',
    publicationYear: '1871',
    sourceLanguage: 'en',
    targetLanguage: 'la',
    licence: 'LicenseRef-Public-Domain',
    attribution:
        'William Smith & Theophilus D. Hall (1871), Internet Archive public domain scan/OCR',
    sourceUrl: 'https://archive.org/details/copiouscriticale00smit',
    aliases: ['Smith & Hall', 'Smith-Hall 1871', 'English-Latin Dictionary'],
  ),
  HistoricalDictionaryEdition(
    id: 'wahrmund-ar',
    title: 'Handwörterbuch der neu-arabischen und deutschen Sprache',
    author: 'Adolf Wahrmund',
    edition: '2nd ed., Giessen: J. Ricker, 1887 (Part 1: أ–ش, IA Public Domain column OCR)',
    publicationYear: '1887',
    sourceLanguage: 'ar',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Adolf Wahrmund (1887), Internet Archive public domain scan/column OCR',
    sourceUrl: 'https://archive.org/details/handwrterbuchde00wahrgoog',
    aliases: ['Wahrmund', 'Wahrmund 1887', 'wahrmund-1887-ar-de-ocr'],
  ),
  HistoricalDictionaryEdition(
    id: 'freytag-1837-ocr',
    title: 'Lexicon Arabico-Latinum ex opere suo maiore in usum tironum excerptum',
    author: 'Georg Wilhelm Freytag',
    edition: 'Halle: C. A. Schwetschke, 1837 (IA PDM 1.0 column OCR)',
    publicationYear: '1837',
    sourceLanguage: 'ar',
    targetLanguage: 'la',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Georg Wilhelm Freytag (1837), Internet Archive PDM 1.0 scan/column OCR',
    sourceUrl: 'https://archive.org/details/bub_gb_4QRaHXuTzAUC',
    aliases: ['Freytag', 'Freytag 1837', 'Lexicon Arabico-Latinum'],
  ),
  HistoricalDictionaryEdition(
    id: 'wahrmund-1870-ocr',
    title: 'Handwörterbuch der deutschen und neu-arabischen Sprache (Band II, Deutsch–Arabisch)',
    author: 'Adolf Wahrmund',
    edition: 'Giessen: J. Ricker, 1870 (IA PDM 1.0 column OCR)',
    publicationYear: '1870',
    sourceLanguage: 'de',
    targetLanguage: 'ar',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Adolf Wahrmund (1870), Internet Archive PDM 1.0 scan/column OCR',
    sourceUrl: 'https://archive.org/details/bub_gb_-xJRAAAAcAAJ',
    aliases: ['Wahrmund 1870', 'Wahrmund Deutsch-Arabisch'],
  ),
  HistoricalDictionaryEdition(
    id: 'sen-1841-ocr',
    title: 'A Dictionary in Persian and English',
    author: 'Ramdhun Sen',
    edition: '2nd ed., Calcutta: Baptist Mission Press, 1841 (IA PDM 1.0 column OCR)',
    publicationYear: '1841',
    sourceLanguage: 'fa',
    targetLanguage: 'en',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Ramdhun Sen (1841), Internet Archive PDM 1.0 scan/column OCR',
    sourceUrl: 'https://archive.org/details/bub_gb_3T1bAAAAQAAJ',
    aliases: ['Ramdhun Sen', 'Sen 1841'],
  ),
  HistoricalDictionaryEdition(
    id: 'barb-1886-ocr',
    title: 'Persisch-deutsches Glossar zum Transcriptions-Lesebuch der persischen Sprache',
    author: 'Heinrich Alfred Barb',
    edition: 'Vienna 1886 (IA PDM 1.0 column OCR)',
    publicationYear: '1886',
    sourceLanguage: 'fa',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Heinrich Alfred Barb (1886), Internet Archive PDM 1.0 scan/column OCR',
    sourceUrl: 'https://archive.org/details/bub_gb_2PlBAAAAYAAJ',
    aliases: ['Barb 1886', 'Barb Persisch-Deutsches Glossar'],
  ),
  HistoricalDictionaryEdition(
    id: 'zenker-1866-ocr',
    title: 'Türkisch-arabisch-persisches Handwörterbuch (Dictionnaire turc-arabe-persan)',
    author: 'Julius Theodor Zenker',
    edition: 'Leipzig: Wilhelm Engelmann, 1866–1876 (Vols. I–II, IA PDM 1.0 column OCR)',
    publicationYear: '1866',
    sourceLanguage: 'fa',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Julius Theodor Zenker (1866–1876), Internet Archive PDM 1.0 scan/column OCR',
    sourceUrl: 'https://archive.org/details/bub_gb_6wxFAAAAYAAJ',
    aliases: ['Zenker', 'Zenker 1866', 'Dictionnaire turc-arabe-persan'],
  ),
  HistoricalDictionaryEdition(
    id: 'vullers-1855-ocr',
    title: 'Lexicon Persico-Latinum Etymologicum (Vol. I آ–د & 1867 Verbal Roots Supplement)',
    author: 'Johann August Vullers',
    edition: 'Bonn: Adolph Marcus, 1855 & 1867 (IA PDM 1.0 / US PD column OCR)',
    publicationYear: '1855',
    sourceLanguage: 'fa',
    targetLanguage: 'la',
    licence: 'LicenseRef-Public-Domain',
    attribution:
        'Johann August Vullers (1855/1867), Internet Archive PDM 1.0 / US PD scan/column OCR',
    sourceUrl: 'https://archive.org/details/bub_gb_jJQA79bq2EEC',
    aliases: ['Vullers', 'Vullers 1855', 'Lexicon Persico-Latinum'],
  ),
  HistoricalDictionaryEdition(
    id: 'vullers-1864-vol2-ocr',
    title: 'Lexicon Persico-Latinum Etymologicum (Vol. II ر–ي)',
    author: 'Johann August Vullers',
    edition: 'Bonn: Adolph Marcus, 1864 (BSB MDZ NoC-NC 1.0 column OCR, Tier B)',
    publicationYear: '1864',
    sourceLanguage: 'fa',
    targetLanguage: 'la',
    licence: 'LicenseRef-NoC-NC-1.0',
    attribution:
        'Johann August Vullers (1864), München, Bayerische Staatsbibliothek '
        '(Hbor/Or.isl.p. 270-2,1 & 270-2,2), digitized by Google, NoC-NC 1.0',
    sourceUrl: 'https://www.digitale-sammlungen.de/en/view/bsb10522330',
    aliases: ['Vullers Vol. II', 'Vullers 1864'],
  ),
  HistoricalDictionaryEdition(
    id: 'pape-1864-ocr',
    title: 'Handwörterbuch der griechischen Sprache (Vols. I–II Α–Ω)',
    author: 'Wilhelm Pape',
    edition: '2nd ed., Braunschweig: Vieweg, 1864 (UB Marburg PDM 1.0 column OCR)',
    publicationYear: '1864',
    sourceLanguage: 'grc',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution:
        'Wilhelm Pape (1864), Universitätsbibliothek Marburg (eb/2023/0075 & eb/2023/0070), PDM 1.0',
    sourceUrl: 'https://archiv.ub.uni-marburg.de/eb/2023/0075/mets-11302.xml',
    aliases: ['Pape 1864', 'Pape Marburg'],
  ),
  HistoricalDictionaryEdition(
    id: 'bretschneider-1840-ocr',
    title: 'Lexicon manuale Graeco-Latinum in libros Novi Testamenti',
    author: 'Karl Gottlieb Bretschneider',
    edition: '3rd ed., Leipzig: J. A. Barth, 1840 (IA Public Domain column OCR)',
    publicationYear: '1840',
    sourceLanguage: 'grc',
    targetLanguage: 'la',
    licence: 'LicenseRef-Public-Domain',
    attribution:
        'Karl Gottlieb Bretschneider (1840), Internet Archive NOT_IN_COPYRIGHT scan/column OCR',
    sourceUrl: 'https://archive.org/details/lexiconmanualeg04bretgoog',
    aliases: ['Bretschneider', 'Bretschneider 1840'],
  ),
  HistoricalDictionaryEdition(
    id: 'alexandre-1861-ocr',
    title: 'Dictionnaire grec-français',
    author: 'Charles Alexandre',
    edition: '11th ed., Paris: L. Hachette, 1861 (IA PDM 1.0 3-column OCR)',
    publicationYear: '1861',
    sourceLanguage: 'grc',
    targetLanguage: 'fr',
    licence: 'LicenseRef-Public-Domain',
    attribution:
        'Charles Alexandre (1861), Internet Archive Public Domain Mark 1.0 scan/column OCR',
    sourceUrl:
        'https://archive.org/details/alexandre-dictionnaire-grec-francais-1861-11th-edition-ucla',
    aliases: ['Alexandre', 'Alexandre 1861'],
  ),
  HistoricalDictionaryEdition(
    id: 'quicherat-1892-ocr',
    title: 'Dictionnaire Latin-Français',
    author: 'Louis Quicherat & Adolphe Daveluy',
    edition: 'Nouvelle éd., Paris: Hachette, 1892 (IA PDM 1.0 OCR)',
    publicationYear: '1892',
    sourceLanguage: 'la',
    targetLanguage: 'fr',
    licence: 'LicenseRef-Public-Domain',
    attribution:
        'Louis Quicherat & Adolphe Daveluy (1892), Internet Archive Public Domain Mark 1.0 OCR',
    sourceUrl: 'https://archive.org/details/quicherat-daveluy-dictionnaire-latin-francais-1892',
    aliases: ['Quicherat', 'Quicherat-Daveluy', 'Quicherat 1892'],
  ),
  HistoricalDictionaryEdition(
    id: 'payne-smith-syc',
    title: 'A Compendious Syriac Dictionary',
    author: 'Robert Payne Smith & Jessie Payne Margoliouth',
    edition: 'Oxford: Clarendon Press, 1903',
    publicationYear: '1903',
    sourceLanguage: 'syc',
    targetLanguage: 'en',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'J. Payne Smith (Mrs. Margoliouth), Oxford 1903. Print edition only.',
    sourceUrl: 'https://archive.org/details/ACompendiousSyriacDictionary',
    aliases: ['Payne Smith', 'Margoliouth', 'CSD', 'payne-smith-1903-ocr'],
  ),
  HistoricalDictionaryEdition(
    id: 'forcellini-devit-ocr',
    title: 'Totius Latinitatis Lexicon',
    author: 'Egidio Forcellini & Vincenzo De-Vit',
    edition: 'Prato: Typis Aldinianis, 1864–1875 (5 vols., A–Z, PDM 1.0 OCR)',
    publicationYear: '1864',
    sourceLanguage: 'la',
    targetLanguage: 'la',
    licence: 'LicenseRef-Public-Domain',
    attribution:
        'Egidio Forcellini & Vincenzo De-Vit (1864–1875), Internet Archive PDM 1.0 scan/OCR',
    sourceUrl: 'https://archive.org/details/forcellini2',
    aliases: ['Forcellini', 'Forcellini De-Vit', 'Totius Latinitatis Lexicon'],
  ),
  HistoricalDictionaryEdition(
    id: 'monier-williams-sa',
    title: 'A Sanskrit-English Dictionary',
    author: 'Monier Monier-Williams',
    edition: 'New ed., Oxford: Clarendon Press, 1899',
    publicationYear: '1899',
    sourceLanguage: 'sa',
    targetLanguage: 'en',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Monier Monier-Williams (1899), Cologne Digital Sanskrit Dictionaries (CDSL)',
    sourceUrl: 'https://www.sanskrit-lexicon.uni-koeln.de/scans/MWScan/',
    aliases: ['Monier-Williams', 'MW', 'MW99'],
  ),
  HistoricalDictionaryEdition(
    id: 'gesenius-buhl',
    title: 'Hebräisches und aramäisches Handwörterbuch über das Alte Testament',
    author: 'Wilhelm Gesenius & Frants Buhl',
    edition: '16th ed., Leipzig: F. C. W. Vogel, 1915',
    publicationYear: '1915',
    sourceLanguage: 'hbo',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Wilhelm Gesenius & Frants Buhl (1915). Print edition only.',
    sourceUrl: 'https://archive.org/details/hebraischesundar00gese',
    aliases: ['Gesenius', 'Gesenius-Buhl', 'Gesenius 1915'],
  ),
  HistoricalDictionaryEdition(
    id: 'jastrow',
    title:
        'A Dictionary of the Targumim, the Talmud Babli and Yerushalmi, and the Midrashic Literature',
    author: 'Marcus Jastrow',
    edition: 'London: Luzac / New York: Putnam, 1903',
    publicationYear: '1903',
    sourceLanguage: 'he',
    targetLanguage: 'en',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Marcus Jastrow (1903). Print edition only.',
    sourceUrl: 'https://archive.org/details/dictionaryoftarg01jast',
    aliases: ['Jastrow', 'Jastrow 1903'],
  ),
  HistoricalDictionaryEdition(
    id: 'thayer',
    title: 'A Greek-English Lexicon of the New Testament',
    author: 'Joseph Henry Thayer (after C. G. Wilke & C. L. W. Grimm)',
    edition: 'Corrected ed., New York: Harper & Brothers, 1889',
    publicationYear: '1889',
    sourceLanguage: 'grc',
    targetLanguage: 'en',
    licence: 'CC0-1.0',
    attribution: 'Joseph Henry Thayer (1889), public domain',
    sourceUrl: 'https://archive.org/details/greekenglishlexi00thayuoft',
    aliases: ['Thayer', 'Thayer 1889', 'Grimm-Thayer'],
  ),
  HistoricalDictionaryEdition(
    id: 'grimm-dwb',
    title: 'Deutsches Wörterbuch',
    author: 'Jacob Grimm & Wilhelm Grimm',
    edition: 'Leipzig: S. Hirzel, 1854–1961 (Digitalisierte Fassung Trier)',
    publicationYear: '1854',
    sourceLanguage: 'de',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Jacob & Wilhelm Grimm, Deutsches Wörterbuch (1854–1961), Wörterbuchnetz Trier',
    sourceUrl: 'https://woerterbuchnetz.de/?sigle=DWB',
    aliases: ['Grimm', 'DWB', 'Deutsches Wörterbuch'],
  ),
  HistoricalDictionaryEdition(
    id: 'redhouse-ota-en',
    title: 'A Turkish and English Lexicon',
    author: 'Sir James W. Redhouse',
    edition: 'Constantinople: A. H. Boyajian / London: Henry Frowde, 1890',
    publicationYear: '1890',
    sourceLanguage: 'ota',
    targetLanguage: 'en',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Sir James W. Redhouse (1890), Internet Archive public domain scan/OCR',
    sourceUrl: 'https://archive.org/details/turkishenglishle00redhuoft',
    aliases: ['Redhouse', 'Redhouse 1890', 'Redhouse Turkish'],
  ),
  HistoricalDictionaryEdition(
    id: 'ingerslev-la-de',
    title: 'Lateinisch-deutsches Schul-Wörterbuch',
    author: 'Christian Frederik Ingerslev',
    edition: 'Braunschweig: Friedrich Vieweg und Sohn, 1855',
    publicationYear: '1855',
    sourceLanguage: 'la',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'C. F. Ingerslev (1855), public domain scan/OCR',
    sourceUrl: 'https://archive.org/details/lateinischdeutsc00inge',
    aliases: ['Ingerslev', 'Ingerslev 1855'],
  ),
  HistoricalDictionaryEdition(
    id: 'doederlein-la',
    title: 'Lateinische Synonyme und Etymologieen',
    author: 'Ludwig von Döderlein',
    edition: 'Leipzig: Friedrich Christian Wilhelm Vogel, 1826–1839',
    publicationYear: '1826',
    sourceLanguage: 'la',
    targetLanguage: 'de',
    licence: 'LicenseRef-Public-Domain',
    attribution: 'Ludwig von Döderlein (1826–1839), public domain',
    sourceUrl: 'https://archive.org/details/lateinischesynon01doduoft',
    aliases: ['Döderlein', 'Doederlein', 'Döderlein Synonyme'],
  ),
  HistoricalDictionaryEdition(
    id: 'strongs-greek',
    title: 'Strong’s Greek Dictionary of the New Testament',
    author: 'James Strong',
    edition: 'New York: Hunt & Eaton, 1890 (Open Scriptures XML 1.4)',
    publicationYear: '1890',
    sourceLanguage: 'grc',
    targetLanguage: 'en',
    licence: 'CC0-1.0',
    attribution: 'James Strong (1890), XML by Ulrik Petersen (Open Scriptures), public domain',
    sourceUrl: 'https://github.com/openscriptures/strongs',
    aliases: ['Strongs Greek', 'Strong Greek', 'G1-G5624'],
  ),
];

/// Looks up a historical dictionary edition record by ID, title, or alias.
HistoricalDictionaryEdition? lookupHistoricalDictionary(String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return null;
  for (final d in historicalDictionaryRegister) {
    if (d.id.toLowerCase() == needle ||
        d.title.toLowerCase() == needle ||
        d.aliases.any((a) => a.toLowerCase() == needle)) {
      return d;
    }
  }
  for (final d in historicalDictionaryRegister) {
    if (d.id.toLowerCase().contains(needle) ||
        d.title.toLowerCase().contains(needle) ||
        d.author.toLowerCase().contains(needle) ||
        d.aliases.any((a) => a.toLowerCase().contains(needle))) {
      return d;
    }
  }
  return null;
}

/// One historical dictionary entry carrying full edition, lemma, sense,
/// primary citation, attribution, and licence metadata (`SCH-08`).
class HistoricalDictionaryEntry {
  const HistoricalDictionaryEntry({
    required this.dictionaryId,
    required this.edition,
    required this.lemma,
    required this.headword,
    required this.language,
    required this.senses,
    required this.attribution,
    required this.licence,
    this.author = '',
    this.targetLanguage = '',
    this.partOfSpeech = '',
    this.ref = '',
    this.sourceUrl = '',
    this.excerpt = '',
  });

  final String dictionaryId;
  final String edition;
  final String author;
  final String lemma;
  final String headword;
  final String language;
  final String targetLanguage;
  final String partOfSpeech;
  final String ref;
  final List<HistoricalDictionarySense> senses;
  final String attribution;
  final String licence;
  final String sourceUrl;
  final String excerpt;

  Map<String, Object?> toJson() => {
    'dictionaryId': dictionaryId,
    'edition': edition,
    if (author.isNotEmpty) 'author': author,
    'lemma': lemma,
    'headword': headword,
    'language': language,
    if (targetLanguage.isNotEmpty) 'targetLanguage': targetLanguage,
    if (partOfSpeech.isNotEmpty) 'partOfSpeech': partOfSpeech,
    if (ref.isNotEmpty) 'ref': ref,
    'senses': [for (final s in senses) s.toJson()],
    'attribution': attribution,
    'licence': licence,
    if (sourceUrl.isNotEmpty) 'sourceUrl': sourceUrl,
    if (excerpt.isNotEmpty) 'excerpt': excerpt,
  };

  factory HistoricalDictionaryEntry.fromJson(Map<String, Object?> json) =>
      HistoricalDictionaryEntry(
        dictionaryId: (json['dictionaryId'] as String? ?? '').trim(),
        edition: (json['edition'] as String? ?? '').trim(),
        author: (json['author'] as String? ?? '').trim(),
        lemma: (json['lemma'] as String? ?? '').trim(),
        headword: (json['headword'] as String? ?? '').trim(),
        language: (json['language'] as String? ?? '').trim(),
        targetLanguage: (json['targetLanguage'] as String? ?? '').trim(),
        partOfSpeech: (json['partOfSpeech'] as String? ?? '').trim(),
        ref: (json['ref'] as String? ?? '').trim(),
        senses: [
          for (final s in (json['senses'] as List? ?? const <Object?>[]))
            if (s is Map<String, Object?>) HistoricalDictionarySense.fromJson(s),
        ],
        attribution: (json['attribution'] as String? ?? '').trim(),
        licence: (json['licence'] as String? ?? '').trim(),
        sourceUrl: (json['sourceUrl'] as String? ?? '').trim(),
        excerpt: (json['excerpt'] as String? ?? '').trim(),
      );
}

/// Extracts structured [HistoricalDictionaryEntry] records matching [query]
/// from an installed lexicon [Pack] (`references == 'lexicon'`), carrying
/// edition, lemma, sense, citation, attribution, and licence metadata (`SCH-08`).
List<HistoricalDictionaryEntry> extractHistoricalDictionaryEntries(
  Pack dictionary,
  String query, {
  int limit = 20,
}) {
  if (dictionary.info.references != 'lexicon' || dictionary.passageCount == 0 || limit <= 0) {
    return const [];
  }
  final lang = dictionary.info.language;
  final rawQuery = query.trim();
  final foldedQuery = fold(rawQuery, lang);
  final composedLower = compose(rawQuery.toLowerCase());
  final lemmas = dictionary.layer('lemma');
  final glossLayer = dictionary.layer('gloss');
  final textLayer = dictionary.layer('text')!;

  final registered =
      lookupHistoricalDictionary(dictionary.info.id) ??
      lookupHistoricalDictionary(dictionary.info.title);
  final edition = (dictionary.info.edition ?? '').isNotEmpty
      ? dictionary.info.edition!
      : (registered?.edition ?? dictionary.info.title);
  final author = (dictionary.info.author ?? '').isNotEmpty
      ? dictionary.info.author!
      : (registered?.author ?? '');
  final attribution = dictionary.info.attribution.isNotEmpty
      ? dictionary.info.attribution
      : (registered?.attribution ?? dictionary.info.title);
  final licence = dictionary.info.licence.id.isNotEmpty
      ? dictionary.info.licence.id
      : (registered?.licence ?? '');
  final sourceUrl = dictionary.info.source.isNotEmpty
      ? dictionary.info.source
      : (registered?.sourceUrl ?? '');

  final results = <HistoricalDictionaryEntry>[];
  for (var p = 0; p < dictionary.passageCount && results.length < limit; p++) {
    final start = dictionary.start(p), end = dictionary.end(p);
    if (start >= end) continue;
    final ref = dictionary.refs[p];
    final lemmaVal = (lemmas?.value(start) ?? '').trim();
    final headAnn = dictionary.annotationsOf(p).where((a) => a.type == 'head').firstOrNull;
    final headText = (headAnn?.data['text'] ?? '').trim();
    final headword = headText.isNotEmpty
        ? headText
        : (lemmaVal.isNotEmpty ? lemmaVal : textLayer.value(start).trim());
    final lemma = lemmaVal.isNotEmpty ? lemmaVal : ref;
    final articleLabel = (headAnn?.data['articleLabel'] ?? '').trim();
    final reviewStatus = entryReviewStatusOf(dictionary, p, headAnn: headAnn).toLowerCase();

    if (rawQuery.isNotEmpty) {
      final matchesExact =
          compose(lemma.toLowerCase()) == composedLower ||
          compose(headword.toLowerCase()) == composedLower ||
          (articleLabel.isNotEmpty && compose(articleLabel.toLowerCase()) == composedLower) ||
          compose(ref.toLowerCase()) == composedLower;
      final matchesFolded =
          foldedQuery.isNotEmpty &&
          (fold(lemma, lang) == foldedQuery ||
              fold(headword, lang) == foldedQuery ||
              (articleLabel.isNotEmpty && fold(articleLabel, lang) == foldedQuery) ||
              fold(ref, lang) == foldedQuery ||
              fold(lemma, lang).startsWith(foldedQuery) ||
              fold(headword, lang).startsWith(foldedQuery));
      if (!matchesExact && !matchesFolded) continue;
    }

    final senses = extractArticleSenses(
      dictionary,
      p,
      edition: edition,
      defaultCandidate: reviewStatus == 'needs_review',
    );
    final articleText = dictionary.passageText(p).trim();
    final effectiveSenses = senses.isNotEmpty
        ? senses
        : [
            () {
              final gloss = (glossLayer?.value(start) ?? '').trim();
              final extractedCitations = extractInlineDictionaryCitations(
                articleText,
                edition: edition,
              );
              return HistoricalDictionarySense(
                id: '1',
                definition: articleText,
                gloss: gloss,
                citations: extractedCitations,
                status: (reviewStatus == 'needs_review' || extractedCitations.isNotEmpty)
                    ? DictionarySenseStatus.candidate
                    : DictionarySenseStatus.editorial,
              );
            }(),
          ];

    results.add(
      HistoricalDictionaryEntry(
        dictionaryId: dictionary.info.id,
        edition: edition,
        author: author,
        lemma: lemma,
        headword: headword,
        language: lang,
        targetLanguage: registered?.targetLanguage ?? '',
        partOfSpeech: entryPosOf(dictionary, p),
        ref: ref,
        senses: List<HistoricalDictionarySense>.unmodifiable(effectiveSenses),
        attribution: attribution,
        licence: licence,
        sourceUrl: sourceUrl,
        excerpt: articleText.length > 240 ? '${articleText.substring(0, 240)}…' : articleText,
      ),
    );
  }
  return results;
}

/// Parses semicolon-delimited citation annotations (either `work|ref|quote` or
/// `Author Work ref`) from a historical dictionary `sense` annotation (`SCH-08`).
List<HistoricalDictionaryCitation> parseHistoricalDictionaryCitations(
  String raw, {
  String edition = '',
}) {
  if (raw.isEmpty) return const [];
  final out = <HistoricalDictionaryCitation>[];
  for (final piece in raw.split(';')) {
    final trimmed = piece.trim();
    if (trimmed.isEmpty) continue;
    final pipe = trimmed.indexOf('|');
    if (pipe > 0) {
      final work = trimmed.substring(0, pipe).trim();
      final rest = trimmed.substring(pipe + 1).trim();
      final secondPipe = rest.indexOf('|');
      final ref = secondPipe >= 0 ? rest.substring(0, secondPipe).trim() : rest;
      final quote = secondPipe >= 0 ? rest.substring(secondPipe + 1).trim() : '';
      out.add(HistoricalDictionaryCitation(work: work, ref: ref, quote: quote, edition: edition));
    } else {
      final split = trimmed.lastIndexOf(' ');
      if (split > 0) {
        out.add(
          HistoricalDictionaryCitation(
            work: trimmed.substring(0, split).trim(),
            ref: trimmed.substring(split + 1).trim(),
            edition: edition,
          ),
        );
      } else {
        out.add(HistoricalDictionaryCitation(work: trimmed, ref: '', edition: edition));
      }
    }
  }
  return out;
}

final _inlineCitationPattern = RegExp(
  r'\b('
  r'(?:Cic|Verg|Hor|Ov|Liv|Tac|Lucr|Sen|Aug|Aqu|Thom|Boeth|Arist|Plat|Pl|Porph|Hom|Soph|Eur|Hdt|Thuc|Xen|Plot|Procl|Philo|Alex|Philop|Sext|Alcin|Max|Pal|Eriug|Grosset|Abel|Eckh|Burid|Erasm|Luth|Grot|Desc|Montesq|Berk|Dign|Bhartr|Avic|Ghaz|Averr|Maim|Malebr|Nietz|Wittg|Heid|Gad|Haberm|Derr|Lev)\.(?:\s+[A-Z](?:[a-zA-Z]+\.?|(?=\s+[0-9IVX])))?'
  r'|(?:Cusa|Bruno|Locke|Mill|Peirce|Kripke)\s+[A-Z][a-zA-Z]+\.?'
  r'|(?:Gen|Exod|Lev|Num|Deut|Ps|Isa|Jer|Ezek|Matt|Mk|Lk|Jn|Rom|Gal|Heb|Rev)\.'
  r'|(?:Q\.|Qur\.|RV|AV|MBh\.|BG|YS|BSB|MMK|VP|ST|SCG|KrV|DRN|TIE|SuB|PU|SZ|WM|RPh|TJ|TKH)'
  r')\s+([0-9IVX]+(?:[.:,][0-9a-zA-Z]+)*(?:[ab]\d*)?)',
);

/// Filters [historicalDictionaryRegister] by optional [query],
/// [sourceLanguage], and [targetLanguage] (`SCH-08`).
List<HistoricalDictionaryEdition> lookupHistoricalDictionaries({
  String? query,
  String? sourceLanguage,
  String? targetLanguage,
}) {
  final needle = (query ?? '').trim().toLowerCase();
  final src = (sourceLanguage ?? '').trim().toLowerCase();
  final tgt = (targetLanguage ?? '').trim().toLowerCase();
  bool langMatch(String actual, String filter) {
    if (filter.isEmpty) return true;
    final a = actual.toLowerCase();
    if (a == filter) return true;
    if ((filter == 'he' || filter == 'hbo') && (a == 'he' || a == 'hbo')) return true;
    return false;
  }

  return [
    for (final d in historicalDictionaryRegister)
      if (langMatch(d.sourceLanguage, src) &&
          langMatch(d.targetLanguage, tgt) &&
          (needle.isEmpty ||
              d.id.toLowerCase().contains(needle) ||
              d.title.toLowerCase().contains(needle) ||
              d.author.toLowerCase().contains(needle) ||
              d.aliases.any((a) => a.toLowerCase().contains(needle))))
        d,
  ];
}

const Map<String, String> _citationWorkAbbreviations = {
  'arist. metaph.': 'work:aristotle/metaphysics',
  'arist. en': 'work:aristotle/nicomachean-ethics',
  'arist. eth. nic.': 'work:aristotle/nicomachean-ethics',
  'arist. da': 'work:aristotle/de-anima',
  'arist. an.': 'work:aristotle/de-anima',
  'arist. cat.': 'work:aristotle/categories',
  'arist. phys.': 'work:aristotle/physics',
  'arist. pol.': 'work:aristotle/politics',
  'arist. an. pr.': 'work:aristotle/prior-analytics',
  'arist. an. post.': 'work:aristotle/posterior-analytics',
  'arist. de int.': 'work:aristotle/de-interpretatione',
  'arist. poet.': 'work:aristotle/poetics',
  'arist. rhet.': 'work:aristotle/rhetoric',
  'arist. top.': 'work:aristotle/topics',
  'arist. cael.': 'work:aristotle/de-caelo',
  'arist. gc': 'work:aristotle/de-generatione-et-corruptione',
  'plat. resp.': 'work:plato/republic',
  'pl. resp.': 'work:plato/republic',
  'plat. tim.': 'work:plato/timaeus',
  'pl. tim.': 'work:plato/timaeus',
  'plat. phd.': 'work:plato/phaedo',
  'pl. phd.': 'work:plato/phaedo',
  'plat. phdr.': 'work:plato/phaedrus',
  'pl. phdr.': 'work:plato/phaedrus',
  'plat. soph.': 'work:plato/sophist',
  'pl. soph.': 'work:plato/sophist',
  'plat. men.': 'work:plato/meno',
  'pl. men.': 'work:plato/meno',
  'plat. symp.': 'work:plato/symposium',
  'pl. symp.': 'work:plato/symposium',
  'plat. parm.': 'work:plato/parmenides',
  'plat. tht.': 'work:plato/theaetetus',
  'plat. leg.': 'work:plato/laws',
  'porph. isag.': 'work:porphyry/isagoge',
  'plot. enn.': 'work:plotinus/enneads',
  'procl. et': 'work:proclus/elements-of-theology',
  'cic. tusc.': 'work:cicero/tusculanae-disputationes',
  'cic. off.': 'work:cicero/de-officiis',
  'cic. rep.': 'work:cicero/de-re-publica',
  'sen. ep.': 'work:seneca/epistulae-morales',
  'sen. vb': 'work:seneca/de-vita-beata',
  'alcin. did.': 'work:alcinous/didaskalikos',
  'max. amb.': 'work:maximus-confessor/ambigua',
  'pal. triads': 'work:gregory-palamas/triads',
  'boeth. cons.': 'work:boethius/consolatio-philosophiae',
  'aug. civ.': 'work:augustine/de-civitate-dei',
  'aug. conf.': 'work:augustine/confessiones',
  'aug. trin.': 'work:augustine/de-trinitate',
  'thom. st': 'work:thomas-aquinas/summa-theologiae',
  'aqu. st': 'work:thomas-aquinas/summa-theologiae',
  'st': 'work:thomas-aquinas/summa-theologiae',
  'thom. scg': 'work:thomas-aquinas/summa-contra-gentiles',
  'scg': 'work:thomas-aquinas/summa-contra-gentiles',
  'avic. shifa': 'work:ibn-sina/kitab-al-shifa',
  'avic. najat': 'work:ibn-sina/kitab-al-najat',
  'avic. isharat': 'work:ibn-sina/al-isharat-wa-l-tanbihat',
  'ghaz. tahafut': 'work:al-ghazali/tahafut-al-falasifa',
  'ghaz. mustasfa': 'work:al-ghazali/al-mustasfa',
  'averr. tt': 'work:ibn-rushd/tahafut-al-tahafut',
  'averr. kashf': 'work:ibn-rushd/kashf-an-manahij-al-adilla',
  'maim. guide': 'work:maimonides/guide-for-the-perplexed',
  'maim. mt': 'work:maimonides/mishneh-torah',
  'maim. millot': 'work:maimonides/millot-ha-higgayon',
  'maim. 8ch.': 'work:maimonides/eight-chapters',
  'ys': 'work:patanjali/yogasutra',
  'bsb': 'work:shankara/brahmasutrabhashya',
  'mmk': 'work:nagarjuna/mulamadhyamakakarika',
  'vp': 'work:bhartrhari/vakyapadiya',
  'bhartr. vp': 'work:bhartrhari/vakyapadiya',
  'dign. ps': 'work:dignaga/pramanasamuccaya',
  'ramanuja sb': 'work:ramanuja/sribhashya',
  'krv': 'work:kant/kritik-der-reinen-vernunft',
  'kpv': 'work:kant/kritik-der-praktischen-vernunft',
  'ku': 'work:kant/kritik-der-urteilskraft',
  'kant rel.': 'work:kant/religion-within-boundaries',
  'wdl': 'work:hegel/wissenschaft-der-logik',
  'hegel rph': 'work:hegel/philosophy-of-right',
  'rph': 'work:hegel/philosophy-of-right',
  'gal. nat. fac.': 'work:galen/on-the-natural-faculties',
  'alex. da': 'work:alexander-of-aphrodisias/de-anima',
  'philop. in phys.': 'work:john-philoponus/in-physica',
  'sext. ph': 'work:sextus-empiricus/outlines-of-pyrrhonism',
  'parm. dk': 'work:parmenides/on-nature',
  'heracl. dk': 'work:heraclitus/fragments',
  'epicur. ep. men.': 'work:epicurus/letter-to-menoeceus',
  'lucr. drn': 'work:lucretius/de-rerum-natura',
  'drn': 'work:lucretius/de-rerum-natura',
  'eriug. periph.': 'work:john-scottus-eriugena/periphyseon',
  'grosset. luce': 'work:robert-grosseteste/de-luce',
  'abel. sn': 'work:peter-abelard/sic-et-non',
  'eckh. pr.': 'work:meister-eckhart/deutsche-predigten',
  'eckh. bgt': 'work:meister-eckhart/buch-der-goettlichen-troestung',
  'eckh. op.': 'work:meister-eckhart/opus-tripartitum',
  'ficino tp': 'work:marsilio-ficino/theologia-platonica',
  'pico oratio': 'work:pico-della-mirandola/oratio-de-hominis-dignitate',
  'erasm. la': 'work:erasmus/de-libero-arbitrio',
  'luth. sa': 'work:martin-luther/de-servo-arbitrio',
  'bacon no': 'work:francis-bacon/novum-organum',
  'biruni ind.': 'work:al-biruni/india',
  'ashari luma': 'work:al-ashari/kitab-al-luma',
  'misk. tahdhib': 'work:miskawayh/tahdhib-al-akhlaq',
  'razi mabahith': 'work:fakhr-al-din-al-razi/al-mabahith-al-mashriqiyya',
  'tusi akhlaq': 'work:nasir-al-din-al-tusi/akhlaq-i-nasiri',
  'suhr. ishraq': 'work:suhrawardi/hikmat-al-ishraq',
  'sadra asfar': 'work:mulla-sadra/al-asfar-al-arbaa',
  'ibn arabi fusus': 'work:ibn-arabi/fusus-al-hikam',
  'ibn bajja tadbir': 'work:ibn-bajja/tadbir-al-mutawahhid',
  'khaldun muq.': 'work:ibn-khaldun/muqaddima',
  'scotus ord.': 'work:john-duns-scotus/ordinatio',
  'ockham sl': 'work:william-of-ockham/summa-logicae',
  'cusa doct. ign.': 'work:nicholas-of-cusa/de-docta-ignorantia',
  'cusa di': 'work:nicholas-of-cusa/de-docta-ignorantia',
  'cusa coni.': 'work:nicholas-of-cusa/de-coniecturis',
  'cusa vd': 'work:nicholas-of-cusa/de-visione-dei',
  'cusa id.': 'work:nicholas-of-cusa/idiota-de-mente',
  'cusa poss.': 'work:nicholas-of-cusa/trialogus-de-possest',
  'cusa na': 'work:nicholas-of-cusa/de-li-non-aliud',
  'cusa apol.': 'work:nicholas-of-cusa/apologia-doctae-ignorantiae',
  'bruno causa': 'work:giordano-bruno/de-la-causa',
  'malebr. rv': 'work:malebranche/de-la-recherche-de-la-verite',
  'spinoza eth.': 'work:spinoza/ethica',
  'spinoza ttp': 'work:spinoza/tractatus-theologico-politicus',
  'spinoza tie': 'work:spinoza/tractatus-de-intellectus-emendatione',
  'tie': 'work:spinoza/tractatus-de-intellectus-emendatione',
  'leibniz mon.': 'work:leibniz/monadologie',
  'leibniz theod.': 'work:leibniz/theodicee',
  'hobbes lev.': 'work:thomas-hobbes/leviathan',
  'locke ess.': 'work:john-locke/essay-concerning-human-understanding',
  'berk. princ.': 'work:george-berkeley/principles-of-human-knowledge',
  'hume tr.': 'work:david-hume/treatise-of-human-nature',
  'montesq. el': 'work:montesquieu/esprit-des-lois',
  'rousseau cs': 'work:rousseau/social-contract',
  'nietz. z': 'work:nietzsche/zarathustra',
  'husserl ideen': 'work:edmund-husserl/ideen',
  'frege sub': 'work:gottlob-frege/uber-sinn-und-bedeutung',
  'sub': 'work:gottlob-frege/uber-sinn-und-bedeutung',
  'wittg. pu': 'work:ludwig-wittgenstein/philosophical-investigations',
  'pu': 'work:ludwig-wittgenstein/philosophical-investigations',
  'heid. sz': 'work:martin-heidegger/sein-und-zeit',
  'sz': 'work:martin-heidegger/sein-und-zeit',
  'sartre en': 'work:sartre/etre-et-neant',
  'arendt hc': 'work:arendt/human-condition',
  'gad. wm': 'work:hans-georg-gadamer/wahrheit-und-methode',
  'wm': 'work:hans-georg-gadamer/wahrheit-und-methode',
  'haberm. tkh': 'work:habermas/theorie-des-kommunikativen-handelns',
  'tkh': 'work:habermas/theorie-des-kommunikativen-handelns',
  'derr. gram.': 'work:derrida/de-la-grammatologie',
  'lev. ti': 'work:emmanuel-levinas/totalite-et-infini',
  'popper lf': 'work:karl-popper/logik-der-forschung',
  'rawls tj': 'work:john-rawls/a-theory-of-justice',
  'tj': 'work:john-rawls/a-theory-of-justice',
  'arist. se': 'work:aristotle/sophistici-elenchi',
  'plat. euthyphr.': 'work:plato/euthyphro',
  'pl. euthyphr.': 'work:plato/euthyphro',
  'cic. top.': 'work:cicero/topica',
  'burid. phys.': 'work:jean-buridan/quaestiones-in-physicam',
  'grot. ibp': 'work:hugo-grotius/de-iure-belli-ac-pacis',
  'desc. disc.': 'work:descartes/discours-de-la-methode',
  'locke tt': 'work:john-locke/two-treatises-of-government',
  'mill lib.': 'work:john-stuart-mill/on-liberty',
  'peirce cp': 'work:charles-sanders-peirce/collected-papers',
  'kripke nn': 'work:saul-kripke/naming-and-necessity',
};

/// Resolves an abbreviated primary-source citation (e.g. `Arist. Metaph.`,
/// `Cic. Tusc.`, `Thom. ST`, `Maim. Guide`, `YS`, `BSB`) to a canonical
/// `SCH-04` [ScholarlyWorkRecord.id], or `null` if no verified match exists
/// (`SCH-08 × SCH-04`).
String? resolveCitationWorkId(HistoricalDictionaryCitation citation) {
  final raw = citation.work.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (raw.isEmpty) return null;
  final lower = raw.toLowerCase();
  final direct = _citationWorkAbbreviations[lower] ?? _citationWorkAbbreviations['$lower.'];
  if (direct != null) {
    return lookupScholarlyWork(direct)?.id;
  }
  return lookupScholarlyWork(raw)?.id ?? resolveLocusWorkId(raw);
}

/// Extracts candidate primary-source citations embedded inside raw historical
/// dictionary prose when explicit `sense` annotations are absent (`SCH-08`).
List<HistoricalDictionaryCitation> extractInlineDictionaryCitations(
  String articleText, {
  String edition = '',
}) {
  if (articleText.isEmpty) return const [];
  final out = <HistoricalDictionaryCitation>[];
  final seen = <String>{};
  for (final m in _inlineCitationPattern.allMatches(articleText)) {
    final work = m.group(1)!.trim();
    final ref = m.group(2)!.trim();
    final key = '$work|$ref';
    if (!seen.add(key)) continue;
    out.add(HistoricalDictionaryCitation(work: work, ref: ref, edition: edition));
  }
  return out;
}

String _dictTsvCell(String s) => s.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
String _dictMdCell(String s) => s.replaceAll('|', r'\|').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

/// Exports registered [dictionaries] metadata as UTF-8 TSV (`SCH-08`).
String exportHistoricalDictionariesTsv(List<HistoricalDictionaryEdition> dictionaries) {
  final out = StringBuffer(
    'id\ttitle\tauthor\tyear\tsource_language\ttarget_language\tlicence\tedition\tsource_url\n',
  );
  for (final d in dictionaries) {
    out.writeln(
      [
        _dictTsvCell(d.id),
        _dictTsvCell(d.title),
        _dictTsvCell(d.author),
        _dictTsvCell(d.publicationYear),
        _dictTsvCell(d.sourceLanguage),
        _dictTsvCell(d.targetLanguage),
        _dictTsvCell(d.licence),
        _dictTsvCell(d.edition),
        _dictTsvCell(d.sourceUrl),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Formats registered [dictionaries] metadata as a Markdown table (`SCH-08`).
String exportHistoricalDictionariesMarkdown(List<HistoricalDictionaryEdition> dictionaries) {
  final out = StringBuffer()
    ..writeln('# Historical Dictionary Register (${dictionaries.length})')
    ..writeln();
  if (dictionaries.isEmpty) {
    out.writeln('_No matching historical dictionaries._');
    return out.toString();
  }
  out
    ..writeln('| ID | Title | Author | Year | Languages | Licence |')
    ..writeln('|---|---|---|---|---|---|');
  for (final d in dictionaries) {
    out.writeln(
      '| `${_dictMdCell(d.id)}` | ${_dictMdCell(d.title)} | ${_dictMdCell(d.author)} | '
      '${_dictMdCell(d.publicationYear)} | `${d.sourceLanguage}` → `${d.targetLanguage}` | '
      '`${_dictMdCell(d.licence)}` |',
    );
  }
  return out.toString();
}

/// Exports extracted or parsed dictionary [citations] with resolved canonical
/// `SCH-04` work IDs as UTF-8 TSV (`SCH-08 × SCH-04`).
String exportResolvedCitationsTsv(List<HistoricalDictionaryCitation> citations) {
  final out = StringBuffer('work\tref\tresolved_work_id\tquote\tedition\n');
  for (final c in citations) {
    out.writeln(
      [
        _dictTsvCell(c.work),
        _dictTsvCell(c.ref),
        _dictTsvCell(resolveCitationWorkId(c) ?? ''),
        _dictTsvCell(c.quote),
        _dictTsvCell(c.edition),
      ].join('\t'),
    );
  }
  return out.toString();
}

/// Formats extracted or parsed dictionary [citations] with resolved canonical
/// `SCH-04` work IDs as a Markdown table (`SCH-08 × SCH-04`).
String exportResolvedCitationsMarkdown(List<HistoricalDictionaryCitation> citations) {
  final resolved = citations.where((c) => resolveCitationWorkId(c) != null).length;
  final out = StringBuffer()
    ..writeln('# Resolved Historical Dictionary Citations')
    ..writeln()
    ..writeln('- Extracted: **${citations.length}** · Resolved to canonical works: **$resolved**')
    ..writeln();
  if (citations.isEmpty) {
    out.writeln('_No citations found._');
    return out.toString();
  }
  out
    ..writeln('| Citation | Reference | Canonical Work ID |')
    ..writeln('|---|---|---|');
  for (final c in citations) {
    final wid = resolveCitationWorkId(c);
    out.writeln(
      '| ${_dictMdCell(c.work)} | ${_dictMdCell(c.ref)} | '
      '${wid == null ? '—' : '`${_dictMdCell(wid)}`'} |',
    );
  }
  return out.toString();
}

/// Exports matched [HistoricalDictionaryEntry] records and their distinct
/// senses as formula-safe UTF-8 TSV (`SCH-08`).
String exportHistoricalDictionaryEntriesTsv(List<HistoricalDictionaryEntry> entries) {
  final out = StringBuffer(
    'dictionary_id\tedition\tlemma\theadword\tlanguage\tpos\tref\tsense_id\tstatus\tdefinition\tlicence\n',
  );
  for (final e in entries) {
    if (e.senses.isEmpty) {
      out.writeln(
        [
          _dictTsvCell(e.dictionaryId),
          _dictTsvCell(e.edition),
          _dictTsvCell(e.lemma),
          _dictTsvCell(e.headword),
          _dictTsvCell(e.language),
          _dictTsvCell(e.partOfSpeech),
          _dictTsvCell(e.ref),
          '',
          '',
          _dictTsvCell(e.excerpt),
          _dictTsvCell(e.licence),
        ].join('\t'),
      );
      continue;
    }
    for (final s in e.senses) {
      out.writeln(
        [
          _dictTsvCell(e.dictionaryId),
          _dictTsvCell(e.edition),
          _dictTsvCell(e.lemma),
          _dictTsvCell(e.headword),
          _dictTsvCell(e.language),
          _dictTsvCell(e.partOfSpeech),
          _dictTsvCell(e.ref),
          _dictTsvCell(s.id),
          _dictTsvCell(s.status.name),
          _dictTsvCell(s.definition),
          _dictTsvCell(e.licence),
        ].join('\t'),
      );
    }
  }
  return out.toString();
}

/// Formats matched [HistoricalDictionaryEntry] records and their distinct
/// senses as Markdown (`SCH-08`).
String exportHistoricalDictionaryEntriesMarkdown(List<HistoricalDictionaryEntry> entries) {
  final out = StringBuffer()
    ..writeln('# Historical Dictionary Entries (${entries.length})')
    ..writeln();
  if (entries.isEmpty) {
    out.writeln('_No matching historical dictionary entries._');
    return out.toString();
  }
  for (final e in entries) {
    final posPart = e.partOfSpeech.isEmpty ? '' : ' · *${_dictMdCell(e.partOfSpeech)}*';
    out.writeln(
      '## ${_dictMdCell(e.headword)} (`${_dictMdCell(e.dictionaryId)}` · ${_dictMdCell(e.edition)})$posPart',
    );
    out.writeln();
    for (final s in e.senses) {
      final def = _dictMdCell(s.definition);
      final prefix = hasLeadingSenseMarker(def) ? '' : '**${_dictMdCell(s.id)}.** ';
      out.writeln('- $prefix$def _(${s.status.name})_');
    }
    out.writeln();
    out.writeln('_Licence: `${_dictMdCell(e.licence)}` · ${_dictMdCell(e.attribution)}_');
    out.writeln();
  }
  return out.toString();
}

/// Normalizes heterogeneous dictionary POS/morph tags (WORDS `V`/`N`/`ADJ`,
/// WordNet `v`/`n`/`a`/`s`/`r`, STEPBible `V-PAI-3S`/`N-NSM`, HebrewStrong
/// `n-m`/`v`, Wiktionary `Substantiv`/`Adjektiv`/`verbe`, etc.) to canonical
/// lowercase POS tokens (`noun`, `verb`, `adjective`, `adverb`, `preposition`,
/// `conjunction`, `pronoun`, `interjection`, `numeral`, `particle`, `article`).
String normalizeLexiconPos(String raw) {
  final cleaned = raw.trim().toLowerCase();
  if (cleaned.isEmpty) return '';
  final first = cleaned
      .split(RegExp(r'[\s,;/|()]+'))
      .map((s) => s.trim())
      .firstWhere((s) => s.isNotEmpty, orElse: () => '');
  if (first.isEmpty) return '';
  final head = first.split('-').first;
  switch (head) {
    case 'n':
    case 'noun':
    case 'nn':
    case 'nns':
    case 'nnp':
    case 'subst':
    case 'substantiv':
    case 'nom':
    case 'name':
    case 'proper':
    case 'np':
    case 'n_prop':
      return 'noun';
    case 'v':
    case 'vb':
    case 'vbd':
    case 'vbg':
    case 'vbn':
    case 'vbp':
    case 'vbz':
    case 'verb':
    case 'verbe':
    case 'vpack':
      return 'verb';
    case 'a':
    case 's':
    case 'adj':
    case 'adjective':
    case 'adjektiv':
    case 'adjectif':
    case 'jj':
      return 'adjective';
    case 'r':
    case 'adv':
    case 'adverb':
    case 'adverbe':
    case 'rb':
      return 'adverb';
    case 'prep':
    case 'preposition':
    case 'präposition':
    case 'préposition':
    case 'adp':
      return 'preposition';
    case 'conj':
    case 'conjunction':
    case 'konjunktion':
    case 'conjonction':
    case 'cconj':
    case 'sconj':
      return 'conjunction';
    case 'pron':
    case 'pronoun':
    case 'pronomen':
    case 'pronom':
    case 'pack':
      return 'pronoun';
    case 'interj':
    case 'intj':
    case 'interjection':
    case 'interjektion':
      return 'interjection';
    case 'num':
    case 'numeral':
    case 'numerale':
    case 'number':
      return 'numeral';
    case 'part':
    case 'prt':
    case 'particle':
    case 'partikel':
    case 'particule':
    case 'ptcl':
      return 'particle';
    case 'art':
    case 'article':
    case 'artikel':
    case 'det':
      return 'article';
  }
  if (cleaned.startsWith('n.') || cleaned.contains('noun') || cleaned.contains('substantiv')) {
    return 'noun';
  }
  if (cleaned.startsWith('v.') || cleaned.contains('verb')) return 'verb';
  if (cleaned.startsWith('adj') || cleaned.contains('adjektiv') || cleaned.contains('adjectif')) {
    return 'adjective';
  }
  if (cleaned.startsWith('adv')) return 'adverb';
  if (cleaned.startsWith('prep') || cleaned.contains('präposition')) return 'preposition';
  if (cleaned.startsWith('conj') || cleaned.contains('konjunktion')) return 'conjunction';
  if (cleaned.startsWith('pron')) return 'pronoun';
  return cleaned;
}

/// Whether a dictionary entry's raw or normalized POS [entryPos] matches a
/// user/CLI/GUI POS [filter] (e.g. `verb`, `v`, `noun`, `adj`).
bool matchesLexiconPos(String entryPos, String filter) {
  final want = filter.trim().toLowerCase();
  if (want.isEmpty) return true;
  final actual = entryPos.trim().toLowerCase();
  if (actual.isEmpty) return false;
  if (actual == want) return true;
  final normWant = normalizeLexiconPos(want);
  final normActual = normalizeLexiconPos(actual);
  if (normWant.isNotEmpty && normActual == normWant) return true;
  for (final part in actual.split(RegExp(r'[\s,;/|]+'))) {
    final p = part.trim();
    if (p.isEmpty) continue;
    if (p == want || (normWant.isNotEmpty && normalizeLexiconPos(p) == normWant)) return true;
  }
  return normWant.isEmpty && actual.contains(want);
}

final _leadingSenseMarkerRe = RegExp(r'^(?:\d+|[IVXLC]+|[A-Za-z])[.)]\s+');

/// Whether [text] already starts with a visible sense number or letter marker
/// (`1. `, `2) `, `I. `, `a) `), so CLI and GUI renderers avoid prepending a
/// duplicate ordinal like `1. 1. ...`.
bool hasLeadingSenseMarker(String text) => _leadingSenseMarkerRe.hasMatch(text.trimLeft());

/// Returns the best available part-of-speech / morph string for [passage] in
/// [dictionary], checking the `pos` layer, explicit `lexical` annotation,
/// `wordnet`/`sense` annotations, `head.morph`, and `morph` layer.
String entryPosOf(Pack dictionary, int passage) {
  final start = dictionary.start(passage);
  if (start >= dictionary.end(passage)) return '';
  final posVal = (dictionary.layer('pos')?.value(start) ?? '').trim();
  if (posVal.isNotEmpty) return posVal;
  String? fromLexical;
  String? fromSenseOrWn;
  String? fromHead;
  for (final a in dictionary.annotationsOf(passage)) {
    if (a.type == 'lexical' && fromLexical == null) {
      final raw = a.data['json'];
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            final p = (decoded['partOfSpeech'] as String? ?? '').trim();
            if (p.isNotEmpty) fromLexical = p;
          }
        } on FormatException {
          // Ignore malformed lexical JSON.
        }
      }
    } else if ((a.type == 'wordnet' || a.type == 'sense') && fromSenseOrWn == null) {
      final p = (a.data['pos'] ?? '').trim();
      if (p.isNotEmpty) fromSenseOrWn = p;
    } else if (a.type == 'head' && fromHead == null) {
      final m = (a.data['morph'] ?? '').trim();
      if (m.isNotEmpty) fromHead = m;
    }
  }
  if (fromLexical != null) return fromLexical;
  if (fromSenseOrWn != null) return fromSenseOrWn;
  if (fromHead != null) return fromHead;
  final morph = (dictionary.layer('morph')?.value(start) ?? '').trim();
  if (morph.isNotEmpty) return morph;
  final textLayer = dictionary.layer('text');
  if (textLayer != null && start + 1 < dictionary.end(passage)) {
    final synsetPos = <String>{};
    for (var t = start + 1; t < dictionary.end(passage); t++) {
      final line = textLayer.value(t).trim();
      if (latinSynsetPos(line) == null) continue;
      for (final s in latinSynsets(line)) {
        final p = latinSynsetPos(s);
        if (p != null) synsetPos.add(normalizeLexiconPos(p));
      }
    }
    if (synsetPos.isNotEmpty) return synsetPos.join(', ');
  }
  return '';
}

/// Returns the editorial/OCR review status for [passage] in [dictionary],
/// checking `head.review`, the `review` token layer (e.g. Sophocles/Thayer),
/// and pack-level `needs_review` metadata in [PackInfo] (for already-built OCR
/// packs whose TEI `<note>` omitted `type="review"`).
String entryReviewStatusOf(Pack dictionary, int passage, {Annotation? headAnn}) {
  final head =
      headAnn ?? dictionary.annotationsOf(passage).where((a) => a.type == 'head').firstOrNull;
  final fromHead = (head?.data['review'] ?? '').trim();
  if (fromHead.isNotEmpty) return fromHead;
  final start = dictionary.start(passage);
  if (start < dictionary.end(passage)) {
    final fromLayer = (dictionary.layer('review')?.value(start) ?? '').trim();
    if (fromLayer.isNotEmpty) return fromLayer;
  }
  final info = dictionary.info;
  final meta = '${info.title} ${info.edition ?? ''} ${info.attribution} ${info.notes.join(' ')}'
      .toLowerCase();
  if (meta.contains('needs_review') || meta.contains('needs review')) {
    return 'needs_review';
  }
  return '';
}

final _latinSynsetPrefixRe = RegExp(
  r'^\[(?:noun|verb|adj|adv)(?: \[\d+\])?\]\s+',
  caseSensitive: false,
);

List<HistoricalDictionarySense> _expandLatinWordNetSenses(
  List<HistoricalDictionarySense> raw, {
  required String edition,
  required bool extractCitations,
}) {
  if (!raw.any((s) => latinSynsetPos(s.definition) != null)) return raw;
  final expanded = <HistoricalDictionarySense>[];
  for (final s in raw) {
    if (latinSynsetPos(s.definition) == null) {
      expanded.add(s);
      continue;
    }
    final parts = latinSynsets(s.definition).toList(growable: false);
    for (var j = 0; j < parts.length; j++) {
      final syn = parts[j];
      final posTag = latinSynsetPos(syn);
      final normPos = posTag == null ? '' : normalizeLexiconPos(posTag);
      final body = syn.replaceFirst(_latinSynsetPrefixRe, '').trim();
      final domain = [
        if (s.domain.isNotEmpty) s.domain,
        if (normPos.isNotEmpty && !matchesLexiconPos(s.domain, normPos)) normPos,
      ].join(', ');
      expanded.add(
        HistoricalDictionarySense(
          id: parts.length == 1 ? s.id : '${s.id}.${j + 1}',
          definition: syn,
          gloss: _conciseGloss(body.isNotEmpty ? body : syn),
          domain: domain,
          citations: extractCitations
              ? extractInlineDictionaryCitations(syn, edition: edition)
              : const <HistoricalDictionaryCitation>[],
          status: s.status,
        ),
      );
    }
  }
  return expanded;
}

String _conciseGloss(String text) {
  final line = text.split('\n').first.trim();
  final cleaned = line
      .replaceFirst(RegExp(r'^(?:–\s*)?(?:\d+[.)]|[A-Za-z][.)]|[IVXLC]+[.)])\s+'), '')
      .trim();
  final source = cleaned.isNotEmpty ? cleaned : line;
  if (source.length <= 160) return source;
  return '${String.fromCharCodes(source.runes.take(156))}…';
}

/// Extracts distinct structured senses for article [passage] in a lexicon
/// [dictionary], reading explicit `sense`, `lexical`, and `wordnet` annotations
/// first and falling back to `sensePath` / `teiSense` layers for older packs.
List<HistoricalDictionarySense> extractArticleSenses(
  Pack dictionary,
  int passage, {
  String edition = '',
  bool defaultCandidate = false,
  bool extractCitations = true,
}) {
  final anns = dictionary.annotationsOf(passage).toList(growable: false);
  final senses = <HistoricalDictionarySense>[];
  var senseIdx = 0;

  // 1. Explicit `sense` annotations (UBS Greek/Hebrew, Ramminger, etc.).
  for (final a in anns) {
    if (a.type != 'sense') continue;
    senseIdx++;
    final gloss = (a.data['gloss'] ?? '').trim();
    final explicitDef = (a.data['definition'] ?? a.data['text'] ?? '').trim();
    final spanText = a.end > a.start ? dictionary.text(a.start, a.end).trim() : '';
    final def = explicitDef.isNotEmpty ? explicitDef : (spanText.isNotEmpty ? spanText : gloss);
    final domain = (a.data['domain'] ?? a.data['label'] ?? '').trim();
    final citeRaw = (a.data['citation'] ?? a.data['citations'] ?? '').trim();
    final citations = extractCitations
        ? parseHistoricalDictionaryCitations(citeRaw, edition: edition)
        : const <HistoricalDictionaryCitation>[];
    final statusRaw = (a.data['status'] ?? '').trim().toLowerCase();
    final status = switch (statusRaw) {
      'reviewed' || 'verified' => DictionarySenseStatus.reviewed,
      'candidate' || 'automatic' || 'needs_review' => DictionarySenseStatus.candidate,
      _ => defaultCandidate ? DictionarySenseStatus.candidate : DictionarySenseStatus.editorial,
    };
    senses.add(
      HistoricalDictionarySense(
        id: (a.data['id'] ?? '$senseIdx').trim(),
        definition: def,
        gloss: gloss.isNotEmpty ? gloss : _conciseGloss(def),
        domain: domain,
        citations: citations,
        status: status,
      ),
    );
  }
  if (senses.isNotEmpty) {
    return _expandLatinWordNetSenses(senses, edition: edition, extractCitations: extractCitations);
  }

  // 2. Explicit `lexical` annotation (LexicalEntryRecord JSON).
  for (final a in anns) {
    if (a.type != 'lexical') continue;
    final raw = a.data['json'];
    if (raw == null || raw.isEmpty) continue;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) continue;
      final record = LexicalEntryRecord.fromJson(decoded.cast<String, Object?>());
      if (record.senses.isEmpty) continue;
      for (final (i, s) in record.senses.indexed) {
        final def = s.definition.trim();
        if (def.isEmpty) continue;
        final isCandidate = defaultCandidate || record.provisional || s.provisional;
        senses.add(
          HistoricalDictionarySense(
            id: s.id.trim().isNotEmpty ? s.id.trim() : '${i + 1}',
            definition: def,
            gloss: _conciseGloss(def),
            domain: s.labels.join(', '),
            citations: extractCitations
                ? extractInlineDictionaryCitations(def, edition: edition)
                : const <HistoricalDictionaryCitation>[],
            status: isCandidate ? DictionarySenseStatus.candidate : DictionarySenseStatus.editorial,
          ),
        );
      }
      if (senses.isNotEmpty) {
        return _expandLatinWordNetSenses(
          senses,
          edition: edition,
          extractCitations: extractCitations,
        );
      }
    } on FormatException {
      // Malformed JSON must not hide fallbacks.
    }
  }

  // 3. Native `wordnet` annotations (WN-LMF WordNet packs).
  final wnAnns = [
    for (final a in anns)
      if (a.type == 'wordnet') a,
  ]..sort((a, b) => a.start.compareTo(b.start));
  if (wnAnns.isNotEmpty) {
    for (final a in wnAnns) {
      senseIdx++;
      final spanText = a.end > a.start ? dictionary.text(a.start, a.end).trim() : '';
      final def = spanText.isNotEmpty
          ? spanText
          : (a.data['definition'] ?? a.data['gloss'] ?? '').trim();
      if (def.isEmpty) continue;
      final statusRaw = (a.data['definition_status'] ?? '').trim().toLowerCase();
      final status = (defaultCandidate || statusRaw == 'unreviewed')
          ? DictionarySenseStatus.candidate
          : DictionarySenseStatus.editorial;
      final id = (a.data['sense'] ?? a.data['synset'] ?? '$senseIdx').trim();
      final labels = [
        if ((a.data['pos'] ?? '').trim().isNotEmpty) a.data['pos']!.trim(),
        if ((a.data['synset'] ?? '').trim().isNotEmpty) a.data['synset']!.trim(),
      ];
      senses.add(
        HistoricalDictionarySense(
          id: id.isNotEmpty ? id : '$senseIdx',
          definition: def,
          gloss: _conciseGloss(def),
          domain: labels.join(', '),
          status: status,
        ),
      );
    }
    if (senses.isNotEmpty) {
      return _expandLatinWordNetSenses(
        senses,
        edition: edition,
        extractCitations: extractCitations,
      );
    }
  }

  // 4. Fallback for older Abbott-Smith packs using the `sensePath` layer.
  final textLayer = dictionary.layer('text');
  final sensePath = dictionary.layer('sensePath');
  if (sensePath != null && textLayer != null) {
    final start = dictionary.start(passage), end = dictionary.end(passage);
    for (var t = start + 1; t < end; t++) {
      final path = sensePath.value(t).trim();
      if (path.isEmpty) continue;
      final line = textLayer.value(t).trim();
      if (line.isEmpty) continue;
      senseIdx++;
      senses.add(
        HistoricalDictionarySense(
          id: path,
          definition: line,
          gloss: _conciseGloss(line),
          citations: extractCitations
              ? extractInlineDictionaryCitations(line, edition: edition)
              : const <HistoricalDictionaryCitation>[],
          status: defaultCandidate
              ? DictionarySenseStatus.candidate
              : DictionarySenseStatus.editorial,
        ),
      );
    }
    if (senses.isNotEmpty) {
      return _expandLatinWordNetSenses(
        senses,
        edition: edition,
        extractCitations: extractCitations,
      );
    }
  }

  // 5. Fallback for legacy TEI packs that marked definition lines via `teiSense`.
  final teiSense = dictionary.layer('teiSense');
  if (teiSense != null && textLayer != null) {
    final start = dictionary.start(passage), end = dictionary.end(passage);
    for (var t = start + 1; t < end; t++) {
      if (teiSense.value(t) != '1') continue;
      final line = textLayer.value(t).trim();
      if (line.isEmpty) continue;
      senseIdx++;
      senses.add(
        HistoricalDictionarySense(
          id: '$senseIdx',
          definition: line,
          gloss: _conciseGloss(line),
          citations: extractCitations
              ? extractInlineDictionaryCitations(line, edition: edition)
              : const <HistoricalDictionaryCitation>[],
          status: defaultCandidate
              ? DictionarySenseStatus.candidate
              : DictionarySenseStatus.editorial,
        ),
      );
    }
  }
  return _expandLatinWordNetSenses(senses, edition: edition, extractCitations: extractCitations);
}

/// One matched headword/lemma entry from [searchLexiconLemmas], preserving
/// homograph labels, POS, root, review status, and distinct senses.
class LexiconLemmaHit {
  const LexiconLemmaHit({
    required this.dictionaryId,
    required this.passage,
    required this.ref,
    required this.headword,
    required this.lemma,
    required this.language,
    required this.senses,
    this.articleLabel = '',
    this.partOfSpeech = '',
    this.root = '',
    this.gloss = '',
    this.reviewStatus = '',
    this.matchRank = 0,
  });

  final String dictionaryId;
  final int passage;
  final String ref;
  final String headword;
  final String lemma;
  final String language;
  final List<HistoricalDictionarySense> senses;
  final String articleLabel;
  final String partOfSpeech;
  final String root;
  final String gloss;
  final String reviewStatus;
  final int matchRank;

  int get senseCount => senses.length;

  Map<String, Object?> toJson() => {
    'dictionary': dictionaryId,
    'ref': ref,
    'headword': headword,
    'lemma': lemma,
    'language': language,
    if (articleLabel.isNotEmpty) 'articleLabel': articleLabel,
    if (partOfSpeech.isNotEmpty) 'pos': partOfSpeech,
    if (root.isNotEmpty) 'root': root,
    if (gloss.isNotEmpty) 'gloss': gloss,
    if (reviewStatus.isNotEmpty) 'reviewStatus': reviewStatus,
    'senseCount': senseCount,
    'senses': [for (final s in senses) s.toJson()],
  };
}

/// Paginated result of [searchLexiconLemmas].
class LexiconLemmaSearchPage {
  const LexiconLemmaSearchPage({
    required this.query,
    required this.total,
    required this.offset,
    required this.hasMore,
    required this.hits,
  });

  final String query;
  final int total;
  final int offset;
  final bool hasMore;
  final List<LexiconLemmaHit> hits;

  Map<String, Object?> toJson() => {
    'query': query,
    'total': total,
    'offset': offset,
    'hasMore': hasMore,
    'hits': [for (final h in hits) h.toJson()],
  };
}

/// Searches headwords and lemmas in an installed lexicon [dictionary] with
/// script/diacritic folding, optional `*` wildcards (e.g. `cre*`, `*log*`,
/// `ܡܠܟ*`, `جام*`), optional [pos] filtering, and distinct sense extraction.
LexiconLemmaSearchPage searchLexiconLemmas(
  Pack dictionary,
  String query, {
  String? pos,
  bool includeSubstring = true,
  int offset = 0,
  int limit = 50,
}) {
  final raw = query.trim();
  if (dictionary.info.references != 'lexicon' || dictionary.passageCount == 0 || limit <= 0) {
    return LexiconLemmaSearchPage(
      query: raw,
      total: 0,
      offset: offset < 0 ? 0 : offset,
      hasMore: false,
      hits: const [],
    );
  }
  final lang = dictionary.info.language;
  final hasWildcard = raw.contains('*');
  final folded = hasWildcard ? '' : fold(raw, lang);
  final composedLower = compose(raw.toLowerCase());
  final wildcardRe = hasWildcard ? _foldedWildcardPattern(raw, lang) : null;
  final wantPos = pos?.trim() ?? '';

  final lemmas = dictionary.layer('lemma');
  final rootLayer = dictionary.layer('root');
  final glossLayer = dictionary.layer('gloss');
  final textLayer = dictionary.layer('text')!;
  final edition = dictionary.info.edition ?? dictionary.info.title;

  final scored = <({int rank, int passage, String foldedHead, LexiconLemmaHit hit})>[];
  for (var p = 0; p < dictionary.passageCount; p++) {
    final start = dictionary.start(p), end = dictionary.end(p);
    if (start >= end) continue;
    final entryPos = entryPosOf(dictionary, p);
    if (wantPos.isNotEmpty && !matchesLexiconPos(entryPos, wantPos)) continue;

    final headAnn = dictionary.annotationsOf(p).where((a) => a.type == 'head').firstOrNull;
    final lemmaVal = (lemmas?.value(start) ?? '').trim();
    final headText = (headAnn?.data['text'] ?? '').trim();
    final headword = headText.isNotEmpty
        ? headText
        : (lemmaVal.isNotEmpty ? lemmaVal : textLayer.value(start).trim());
    final lemma = lemmaVal.isNotEmpty ? lemmaVal : dictionary.refs[p];
    final articleLabel = (headAnn?.data['articleLabel'] ?? '').trim();

    final foldedHead = fold(headword, lang);
    final foldedLemma = fold(lemma, lang);
    final foldedLabel = articleLabel.isEmpty ? '' : fold(articleLabel, lang);

    int? rank;
    if (raw.isEmpty) {
      rank = 2;
    } else if (wildcardRe != null) {
      if (wildcardRe.hasMatch(foldedLemma) ||
          wildcardRe.hasMatch(foldedHead) ||
          (foldedLabel.isNotEmpty && wildcardRe.hasMatch(foldedLabel))) {
        rank = 1;
      }
    } else {
      if (compose(lemma.toLowerCase()) == composedLower ||
          compose(headword.toLowerCase()) == composedLower ||
          (articleLabel.isNotEmpty && compose(articleLabel.toLowerCase()) == composedLower)) {
        rank = 0;
      } else if (folded.isNotEmpty &&
          (foldedLemma == folded || foldedHead == folded || foldedLabel == folded)) {
        rank = 1;
      } else if (folded.isNotEmpty &&
          (foldedLemma.startsWith(folded) ||
              foldedHead.startsWith(folded) ||
              foldedLabel.startsWith(folded))) {
        rank = 2;
      } else if (includeSubstring &&
          folded.length >= 2 &&
          (foldedLemma.contains(folded) ||
              foldedHead.contains(folded) ||
              foldedLabel.contains(folded))) {
        rank = 3;
      }
    }
    if (rank == null) continue;

    final reviewStatus = entryReviewStatusOf(dictionary, p, headAnn: headAnn);
    final senses = extractArticleSenses(
      dictionary,
      p,
      edition: edition,
      defaultCandidate: reviewStatus.toLowerCase() == 'needs_review',
      extractCitations: false,
    );
    final gloss = (glossLayer?.value(start) ?? '').trim().isNotEmpty
        ? glossLayer!.value(start).trim()
        : (senses.isNotEmpty
              ? (senses.first.gloss.isNotEmpty ? senses.first.gloss : senses.first.definition)
              : '');

    scored.add((
      rank: rank,
      passage: p,
      foldedHead: foldedLemma.isNotEmpty ? foldedLemma : foldedHead,
      hit: LexiconLemmaHit(
        dictionaryId: dictionary.info.id,
        passage: p,
        ref: dictionary.refs[p],
        headword: headword,
        lemma: lemma,
        language: lang,
        articleLabel: articleLabel,
        partOfSpeech: entryPos,
        root: (rootLayer?.value(start) ?? '').trim(),
        gloss: gloss,
        reviewStatus: reviewStatus,
        senses: List<HistoricalDictionarySense>.unmodifiable(senses),
        matchRank: rank,
      ),
    ));
  }

  scored.sort((a, b) {
    if (a.rank != b.rank) return a.rank.compareTo(b.rank);
    final byLen = a.foldedHead.length.compareTo(b.foldedHead.length);
    if (byLen != 0) return byLen;
    final byAlpha = a.foldedHead.compareTo(b.foldedHead);
    return byAlpha != 0 ? byAlpha : a.passage.compareTo(b.passage);
  });

  final safeOffset = offset < 0 ? 0 : offset;
  final pageHits = [for (final s in scored.skip(safeOffset).take(limit)) s.hit];
  return LexiconLemmaSearchPage(
    query: raw,
    total: scored.length,
    offset: safeOffset,
    hasMore: safeOffset + pageHits.length < scored.length,
    hits: List<LexiconLemmaHit>.unmodifiable(pageHits),
  );
}

RegExp? _foldedWildcardPattern(String query, String language) {
  final parts = query.split('*').map((p) => fold(p, language)).toList();
  if (parts.every((p) => p.isEmpty)) return RegExp(r'^.*$');
  final body = parts.map(RegExp.escape).join('.*');
  return RegExp('^$body\$');
}

/// Folds a sense query or definition text across Latin accents, Greek
/// diacritics, and Arabic/Hebrew/Syriac vowel marks so reverse meaning search
/// matches `grace` ↔ `grâce`, `λογος` ↔ `λόγος`, and `ملك` ↔ `مَلِك`.
String _foldForSenseSearch(String text, String language) {
  if (text.isEmpty) return '';
  final folded = fold(text, language);
  if (folded.isNotEmpty) return folded;
  return text.toLowerCase();
}

/// One matched individual sense inside an installed lexicon [Pack], returned by
/// [searchLexiconSenses] so scholars can jump from a meaning/gloss query straight
/// to the exact sense of a lemma.
class LexiconSenseHit {
  const LexiconSenseHit({
    required this.dictionaryId,
    required this.passage,
    required this.ref,
    required this.headword,
    required this.lemma,
    required this.language,
    required this.sense,
    this.articleLabel = '',
    this.partOfSpeech = '',
    this.root = '',
    this.reviewStatus = '',
    this.matchRank = 0,
  });

  final String dictionaryId;
  final int passage;
  final String ref;
  final String headword;
  final String lemma;
  final String language;
  final HistoricalDictionarySense sense;
  final String articleLabel;
  final String partOfSpeech;
  final String root;
  final String reviewStatus;
  final int matchRank;

  Map<String, Object?> toJson() => {
    'dictionary': dictionaryId,
    'ref': ref,
    'headword': headword,
    'lemma': lemma,
    'language': language,
    if (articleLabel.isNotEmpty) 'articleLabel': articleLabel,
    if (partOfSpeech.isNotEmpty) 'pos': partOfSpeech,
    if (root.isNotEmpty) 'root': root,
    if (reviewStatus.isNotEmpty) 'reviewStatus': reviewStatus,
    'sense': sense.toJson(),
  };
}

/// Paginated result of [searchLexiconSenses].
class LexiconSenseSearchPage {
  const LexiconSenseSearchPage({
    required this.query,
    required this.total,
    required this.offset,
    required this.hasMore,
    required this.hits,
  });

  final String query;
  final int total;
  final int offset;
  final bool hasMore;
  final List<LexiconSenseHit> hits;

  Map<String, Object?> toJson() => {
    'query': query,
    'total': total,
    'offset': offset,
    'hasMore': hasMore,
    'hits': [for (final h in hits) h.toJson()],
  };
}

/// Searches individual senses (glosses, definitions, domains) across an
/// installed lexicon [dictionary] (reverse meaning lookup), distinguishing
/// exact word-boundary matches from substring matches and preserving homograph
/// labels, POS, root, and `needs_review` status.
LexiconSenseSearchPage searchLexiconSenses(
  Pack dictionary,
  String query, {
  String? pos,
  int offset = 0,
  int limit = 50,
}) {
  final raw = query.trim();
  if (dictionary.info.references != 'lexicon' ||
      dictionary.passageCount == 0 ||
      raw.isEmpty ||
      limit <= 0) {
    return LexiconSenseSearchPage(
      query: raw,
      total: 0,
      offset: offset < 0 ? 0 : offset,
      hasMore: false,
      hits: const [],
    );
  }
  final lang = dictionary.info.language;
  final needleLower = raw.toLowerCase();
  final needleFolded = _foldForSenseSearch(raw, lang);
  final wordBoundaryRe = RegExp(
    '(?<![\\p{L}\\p{N}])${RegExp.escape(needleLower)}(?![\\p{L}\\p{N}])',
    unicode: true,
    caseSensitive: false,
  );
  final foldedBoundaryRe = needleFolded.isNotEmpty && needleFolded != needleLower
      ? RegExp(
          '(?<![\\p{L}\\p{N}])${RegExp.escape(needleFolded)}(?![\\p{L}\\p{N}])',
          unicode: true,
          caseSensitive: false,
        )
      : null;
  final wantPos = pos?.trim() ?? '';

  final lemmas = dictionary.layer('lemma');
  final glossLayer = dictionary.layer('gloss');
  final rootLayer = dictionary.layer('root');
  final textLayer = dictionary.layer('text')!;
  final edition = dictionary.info.edition ?? dictionary.info.title;

  bool quickTextMatch(String candidate) {
    if (candidate.isEmpty) return false;
    if (candidate.toLowerCase().contains(needleLower)) return true;
    if (needleFolded.isNotEmpty && _foldForSenseSearch(candidate, lang).contains(needleFolded)) {
      return true;
    }
    return false;
  }

  final scored = <({int rank, int passage, String senseId, LexiconSenseHit hit})>[];
  for (var p = 0; p < dictionary.passageCount; p++) {
    final start = dictionary.start(p), end = dictionary.end(p);
    if (start >= end) continue;
    final entryPos = entryPosOf(dictionary, p);
    if (wantPos.isNotEmpty && !matchesLexiconPos(entryPos, wantPos)) continue;

    // Fast passage-level pre-filter: skip JSON decoding & sense extraction when
    // neither the body text, gloss layer, nor sense/lexical annotation strings
    // contain the needle (raw or folded).
    final bodyRaw = start + 1 < end ? dictionary.text(start + 1, end) : '';
    final glossVal = (glossLayer?.value(start) ?? '').trim();
    var maybeMatch = quickTextMatch(bodyRaw) || quickTextMatch(glossVal);
    List<Annotation>? anns;
    if (!maybeMatch) {
      anns = dictionary.annotationsOf(p).toList(growable: false);
      for (final a in anns) {
        if (a.type == 'sense' || a.type == 'lexical' || a.type == 'wordnet') {
          for (final v in a.data.values) {
            if (quickTextMatch(v)) {
              maybeMatch = true;
              break;
            }
          }
          if (maybeMatch) break;
        }
      }
    }
    if (!maybeMatch) continue;

    anns ??= dictionary.annotationsOf(p).toList(growable: false);
    final headAnn = anns.where((a) => a.type == 'head').firstOrNull;
    final reviewStatus = entryReviewStatusOf(dictionary, p, headAnn: headAnn);
    var senses = extractArticleSenses(
      dictionary,
      p,
      edition: edition,
      defaultCandidate: reviewStatus.toLowerCase() == 'needs_review',
      extractCitations: false,
    );
    if (senses.isEmpty) {
      final body = bodyRaw.trim();
      if (body.isEmpty && glossVal.isEmpty) continue;
      senses = [
        HistoricalDictionarySense(
          id: '1',
          gloss: glossVal,
          definition: body.isNotEmpty ? body : glossVal,
          status: reviewStatus.toLowerCase() == 'needs_review'
              ? DictionarySenseStatus.candidate
              : DictionarySenseStatus.editorial,
        ),
      ];
    }

    final lemmaVal = (lemmas?.value(start) ?? '').trim();
    final headText = (headAnn?.data['text'] ?? '').trim();
    final headword = headText.isNotEmpty
        ? headText
        : (lemmaVal.isNotEmpty ? lemmaVal : textLayer.value(start).trim());
    final lemma = lemmaVal.isNotEmpty ? lemmaVal : dictionary.refs[p];
    final articleLabel = (headAnn?.data['articleLabel'] ?? '').trim();
    final root = (rootLayer?.value(start) ?? '').trim();

    for (final s in senses) {
      final sensePos = latinSynsetPos(s.definition);
      if (wantPos.isNotEmpty && sensePos != null && !matchesLexiconPos(sensePos, wantPos)) {
        continue;
      }
      final glossLower = s.gloss.toLowerCase();
      final defLower = s.definition.toLowerCase();
      final domainLower = s.domain.toLowerCase();
      final glossFolded = _foldForSenseSearch(s.gloss, lang);
      final defFolded = _foldForSenseSearch(s.definition, lang);
      final domainFolded = _foldForSenseSearch(s.domain, lang);
      int? rank;
      if (glossLower == needleLower || (needleFolded.isNotEmpty && glossFolded == needleFolded)) {
        rank = 0;
      } else if (wordBoundaryRe.hasMatch(s.gloss) ||
          wordBoundaryRe.hasMatch(s.domain) ||
          (foldedBoundaryRe != null &&
              (foldedBoundaryRe.hasMatch(glossFolded) ||
                  foldedBoundaryRe.hasMatch(domainFolded)))) {
        rank = 1;
      } else if (wordBoundaryRe.hasMatch(s.definition) ||
          (foldedBoundaryRe != null && foldedBoundaryRe.hasMatch(defFolded))) {
        rank = 2;
      } else if (needleLower.length >= 3 &&
          (glossLower.contains(needleLower) ||
              defLower.contains(needleLower) ||
              domainLower.contains(needleLower) ||
              (needleFolded.length >= 3 &&
                  (glossFolded.contains(needleFolded) ||
                      defFolded.contains(needleFolded) ||
                      domainFolded.contains(needleFolded))))) {
        rank = 3;
      }
      if (rank == null) continue;
      scored.add((
        rank: rank,
        passage: p,
        senseId: s.id,
        hit: LexiconSenseHit(
          dictionaryId: dictionary.info.id,
          passage: p,
          ref: dictionary.refs[p],
          headword: headword,
          lemma: lemma,
          language: lang,
          articleLabel: articleLabel,
          partOfSpeech: sensePos != null ? normalizeLexiconPos(sensePos) : entryPos,
          root: root,
          reviewStatus: reviewStatus,
          sense: s,
          matchRank: rank,
        ),
      ));
    }
  }

  scored.sort((a, b) {
    if (a.rank != b.rank) return a.rank.compareTo(b.rank);
    if (a.passage != b.passage) return a.passage.compareTo(b.passage);
    return a.senseId.compareTo(b.senseId);
  });

  final safeOffset = offset < 0 ? 0 : offset;
  final pageHits = [for (final s in scored.skip(safeOffset).take(limit)) s.hit];
  return LexiconSenseSearchPage(
    query: raw,
    total: scored.length,
    offset: safeOffset,
    hasMore: safeOffset + pageHits.length < scored.length,
    hits: List<LexiconSenseHit>.unmodifiable(pageHits),
  );
}

/// Editorial search hints for historical renderings. These broad associations
/// are neither dictionary attestations nor evidence of dependence on their own.
/// Forms are drawn from KJV, Segond, Luther, Vulgata and Reina-Valera.
enum ReceptionConcept {
  expectation,
  mercy,
  wrongdoing,
  memory,
  offspring,
  gift;

  static const _forms = {
    'en': [
      'wait waited hope hoped trust trusted confidence rely look',
      'mercy merciful forgive forgiven pardon compassion',
      'sin sins iniquity iniquities unrighteousness transgression transgressions',
      'remember remembered remembrance forget forgotten',
      'child children sons offspring',
      'give given gave gift',
    ],
    'de': [
      'hoffe hoffen hoffnung harre harren vertrauen vertraue trauen',
      'vergeben vergebe gnädig gnade erbarmen',
      'sünde sünden missetat missetaten untugend ungerechtigkeit',
      'gedenken gedenke vergessen',
      'kind kinder söhne',
      'gegeben geben gab gabe',
    ],
    'fr': [
      'espère espérer espérance confiance confierai confie attends',
      'pardonnerai pardonner pardon miséricorde compassion',
      'péché péchés iniquité iniquités transgressions',
      'souviendrai souvenir mémoire oublier',
      'enfant enfants fils',
      'don donné donnés donner',
    ],
    'la': [
      'exspectabo expectabo praestolabor præstolabor sperabo spero fidens confido',
      'propitiabor propitius misericors misericordia dimittam',
      'iniquitati iniquitatibus peccata peccati peccatorum peccatum',
      'memorabor memor obliviscar',
      'pueri filii filios liberi',
      'dedit dedi datum donum',
    ],
    'es': [
      'esperaré espero esperanza aguardaré confiaré confío confianza',
      'perdonaré perdón propicio misericordia',
      'pecado pecados maldad injusticias iniquidades',
      'acordaré recordaré memoria olvidaré',
      'hijos niños',
      'dio dado dar don',
    ],
  };

  static final _lookup = {
    for (final entry in _forms.entries)
      entry.key: {
        for (final concept in values)
          for (final form in entry.value[concept.index].split(' ')) fold(form, entry.key): concept,
      },
  };
  static final _separator = RegExp(r'[^\p{L}]+', unicode: true);

  static Set<ReceptionConcept> inText(String text, String language) {
    final words = _lookup[language.toLowerCase().split('-').first];
    if (words == null) return const {};
    return {
      // Split before folding so elisions like j’espère retain the verb.
      for (final w in text.split(_separator)) ?words[fold(w, language)],
    };
  }
}
