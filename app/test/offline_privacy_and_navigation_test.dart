import 'package:crispfolio/data/arabic_study.dart';
import 'package:crispfolio/data/daf.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/pages/contribute_page.dart';
import 'package:crispfolio/pages/daf_page.dart';
import 'package:crispfolio/parts/folio_scan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets(
    'PARITY-08: offline-only mode blocks compact dictionaries, remote translation services, scans, talmud.dev, and hub uploads with zero HTTP requests',
    (tester) async {
      var httpRequests = 0;
      final spyClient = MockClient((req) async {
        httpRequests++;
        return http.Response('unexpected network call to ${req.url}', 500);
      });

      final b = PackBuilder(
        PackInfo(
          id: 'offline-ms',
          title: 'Offline MS',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      b.passage('1');
      b.token('verbum');
      b.annotations.add(
        Annotation('page', 0, 1, {'n': '1r', 'image': 'https://example.invalid/folio-1r.jpg'}),
      );

      final shelf = await shelfWith([ImportResult(b)]);
      addTearDown(shelf.dispose);
      await shelf.setOfflineOnly(true);
      await shelf.setService(
        TranslationService(
          ServiceKind.chat,
          address: 'https://api.example.invalid/v1',
          key: 'test-key',
          model: 'test-model',
        ),
      );

      // 1. Remote translation service excluded from machinesFor and rejected by translateInto.
      expect(shelf.machinesFor(shelf.packs.first, 'en'), isEmpty);
      await expectLater(
        shelf.translateInto('offline-ms', shelf.service!, 'en', [0]),
        throwsA(isA<UserError>()),
      );

      // 2. Semantic direction downloads return null and model downloads fail closed.
      expect(
        await shelf.finishedDirections(Uri.parse('https://example.invalid/dir.meaning')),
        isNull,
      );
      await expectLater(shelf.getModel(allModels.first), throwsA(isA<UserError>()));

      // 3. CompactDictionaries.install blocks uncached download without touching HTTP client.
      await expectLater(
        shelf.arabicStudy.store.install(arabicStudyAssets.first, client: spyClient),
        throwsA(isA<UserError>()),
      );

      // 4. FolioScanView falls back to schematic background instead of NetworkImage when offlineOnly.
      final pack = await shelf.open('offline-ms');
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: FolioScanView(
                pack: pack,
                pages: folioPagesOf(pack),
                currentPassage: 0,
                onSelectPassage: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);

      // 5. DafPage blocks talmud.dev fetches when offlineOnly without touching spyClient.
      const daf = Daf('berakhot', '2a');
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: DafPage(daf: daf, local: const ['line 1'], client: spyClient),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Offline-only mode is enabled'), findsOneWidget);

      // 6. ContributePage blocks hub uploads without touching spyClient.
      shelf.hubEndpoint = 'https://hub.example.invalid/upload';
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: ContributePage(pack: pack, httpClient: spyClient),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byType(CheckboxListTile),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Upload to server'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Upload to server'));
      await tester.pumpAndSettle();
      expect(find.text('Offline-only mode is enabled'), findsOneWidget);

      expect(httpRequests, 0, reason: 'Zero outbound HTTP requests allowed in offline-only mode');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PARITY-06: reader navigates chapter transitions under narrow-phone zoom and opens portable attributed links cleanly',
    (tester) async {
      final b = PackBuilder(
        PackInfo(
          id: 'nav-bible',
          title: 'Navigation Fixture',
          author: 'Fixture',
          language: 'en',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture Society',
          source: 'https://fixture.example/nav',
          references: 'bible',
        ),
      );
      b.passage('GEN.1.1');
      b.token('In', after: ' ');
      b.token('the', after: ' ');
      b.token('beginning.');
      b.passage('GEN.1.2');
      b.token('The', after: ' ');
      b.token('earth', after: ' ');
      b.token('was', after: ' ');
      b.token('formless.');
      b.passage('GEN.2.1');
      b.token('Thus', after: ' ');
      b.token('the', after: ' ');
      b.token('heavens', after: ' ');
      b.token('were', after: ' ');
      b.token('finished.');

      final shelf = await shelfWith([ImportResult(b)]);
      addTearDown(shelf.dispose);
      shelf.textSize = 26; // zoomed reading text size

      final pack = await shelf.open('nav-bible');
      final citation = EditionCitation.passages(pack, 2, 2);
      final parsed = EditionCitation.parsePortableLink(citation.portableLink())!;
      expect(parsed.edition, 'nav-bible');
      expect(parsed.ref, 'GEN.2.1');

      tester.view
        ..physicalSize = const Size(360, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        FolioApp(shelf: shelf, initialRoute: '/read/${parsed.edition}/${parsed.ref}'),
      );
      await tester.pumpAndSettle();

      // Chapter 2 target from portable link is rendered cleanly under zoomed phone layout.
      expect(find.textContaining('Thus the heavens', findRichText: true), findsOneWidget);
      // Accessible semantics label for passage details is present and tappable under zoom.
      final detailsTarget = find.bySemanticsLabel('Details of Genesis 2:1');
      expect(detailsTarget, findsWidgets);
      await tester.tap(detailsTarget.first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
