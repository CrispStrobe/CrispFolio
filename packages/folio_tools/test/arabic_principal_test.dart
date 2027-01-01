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

  test('canonical marks match exactly without losing gemination or hamza', () async {
    const teach = '$second\tعَلَّم\tعَلَّمَ\tيُعَلِّمُ\tعَلِّمْ\t\n';
    const know = '$first\tعَلِم\tعَلِمَ\tيَعْلَمُ\tاِعْلَمْ\t\n';
    const ask = '$third\tسَأَل\tسَأَلَ\tيَسْأَلُ\tاِسْأَلْ\t\n';
    final table = await ArabicPrincipalForms.parse('$header$know$teach$ask');
    const reordered = 'عَل\u064e\u0651مَ';
    expect(table.parents(reordered, fold: false), {second: true});
    expect(table.parents(reordered).keys, [second, first]);
    expect(table.parents('عَلَمَ', fold: false), isEmpty);
    expect(table.parents('سَا\u0654َلَ', fold: false), {third: true});
    expect(table.parents('سَالَ'), isEmpty);
  });

  test('distinct IDs with identical headwords survive reverse lookup', () async {
    final table = await ArabicPrincipalForms.parse(
      '$header$verb${verb.replaceFirst(first, second)}',
    );
    expect(table.parents('يَكْتُبُ'), {first: true, second: true});
  });

  test('maṣdar display preserves source evidence, homographs and abstentions', () {
    const read = <String, Object?>{'lemma': 'قَرَأ', 'root': 'قرأ'};
    const say = <String, Object?>{'lemma': 'قَال', 'root': 'قيل'};
    const links = <CompactLexicalJson>[
      {'targetLemma': 'قُرُوء', 'kind': 'derives:n_verb_i'},
      {'targetLemma': 'قِرَاءَة', 'kind': 'derives:n_verb_i'},
      {'targetLemma': 'مِقْرَاء', 'kind': 'derives:masdar_m'},
    ];
    expect(arabicMasdarDisplay(read, links), ['قِرَاءَة']);
    expect(links, hasLength(3));
    expect(arabicMasdarDisplay(read, const []), isEmpty);
    expect(arabicMasdarDisplay(read, [links.last]), ['مِقْرَاء']);
    expect(
      arabicMasdarDisplay(say, const [
        {'targetLemma': 'قَيْلُولَة', 'kind': 'derives:n_verb_i'},
        {'targetLemma': 'مَقِيل', 'kind': 'derives:masdar_m'},
      ]),
      ['قَيْلُولَة'],
    );
    expect(
      arabicMasdarDisplay({}, const [
        {'targetLemma': 'أ', 'kind': 'derives:masdar_m'},
        {'targetLemma': 'ب', 'kind': 'derives:masdar_m'},
      ]),
      ['أ', 'ب'],
    );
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

    final lex = Platform.environment['FOLIO_CHAINBANK_LEX'];
    if (lex != null) {
      test('all numbered source IDs are reachable without typing the ordinal', () async {
        var count = 0;
        for (final line in await File(lex).readAsLines()) {
          if (!line.startsWith('entry\t')) continue;
          final fields = line.split('\t');
          if (!fields[2].contains('_')) continue;
          final word = fields[2].split('_').first;
          final page = await table.lookup(pack, word, fold: false, limit: 100);
          final item = page.entries.singleWhere((e) => e['id'] == fields[1]);
          expect(arabicDisplayLemma(item), word);
          expect(item['lemma'], fields[2]);
          count++;
        }
        expect(count, 256);
      });

      test('every verb keeps its evidence and at least one choice when supported', () async {
        var verbs = 0, supported = 0, edges = 0, before = 0, after = 0, changed = 0;
        for (final row in await File(lex).readAsLines()) {
          if (!row.startsWith('entry\t')) continue;
          final fields = row.split('\t');
          if (fields[4] != 'verb') continue;
          final entry = (await pack.entryById(fields[1]))!;
          expect(entry['lemma'], fields[2]);
          final links = await arabicMasdarCandidates(pack, entry);
          final all = links.map((x) => x['targetLemma']).toSet();
          final display = arabicMasdarDisplay(entry, links);
          expect(display.isEmpty, all.isEmpty, reason: fields[1]);
          expect(all.containsAll(display), isTrue, reason: fields[1]);
          verbs++;
          if (links.isNotEmpty) supported++;
          edges += links.length;
          before += all.length;
          after += display.length;
          if (all.length != display.length) changed++;
        }
        expect(
          [verbs, supported, edges, before, after, changed],
          [11320, 5668, 8239, 8236, 7735, 380],
        );
      }, timeout: const Timeout(Duration(minutes: 2)));
    }

    test('learner probes require a complete paradigm on the same entry', () async {
      for (final (past, present, imperative) in const [
        ('فَتَحَ', 'يَفْتَحُ', 'اِفْتَحْ'),
        ('دَخَلَ', 'يَدْخُلُ', 'اُدْخُلْ'),
        ('خَرَجَ', 'يَخْرُجُ', 'اُخْرُجْ'),
        ('نَصَرَ', 'يَنْصُرُ', 'اُنْصُرْ'),
        ('ضَرَبَ', 'يَضْرِبُ', 'اِضْرِبْ'),
        ('جَلَسَ', 'يَجْلِسُ', 'اِجْلِسْ'),
        ('سَارَ', 'يَسِيرُ', 'سِرْ'),
        ('قَامَ', 'يَقُومُ', 'قُمْ'),
        ('صَامَ', 'يَصُومُ', 'صُمْ'),
        ('وَصَلَ', 'يَصِلُ', 'صِلْ'),
        ('بَنَى', 'يَبْنِي', 'اِبْنِ'),
        ('تَعَلَّمَ', 'يَتَعَلَّمُ', 'تَعَلَّمْ'),
        ('عَلَّمَ', 'يُعَلِّمُ', 'عَلِّمْ'),
        ('قَاتَلَ', 'يُقَاتِلُ', 'قَاتِلْ'),
        ('نَزَلَ', 'يَنْزِلُ', 'اِنْزِلْ'),
        ('حَفِظَ', 'يَحْفَظُ', 'اِحْفَظْ'),
      ]) {
        final hits = (await table.lookup(pack, past, fold: false)).entries;
        expect(
          hits.any((e) {
            final f = table.formsFor(e);
            return f['past']?.contains(past) == true &&
                f['present']?.contains(present) == true &&
                f['imperative']?.contains(imperative) == true;
          }),
          isTrue,
          reason: past,
        );
      }
      for (final (lemma, plural) in const [
        ('جَبَل', 'جِبَالٌ'),
        ('بَحْر', 'بِحَارٌ'),
        ('شَجَرَة', 'أَشْجَارٌ'),
        ('طَالِب', 'طُلَّابٌ'),
        ('وَلَد', 'أَوْلَادٌ'),
        ('طِفْل', 'أَطْفَالٌ'),
        ('عَيْن', 'عُيُونٌ'),
        ('سُوق', 'أَسْوَاقٌ'),
        ('مَسْجِد', 'مَسَاجِدُ'),
        ('قَلْب', 'قُلُوبٌ'),
        ('عِلْم', 'عُلُومٌ'),
      ]) {
        final hits = (await table.lookup(pack, plural, fold: false)).entries;
        expect(
          hits.any(
            (e) =>
                e['pos'] == 'noun' &&
                e['lemma'] == lemma &&
                table.formsFor(e)['plural']?.contains(plural) == true,
          ),
          isTrue,
          reason: lemma,
        );
      }
    });

    test('numbered senses remain distinct and only the road noun gets Lane’s plural', () async {
      final senses = (await table.lookup(pack, 'طَرِيق', fold: false)).entries;
      expect(senses.map((x) => x['lemma']), unorderedEquals(['طَرِيق', 'طَرِيق_1', 'طَرِيق_2']));
      final road = senses.singleWhere((e) => e['lemma'] == 'طَرِيق_1');
      expect(table.formsFor(road)['plural'], ['طُرُقٌ']);
      expect(arabicPluralEvidence(road), contains('Lane'));
      expect(table.formsFor({...road, 'root': 'wrong'}), isEmpty);
      expect(
        table.formsFor({
          ...road,
          'source': <String, Object?>{'id': chainBankId},
        }),
        isEmpty,
      );
      for (final other in senses.where((e) => e != road)) {
        expect(table.formsFor(other), isEmpty);
      }
      final exact = (await table.lookup(pack, 'طُرُقٌ', fold: false)).entries.single;
      expect(exact['id'], road['id']);
      expect(exact['match'], 'editorial');
      expect(
        (await table.lookup(pack, 'طرق', fold: false)).entries.where((e) => e['id'] == road['id']),
        isEmpty,
      );
      final folded = await table.lookup(pack, 'طرق', limit: 100);
      expect(folded.entries.singleWhere((e) => e['id'] == road['id'])['match'], 'editorial-folded');
      for (var i = 0; i < folded.total; i++) {
        expect(
          (await table.lookup(pack, 'طرق', limit: 1, offset: i)).entries.single,
          folded.entries[i],
        );
      }
    });

    test('learner suggestions come only from the same direct source links', () async {
      for (final (lemma, root, expected) in const [
        ('قَرَأ', 'قرأ', {'قِرَاءَة'}),
        ('قَال', 'قول', {'قَوْل'}),
        ('لَعِب', 'لعب', {'لَعْب'}),
        ('شَرِب', 'شرب', {'شُرْب'}),
        ('خَرَج', 'خرج', {'خُرُوج'}),
        ('دَخَل', 'دخل', {'دُخُول'}),
        ('وَعَد', 'وعد', {'عِدَة'}),
        ('رَمَى', 'رمي', {'رَمْي', 'رِمَايَة'}),
        ('سَعَى', 'سعي', {'سَعْي'}),
        ('دَعَا', 'دعو', {'دُعَاء'}),
        ('رَأَى', 'رأي', {'رُؤْيَة'}),
        ('قَام', 'قوم', {'قِيَام'}),
        ('كَان', 'كون', {'كَوْن'}),
        ('عَاد', 'عود', {'عَوْد'}),
        ('بَاع', 'بيع', {'بَيْع'}),
        ('نَام', 'نوم', {'نَوْم'}),
        ('جَاء', 'جيأ', {'مَجِيء'}),
        ('عَلِم', 'علم', {'عِلْم'}),
        ('دَرَس', 'درس', {'دَرْس', 'دِرَاسَة'}),
        ('جَلَس', 'جلس', {'جُلُوس'}),
        ('ذَهَب', 'ذهب', {'ذَهَاب'}),
        ('شَدّ', 'شدد', {'شَدّ'}),
        ('مَدّ', 'مدد', {'مَدّ'}),
        ('وَقَى', 'وقي', {'وِقَايَة'}),
        ('صَار', 'صير', {'صَيْرُورَة'}),
        ('عَمِل', 'عمل', {'عَمَل'}),
        ('عَبَد', 'عبد', {'عِبَادَة'}),
        ('سَمِع', 'سمع', {'سَمْع', 'سَمَاع'}),
        ('سَأَل', 'سأل', {'سُؤَال'}),
        ('حَفِظ', 'حفظ', {'حِفْظ'}),
        ('رَكَع', 'ركع', {'رُكُوع'}),
        ('حَجّ', 'حجج', {'حَجّ'}),
        ('عَاش', 'عيش', {'عَيْش'}),
        ('مَات', 'موت', {'مَوْت'}),
        ('حَمَل', 'حمل', {'حَمْل'}),
        ('نَظَر', 'نظر', {'نَظَر'}),
        ('سَكَن', 'سكن', {'سُكْنَى', 'سُكُون'}),
        ('نَصَر', 'نصر', {'نَصْر'}),
        ('غَفَر', 'غفر', {'مَغْفِرَة', 'غُفْرَان'}),
        ('خَلَق', 'خلق', {'خَلْق'}),
        ('رَجَع', 'رجع', {'رُجُوع'}),
        ('نَزَل', 'نزل', {'نُزُول'}),
        ('بَنَى', 'بني', {'بِنَاء'}),
        ('لَبِس', 'لبس', {'لُبْس'}),
        ('سَار', 'سير', {'سَيْر'}),
        ('طَلَب', 'طلب', {'طَلَب'}),
        ('وَصَل', 'وصل', {'وُصُول'}),
      ]) {
        final hits = (await pack.lookup(
          'ar',
          lemma,
          fold: false,
        )).where((e) => e['pos'] == 'verb' && e['root'] == root);
        final observed = <String>{};
        for (final hit in hits) {
          final links = await arabicMasdarCandidates(pack, hit);
          final display = arabicMasdarDisplay(hit, links);
          expect(links.map((e) => e['targetLemma']), containsAll(display));
          observed.addAll(display);
        }
        expect(observed, expected, reason: lemma);
      }
    });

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
