import 'dart:async';
import 'dart:io';

import 'package:crispfolio/data/arabic_study.dart';
import 'package:crispfolio/data/compact_dictionaries.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/parts/arabic_dictionary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart' show info, tapVisible;

class _Shelf extends Shelf {
  _Shelf(this._study) : super(MemoryStorage());
  final ArabicStudy _study;
  @override
  ArabicStudy get arabicStudy => _study;
}

class _Study extends ArabicStudy {
  _Study({this.multiple = false}) : super(CompactDictionaries(MemoryStorage())) {
    loaded = true;
  }
  final bool multiple;
  final slow = Completer<ArabicPage>();
  @override
  bool has(CompactLexicalAsset asset) => multiple || asset.id == chainBankId;
  @override
  bool get available => true;
  @override
  Future<ArabicPage> lookup(
    CompactLexicalAsset a,
    String word, {
    bool root = false,
    bool exact = false,
    int offset = 0,
    List<String> lemmas = const [],
  }) async {
    if (word == 'كتب') return slow.future;
    final count = root
        ? 5
        : multiple
        ? 4
        : 1;
    return (
      term: !root && !exact && lemmas.isNotEmpty ? lemmas.first : word,
      total: count,
      readings: [
        for (var i = 0; i < (count - offset).clamp(0, 4); i++)
          (
            entry: <String, Object?>{
              'id': 'cb-1',
              'lemma': 'قَالَ',
              'root': 'قول',
              'pos': 'verb',
              'pattern': '',
              'source': {'id': a.id},
              'match': exact ? 'exact' : 'generated-folded',
              'reference': '1',
              'definitions': [
                <String, Object?>{
                  'language': 'en',
                  'text': a.id == chainBankId ? 'say ${offset + i}' : 'sense ${offset + i}',
                },
              ],
            },
            forms: {
              'past': ['قَالَ'],
              'present': ['يَقُولُ'],
              'imperative': ['قُلْ'],
            },
            masdars: [
              <String, Object?>{
                'targetLemma': 'قَوْل',
                'kind': 'derives:n_verb_i',
                'target': 'cb-2',
                'reference': '2',
              },
            ],
          ),
      ],
    );
  }
}

void main() {
  testWidgets('bundled principal forms work without installed dictionaries', (tester) async {
    final shelf = _Shelf(ArabicStudy(CompactDictionaries(MemoryStorage()))..loaded = true);
    addTearDown(shelf.dispose);
    Widget show(String word) => ShelfScope(
      shelf: shelf,
      child: MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: ArabicDictionary(word))),
      ),
    );
    await tester.pumpWidget(show('يأكل'));
    await tester.pumpAndSettle();
    expect(find.text('Root · أكل'), findsOneWidget);
    expect(find.text('أَكَلَ'), findsOneWidget);
    expect(find.text('يَأْكُلُ'), findsOneWidget);
    expect(find.text('كُلْ'), findsOneWidget);
    await tapVisible(tester, find.text('Source evidence'));
    expect(find.textContaining('backoff=0'), findsOneWidget);
    await tester.pumpWidget(show('يأكِل'));
    await tester.pumpAndSettle();
    expect(find.text('أَكَلَ'), findsNothing);
  });

  test('a reader selection keeps vowels and drops surrounding punctuation only', () {
    expect(arabicStudyTerm('«كِتاب؟»'), 'كِتاب');
    expect(arabicStudyTerm('كتاب،'), 'كتاب');
    expect(arabicStudyTerm('قرأ كتابا'), 'قرأ كتابا');
  });
  testWidgets('CAMeL fallback is labelled separately and respects exact spelling', (tester) async {
    final shelf = _Shelf(_Study());
    addTearDown(shelf.dispose);
    Widget show(List<String> lemmas) => ShelfScope(
      shelf: shelf,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ArabicDictionary('تلقينات', camelLemma: 'تلقين', lemmas: lemmas),
          ),
        ),
      ),
    );
    await tester.pumpWidget(show(const []));
    await tester.pumpAndSettle();
    expect(find.text('Possible lemma (CAMeL Morph) · تلقين'), findsOneWidget);
    await tester.pumpWidget(show(const ['تلقين']));
    await tester.pumpAndSettle();
    expect(find.text('Edition lemma · تلقين'), findsOneWidget);
    await tester.pumpWidget(show(const []));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exact spelling'));
    await tester.pumpAndSettle();
    expect(find.textContaining('· تلقين'), findsNothing);
  });
  testWidgets('a slow previous request cannot replace the selected word or root page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final study = _Study(), shelf = _Shelf(study);
    addTearDown(shelf.dispose);
    Widget show(String word) => ShelfScope(
      shelf: shelf,
      child: MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: ArabicDictionary(word))),
      ),
    );
    await tester.pumpWidget(show('كتب'));
    await tester.pumpWidget(show('يقول'));
    study.slow.complete((term: 'كتب', total: 0, readings: <ArabicReading>[]));
    await tester.pumpAndSettle();
    expect(find.text('قُلْ'), findsOneWidget);
    expect(find.text('قَوْل'), findsOneWidget);
    expect(find.text('Matched a generated form'), findsOneWidget);
    await tester.tap(find.text('Exact spelling'));
    await tester.pumpAndSettle();
    expect(find.text('Matched a generated form'), findsNothing);
    await tester.tap(find.text('Root · قول'));
    await tester.pumpAndSettle();
    expect(find.text('1–4 / 5'), findsOneWidget);
    final next = find.byTooltip('Next');
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text('say 4'), findsOneWidget);
    expect(find.text('5–5 / 5'), findsOneWidget);
    await tester.ensureVisible(find.text('يقول'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('يقول'));
    await tester.pumpAndSettle();
    expect(find.text('say 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one selected reading per source with a cited occurrence beside the forms', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final shelf = _Shelf(_Study(multiple: true));
    addTearDown(shelf.dispose);
    final pack = importPlain('يقول زيد.\n\nيقول عمر.', info('witness', 'ar', 'plain'));
    await shelf.add(pack.pack.build());
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: ArabicDictionary('يقول'))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('قُلْ'), findsOneWidget);
    expect(find.text('say 0'), findsOneWidget);
    expect(find.text('say 1'), findsNothing);
    final example = find.text('يقول زيد.');
    expect(example, findsOneWidget);
    expect(tester.getBottomLeft(example).dy, lessThan(844));
    expect(tester.getTopLeft(example).dy, lessThan(tester.getTopLeft(find.text('sense 0')).dy));
    await tapVisible(tester, find.byType(DropdownButton<int>).first);
    await tapVisible(tester, find.text('2 / 4 · قَالَ · say 1').last);
    expect(find.text('say 1'), findsOneWidget);
    expect(find.text('say 0'), findsNothing);
    expect(example, findsOneWidget);
    expect(find.text('يقول عمر.'), findsNothing);
    await tapVisible(tester, find.text('More examples'));
    expect(find.text('يقول عمر.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  final folder = Platform.environment['FOLIO_ARABIC_REVIEW'];
  if (folder != null) {
    Future<ArabicStudy> reopen(CompactLexicalAsset a, MemoryStorage storage) async {
      final client = MockClient((request) async {
        final path = request.url.path.split('/${a.folder}/').last;
        return http.Response.bytes(await File('$folder/${a.folder}/$path').readAsBytes(), 200);
      });
      await CompactDictionaries(storage).install(a, client: client);
      client.close();
      final study = ArabicStudy(CompactDictionaries(storage));
      addTearDown(study.dispose);
      await study.load();
      expect(study.has(a), isTrue);
      return study;
    }

    final wordNet = arabicStudyAssets.last;
    if (File('$folder/${wordNet.folder}/dictionary.clx').existsSync()) {
      test('real WordNet suggestions filter by part of speech before paging', () async {
        final storage = MemoryStorage();
        final study = await reopen(wordNet, storage);
        final entries = <String>{};
        for (var offset = 0; offset < 19; offset += ArabicStudy.pageSize) {
          final page = await study.lookup(wordNet, 'النقل', offset: offset);
          expect(page.term, 'نقل');
          expect(page.total, 19);
          for (final r in page.readings) {
            expect(r.entry['articleSuggestion'], isTrue);
            expect(r.entry['pos'], isIn(['noun', 'adj']));
            expect(r.forms, isEmpty);
            expect(entries.add(r.entry['id'] as String), isTrue);
          }
        }
        expect(entries, hasLength(19));
        expect((await study.lookup(wordNet, 'الكتب')).total, 0);
        expect(await study.store.notices(wordNet), contains('Princeton'));
        await study.change(wordNet, install: false);
        expect(storage.files, isEmpty);
      }, timeout: const Timeout(Duration(minutes: 2)));
    }

    test('real offline ChainBank principal forms, maṣdars, roots and notices', () async {
      final storage = MemoryStorage(), a = arabicStudyAssets.first;
      final study = await reopen(a, storage);
      final page = await study.lookup(a, 'يستغفر');
      expect(
        page.readings.any((r) => r.forms['imperative']?.isNotEmpty == true && r.masdars.isNotEmpty),
        isTrue,
      );
      expect((await study.lookup(a, 'غفر', root: true)).total, 19);
      expect((await study.lookup(a, 'غفر', root: true, offset: 16)).readings, hasLength(3));
      for (final (word, base) in [
        ('القلم', 'قلم'),
        ('والقلم', 'قلم'),
        ('المكتبة', 'مكتبة'),
        ('المدارس', 'مدارس'),
        ('وَبِالْكُتُبِ', 'كتب'),
      ]) {
        final suggested = await study.lookup(a, word);
        expect(suggested.term, base, reason: word);
        expect(suggested.readings, isNotEmpty, reason: word);
        for (final reading in suggested.readings) {
          expect(reading.entry['articleSuggestion'], isTrue);
          expect(reading.entry['pos'], isIn(['noun', 'adj']));
        }
      }
      final first = await study.lookup(a, 'الخلق');
      final last = await study.lookup(a, 'الخلق', offset: 4);
      expect(first.total, 6);
      expect(first.readings, hasLength(4));
      expect(last.readings, hasLength(2));
      expect({
        for (final r in [...first.readings, ...last.readings]) r.entry['id'],
      }, hasLength(6));
      final books = await study.lookup(a, 'الكتب');
      expect(books.readings.any((r) => r.entry['lemma'] == 'كِتَاب'), isTrue);
      expect((await study.lookup(a, 'الكتب', exact: true)).total, 0);
      expect((await study.lookup(a, 'الكتب', root: true)).total, 0);
      final fromEdition = await study.lookup(a, 'الكتب', lemmas: ['كتاب']);
      expect(fromEdition.term, 'كتاب');
      expect(fromEdition.readings.first.entry.containsKey('articleSuggestion'), isFalse);
      expect(await study.store.notices(a), contains('New York University Abu Dhabi'));
      await study.change(a, install: false);
      expect(study.available, isFalse);
      expect(storage.files, isEmpty);
    });
  }
}
