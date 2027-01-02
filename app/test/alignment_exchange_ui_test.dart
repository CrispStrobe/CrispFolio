import 'dart:convert';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/export_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

PackBuilder _builder(
  String id,
  String language,
  List<(String ref, List<String> words)> passages, {
  Map<String, List<String>> layers = const {},
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: 'Title $id',
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Fixture',
      source: 'fixture',
      references: 'bible',
    ),
  );
  for (final (ref, words) in passages) {
    b.passage(ref);
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 == words.length ? '' : ' ');
    }
  }
  for (final MapEntry(:key, :value) in layers.entries) {
    b.layer(key, value);
  }
  return b;
}

void main() {
  testWidgets(
    'EVD-02: ExportPage exports alignments, recovers reader edits after reinstall, and respects conflict policy',
    (tester) async {
      final srcBuilder = _builder('src-grc', 'grc', [
        ('JHN.1.1', ['Ἐν', 'ἀρχῇ', 'ἦν', 'λόγος']),
      ]);
      final tgtWithEdits = _builder(
        'tgt-en',
        'en',
        [
          ('JHN.1.1', ['Initially', 'was', 'indeed', 'Word']),
        ],
        layers: {
          linkLayer('src-grc'): ['2', '3', '3?', '4'],
          correctedLinkLayer('src-grc'): ['1 2', '', '0', ''],
        },
      );

      final shelf = await shelfWith([ImportResult(srcBuilder), ImportResult(tgtWithEdits)]);
      addTearDown(shelf.dispose);

      // 1. Export alignment exchange JSON from ExportPage UI.
      String? savedName;
      String? exportedJson;
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: ExportPage(
              shelf.packById('src-grc')!,
              onSaveFile: (name, bytes, {from}) async {
                savedName = name;
                exportedJson = utf8.decode(bytes);
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select companion pack 'Title tgt-en'.
      await tester.tap(find.text('Title tgt-en'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Export alignment (JSON)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Export alignment (JSON)'));
      await tester.pumpAndSettle();

      expect(savedName, isNotNull);
      expect(savedName, endsWith('.alignment.json'));
      expect(exportedJson, isNotNull);
      final parsed = AlignmentExchangeDocument.decodeJson(exportedJson!);
      expect(parsed.provenance.sourceEditionId, 'src-grc');
      expect(parsed.provenance.targetEditionId, 'tgt-en');
      expect(parsed.units.where((u) => u.editedByReader), hasLength(2));

      // 2. Simulate reinstall of target pack (no correctedLinkLayer) and import via ExportPage UI.
      final freshTarget = _builder(
        'tgt-en',
        'en',
        [
          ('JHN.1.1', ['Initially', 'was', 'indeed', 'Word']),
        ],
        layers: {
          linkLayer('src-grc'): ['2', '3', '3?', '4'],
        },
      );
      final reinstalledShelf = await shelfWith([
        ImportResult(srcBuilder),
        ImportResult(freshTarget),
      ]);
      addTearDown(reinstalledShelf.dispose);

      await tester.pumpWidget(
        ShelfScope(
          shelf: reinstalledShelf,
          child: MaterialApp(
            home: ExportPage(
              reinstalledShelf.packById('src-grc')!,
              key: const ValueKey('reinstalled'),
              pickAlignmentJson: () async => exportedJson,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Import alignment (JSON)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Import alignment (JSON)'));
      await tester.pumpAndSettle();

      // Reader edits ('1 2' multiword and '0' unaligned) are restored onto the reinstalled pack.
      final restoredPack = await reinstalledShelf.open('tgt-en');
      final restoredLayer = restoredPack.layer(correctedLinkLayer('src-grc'))!;
      expect(
        [for (var t = 0; t < restoredPack.tokenCount; t++) restoredLayer.value(t)],
        ['1 2', '', '0', ''],
      );

      // 3. Conflict resolution: incoming edit conflicts with local reader edit on token 0.
      final conflictingIncoming = AlignmentExchangeDocument(
        provenance: parsed.provenance,
        units: [
          const AlignmentUnit(
            id: 'c1',
            granularity: AlignmentGranularity.word,
            sourceSpans: [AlignmentSpan(ref: 'JHN.1.1', startToken: 3, endToken: 4, text: 'λόγος')],
            targetSpans: [
              AlignmentSpan(ref: 'JHN.1.1', startToken: 0, endToken: 1, text: 'Initially'),
            ],
            origin: AlignmentLinkOrigin.reviewed,
            editedByReader: true,
          ),
        ],
      ).encodeJson(pretty: true);

      // Default policy keeps local reader edit ('1 2') and reports 1 conflict.
      final keptLocal = await reinstalledShelf.importAlignmentExchange(
        conflictingIncoming,
        policy: AlignmentConflictResolution.keepReaderEdits,
      );
      expect(keptLocal.conflicts, hasLength(1));
      expect(keptLocal.conflicts.single.kept, 'local');
      final afterKeepLocal = await reinstalledShelf.open('tgt-en');
      expect(afterKeepLocal.layer(correctedLinkLayer('src-grc'))!.value(0), '1 2');

      // Switching policy to keepIncoming overwrites token 0 with incoming source ('4').
      final keptIncoming = await reinstalledShelf.importAlignmentExchange(
        conflictingIncoming,
        policy: AlignmentConflictResolution.keepIncoming,
      );
      expect(keptIncoming.conflicts, hasLength(1));
      expect(keptIncoming.conflicts.single.kept, 'incoming');
      final afterKeepIncoming = await reinstalledShelf.open('tgt-en');
      expect(afterKeepIncoming.layer(correctedLinkLayer('src-grc'))!.value(0), '4');
      expect(tester.takeException(), isNull);
    },
  );
}
