import 'dart:convert';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/word_alignment.dart';
import 'package:crispfolio/pages/reader/controller.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _edition(
  String id,
  String language,
  Map<String, List<String>> passages, {
  String? revision,
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      references: 'plain',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
      revision: revision,
    ),
  );
  for (final MapEntry(:key, :value) in passages.entries) {
    b.passage(key);
    for (var i = 0; i < value.length; i++) {
      b.token(value[i], after: i + 1 < value.length ? ' ' : '');
    }
  }
  return ImportResult(b);
}

AlignmentExchangeDocument _doc({required AlignmentLinkOrigin origin}) => AlignmentExchangeDocument(
  provenance: AlignmentExchangeProvenance(
    sourceEditionId: 'monad-de',
    targetEditionId: 'monad-en',
    sourceLanguage: 'de',
    targetLanguage: 'en',
    sourceRevision: 'rev-de-1',
    targetRevision: 'rev-en-1',
    modelId: origin == AlignmentLinkOrigin.automatic ? 'intfloat/multilingual-e5-small' : '',
  ),
  units: [
    AlignmentUnit(
      id: 'p1',
      granularity: AlignmentGranularity.paragraph,
      sourceSpans: const [AlignmentSpan(ref: 'Abs.1')],
      targetSpans: const [AlignmentSpan(ref: 'Sec.1')],
      origin: origin,
      confidence: 0.94,
    ),
    AlignmentUnit(
      id: 's1',
      granularity: AlignmentGranularity.sentence,
      sourceSpans: const [AlignmentSpan(ref: 'Abs.1', startToken: 0, endToken: 4)],
      targetSpans: const [AlignmentSpan(ref: 'Sec.1', startToken: 0, endToken: 4)],
      origin: origin,
      confidence: 0.92,
    ),
    AlignmentUnit(
      id: 'w1',
      granularity: AlignmentGranularity.word,
      sourceSpans: const [AlignmentSpan(ref: 'Abs.1', startToken: 1, endToken: 2)],
      targetSpans: const [AlignmentSpan(ref: 'Sec.1', startToken: 1, endToken: 2)],
      origin: origin,
      confidence: 0.91,
    ),
  ],
);

void main() {
  test(
    'Shelf persists stand-off alignments across restarts and ReaderController auto-hydrates',
    () async {
      final storage = MemoryStorage();
      final shelf1 = await shelfWith([
        _edition('monad-de', 'de', {
          'Abs.1': ['Die', 'Monade', 'ist', 'einfach.'],
        }, revision: 'rev-de-1'),
        _edition('monad-en', 'en', {
          'Sec.1': ['The', 'Monad', 'is', 'simple.'],
        }, revision: 'rev-en-1'),
      ], storage: storage);

      final autoDoc = _doc(origin: AlignmentLinkOrigin.automatic);
      await shelf1.importStandoffAlignment(autoDoc);
      expect(await shelf1.listStandoffAlignments(), hasLength(1));

      // Fresh Shelf on same Storage simulates full desktop/mobile/web restart.
      final shelf2 = await shelfWith([], storage: storage);
      final de = await shelf2.open('monad-de');
      final en = await shelf2.open('monad-en');
      addTearDown(() => StandoffAlignment.unregister(de, en));

      // Before hydration, distinct native ref schemes cannot stand beside each other.
      expect(standTogether(de, en), isFalse);

      final controller = ReaderController(shelf: shelf2, pack: de);
      addTearDown(controller.dispose);
      final outcome = await controller.setBeside('monad-en', roomy: true);
      expect(outcome, isA<BesideShown>());
      expect(standTogether(de, en), isTrue);

      // Provenance stays strictly honest: automatic stand-off is never labeled editorial/supplied.
      final activeAuto = ActiveAlignment.of(de, en);
      expect(activeAuto.source, AlignmentSource.standoffAutomatic);
      expect(activeAuto.credit, 'intfloat/multilingual-e5-small');
      expect(activeAuto.saved, 'standoffAutomatic');

      // Importing an editorial alignment immediately updates live packs.
      final edDoc = _doc(origin: AlignmentLinkOrigin.editorial);
      expect(await shelf2.importStandoffAlignment(edDoc), isTrue);
      final activeEd = ActiveAlignment.of(de, en);
      expect(activeEd.source, AlignmentSource.standoffEditorial);

      // Removing cleans both storage and live Expando registry.
      expect(await shelf2.removeStandoffAlignment('monad-de', 'monad-en'), isTrue);
      expect(StandoffAlignment.of(de, en), isNull);
      expect(await shelf2.listStandoffAlignments(), isEmpty);
    },
  );

  testWidgets('ParallelPanesPage reports honest automatic vs editorial stand-off sync notices', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _edition('monad-de', 'de', {
        'Abs.1': ['Die', 'Monade', 'ist', 'einfach.'],
      }, revision: 'rev-de-1'),
      _edition('monad-en', 'en', {
        'Sec.1': ['The', 'Monad', 'is', 'simple.'],
      }, revision: 'rev-en-1'),
    ]);
    final de = await shelf.open('monad-de');
    final en = await shelf.open('monad-en');
    addTearDown(() => StandoffAlignment.unregister(de, en));

    await shelf.importStandoffAlignment(_doc(origin: AlignmentLinkOrigin.automatic));

    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: ParallelPanesPage(source: de, target: en, sourcePassage: 0, targetPassage: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('parallel-sync-switch')));
    await tester.pumpAndSettle();
    expect(
      find.text('Synchronized by automatic stand-off alignment. Not independently verified.'),
      findsOneWidget,
    );
    expect(find.text('Synchronized by editorial position.'), findsNothing);
  });

  test('Shelf respects offlineOnly and verifies SHA-256 on published stand-off download', () async {
    final doc = _doc(origin: AlignmentLinkOrigin.automatic);
    final gzBytes = encodeStandoffAlignmentGzip(doc);
    final digest = sha256.convert(gzBytes).toString();
    final indexJson = jsonEncode({
      'schemaVersion': 1,
      'updated': '2027-01-01',
      'alignments': [
        {
          'id': 'monad-de-en',
          'author': 'Leibniz',
          'work': 'Monadology',
          'sourceId': 'monad-de',
          'targetId': 'monad-en',
          'sourceLanguage': 'de',
          'targetLanguage': 'en',
          'path': 'alignments/monad-de-en.align.json.gz',
          'bytes': gzBytes.length,
          'sha256': digest,
          'encoder': 'intfloat/multilingual-e5-small',
          'paragraphUnitsAligned': 1,
          'sentenceUnitsAligned': 1,
          'wordLinksTotal': 1,
          'wordLinksSure': 1,
        },
      ],
    });

    var networkCalls = 0;
    Future<void> Function()? beforeResponse;
    standoffRemoteClientOverride = MockClient((request) async {
      networkCalls++;
      if (request.url.path.endsWith('/alignments/index.json')) {
        return http.Response.bytes(utf8.encode(indexJson), 200);
      }
      if (request.url.path.endsWith('/alignments/monad-de-en.align.json.gz')) {
        await beforeResponse?.call();
        return http.Response.bytes(gzBytes, 200);
      }
      return http.Response('Not Found', 404);
    });
    addTearDown(() => standoffRemoteClientOverride = null);

    final shelf = await shelfWith([
      _edition('monad-de', 'de', {
        'Abs.1': ['Die', 'Monade', 'ist', 'einfach.'],
      }, revision: 'rev-de-1'),
      _edition('monad-en', 'en', {
        'Sec.1': ['The', 'Monad', 'is', 'simple.'],
      }, revision: 'rev-en-1'),
    ]);
    final de = await shelf.open('monad-de');
    final en = await shelf.open('monad-en');
    addTearDown(() => StandoffAlignment.unregister(de, en));

    // Offline mode must never hit the network.
    await shelf.setOfflineOnly(true);
    expect(await shelf.findPublishedStandoffAlignment('monad-de', 'monad-en'), isNull);
    await expectLater(
      () => shelf.downloadPublishedStandoffAlignment('monad-de', 'monad-en'),
      throwsStateError,
    );
    expect(networkCalls, 0);

    // Choosing an independently numbered edition fetches its published alignment.
    await shelf.setOfflineOnly(false);
    final controller = ReaderController(shelf: shelf, pack: de);
    addTearDown(controller.dispose);
    expect(await controller.setBeside('monad-en', roomy: true), isA<BesideShown>());
    expect(networkCalls, 2);
    expect(standTogether(de, en), isTrue);
    expect(ActiveAlignment.of(de, en).source, AlignmentSource.standoffAutomatic);
    expect(await shelf.listStandoffAlignments(), hasLength(1));

    // Reopening a shareable comparison link uses the stored pair.
    final reopened = ReaderController(shelf: shelf, pack: de, ref: 'Abs.1');
    addTearDown(reopened.dispose);
    final comparison = await reopened.compareWith(['monad-en'], roomy: true);
    expect(comparison.opened.single.info.id, 'monad-en');
    expect(networkCalls, 2);

    // Opening a different revision must leave the stored pair intact.
    final newer = Pack.open(
      _edition('monad-de', 'de', {
        'Abs.1': ['Neue', 'Fassung.'],
      }, revision: 'rev-de-2').pack.build(),
    );
    await shelf.prepareStandoff(newer, en);
    expect(networkCalls, 2);
    expect(StandoffAlignment.of(newer, en), isNull);

    // A published file for the old revision cannot be saved for the new one.
    await shelf.removeStandoffAlignment('monad-de', 'monad-en');
    await shelf.prepareStandoff(newer, en);
    expect(networkCalls, 3);
    expect(await shelf.listStandoffAlignments(), isEmpty);

    // A local edit made while the automatic download is pending wins.
    final edited = _doc(origin: AlignmentLinkOrigin.editorial);
    beforeResponse = () async {
      await shelf.importStandoffAlignment(edited);
    };
    await shelf.prepareStandoff(de, en);
    expect(networkCalls, 4);
    final stored = await shelf.standoffAlignmentStore.readAlignment('monad-de', 'monad-en');
    expect(stored!.units.first.origin, AlignmentLinkOrigin.editorial);
  });
}
