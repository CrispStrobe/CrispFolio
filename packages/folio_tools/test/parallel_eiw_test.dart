import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/src/parallel_history.dart';
import 'package:folio_tools/src/parallel_navigation.dart';
import 'package:folio_tools/src/parallel_refinement.dart';
import 'package:folio_tools/src/translation.dart';
import 'package:test/test.dart';

const revision = '124ccde40b3fb6f51571eed526ebfb6fefcdcbf5';

File _fixtureFile(String path) {
  final file = File('tool/eiw_translations/banat-suad/$path');
  return file.existsSync() ? file : File('../../${file.path}');
}

PackInfo _info(String language) =>
    catalogue.singleWhere((e) => e.info().id == 'eiw-banat-suad-$language').info();

Future<Pack> _reading(String language) async {
  final entry = catalogue.singleWhere((e) => e.info().id == 'eiw-banat-suad-$language');
  final file = _fixtureFile('$language/readings.tsv');
  final result = await entry.build((uri, {range}) async {
    expect(uri.host, 'huggingface.co');
    expect(uri.path, contains(revision));
    return file.readAsBytes();
  });
  return Pack.open(result.pack.build());
}

Pack _fixture(PackInfo info, List<String> refs) {
  final builder = PackBuilder(info);
  for (final ref in refs) {
    builder.passage(ref);
    builder.token('word');
  }
  return Pack.open(builder.build());
}

void main() {
  test('actual source pairs and both omissions survive import and navigation', () async {
    final arabic = await _reading('ar'), english = await _reading('en');
    final edges =
        (jsonDecode(_fixtureFile('alignment.json').readAsStringSync())
                as Map<String, dynamic>)['edges']
            as List<dynamic>;
    expect(edges.length, 59);
    expect(isSameWork(arabic.info, english.info), isTrue);
    expect(sameWork(arabic.info, english.info), isTrue);
    expect(dividedAlike(arabic, english), isTrue);
    expect(LineGroups.of(arabic, english), isNull);
    var pairs = 0;
    for (final edge in edges.cast<Map<String, dynamic>>()) {
      for (final (source, target, from, to) in [
        (arabic, english, edge['ar'] as String?, edge['en'] as String?),
        (english, arabic, edge['en'] as String?, edge['ar'] as String?),
      ]) {
        if (from == null) continue;
        final p = source.find(from).where((p) => source.refs[p] == from).single;
        expect(p, isNonNegative);
        final suggestions = suggestParallel(source, p, target);
        expect(refinementWindow(source, p, target), isNull);
        if (to == null) {
          expect(suggestions.choices, isEmpty);
          expect(alongside(source, p, target), isEmpty);
          expect(partBeside(source, p, target), isEmpty);
          expect(compareWithMap(source, p, target, Uint8List(5)).result.choices, isEmpty);
          final old = (method: 'position', choices: <ParallelPreview>[]);
          expect(ParallelHistory().refine(source, p, target, old).method, 'none');
        } else {
          final q = target.find(to).where((p) => target.refs[p] == to).single;
          expect(suggestions.method, 'recension-ref');
          expect(suggestions.choices.single.passage, q);
          expect(suggestions.choices.single.token, target.start(q));
          expect(alongside(source, p, target), [q]);
          expect(sourceRecensionAt(source, p, target), q);
          expect(
            sourceRecensionSpan(
              source,
              source.start(p),
              source.end(p),
              target,
              target.start(q),
              target.end(q),
            ),
            isTrue,
          );
          pairs++;
        }
      }
    }
    expect(pairs, 114);
  });

  test('unknown revision, ambiguous references, and a missing line never guess', () {
    final a = _fixture(_info('ar'), ['1', '2', 'extra-3', '3', '43', '58']);
    final b = _fixture(_info('en'), ['1', '2', '2', '3', '43', '58']);
    expect(suggestParallel(a, 0, b).method, 'recension-ref');
    expect(suggestParallel(a, 1, b).choices, isEmpty);
    expect(suggestParallel(a, 2, b).choices, isEmpty);
    expect(suggestParallel(a, 4, b).choices, isEmpty);
    final partial = _fixture(_info('en'), ['1', '58']);
    expect(suggestParallel(a, 3, partial).choices, isEmpty);
    final changed = _fixture(
      PackInfo(
        id: _info('en').id,
        title: 'Bānat Suʿād',
        source: _info('en').source,
        language: 'en',
        edition: _info('en').edition,
        licence: Licence.parse('CC0-1.0'),
        attribution: 'synthetic',
        revision: 'unknown',
      ),
      ['1', '2', '3'],
    );
    expect(isSameWork(a.info, changed.info), isFalse);
    expect(suggestParallel(a, 0, changed).choices, isEmpty);
    expect(alongside(a, 0, changed), isEmpty);
    expect(dividedAlike(a, changed), isFalse);
    expect(TranslationLinks(a, changed).matcher, isNull);
  });
}
