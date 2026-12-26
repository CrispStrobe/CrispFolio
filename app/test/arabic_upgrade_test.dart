import 'dart:typed_data';

import 'package:crispfolio/data/build.dart' as build;
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show UserError;

import 'support.dart';

void main() {
  const candidates = '[{"lex":"نُبُوَّة","cas":"g"}]';
  final edition = info('munqidh', 'ar', 'plain');
  final prepared =
      (PackBuilder(edition)
            ..passage('1.1')
            ..token('النبوة', layers: {'camelCandidates': candidates})
            ..annotations.add(Annotation('machineTranslation', 0, 1, {'text': 'prophethood'})))
          .build();

  Uint8List install(Uint8List original) => build.addNow((
    add: build.Addition.arabicReadings,
    text: original,
    sources: [prepared],
    read: null,
  ));

  test('upgrading an installed edition keeps local layers, notes and translations', () {
    final original = PackBuilder(edition)
      ..passage('1.1')
      ..token('النبوة', layers: {'lemma': 'نُبُوَّة'})
      ..annotations.add(Annotation('note', 0, 1, {'text': 'my note'}));
    final upgraded = install(original.build());
    final pack = Pack.open(upgraded);
    expect(pack.token(0)['camelCandidates'], candidates);
    expect(pack.token(0)['lemma'], 'نُبُوَّة');
    expect(pack.annotations.map((a) => a.data['text']), ['my note', 'prophethood']);
    expect(install(upgraded), same(upgraded));
    original.annotations.add(Annotation('machineTranslation', 0, 1, {'text': 'prophecy'}));
    final translated = Pack.open(install(original.build()));
    expect(translated.annotations.map((a) => a.data['text']), ['my note', 'prophecy']);
  });

  test('the upgrade refuses mismatched spelling or passage references', () {
    for (final (ref, word) in [('1.2', 'النبوة'), ('1.1', 'النبأ')]) {
      final original = PackBuilder(edition)
        ..passage(ref)
        ..token(word);
      expect(() => install(original.build()), throwsA(isA<UserError>()));
    }
  });
}
