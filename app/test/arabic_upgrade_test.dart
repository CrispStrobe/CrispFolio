import 'dart:typed_data';

import 'package:crispfolio/data/build.dart' as build;
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show UserError, classicalLayer;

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

  test('rankings reach existing CAMeL installations without replacing personal data', () {
    final ranked = (PackBuilder.from(
      Pack.open(prepared),
    )..layer(classicalLayer, ['suggestion'])).build();
    Uint8List upgrade(Uint8List original) => build.addNow((
      add: build.Addition.arabicReadings,
      text: original,
      sources: [ranked],
      read: null,
    ));
    final local = PackBuilder.from(Pack.open(prepared))
      ..layer('personal', ['note'])
      ..annotations.add(Annotation('note', 0, 1, {'text': 'my note'}));
    final upgraded = upgrade(local.build());
    final book = Pack.open(upgraded);
    expect(book.layer(classicalLayer)!.value(0), 'suggestion');
    expect(book.layer('personal')!.value(0), 'note');
    expect(book.annotations.map((a) => a.data['text']), ['prophethood', 'my note']);
    expect(upgrade(upgraded), same(upgraded));
    final plain =
        (PackBuilder(edition)
              ..passage('1.1')
              ..token('النبوة'))
            .build();
    expect(Pack.open(upgrade(plain)).layer(classicalLayer)!.value(0), 'suggestion');
    final changed =
        (PackBuilder(edition)
              ..passage('1.1')
              ..token('النبوة', layers: {'camelCandidates': '[]'}))
            .build();
    expect(() => upgrade(changed), throwsA(isA<UserError>()));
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
