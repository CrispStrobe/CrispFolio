@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:folio_core/folio_core.dart' show Reading, wordPattern;
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:test/test.dart';

/// Tiny models with random weights, and what PyTorch makes of them. The scripts of
/// CrispEmbed in tools/diacritics write such models.
late final String _folder;

Future<void> main() async {
  // The tests may run from the root of the repository, too.
  final package = await Isolate.resolvePackageUri(Uri.parse('package:folio_translate/'));
  _folder = package!.resolve('../test/fixtures').toFilePath();
  final expected = jsonDecode(File('$_folder/marker.json').readAsStringSync()) as Map;

  for (final kind in ['lstm', 'gru']) {
    final path = '$_folder/marker-$kind.gguf';
    final {
      'text': text as String,
      'marked': marked as String,
      'shares': shares as List,
      'weakest': weakest as List,
    } = expected[kind] as Map;
    final words = [for (final m in wordPattern.allMatches(marked)) m[0]!];

    test('$kind: the marks and shares are those of the original', () {
      final read = DartMarker.ofFile(File(path).readAsBytesSync()).steps([text]).last!.single;
      expect([for (final r in read) r.text], words);
      for (final (i, r) in read.indexed) {
        expect(r.share, closeTo(shares[i] as num, 1e-5));
        expect(r.weakest, closeTo(weakest[i] as num, 1e-5));
      }
    });

    test('$kind: texts do not change each other, in one isolate or several', () async {
      final texts = ['ab', text, '', 'cab abc', '. ,', text.substring(5)];
      final marker = DartMarker.ofFile(File(path).readAsBytesSync());
      final together = marker.steps(texts).last!;
      final alone = [
        for (final t in texts) marker.steps([t]).last!.single,
      ];
      for (final (i, t) in together.indexed) {
        expect([for (final r in t) r.text], [for (final r in alone[i]) r.text]);
        for (final (k, r) in t.indexed) {
          expect(r.share, closeTo(alone[i][k].share, 1e-6));
        }
      }
      expect(together[2], isEmpty);
      final shared = await markTexts(path, texts, workers: 2);
      expect(
        [
          for (final t in shared)
            for (final r in t) r.text,
        ],
        [
          for (final t in together)
            for (final r in t) r.text,
        ],
      );
    });

    test('$kind: marks that are there stay, and the new ones agree with them', () {
      final marker = DartMarker.ofFile(File(path).readAsBytesSync());
      // An acute is there, so no other mark above is added.
      final read = marker.steps(['a\u0301b c\u0301']).last!.single;
      expect(read.first.text, startsWith('a\u0301'));
      expect(read.map((r) => r.text).join(), isNot(contains('\u0308\u0301')));
      expect(read.last.text, contains('\u0301'));
      expect(read.last.text, isNot(contains('\u0308')));
    });

    test('$kind: a doubtful word has other readings, which keep what is there', () {
      final marker = DartMarker.ofFile(File(path).readAsBytesSync());
      final read = marker.steps(['a\u0301b cab, abc']).last!.single;
      expect(read.where((r) => r.others.isNotEmpty), isNotEmpty);
      for (final r in read) {
        expect(r.others.length, lessThanOrEqualTo(2));
        expect({r.text, ...r.others}, hasLength(r.others.length + 1));
        for (final o in r.others) {
          expect(
            o.replaceAll(RegExp(r'\p{M}', unicode: true), ''),
            r.text.replaceAll(RegExp(r'\p{M}', unicode: true), ''),
          );
        }
      }
      expect(read.first.others, everyElement(contains('\u0301')));
    });
  }

  final library = Platform.environment['CRISPEMBED_LIBRARY'];
  test('the native library reads the same, however many isolates share the work', () async {
    final path = '$_folder/marker-lstm.gguf';
    final text = (expected['lstm'] as Map)['text'] as String;
    final texts = [for (var i = 0; i < 60; i++) i % 7 == 3 ? '' : '$text ${text * (i % 5)}'];
    List<List<(String, double)>> plain(List<List<Reading>> read) => [
      for (final t in read) [for (final r in t) (r.text, r.share)],
    ];
    final marker = NativeMarker(library!, path);
    final alone = plain(await marker.mark(texts));
    expect(alone[3], isEmpty);
    expect(plain(await marker.mark(texts, workers: 3)), alone);
    expect(await marker.mark(const [], workers: 3), isEmpty);
    final own = await markTexts(path, texts);
    expect(
      [
        for (final t in alone) [for (final w in t) w.$1],
      ],
      [
        for (final t in own) [for (final r in t) r.text],
      ],
    );
  }, skip: library == null ? 'needs CRISPEMBED_LIBRARY' : false);

  test('other files are refused', () async {
    expect(
      () => DartMarker.ofFile(utf8.encode('no model, but long enough')),
      throwsFormatException,
    );
    await expectLater(markTexts('$_folder/marker.json', ['ab']), throwsFormatException);
  });
}
