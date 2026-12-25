import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

/// Writes its name before every text.
class _Backend implements ExpansionBackend {
  _Backend(this.credit, {this.failsAfter});

  @override
  final String credit;
  final int? failsAfter;
  final asked = <String>[];

  @override
  Future<List<String>> expandPassages(Pack source, List<int> passages, ExpansionMode mode) async {
    if (failsAfter case final most? when asked.length >= most) throw UserError('No more');
    asked.addAll([for (final p in passages) source.refs[p]]);
    return [for (final p in passages) '$credit ${mode.name} ${source.passageText(p)}'];
  }
}

class _Recognizer implements HtrLineRecognizer {
  final crops = <HtrCropMode>[];

  @override
  String get recognizerName => 'tridis';

  @override
  Future<List<HtrLine>> recognizeLines(
    Uint8List imageBytes,
    List<HtrLine> lines, {
    HtrCropMode cropMode = HtrCropMode.band,
  }) async {
    crops.add(cropMode);
    return [for (final l in lines) l.withReading(text: utf8.decode(imageBytes), confidence: 0.9)];
  }
}

void main() {
  late FolderLibrary library;

  setUp(() {
    final folder = Directory.systemTemp.createTempSync('folio_expand_');
    addTearDown(() => folder.deleteSync(recursive: true));
    library = FolderLibrary(folder);
  });

  void save(String id, Map<String, String> passages, {bool pages = false}) {
    final pack = PackBuilder(
      PackInfo(
        id: id,
        title: id,
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Archive',
        source: 'test',
      ),
    );
    var page = '';
    for (final MapEntry(key: ref, value: text) in passages.entries) {
      final folio = ref.split('.').first;
      if (pages && page != (page = folio)) {
        pack.annotations.add(Annotation('page', pack.tokenCount, pack.tokenCount, {'n': folio}));
      }
      pack.passage(ref);
      for (final word in text.split(' ')) {
        pack.token(word, after: ' ');
      }
    }
    library.save(id, pack.build());
  }

  /// Folios with two lines each, and a leaf in two columns.
  const codex = {
    '1r.1': 'uerbum unum',
    '1r.2': 'uerbum duo',
    '1v.1': 'uerbum tria',
    '2r.1': 'uerbum quattuor',
    '10r.1': 'uerbum decem',
    '12ra.1': 'uerbum duodecim',
    '12rb.1': 'uerbum ultimum',
  };

  Future<Map<String, String>> read(String id) async {
    final pack = await library.open(id);
    return {for (var p = 0; p < pack.passageCount; p++) pack.refs[p]: pack.passageText(p).trim()};
  }

  Map<String, Object?> state(ExpansionSummary summary) =>
      (jsonDecode(File(summary.statePath).readAsStringSync()) as Map)['passages']
          as Map<String, Object?>;

  test('some folios leave the others as they are', () async {
    save('cod', codex);
    await expandManuscript(library, sourceId: 'cod', backend: _Backend('A'));
    for (final redo in ExpandRedoMode.values) {
      final backend = _Backend('A');
      final summary = await expandManuscript(
        library,
        sourceId: 'cod',
        backend: backend,
        folioFilter: '1r',
        redo: redo,
      );
      expect(backend.asked, redo == ExpandRedoMode.all ? ['1r.1', '1r.2'] : isEmpty);
      expect(summary.passagesTotal, 2);
      expect(state(summary).keys, codex.keys);
      expect((await read('cod-expanded')).keys, codex.keys);
    }
  });

  test('a manuscript can grow folio by folio, in its own order', () async {
    save('cod', codex, pages: true);
    for (final folios in ['2r', '1r']) {
      await expandManuscript(library, sourceId: 'cod', backend: _Backend('A'), folioFilter: folios);
    }
    expect((await read('cod-expanded')).keys, ['1r.1', '1r.2', '2r.1']);
    final pack = await library.open('cod-expanded');
    expect([for (var p = 0; p < 3; p++) pack.page(pack.start(p))], ['1r', '1r', '2r']);
  });

  test('folios are chosen as in folio transcribe', () async {
    save('cod', codex);
    Future<List<String>> chosen(String folios) async {
      final backend = _Backend('A');
      await expandManuscript(
        library,
        sourceId: 'cod',
        backend: backend,
        folioFilter: folios,
        redo: ExpandRedoMode.all,
      );
      return backend.asked;
    }

    expect(await chosen('1r-2r, 12r'), ['1r.1', '1r.2', '1v.1', '2r.1', '12ra.1', '12rb.1']);
    expect(await chosen('10R'), ['10r.1']);
    // A position, as no folio has this name.
    expect(await chosen('1'), ['1r.1', '1r.2']);
    expect(await chosen(' '), codex.keys);
    await expectLater(
      chosen('1r,99r'),
      throwsA(isA<UserError>().having((e) => e.message, 'message', 'No folio fits "99r"')),
    );
  });

  test('another model or mode expands again and gets the credit', () async {
    save('cod', codex);
    await expandManuscript(library, sourceId: 'cod', backend: _Backend('A'));
    final b = _Backend('B');
    await expandManuscript(library, sourceId: 'cod', backend: b, folioFilter: '1r');
    expect(b.asked, ['1r.1', '1r.2']);
    var texts = await read('cod-expanded');
    expect(texts['1r.1'], 'B expand uerbum unum');
    expect(texts['1v.1'], 'A expand uerbum tria');
    var info = (await library.open('cod-expanded')).info;
    expect(info.attribution, 'Archive; expand: B; expand: A');

    await expandManuscript(library, sourceId: 'cod', backend: b);
    expect(b.asked, codex.keys);
    info = (await library.open('cod-expanded')).info;
    expect(info.attribution, 'Archive; expand: B');

    await expandManuscript(
      library,
      sourceId: 'cod',
      backend: b,
      outputId: 'cod-expanded',
      mode: ExpansionMode.normalize,
    );
    texts = await read('cod-expanded');
    expect(texts['1v.1'], 'B normalize uerbum tria');
    info = (await library.open('cod-expanded')).info;
    expect(info.edition, 'Normalised reading (derived from cod, unverified)');
  });

  test('a corrected source is expanded again, and marked until then', () async {
    save('cod', codex);
    await expandManuscript(library, sourceId: 'cod', backend: _Backend('A'));
    save('cod', {...codex, '1r.1': 'uerbum emendatum', '2r.1': 'uerbum nouum'});
    final backend = _Backend('A');
    final summary = await expandManuscript(
      library,
      sourceId: 'cod',
      backend: backend,
      folioFilter: '1r',
    );
    expect(backend.asked, ['1r.1']);
    expect((await read('cod-expanded'))['1r.1'], 'A expand uerbum emendatum');
    expect(summary.doubtfulPassages, 1);
    final pack = await library.open('cod-expanded');
    final doubt = pack.annotations.singleWhere((a) => a.type == 'doubt');
    expect(pack.refs[pack.passageOf(doubt.start)], '2r.1');
    expect(doubt.data['why'], 'outdated');
    expect(doubt.data['reason'], 'the original has been changed since');
  });

  test('another model redoes doubtful passages only', () async {
    save('cod', {'1r.1': 'uerbum unum', '1r.2': 'a a a a a a a a a a a a a a a a a a a a'});
    await expandManuscript(library, sourceId: 'cod', backend: _Backend('A'));
    final b = _Backend('B');
    await expandManuscript(library, sourceId: 'cod', backend: b, redo: ExpandRedoMode.doubtful);
    expect(b.asked, ['1r.2']);
    expect((await read('cod-expanded'))['1r.1'], 'A expand uerbum unum');
  });

  test('an interrupted run with another model goes on where it stopped', () async {
    save('cod', {for (var i = 1; i <= 30; i++) '1r.$i': 'uerbum $i'});
    await expandManuscript(library, sourceId: 'cod', backend: _Backend('A'));
    await expectLater(
      expandManuscript(library, sourceId: 'cod', backend: _Backend('B', failsAfter: 24)),
      throwsA(isA<UserError>()),
    );
    final b = _Backend('B');
    await expandManuscript(library, sourceId: 'cod', backend: b);
    expect(b.asked, [for (var i = 25; i <= 30; i++) '1r.$i']);
  });

  test('a state of an older version is not paid for twice', () async {
    save('cod', {'1r.1': 'uerbum unum'});
    final summary = await expandManuscript(library, sourceId: 'cod', backend: _Backend('A'));
    File(summary.statePath).writeAsStringSync(
      jsonEncode({
        'source_id': 'cod',
        'output_id': 'cod-expanded',
        'mode': 'expand',
        'credit': 'A',
        'passages': {
          '1r.1': {'text': 'Verbum unum'},
        },
      }),
    );
    final a = _Backend('A'), b = _Backend('B');
    await expandManuscript(library, sourceId: 'cod', backend: a);
    expect(a.asked, isEmpty);
    expect((await read('cod-expanded'))['1r.1'], 'Verbum unum');
    await expandManuscript(library, sourceId: 'cod', backend: b);
    expect(b.asked, ['1r.1']);
  });

  test('never overwrites a text that was not expanded from this one', () async {
    save('cod', codex);
    save('other', {'1r.1': 'aliud'});
    save('kjv', {'GEN.1.1': 'In the beginning'});
    final backend = _Backend('A');
    Future<void> expand(String source, String id) =>
        expandManuscript(library, sourceId: source, backend: backend, outputId: id);
    final refused = throwsA(
      isA<UserError>().having((e) => e.message, 'message', contains('Choose another --id')),
    );

    await expectLater(expand('cod', 'kjv'), refused);
    expect(backend.asked, isEmpty);
    expect((await read('kjv')), {'GEN.1.1': 'In the beginning'});

    await expand('cod', 'mine');
    await expand('cod', 'mine');
    await expectLater(expand('other', 'mine'), refused);
    // The state it left behind belongs to the first text.
    File('${library.folder.path}/mine.folio').deleteSync();
    await expand('other', 'mine');
    expect(await read('mine'), {'1r.1': 'A expand aliud'});
  });

  test('a recogniser with another crop reads again', () async {
    final image = File('${library.folder.path}/1r.png')..writeAsStringSync('lectio');
    final pack = PackBuilder(
      PackInfo(
        id: 'cod',
        title: 'cod',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Archive',
        source: 'test',
      ),
    );
    pack.annotations.add(Annotation('page', 0, 0, {'n': '1r', 'image': image.path}));
    pack
      ..passage('1r.1')
      ..token('lcio');
    pack.annotations.add(Annotation('line', 0, 1, {'bbox': '1,1,50,10'}));
    library.save('cod', pack.build());

    final recognizer = _Recognizer();
    for (final crop in [HtrCropMode.band, HtrCropMode.band, HtrCropMode.polygonMask]) {
      await expandManuscript(
        library,
        sourceId: 'cod',
        backend: HtrExpansionBackend(recognizer, cropMode: crop),
      );
    }
    expect(recognizer.crops, [HtrCropMode.band, HtrCropMode.polygonMask]);
    expect(await read('cod-expanded'), {'1r.1': 'lectio'});
  });
}
