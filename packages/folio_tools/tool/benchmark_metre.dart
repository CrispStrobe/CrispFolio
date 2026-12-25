import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

/// Five variable feet. The sixth is always long plus anceps.
/// Elisions identify the word losing a vowel, counting from zero.
const latin = [
  ('Aen.1.1', 'Arma virumque canō, Trōiae quī prīmus ab ōrīs', 'DDSSD', <int>[]),
  ('Aen.1.3', 'lītora, multum ille et terrīs iactātus et altō', 'DSSSD', [1, 2]),
  ('Aen.1.4', 'vī superum saevae memorem Iūnōnis ob īram', 'DSDSD', <int>[]),
  ('Aen.1.5', 'multa quoque et bellō passūs dum conderet urbem', 'DSSSD', [1]),
  ('Aen.1.8', 'Mūsa, mihī causās memorā, quō nūmine laesō', 'DSDSD', <int>[]),
  ('Aen.1.6', 'īnferretque deōs Latiō genus unde Latīnum', 'SDDDD', <int>[]),
  ('Aen.1.7', 'Albānīque patrēs atque altae moenia Rōmae', 'SDSSD', [2]),
  ('Aen.1.9', 'quidve dolēns rēgīna deum tot volvere cāsūs', 'DSDSD', <int>[]),
  ('Aen.1.10', 'īnsignem pietāte virum tot adīre labōrēs', 'SDDDD', <int>[]),
  ('Ecl.1.1', 'Tītyre, tū patulae recubāns sub tegmine fāgī', 'DDDSD', <int>[]),
  ('Ecl.1.2', 'silvestrem tenuī Mūsam meditāris avēnā', 'SDSDD', <int>[]),
  ('Ecl.1.3', 'nōs patriae fīnīs et dulcia linquimus arva', 'DSSDD', <int>[]),
  ('Ecl.1.4', 'nōs patriam fugimus, tū, Tītyre, lentus in umbrā', 'DDSDD', <int>[]),
  ('Ecl.1.5', 'formōsam resonāre docēs Amaryllida silvās', 'SDDDD', <int>[]),
  ('Met.1.1', 'In nova fert animus mūtātās dīcere fōrmās', 'DDSSD', <int>[]),
  ('Met.1.2', 'corpora, dī, coeptīs nam vōs mūtāstis et illās', 'DSSSD', <int>[]),
  ('Met.1.3', 'adspīrāte meīs prīmāque ab orīgine mundī', 'SDSDD', [2]),
  ('Met.1.4', 'ad mea perpetuum dēdūcite tempora carmen', 'DDSDD', <int>[]),
  ('DRN.1.1', 'Aeneadum genetrix, hominum dīvumque voluptās', 'DDDSD', <int>[]),
  ('DRN.1.2', 'alma Venus, caelī subter lābentia signa', 'DSSSD', <int>[]),
  ('DRN.1.3', 'quae mare nāvigerum, quae terrās frūgiferentīs', 'DDSSD', <int>[]),
];

const prose = [
  'Gallia est omnis divisa in partes tres',
  'Marcus in bibliotheca libros legit et notas facit.',
  'Senatores de re publica diu disputaverunt.',
  'Post meridiem puella ad flumen ambulavit.',
  'Quo usque tandem abutere, Catilina, patientia nostra?',
  'Hodie magister in foro diu de litteris disputavit.',
];

// Our metrical divisions, counting a synizesis as one position. Dots separate
// positions, bars separate feet, and / marks a selected internal word break.
// A final consonant from elision is kept with the adjoining position.
const greekFeet = <String, (String, String)>{
  'Il.1.1': ('DDSDD', 'μῆ·νιν·ἄ|ει·δε·θε|ὰ/Πη|λη·ϊ·ά|δεω·Ἀ·χι|λῆ·ος'),
  'Il.1.2': ('DSDSD', 'οὐ·λο·μέ|νην·ἣ|μυ·ρί᾽·Ἀ|χαι·οῖς|ἄλ·γε᾽·ἔ|θη·κε'),
  'Il.1.3': ('SSSDD', 'πολ·λὰς δ᾽|ἰφ·θί|μους·ψυ|χὰς·Ἄ·ϊ|δι·προ·ΐ|α·ψεν'),
  'Il.1.4': ('SSDDD', 'ἡ·ρώ|ων·αὐ|τοὺς·δὲ·ἑ|λώ·ρι·α|τεῦ·χε·κύ|νεσ·σιν'),
  'Il.1.5': ('SDDDD', 'οἰ·ω|νοῖ·σί·τε|πᾶ·σι·Δι|ὸς δ᾽·ἐ·τε|λεί·ε·το|βου·λή'),
  'Il.1.6': ('SSDSD', 'ἐξ·οὗ|δὴ·τὰ|πρῶ·τα·δι|α·στή|την·ἐ·ρί|σαν·τε'),
  'Il.1.7': ('DDSSD', 'Ἀ·τρε·ΐ|δης·τε·ἄ|ναξ·ἀν|δρῶν·καὶ|δῖ·ος·Ἀ|χιλ·λεύς'),
  'Il.1.9': ('SDDDD', 'Λη·τοῦς|καὶ·Δι·ὸς|υἱ·ός·ὃ|γὰρ·βα·σι|λῆ·ϊ·χο|λω·θείς'),
  'Il.1.10': ('DDDDD', 'νοῦ·σον·ἀ|νὰ·στρα·τὸν|ὄρ·σε·κα|κήν·ὀ·λέ|κον·το·δὲ|λα·οί'),
  'Il.23.221': ('SSSSS', 'ψυ·χὴν|κι·κλή|σκων·Πα|τρο·κλῆ|ος·δει|λοῖ·ο'),
  'Od.1.1': ('DDDDD', 'ἄν·δρα·μοι|ἔν·νε·πε|μοῦ·σα/πο|λύ·τρο·πον|ὃς·μά·λα|πολ·λά'),
  'Od.1.2': ('DSDDD', 'πλάγ·χθη·ἐ|πεὶ·Τροί|ης·ἱ·ε|ρὸν·πτο·λί|ε·θρον·ἔ|περ·σεν'),
  'Od.1.3': ('SSDDD', 'πολ·λῶν δ᾽|ἀν·θρώ|πων·ἴ·δεν|ἄ·στε·α|καὶ·νό·ον|ἔ·γνω'),
  'Od.1.4': ('DSDDD', 'πολ·λὰ δ᾽·ὅ γ᾽|ἐν·πόν|τῳ·πά·θεν|ἄλ·γε·α|ὃν·κα·τὰ|θυ·μόν'),
  'Od.1.5': ('DSSSD', 'ἀρ·νύ·με|νος·ἥν|τε·ψυ|χὴν·καὶ|νό·στον·ἑ|ταί·ρων'),
  'Od.1.6': ('SDSDD', 'ἀλλ᾽·οὐδ᾽|ὣς·ἑ·τά|ρους·ἐρ|ρύ·σα·το|ἱ·έ·με|νός·περ'),
  'Hymn.4.1': ('SSDSD', 'Ἑρ·μῆν|ὕμ·νει|Μοῦ·σα·Δι|ὸς·καὶ|Μαι·ά·δος|υἱ·όν'),
};

final greek = {for (final e in greekFeet.entries) e.key: e.value.$1};

/// Build a manual annotation from the marked positions, independent of the
/// five-letter key used to score external predictions.
HexameterLineScan manualGreek(String ref) {
  final divided = greekFeet[ref]!.$2;
  final feet = <String>[];
  for (final (i, foot) in divided.split('|').indexed) {
    final positions = foot.split(RegExp('[·/]'));
    if (positions.any((s) => s.trim().isEmpty)) throw FormatException('Empty position in $ref');
    final symbols = i == 5 ? '-x' : (positions.length == 3 ? '-uu' : '--');
    if (symbols.length != positions.length) throw FormatException('Invalid foot in $ref');
    final cut = foot.contains('/') ? foot.split('/').first.split('·').length : null;
    feet.add(cut == null ? symbols : symbols.replaceRange(cut, cut, '//'));
  }
  return parseManualHexameter(
    ref: ref,
    sourceText: divided,
    annotation: feet.join('|'),
    language: 'grc',
  );
}

String? scheme(HexameterLineScan scan) {
  if (!scan.resolved || scan.feet.length != 6) return null;
  return [
    for (final foot in scan.feet.take(5))
      switch (foot.kind) {
        FootKind.dactyl => 'D',
        FootKind.spondee => 'S',
        _ => '?',
      },
  ].join();
}

Map<String, Object?> scoreGreek(Map<String, Object?> predictions) {
  for (final entry in predictions.entries) {
    final value = entry.value;
    final valid = value is String && RegExp(r'^[DS]{5}$').hasMatch(value);
    if (!greek.containsKey(entry.key) || !valid) {
      throw FormatException('Unknown line or invalid scheme for ${entry.key}');
    }
  }
  final hits = greek.keys.where((id) => predictions[id] == greek[id]).length;
  final errors = List.filled(5, 0);
  for (final entry in predictions.entries) {
    final actual = entry.value as String;
    for (var i = 0; i < errors.length; i++) {
      if (actual[i] != greek[entry.key]![i]) errors[i]++;
    }
  }
  return {
    'lines': greek.length,
    'errors_by_foot': errors,
    'incorrect': [
      for (final id in predictions.keys)
        if (predictions[id] != greek[id]) id,
    ],
    'submitted': predictions.length,
    'coverage': predictions.length / greek.length,
    'accuracy_on_submitted': predictions.isEmpty ? null : hits / predictions.length,
    'missing': greek.keys.where((id) => !predictions.containsKey(id)).toList(),
  };
}

Map<String, Object> scoreLatin({bool plain = false}) {
  var resolved = 0, correct = 0, elisions = 0;
  final rows = <Map<String, Object?>>[];
  for (final (ref, text, gold, expected) in latin) {
    final input = plain ? unmarked(text) : text;
    final scan = scanLatinHexameter(input, ref: ref);
    final actual = scheme(scan);
    final lost = scan.elisions.map((e) => e.fromWord).toList();
    if (actual != null) resolved++;
    if (actual == gold) correct++;
    if (lost.join(',') == expected.join(',')) elisions++;
    rows.add({
      'ref': ref,
      'gold': gold,
      'predicted': actual,
      'expected_elisions': expected,
      'predicted_elisions': lost,
    });
  }
  final falsePositives = [
    for (final (index, line) in prose.indexed)
      if (scanLatinHexameter(line).resolved) index,
  ];
  return {
    'lines': rows,
    'unresolved': [
      for (final row in rows)
        if (row['predicted'] == null) row['ref'],
    ],
    'by_work': {
      for (final work in latin.map((line) => line.$1.split('.').first).toSet())
        work: _workScores(rows.where((r) => (r['ref'] as String).startsWith('$work.'))),
    },
    'coverage': resolved / latin.length,
    'exact_scheme_accuracy': correct / latin.length,
    'exact_elision_accuracy': elisions / latin.length,
    'prose_accepted': falsePositives,
    'prose_false_positive_rate': falsePositives.length / prose.length,
  };
}

String unmarked(String text) =>
    String.fromCharCodes(decompose(text).where((r) => r != 0x304 && r != 0x306));

Map<String, int> _workScores(Iterable<Map<String, Object?>> rows) => {
  'lines': rows.length,
  'resolved': rows.where((r) => r['predicted'] != null).length,
  'correct': rows.where((r) => r['gold'] == r['predicted']).length,
};

void main(List<String> args) {
  if (args.length > 1) throw ArgumentError('Expected at most one Greek predictions JSON file');
  final predictions = args.isEmpty
      ? <String, Object?>{}
      : jsonDecode(File(args.single).readAsStringSync()) as Map<String, Object?>;
  final report = {
    'latin': scoreLatin(),
    'latin_unmarked': scoreLatin(plain: true),
    'greek': scoreGreek(predictions),
  };
  stdout.writeln(jsonEncode(report));
}
