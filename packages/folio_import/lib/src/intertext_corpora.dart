/// Open cross-tradition corpus and intertextual link importers (`REC-01`):
/// - **Corpus Coranicum — *Texte aus der Umwelt des Korans* (TUK)** TEI-XML
///   (`telota/corpus-coranicum-tei`, `data/quran_intertexts/intertext-*.xml`)
/// - **Sefaria Open Data** intertextual link CSV & JSON (`Sefaria/Sefaria-Export`)
/// - **Syriaca.org / Oxford–BYU Digital Syriac Corpus** TEI-XML (`srophe/syriac-corpus`, CC BY 4.0)
/// - **BIBLINDEX** patristic biblical quotation & allusion CSV/TSV
///
/// Pure Dart, no `dart:io`.
library;

import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// Descriptor of an upstream open cross-tradition corpus in CrispFolio's
/// two-tier rights model.
class CrossTraditionCorpusDescriptor {
  const CrossTraditionCorpusDescriptor({
    required this.id,
    required this.name,
    required this.tradition,
    required this.url,
    required this.format,
    required this.licenceId,
    required this.tier,
    required this.notes,
  });

  final String id;
  final String name;
  final IntertextTradition tradition;
  final String url;
  final String format;
  final String licenceId;
  final CorpusTier tier;
  final String notes;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'tradition': tradition.id,
    'url': url,
    'format': format,
    'licence': licenceId,
    'tier': tier.name,
    'notes': notes,
  };
}

/// Registry of the 6 foundational open-access cross-tradition corpus stacks.
const List<CrossTraditionCorpusDescriptor> crossTraditionCorpusRegistry = [
  CrossTraditionCorpusDescriptor(
    id: 'corpus-coranicum-tuk',
    name: 'Corpus Coranicum — Texte aus der Umwelt des Korans (TUK)',
    tradition: IntertextTradition.quran,
    url: 'https://github.com/telota/corpus-coranicum-tei',
    format: 'tuk-tei',
    licenceId: 'LicenseRef-Unknown',
    tier: CorpusTier.excluded,
    notes:
        'TEI-XML intertexts (data/quran_intertexts/intertext-*.xml). GitHub TEI export currently '
        'omits an explicit <licence> element; supported via local private import (held from HF mirror).',
  ),
  CrossTraditionCorpusDescriptor(
    id: 'sefaria-export',
    name: 'Sefaria Open Data & ETCBC (BHSA)',
    tradition: IntertextTradition.rabbinic,
    url: 'https://github.com/Sefaria/Sefaria-Export',
    format: 'sefaria-links',
    licenceId: 'CC-BY-SA-4.0',
    tier: CorpusTier.b,
    notes:
        'Hebrew Bible, Mishnah, Talmud, Midrash texts (per-version licences, PD / CC BY-SA) plus '
        'intertextual link CSV/JSON graphs; BHSA provides full Hebrew/Aramaic Text-Fabric morphology.',
  ),
  CrossTraditionCorpusDescriptor(
    id: 'syriaca-digital-corpus',
    name: 'Syriaca.org & Oxford–BYU Digital Syriac Corpus',
    tradition: IntertextTradition.syriac,
    url: 'https://github.com/srophe/syriac-corpus',
    format: 'syriaca-tei',
    licenceId: 'CC-BY-4.0',
    tier: CorpusTier.a,
    notes:
        'Explicitly CC BY 4.0 TEI-XML editions (Aphrahat, Ephrem, Jacob of Serugh, etc.) with '
        'linked-data Syriaca URIs (http://syriaca.org/work/...).',
  ),
  CrossTraditionCorpusDescriptor(
    id: 'first1kgreek-biblindex',
    name: 'First1KGreek (Open Greek & Latin) & BIBLINDEX',
    tradition: IntertextTradition.patristicGreek,
    url: 'https://www.biblindex.org/',
    format: 'biblindex-csv',
    licenceId: 'CC-BY-SA-4.0',
    tier: CorpusTier.b,
    notes:
        'CTS/CapiTainS Greek patristics and apocrypha (TEI-XML) paired with BIBLINDEX patristic '
        'biblical quotation and allusion tables.',
  ),
  CrossTraditionCorpusDescriptor(
    id: 'biblia-arabica',
    name: 'Biblia Arabica (Arabic Bible & Christian-Arabic)',
    tradition: IntertextTradition.christianArabic,
    url: 'https://biblia-arabica.com/',
    format: 'tei',
    licenceId: 'CC-BY-4.0',
    tier: CorpusTier.a,
    notes:
        'Catalog and scholarly corpus of historical Arabic translations from Hebrew, Syriac, Greek, '
        'and Coptic scriptures; check per-edition rights before redistribution.',
  ),
  CrossTraditionCorpusDescriptor(
    id: 'openiti-kitab',
    name: 'OpenITI & KITAB Text-Reuse Corpus (Tafsīr / Isrāʾīliyyāt)',
    tradition: IntertextTradition.classicalTafsir,
    url: 'https://openiti.org/',
    format: 'openiti',
    licenceId: 'CC-BY-NC-SA-4.0',
    tier: CorpusTier.b,
    notes:
        'mARkdown classical Arabic tafsīr and qiṣaṣ al-anbiyāʾ corpora plus KITAB passim reuse '
        'tables (Tier B opt-in open builds).',
  ),
];

// ===========================================================================
// 1. Corpus Coranicum TUK TEI-XML (`telota/corpus-coranicum-tei`)
// ===========================================================================

/// Sniffs a Corpus Coranicum TUK (*Texte aus der Umwelt des Korans*) TEI-XML file.
bool isCorpusCoranicumTukTei(String source) {
  final head = source.length > 4000 ? source.substring(0, 4000) : source;
  if (!head.contains('<TEI')) return false;
  return head.contains('xml:id="tuk_') ||
      head.contains('type="tuk_DOI"') ||
      (head.contains('Corpus Coranicum') && head.contains('<msDesc'));
}

/// Decodes single- and double-escaped HTML/XML numeric and common named entities
/// (Corpus Coranicum SQL→TEI exports frequently contain `&amp;ouml;`, `&amp;#702;`).
String _decodeDoubleEntities(String input) {
  var s = input;
  for (var pass = 0; pass < 2; pass++) {
    s = s
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&ouml;', 'ö')
        .replaceAll('&auml;', 'ä')
        .replaceAll('&uuml;', 'ü')
        .replaceAll('&Ouml;', 'Ö')
        .replaceAll('&Auml;', 'Ä')
        .replaceAll('&Uuml;', 'Ü')
        .replaceAll('&szlig;', 'ß')
        .replaceAll('&ndash;', '–')
        .replaceAll('&mdash;', '—')
        .replaceAll('&nbsp;', ' ');
    s = s.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
      final cp = int.tryParse(m[1]!, radix: 16);
      return cp == null ? m[0]! : String.fromCharCode(cp);
    });
    s = s.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final cp = int.tryParse(m[1]!);
      return cp == null ? m[0]! : String.fromCharCode(cp);
    });
  }
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Parses historical German/English `<origDate>` strings (e.g.
/// `"vor 2. Jh. v. Chr."`, `"5. Jh. n. Chr."`, `"6.–7. Jh."`, `"ca. 500–521"`)
/// into approximate `(terminusPostQuem, terminusAnteQuem)` years (negative = BCE).
(int?, int?) parseHistoricalDateBounds(String raw) {
  final s = raw.trim().toLowerCase();
  if (s.isEmpty) return (null, null);

  final isBce = s.contains('v. chr') || s.contains('bce') || s.contains('b.c.');

  // "vor 2. Jh. v. Chr." / "before 2nd c. BCE"
  final beforeCent = RegExp(r'(?:vor|before)\s+(\d{1,2})\.?\s*(?:jh|c\.|cent)').firstMatch(s);
  if (beforeCent != null) {
    final c = int.parse(beforeCent[1]!);
    return (null, isBce ? -(c - 1) * 100 : (c - 1) * 100);
  }

  // Century range: "5.–6. Jh." or "4th-5th century"
  final centRange = RegExp(
    r'(\d{1,2})\.?(?:st|nd|rd|th)?\s*[-–/]\s*(\d{1,2})\.?(?:st|nd|rd|th)?\s*(?:jh|c\.|cent)',
  ).firstMatch(s);
  if (centRange != null) {
    final c1 = int.parse(centRange[1]!);
    final c2 = int.parse(centRange[2]!);
    if (isBce) return (-c1 * 100, -(c2 - 1) * 100);
    return ((c1 - 1) * 100, c2 * 100);
  }

  // Single century: "5. Jh." / "5th c."
  final singleCent = RegExp(r'(\d{1,2})\.?(?:st|nd|rd|th)?\s*(?:jh|c\.|cent)').firstMatch(s);
  if (singleCent != null) {
    final c = int.parse(singleCent[1]!);
    if (isBce) return (-c * 100, -(c - 1) * 100);
    return ((c - 1) * 100, c * 100);
  }

  // Explicit numeric year range: "480–521" or "600-400 BCE"
  final yearRange = RegExp(r'(\d{2,4})\s*[-–]\s*(\d{2,4})').firstMatch(s);
  if (yearRange != null) {
    var y1 = int.parse(yearRange[1]!);
    var y2 = int.parse(yearRange[2]!);
    if (isBce) {
      y1 = -y1;
      y2 = -y2;
    }
    return y1 <= y2 ? (y1, y2) : (y2, y1);
  }

  // Single explicit year: "ca. 628"
  final singleYear = RegExp(r'\b(\d{3,4})\b').firstMatch(s);
  if (singleYear != null) {
    var y = int.parse(singleYear[1]!);
    if (isBce) y = -y;
    return (y, y);
  }

  return (null, null);
}

String _isoLangFromTuk(String mainLang) {
  final m = mainLang.trim().toLowerCase();
  return switch (m) {
    'heb' || 'he' || 'hbo' => 'hbo',
    'syr' || 'syc' => 'syr',
    'arc' || 'jpa' || 'tmr' => 'arc',
    'grc' || 'gre' || 'el' => 'grc',
    'ara' || 'ar' => 'ar',
    'gez' || 'eth' => 'gez',
    'lat' || 'la' => 'la',
    'deu' || 'ger' || 'de' => 'de',
    'eng' || 'en' => 'en',
    'fra' || 'fre' || 'fr' => 'fr',
    _ => m.isEmpty ? 'und' : m,
  };
}

IntertextTradition _traditionFromTuk(String lang, String title, String summary) {
  final lower = '$title $summary'.toLowerCase();
  if (lang == 'syr') return IntertextTradition.syriac;
  if (lang == 'gez') return IntertextTradition.ethiopian;
  if (lower.contains('talmud') ||
      lower.contains('mishna') ||
      lower.contains('midrash') ||
      lower.contains('rabba') ||
      lower.contains('targum')) {
    return IntertextTradition.rabbinic;
  }
  if (lower.contains('apocryph') ||
      lower.contains('evangelium') ||
      lower.contains('thomas') ||
      lower.contains('henoch') ||
      lower.contains('enoch') ||
      lower.contains('jubil')) {
    return IntertextTradition.apocrypha;
  }
  if (lang == 'hbo' || lang == 'arc') return IntertextTradition.hebrewBible;
  if (lang == 'grc') return IntertextTradition.patristicGreek;
  if (lang == 'ar') return IntertextTradition.epigraphic;
  return IntertextTradition.epigraphic;
}

/// Parsed record from one Corpus Coranicum TUK intertext TEI-XML file.
class CorpusCoranicumTukEntry {
  const CorpusCoranicumTukEntry({
    required this.tukId,
    required this.title,
    required this.author,
    required this.language,
    required this.origDate,
    this.terminusPostQuem,
    this.terminusAnteQuem,
    required this.origPlace,
    required this.summary,
    required this.transcription,
    required this.translations,
    required this.quranRefs,
    required this.bibliography,
    this.licence = 'LicenseRef-Unknown',
  });

  final String tukId;
  final String title;
  final String author;
  final String language;
  final String origDate;
  final int? terminusPostQuem;
  final int? terminusAnteQuem;
  final String origPlace;
  final String summary;
  final String transcription;
  final Map<String, String> translations;
  final List<String> quranRefs;
  final List<String> bibliography;
  final String licence;

  /// Converts this TUK entry into a Layer 4 [IntertextGraph] linking the
  /// late-antique witness to every referenced Quran verse (`quran:sura:ayah`).
  IntertextGraph toIntertextGraph() {
    final sourceId = 'tuk:$tukId';
    final tradition = _traditionFromTuk(language, title, summary);
    final nodes = <IntertextNode>[
      IntertextNode(
        id: sourceId,
        label: author.isEmpty ? title : '$author — $title',
        tradition: tradition,
        language: language,
        terminusPostQuem: terminusPostQuem,
        terminusAnteQuem: terminusAnteQuem,
        canonicalScheme: 'tuk',
        sourceCorpus: 'Corpus Coranicum TUK',
        licence: licence,
        excerpt: transcription.length > 220 ? '${transcription.substring(0, 220)}…' : transcription,
      ),
    ];
    final edges = <IntertextEdge>[];
    for (final qref in quranRefs) {
      final qId = 'quran:$qref';
      nodes.add(
        IntertextNode(
          id: qId,
          label: 'Q $qref',
          tradition: IntertextTradition.quran,
          language: 'ar',
          terminusPostQuem: 610,
          terminusAnteQuem: 632,
          canonicalScheme: 'quran',
          sourceCorpus: 'Quran',
        ),
      );
      edges.add(
        IntertextEdge(
          id: 'tuk-$tukId-${qref.replaceAll(':', '-')}',
          sourceId: sourceId,
          targetId: qId,
          kind: IntertextEdgeKind.allusion,
          motif: title,
          evidence: summary.length > 280 ? '${summary.substring(0, 280)}…' : summary,
          rarityScore: 0.85,
          sourceDataset: 'Corpus Coranicum TUK (tuk_$tukId)',
          licence: licence,
        ),
      );
    }
    return IntertextGraph(nodes: nodes, edges: edges);
  }

  Map<String, Object?> toJson() => {
    'tukId': tukId,
    'title': title,
    if (author.isNotEmpty) 'author': author,
    'language': language,
    if (origDate.isNotEmpty) 'origDate': origDate,
    if (terminusPostQuem != null) 'terminusPostQuem': terminusPostQuem,
    if (terminusAnteQuem != null) 'terminusAnteQuem': terminusAnteQuem,
    if (origPlace.isNotEmpty) 'origPlace': origPlace,
    'quranRefs': quranRefs,
    'summary': summary,
    'transcriptionLength': transcription.length,
    'translationLanguages': translations.keys.toList(),
    'licence': licence,
  };
}

/// Extracts distinct Quranic verse citations (`sura:ayah` or `sura:start-end`)
/// from a TUK `<summary>` or explicit `<ref>` elements while avoiding biblical
/// chapter:verse false positives immediately following book names.
List<String> _extractTukQuranRefs(XmlDocument doc, String summary, String title) {
  final refs = <String>{};

  // Explicit TEI <ref> targets (e.g. target="quran:90:5-7" or "#090:005")
  for (final refEl in doc.findAllElements('ref')) {
    final target = refEl.getAttribute('target') ?? '';
    final m = RegExp(r'(\d{1,3}):(\d{1,3})(?:[-–](\d{1,3}))?').firstMatch(target);
    if (m != null) {
      final s = int.parse(m[1]!);
      final a = int.parse(m[2]!);
      if (s >= 1 && s <= 114 && a >= 1 && a <= suras[s - 1].verses) {
        refs.add(m[3] == null ? '$s:$a' : '$s:$a-${int.parse(m[3]!)}');
      }
    }
  }

  // Explicit "Q 90: 5–7", "Q 7:127", "Sure 90:5-7"
  for (final m in RegExp(
    r'(?:Q\.?|Sure|Sura)\s*(\d{1,3})\s*:\s*(\d{1,3})(?:\s*[-–]\s*(\d{1,3}))?',
  ).allMatches(summary)) {
    final s = int.parse(m[1]!);
    final a = int.parse(m[2]!);
    if (s >= 1 && s <= 114 && a >= 1 && a <= suras[s - 1].verses) {
      refs.add(m[3] == null ? '$s:$a' : '$s:$a-${int.parse(m[3]!)}');
    }
  }

  // Parenthesized or Arabic-adjacent refs like "(7:127: sa-nuqattilu ... bzw. 40:25:"
  // Skip any chapter:verse that matches the document title's own biblical citation (e.g. "Exodus 1:8-22").
  final titleRef = RegExp(r'(\d{1,3}):(\d{1,3})').firstMatch(title);
  final titleChapter = titleRef == null ? null : int.tryParse(titleRef[1]!);
  for (final m in RegExp(
    r'(?:^|[\s(])(\d{1,3}):(\d{1,3})(?:[-–](\d{1,3}))?(?=\s*[:;,)])',
  ).allMatches(summary)) {
    final s = int.parse(m[1]!);
    final a = int.parse(m[2]!);
    if (titleChapter != null && s == titleChapter) {
      // Check preceding 25 chars for biblical book names
      final before = summary.substring(m.start > 25 ? m.start - 25 : 0, m.start).toLowerCase();
      if (RegExp(
        r'(jesaja|isaiah|exodus|genesis|psalm|matth|luk|joh|deut|sam|k[öo]n|ezek|dan|in\s+$)',
      ).hasMatch(before)) {
        continue;
      }
    }
    if (s >= 1 && s <= 114 && a >= 1 && a <= suras[s - 1].verses) {
      refs.add(m[3] == null ? '$s:$a' : '$s:$a-${int.parse(m[3]!)}');
    }
  }
  return refs.toList(growable: false);
}

/// Parses a Corpus Coranicum TUK TEI-XML document (`data/quran_intertexts/intertext-*.xml`).
CorpusCoranicumTukEntry parseCorpusCoranicumTukTei(String xmlSource) {
  final doc = XmlDocument.parse(xmlSource);
  final msDesc = doc.findAllElements('msDesc').firstOrNull;
  var tukId = msDesc?.getAttribute('xml:id')?.replaceFirst(RegExp(r'^tuk_'), '') ?? '';
  if (tukId.isEmpty) {
    tukId = msDesc?.findAllElements('idno').firstOrNull?.innerText.trim() ?? 'unknown';
  }

  final titleEl =
      msDesc?.findAllElements('title').firstOrNull ?? doc.findAllElements('title').firstOrNull;
  final title = _decodeDoubleEntities(titleEl?.innerText ?? 'TUK $tukId');
  final author = _decodeDoubleEntities(
    msDesc?.findAllElements('author').firstOrNull?.innerText ?? '',
  );

  final textLangEl = msDesc?.findAllElements('textLang').firstOrNull;
  final rawLang =
      textLangEl?.getAttribute('mainLang') ??
      doc
          .findAllElements('div')
          .where((d) => d.getAttribute('type') == 'transcription')
          .firstOrNull
          ?.getAttribute('xml:lang') ??
      '';
  final language = _isoLangFromTuk(rawLang);

  final origDate = _decodeDoubleEntities(
    msDesc?.findAllElements('origDate').firstOrNull?.innerText ?? '',
  );
  final origPlace = _decodeDoubleEntities(
    msDesc?.findAllElements('origPlace').firstOrNull?.innerText ?? '',
  );
  final (tpq, taq) = parseHistoricalDateBounds(origDate);

  final summary = _decodeDoubleEntities(
    msDesc?.findAllElements('summary').firstOrNull?.innerText ?? '',
  );

  final transcriptionBuf = StringBuffer();
  final translations = <String, String>{};
  for (final div in doc.findAllElements('div')) {
    final type = div.getAttribute('type') ?? '';
    final divLang = _isoLangFromTuk(div.getAttribute('xml:lang') ?? '');
    final text = _decodeDoubleEntities(div.innerText);
    if (text.isEmpty) continue;
    if (type == 'transcription') {
      if (transcriptionBuf.isNotEmpty) transcriptionBuf.write('\n');
      transcriptionBuf.write(text);
    } else if (type == 'translation') {
      translations[divLang] = text;
    }
  }

  final licenceEl = doc.findAllElements('licence').firstOrNull;
  final licence =
      licenceEl?.getAttribute('target') ??
      (licenceEl?.innerText.trim().isNotEmpty == true
          ? licenceEl!.innerText.trim()
          : 'LicenseRef-Unknown');

  final bib = [
    for (final b in doc.findAllElements('bibl'))
      if (b.getAttribute('type') != null && b.innerText.trim().isNotEmpty)
        _decodeDoubleEntities(b.innerText),
  ];

  final qRefs = _extractTukQuranRefs(doc, summary, title);

  return CorpusCoranicumTukEntry(
    tukId: tukId,
    title: title,
    author: author,
    language: language,
    origDate: origDate,
    terminusPostQuem: tpq,
    terminusAnteQuem: taq,
    origPlace: origPlace,
    summary: summary,
    transcription: transcriptionBuf.toString(),
    translations: Map.unmodifiable(translations),
    quranRefs: qRefs,
    bibliography: List.unmodifiable(bib),
    licence: licence,
  );
}

/// Imports a Corpus Coranicum TUK TEI-XML file into a searchable CrispFolio [Pack].
ImportResult importCorpusCoranicumTukTei(String xmlSource, PackInfo info) {
  final entry = parseCorpusCoranicumTukTei(xmlSource);
  final pack = PackBuilder(
    PackInfo(
      id: info.id,
      title: info.title.isEmpty ? entry.title : info.title,
      author: info.author ?? (entry.author.isEmpty ? 'Corpus Coranicum TUK' : entry.author),
      language: info.language.isEmpty ? entry.language : info.language,
      edition: info.edition ?? 'Corpus Coranicum TUK #${entry.tukId}',
      licence: info.licence,
      attribution: info.attribution,
      source: info.source,
      references: info.references,
    ),
  );
  if (entry.transcription.isNotEmpty) {
    addPassage(pack, 'tuk.${entry.tukId}.text', entry.transcription);
  }
  for (final MapEntry(:key, :value) in entry.translations.entries) {
    addPassage(pack, 'tuk.${entry.tukId}.trans.$key', value);
  }
  if (entry.summary.isNotEmpty) {
    addPassage(pack, 'tuk.${entry.tukId}.summary', entry.summary);
  }
  return ImportResult(pack);
}

// ===========================================================================
// 2. Sefaria Open Data Links CSV / JSON (`Sefaria/Sefaria-Export`)
// ===========================================================================

(IntertextTradition, String, int?, int?) _inferSefariaStratum(String ref) {
  final lower = ref.toLowerCase();
  // Post-7th-century Rabbinic & medieval strata
  if (lower.contains('pirkei derabbi eliezer') || lower.contains('pirqei')) {
    return (IntertextTradition.rabbinic, 'hbo', 750, 850);
  }
  if (lower.contains('rashi') ||
      lower.contains('ibn ezra') ||
      lower.contains('ramban') ||
      lower.contains('mishneh torah')) {
    return (IntertextTradition.rabbinic, 'hbo', 1050, 1270);
  }
  if (lower.contains('zohar')) {
    return (IntertextTradition.rabbinic, 'arc', 1280, 1300);
  }
  // Pre-Quranic Rabbinic strata
  if (lower.startsWith('mishnah ')) {
    return (IntertextTradition.rabbinic, 'hbo', 180, 220);
  }
  if (lower.startsWith('tosefta ')) {
    return (IntertextTradition.rabbinic, 'hbo', 220, 300);
  }
  if (lower.contains('rabbah') || lower.contains('midrash')) {
    return (IntertextTradition.rabbinic, 'arc', 400, 550);
  }
  if (RegExp(
    r'\b(shabbat|sanhedrin|berakhot|yoma|pesachim|megillah|sotah|bava|ketubot|gittin)\b',
  ).hasMatch(lower)) {
    return (IntertextTradition.rabbinic, 'arc', 350, 550);
  }
  // Hebrew Bible (Tanakh)
  return (IntertextTradition.hebrewBible, 'hbo', -600, -200);
}

List<String> _splitCsvLine(String line) {
  final cells = <String>[];
  final cur = StringBuffer();
  var inQuotes = false;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (ch == '"') {
      if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
        cur.write('"');
        i++;
      } else {
        inQuotes = !inQuotes;
      }
    } else if (ch == ',' && !inQuotes) {
      cells.add(cur.toString().trim());
      cur.clear();
    } else {
      cur.write(ch);
    }
  }
  cells.add(cur.toString().trim());
  return cells;
}

/// Parses Sefaria Open Data intertextual links from either CSV
/// (`Citation 1,Citation 2,Conection Type,...`) or JSON (`[{"refs":[...],"type":"..."}]`)
/// into a Layer 4 [IntertextGraph] with canonical `sefaria:` node IDs and dating strata.
IntertextGraph parseSefariaLinks(String source, {int limit = 5000}) {
  final trimmed = source.trim();
  final nodes = <String, IntertextNode>{};
  final edges = <IntertextEdge>[];

  void addLink(String ref1, String ref2, String type, int idx) {
    if (ref1.isEmpty || ref2.isEmpty) return;
    final id1 = 'sefaria:${ref1.replaceAll(' ', '_')}';
    final id2 = 'sefaria:${ref2.replaceAll(' ', '_')}';
    final (t1, l1, tpq1, taq1) = _inferSefariaStratum(ref1);
    final (t2, l2, tpq2, taq2) = _inferSefariaStratum(ref2);
    nodes.putIfAbsent(
      id1,
      () => IntertextNode(
        id: id1,
        label: ref1,
        tradition: t1,
        language: l1,
        terminusPostQuem: tpq1,
        terminusAnteQuem: taq1,
        canonicalScheme: 'sefaria',
        sourceCorpus: 'Sefaria Open Data',
        licence: 'CC-BY-SA-4.0',
      ),
    );
    nodes.putIfAbsent(
      id2,
      () => IntertextNode(
        id: id2,
        label: ref2,
        tradition: t2,
        language: l2,
        terminusPostQuem: tpq2,
        terminusAnteQuem: taq2,
        canonicalScheme: 'sefaria',
        sourceCorpus: 'Sefaria Open Data',
        licence: 'CC-BY-SA-4.0',
      ),
    );
    final kind = switch (type.toLowerCase()) {
      'quotation' || 'explicit' => IntertextEdgeKind.directQuotation,
      'commentary' || 'midrash' || 'targum' => IntertextEdgeKind.exegeticalReception,
      _ => IntertextEdgeKind.allusion,
    };
    edges.add(
      IntertextEdge(
        id: 'sefaria-link-$idx',
        sourceId: id1,
        targetId: id2,
        kind: kind,
        motif: 'Sefaria $type ($ref1 → $ref2)',
        evidence: 'Imported from Sefaria-Export links table (type="$type").',
        rarityScore: kind == IntertextEdgeKind.exegeticalReception ? 0.85 : 0.78,
        sourceDataset: 'Sefaria Open Data',
        licence: 'CC-BY-SA-4.0',
      ),
    );
  }

  if (trimmed.startsWith('[')) {
    final decoded = jsonDecode(trimmed) as List<Object?>;
    var idx = 0;
    for (final item in decoded) {
      if (idx >= limit) break;
      if (item is! Map) continue;
      final refs = (item['refs'] as List?)?.map((e) => '$e').toList() ?? const <String>[];
      if (refs.length < 2) continue;
      addLink(refs[0], refs[1], '${item['type'] ?? 'allusion'}', ++idx);
    }
  } else {
    final lines = trimmed.split(RegExp(r'\r?\n'));
    var idx = 0;
    for (var i = 0; i < lines.length && idx < limit; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      final cols = _splitCsvLine(line);
      if (cols.length < 2) continue;
      if (i == 0 && cols[0].toLowerCase().contains('citation')) continue;
      final type = cols.length >= 3 && cols[2].isNotEmpty ? cols[2] : 'allusion';
      addLink(cols[0], cols[1], type, ++idx);
    }
  }
  return IntertextGraph(nodes: nodes.values, edges: edges);
}

// ===========================================================================
// 3. Oxford–BYU Digital Syriac Corpus / Syriaca.org TEI (`CC-BY-4.0`)
// ===========================================================================

/// Sniffs a Syriaca.org / Oxford–BYU Digital Syriac Corpus TEI-XML document.
bool isSyriacaTei(String source) {
  final head = source.length > 4000 ? source.substring(0, 4000) : source;
  return head.contains('<TEI') &&
      (head.contains('syriaca.org/') || head.contains('Digital Syriac Corpus'));
}

/// Extracts linked-data Syriaca URIs and rights metadata from a Syriac Corpus TEI file.
Map<String, String> extractSyriacaMetadata(String xmlSource) {
  final doc = XmlDocument.parse(xmlSource);
  String workUri = '';
  String title = '';
  for (final t in doc.findAllElements('title')) {
    final ref = t.getAttribute('ref') ?? '';
    if (ref.contains('syriaca.org/work/')) {
      workUri = ref;
      title = t.innerText.replaceAll(RegExp(r'\s+'), ' ').trim();
      break;
    }
  }
  final authorEl = doc.findAllElements('author').firstOrNull;
  final authorUri = authorEl?.getAttribute('ref') ?? '';
  final author = authorEl?.innerText.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
  final licEl = doc.findAllElements('licence').firstOrNull;
  final licence = licEl?.getAttribute('target') ?? 'https://creativecommons.org/licenses/by/4.0/';
  return {
    'workUri': workUri,
    'title': title,
    'authorUri': authorUri,
    'author': author,
    'licence': licence,
  };
}

/// Imports an Oxford–BYU Digital Syriac Corpus / Syriaca.org TEI-XML file
/// (Tier A `CC-BY-4.0`) into a CrispFolio [Pack], preserving Syriac Unicode
/// script, section numbers, and Syriaca linked-data URIs.
ImportResult importSyriacaTei(String xmlSource, PackInfo info) {
  final doc = XmlDocument.parse(xmlSource);
  final meta = extractSyriacaMetadata(xmlSource);
  final pack = PackBuilder(
    PackInfo(
      id: info.id,
      title: info.title.isEmpty ? (meta['title'] ?? 'Syriac Corpus Text') : info.title,
      author: info.author ?? (meta['author']?.isNotEmpty == true ? meta['author'] : null),
      language: info.language.isEmpty ? 'syr' : info.language,
      edition:
          info.edition ??
          (meta['workUri']?.isNotEmpty == true ? meta['workUri'] : 'Digital Syriac Corpus'),
      licence: info.licence,
      attribution: info.attribution.isNotEmpty
          ? info.attribution
          : 'Oxford–BYU Digital Syriac Corpus (CC BY 4.0)',
      source: info.source.isNotEmpty
          ? info.source
          : (meta['workUri'] ?? 'https://github.com/srophe/syriac-corpus'),
      references: info.references,
    ),
  );

  final body = doc.findAllElements('body').firstOrNull;
  var count = 0;
  if (body != null) {
    final divs = body.findAllElements('div').where((d) {
      final type = d.getAttribute('type') ?? '';
      return type == 'section' ||
          type == 'chapter' ||
          type == 'text' ||
          d.getAttribute('n') != null;
    }).toList();
    if (divs.isNotEmpty) {
      for (final div in divs) {
        final directPs = div.childElements
            .where((e) => e.name.local == 'p' || e.name.local == 'ab' || e.name.local == 'l')
            .toList();
        if (directPs.isEmpty) continue;
        final n = div.getAttribute('n') ?? '${++count}';
        final text = directPs
            .map((p) => p.innerText.replaceAll(RegExp(r'\s+'), ' ').trim())
            .where((t) => t.isNotEmpty)
            .join('\n');
        if (text.isNotEmpty) {
          addPassage(pack, n, text);
        }
      }
    }
    if (pack.passageCount == 0) {
      for (final p in body.findAllElements('p')) {
        final text = p.innerText.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (text.isEmpty) continue;
        final n = p.getAttribute('n') ?? '${++count}';
        addPassage(pack, n, text);
      }
    }
  }
  return ImportResult(pack);
}

// ===========================================================================
// 4. BIBLINDEX Patristic Quotations & Allusions CSV/TSV
// ===========================================================================

/// Parses a BIBLINDEX patristic quotation/allusion CSV or TSV table
/// (`biblindex_id,patristic_ref,biblical_ref,relation,language,author,date_start,date_end,motif`)
/// into a Layer 4 [IntertextGraph].
IntertextGraph parseBiblindexCsv(String source) {
  final lines = source.trim().split(RegExp(r'\r?\n'));
  final nodes = <String, IntertextNode>{};
  final edges = <IntertextEdge>[];
  final delimiter = lines.isNotEmpty && lines.first.contains('\t') ? '\t' : ',';

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final cols = delimiter == '\t'
        ? line.split('\t').map((c) => c.trim()).toList()
        : _splitCsvLine(line);
    if (cols.length < 4) continue;
    if (i == 0 && cols[0].toLowerCase().contains('id')) continue;

    final id = cols[0].isEmpty ? 'biblindex-$i' : cols[0];
    final patRef = cols[1];
    final bibRef = cols[2];
    final rel = IntertextEdgeKind.parse(cols[3]);
    final lang = cols.length > 4 && cols[4].isNotEmpty ? cols[4] : 'grc';
    final author = cols.length > 5 && cols[5].isNotEmpty ? cols[5] : patRef;
    final tpq = cols.length > 6 ? int.tryParse(cols[6]) : null;
    final taq = cols.length > 7 ? int.tryParse(cols[7]) : null;
    final motif = cols.length > 8 && cols[8].isNotEmpty ? cols[8] : '$bibRef in $author';

    final bibId = bibRef.startsWith('sefaria:') || bibRef.startsWith('urn:cts:')
        ? bibRef
        : 'sefaria:${bibRef.replaceAll(' ', '_')}';
    final patId = patRef.startsWith('urn:cts:') || patRef.startsWith('biblindex:')
        ? patRef
        : 'biblindex:$patRef';

    nodes.putIfAbsent(
      bibId,
      () => IntertextNode(
        id: bibId,
        label: bibRef,
        tradition: IntertextTradition.hebrewBible,
        language: 'grc',
        terminusPostQuem: -300,
        terminusAnteQuem: 100,
        sourceCorpus: 'BIBLINDEX / Septuagint-NT',
      ),
    );
    nodes.putIfAbsent(
      patId,
      () => IntertextNode(
        id: patId,
        label: author,
        tradition: lang == 'syr' ? IntertextTradition.syriac : IntertextTradition.patristicGreek,
        language: lang,
        terminusPostQuem: tpq,
        terminusAnteQuem: taq,
        sourceCorpus: 'BIBLINDEX',
      ),
    );

    edges.add(
      IntertextEdge(
        id: 'biblindex-$id',
        sourceId: bibId,
        targetId: patId,
        kind: rel,
        motif: motif,
        evidence: 'BIBLINDEX patristic citation ($bibRef → $author).',
        rarityScore: rel == IntertextEdgeKind.directQuotation ? 0.92 : 0.80,
        sourceDataset: 'BIBLINDEX',
      ),
    );
  }
  return IntertextGraph(nodes: nodes.values, edges: edges);
}
