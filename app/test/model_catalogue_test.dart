import 'dart:convert';

import 'package:crispfolio/data/build.dart' show StoredModelFiles;
import 'package:crispfolio/data/model_catalogue.dart';
import 'package:crispfolio/data/ocr_weights.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/model_catalogue_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart' show knownOcrModels;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

class _CatalogueModels extends FakeModels {
  bool offline = true;

  @override
  bool canHold(LocalModel model) => model is! CrispNlpModel && super.canHold(model);

  @override
  Future<void> get(
    LocalModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) async {
    if (offline) throw UserError('Offline test');
    await super.get(model, onProgress, cancel: cancel);
  }
}

class _LeftoverWeights extends _CatalogueModels implements StoredModelFiles {
  @override
  final storedFiles = {'nlp-ar-v3-continued'};

  @override
  Future<void> remove(String id) async => storedFiles.remove(id);
}

void main() {
  testWidgets('a file with a missing runtime is removable but cannot be used', (tester) async {
    final shelf = Shelf(MemoryStorage(), openModels: (_) => _LeftoverWeights());
    addTearDown(shelf.dispose);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(home: ModelCataloguePage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('model-catalogue-search')),
      'nlp-ar-v3-continued',
    );
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);
    expect(find.textContaining('Requires the CrispNLP helper'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(shelf.storedModels, isEmpty);
    expect(find.text('Remove'), findsNothing);
  });

  test('inventory includes the reader registries and native OCR choices', () {
    final entries = {for (final entry in modelCatalogue) entry.id: entry};
    expect(entries, hasLength(modelCatalogue.length));
    expect(Uri.parse(entries['qari-ocr-2b']!.source).host, 'huggingface.co');
    expect(
      modelCatalogue.map((entry) => entry.local).whereType<LocalModel>(),
      unorderedEquals(allModels),
    );
    expect(
      modelCatalogue.map((entry) => entry.weight).whereType<OcrWeight>(),
      unorderedEquals(ocrWeights),
    );
    for (final model in knownOcrModels) {
      expect(
        entries.keys.any((id) => id == model.id || id.startsWith('${model.id}-')),
        isTrue,
        reason: model.id,
      );
    }
    for (final language in ['ar', 'grc', 'he', 'fa', 'la', 'hbo']) {
      for (final model in crispNlpOptions(language)) {
        expect(entries[model.id]!.tasks, contains(ModelTask.passagePrediction));
        expect(entries[model.id]!.languages, contains(language));
      }
    }
    expect(entries['arabic-word-rules']!.delivery, ModelDelivery.builtIn);
    expect(entries['statistical']!.alignment, AlignmentKind.statistical);
    expect(entries['meaning']!.alignment, AlignmentKind.neural);
    expect(entries['links']!.alignment, AlignmentKind.supervised);
    expect(entries['links-awesome']!.toJson()['experimentalOutsidePairs'], isTrue);
    expect(entries['links-awesome']!.evidence, contains('72 held-out XL-WA sentence pairs'));
    expect(entries['links-awesome']!.evidenceSource, contains('ALIGNMENT_BENCHMARKS.md'));
    expect(entries['links-awesome']!.pairs, isNot(contains(('en', 'es'))));
    expect(entries['links']!.pairs, contains(('en', 'grc')));
    expect(entries['links']!.pairs, isNot(contains(('la', 'la'))));
    expect(entries['arabic-german']!.pairs, {('ar', 'de')});
    expect(entries['many-languages']!.bibleOnly, contains('grc'));
    expect(() => jsonEncode([for (final entry in entries.values) entry.toJson()]), returnsNormally);
  });

  test('browser limits and required runtime gates appear in the inventory', () {
    final entries = {for (final entry in modelCatalogue) entry.id: entry};
    final neuralLinks = entries['links-ugarit']!.local!;
    expect(browserModelRequirement(neuralLinks, 1), BrowserModelRequirement.extraWorkers);
    expect(browserModelRequirement(neuralLinks, 2), isNull);
    expect(
      browserModelRequirement(entries['many-languages']!.local!, 2),
      BrowserModelRequirement.translationConversion,
    );
    expect(
      browserModelRequirement(entries['nlp-ar-v3-tafsir-encoder']!.local!, 2),
      BrowserModelRequirement.nativeHelper,
    );
    for (final id in [
      'nlp-grc-v3',
      'nlp-grc-v3-expanded',
      'nlp-la-v3',
      'nlp-la-v3-distilled',
      'nlp-ar-v3',
      'nlp-ar-v3-distilled',
      'nlp-ar-v3-continued',
    ]) {
      expect(browserModelRequirement(entries[id]!.local!, 1), isNull);
    }
    final platforms = entries['lector-2b-v1-q4_k']!.toJson()['platforms'] as Map;
    expect(platforms['web']['supported'], isFalse);
    expect(platforms['desktop']['startupGates'], contains('CRISPEMBED_QWEN35_QUANT'));
  });

  testWidgets('catalogue reports offline failure and can retry and remove a model', (tester) async {
    final models = _CatalogueModels();
    final shelf = Shelf(MemoryStorage(), openModels: (_) => models);
    addTearDown(shelf.dispose);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(home: ModelCataloguePage()),
      ),
    );
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('model-catalogue-search'));
    await tester.enterText(search, 'arabic-german');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('arabic-german')), findsOneWidget);
    expect(find.byKey(const ValueKey('arabic-english')), findsNothing);

    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    expect(find.text('Offline test'), findsOneWidget);
    expect(shelf.installedModels, isEmpty);

    models.offline = false;
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, contains('arabic-german'));
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);
    expect(find.text('Download'), findsOneWidget);
  });

  testWidgets('catalogue explains missing optional helpers and exposes metadata', (tester) async {
    final shelf = Shelf(MemoryStorage(), openModels: (_) => _CatalogueModels());
    addTearDown(shelf.dispose);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(home: ModelCataloguePage()),
      ),
    );
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('model-catalogue-search'));
    await tester.enterText(search, 'nlp-ar-v3-continued');
    await tester.pumpAndSettle();
    expect(find.textContaining('Requires the CrispNLP helper'), findsOneWidget);
    expect(find.text('Download'), findsNothing);
    await tester.tap(find.byTooltip('Technical metadata'));
    await tester.pumpAndSettle();
    expect(find.text('Licence'), findsWidgets);
    expect(find.text('Evaluation report'), findsOneWidget);
    expect(find.byTooltip('Source'), findsOneWidget);
  });
}
