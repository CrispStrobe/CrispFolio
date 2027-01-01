import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/benchmark_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('STUDY-01: BenchmarkPage runs shared suite, shows disclosure, parity, and exports', (
    tester,
  ) async {
    final shelf = await shelfWith(const []);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(home: BenchmarkPage(includeTimings: true)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('bench-disclosure-banner')), findsOneWidget);
    expect(find.textContaining('syntheticRegression'), findsOneWidget);
    expect(find.byKey(const ValueKey('bench-summary-chip')), findsOneWidget);
    expect(find.textContaining('0 failed'), findsOneWidget);
    expect(find.byKey(const ValueKey('bench-copy-failures')), findsOneWidget);
    expect(find.byKey(const ValueKey('bench-copy-csv')), findsOneWidget);
    expect(find.byKey(const ValueKey('bench-copy-md')), findsOneWidget);
    expect(find.text('Expected vs. Observed Parity'), findsOneWidget);
    expect(find.textContaining('cqp_case_agreement'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('STUDY-08: Reader opens the published manifest and exports matching failures', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1200, 1700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final root = Directory.current.path.endsWith('app')
        ? Directory.current.parent
        : Directory.current;
    final path = '${root.path}/docs/benchmarks/study_benchmark_v1.json';
    var raw = File(path).readAsStringSync();
    final shelf = await shelfWith(const []);
    for (final name in ['target', 'reference']) {
      await shelf.add(
        parseConllu(
          File('${root.path}/docs/research/$name.conllu').readAsStringSync(),
          PackInfo(
            id: 'lab-$name',
            title: 'Demo $name',
            language: 'la',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'CrispFolio example',
            source: 'docs/research/$name.conllu',
          ),
        ).build(),
      );
    }
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map<String, Object?>)['text'] as String;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: BenchmarkPage(
            includeTimings: false,
            selectManifest: () async => (path: path, json: raw),
          ),
        ),
      ),
    );
    Future<void> tap(String key) async {
      final finder = find.byKey(ValueKey(key));
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> compareJson() async {
      await tap('bench-copy-json');
      final gui = jsonDecode(copied!) as Map<String, Object?>;
      final command = commands.firstWhere((c) => c.name == 'study-benchmark');
      final cli = await command(shelf, {'manifest': raw, 'manifest_path': path, 'format': 'json'});
      expect(gui['assertions'], cli['assertions']);
      expect(gui['summary'], cli['summary']);
      expect(gui['reproducible_command'], cli['reproducible_command']);
    }

    await tester.pumpAndSettle();
    await tap('bench-open-manifest');
    expect(find.textContaining('6/6 passed'), findsOneWidget);
    expect(find.textContaining('legitimate_zero'), findsWidgets);
    expect(find.textContaining('latin_starter_reuse_A1_R1'), findsOneWidget);
    expect(find.textContaining('latin_starter_no_reuse_B1_R1'), findsOneWidget);
    await compareJson();

    raw = raw.replaceFirst('"expected_hits": 3', '"expected_hits": 4');
    await tap('bench-open-manifest');
    expect(find.textContaining('5/6 passed'), findsOneWidget);
    expect(find.textContaining('failed_comparison'), findsOneWidget);
    expect(find.textContaining('expected 4.000 · observed 3.000'), findsOneWidget);
    await compareJson();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'STUDY-14: BenchmarkPage compares two runs and exports sanitized diff without private notes',
    (tester) async {
      final shelf = await shelfWith(const []);
      final baselineMap = runBuiltinStudyBenchmark(includeTimings: false, seed: 42).toJson();
      final assertions = (baselineMap['assertions'] as List).cast<Map<String, Object?>>();
      // Make baseline fail case 0 so current run shows 1 improvement, and inject private note & text.
      assertions.first['passed'] = false;
      assertions.first['status'] = 'fail';
      assertions.first['observed'] = 0;
      assertions.first['note'] = 'SENSITIVE_PRIVATE_NOTE_GUI';
      assertions.first['sample_text'] = 'RESTRICTED_TEXT_GUI';

      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<String, Object?>)['text'] as String;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: BenchmarkPage(
              includeTimings: false,
              selectBaselineRun: () async =>
                  (path: 'baseline-v1.json', json: jsonEncode(baselineMap)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('bench-compare-runs')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('bench-diff-card')), findsOneWidget);
      expect(find.textContaining('1 improved'), findsOneWidget);
      expect(find.textContaining('0 regressed'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('bench-diff-copy-md')));
      await tester.pumpAndSettle();
      expect(copied, isNotNull);
      expect(copied, contains('improved'));
      expect(copied, isNot(contains('SENSITIVE_PRIVATE_NOTE_GUI')));
      expect(copied, isNot(contains('RESTRICTED_TEXT_GUI')));
      expect(tester.takeException(), isNull);
    },
  );
}
