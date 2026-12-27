import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_tools/src/models.dart';
import 'package:folio_tools/src/parallel_navigation.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

import '../tool/align_passages.dart';

class _Encoder implements Encoder {
  _Encoder(this.rows);
  final List<List<double>> rows;
  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final row in rows) {
      yield Float32List.fromList(row);
    }
  }
}

void main() {
  final model = meaningModels.firstWhere((m) => m.id == 'meaning');
  final a = readEdition('a.txt', 'de', utf8.encode('Die Sonne scheint.'));
  final b = readEdition('b.txt', 'fr', utf8.encode('La lune brille.\n\nLe soleil brille.'));
  test('fallback and reversible semantic ordering', () async {
    final result = suggestParallel(a, 0, b);
    expect(result.method, 'position');
    expect(suggestParallel(a, -1, b).choices, isEmpty);
    final first = result.choices.first;
    final ranked = await rankParallel(
      a,
      0,
      result.choices,
      _Encoder([
        [1, 0],
        [0, 1],
        [1, 0],
      ]),
      model,
    );
    expect(ranked.last, first);
    expect(result.choices.first, first);
    expect(ranked.first, result.choices.last);
    await expectLater(
      rankParallel(
        a,
        0,
        result.choices,
        _Encoder([
          [1, 0],
        ]),
        model,
      ),
      throwsFormatException,
    );
  });
  test('long passages have distinct snippets around the predicted position', () {
    final c = readEdition('c.txt', 'en', utf8.encode(List.filled(200, 'word').join(' ')));
    final result = suggestParallel(a, 0, c);
    expect(result.choices.map((h) => h.token).toSet().length, 5);
    expect(result.choices.every((h) => h.passage == 0), isTrue);
  });
  final snapshot = Platform.environment['ALCORPUS_LINK_SNAPSHOT'];
  test('reader pack headings, omitted opening and displaced Isagoge chapter', () {
    final root = File('tool/alcorpus_works.json').existsSync() ? '.' : '../..';
    final registry =
        jsonDecode(File('$root/tool/alcorpus_works.json').readAsStringSync())
            as Map<String, dynamic>;
    final works = (registry['works'] as List<dynamic>).cast<Map<String, dynamic>>();
    final pair = [
      for (final language in ['ar', 'la'])
        () {
          final w = works.singleWhere((w) => w['id'] == 'alcorpus-avic-log.$language');
          final bytes = File('$snapshot/${w["path"]}').readAsBytesSync();
          expect(sha256.convert(bytes).toString(), w['sha256']);
          return readEdition('sample.xml', language, bytes);
        }(),
    ];
    final [ar, la] = pair;
    final start = ar.find('1.2.12.1').single;
    expect(suggestParallel(ar, ar.find('1.2.1.1').single, la).choices, isEmpty);
    final hits = suggestParallel(ar, start, la);
    expect(hits.method, 'lexical');
    expect(la.refs[hits.choices.first.passage], '3.1.1');
    expect(hits.choices.every((h) => la.refs[h.passage].startsWith('3.1.')), isTrue);
    final reverse = suggestParallel(la, hits.choices.first.passage, ar);
    expect(ar.refs[reverse.choices.first.passage], startsWith('1.2.12.'));
  }, skip: snapshot == null);
  final path = Platform.environment['FOLIO_E5_SMALL'];
  test(
    'local multilingual E5 can rerank the same previews',
    () async {
      final bytes = File(path!).readAsBytesSync();
      expect(sha256.convert(bytes).toString(), model.sha256);
      final choices = suggestParallel(a, 0, b).choices;
      final ranked = await rankParallel(a, 0, choices, DartEncoder.ofFile(bytes), model);
      expect(ranked.first.text, 'Le soleil brille.');
    },
    skip: path == null,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
