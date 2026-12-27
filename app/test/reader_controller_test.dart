import 'package:crispfolio/data/reading_view.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/reader/controller.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('study preferences and recents survive reload and forget removed texts', () async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([greek(), latin(), lexicon()], storage: storage);
    shelf
      ..glossEditions.add('gnt')
      ..studyLayouts['word'] = {'guesses': 'closed', 'articles': 'hidden', 'word': 'open'}
      ..recordReading('gnt')
      ..recordReading('vulgate')
      ..recordReading('gnt')
      ..recordReading('lex');
    await shelf.togglePreferred('gnt');
    await shelf.rememberStudyTask('gnt', 'words');
    await shelf.rememberStudyTask('vulgate', 'notes');
    final again = await shelfWith([], storage: storage);
    expect(again.glossEditions, {'gnt'});
    expect(again.studyLayouts['word']!.keys, ['guesses', 'articles', 'word']);
    expect(again.studyLayouts['word']!['articles'], 'hidden');
    expect(again.studyTasks, {'gnt': 'words', 'vulgate': 'notes'});
    expect(again.recentTexts, ['gnt', 'vulgate']);
    expect(again.preferredSources, {'gnt'});
    await again.remove('gnt');
    final last = await shelfWith([], storage: storage);
    expect(last.studyTasks, {'vulgate': 'notes'});
    expect(last.preferredSources, isEmpty);
    expect(last.recentTexts, ['vulgate']);
  });

  test('study follows settled positions and jumps until pinned or explicitly selected', () async {
    final shelf = await shelfWith([greek()]);
    final pack = await shelf.open('gnt');
    final reader = ReaderController(pack: pack, shelf: shelf);
    addTearDown(reader.dispose);
    reader.followStudy();
    reader.trackPassage(3);
    reader.trackPassage(4);
    expect(reader.detail!.passage, 0);
    reader.settleStudy();
    expect(reader.detail!.passage, 4);
    reader.selectDetail(reader.detail);
    reader.jump(7);
    expect(reader.detail!.passage, 4);
    reader.followStudy();
    expect(reader.detail!.passage, 7);
    reader.goBack();
    expect(reader.detail!.passage, 4);
    reader.goForward();
    expect(reader.detail!.passage, 7);
    for (final chosen in [
      Detail.word(pack, 0),
      Detail.range(pack, 1, 3),
      Detail.passage(pack, 2),
    ]) {
      reader.followStudy();
      reader.selectDetail(chosen);
      reader.trackPassage(5);
      reader.settleStudy();
      expect(reader.detail, same(chosen));
      expect(reader.following, isFalse);
    }
    reader.followStudy();
    reader.clearDetail();
    reader.jump(8);
    expect(reader.detail, isNull);
  });

  test('shared machine link opens the supplied translation for its own language', () async {
    final text = PackBuilder(info('book', 'ar', 'plain'))
      ..passage('1.1')
      ..token('النبوة', after: '.');
    text.annotations.add(
      Annotation('machineTranslation', 0, 1, {
        'language': 'en',
        'text': 'Prophethood.',
        'links': '["1"]',
      }),
    );
    final shelf = await shelfWith([ImportResult(text)]);
    final controller = ReaderController(pack: await shelf.open('book'), shelf: shelf);
    addTearDown(controller.dispose);
    final result = await controller.compareWith([
      'book-en-machine',
      'book-fr-machine',
    ], roomy: true);
    expect(result.missing, ['book-fr-machine']);
    expect(controller.beside!.passageText(0), 'Prophethood.');
    expect(controller.beside!.layer(linkLayer('book'))!.value(0), '1');
  });

  test('ReaderController resolves initial ref, jump history, and place persistence', () async {
    final shelf = await shelfWith([greek()]);
    final pack = await shelf.open('gnt');
    final controller = ReaderController(pack: pack, shelf: shelf, ref: 'JHN.1.2');
    addTearDown(controller.dispose);

    expect(controller.anchor, 1);
    expect(controller.current.value, 1);
    expect(controller.canGoBack, isFalse);
    expect(controller.canGoForward, isFalse);

    // Jump to John 2:1 (index 51) and verify history stack.
    final john2 = pack.find('JHN.2.1').single;
    expect(controller.jump(john2), isTrue);
    expect(controller.anchor, john2);
    expect(controller.current.value, john2);
    expect(shelf.places['gnt'], 'JHN.2.1');
    expect(controller.canGoBack, isTrue);
    expect(controller.canGoForward, isFalse);

    // Jumping to the same passage is a no-op.
    expect(controller.jump(john2), isFalse);

    // Go back and forward.
    expect(controller.goBack(), isTrue);
    expect(controller.anchor, 1);
    expect(shelf.places['gnt'], 'JHN.1.2');
    expect(controller.canGoBack, isFalse);
    expect(controller.canGoForward, isTrue);

    expect(controller.goForward(), isTrue);
    expect(controller.anchor, john2);
    expect(shelf.places['gnt'], 'JHN.2.1');
  });

  test('ReaderController manages beside texts, view modes, and word detail reloads', () async {
    final primary = greek();
    final derived = importMacula([
      head,
      'JHN 1:1!1\tIn\t \tin\t\t\t',
      'JHN 1:2!1\tword\t.\tword\t\t\t',
    ], info('gnt-en-machine', 'en', 'bible'));
    final unrelated = importMacula([
      head,
      'GEN 1:1!1\tGod\t.\tgod\t\t\t',
    ], info('ot', 'en', 'bible'));
    final shelf = await shelfWith([primary, derived, unrelated]);
    final pack = await shelf.open('gnt');
    final controller = ReaderController(pack: pack, shelf: shelf, query: Query.parse('λογος'));
    addTearDown(controller.dispose);

    expect(controller.marked, isNotEmpty);
    // Derived texts appear before unrelated ones with the same reference scheme.
    expect(controller.others.map((p) => p.id).toList(), ['gnt-en-machine', 'ot']);
    expect(controller.viewFor(roomy: true), ReadingView.text);

    // Incompatible biblical edition returns BesideIncompatible.
    final bad = await controller.setBeside('ot', roomy: true);
    expect(bad, isA<BesideIncompatible>());
    expect(controller.beside, isNull);

    // Compatible machine translation attaches and switches default view.
    final shown = await controller.setBeside('gnt-en-machine', roomy: true);
    expect(shown, isA<BesideShown>().having((s) => s.isMachine, 'isMachine', isTrue));
    expect(controller.beside?.info.id, 'gnt-en-machine');
    expect(controller.viewFor(roomy: true), ReadingView.columns);
    expect(controller.viewFor(roomy: false), ReadingView.lines);

    // Selecting a word detail survives a pack reload with updated layers.
    controller.selectDetail(Detail.word(pack, 0));
    final reloaded = Pack.open(primary.pack.build());
    controller.updatePack(reloaded);
    expect(identical(controller.detail?.pack, reloaded), isTrue);
    expect(controller.detail?.token, 0);

    // Clearing beside resets to single-text mode.
    final cleared = await controller.setBeside(null, roomy: true);
    expect(cleared, isA<BesideCleared>());
    expect(controller.beside, isNull);
    expect(controller.viewFor(roomy: true), ReadingView.text);
  });
}
