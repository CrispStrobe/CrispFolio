import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/batch_ocr_page.dart';
import 'package:crispfolio/pages/export_page.dart';
import 'package:crispfolio/pages/import_page.dart';
import 'package:crispfolio/pages/proofread_page.dart';
import 'package:crispfolio/pages/settings_page.dart';
import 'package:crispfolio/pages/translate_page.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart' show HtrPageResult, HtrLine;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart' show FakeModels, choose, greek, info, shelfWith, show;

class _Files extends FileSelectorPlatform {
  List<XFile> picked = const [];
  String? target;

  @override
  Future<List<XFile>> openFiles({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async => picked;

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async => picked.firstOrNull;

  @override
  Future<FileSaveLocation?> getSaveLocation({
    List<XTypeGroup>? acceptedTypeGroups,
    SaveDialogOptions options = const SaveDialogOptions(),
  }) async => target == null ? null : FileSaveLocation('$target/${options.suggestedName}');
}

XFile _file(String name, String content) =>
    XFile.fromData(Uint8List.fromList(utf8.encode(content)), name: name, path: name);

void main() {
  late _Files files;
  setUp(() => FileSelectorPlatform.instance = files = _Files());

  Future<void> open(WidgetTester tester, Widget page) async {
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('ordinary Import keeps local scans, edits and history after reopening', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([], storage: storage);
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4//8/AAX+Av4N70a4AAAAAElFTkSuQmCC',
    );
    files.picked = [
      for (final name in ['sheet1.PNG', 'sheet2.png'])
        XFile.fromData(bytes, name: name, path: name),
    ];
    await show(tester, shelf, const Size(1150, 1500));
    await open(tester, const ImportPage());
    await tap(tester, 'Choose files');
    await tap(tester, 'Import and transcribe locally');
    expect(find.text('1 · sheet1.PNG'), findsOneWidget);
    final id = shelf.packs.single.id;
    await tester.enterText(find.widgetWithText(TextField, 'Transcription (1.1)'), 'Eine Seite.');
    await tester.tap(find.byTooltip('Next passage'));
    await tester.pumpAndSettle();
    expect(find.text('2 · sheet2.png'), findsOneWidget);
    final reopened = await shelfWith([], storage: storage);
    final pack = await reopened.open(id);
    expect(pack.passageCount, 2);
    expect(pack.passageText(0).trim(), 'Eine Seite.');
    expect(proofreadHistoryOf(pack, 0), hasLength(1));
    final index = await reopened.scans.index(pack);
    expect(await reopened.scans.read(index!, '2'), bytes);
    await reopened.remove(id);
    expect(storage.files.keys.where((k) => k.startsWith('$id.')), isEmpty);
  });

  for (final projected in [false, true]) {
    testWidgets(
      'local OCR preserves the original when reviewing a second ${projected ? "page" : "line"} reading',
      (tester) async {
        final storage = MemoryStorage();
        var calls = 0;
        final models = FakeModels()
          ..onLocalOcr = (bytes, lines) async {
            final model = ++calls;
            return HtrPageResult(
              width: 100,
              height: 100,
              regions: const [],
              recognizer: 'model$model',
              lines: [
                HtrLine(
                  id: 'one',
                  type: projected && model == 2 ? 'page' : 'text',
                  regionId: 'a',
                  column: 1,
                  baseline: const [],
                  boundary: const [],
                  bbox: const [1, 1, 80, 40],
                  score: 1,
                  text: model == 1
                      ? 'ſein'
                      : projected
                      ? 'sein.'
                      : 'sein',
                  confidence: 0.91,
                ),
              ],
            );
          };
        final shelf = await shelfWith([], storage: storage, models: models);
        shelf.htrRecognizerPath = 'first.gguf';
        shelf.htrComparePath = 'second.gguf';
        final bytes = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4//8/AAX+Av4N70a4AAAAAElFTkSuQmCC',
        );
        await show(tester, shelf, const Size(1150, 1500));
        await open(
          tester,
          BatchOcrPage(
            language: 'de',
            initialFiles: [XFile.fromData(bytes, name: 'sheet.png', path: 'sheet.png')],
          ),
        );
        await tap(tester, 'Compare two recognizers');
        await tap(tester, 'Run local OCR');
        expect(calls, 2);
        expect(shelf.packs.length, 2);
        expect(find.byTooltip('Export saved transcription'), findsOneWidget);
        expect(storage.files.keys.where((k) => k.startsWith('ocr-resume')), isEmpty);
        if (projected) expect(find.text('Use as draft'), findsNothing);
        await tap(tester, projected ? 'Use punctuation as draft' : 'Use as draft');
        expect(
          tester
              .widget<TextField>(find.widgetWithText(TextField, 'Transcription (1.1)'))
              .controller!
              .text,
          projected ? 'ſein.' : 'sein',
        );
        final pack = await shelf.open(shelf.packs.firstWhere((p) => !p.id.endsWith('-reading')).id);
        expect(pack.passageText(0).trim(), 'ſein');
      },
    );
  }
  testWidgets('batch OCR maps by filename and rejects a different selection', (tester) async {
    final shelf = await shelfWith([]);
    files.picked = [_file('a.png', 'one'), _file('b.png', 'two')];
    await show(tester, shelf, const Size(1100, 1300));
    await open(tester, const BatchOcrPage());
    await tap(tester, 'Choose scans');
    files.picked = [_file('map.json', '[{"image":"a.png","printed_page":13}]')];
    await tap(tester, 'Load page map (JSON)');
    expect(find.textContaining('exactly the images'), findsOneWidget);
    files.picked = [
      _file(
        'map.json',
        jsonEncode({
          'pages': [
            {'image': 'b.png', 'printed_page': 13, 'leaf': 'n26', 'witness': 'Harvard'},
            {'image': 'a.png', 'printed_page': 14, 'leaf': 'PA14', 'witness': 'Bern'},
          ],
        }),
      ),
    ];
    await tap(tester, 'Load page map (JSON)');
    expect(find.text('13 · Harvard · n26 · b.png'), findsOneWidget);
    expect(find.text('14 · Bern · PA14 · a.png'), findsOneWidget);
    expect(find.text('First printed page'), findsNothing);
    await tap(tester, 'Remove page map');
    expect(find.text('1. b.png'), findsOneWidget);
  });

  testWidgets('batch OCR requires consent and resumes from the first unfinished scan', (
    tester,
  ) async {
    final shelf = await shelfWith([]);
    await shelf.setService(
      TranslationService(
        ServiceKind.chat,
        address: 'https://example.org/v1',
        key: 'secret',
        model: 'translation',
      ),
    );
    final hold = Completer<void>();
    final sent = <String>[];
    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, Object?>;
      sent.add(body['model']! as String);
      final page = sent.length <= 2 ? '1' : '2';
      if (sent.length == 3) await hold.future;
      final response = {
        'schema_version': 1,
        'page': {
          'printed_page': page,
          'blocks': [
            {
              'type': 'paragraph',
              'lines': ['Transcription $page.'],
            },
          ],
        },
        'review': {'confidence': 'high', 'changes': <Object?>[], 'notes': <Object?>[]},
      };
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {'content': jsonEncode(response)},
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    files.picked = [
      for (final name in ['first.jpg', 'second.jpg'])
        XFile.fromData(Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]), name: name, path: name),
    ];
    await show(tester, shelf, const Size(1100, 1300));
    await open(tester, BatchOcrPage(language: 'la', httpClient: client));
    await tap(tester, 'Choose scans');
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'My book');
    await tap(tester, 'Run OCR');
    expect(sent, isEmpty);
    expect(find.textContaining('https://example.org'), findsOneWidget);
    expect(find.textContaining('secret'), findsNothing);
    await tap(tester, 'Cancel');
    expect(sent, isEmpty);
    await tap(tester, 'Run OCR');
    await tap(tester, 'Send scans');
    expect(sent, [defaultLlmOcrModel, defaultLlmReviewModel, defaultLlmOcrModel]);
    await tap(tester, 'Stop');
    hold.complete();
    await tester.pumpAndSettle();
    expect(sent, hasLength(3));
    expect(find.text('1 of 2 scans transcribed'), findsOneWidget);
    expect(find.text('TEI'), findsOneWidget);
    await tap(tester, 'Continue with remaining scans');
    expect(sent, hasLength(3));
    await tap(tester, 'Send scans');
    expect(sent.skip(3), [defaultLlmOcrModel, defaultLlmReviewModel]);
    expect(find.text('2 of 2 scans transcribed'), findsOneWidget);
    expect(find.text('ALTO'), findsOneWidget);
    expect(find.text('JSON'), findsOneWidget);
    expect(find.textContaining('Transcription 2.'), findsOneWidget);
    await tap(tester, 'Save scans and proofread');
    expect(find.text('1 · first.jpg'), findsOneWidget);
    await tap(tester, 'Show reading paragraph');
    expect(find.text('Show diplomatic lines'), findsOneWidget);
    final id = shelf.packs.firstWhere((p) => p.id.endsWith('-reading')).id;
    final reading = await shelf.open(id);
    await shelf.remove(id.replaceFirst('-reading', ''));
    final index = await shelf.scans.index(reading);
    expect(await shelf.scans.read(index!, '1'), isNotNull);
    await shelf.remove(id);
    expect(await shelf.scans.index(reading), isNull);
    expect(tester.takeException(), isNull);
  });

  for (final change in ['edit', 'next passage', 'none']) {
    testWidgets('delayed OCR result after $change', (tester) async {
      final shelf = await shelfWith([
        importPlain('Prima.\n\nSecunda.', info('draft', 'la', 'plain')),
      ]);
      shelf.ocrEndpoint = 'https://example.org/ocr';
      final pack = await shelf.open('draft');
      final reply = Completer<http.Response>();
      var sent = false;
      final client = MockClient((request) {
        sent = true;
        return reply.future;
      });
      addTearDown(client.close);
      await show(tester, shelf, const Size(1400, 1200));
      await open(tester, ProofreadPage(pack: pack, httpClient: client));
      files.picked = [
        XFile.fromData(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4//8/AAX+Av4N70a4AAAAAElFTkSuQmCC',
          ),
          name: 'scan.png',
          path: 'scan.png',
        ),
      ];
      await tap(tester, 'Attach page scan');
      await tester.tap(find.text('Run OCR'));
      await tester.pumpAndSettle();
      expect(sent, isFalse);
      await choose(tester, 'What reads the scan', 'OCR: Server');
      await tester.tap(find.text('Run OCR'));
      await tester.pump();
      expect(sent, isTrue);
      if (change == 'edit') {
        await tester.enterText(find.widgetWithText(TextField, 'Prima.'), 'My correction');
      } else if (change == 'next passage') {
        await tester.tap(find.byTooltip('Next passage'));
      }
      await tester.pump();
      reply.complete(http.Response('{"text":"Recognized"}', 200));
      await tester.pumpAndSettle();
      expect(
        find.text(switch (change) {
          'edit' => 'My correction',
          'next passage' => 'Secunda.',
          _ => 'Recognized',
        }),
        findsWidgets,
      );
      if (change != 'none') {
        expect(find.text('Recognized'), findsNothing);
      } else {
        await tester.tap(find.text('Save & mark proofread'));
        await tester.pumpAndSettle();
        final saved = await shelf.open('draft');
        final data = saved.annotationsOf(0).singleWhere((a) => a.type == 'ocr-run').data;
        expect(data['backend'], 'server');
        expect(data['text'], 'Recognized');
        expect(proofreadStateOf(saved, 0).rawOcr, 'Prima.');
        expect(data.toString(), isNot(contains('example.org')));
      }
    });
  }

  testWidgets('a collation asks for the leading witness', (tester) async {
    final shelf = await shelfWith([]);
    await show(tester, shelf, const Size(420, 1600));
    await open(tester, const ImportPage());
    files.picked = [
      _file(
        'zeugen.csv',
        'ref,M,P\n1,In principio erat verbum et hoc non est,In primo erat verbum et hoc non est',
      ),
    ];
    await tap(tester, 'Choose files');
    expect(find.text('Leading witness'), findsOneWidget);
    await tap(tester, 'The edition, or the first one');
    await tester.tap(find.text('P').last);
    await tester.pumpAndSettle();
    await tap(tester, 'Add to my texts');
    final pack = await shelf.open('own-zeugen');
    expect(pack.passageText(0).trim(), 'In primo erat verbum et hoc non est');
    expect(TextStates.of(pack).states.keys, ['M', 'P']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('several files become texts, and those that fail are named', (tester) async {
    final shelf = await shelfWith([]);
    await show(tester, shelf, const Size(420, 1400));
    await open(tester, const ImportPage());
    files.picked = [
      _file('pax.md', '# I\n\nIn principio erat verbum et hoc non est[^1]\n\n[^1]: Nota'),
      _file('paar.csv', 'ref,la,de\n1,unum duo,eins zwei'),
      _file('x.pdf', '%PDF-1.4'),
    ];
    await tap(tester, 'Choose files');
    expect(find.text('3 files'), findsOneWidget);
    expect(find.text('Title'), findsNothing);
    expect(tester.takeException(), isNull);
    await tap(tester, 'Add to my texts');
    expect(find.text('3 texts imported, 1 failed'), findsOneWidget);
    expect(find.textContaining('x.pdf is a PDF'), findsOneWidget);
    await tap(tester, 'Close');
    expect([
      for (final p in shelf.packs) p.id,
    ], containsAll(['own-pax', 'own-paar', 'own-paar-de']));
    expect(find.byType(ImportPage), findsNothing);

    // The same name again: nothing is replaced without a question.
    await open(tester, const ImportPage());
    files.picked = [_file('pax.md', 'Alius est in et non')];
    await tap(tester, 'Choose files');
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Alia pax');
    await tap(tester, 'Add to my texts');
    expect(find.text('pax is there already'), findsOneWidget);
    await tap(tester, 'Keep both');
    expect((await shelf.open('own-pax-2')).info.title, 'Alia pax');
    expect((await shelf.open('own-pax')).passageCount, 2);
    // It opens at once.
    expect(find.text('Alia pax'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a translation can have its original below each word', (tester) async {
    ImportResult text(String id, String language, List<String> words) {
      final builder = PackBuilder(info(id, language, 'bible'))..passage('JHN.1.1');
      for (final (i, w) in words.indexed) {
        builder.token(w, after: ' ', layers: {if (id == 'de') 'link:gr': '${i + 1}'});
      }
      return ImportResult(builder);
    }

    final shelf = await shelfWith([
      text('de', 'de', ['Im', 'Anfang']),
      text('gr', 'grc', ['ἐν', 'ἀρχῇ']),
    ]);
    await show(tester, shelf, const Size(420, 1400));
    await open(tester, ExportPage(shelf.packs.first));
    await tap(tester, 'Side by side');
    await tap(tester, 'Word by word');
    expect(find.byType(FilterChip), findsNothing);
    await tap(tester, 'Title of gr');
    expect(find.byType(FilterChip), findsNWidgets(OriginalLine.values.length));
    await tap(tester, 'Grammar');
    expect(tester.widgetList<FilterChip>(find.byType(FilterChip)).map((c) => c.selected), [
      true,
      true,
      false,
      true,
    ]);
    // The original itself has no use for them.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await open(tester, ExportPage(shelf.packs.last));
    await tap(tester, 'Side by side');
    await tap(tester, 'Word by word');
    await tap(tester, 'Title of de');
    expect(find.byType(FilterChip), findsNothing);
  });

  testWidgets('a text is saved with its translation', (tester) async {
    final folder = Directory.systemTemp.createTempSync('folio');
    addTearDown(() => folder.deleteSync(recursive: true));
    final shelf = await shelfWith([
      importPlain('unum\n\nduo', info('t', 'la', 'plain')),
      importPlain('eins\n\nzwei', info('t-de', 'de', 'plain')),
      importPlain('other', info('other', 'de', 'plain')),
    ]);
    await show(tester, shelf, const Size(420, 900));
    await open(tester, ExportPage(shelf.packs.first));
    // Texts that have nothing to do with it are not offered.
    expect(find.text('Title of other'), findsNothing);
    await tap(tester, 'Title of t-de');
    await tap(tester, 'Word document');
    await tap(tester, 'Table (CSV)');
    files.target = folder.path;
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await tester.tap(find.text('Save'));
    for (var i = 0; i < 5; i++) {
      // Files are written by the system, outside the clock of the test.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    debugDefaultTargetPlatformOverride = null;
    await tester.pumpAndSettle();
    final saved = File('${folder.path}/title-of-t.csv').readAsStringSync();
    expect(saved, contains('1,unum,eins,\r\n2,duo,zwei,'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a translation takes the place of the text in a Word document', (tester) async {
    final folder = Directory.systemTemp.createTempSync('folio');
    addTearDown(() => folder.deleteSync(recursive: true));
    final source = importPlain('unum\n\nduo', info('t', 'la', 'plain'));
    final shelf = await shelfWith([source, importPlain('eins', info('t-de', 'de', 'plain'))]);
    await show(tester, shelf, const Size(420, 1000));
    await open(tester, ExportPage(shelf.packs.firstWhere((p) => p.id == 't')));
    expect(find.text('Keep the layout of the original'), findsNothing);
    await tap(tester, 'Title of t-de');
    final original = exportText(Pack.open(source.pack.build()), 'docx');
    files.picked = [_file('scan.pdf', '%PDF')];
    await tap(tester, 'Keep the layout of the original');
    expect(find.text('In the layout of scan.pdf'), findsOneWidget);
    expect(find.text('Text and translation'), findsNothing);
    files.target = folder.path;
    await tap(tester, 'Save');
    expect(find.text('This is not a Word document'), findsOneWidget);

    // The title and the credits of this document are not in the text.
    files.picked = [XFile.fromData(original, name: 't.docx', path: 't.docx')];
    await tap(tester, 'In the layout of scan.pdf');
    expect(find.text('This is not a Word document'), findsNothing);
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await tester.tap(find.text('Save'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    debugDefaultTargetPlatformOverride = null;
    await tester.pumpAndSettle();
    final (make, _) = readDocx(File('${folder.path}/title-of-t.docx').readAsBytesSync());
    final saved = Pack.open(make(info('new', 'de', 'plain')).pack.build());
    expect(saved.passageText(1), 'eins');
    expect(saved.passageText(2), 'duo');
    expect(
      shelf.notices.past.map((n) => n.text).join(),
      contains('Paragraphs that stay as they were: 3'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('what is missing or doubtful can be translated later', (tester) async {
    final shelf = await shelfWith([greek()]);
    await shelf.getModel(models.firstWhere((m) => m.id == 'many-languages'));
    final machine = shelf.machinesFor(info('gnt', 'grc', 'bible'), 'de').single;
    shelf.readers = ['de'];
    await shelf.translateInto('gnt', machine, 'de', [for (var i = 0; i < 79; i++) i]);
    final pack = await shelf.open('gnt');
    await show(tester, shelf, const Size(420, 900));
    await open(tester, TranslatePage(pack: pack, passage: 0));
    expect(find.text('79 of 80 passages are translated.'), findsOneWidget);
    await tap(tester, 'Everything that is not translated yet (1)');
    await tap(tester, 'Translate on this device');
    expect((await shelf.translationOf('gnt', 'de')).missing, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('doubts stand below the translation, and flat texts have no sections', (
    tester,
  ) async {
    final text = importPlain('unum duo 1453 tria\n\nquattuor', info('t', 'la', 'plain'));
    final pack = Pack.open(text.pack.build());
    final made = TextTranslation(pack, 'de')
      ..done.addAll({
        0: const (passage: 0, text: 'eins zwei drei', links: []),
        1: const (passage: 1, text: 'vier', links: []),
      });
    final shelf = await shelfWith([text]);
    await shelf.add(made.build(machineId('t', 'de')));
    await shelf.setService(TranslationService(ServiceKind.lingva));
    shelf.readers = ['de'];
    shelf.beside['t'] = machineId('t', 'de');
    await show(tester, shelf, const Size(1200, 900));
    await tester.tap(find.text('Title of t').first);
    await tester.pumpAndSettle();
    expect(find.text('Perhaps wrong: a number is missing'), findsOneWidget);
    await open(tester, TranslatePage(pack: pack, passage: 0));
    expect(find.text('This section'), findsNothing);
    expect(find.text('2 of 2 passages are translated, 1 of them may be wrong.'), findsOneWidget);
    expect(find.textContaining('Again what may be wrong (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a key never moves on to another service', (tester) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, const Size(420, 1800));
    await open(tester, const SettingsPage());
    await tap(tester, 'None, translate only on this device');
    await tap(tester, 'Anthropic (Claude)');
    expect(shelf.service!.kind, ServiceKind.claude);
    await tester.enterText(find.widgetWithText(TextField, 'Key'), 'secret');
    await tester.enterText(find.widgetWithText(TextField, 'Model'), 'm');
    await tester.pumpAndSettle();
    expect(
      (shelf.service!.key, shelf.service!.model, shelf.service!.missing),
      ('secret', 'm', null),
    );
    await tap(tester, 'Anthropic (Claude)');
    await tap(tester, 'Mistral');
    expect(
      (shelf.service!.address, shelf.service!.key, shelf.service!.model),
      (
        'https://api.mistral.ai/v1', '', '', //
      ),
    );
    await tap(tester, 'Mistral');
    await tap(tester, 'Lingva');
    expect(find.widgetWithText(TextField, 'Key'), findsNothing);
    expect(find.widgetWithText(TextField, 'Address'), findsOneWidget);
    expect(find.textContaining('Google Translate'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
