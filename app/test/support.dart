import 'dart:convert';
import 'dart:typed_data';

import 'package:crispfolio/data/build.dart';
import 'package:crispfolio/data/secrets.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/parts/interlinear_text.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:material_ui/material_ui.dart';

PackInfo info(String id, String language, String references) => PackInfo(
  id: id,
  title: 'Title of $id',
  language: language,
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Credit of $id',
  source: 'none',
  references: references,
);

const head = 'ref\ttext\tafter\tlemma\tstrong\tmorph\tgloss';

ImportResult greek() => importMacula([
  head,
  'JHN 1:1!1\tἘν\t \tἐν\t1722\tPREP\tIn',
  'JHN 1:1!2\tἀρχῇ\t \tἀρχή\t746\tN-DSF\tbeginning',
  for (var v = 2; v < 80; v++) 'JHN 1:$v!1\tλόγος\t.\tλόγος\t3056\tN-NSM\tword',
  'JHN 2:1!1\tγάμος\t.\tγάμος\t1062\tN-NSM\twedding',
], info('gnt', 'grc', 'bible'));

ImportResult latin() => importMacula([
  head,
  'JHN 1:1!1\tprincipio\t.\tprincipium\t\t\t',
], info('vulgate', 'la', 'bible'));

ImportResult lexicon() => importStepLexicon(
  'G0746\tG0746 =\tG0746\tἀρχή\tarchē\tG:N-F\tbeginning\torigin, first cause',
  info('lex', 'grc', 'lexicon'),
);

Future<Shelf> shelfWith(
  List<ImportResult> texts, {
  FakeModels? models,
  bool forStore = storeBuild,
  Storage? storage,
  SecretStore? secrets,
  Linker? linker,
  Future<LatinToArabic> Function()? arabicReader,
}) async {
  final shelf = Shelf(
    storage ?? MemoryStorage(),
    forStore: forStore,
    secrets: secrets ?? MemorySecretStore(),
    arabicReader: arabicReader,
    // The clock of a widget test does not reach into an isolate.
    openModels: (_) => models ?? FakeModels(),
    addTo: (job, {cancel}) async {
      cancel?.throwIfCancelled();
      return addNow(job);
    },
    downloader: (ticket, onBytes, {cancel}) async {
      cancel?.throwIfCancelled();
      return (
        bytes: importForms(entryOf(ticket).info(), const [
          '1\tverba\tverbum\tNOUN\t_',
        ]).pack.build(),
        warnings: const <String, int>{},
      );
    },
    linker:
        linker ??
        (job, onProgress, {cancel}) async {
          cancel?.throwIfCancelled();
          final links = startLinking(job)..run().forEach(onProgress);
          cancel?.throwIfCancelled();
          return links.pack;
        },
  );
  await shelf.load();
  for (final t in texts) {
    await shelf.add(t.pack.build());
  }
  return shelf;
}

/// Chooses [entry] in the menu of the reader.
Future<void> chooseInMenu(WidgetTester tester, String entry) async {
  await tester.tap(find.byTooltip('Menu'));
  await tester.pumpAndSettle();
  final item = find.text(entry).last;
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

/// A model that says "Wort" for every word.
class FakeModels implements ModelStore, Translator, Encoder {
  final _here = <String>{};

  @override
  bool canHold(LocalModel model) => model.native == null;

  @override
  Future<Set<String>> installed() async => {..._here};

  @override
  Future<void> get(
    LocalModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    onProgress(0.5);
    _here.add(model.id);
  }

  @override
  Future<void> remove(String id) async => _here.remove(id);

  @override
  Future<Translator> open(String id) async => this;

  @override
  Future<Encoder> openEncoder(String id) async => this;

  @override
  Future<Uint8List> analyse(
    Uint8List text,
    AnalysisModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    onProgress(0.5);
    final work = TextAnalysis(text, model.credit), count = work.text.tokenCount;
    if (model.names) {
      final words = work.text.layer('text')!;
      return work.build([
        {
          nameLayer: [
            for (var t = 0; t < count; t++)
              switch (words.value(t)) {
                'Παῦλος' => 'person',
                'Ἀθήνας' => 'place',
                _ => '',
              },
          ],
        },
      ]);
    }
    return work.build([
      {
        'lemma': List.filled(count, 'arma'),
        'pos': List.filled(count, 'noun'),
        'morph': List.filled(count, 'Case=Nom|Number=Plur'),
        'head': ['', for (var i = 1; i < count; i++) '0'],
        'relation': List.filled(count, 'nsubj'),
      },
    ]);
  }

  @override
  Future<Json> predictPassage(CrispNlpModel model, String text, CancellationToken cancel) async {
    cancel.throwIfCancelled();
    return {
      'text': text,
      'tokens': [
        {
          'start': 0,
          'end': utf8.encode(text).length,
          'text': text,
          'pos': 'NOUN',
          'dep': 'root',
          'head': 0,
          'segments': <String>[],
        },
      ],
    };
  }

  @override
  bool get linksFast => false;

  Future<HtrPageResult> Function(Uint8List imageBytes, List<HtrLine>? lines)? onLocalOcr;

  @override
  bool get supportsLocalOcr => onLocalOcr != null;

  @override
  Future<HtrPageResult> ocrImage(
    Uint8List imageBytes, {
    required String recognizerPath,
    String segmenterPath = '',
    String layoutPath = '',
    HtrRecognizerKind kind = HtrRecognizerKind.auto,
    List<HtrLine>? lines,
  }) async {
    if (onLocalOcr case final fn?) return fn(imageBytes, lines);
    throw UserError('Local CrispEmbed OCR is not configured in this test.');
  }

  /// Reads every word as if it were "كَتَبَ".
  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) async => [
    for (final t in texts) [for (final _ in wordPattern.allMatches(t)) Reading('كَتَبَ', 0.95)],
  ];

  @override
  Future<SentencePieces?> pieces(LinkJob job) async => piecesNow(job);

  /// The first words belong together, and the last.
  @override
  Future<Uint8List> link(
    LinkJob job,
    WordLinkModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) async {
    cancel?.throwIfCancelled();
    onProgress(0.5);
    final links = startLinking(job)..learn().forEach((_) {});
    links.finish(model, [
      for (final (:source, :target) in links.sentences)
        Float32List(source.words.length * target.words.length)
          ..first = 1
          ..last = 1,
    ]);
    return links.pack;
  }

  static const _numbers = ['unum|eins', 'duo|zwei', 'tres|drei', 'quattuor|vier', 'quinque|fünf'];

  /// Light and its opposite, and numbers, in two languages.
  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final t in texts) {
      final light = RegExp('lux|lumen|Licht').hasMatch(t);
      yield Float32List.fromList([
        light ? 0.8 : 0,
        light ? 0 : 0.8,
        0.6,
        for (final n in _numbers) RegExp(n).allMatches(t).length.toDouble(),
      ]);
    }
  }

  @override
  Stream<Rendering> translate(List<String> sentences, {String? source, String? target}) async* {
    for (final s in sentences) {
      final count = s.split(' ').length;
      yield (
        text: List.filled(count, 'Wort').join(' '),
        links: [for (var i = 0; i < count; i++) (source: i, weight: 0.9)],
      );
    }
  }
}

Future<void> show(
  WidgetTester tester,
  Shelf shelf,
  Size size, {
  String? route,
  AssetBundle? assets,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final app = FolioApp(shelf: shelf, initialRoute: route);
  await tester.pumpWidget(assets == null ? app : DefaultAssetBundle(bundle: assets, child: app));
  await tester.pumpAndSettle();
}

/// Scroll before tapping controls that can fall below the fold on a phone.
Future<void> tapVisible(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Taps [word] where it is drawn.
Future<void> tapWord(WidgetTester tester, String word) async {
  final text = find.byWidgetPredicate(
    (w) => w is PassageText && w.pack.text(w.from, w.to).contains(word),
  );
  final paragraph = find.descendant(of: text.first, matching: find.byType(RichText)).first;
  await tester.tapOnText(find.textRange.ofSubstring(word, descendentOf: paragraph));
  await tester.pumpAndSettle();
}

/// Measure the visible line in either the canvas or accessible widget tree.
/// Scope both searches to the reader so matching words in study tools do not count.
List<Rect> interlinearRects(WidgetTester tester, String text) {
  final rows = find.byType(InterlinearText);
  final labels = find.descendant(of: rows, matching: find.text(text, findRichText: true));
  return [
    for (final row in rows.evaluate()) ...InterlinearText.lineRectsOf(row, text),
    for (final box in tester.renderObjectList<RenderBox>(labels))
      box.localToGlobal(Offset.zero) & box.size,
  ];
}

/// Tap a visible line, including transliterations and translations.
Future<void> tapInterlinear(WidgetTester tester, String text, {int index = 0}) async {
  final rects = interlinearRects(tester, text);
  expect(rects.length, greaterThan(index), reason: 'No interlinear line "$text" at index $index');
  await tester.tapAt(rects[index].center);
  await tester.pumpAndSettle();
}

const phone = Size(390, 844), desktop = Size(1280, 850);

/// Takes [option] from the menu that is called [menu].
Future<void> choose(WidgetTester tester, String menu, String option) async {
  await tester.ensureVisible(find.byTooltip(menu));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip(menu));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(MenuItemButton, option));
  await tester.pumpAndSettle();
}

Future<void> selectStudyTask(WidgetTester tester, String label) async {
  final menu = find.byKey(const ValueKey('study-filter'));
  await tester.ensureVisible(menu);
  await tester.pumpAndSettle();
  await tester.tap(menu);
  await tester.pumpAndSettle();
  await tester.tap(
    find.ancestor(of: find.text(label), matching: find.bySubtype<CheckedPopupMenuItem<Object?>>()),
  );
}
