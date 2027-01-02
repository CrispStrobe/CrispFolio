import 'dart:convert';
import 'dart:io';

import 'package:crispfolio/data/reading_workspace.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/word_alignment.dart';
import 'package:crispfolio/pages/reader/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult verse(String id, String language, String line) =>
    importVerseLines(line, 'JHN 1:1', info(id, language, 'bible'));

List<ImportResult> texts() => [
  verse('gr', 'grc', 'θεὸς μέγας ἔκτισεν'),
  verse('en', 'en', 'God truly made'),
  verse('de', 'de', 'Gott wirklich schuf'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('built-in alignment evidence matches the receipt in each direction', () {
    final file = File('../docs/benchmarks/ugarit-word-alignment.json');
    final report = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final rows = (report['results'] as List).cast<Map<String, dynamic>>().where(
      (row) => row['aligner'] == 'statistical',
    );
    expect(rows.length, statisticalEvidence.length);
    for (final row in rows) {
      final pair = (row['pair'] as String).split('-');
      final sample = statisticalEvidence[(pair.first, pair.last)]!;
      expect(
        [sample.pairs, sample.accepted, sample.proposed, sample.found, sample.requiredLinks],
        [row['sentences'], row['possibleHit'], row['predicted'], row['sureHit'], row['sureTotal']],
      );
    }
    expect(statisticalEvidence[('ar', 'en')], isNull);
  });

  test('experimental model evidence matches exact raw score receipt and direction', () {
    final report = jsonDecode(
      File('../docs/benchmarks/xlwa-model-operating-points.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final model = linkModels.singleWhere((m) => m.id == 'links-awesome');
    expect(report['modelSha256'], model.sha256);
    for (final row in (report['results'] as List).cast<Map<String, dynamic>>()) {
      final pair = (row['pair'] as String).split('-');
      final values = (row['test'] as List).cast<Map<String, dynamic>>().singleWhere(
        (r) => r['threshold'] == .001,
      );
      final a = info('a', pair.first, 'bible'), b = info('b', pair.last, 'bible');
      final evidence = neuralEvidenceFor(model, a, b, WordMatching.softmax)!;
      expect(
        [
          evidence.pairs,
          evidence.accepted,
          evidence.proposed,
          evidence.found,
          evidence.requiredLinks,
        ],
        [
          values['sentences'],
          values['possibleHit'],
          values['predicted'],
          values['sureHit'],
          values['sureTotal'],
        ],
      );
      expect(neuralEvidenceFor(model, b, a, WordMatching.softmax), isNull);
      expect(neuralEvidenceFor(model, a, b, WordMatching.inter), isNull);
      expect(alignerSupport(model, a, b, canRun: true), AlignerSupport.experimental);
    }
    expect(rawNeuralEvidence.length, 3);
    expect(
      neuralEvidenceFor(
        model,
        info('a', 'grc', 'bible'),
        info('b', 'en', 'bible'),
        WordMatching.softmax,
      ),
      isNull,
    );
  });

  testWidgets('Latin–German morphology is available offline and persists', (tester) async {
    final shelf = await shelfWith([
      verse('la', 'la', 'In principio creavit Deus'),
      verse('de', 'de', 'Am Anfang schuf Gott'),
    ]);
    shelf
      ..linkAlone = false
      ..beside['la'] = 'de';
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of la'));
    await tapVisible(tester, find.byTooltip('Reading view'));
    await tapVisible(tester, find.text('Word by word').last);
    await tapVisible(tester, find.byTooltip('Choose word aligner'));
    await tapVisible(tester, find.text('Latin–German morphology'));
    final active = ActiveAlignment.of(await shelf.open('la'), await shelf.open('de'));
    expect(active.source, AlignmentSource.morphology);
    expect(ActiveAlignment.fromSaved(active.saved).source, AlignmentSource.morphology);
  });

  testWidgets('alignment evidence is only shown on request and does not change links', (
    tester,
  ) async {
    final shelf = await shelfWith(texts());
    shelf
      ..linkAlone = false
      ..beside['gr'] = 'en';
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of gr'));
    await tapVisible(tester, find.byTooltip('Reading view'));
    await tapVisible(tester, find.text('Word by word').last);
    await tapVisible(tester, find.byTooltip('Choose word aligner'));
    expect(find.text('Latin–German morphology'), findsNothing);
    expect(find.text('2629 / 7434'), findsNothing);
    await tapVisible(tester, find.byTooltip('Statistical alignment details'));
    expect(find.text('2629 / 7434'), findsOneWidget);
    expect(find.text('2359 / 6036'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));
    await tapVisible(tester, find.text('Cancel'));
    expect(
      ActiveAlignment.of(await shelf.open('gr'), await shelf.open('en')).source,
      AlignmentSource.none,
    );
  });

  testWidgets('raw neural evidence is visible only in the experimental model details', (
    tester,
  ) async {
    final shelf = await shelfWith([
      verse('en', 'en', 'God truly made'),
      verse('es', 'es', 'Dios realmente hizo'),
    ]);
    shelf
      ..linkAlone = false
      ..beside['en'] = 'es';
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of en'));
    await tapVisible(tester, find.byTooltip('Reading view'));
    await tapVisible(tester, find.text('Word by word').last);
    await tapVisible(tester, find.byTooltip('Choose word aligner'));
    expect(find.textContaining('391/424'), findsNothing);
    final tile = find.ancestor(
      of: find.text('awesome-align-co (mBERT)'),
      matching: find.byType(ListTile),
    );
    await tapVisible(
      tester,
      find.descendant(of: tile, matching: find.byTooltip('Technical metadata')),
    );
    expect(find.textContaining('391/424 accepted links'), findsOneWidget);
    expect(find.textContaining('391/483 reference links recovered'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));
    await tapVisible(tester, find.text('Cancel'));
    expect(
      ActiveAlignment.of(await shelf.open('en'), await shelf.open('es')).source,
      AlignmentSource.none,
    );
  });

  test('each manual model has supported, unsupported or experimental, and unavailable states', () {
    final gr = info('gr', 'grc', 'bible'), en = info('en', 'en', 'bible');
    final de = info('de', 'de', 'bible'), ar = info('ar', 'ar', 'bible');
    expect(linkModels.map((m) => m.id), ['links', 'links-ugarit', 'links-awesome']);
    for (final m in linkModels) {
      final a = m.id == 'links-awesome' ? de : gr;
      expect(alignerSupport(m, a, en, canRun: true), AlignerSupport.supported);
      expect(alignerSupport(m, en, a, canRun: true), AlignerSupport.supported);
      expect(alignerSupport(m, a, en, canRun: false), AlignerSupport.unavailable);
      expect(
        alignerSupport(m, ar, en, canRun: true),
        m.id == 'links-awesome' ? AlignerSupport.experimental : AlignerSupport.unsupported,
      );
    }
  });

  test('alignment metadata stays with each translation and direction across restart', () async {
    final storage = MemoryStorage();
    final shelf = await shelfWith(texts(), storage: storage);
    addTearDown(shelf.dispose);
    final gr = await shelf.open('gr');
    expect(ActiveAlignment.of(gr, await shelf.open('en')).source, AlignmentSource.none);
    for (final (model, from, to, method) in [
      (linkModels[0], 'gr', 'en', WordMatching.itermax),
      (linkModels[1], 'gr', 'de', WordMatching.inter),
      (linkModels[2], 'en', 'de', WordMatching.entmax15),
    ]) {
      await shelf.getModel(model);
      await shelf.linkWords(from, to, model: model.withMatching(method));
      final current = ActiveAlignment.of(await shelf.open(from), await shelf.open(to));
      expect(current.model, model);
      expect(current.method, method);
    }
    await shelf.saveSettings();
    final again = await shelfWith([], storage: storage);
    addTearDown(again.dispose);
    final en = await again.open('en'), de = await again.open('de');
    expect(ActiveAlignment.of(gr, en).method, WordMatching.itermax);
    expect(ActiveAlignment.of(gr, de).method, WordMatching.inter);
    expect(ActiveAlignment.of(de, en).method, WordMatching.entmax15);
    final saved = ReadingWorkspace.alignment(gr, de);
    await again.linkWords('gr', 'de');
    final revised = await again.open('de');
    expect(ActiveAlignment.of(gr, revised).source, AlignmentSource.statistical);
    expect(ReadingWorkspace.alignment(gr, revised), isNot(saved));
    expect(ActiveAlignment.of(en, revised).method, WordMatching.entmax15);
  });

  test('supplied, numbered and corrected links are identified independently', () {
    final a = Pack.open(texts().first.pack.build());
    final b = Pack.open(texts()[1].pack.build());
    Pack add(Pack pack, String name) =>
        Pack.open((PackBuilder.from(pack)..layer(name, ['1', '2', '3'])).build());
    final supplied = add(b, wordLinkLayer('grc'));
    expect(ActiveAlignment.of(a, supplied).source, AlignmentSource.supplied);
    expect(ActiveAlignment.of(a, add(supplied, correctedLinkLayer('gr'))).corrected, isTrue);
    expect(ActiveAlignment.of(add(a, 'strong'), add(b, 'strong')).source, AlignmentSource.strong);
    expect(ActiveAlignment.of(a, add(b, linkLayer('gr'))).source, AlignmentSource.other);
  });

  test('refreshing an extra column preserves its neighbours, passage and selection', () async {
    final shelf = await shelfWith(texts());
    addTearDown(shelf.dispose);
    final gr = await shelf.open('gr');
    final reader = ReaderController(pack: gr, shelf: shelf);
    addTearDown(reader.dispose);
    await reader.compareWith(['en', 'de'], roomy: true);
    final before = reader.snapshot('Compare', roomy: true);
    final german = reader.extraColumns.single;
    final primary = reader.beside;
    expect(before.alignments['de'], 'none');
    await shelf.linkWords('gr', 'de');
    await reader.renewBeside(column: german);
    expect(reader.beside, same(primary));
    expect(reader.compared.map((p) => p.info.id), ['en', 'de']);
    expect(reader.current.value, 0);
    final changed = reader.extraColumns.single;
    expect(before.hasChanged(gr, changed), isTrue);
    expect(before.hasChanged(gr, primary!), isFalse);
    final legacy = ReadingWorkspace.parse({...before.toJson(), 'alignments': <String, Object?>{}})!;
    expect(legacy.hasChanged(gr, changed), isFalse);
    await reader.compareWith(['en'], roomy: true, replace: true);
    await reader.renewBeside(column: changed);
    expect(reader.extraColumns, isEmpty);
  });

  testWidgets('changed workspace links are reviewed before relinking the selected edition', (
    tester,
  ) async {
    final shelf = await shelfWith(texts());
    shelf.linkAlone = false;
    final gr = await shelf.open('gr');
    final reader = ReaderController(pack: gr, shelf: shelf);
    await reader.compareWith(['en', 'de'], roomy: true);
    await shelf.saveWorkspace(reader.snapshot('Parallel John', roomy: true));
    reader.dispose();
    await shelf.getModel(linkModels[1]);
    await shelf.linkWords('gr', 'de', model: linkModels[1].withMatching(WordMatching.itermax));
    await show(tester, shelf, desktop, route: '/read/gr/JHN.1.1');
    Future<void> reopen() async {
      await tapVisible(tester, find.byTooltip('Menu'));
      await tapVisible(tester, find.text('Reading workspaces'));
      await tapVisible(tester, find.text('Parallel John'));
    }

    await reopen();
    expect(find.text('Saved alignment · No word links yet'), findsOneWidget);
    expect(find.textContaining('Current alignment · UGARIT'), findsOneWidget);
    await tapVisible(tester, find.text('Keep current links'));
    expect(ActiveAlignment.of(gr, await shelf.open('de')).method, WordMatching.itermax);
    await reopen();
    await tapVisible(tester, find.text('Choose word aligner'));
    expect(find.text('Title of gr → Title of de'), findsOneWidget);
    await tapVisible(tester, find.text('Statistical (built-in, offline)'));
    expect(ActiveAlignment.of(gr, await shelf.open('de')).source, AlignmentSource.statistical);
    expect(ActiveAlignment.of(gr, await shelf.open('en')).source, AlignmentSource.none);
    expect(shelf.workspaces.single.editions, ['en', 'de']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the dialog distinguishes active links from a proposed change', (tester) async {
    final shelf = await shelfWith(texts());
    shelf
      ..linkAlone = false
      ..beside['gr'] = 'de';
    await shelf.getModel(linkModels[1]);
    await shelf.linkWords('gr', 'de', model: linkModels[1].withMatching(WordMatching.itermax));
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of gr'));
    await tapVisible(tester, find.byTooltip('Reading view'));
    await tapVisible(tester, find.text('Word by word').last);
    await tapVisible(tester, find.byTooltip('Choose word aligner'));
    expect(find.textContaining('Current alignment · UGARIT'), findsOneWidget);
    expect(find.text('SimAlign · itermax'), findsOneWidget);
    ListTile modelWith(String warning) {
      final subtitle = find.textContaining(warning);
      expect(subtitle, findsOneWidget);
      return tester.widget<ListTile>(find.ancestor(of: subtitle, matching: find.byType(ListTile)));
    }

    expect(modelWith('Unsupported language pair').onTap, isNull);
    expect(modelWith('Experimental for this language pair').onTap, isNotNull);
    await tapVisible(tester, find.byTooltip('Matching method'));
    await tapVisible(tester, find.text('SimAlign · inter').last);
    expect(find.textContaining('multilingual) · itermax'), findsOneWidget);
    await tapVisible(tester, find.text('Cancel'));
    expect(
      ActiveAlignment.of(await shelf.open('gr'), await shelf.open('de')).method,
      WordMatching.itermax,
    );
    expect(tester.takeException(), isNull);
  });
}
