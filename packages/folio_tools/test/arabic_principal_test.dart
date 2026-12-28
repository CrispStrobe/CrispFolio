import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/src/arabic_principal.dart';
import 'package:test/test.dart';

import '../../folio_core/test/compact_lexical_fixture.dart';

const header = 'id\tlemma\tpast\tpresent\timperative\tplural\n';
const first = 'cb-00000000000000000000000000000001';
const second = 'cb-00000000000000000000000000000002';
const third = 'cb-00000000000000000000000000000003';
const verb = '$first\tكَتَب\tكَتَبَ\tيَكْتُبُ\tاُكْتُبْ\t\n';
const noun = '$second\tكِتَاب\t\t\t\tكُتُبٌ\n';
const writer = '$third\tكَاتِب\t\t\t\tكَتَبَةٌ|كُتَّابٌ\n';
const identity = {
  'source': {'id': chainBankId},
};

void main() {
  test('resolve source-local IDs, including relation targets, without spelling fallback', () async {
    final pack = await CompactLexicalPack.fromBytes(base64Decode(compactFixtureA));
    final parent = (await pack.lookup('ar', 'يكتب')).single;
    final id = parent['id'] as String;
    expect(await pack.entryById(id), {...parent, 'match': 'id'});
    final edge = (parent['relations'] as List<Object?>).single as CompactLexicalJson;
    expect((await pack.entryById(edge['target'] as String))!['lemma'], 'كِتَابَة');
    for (final key in ['', 'كتب', 'unknown', '../$id', '$id\n']) {
      expect(await pack.entryById(key), isNull);
    }
    final table = await ArabicPrincipalForms.parse('$header$verb');
    await expectLater(table.lookup(pack, 'يكتب'), throwsArgumentError);
    expect(await arabicMasdarCandidates(pack, parent), isEmpty);
  });

  test('reject malformed rows, invalid alternatives, duplicate and unsorted IDs', () async {
    for (final bad in [
      '',
      header,
      'wrong\n$verb',
      '$header$verb$verb',
      '$header$noun$verb',
      '${header}cb-bad\tكتب\tكتب\t\t\t\n',
      '$header$first\tكتب\tكتب\t\t\n',
      '$header$first\t\tكتب\t\t\t\n',
      '$header$first\tكتب\t\t\t\t\n',
      '$header$first\tكتاب\t\t\t\tكتب|\n',
      '$header$first\tكتاب\t\t\t\tbooks\n',
      '$header$first\tكتاب\t\t\t\tـ\n',
    ]) {
      await expectLater(ArabicPrincipalForms.parse(bad), throwsFormatException, reason: bad);
    }
  });

  test('reverse lookup preserves homographs and puts exact vowel matches first', () async {
    final table = await ArabicPrincipalForms.parse('$header$verb$noun$writer');
    expect(table.length, 3);
    expect(table.parents('كتب'), {first: false, second: false});
    expect(table.parents('كُتُبٌ').keys, [second, first]);
    expect(table.parents('كُتُبٌ', fold: false), {second: true});
    expect(table.parents('كتب', fold: false), isEmpty);
    expect(table.parents('كَـتَـبَ').keys, [first, second]);
    expect(table.parents('كتبة'), {third: false});
    expect(table.parents('كتاب'), {third: false});
    expect(table.parents('يكتب'), {first: false});
    expect(table.parents('غغغغ'), isEmpty);
    expect(table.formsFor({...identity, 'id': third, 'lemma': 'كَاتِب'}), {
      'plural': ['كَتَبَةٌ', 'كُتَّابٌ'],
    });
    expect(table.formsFor({...identity, 'id': 'missing'}), isEmpty);
    expect(
      () => table.formsFor({...identity, 'id': second, 'lemma': 'كَاتِب'}),
      throwsFormatException,
    );
    expect(
      () => table.formsFor({
        'source': {'id': 'another'},
        'id': second,
        'lemma': 'كِتَاب',
      }),
      throwsFormatException,
    );
  });

  test('distinct IDs with identical headwords survive reverse lookup', () async {
    final table = await ArabicPrincipalForms.parse(
      '$header$verb${verb.replaceFirst(first, second)}',
    );
    expect(table.parents('يَكْتُبُ'), {first: true, second: true});
  });

  // Optional offline integration against the published pair. Use absolute paths.
  final clx = Platform.environment['FOLIO_CHAINBANK_CLX'];
  final tsv = Platform.environment['FOLIO_CHAINBANK_FORMS'];
  if (clx == null && tsv == null) return;

  group('reviewed ChainBank 1.3 and Camel Morph 1.0', () {
    late CompactLexicalPack pack;
    late ArabicPrincipalForms table;
    setUpAll(() async {
      pack = await CompactLexicalPack.fromBytes(await File(clx!).readAsBytes());
      table = await ArabicPrincipalForms.parse(await File(tsv!).readAsString());
      expect(pack.entryCount, 38883);
      expect(table.length, 28230);
    });

    test('reverse search covers weak, hamzated and derived verbs and broken plurals', () async {
      for (final (word, lemma, field) in const [
        ('قُلْ', 'قَال', 'imperative'),
        ('عِدْ', 'وَعَد', 'imperative'),
        ('يَقْرَأُ', 'قَرَأ', 'present'),
        ('اِسْتَغْفَرَ', 'ٱِسْتَغْفَر', 'past'),
        ('كُتُبٌ', 'كِتَاب', 'plural'),
        ('مَدَارِسُ', 'مَدْرَسَة', 'plural'),
      ]) {
        final page = await table.lookup(pack, word, fold: false);
        final parent = page.entries.singleWhere((e) => e['lemma'] == lemma);
        expect(parent['match'], 'generated');
        expect(table.formsFor(parent)[field], contains(word));
      }
      expect((await table.lookup(pack, 'يكتب', fold: false)).total, 0);
      expect((await table.lookup(pack, 'يكتب')).entries.first['match'], 'generated-folded');
    });

    test(
      'one stable page sequence spans direct and generated results without duplicates',
      () async {
        const term = 'كُتُبٌ';
        final folded = await table.lookup(pack, 'كتب', limit: 100);
        expect(folded.entries.firstWhere((e) => e['lemma'] == 'كَتَب')['match'], 'folded');
        final all = await table.lookup(pack, term, limit: 100);
        expect(all.entries.first['lemma'], 'كِتَاب');
        expect(all.entries.map((e) => e['lemma']), contains('كَتَب'));
        expect(all.entries.map((e) => e['id']).toSet(), hasLength(all.total));
        for (var i = 0; i <= all.total; i++) {
          final page = await table.lookup(pack, term, limit: 1, offset: i);
          expect(page.entries, all.entries.skip(i).take(1));
          expect(page.total, all.total);
          expect(page.hasMore, i + 1 < all.total);
        }
        await expectLater(table.lookup(pack, term, offset: -1), throwsArgumentError);
        await expectLater(table.lookup(pack, term, limit: 0), throwsArgumentError);
        await expectLater(table.lookup(pack, term, limit: 1001), throwsArgumentError);
        final root = await pack.lookupPage('ar', 'غفر', field: CompactLexicalQuery.root, limit: 4);
        expect(root.total, 19);
        expect(root.entries, hasLength(4));
      },
    );

    test(
      'maṣdar evidence retains direct verb-to-noun links and excludes unrelated senses',
      () async {
        final write = (await table.lookup(pack, 'يَكْتُبُ', fold: false)).entries.single;
        final edge = (await arabicMasdarCandidates(pack, write)).single;
        expect(edge['targetLemma'], 'كِتَابَة');
        expect(edge['kind'], 'derives:n_verb_i');
        expect(edge['reference'], 'chainbank_v1.3.csv:15508');
        final noun = await pack.entryById(edge['target'] as String);
        expect(await arabicMasdarCandidates(pack, noun!), isEmpty);
        expect(await arabicMasdarCandidates(pack, {...write, 'root': 'قول'}), isEmpty);
        final seek = (await table.lookup(pack, 'يَسْتَغْفِرُ', fold: false)).entries.single;
        final related = (await arabicMasdarCandidates(pack, seek)).map((e) => e['targetLemma']);
        expect(related, contains('ٱِسْتِغْفَار'));
        expect(related, isNot(contains('غُفْرَان')));
      },
    );
  });
}
