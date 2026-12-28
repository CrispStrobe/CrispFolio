import 'package:crispfolio/data/reading_workspace.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/word_alignment.dart';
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
