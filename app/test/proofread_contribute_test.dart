import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crispfolio/data/scan_proof.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/contribute_page.dart';
import 'package:crispfolio/pages/proofread_page.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_translate/folio_translate.dart' show HtrRecognizerKind;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _ocrText() => importPlain(
  'In principio ſapientia.\n\nDoc- ta ﬁdes.',
  PackInfo(
    id: 'cusanus-ocr',
    title: 'De docta ignorantia',
    author: 'Nicolaus Cusanus',
    language: 'la',
    references: 'plain',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Paris 1514 scan',
    source: 'https://example.org/cusanus',
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Exercise the real release artefacts when building a Drey edition locally.
  final folder = Platform.environment['DREY_PACKS'];
  if (folder != null) {
    testWidgets('a page break survives switching between Drey release packs', (tester) async {
      // Decoding this asset uses a real isolate outside the widget test clock.
      final proof = await tester.runAsync(ScanProof.load);
      final shelf = await shelfWith([]);
      for (final id in [ScanProof.reading, ScanProof.diplomatic]) {
        final file = File('$folder/$id.folio.gz');
        await shelf.add(Uint8List.fromList(gzip.decode(file.readAsBytesSync())));
        expect(proof!.matches(await shelf.open(id)), isTrue);
      }
      final pack = await shelf.open(ScanProof.reading);
      await show(tester, shelf, const Size(1250, 1000));
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav
          .push(
            MaterialPageRoute<void>(builder: (_) => ProofreadPage(pack: pack, initialPassage: 65)),
          )
          .ignore();
      await tester.pumpAndSettle();
      expect(find.textContaining('13 · '), findsWidgets);
      await tester.tap(find.byTooltip('Next scan'));
      await tester.pumpAndSettle();
      for (final label in ['Show diplomatic lines', 'Show reading paragraph']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.textContaining('14 · '), findsWidgets);
      }
      expect(find.text('Show diplomatic lines'), findsOneWidget);
      expect(find.byTooltip('Previous scan'), findsOneWidget);
    });
  }

  test('Drey printed lines and reading paragraphs share the same leaves', () async {
    final proof = await ScanProof.load();
    expect(proof.spans.map((s) => s.page).toSet(), hasLength(262));
    for (var i = 0; i < 816; i++) {
      final spans = proof.at(true, i);
      expect(spans, isNotEmpty);
      for (final span in spans) {
        expect(proof.at(false, span.line).single, span);
        expect(proof.page(span.page)['url'], startsWith('https://'));
      }
    }
    expect(proof.at(true, 65).map((s) => s.page), ['13', '14']);
    expect(proof.at(false, 527).single.page, '13');
    expect(proof.at(false, 528).single.page, '14');
    expect(proof.at(false, 6791).single.page, '255');
    expect(proof.nextQuestion('253').page, '6');
  });

  testWidgets('ProofreadPage fixes OCR, shows word diff, saves, and updates status', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([_ocrText()], storage: storage);
    final pack = await shelf.open('cusanus-ocr');

    await show(tester, shelf, const Size(1100, 1400));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => ProofreadPage(pack: pack))).ignore();
    await tester.pumpAndSettle();

    expect(find.text('0 / 2 proofread · 0 validated · 0 problematic'), findsOneWidget);

    // Apply 1-click long-s fix on passage 0 and check word diff appears.
    await choose(tester, 'Corrections', 'Fix long s & ligatures');
    await tester.pumpAndSettle();
    expect(find.text('Changes against raw OCR'), findsOneWidget);
    await tester.tap(find.byTooltip('Corrections'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<MenuItemButton>(find.widgetWithText(MenuItemButton, 'Revert to raw OCR'))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.byTooltip('Corrections'));
    await tester.pumpAndSettle();

    // Save & mark proofread -> advances to passage 1 and persists edits.
    await tester.tap(find.text('Save & mark proofread'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2 proofread · 0 validated · 0 problematic'), findsOneWidget);

    final updated = await shelf.open('cusanus-ocr');
    expect(updated.passageText(0).trim(), 'In principio sapientia.');
    expect(proofreadStateOf(updated, 0).status, ProofreadStatus.proofread);
    expect(proofreadStateOf(updated, 0).rawOcr, 'In principio ſapientia.');
    await tester.tap(find.byTooltip('Previous passage'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Correction history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore previous text as draft'));
    await tester.pumpAndSettle();
    expect((await shelf.open('cusanus-ocr')).passageText(0).trim(), 'In principio sapientia.');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Save this draft before leaving?'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final restored = await shelf.open('cusanus-ocr');
    expect(restored.passageText(0).trim(), 'In principio ſapientia.');
    expect(proofreadHistoryOf(restored, 0), hasLength(2));
    expect(proofreadStateOf(restored, 0).status, ProofreadStatus.unproofread);
    expect(find.byType(ProofreadPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProofreadPage fits on a phone in every language', (tester) async {
    addTearDown(() => appLanguage = 'en');
    for (final (language, status, checked) in [
      ('en', 'State of this passage', 'Checked'),
      ('de', 'Stand dieser Stelle', 'Geprüft'),
      ('fr', 'État de ce passage', 'Vérifié'),
    ]) {
      final shelf = await shelfWith([_ocrText()]);
      appLanguage = language;
      await show(tester, shelf, const Size(390, 844));
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      final pack = await shelf.open('cusanus-ocr');
      nav.push(MaterialPageRoute<void>(builder: (_) => ProofreadPage(pack: pack))).ignore();
      await tester.pumpAndSettle();
      // Saving is in reach without scrolling.
      await choose(tester, status, checked);
      await tester.tap(find.byIcon(Icons.save_outlined));
      await tester.pumpAndSettle();
      expect(
        proofreadStateOf(await shelf.open('cusanus-ocr'), 0).status,
        ProofreadStatus.proofread,
        reason: language,
      );
      expect(tester.takeException(), isNull, reason: language);
      nav.pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a likely misreading is corrected as a word, not within another', (tester) async {
    final shelf = await shelfWith([
      importPlain('fides est fides.\n\ninficles et ficles.', info('ocr', 'la', 'plain')),
    ]);
    await show(tester, shelf, const Size(1100, 900));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    final pack = await shelf.open('ocr');
    nav
        .push(MaterialPageRoute<void>(builder: (_) => ProofreadPage(pack: pack, initialPassage: 1)))
        .ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.text('ficles → fides'));
    await tester.pumpAndSettle();
    expect(find.text('inficles et fides.'), findsOneWidget);
    expect(find.byIcon(Icons.spellcheck), findsNothing);
  });

  testWidgets('ContributePage validates rights and uploads bundle to configured server', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([_ocrText()], storage: storage);
    shelf
      ..hubEndpoint = 'https://crispstro.be/api/contributions'
      ..ocrEndpoint = 'https://crispstro.be/api/ocr';
    await shelf.saveSettings();
    final reloaded = await shelfWith(const [], storage: storage);
    expect(reloaded.hubEndpoint, 'https://crispstro.be/api/contributions');
    expect(reloaded.ocrEndpoint, 'https://crispstro.be/api/ocr');

    String? postedUrl;
    Map<String, Object?>? postedBody;
    final mockClient = MockClient((req) async {
      postedUrl = req.url.toString();
      postedBody = jsonDecode(req.body) as Map<String, Object?>;
      return http.Response('{"ok": true}', 201);
    });

    final pack = await shelf.open('cusanus-ocr');
    await show(tester, shelf, const Size(1000, 1200));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav
        .push(
          MaterialPageRoute<void>(
            builder: (_) => ContributePage(pack: pack, httpClient: mockClient),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();

    expect(
      find.textContaining('authors/nicolaus-cusanus/works/de-docta-ignorantia/'),
      findsOneWidget,
    );

    // Enter contributor credit, confirm rights, and upload to server.
    await tester.enterText(
      find.widgetWithText(TextField, 'Contributor credit'),
      'Christian Strobele',
    );
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload to server'));
    await tester.pumpAndSettle();

    expect(postedUrl, 'https://crispstro.be/api/contributions');
    expect(postedBody?['fileName'], 'de-docta-ignorantia-la-ocr-correction.crisp-contrib.zip');
    expect((postedBody?['manifest'] as Map<String, Object?>)['licence'], 'CC-BY-4.0');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProofreadPage offers the two-pass LLM OCR backend', (tester) async {
    final shelf = await shelfWith([_ocrText()]);
    await show(tester, shelf, const Size(1100, 900));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    final pack = await shelf.open('cusanus-ocr');
    nav.push(MaterialPageRoute<void>(builder: (_) => ProofreadPage(pack: pack))).ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('What reads the scan'));
    await tester.pumpAndSettle();
    expect(find.text('OCR: Qwen + DeepSeek'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProofreadPage bulk find & replace skips protected terms and persists HTR settings', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([_ocrText()], storage: storage);
    shelf
      ..htrSegmenterPath = '/models/blla.gguf'
      ..htrRecognizerPath = '/models/medusa.gguf'
      ..htrKind = HtrRecognizerKind.qwen35
      ..iiifProxyEndpoint = 'https://folio.crispstro.be/api/iiif-proxy'
      ..llmOcrModel = 'custom/ocr'
      ..llmReviewModel = 'custom/review';
    await shelf.saveSettings();
    final reloaded = await shelfWith(const [], storage: storage);
    expect(reloaded.htrSegmenterPath, '/models/blla.gguf');
    expect(reloaded.htrRecognizerPath, '/models/medusa.gguf');
    expect(reloaded.htrKind, HtrRecognizerKind.qwen35);
    expect(reloaded.iiifProxyEndpoint, 'https://folio.crispstro.be/api/iiif-proxy');
    expect(reloaded.llmOcrModel, 'custom/ocr');
    expect(reloaded.llmReviewModel, 'custom/review');

    final pack = await shelf.open('cusanus-ocr');
    await show(tester, shelf, const Size(1100, 900));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => ProofreadPage(pack: pack))).ignore();
    await tester.pumpAndSettle();

    await choose(tester, 'Corrections', 'Find & replace');
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Find'), 'ſ');
    await tester.enterText(find.widgetWithText(TextField, 'Replace with'), 's');
    await tester.pumpAndSettle();
    expect(
      find.text('1 passages to update · 0 proofread skipped · 0 protected skipped'),
      findsOneWidget,
    );

    await tester.tap(find.text('Apply (1)'));
    await tester.pumpAndSettle();
    final updated = await shelf.open('cusanus-ocr');
    expect(updated.passageText(0).trim(), 'In principio sapientia.');
    expect(proofreadStateOf(updated, 0).rawOcr, 'In principio ſapientia.');
    expect(tester.takeException(), isNull);
  });
}
