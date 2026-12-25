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
];

const prose = [
  'Gallia est omnis divisa in partes tres',
  'Quo usque tandem abutere, Catilina, patientia nostra?',
  'Hodie magister in foro diu de litteris disputavit.',
];

// Separate gold labels for the opening of the Iliad. No Latin fallback.
// Iliad 1.1 includes synizesis in Πηληϊάδεω.
const greek = {'Il.1.1': 'DDSDD', 'Il.1.2': 'DSDSD'};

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
  return {
    'lines': greek.length,
    'submitted': predictions.length,
    'coverage': predictions.length / greek.length,
    'accuracy_on_submitted': predictions.isEmpty ? null : hits / predictions.length,
    'missing': greek.keys.where((id) => !predictions.containsKey(id)).toList(),
  };
}

Map<String, Object> scoreLatin() {
  var resolved = 0, correct = 0, elisions = 0;
  final rows = <Map<String, Object?>>[];
  for (final (ref, text, gold, expected) in latin) {
    final scan = scanLatinHexameter(text, ref: ref);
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
    'coverage': resolved / latin.length,
    'exact_scheme_accuracy': correct / latin.length,
    'exact_elision_accuracy': elisions / latin.length,
    'prose_accepted': falsePositives,
    'prose_false_positive_rate': falsePositives.length / prose.length,
  };
}

void main(List<String> args) {
  if (args.length > 1) throw ArgumentError('Expected at most one Greek predictions JSON file');
  final predictions = args.isEmpty
      ? <String, Object?>{}
      : jsonDecode(File(args.single).readAsStringSync()) as Map<String, Object?>;
  stdout.writeln(jsonEncode({'latin': scoreLatin(), 'greek': scoreGreek(predictions)}));
}
