import 'dart:async';
import 'dart:typed_data';

import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';
import 'package:folio_tools/folio_tools.dart' show matchedId, parallelMapName;

import 'support.dart';

void main() {
  testWidgets('sentence matching opens both texts before work and keeps them after a failure', (
    tester,
  ) async {
    ImportResult edition(String id, String title, String lang, String ref, String words) {
      final builder = PackBuilder(
        PackInfo.fromJson({
          ...info(id, lang, 'plain').toJson(),
          'title': title,
          'author': 'Moses Maimonides',
        }),
      )..passage(ref);
      for (final word in words.split(' ')) {
        builder.token(word, after: ' ');
      }
      return ImportResult(builder);
    }

    final requests = <Completer<Uint8List>>[];
    final shelf = await shelfWith(
      [
        edition('dux-la', 'Dux neutrorum', 'la', 'scan.23.1', 'Moses scribit similitudines'),
        edition(
          'weiss-de',
          'Führer der Unschlüssigen',
          'de',
          '1.intro.23',
          'Moses schreibt Gleichnisse',
        ),
      ],
      linker: (job, progress, {cancel}) {
        expect(PackInfo.peek(job.source)?.id, 'dux-la');
        expect(PackInfo.peek(job.translation)?.id, 'weiss-de');
        final pending = Completer<Uint8List>();
        requests.add(pending);
        return pending.future;
      },
    );
    await shelf.setOfflineOnly(true);
    await show(tester, shelf, desktop);
    unawaited(openReader(tester.element(find.byType(Scaffold).first), 'dux-la', ref: 'scan.23.1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.textContaining('Führer der Unschlüssigen').last);
    await tapVisible(tester, find.text('Match the sentences'));

    expect(requests, hasLength(1));
    expect(find.byTooltip('Cancel'), findsOneWidget);
    expect(find.textContaining('scribit similitudines'), findsWidgets);
    expect(find.textContaining('schreibt Gleichnisse'), findsWidgets);
    requests.single.completeError(StateError('The browser has stopped this work'));
    await tester.pumpAndSettle();
    expect(find.byType(ParallelPanesPage), findsOneWidget);
    expect(find.textContaining('schreibt Gleichnisse'), findsWidgets);
    expect(shelf.linking, isEmpty);

    await tester.tap(find.byTooltip('Match the sentences'));
    await tester.pumpAndSettle();
    final linked = edition(
      matchedId('dux-la', 'weiss-de'),
      'Führer der Unschlüssigen',
      'de',
      'scan.23.1',
      'Moses schreibt Gleichnisse',
    );
    requests.last.complete(linked.pack.build());
    await tester.pumpAndSettle();
    expect(find.byType(ParallelPanesPage), findsNothing);
    final id = matchedId('dux-la', 'weiss-de');
    expect(find.byKey(ValueKey('column-$id')), findsOneWidget);
    final shown = tester.widgetList<PassageText>(find.byType(PassageText));
    expect(shown.any((w) => w.pack.info.id == id && w.from < w.to), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('either Guide column can select another edition and source pages stay visible', (
    tester,
  ) async {
    ImportResult edition(String id, String title, String lang, String ref, String word) {
      final builder = PackBuilder(
        PackInfo.fromJson({
          ...info(id, lang, 'plain').toJson(),
          'title': title,
          'author': 'Moses Maimonides',
        }),
      );
      builder
        ..passage(ref)
        ..token(word);
      if (lang == 'de') {
        builder.annotations.add(Annotation('page', 0, 0, {'n': '1 p. 7'}));
      }
      return ImportResult(builder);
    }

    final shelf = await shelfWith([
      edition('weiss-de', 'Führer der Unschlüssigen', 'de', '1.intro.23', 'Gleichnisse'),
      edition('dux-la', 'Dux neutrorum', 'la', 'scan.23.1', 'similitudines'),
      edition(
        'guide-ar',
        'Guide for the Perplexed (Arabic-script draft)',
        'ar',
        'preface.9',
        'أمثال',
      ),
    ]);
    await shelf.setOfflineOnly(true);
    final weiss = await shelf.open('weiss-de'), latin = await shelf.open('dux-la');
    await show(tester, shelf, desktop);
    final context = tester.element(find.byType(Scaffold).first);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ParallelPanesPage(source: weiss, target: latin, sourcePassage: 0, targetPassage: 0),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1.intro.23 · 1 p. 7'), findsOneWidget);
    Finder offer(String id) =>
        find.byWidgetPredicate((w) => w is CheckedPopupMenuItem<String> && w.value == id);
    await tapVisible(tester, find.byKey(const ValueKey('column-dux-la')));
    await tapVisible(tester, offer('guide-ar'));
    expect(find.text('أمثال'), findsOneWidget);
    expect(find.text('Gleichnisse'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('column-weiss-de')));
    await tapVisible(tester, offer('dux-la'));
    expect(find.text('similitudines'), findsOneWidget);
    expect(find.text('أمثال'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('a reopened shelf reuses both directions and keeps explicit links independent', () async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([
      importPlain('Lux.\n\nSol.', info('original', 'la', 'plain')),
      importPlain('Light.\n\nSun.', info('translation', 'en', 'plain')),
    ], storage: storage);
    final a = await shelf.openTransient('original');
    final b = await shelf.openTransient('translation');
    await shelf.comparePassages(a, 0, b);
    await shelf.comparePassages(b, 0, a);
    await shelf.refineParallel(a, 0, b);
    expect(storage.files, contains('${parallelMapName('original', 'translation')}.refined'));
    shelf.parallelHistory.setSaved(a, 0, b, 1, true);
    await shelf.saveSettings(quiet: true);
    final forward = parallelMapName('original', 'translation');
    final backward = parallelMapName('translation', 'original');
    final bytes = storage.files[forward]!;
    expect(storage.files, contains(backward));
    final next = await shelfWith([], storage: storage);
    final left = await next.openTransient('original');
    final right = await next.openTransient('translation');
    await next.comparePassages(left, 1, right);
    expect(storage.files[forward], same(bytes));
    await next.forgetComparison('translation', 'original');
    expect(storage.files, isNot(contains(forward)));
    expect(storage.files, isNot(contains(backward)));
    expect(next.parallelHistory.saved(left, 0, right), {1});
    expect(storage.files, isNot(contains('$forward.refined')));
    next.parallelHistory.remember('original', 'translation');
    await next.comparePassages(left, 0, right);
    await next.remove('translation');
    expect(storage.files, isNot(contains(forward)));
    expect(next.parallelHistory.saved(left, 0, right), isEmpty);
  });

  testWidgets('compare installed texts without a reviewed link or model', (tester) async {
    final shelf = await shelfWith([
      importPlain('Die Sonne scheint.', info('original', 'de', 'plain')),
      importPlain('Le soleil brille.', info('translation', 'fr', 'plain')),
    ]);
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of original').first);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Compare with an installed text'));
    await tapVisible(tester, find.text('Title of translation').last);
    expect(
      find.text('Unverified suggestions by relative position in the whole text.'),
      findsOneWidget,
    );
    expect(find.text('Rank previews by meaning'), findsNothing);
    await tapVisible(tester, find.byTooltip('Save passage link'));
    expect(find.byTooltip('Remove saved passage link'), findsOneWidget);
    expect(shelf.parallelHistory.partners('translation'), ['original']);
    await tapVisible(tester, find.text('Le soleil brille.'));
    expect(find.byTooltip('Menu'), findsOneWidget);
    final targetText = tester
        .widgetList<PassageText>(find.byType(PassageText))
        .firstWhere((w) => w.pack.info.id == 'translation' && w.reveal != null);
    final token = targetText.reveal!.token;
    expect(targetText.marked, contains((start: token, end: token + 1)));
    expect(tester.takeException(), isNull);
  });
  testWidgets('independent panes expose synchronization and honest empty concordance', (
    tester,
  ) async {
    final shelf = await shelfWith([
      importPlain('Lux.\n\nSol.', info('original', 'la', 'plain')),
      importPlain('Light.\n\nSun.', info('translation', 'en', 'plain')),
    ]);
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of original').first);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Compare with an installed text'));
    await tapVisible(tester, find.text('Title of translation').last);
    await tapVisible(tester, find.text('Independent parallel panes'));
    expect(find.byType(ParallelPanesPage), findsOneWidget);
    expect(find.text('Each pane can scroll independently.'), findsOneWidget);
    await tapVisible(tester, find.text('Synchronize after scrolling'));
    expect(find.text('Synchronize after scrolling'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Bilingual concordance'));
    expect(find.text('No stored word links for these editions.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
