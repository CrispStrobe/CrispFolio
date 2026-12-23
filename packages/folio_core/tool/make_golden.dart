/// Writes the pack that `test/golden_test.dart` reads, so a change to the
/// format shows up as a failed test instead of a broken download.
///
///     dart run packages/folio_core/tool/make_golden.dart
library;

import 'dart:io';

import 'package:folio_core/folio_core.dart';

void main() {
  final info = PackInfo(
    id: 'golden',
    title: 'Golden pack',
    author: 'The CrispFolio authors',
    edition: 'A made-up edition',
    language: 'grc',
    licence: Licence.parse('CC-BY-4.0'),
    attribution: 'Made for a test, CC BY 4.0',
    source: 'https://example.org/golden',
    revision: '1',
    references: 'bible',
    notes: ['Two passages, one note.'],
  );
  final builder = PackBuilder(info);
  builder.passage('JHN.1.1', lead: '¶ ');
  builder.token('Ἐν', layers: {'lemma': 'ἐν', 'morph': 'PREP', 'strong': '1722', 'gloss': 'In'});
  builder.token(
    'ἀρχῇ',
    layers: {'lemma': 'ἀρχή', 'morph': 'N-DSF', 'strong': '746', 'gloss': 'beginning'},
  );
  builder.token(
    'λόγος',
    after: ', ',
    layers: {'lemma': 'λόγος', 'morph': 'N-NSM', 'strong': '3056', 'gloss': 'word'},
  );
  builder.token('ἦν', after: '.', layers: {'lemma': 'εἰμί', 'morph': 'V-IAI-3S', 'gloss': 'was'});
  builder.annotations.add(Annotation('note', 1, 2, {'text': 'A word about the beginning.'}));
  builder.passage('JHN.1.2');
  builder.token('οὗτος', layers: {'lemma': 'οὗτος', 'morph': 'D-NSM', 'gloss': 'this'});
  builder.token('ἦν', layers: {'lemma': 'εἰμί', 'morph': 'V-IAI-3S', 'gloss': 'was'});
  builder.token('ἐν', layers: {'lemma': 'ἐν', 'morph': 'PREP', 'strong': '1722', 'gloss': 'in'});
  builder.token(
    'ἀρχῇ',
    after: '.',
    layers: {'lemma': 'ἀρχή', 'morph': 'N-DSF', 'strong': '746', 'gloss': 'beginning'},
  );

  final file = File.fromUri(Platform.script.resolve('../test/fixtures/golden.folio'));
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(builder.build());
  stdout.writeln('Wrote ${file.path}');
}
