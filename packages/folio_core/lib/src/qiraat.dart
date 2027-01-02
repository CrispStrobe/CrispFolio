import 'dart:convert';

import 'pack.dart';
import 'quran.dart';

/// Canonical tier of a Quranic reading tradition (*qirāʾa*).
enum QiraatRank {
  /// One of the Seven Readers codified by Ibn Muǧāhid (d. 324/936).
  seven,

  /// One of the Three After Seven completing the Ten Readers (Ibn al-Ǧazarī).
  ten,

  /// One of the Four After Ten (*al-šawāḏḏ al-arbaʿa* completing the Fourteen).
  fourteen,

  /// Pre-canonical Companion codex (*muṣḥaf ṣaḥābī*) or *šāḏḏ* attribution.
  companion,
}

/// A canonical or historical Quranic reader (*qāriʾ*) with transmitters (*ruwāt*).
class QiraatReader {
  const QiraatReader({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.city,
    required this.deathAh,
    required this.deathCe,
    required this.rank,
    this.rawis = const [],
    this.arabicAliases = const [],
  });

  final String id;
  final String name;
  final String arabicName;
  final String city;
  final int deathAh;
  final int deathCe;
  final QiraatRank rank;
  final List<({String id, String name, String arabicName})> rawis;
  final List<String> arabicAliases;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'arabicName': arabicName,
    'city': city,
    'deathAh': deathAh,
    'deathCe': deathCe,
    'rank': rank.name,
    'rawis': [
      for (final r in rawis) {'id': r.id, 'name': r.name, 'arabicName': r.arabicName},
    ],
  };
}

/// The Seven, Ten, and Fourteen canonical Quranic readers plus major Companion codices.
const List<QiraatReader> canonicalQiraatReaders = [
  QiraatReader(
    id: 'nafi',
    name: 'Nāfiʿ al-Madanī',
    arabicName: 'نافع',
    city: 'Medina',
    deathAh: 169,
    deathCe: 785,
    rank: QiraatRank.seven,
    rawis: [
      (id: 'qalun', name: 'Qālūn', arabicName: 'قالون'),
      (id: 'warsh', name: 'Warš', arabicName: 'ورش'),
    ],
  ),
  QiraatReader(
    id: 'ibn-kathir',
    name: 'Ibn Kaṯīr al-Makkī',
    arabicName: 'ابن كثير',
    city: 'Mecca',
    deathAh: 120,
    deathCe: 738,
    rank: QiraatRank.seven,
    rawis: [
      (id: 'bazzi', name: 'al-Bazzī', arabicName: 'البزي'),
      (id: 'qunbul', name: 'Qunbul', arabicName: 'قنبل'),
    ],
  ),
  QiraatReader(
    id: 'abu-amr',
    name: 'Abū ʿAmr al-Baṣrī',
    arabicName: 'أبو عمرو',
    city: 'Basra',
    deathAh: 154,
    deathCe: 770,
    rank: QiraatRank.seven,
    rawis: [
      (id: 'duri-abu-amr', name: 'al-Dūrī', arabicName: 'الدوري'),
      (id: 'susi', name: 'al-Sūsī', arabicName: 'السوسي'),
    ],
  ),
  QiraatReader(
    id: 'ibn-amir',
    name: 'Ibn ʿĀmir al-Šāmī',
    arabicName: 'ابن عامر',
    city: 'Damascus',
    deathAh: 118,
    deathCe: 736,
    rank: QiraatRank.seven,
    rawis: [
      (id: 'hisham', name: 'Hišām', arabicName: 'هشام'),
      (id: 'ibn-dhakwan', name: 'Ibn Ḏakwān', arabicName: 'ابن ذكوان'),
    ],
  ),
  QiraatReader(
    id: 'asim',
    name: 'ʿĀṣim al-Kūfī',
    arabicName: 'عاصم',
    city: 'Kufa',
    deathAh: 127,
    deathCe: 745,
    rank: QiraatRank.seven,
    rawis: [
      (id: 'shuba', name: 'Šuʿba', arabicName: 'شعبة'),
      (id: 'hafs', name: 'Ḥafṣ', arabicName: 'حفص'),
    ],
  ),
  QiraatReader(
    id: 'hamza',
    name: 'Ḥamza al-Kūfī',
    arabicName: 'حمزة',
    city: 'Kufa',
    deathAh: 156,
    deathCe: 773,
    rank: QiraatRank.seven,
    rawis: [
      (id: 'khalaf-hamza', name: 'Ḫalaf', arabicName: 'خلف'),
      (id: 'khallad', name: 'Ḫallād', arabicName: 'خلاد'),
    ],
  ),
  QiraatReader(
    id: 'kisai',
    name: 'al-Kisāʾī',
    arabicName: 'الكسائي',
    city: 'Kufa',
    deathAh: 189,
    deathCe: 804,
    rank: QiraatRank.seven,
    rawis: [
      (id: 'abu-harith', name: 'Abū l-Ḥāriṯ', arabicName: 'أبو الحارث'),
      (id: 'duri-kisai', name: 'al-Dūrī', arabicName: 'الدوري'),
    ],
  ),
  QiraatReader(
    id: 'abu-jafar',
    name: 'Abū Ǧaʿfar al-Madanī',
    arabicName: 'أبو جعفر',
    city: 'Medina',
    deathAh: 130,
    deathCe: 747,
    rank: QiraatRank.ten,
    rawis: [
      (id: 'ibn-wardan', name: 'Ibn Wardān', arabicName: 'ابن وردان'),
      (id: 'ibn-jammaz', name: 'Ibn Ǧammāz', arabicName: 'ابن جماز'),
    ],
  ),
  QiraatReader(
    id: 'yaqub',
    name: 'Yaʿqūb al-Ḥaḍramī',
    arabicName: 'يعقوب',
    city: 'Basra',
    deathAh: 205,
    deathCe: 821,
    rank: QiraatRank.ten,
    rawis: [
      (id: 'ruways', name: 'Ruways', arabicName: 'رويس'),
      (id: 'rawh', name: 'Rawḥ', arabicName: 'روح'),
    ],
  ),
  QiraatReader(
    id: 'khalaf-ashir',
    name: 'Ḫalaf al-ʿĀšir',
    arabicName: 'خلف العاشر',
    city: 'Kufa',
    deathAh: 229,
    deathCe: 844,
    rank: QiraatRank.ten,
    rawis: [
      (id: 'ishaq', name: 'Isḥāq', arabicName: 'إسحاق'),
      (id: 'idris', name: 'Idrīs', arabicName: 'إدريس'),
    ],
  ),
  QiraatReader(
    id: 'ibn-muhaysin',
    name: 'Ibn Muḥayṣin',
    arabicName: 'ابن محيصن',
    city: 'Mecca',
    deathAh: 123,
    deathCe: 741,
    rank: QiraatRank.fourteen,
  ),
  QiraatReader(
    id: 'yazidi',
    name: 'al-Yazīdī',
    arabicName: 'اليزيدي',
    city: 'Basra',
    deathAh: 202,
    deathCe: 817,
    rank: QiraatRank.fourteen,
  ),
  QiraatReader(
    id: 'hasan-basri',
    name: 'al-Ḥasan al-Baṣrī',
    arabicName: 'الحسن البصري',
    city: 'Basra',
    deathAh: 110,
    deathCe: 728,
    rank: QiraatRank.fourteen,
  ),
  QiraatReader(
    id: 'amash',
    name: 'al-Aʿmaš',
    arabicName: 'الأعمش',
    city: 'Kufa',
    deathAh: 148,
    deathCe: 765,
    rank: QiraatRank.fourteen,
  ),
  QiraatReader(
    id: 'ibn-masud',
    name: 'ʿAbd Allāh b. Masʿūd',
    arabicName: 'ابن مسعود',
    city: 'Kufa',
    deathAh: 32,
    deathCe: 653,
    rank: QiraatRank.companion,
  ),
  QiraatReader(
    id: 'ubayy',
    name: 'Ubayy b. Kaʿb',
    arabicName: 'أبي بن كعب',
    city: 'Medina',
    deathAh: 30,
    deathCe: 651,
    rank: QiraatRank.companion,
  ),
];

/// One attested variant reading at a specific Quranic locus.
class QiraatReading {
  const QiraatReading({
    required this.text,
    required this.witnesses,
    required this.diffKind,
    this.note = '',
  });

  final String text;
  final List<String> witnesses;
  final ReadingDiffKind diffKind;
  final String note;

  bool get sharesRasm => diffKind != ReadingDiffKind.rasm;

  Map<String, Object?> toJson() => {
    'text': text,
    'rasm': toArabicRasm(text),
    'witnesses': witnesses,
    'diffKind': diffKind.name,
    'sharesRasm': sharesRasm,
    if (note.isNotEmpty) 'note': note,
  };
}

/// A structured *qirāʾāt* variation unit at a Quranic verse (and optional word).
class QiraatVariant {
  QiraatVariant({
    required this.ref,
    required this.baseReading,
    required this.baseWitness,
    required List<QiraatReading> readings,
    this.wordIndex,
    this.category = 'farsh',
    this.source = '',
  }) : readings = List.unmodifiable(readings);

  final String ref;
  final int? wordIndex;
  final String baseReading;
  final String baseWitness;
  final List<QiraatReading> readings;

  /// `farsh` (word-specific), `usul` (phonetic rule), `rasm`, or `waqf`.
  final String category;
  final String source;

  bool get hasRasmDifference => readings.any((r) => r.diffKind == ReadingDiffKind.rasm);

  Map<String, Object?> toJson() => {
    'ref': ref,
    if (wordIndex != null) 'wordIndex': wordIndex,
    'baseReading': baseReading,
    'baseRasm': toArabicRasm(baseReading),
    'baseWitness': baseWitness,
    'category': category,
    'hasRasmDifference': hasRasmDifference,
    if (source.isNotEmpty) 'source': source,
    'readings': [for (final r in readings) r.toJson()],
  };
}

/// Structured Quranic *qirāʾāt* critical apparatus supporting witness filtering,
/// pairwise reader agreement matrices, and Markdown/TSV/TEI export.
class QiraatApparatus {
  QiraatApparatus(Iterable<QiraatVariant> variants) : variants = List.unmodifiable(variants);

  final List<QiraatVariant> variants;

  /// Parses structured *qirāʾāt* TSV (`ref\tbase\tvariant\twitnesses[\tcategory[\tnote]]`).
  factory QiraatApparatus.parseTsv(String tsv, {String baseWitness = 'hafs', String source = ''}) {
    final grouped = <String, ({String ref, String base, String cat, List<QiraatReading> list})>{};
    for (final raw in const LineSplitter().convert(tsv)) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#') || line.startsWith('ref\t')) continue;
      final parts = line.split('\t');
      if (parts.length < 4) continue;
      final ref = parts[0].trim().replaceAll(':', '.');
      final base = parts[1].trim();
      final variantText = parts[2].trim();
      final witnesses = parts[3]
          .split(RegExp(r'[,;]+'))
          .map((w) => w.trim())
          .where((w) => w.isNotEmpty)
          .toList();
      final cat = parts.length >= 5 && parts[4].trim().isNotEmpty ? parts[4].trim() : 'farsh';
      final note = parts.length >= 6 ? parts[5].trim() : '';
      final key = '$ref|$base';
      final entry = grouped.putIfAbsent(
        key,
        () => (ref: ref, base: base, cat: cat, list: <QiraatReading>[]),
      );
      entry.list.add(
        QiraatReading(
          text: variantText,
          witnesses: witnesses,
          diffKind: classifyQuranicDiff(base, variantText),
          note: note,
        ),
      );
    }
    return QiraatApparatus([
      for (final e in grouped.values)
        QiraatVariant(
          ref: e.ref,
          baseReading: e.base,
          baseWitness: baseWitness,
          readings: e.list,
          category: e.cat,
          source: source,
        ),
    ]);
  }

  /// Extracts mentioned canonical *qirāʾāt* readers and transmitters from an
  /// Arabic prose note (such as a Tafsir Center `Qirāʾāt` or classical tafsīr entry).
  static List<String> mentionedWitnesses(String arabicText) {
    final clean = stripQuranicMarks(arabicText);
    final found = <String>[];
    for (final reader in canonicalQiraatReaders) {
      if (clean.contains(stripQuranicMarks(reader.arabicName))) {
        found.add(reader.id);
      }
      for (final rawi in reader.rawis) {
        if (clean.contains(stripQuranicMarks(rawi.arabicName))) {
          found.add(rawi.id);
        }
      }
    }
    return found.toSet().toList(growable: false);
  }

  /// Builds a lightweight [QiraatApparatus] index from an installed readings pack
  /// (e.g. `tafsir.tafsir-center.readings.tafsir-center.ar`).
  factory QiraatApparatus.fromReadingsPack(Pack pack) {
    final out = <QiraatVariant>[];
    for (var i = 0; i < pack.passageCount; i++) {
      final ref = pack.refs[i];
      final text = pack.passageText(i);
      final wits = mentionedWitnesses(text);
      if (wits.isEmpty) continue;
      final quotes = RegExp(r'﴿([^﴾]+)﴾').allMatches(text).map((m) => m[1]!.trim()).toList();
      final base = quotes.isNotEmpty ? quotes.first : ref;
      final alt = quotes.length > 1 ? quotes[1] : base;
      out.add(
        QiraatVariant(
          ref: ref,
          baseReading: base,
          baseWitness: 'hafs',
          readings: [
            QiraatReading(
              text: alt,
              witnesses: wits,
              diffKind: classifyQuranicDiff(base, alt),
              note: text,
            ),
          ],
          source: pack.info.id,
        ),
      );
    }
    return QiraatApparatus(out);
  }

  List<QiraatVariant> forVerse(String ref) {
    final norm = ref.trim().replaceAll(':', '.');
    return [for (final v in variants) if (v.ref == norm) v];
  }

  /// Computes pairwise witness agreement rates across all variation units
  /// where both witnesses are attested (for `folio stemma` / clustering).
  Map<String, Map<String, ({int agreed, int compared, double rate})>> agreementMatrix() {
    final witnesses = <String>{
      for (final v in variants) ...[
        v.baseWitness,
        for (final r in v.readings) ...r.witnesses,
      ],
    }.toList()
      ..sort();

    final matrix = <String, Map<String, ({int agreed, int compared, double rate})>>{};
    for (final a in witnesses) {
      matrix[a] = {};
      for (final b in witnesses) {
        var agreed = 0, compared = 0;
        for (final v in variants) {
          final ra = _readingFor(v, a);
          final rb = _readingFor(v, b);
          if (ra == null || rb == null) continue;
          compared++;
          if (ra == rb) agreed++;
        }
        matrix[a]![b] = (
          agreed: agreed,
          compared: compared,
          rate: compared == 0 ? 0.0 : agreed / compared,
        );
      }
    }
    return matrix;
  }

  String? _readingFor(QiraatVariant v, String witness) {
    for (final r in v.readings) {
      if (r.witnesses.contains(witness)) return r.text;
    }
    if (witness == v.baseWitness) return v.baseReading;
    return null;
  }

  /// Exports the apparatus as TEI-XML `<app><lem>...</lem><rdg wit="...">...</rdg></app>`.
  String toTeiApparatus() {
    final out = StringBuffer('<listApp type="qiraat">\n');
    for (final v in variants) {
      out.writeln('  <app loc="${v.ref}" type="${v.category}">');
      out.writeln('    <lem wit="#${v.baseWitness}">${_xmlEscape(v.baseReading)}</lem>');
      for (final r in v.readings) {
        final wits = r.witnesses.map((w) => '#$w').join(' ');
        out.writeln(
          '    <rdg wit="$wits" type="${r.diffKind.name}">${_xmlEscape(r.text)}</rdg>',
        );
      }
      out.writeln('  </app>');
    }
    out.writeln('</listApp>');
    return out.toString();
  }

  /// Exports a Markdown scholarly table summarizing every variation unit.
  String toMarkdown() {
    final out = StringBuffer('| Ref | Base | Base Rasm | Variant | Diff | Witnesses |\n');
    out.writeln('|---|---|---|---|---|---|');
    for (final v in variants) {
      for (final r in v.readings) {
        out.writeln(
          '| ${v.ref} | ${v.baseReading} | ${toArabicRasm(v.baseReading)} | '
          '${r.text} | ${r.diffKind.name} | ${r.witnesses.join(', ')} |',
        );
      }
    }
    return out.toString();
  }
}

String _xmlEscape(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
