import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

/// The native engine without the library: it reads the bytes as the text.
class _Engine extends NativeHtrEngine {
  _Engine({super.recognizerPrompt, super.recognizerKind})
    : super('library', segmenterModel: 'segmenter.gguf', recognizerModel: 'recognizer.gguf');

  int pages = 0, lines = 0;

  @override
  Future<HtrPageResult> transcribeImage(
    Uint8List imageBytes, {
    double baselineThreshold = 0.30,
    double regionThreshold = 0.50,
    HtrCropMode cropMode = HtrCropMode.band,
  }) async {
    pages++;
    return HtrPageResult(
      width: 1000,
      height: 1500,
      regions: const [],
      lines: [_line('${utf8.decode(imageBytes)} $recognizerPrompt', confidence: 0.5)],
    );
  }

  @override
  Future<List<HtrLine>> recognizeLines(
    Uint8List imageBytes,
    List<HtrLine> lines, {
    HtrCropMode cropMode = HtrCropMode.band,
  }) async {
    this.lines += lines.length;
    return [for (final l in lines) l.withReading(text: 'melius', confidence: 0.9)];
  }
}

HtrLine _line(
  String text, {
  double confidence = 0.9,
  int column = 0,
  String region = '',
  double y = 100,
}) => HtrLine(
  id: 'l$column-$y',
  type: 'default',
  regionId: region,
  column: column,
  baseline: const [],
  boundary: const [],
  bbox: [column * 500 + 10, y, column * 500 + 400, y + 30],
  score: 1,
  text: text,
  confidence: confidence,
);

PackInfo _info(String id) => PackInfo(
  id: id,
  title: id,
  language: 'la',
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Test',
  source: 'test',
);

FolioImageSource _source(String folio, {String? image, String content = 'textus'}) =>
    FolioImageSource(
      folio: folio,
      imageRef: image ?? 'https://x.org/$folio.jpg',
      loadBytes: () async => utf8.encode(content),
    );

void main() {
  late Directory folder;
  late FolderLibrary library;
  setUp(() {
    folder = Directory.systemTemp.createTempSync('folio_resume_');
    library = FolderLibrary(Directory('${folder.path}/shelf'));
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<TranscriptionSummary> run(
    NativeHtrEngine engine,
    List<FolioImageSource> sources, {
    HtrRedoMode redo = HtrRedoMode.nothing,
  }) => transcribeManuscript(
    library,
    sources: sources,
    engine: engine,
    info: _info('codex'),
    redo: redo,
  );

  test('another prompt or engine makes the pages anew', () async {
    await run(_Engine(recognizerPrompt: 'A'), [_source('1r')]);
    final same = _Engine(recognizerPrompt: 'A'), prompt = _Engine(recognizerPrompt: 'B');
    await run(same, [_source('1r')]);
    expect(same.pages, 0);
    await run(prompt, [_source('1r')]);
    expect(prompt.pages, 1);
    expect((await library.open('codex')).passageText(0), 'textus B');
    final kind = _Engine(recognizerPrompt: 'B', recognizerKind: HtrRecognizerKind.trocr);
    await run(kind, [_source('1r')]);
    expect(kind.pages, 1);
  });

  test('a scan replaced under the same name is read anew', () async {
    final scan = File('${folder.path}/1r.jpg')..writeAsStringSync('vetus');
    Future<List<FolioImageSource>> sources() async =>
        (await resolveFolioSources([scan.path])).sources;
    await run(_Engine(), await sources());
    final again = _Engine();
    await run(again, await sources());
    expect(again.pages, 0);
    for (final redo in [HtrRedoMode.nothing, HtrRedoMode.doubtful]) {
      scan.writeAsStringSync('novus textus ${redo.name}');
      final engine = _Engine();
      await run(engine, await sources(), redo: redo);
      expect(engine.pages, 1);
      expect((await library.open('codex')).passageText(0), 'novus textus ${redo.name}');
    }
  });

  test('pages stay when other folios are chosen', () async {
    final all = [
      for (final f in ['1r', '1v', '2r', '2v']) _source(f),
    ];
    await run(_Engine(), all.sublist(2));
    final engine = _Engine();
    final summary = await run(engine, all);
    expect((engine.pages, summary.foliosCached), (2, 2));
  });

  test('folios with the same name do not share their pages', () async {
    final engine = _Engine();
    await run(engine, [_source('1r', image: 'a.jpg'), _source('1r', image: 'b.jpg')]);
    expect(engine.pages, 2);
  });

  test('doubtful lines are not looked for in an image of another size', () async {
    FolioImageSource sized(int height) =>
        _source('1r', image: 'https://x.org/1r/full/,$height/0/default.jpg');
    await run(_Engine(), [sized(3000)]);
    final other = _Engine(), same = _Engine();
    await run(other, [sized(2000)], redo: HtrRedoMode.doubtful);
    expect((other.pages, other.lines), (1, 0));
    await run(same, [sized(2000)], redo: HtrRedoMode.doubtful);
    expect((same.pages, same.lines), (0, 1));
    expect((await library.open('codex')).passageText(0), 'melius');
  });

  test('folios without an image are named', () async {
    final manifest = File('${folder.path}/manifest.json')
      ..writeAsStringSync(
        jsonEncode({
          'items': [
            {
              'label': {
                'none': ['1r'],
              },
            },
            {
              'label': {
                'none': ['1v'],
              },
              'items': [
                {
                  'items': [
                    {
                      'body': {'id': 'https://x.org/1v.jpg'},
                    },
                  ],
                },
              ],
            },
          ],
        }),
      );
    final client = MockClient((_) async => http.Response('', 404));
    final resolved = await resolveFolioSources([manifest.path], client: client);
    expect(resolved.sources.map((s) => s.folio), ['1v']);
    expect(resolved.withoutImage, ['1r']);
    await expectLater(
      resolveFolioSources([manifest.path], folioRange: '1v,9r', client: client),
      throwsA(isA<UserError>()),
    );
  });

  test('a running title does not take its column out of the text', () {
    final page = htrPageToManuscriptPage(
      HtrPageResult(
        width: 1000,
        height: 1500,
        regions: const [
          HtrRegion(id: 'r0', type: 'RunningTitleZone', bbox: [], polygon: [], score: 1),
          HtrRegion(id: 'r1', type: 'MainZone', bbox: [], polygon: [], score: 1),
        ],
        lines: [
          _line('LIBER I', region: 'r0', y: 10),
          _line('prima', region: 'r1'),
          _line('sine regione', y: 140),
          _line('secunda', region: 'r1', column: 1),
        ],
      ),
      folio: '1r',
    );
    expect(
      [
        for (final r in page.regions) (r.isMarginal, [for (final l in r.lines) l.text].join('|')),
      ],
      [(false, 'prima|sine regione'), (true, 'LIBER I'), (false, 'secunda')],
    );
  });
}
