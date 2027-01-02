import 'dart:async';
import 'dart:convert';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/reading_plan_dialog.dart';
import 'package:crispfolio/pages/thematic_dossier_page.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Pack _planPack({String id = 'plan-fixture', String secondWord = 'word'}) => Pack.open(
  (PackBuilder(
          PackInfo(
            id: id,
            title: 'Reading fixture',
            language: 'en',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Fixture',
            source: 'fixture',
            references: 'bible',
          ),
        )
        ..passage('GEN.1.1')
        ..token('word')
        ..passage('GEN.2.3')
        ..token(secondWord))
      .build(),
);

class _ControlledStorage extends MemoryStorage {
  bool failNextWrite = false;
  Completer<void>? holdNextWrite;

  @override
  Future<void> write(String name, Uint8List bytes) async {
    if (name.startsWith('reading-plan-')) {
      if (holdNextWrite case final gate?) {
        holdNextWrite = null;
        await gate.future;
      }
      if (failNextWrite) {
        failNextWrite = false;
        throw StateError('Simulated interrupted disk write');
      }
    }
    await super.write(name, bytes);
  }
}

void main() {
  tearDown(() => appLanguage = 'en');

  testWidgets(
    'a topic offers a missing edition, allows cancellation and checks the exact passage',
    (tester) async {
      final shelf = await shelfWith([]);
      addTearDown(shelf.dispose);
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: ThematicDossierPage()),
        ),
      );
      await tester.tap(find.text('Creation'));
      await tester.pumpAndSettle();
      final reference = find.text('Hebrew Bible · GEN.1.1');
      expect(reference, findsOneWidget);
      expect(find.text('New Testament · JHN.1.3'), findsOneWidget);
      expect(find.text('Quran · 21.30'), findsOneWidget);
      await tester.tap(reference);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Download Biblia Hebraica'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(shelf.has('wlc'), isFalse);
      await tester.tap(reference);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Download Biblia Hebraica'));
      await tester.pumpAndSettle();
      expect(shelf.has('wlc'), isTrue);
      // The test downloader supplies a different passage. Do not silently open it.
      expect(find.text('Reference not present in the installed edition'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reading plan persists explicit completion and returns an edition-local place', (
    tester,
  ) async {
    final pack = _planPack();
    final storage = MemoryStorage();
    final shelf = await shelfWith([], storage: storage);
    addTearDown(shelf.dispose);
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => selected = await showReadingPlan(context, shelf, pack),
              child: const Text('Open plan'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start reading plan'));
    await tester.pumpAndSettle();
    expect(find.text('0 of 2 reading days completed'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 reading days completed'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 reading days completed'), findsOneWidget);
    await tester.tap(find.text('Continue reading'));
    await tester.pumpAndSettle();
    expect(selected, 'GEN.2.3');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'PARITY-02: reading plan round trips between narrow phone at large type and desktop, rejecting replacement editions',
    (tester) async {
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

      final packV1 = _planPack();
      final packV2 = _planPack(secondWord: 'updated');

      // 1. Narrow phone with large type (1.8x): start plan, mark day 1, copy JSON export.
      tester.view
        ..physicalSize = const Size(360, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final phoneShelf = await shelfWith([], storage: MemoryStorage());
      addTearDown(phoneShelf.dispose);

      Widget host(Shelf shelf, Pack pack, {required String session, double scale = 1.0}) =>
          MaterialApp(
            key: ValueKey(session),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showReadingPlan(context, shelf, pack),
                  child: const Text('Open plan'),
                ),
              ),
            ),
          );

      await tester.pumpWidget(host(phoneShelf, packV1, session: 'phone-en', scale: 1.8));
      await tester.tap(find.text('Open plan'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start reading plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start reading plan'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Copy progress'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy progress'));
      await tester.pumpAndSettle();
      expect(copied, isNotNull);
      expect(tester.takeException(), isNull);

      // Verify German large-type rendering has zero overflow on narrow phone.
      appLanguage = 'de';
      await tester.pumpWidget(host(phoneShelf, packV1, session: 'phone-de', scale: 1.8));
      await tester.tap(find.text('Open plan'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      appLanguage = 'en';

      // 2. Desktop shelf imports the phone export cleanly after explicit confirmation.
      tester.view.physicalSize = const Size(1280, 800);
      final desktopShelf = await shelfWith([], storage: MemoryStorage());
      addTearDown(desktopShelf.dispose);

      await tester.pumpWidget(host(desktopShelf, packV1, session: 'desktop-v1'));
      await tester.tap(find.text('Open plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import progress'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), copied!);
      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();
      // First cancel confirmation: plan stays absent.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Start reading plan'), findsOneWidget);

      // Now confirm replace: imported progress persists on desktop.
      await tester.tap(find.text('Import progress'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), copied!);
      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 2 reading days completed'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // 3. Replacement edition (same id, changed SHA-256) shows stale warning and rejects v1 import.
      await tester.pumpWidget(host(desktopShelf, packV2, session: 'desktop-v2'));
      await tester.tap(find.text('Open plan'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Starting a new plan replaces previous progress; changed editions cannot reuse it.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Import progress'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), copied!);
      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();
      expect(
        find.text('Invalid progress or a different edition. Your plan is unchanged.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PARITY-02: interrupted saves preserve prior plan, retry cleanly, and PopScope guards in-flight writes',
    (tester) async {
      final pack = _planPack();
      final storage = _ControlledStorage();
      final shelf = await shelfWith([], storage: storage);
      addTearDown(shelf.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showReadingPlan(context, shelf, pack),
                child: const Text('Open plan'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start reading plan'));
      await tester.pumpAndSettle();
      expect(find.text('0 of 2 reading days completed'), findsOneWidget);

      // 1. Interrupted write leaves previous completion intact and shows error, then retry succeeds.
      storage.failNextWrite = true;
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Simulated interrupted disk write'), findsOneWidget);
      expect(find.text('0 of 2 reading days completed'), findsOneWidget);

      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(find.text('1 of 2 reading days completed'), findsOneWidget);

      // 2. While a save is in flight, PopScope prevents accidental back/dismiss cancellation.
      await tester.ensureVisible(find.byType(Checkbox).last);
      await tester.pumpAndSettle();
      final gate = Completer<void>();
      storage.holdNextWrite = gate;
      await tester.tap(find.byType(Checkbox).last);
      await tester.pump();
      final popScope = tester.widget<PopScope>(find.byType(PopScope));
      expect(popScope.canPop, isFalse);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('2 of 2 reading days completed'), findsOneWidget);

      // 3. Tapping "New plan" then "Close" without starting preserves persisted progress on reopen.
      await tester.tap(find.text('New plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open plan'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 2 reading days completed'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // 4. Truncated/corrupt saved JSON surfaces an error cleanly without crashing.
      storage.files['reading-plan-plan-fixture.json'] = Uint8List.fromList(utf8.encode('{bad'));
      await tester.tap(find.text('Open plan'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not save or load reading progress:'), findsOneWidget);
      expect(find.text('Start reading plan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
