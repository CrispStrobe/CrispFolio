import 'dart:async';
import 'dart:io';

import 'package:crispfolio/data/arabic_study.dart';
import 'package:crispfolio/data/compact_dictionaries.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/parts/arabic_dictionary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

class _Shelf extends Shelf {
  _Shelf(this._study) : super(MemoryStorage());
  final ArabicStudy _study;
  @override
  ArabicStudy get arabicStudy => _study;
}

class _Study extends ArabicStudy {
  _Study() : super(CompactDictionaries(MemoryStorage())) {
    loaded = true;
  }
  final slow = Completer<ArabicPage>();
  @override
  bool has(CompactLexicalAsset asset) => asset.id == chainBankId;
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
    return (
      term: word,
      total: root ? 5 : 1,
      readings: [
        for (var i = 0; i < (root && offset == 0 ? 4 : 1); i++)
          (
            entry: <String, Object?>{
              'id': 'cb-1',
              'lemma': 'قَالَ',
              'root': 'قول',
              'pos': 'verb',
              'pattern': '',
              'source': {'id': chainBankId},
              'match': exact ? 'exact' : 'generated-folded',
              'reference': '1',
              'definitions': [
                <String, Object?>{'language': 'en', 'text': 'say ${offset + i}'},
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
  test('a reader selection keeps vowels and drops surrounding punctuation only', () {
    expect(arabicStudyTerm('«كِتاب؟»'), 'كِتاب');
    expect(arabicStudyTerm('كتاب،'), 'كتاب');
    expect(arabicStudyTerm('قرأ كتابا'), 'قرأ كتابا');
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

  final folder = Platform.environment['FOLIO_ARABIC_REVIEW'];
  if (folder != null) {
    test('real offline ChainBank principal forms, maṣdars, roots and notices', () async {
      final storage = MemoryStorage(), a = arabicStudyAssets.first;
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
      final page = await study.lookup(a, 'يستغفر');
      expect(
        page.readings.any((r) => r.forms['imperative']?.isNotEmpty == true && r.masdars.isNotEmpty),
        isTrue,
      );
      expect((await study.lookup(a, 'غفر', root: true)).total, 19);
      expect((await study.lookup(a, 'غفر', root: true, offset: 16)).readings, hasLength(3));
      expect(await study.store.notices(a), contains('New York University Abu Dhabi'));
      await study.change(a, install: false);
      expect(study.available, isFalse);
      expect(storage.files, isEmpty);
    });
  }
}
