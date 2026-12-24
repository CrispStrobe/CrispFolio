@TestOn('vm')
library;

import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import 'package_root.dart';

/// Reads a pack made by an older version of the code, so a change to the
/// format that would break downloads shows up here.
///
/// Regenerate the fixture only for a deliberate format change:
/// `dart run packages/folio_core/tool/make_golden.dart`
Future<void> main() async {
  final root = await packageRoot();
  final pack = Pack.open(
    File.fromUri(root.uri.resolve('test/fixtures/golden.folio')).readAsBytesSync(),
  );

  test('an old pack still says what it holds', () {
    final info = pack.info;
    expect(info.id, 'golden');
    expect(info.title, 'Golden pack');
    expect(info.author, 'The CrispFolio authors');
    expect(info.edition, 'A made-up edition');
    expect(info.language, 'grc');
    expect(info.licence.id, 'CC-BY-4.0');
    expect(info.source, 'https://example.org/golden');
    expect(info.revision, '1');
    expect(info.references, 'bible');
    expect(info.notes, ['Two passages, one note.']);
    expect(info.rightToLeft, isFalse);
  });

  test('passages and the source text are unchanged', () {
    expect(pack.tokenCount, 8);
    expect(pack.passageCount, 2);
    expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], ['JHN.1.1', 'JHN.1.2']);
    expect(pack.passageText(0), '¶ Ἐν ἀρχῇ λόγος, ἦν.');
    expect(pack.passageText(1), 'οὗτος ἦν ἐν ἀρχῇ.');
    expect(pack.text(0, pack.tokenCount), 'Ἐν ἀρχῇ λόγος, ἦν. οὗτος ἦν ἐν ἀρχῇ.');
    expect(pack.lead(1), isEmpty);
    expect(pack.parts, ['JHN']);
  });

  test('layers keep their values', () {
    String values(String name) =>
        [for (var t = 0; t < pack.tokenCount; t++) pack.layer(name)!.value(t)].join('|');
    expect(values('lemma'), 'ἐν|ἀρχή|λόγος|εἰμί|οὗτος|εἰμί|ἐν|ἀρχή');
    expect(values('strong'), '1722|746|3056||||1722|746');
    expect(values('form'), 'εν|αρχη|λογοσ|ην|ουτοσ|ην|εν|αρχη');
    expect(values('morph').split('|').where((m) => m.isNotEmpty), hasLength(8));
  });

  test('search finds what the old pack offered', () {
    List<String> search(String query) => [
      for (final hit in Query.parse(query).run(pack)) pack.refs[hit.passage],
    ];
    expect(search('"εν αρχη"'), ['JHN.1.1', 'JHN.1.2'], reason: 'accents are optional');
    expect(search('lemma:αρχη'), ['JHN.1.1', 'JHN.1.2']);
    expect(search('strong:746'), ['JHN.1.1', 'JHN.1.2']);
    expect(search('morph:N-DSF&lemma:αρχη'), ['JHN.1.1', 'JHN.1.2']);
  });

  test('annotations survive', () {
    final notes = pack.annotationsOf(0);
    expect(notes, hasLength(1));
    expect(notes.single.type, 'note');
    expect(notes.single.start, 1);
    expect(notes.single.end, 2);
    expect(notes.single.data, {'text': 'A word about the beginning.'});
    expect(pack.annotationsOf(1), isEmpty);
    expect(pack.page(0), isNull);
  });
}
