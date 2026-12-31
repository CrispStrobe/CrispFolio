import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

const hebrew = '''<lexicon xmlns="http://openscriptures.github.com/morphhb/namespace">
  <entry id="H1"><w pos="n-m" pron="awb" xlit="ʼâb" xml:lang="heb">אָב</w>
  <meaning><def>father</def>, ancestor</meaning><usage>father</usage></entry>
  <entry id="H2"><w pos="n-m" xlit="ʼab" xml:lang="arc">אַב</w>
  <source>corresponding to <w src="H1">1</w><note>editorial</note></source>
  <usage>father.</usage></entry>
  <entry id="H1254"><w pos="v" xml:lang="heb">בָּרָא</w>
  <meaning>to <def>create</def>, <def>cut down</def></meaning></entry>
  </lexicon>''';

Future<List<dynamic>> entries(Pack pack, String word, String language) async {
  final define = commands.singleWhere((c) => c.name == 'define');
  final result = await define(MemoryLibrary([pack]), {'word': word, 'language': language});
  return result['entries'] as List;
}

void main() {
  test('HebrewStrong separates language, gloss, notes and cross-references', () async {
    final info = entryOf('hebrew-strong').info();
    final bytes = importHebrewStrong(hebrew, info).pack.build();
    final pack = Pack.open(bytes);
    expect(List.generate(pack.passageCount, (i) => pack.refs[i]), ['H0001', 'H0002', 'H1254']);
    final at = pack.start(1);
    expect(pack.layer('source-lang')!.value(at), 'arc');
    expect(pack.layer('strong-links')!.value(at), 'H0001');
    expect(pack.layer('editorial-note')!.value(at), 'editorial');
    expect(pack.passageText(1), contains('corresponding to H0001'));
    expect(pack.passageText(1), isNot(contains('editorial')));
    expect((await entries(pack, 'h1', 'hbo')).single['ref'], 'H0001');
    expect((await entries(pack, 'H2', 'arc')).single['headword'], 'אַב');
    expect(await entries(pack, 'אב', 'he'), hasLength(2));
    final found = (await entries(Pack.open(bytes), 'ברא', 'hbo')).single;
    expect(found['ref'], 'H1254');
    expect(found['gloss'], 'create, cut down');
    expect(found['text'], contains('to create, cut down'));
  });
  test('reject malformed or duplicate identifiers before creating a pack', () {
    for (final id in ['H1', 'H0', 'G2', 'H99!']) {
      expect(
        () => importHebrewStrong(
          hebrew.replaceFirst('id="H2"', 'id="$id"'),
          entryOf('hebrew-strong').info(),
        ),
        throwsFormatException,
      );
    }
  });
  for (final (id, name, size, count, lemma, number, lang) in [
    ('hebrew-strong', 'hebrew.xml', 2749042, 8674, 'ברא', 'H1254', 'hbo'),
    ('abbott-smith', 'abbott.xml', 5698817, 5896, 'λόγος', 'G3056', 'grc'),
  ]) {
    final entry = entryOf(id);
    test('$id is available to store readers and refuses altered bytes', () async {
      expect(entry.info().licence.availableInCorpus(forStore: true), isTrue);
      expect(entry.info().references, 'lexicon');
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.toString(), entry.info().source);
          expect(uri.pathSegments, contains(entry.info().revision));
          return Uint8List(size);
        }),
        throwsFormatException,
      );
    });
    final folder = Platform.environment['FOLIO_LEXICON_XML'];
    test(
      '$id complete source, on-disk reopen and lookup',
      () async {
        final result = await entry.build((uri, {range}) => File('$folder/$name').readAsBytes());
        final dir = await Directory.systemTemp.createTemp('folio-lexicon');
        addTearDown(() => dir.delete(recursive: true));
        final file = await File('${dir.path}/$id.folio').writeAsBytes(result.pack.build());
        final pack = Pack.open(await file.readAsBytes());
        expect(pack.passageCount, count);
        final direct = (await entries(pack, number, lang)).first;
        expect(direct['text'], isNotEmpty);
        expect((await entries(pack, lemma, lang)).map((r) => r['ref']), contains(direct['ref']));
      },
      skip: folder == null
          ? 'Set FOLIO_LEXICON_XML to a folder containing the two pinned source files'
          : false,
    );
  }
}
