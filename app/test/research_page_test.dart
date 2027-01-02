import 'dart:convert';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/statistics_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show Json, researchCommand;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _text(String id) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
    ),
  )..passage('1');
  for (final word in 'in principio creavit deus caelum et terram'.split(' ')) {
    b.token(word, layers: {'pos': word == 'creavit' ? 'VERB' : 'NOUN'});
  }
  return ImportResult(b);
}

void main() {
  testWidgets('statistics recipes are editable, reviewable and replayable by the CLI', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1200, 1700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shelf = await shelfWith([_text('later'), _text('earlier')]);
    final pack = await shelf.open('later');
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: StatisticsPage(pack: pack)),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip('Research recipes'));
    final editor = find.byKey(const ValueKey('research-editor'));
    String recipe() => tester.widget<TextField>(editor).controller!.text;
    await tap(find.text('Add step'));
    expect(recipe(), contains('"features"'));
    await tap(find.text('Run recipe'));
    expect(find.text('VERB'), findsOneWidget);
    expect(find.text('Save full CSV'), findsOneWidget);

    await tap(find.text('Add row check'));
    await tester.enterText(find.byKey(const ValueKey('expected-rows')), '99');
    await tester.pumpAndSettle();
    await tap(find.text('Add check'));
    expect(recipe(), contains('"rows": 99'));
    await tap(find.text('Run recipe'));
    expect(find.text('Research checks passed · 0/1'), findsOneWidget);
    await tap(find.text('Failed · features_rows'));
    expect(find.text('VERB'), findsOneWidget);
    await tap(find.text('View checks'));
    expect(find.textContaining('Observed 2'), findsOneWidget);

    await tester.enterText(
      editor,
      jsonEncode({
        'version': 1,
        'text': 'later',
        'reference': 'earlier',
        'steps': [
          {'op': 'reuse', 'mode': 'verbatim', 'marking': 'unknown'},
        ],
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Save full CSV'), findsNothing);
    await tap(find.text('Run recipe'));
    expect(find.textContaining('Possible source · earlier'), findsOneWidget);
    await tap(find.text('shared source'));
    final saved = recipe();
    // The command yields to the event loop between steps. Run this independent
    // replay on a real clock, outside the widget test's simulated timers.
    final result = await tester.runAsync(() => researchCommand(shelf, {'recipe': saved}));
    final rows = (result!['tables'] as Map<String, List<Json>>)['reuse']!;
    expect(rows.single['status'], 'shared_source');
    expect(rows.single['target_id'], 'later');
    expect(rows.single['source_id'], 'earlier');
    expect(tester.takeException(), isNull);
  });

  testWidgets('background study jobs share job ID with CLI, show progress and reopen via dialog', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1200, 1700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shelf = await shelfWith([_text('later'), _text('earlier')]);
    final pack = await shelf.open('later');
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: StatisticsPage(pack: pack)),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip('Research recipes'));
    await tap(find.byKey(const ValueKey('research-run-bg')));

    // Background job status card appears with deterministic study- ID and completed status.
    expect(find.byKey(const ValueKey('research-bg-card')), findsOneWidget);
    expect(find.textContaining('study-'), findsWidgets);
    expect(find.textContaining('folio study-job --action=status --job_id=study-'), findsOneWidget);

    // Persisted in Shelf's cross-platform StudyJobStore and visible via Background jobs dialog.
    final savedJobs = await tester.runAsync(() => shelf.studyJobStore.listJobs());
    expect(savedJobs, hasLength(1));
    expect(savedJobs!.single.status, StudyJobStatus.completed);

    await tap(find.byKey(const ValueKey('research-jobs-btn')));
    expect(find.text('Background study jobs'), findsOneWidget);
    expect(find.textContaining(savedJobs.single.jobId), findsWidgets);
    expect(find.text('Open result'), findsOneWidget);
    await tap(find.text('Open result'));
    expect(find.text('Background study jobs'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ResearchPage builds, runs, and replays graph_search and graph_aggregate steps', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1200, 1700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shelf = await shelfWith([_text('later')]);
    final pack = await shelf.open('later');
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: StatisticsPage(pack: pack)),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip('Research recipes'));
    final editor = find.byKey(const ValueKey('research-editor'));
    String recipe() => tester.widget<TextField>(editor).controller!.text;

    // Select Graph search and add a step with feature projection.
    await tap(find.text('Feature counts'));
    await tap(find.text('Graph search').last);
    await tester.enterText(find.byKey(const ValueKey('research-graph-query')), 'word pos=VERB');
    await tester.enterText(find.byKey(const ValueKey('research-graph-features')), 'pos');
    await tester.pumpAndSettle();
    await tap(find.text('Add step'));
    expect(recipe(), contains('"op": "graph_search"'));
    expect(recipe(), contains('"query": "word pos=VERB"'));
    expect(recipe(), contains('"pos"'));

    // Select Graph counts and add a step grouped by pos.
    await tap(find.text('Graph search'));
    await tap(find.text('Graph counts').last);
    await tester.enterText(find.byKey(const ValueKey('research-graph-query')), 'word');
    await tester.pumpAndSettle();
    await tap(find.text('Add step'));
    expect(recipe(), contains('"op": "graph_aggregate"'));
    expect(recipe(), contains('"group_by": "pos"'));

    // Run recipe in UI and verify graph_aggregate counts render and CLI replay matches.
    await tap(find.text('Run recipe'));
    expect(find.text('NOUN'), findsOneWidget);
    expect(find.text('VERB'), findsOneWidget);

    final saved = recipe();
    final replay = await tester.runAsync(() => researchCommand(shelf, {'recipe': saved}));
    final tables = replay!['tables'] as Map<String, List<Json>>;
    expect(tables['graph_search'], hasLength(1));
    expect(tables['graph_search']!.single['text'], 'creavit');
    expect(tables['graph_search']!.single['pos'], 'VERB');
    expect(tables['graph_aggregate'], hasLength(2));
    expect(tester.takeException(), isNull);
  });
}
