import 'dart:io';

import 'package:crispfolio/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets(
    'DID-04: reader switches between diplomatic Leiden view and normalised edition view without losing source',
    (tester) async {
      final fixture = File('../packages/folio_import/test/fixtures/p_oxy_1_119_epidoc.xml');
      final xml = fixture.readAsStringSync();
      final meta = PackInfo(
        id: 'p-oxy-119',
        title: 'P.Oxy. I 119',
        language: 'grc',
        licence: Licence.parse('CC-BY-3.0'),
        attribution: 'Papyri.info (CC BY 3.0)',
        source: 'https://papyri.info/ddbdp/p.oxy;1;119',
      );
      final imported = importEpidoc([(ref: '119', source: xml, heading: '')], meta);
      final shelf = await shelfWith([imported]);
      tester.view
        ..physicalSize = const Size(1280, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/p-oxy-119/119'));
      await tester.pumpAndSettle();

      // Default showEdition == true displays normalised edition readings.
      expect(shelf.showEdition, isTrue);
      expect(find.textContaining('ἐποίησας', findRichText: true), findsWidgets);
      expect(find.textContaining('πέμψῃς', findRichText: true), findsWidgets);
      expect(find.textContaining('[...]', findRichText: true), findsNothing);

      // Switch to diplomatic view via Options -> Edition text.
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edition text'));
      await tester.pumpAndSettle();

      expect(shelf.showEdition, isFalse);
      // Diplomatic view renders original spelling + Leiden signs (gaps, supplied, unclear, <ex>, line breaks).
      expect(find.textContaining('ἐποίησες', findRichText: true), findsWidgets);
      expect(find.textContaining('ἀπενή[νο]χ-\n3 ές', findRichText: true), findsWidgets);
      expect(find.textContaining('[...]', findRichText: true), findsWidgets);
      expect(find.textContaining('πέμψ\u0323ις', findRichText: true), findsWidgets);
      expect(find.textContaining('[πέμψαι]', findRichText: true), findsWidgets);
      expect(find.textContaining('ἔρρω(σο)', findRichText: true), findsWidgets);

      // Switch back to normalised view: both layers remain intact in the underlying pack.
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edition text'));
      await tester.pumpAndSettle();

      expect(shelf.showEdition, isTrue);
      expect(find.textContaining('ἐποίησας', findRichText: true), findsWidgets);
      final pack = await shelf.open('p-oxy-119');
      expect(pack.passageText(0), contains('ἐποίησες'));
      expect(pack.layer(editionLayer)!.value(6), 'ἐποίησας');
      expect(tester.takeException(), isNull);
    },
  );
}
