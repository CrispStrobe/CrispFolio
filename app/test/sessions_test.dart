import 'dart:async';

import 'package:crispfolio/data/reading_view.dart';
import 'package:crispfolio/data/routes.dart';
import 'package:crispfolio/data/secrets.dart';
import 'package:crispfolio/data/sessions.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

CatalogueEntry _fakeEntry(String id, String title, {double mb = 1.5}) => CatalogueEntry(
  mb,
  () => PackInfo(
    id: id,
    title: title,
    language: 'grc',
    licence: Licence.parse('CC-BY-4.0'),
    attribution: 'Test',
    source: 'https://example.invalid/$id',
    references: 'bible',
  ),
  (_, _) async => throw UnimplementedError(),
);

void main() {
  test('parseFolioRoute recognizes /sessions', () {
    expect(parseFolioRoute('/sessions'), isA<SessionsRoute>());
    expect(parseFolioRoute('#/sessions'), isA<SessionsRoute>());
  });

  test('SessionStore manages sessions, assets, favorites, and persists across reload', () async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([greek(), latin()], storage: storage);

    final s1 = await shelf.sessions.createSession(
      name: 'John Study',
      primaryId: 'gnt',
      comparedIds: ['vulgate'],
      ref: 'JHN.1.1',
      view: ReadingView.columns,
    );
    final s2 = await shelf.sessions.createSession(
      name: 'Favorite Study',
      primaryId: 'vulgate',
      favorite: true,
    );

    // Favorites are sorted ahead of non-favorites.
    expect(shelf.sessions.sessions.map((s) => s.id), [s2.id, s1.id]);

    // Add & remove assets on a session.
    await shelf.sessions.addAssetToSession(s1.id, 'lex', parallel: false);
    expect(shelf.sessions.sessionById(s1.id)!.assetIds, ['gnt', 'vulgate', 'lex']);
    expect(shelf.sessions.missingAssets(shelf.sessions.sessionById(s1.id)!), ['lex']);

    // Promote a secondary asset to primary without losing the previous primary.
    await shelf.sessions.setPrimaryAsset(s1.id, 'vulgate');
    expect(shelf.sessions.sessionById(s1.id)!.primaryId, 'vulgate');
    expect(shelf.sessions.sessionById(s1.id)!.comparedIds, ['gnt']);
    await shelf.sessions.setPrimaryAsset(s1.id, 'gnt');
    expect(shelf.sessions.sessionById(s1.id)!.primaryId, 'gnt');
    expect(shelf.sessions.sessionById(s1.id)!.comparedIds, ['vulgate']);

    // Removing primary promotes the next asset rather than leaving an empty primary.
    await shelf.sessions.removeAssetFromSession(s1.id, 'gnt');
    expect(shelf.sessions.sessionById(s1.id)!.primaryId, 'vulgate');
    expect(shelf.sessions.sessionById(s1.id)!.extraAssetIds, ['lex']);

    // A companion dictionary cannot take the place of the last reading text.
    await shelf.sessions.setPrimaryAsset(s1.id, 'lex');
    await shelf.sessions.removeAssetFromSession(s1.id, 'vulgate');
    expect(shelf.sessions.sessionById(s1.id)!.primaryId, 'vulgate');
    expect(shelf.sessions.sessionById(s1.id)!.extraAssetIds, ['lex']);

    // Rename & favorite assets.
    await shelf.sessions.renameSession(s1.id, 'Vulgate & Lexicon');
    await shelf.sessions.toggleFavoriteAsset('gnt');
    await shelf.sessions.toggleFavoriteAsset('lex');
    expect(shelf.sessions.favoriteAssets, {'gnt', 'lex'});

    // Export / import JSON round-trip.
    final exported = shelf.sessions.exportJson();

    // Reload shelf from the same storage: everything persists cleanly.
    final reloaded = await shelfWith([], storage: storage);
    expect(reloaded.sessions.sessions.length, 2);
    expect(reloaded.sessions.sessions.first.name, 'Favorite Study');
    expect(reloaded.sessions.sessions.first.favorite, isTrue);
    expect(reloaded.sessions.sessionById(s1.id)!.name, 'Vulgate & Lexicon');
    expect(reloaded.sessions.favoriteAssets, {'gnt', 'lex'});

    // Import into a brand-new storage merges sessions & favorites without duplicates.
    final fresh = await shelfWith([]);
    final imported = await fresh.sessions.importJson(exported);
    expect(imported.sessions, 2);
    expect(imported.favorites, 2);
    final again = await fresh.sessions.importJson(exported);
    expect(again.sessions, 0);
    expect(again.favorites, 0);

    // Removing the last remaining asset removes the session.
    await reloaded.sessions.removeAssetFromSession(s2.id, 'vulgate');
    expect(reloaded.sessions.sessionById(s2.id), isNull);
  });

  test(
    'SessionStore download queue supports pause, restart, remove, failure recovery, and restore',
    () async {
      final installed = <String>{};
      Map<String, Object?>? saved;
      final gates = <String, Completer<void>>{};
      var failNext = false;
      var attempts = 0;

      final store = SessionStore(
        persist: (json) async => saved = json,
        hasAsset: installed.contains,
        installEntry: (entry, {cancel}) async {
          final id = entry.info().id;
          attempts++;
          final gate = gates[id] = Completer<void>();
          await gate.future;
          cancel?.throwIfCancelled();
          if (failNext) {
            failNext = false;
            throw StateError('network error');
          }
          installed.add(id);
          return const {};
        },
        cancelActive: (id) {
          final gate = gates[id];
          if (gate != null && !gate.isCompleted) gate.complete();
        },
        maxConcurrent: 1,
      );
      addTearDown(store.dispose);

      final e1 = _fakeEntry('text-a', 'Text A');
      final e2 = _fakeEntry('text-b', 'Text B');

      await store.enqueue(e1);
      await store.enqueue(e2);
      expect(store.downloadQueue.map((t) => (t.id, t.status)), [
        ('text-a', DownloadStatus.downloading),
        ('text-b', DownloadStatus.queued),
      ]);

      // Pause active download -> text-a becomes paused and text-b starts.
      await store.pauseDownload('text-a');
      await Future<void>.delayed(Duration.zero);
      expect(store.downloadQueue.firstWhere((t) => t.id == 'text-a').status, DownloadStatus.paused);
      expect(
        store.downloadQueue.firstWhere((t) => t.id == 'text-b').status,
        DownloadStatus.downloading,
      );

      // Fail text-b, then restart it and let it succeed.
      failNext = true;
      gates['text-b']!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(store.downloadQueue.firstWhere((t) => t.id == 'text-b').status, DownloadStatus.failed);

      await store.restartDownload('text-b');
      // Wait until the async entry lookup has created a fresh attempt.
      await Future<void>.delayed(Duration.zero);
      expect(attempts, 3);
      expect(
        store.downloadQueue.firstWhere((t) => t.id == 'text-b').status,
        DownloadStatus.downloading,
      );
      gates['text-b']!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(
        store.downloadQueue.firstWhere((t) => t.id == 'text-b').status,
        DownloadStatus.completed,
      );
      expect(installed.contains('text-b'), isTrue);

      // Restart paused text-a, verify persistence restores in-flight as paused.
      await store.restartDownload('text-a');
      await Future<void>.delayed(Duration.zero);
      expect(
        store.downloadQueue.firstWhere((t) => t.id == 'text-a').status,
        DownloadStatus.downloading,
      );
      final restored = SessionStore(
        persist: (_) async {},
        hasAsset: installed.contains,
        installEntry: (_, {cancel}) async => const {},
        cancelActive: (_) {},
      )..restore(saved);
      addTearDown(restored.dispose);
      expect(
        restored.downloadQueue.firstWhere((t) => t.id == 'text-a').status,
        DownloadStatus.paused,
      );
      expect(
        restored.downloadQueue.firstWhere((t) => t.id == 'text-b').status,
        DownloadStatus.completed,
      );

      // Remove active download text-a and clear completed text-b.
      await store.removeDownload('text-a');
      expect(store.downloadQueue.any((t) => t.id == 'text-a'), isFalse);
      await store.clearCompletedDownloads();
      expect(store.downloadQueue, isEmpty);
      expect(attempts, greaterThanOrEqualTo(4));
    },
  );

  testWidgets('opening a session with a missing asset asks to download and queues it', (
    tester,
  ) async {
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final offered = catalogue.first;
    final missingId = offered.info().id;
    final shelf = await shelfWith([greek()]);
    final session = await shelf.sessions.createSession(
      name: 'Greek & Offered',
      primaryId: 'gnt',
      comparedIds: [missingId],
      ref: 'JHN.1.1',
    );

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/sessions'));
    await tester.pumpAndSettle();

    expect(find.text('Greek & Offered'), findsOneWidget);
    expect(find.text('1 asset is not installed on this device'), findsOneWidget);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Prompt asks whether to download the missing asset.
    expect(find.text('Missing assets in session'), findsOneWidget);
    expect(find.text('Open installed only'), findsOneWidget);
    expect(find.text('Download missing asset'), findsOneWidget);

    await tester.tap(find.text('Download missing asset'));
    await tester.pumpAndSettle();

    // Missing asset was queued and downloaded via the shelf downloader.
    expect(shelf.has(missingId), isTrue);
    expect(
      shelf.sessions.downloadQueue.any(
        (t) => t.id == missingId && t.status == DownloadStatus.completed,
      ),
      isTrue,
    );
    expect(shelf.sessions.activeSessionId, session.id);
    expect(tester.takeException(), isNull);
  });

  test('bulk downloads honor pauses and restored hadith downloads find their edition', () async {
    final installed = {'installed'};
    final attempts = <String>[];
    SessionStore makeStore() => SessionStore(
      persist: (_) async {},
      hasAsset: installed.contains,
      installEntry: (entry, {cancel}) async {
        final id = entry.info().id;
        attempts.add(id);
        installed.add(id);
        return const {};
      },
      cancelActive: (_) {},
    );
    final store = makeStore();
    addTearDown(store.dispose);
    final edition = hadithEditions.first;
    await store.enqueue(edition, sessionId: 'original', startNow: false);
    final restored = makeStore()..restore(store.toJson());
    addTearDown(restored.dispose);
    final other = _fakeEntry('edition', 'Other');
    final batch = [edition, _fakeEntry('installed', 'Local'), other, other];
    expect(await restored.enqueueMissing(batch, sessionId: 'new'), 1);
    expect(await restored.enqueueMissing(batch, sessionId: 'new'), 0);
    await Future<void>.delayed(Duration.zero);
    expect(attempts, ['edition']);
    final paused = restored.downloadQueue.singleWhere((t) => t.id == edition.info().id);
    expect(paused.status, DownloadStatus.paused);
    expect(paused.sessionId, 'original');
    await restored.restartDownload(paused.id);
    await Future<void>.delayed(Duration.zero);
    expect(attempts, ['edition', paused.id]);
  });

  test('a download that is paused and started again at once goes on', () async {
    final installed = <String>{};
    final gates = <Completer<void>>[];
    final store = SessionStore(
      persist: (_) async {},
      hasAsset: installed.contains,
      installEntry: (entry, {cancel}) async {
        final gate = Completer<void>();
        gates.add(gate);
        await gate.future;
        cancel?.throwIfCancelled();
        installed.add(entry.info().id);
        return const {};
      },
      // A cancelled download takes a while to end.
      cancelActive: (_) {},
      maxConcurrent: 1,
    );
    addTearDown(store.dispose);
    await store.enqueue(_fakeEntry('text-a', 'Text A'));
    await Future<void>.delayed(Duration.zero);
    await store.pauseDownload('text-a');
    await store.restartDownload('text-a');
    await store.restartDownload('text-a');
    gates.first.complete();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(store.downloadQueue.single.status, DownloadStatus.downloading);
    expect(gates, hasLength(2));
    gates.last.complete();
    await Future<void>.delayed(Duration.zero);
    expect(store.downloadQueue.single.status, DownloadStatus.completed);
  });

  testWidgets('SessionsPage download queue supports pause, restart, remove, and favorites', (
    tester,
  ) async {
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final gate = Completer<void>();
    final offered = catalogue.first;
    final targetId = offered.info().id;
    final shelf = Shelf(
      MemoryStorage(),
      secrets: MemorySecretStore(),
      openModels: (_) => FakeModels(),
      downloader: (ticket, onBytes, {cancel}) async {
        if (!gate.isCompleted) await gate.future;
        cancel?.throwIfCancelled();
        return (
          bytes: importForms(entryOf(ticket).info(), const [
            '1\tverba\tverbum\tNOUN\t_',
          ]).pack.build(),
          warnings: const <String, int>{},
        );
      },
    );
    await shelf.load();
    await shelf.add(greek().pack.build());
    await shelf.sessions.createSession(
      name: 'Parallel Session',
      primaryId: 'gnt',
      comparedIds: [targetId],
    );
    await shelf.sessions.enqueue(offered);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/sessions'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Switch to Download queue tab.
    await tester.tap(find.textContaining('Download queue'));
    await tester.pump();
    // Complete the tab transition while the indeterminate progress bar is active.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.textContaining(targetId), findsOneWidget);

    // Pause the active download.
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(
      shelf.sessions.downloadQueue.firstWhere((t) => t.id == targetId).status,
      DownloadStatus.paused,
    );

    // Star it as a favorite right from the download queue.
    await tester.tap(find.byTooltip('Mark as favorite').hitTestable());
    await tester.pump();
    expect(shelf.sessions.isFavoriteAsset(targetId), isTrue);

    // Restart the paused download and allow it to complete.
    gate.complete();
    await tester.pump();
    await tester.tap(find.byTooltip('Restart'));
    await tester.pumpAndSettle();
    expect(
      shelf.sessions.downloadQueue.firstWhere((t) => t.id == targetId).status,
      DownloadStatus.completed,
    );
    expect(shelf.has(targetId), isTrue);

    // Remove the entry from the download queue.
    await tester.tap(find.byTooltip('Remove from queue'));
    await tester.pumpAndSettle();
    expect(shelf.sessions.downloadQueue, isEmpty);

    // Switch to Favorites tab and confirm starred asset appears there.
    await tester.tap(find.textContaining('Favorites'));
    await tester.pumpAndSettle();
    expect(find.textContaining(targetId), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reader menu saves the current reading state as a session', (tester) async {
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final shelf = await shelfWith([greek()]);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/gnt/JHN.1.1'));
    await tester.pumpAndSettle();

    await chooseInMenu(tester, 'Save session');
    expect(find.text('Session name'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Saved from Reader');
    await tester.tap(find.text('Mark as favorite'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(shelf.sessions.sessions.length, 1);
    final saved = shelf.sessions.sessions.single;
    expect(saved.name, 'Saved from Reader');
    expect(saved.primaryId, 'gnt');
    expect(saved.ref, 'JHN.1.1');
    expect(saved.favorite, isTrue);

    // Move to another passage and update the active session in place.
    await tester.pumpWidget(
      FolioApp(
        key: const ValueKey('update-active'),
        shelf: shelf,
        initialRoute: '/read/gnt/JHN.2.1',
      ),
    );
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'Update active session');
    expect(shelf.sessions.sessions.length, 1);
    expect(shelf.sessions.sessionById(saved.id)!.ref, 'JHN.2.1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('plain-text PassageText fast path resolves tapped words accurately', (tester) async {
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final shelf = await shelfWith([greek()]);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/gnt/JHN.1.1'));
    await tester.pumpAndSettle();

    // Hit the glyphs of the second word, not the midpoint of a wide row.
    await tapWord(tester, 'ἀρχῇ');
    expect(find.text('noun, dative singular feminine (N-DSF)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SessionsPage filters sessions when 3 or more exist', (tester) async {
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final shelf = await shelfWith([greek(), latin()]);
    await shelf.sessions.createSession(name: 'Alpha John', primaryId: 'gnt', ref: 'JHN.1.1');
    await shelf.sessions.createSession(name: 'Beta Latin', primaryId: 'vulgate');
    await shelf.sessions.createSession(
      name: 'Gamma Parallel',
      primaryId: 'gnt',
      comparedIds: ['vulgate'],
    );

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/sessions'));
    await tester.pumpAndSettle();

    expect(find.text('Filter sessions'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Beta');
    await tester.pumpAndSettle();
    expect(find.text('Beta Latin'), findsOneWidget);
    expect(find.text('Alpha John'), findsNothing);

    await tester.enterText(find.byType(TextField), 'nonexistent-xyz');
    await tester.pumpAndSettle();
    expect(find.text('No matching sessions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'session card Download missing queues downloads and offers Open session on completion',
    (tester) async {
      tester.view
        ..physicalSize = desktop
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final offered = catalogue.first;
      final missingId = offered.info().id;
      final shelf = await shelfWith([greek()]);
      await shelf.sessions.createSession(
        name: 'Direct Queue Session',
        primaryId: 'gnt',
        comparedIds: [missingId],
        ref: 'JHN.1.1',
      );

      await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/sessions'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Download missing'));
      await tester.pumpAndSettle();
      expect(shelf.has(missingId), isTrue);

      await tester.tap(find.textContaining('Download queue'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Direct Queue Session'), findsOneWidget);
      expect(find.byTooltip('Open session'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Favorites tab batch downloads missing favorites and StatusBar links to queue', (
    tester,
  ) async {
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final offered = catalogue.first;
    final missingId = offered.info().id;
    final shelf = await shelfWith([greek()]);
    await shelf.sessions.toggleFavoriteAsset(missingId);
    await shelf.sessions.enqueue(offered, startNow: false);

    // StatusBar on HomePage shows paused queue indicator and opens Download queue tab.
    await tester.pumpWidget(FolioApp(shelf: shelf));
    await tester.pumpAndSettle();
    expect(find.text('Download queue · Paused'), findsOneWidget);
    await tester.tap(find.text('Download queue · Paused'));
    await tester.pumpAndSettle();
    expect(find.textContaining(missingId), findsOneWidget);

    // Remove the paused task, then batch-download missing favorite from Favorites tab.
    await tester.tap(find.byTooltip('Remove from queue'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Favorites'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download missing'));
    await tester.pumpAndSettle();
    expect(shelf.has(missingId), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('session card Copy link copies canonical deep link', (tester) async {
    tester.view
      ..physicalSize = desktop
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final shelf = await shelfWith([greek(), latin()]);
    await shelf.sessions.createSession(
      name: 'Shareable Session',
      primaryId: 'gnt',
      comparedIds: ['vulgate'],
      ref: 'JHN.1.1',
    );

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/sessions'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Copy link'));
    await tester.pumpAndSettle();
    expect(copied, '/read/gnt,vulgate/JHN.1.1');
    expect(tester.takeException(), isNull);
  });

  test('PAR-01: multilingual philosophy workspace preserves independent paneRefs across unequal editions', () {
    final pilot = StudySession.multilingualPhilosophyPilot();
    expect(pilot.assetIds, ['guide-jrb', 'guide-he', 'guide-la', 'guide-en']);
    expect(pilot.refFor('guide-jrb'), '1.68');
    expect(pilot.refFor('guide-la'), '1.67');

    // Advancing the Latin pane leaves the Arabic, Hebrew, and English panes untouched.
    final scrolled = pilot.withPaneRef('guide-la', '1.69');
    expect(scrolled.refFor('guide-la'), '1.69');
    expect(scrolled.refFor('guide-jrb'), '1.68');
    expect(scrolled.refFor('guide-he'), '1.68');
    expect(scrolled.refFor('guide-en'), '1.68');

    // Advancing the primary pane keeps both primary `ref` and `paneRefs` synchronized.
    final advancedPrimary = scrolled.withPaneRef('guide-jrb', '1.70');
    expect(advancedPrimary.ref, '1.70');
    expect(advancedPrimary.refFor('guide-jrb'), '1.70');
    expect(advancedPrimary.refFor('guide-la'), '1.69');

    // JSON round-trip preserves all per-edition positions cleanly.
    final roundTripped = StudySession.fromJson(advancedPrimary.toJson());
    expect(roundTripped.paneRefs, advancedPrimary.paneRefs);
    expect(roundTripped.refFor('guide-la'), '1.69');
    expect(roundTripped.refFor('guide-jrb'), '1.70');
  });
}
