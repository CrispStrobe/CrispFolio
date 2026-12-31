/// Historical dictionary entries carrying structured edition, lemma, sense,
/// primary citation, attribution, and licence metadata (`SCH-08`).
///
/// Pure Dart, no `dart:io`.
library;

import 'fold.dart';
import 'pack.dart';
import 'unicode.dart';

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
    aliases: ['Lewis 1890'],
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
  final posLayer = dictionary.layer('pos');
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
    final headword = lemmaVal.isNotEmpty ? lemmaVal : textLayer.value(start).trim();
    final lemma = lemmaVal.isNotEmpty ? lemmaVal : ref;

    if (rawQuery.isNotEmpty) {
      final matchesExact =
          compose(lemma.toLowerCase()) == composedLower ||
          compose(headword.toLowerCase()) == composedLower ||
          compose(ref.toLowerCase()) == composedLower;
      final matchesFolded =
          foldedQuery.isNotEmpty &&
          (fold(lemma, lang) == foldedQuery ||
              fold(headword, lang) == foldedQuery ||
              fold(ref, lang) == foldedQuery ||
              fold(lemma, lang).startsWith(foldedQuery));
      if (!matchesExact && !matchesFolded) continue;
    }

    final senses = <HistoricalDictionarySense>[];
    var senseIdx = 0;
    for (final a in dictionary.annotationsOf(p)) {
      if (a.type != 'sense') continue;
      senseIdx++;
      final gloss = (a.data['gloss'] ?? '').trim();
      final def = (a.data['definition'] ?? a.data['text'] ?? gloss).trim();
      final domain = (a.data['domain'] ?? '').trim();
      final citeRaw = (a.data['citation'] ?? a.data['citations'] ?? '').trim();
      final citations = _parseCitations(citeRaw, edition: edition);
      final statusRaw = (a.data['status'] ?? '').trim().toLowerCase();
      final status = switch (statusRaw) {
        'reviewed' || 'verified' => DictionarySenseStatus.reviewed,
        'candidate' || 'automatic' => DictionarySenseStatus.candidate,
        _ => DictionarySenseStatus.editorial,
      };
      senses.add(
        HistoricalDictionarySense(
          id: (a.data['id'] ?? '$senseIdx').trim(),
          definition: def.isNotEmpty ? def : dictionary.text(a.start, a.end).trim(),
          gloss: gloss,
          domain: domain,
          citations: citations,
          status: status,
        ),
      );
    }

    final articleText = dictionary.passageText(p).trim();
    if (senses.isEmpty) {
      final gloss = (glossLayer?.value(start) ?? '').trim();
      senses.add(
        HistoricalDictionarySense(
          id: '1',
          definition: articleText,
          gloss: gloss,
          status: DictionarySenseStatus.editorial,
        ),
      );
    }

    results.add(
      HistoricalDictionaryEntry(
        dictionaryId: dictionary.info.id,
        edition: edition,
        author: author,
        lemma: lemma,
        headword: headword,
        language: lang,
        targetLanguage: registered?.targetLanguage ?? '',
        partOfSpeech: (posLayer?.value(start) ?? '').trim(),
        ref: ref,
        senses: List<HistoricalDictionarySense>.unmodifiable(senses),
        attribution: attribution,
        licence: licence,
        sourceUrl: sourceUrl,
        excerpt: articleText.length > 240 ? '${articleText.substring(0, 240)}…' : articleText,
      ),
    );
  }
  return results;
}

List<HistoricalDictionaryCitation> _parseCitations(String raw, {required String edition}) {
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
