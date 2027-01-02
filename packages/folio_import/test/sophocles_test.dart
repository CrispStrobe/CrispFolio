import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info() => PackInfo(
  id: 'sophocles',
  title: 'Sophocles',
  language: 'grc',
  licence: Licence.parse('LicenseRef-Public-Domain'),
  attribution: 'test',
  source: 'test',
  references: 'lexicon',
);

void main() {
  test('Sophocles JSON keeps Greek headwords, HTML lines and review state', () {
    final source = jsonEncode([
      {'w': 'λόγος', 'd': '<b>λόγος</b>, ου, ὁ, word, speech.<br>Plat. &gt; reference.'},
      {'w': 'θεός', 'd': '<b>θεός</b>, οῦ, ὁ, god.'},
    ]);
    final result = importSophoclesJson(source, _info());
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 2);
    expect(result.warnings, isEmpty);
    expect(pack.layer('lemma')!.value(pack.start(0)), 'λόγος');
    expect(pack.layer('review')!.value(pack.start(0)), 'needs_review');
    expect(pack.passageText(0), contains('word, speech.'));
    expect(pack.passageText(0), contains('Plat. > reference.'));
    expect(Lexicon([pack]).find('λογος', 'grc').single.lemma, 'λόγος');
  });

  final root = Platform.environment['FOLIO_LEXICON_SOURCES'];
  test('full mirrored Sophocles source verifies and builds 46,916 articles', () async {
    final entry = catalogue.firstWhere((e) => e.info().id == 'sophocles');
    final file = File('$root/lexicons/a/sophocles/Sophocles.json');
    final bytes = await file.readAsBytes();
    final result = importSophoclesJson(utf8.decode(bytes), entry.info());
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 46916);
    expect(result.warnings, isEmpty);
    final logos = pack.find('λόγος');
    expect(logos, isNotEmpty);
    expect(pack.layer('review')!.value(pack.start(logos.first)), 'needs_review');
    expect(pack.passageText(logos.first), contains('word, speech'));
    expect(pack.passageText(logos.first), isNot(contains('<b>')));
    expect(pack.passageText(pack.find('θεός').single), contains('god, in general'));
  }, skip: root == null ? 'Set FOLIO_LEXICON_SOURCES to the staged mirror root' : false);
}
