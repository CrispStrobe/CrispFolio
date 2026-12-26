import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

class _FakeHtrEngine implements HtrEngine {
  _FakeHtrEngine(this.handler);

  final Future<HtrPageResult> Function(Uint8List bytes, int callIndex) handler;
  int calls = 0;

  @override
  Future<HtrPageResult> transcribeImage(
    Uint8List imageBytes, {
    double baselineThreshold = 0.30,
    double regionThreshold = 0.50,
    HtrCropMode cropMode = HtrCropMode.band,
  }) {
    final idx = calls++;
    return handler(imageBytes, idx);
  }
}

HtrPageResult _twoColumnPage(String tag, {double lowConf = 0.62}) => HtrPageResult(
  width: 1200,
  height: 1800,
  segmenter: 'kraken-blla-base-f16.gguf',
  recognizer: 'kraken-ppocrv6-small-f16.gguf',
  regions: const [
    HtrRegion(
      id: 'r0',
      type: 'MainZone',
      bbox: [80, 100, 520, 400],
      polygon: [HtrPoint(80, 100), HtrPoint(520, 100), HtrPoint(520, 400), HtrPoint(80, 400)],
      score: 0.94,
    ),
    HtrRegion(
      id: 'r1',
      type: 'MainZone',
      bbox: [620, 100, 1080, 400],
      polygon: [HtrPoint(620, 100), HtrPoint(1080, 100), HtrPoint(1080, 400), HtrPoint(620, 400)],
      score: 0.91,
    ),
  ],
  lines: [
    HtrLine(
      id: 'l0',
      type: 'default',
      regionId: 'r0',
      column: 0,
      baseline: const [HtrPoint(90, 160), HtrPoint(500, 162)],
      boundary: const [
        HtrPoint(90, 120),
        HtrPoint(500, 122),
        HtrPoint(500, 180),
        HtrPoint(90, 178),
      ],
      bbox: const [90, 120, 500, 180],
      score: 0.95,
      // Strictly diplomatic characters (long s, combining macron, abbreviation)
      text: 'In p\u0303ncipio erat uerbu\u0303 ($tag)',
      confidence: 0.93,
    ),
    HtrLine(
      id: 'l1',
      type: 'default',
      regionId: 'r1',
      column: 1,
      baseline: const [HtrPoint(630, 160), HtrPoint(1050, 160)],
      boundary: const [
        HtrPoint(630, 120),
        HtrPoint(1050, 120),
        HtrPoint(1050, 180),
        HtrPoint(630, 180),
      ],
      bbox: const [630, 120, 1050, 180],
      score: 0.89,
      text: 'et d\u0303s erat uerbu\u0303 \u017fcriptu\u0303',
      confidence: lowConf,
    ),
  ],
);

void main() {
  test('folioLabelFromPath extracts medieval folio labels cleanly', () {
    expect(folioLabelFromPath('/scans/cod_4135_012r.jpg', 1), '12r');
    expect(folioLabelFromPath('001v.png', 2), '1v');
    expect(folioLabelFromPath('page_0042.png', 3), '42');
    expect(folioLabelFromPath('front.png', 4), 'front');
  });

  test(
    'transcribeManuscript builds diplomatic multi-column pack, marks doubts, cancels & resumes',
    () async {
      final tmp = Directory.systemTemp.createTempSync('folio_htr_test_');
      addTearDown(() => tmp.deleteSync(recursive: true));

      final scans = Directory('${tmp.path}/scans')..createSync();
      File('${scans.path}/cod_001r.png').writeAsBytesSync(utf8.encode('fake-1r'));
      File('${scans.path}/cod_001v.png').writeAsBytesSync(utf8.encode('fake-1v'));

      final lib = FolderLibrary(Directory('${tmp.path}/shelf'));
      final cancel = CancellationToken();

      // 1. First run cancels right after folio 1r completes
      final firstEngine = _FakeHtrEngine((bytes, idx) async {
        final label = utf8.decode(bytes);
        if (idx == 0) {
          cancel.cancel();
        }
        return _twoColumnPage(label);
      });

      final exitCancelled = await runCli(
        [
          'transcribe',
          scans.path,
          '--id=cod4135',
          '--title=Cod. 4135',
          '--language=la',
          '--doubt=0.75',
        ],
        library: lib,
        cancel: cancel,
        htrEngine: firstEngine,
      );
      expect(exitCancelled, 130);
      expect(firstEngine.calls, 1);

      // 2. Second run resumes: 1r comes from cache, only 1v invokes engine
      final secondEngine = _FakeHtrEngine((bytes, idx) async {
        return _twoColumnPage(utf8.decode(bytes));
      });
      final exitOk = await runCli(
        [
          'transcribe',
          scans.path,
          '--id=cod4135',
          '--title=Cod. 4135',
          '--language=la',
          '--doubt=0.75',
        ],
        library: lib,
        htrEngine: secondEngine,
      );
      expect(exitOk, 0);
      expect(secondEngine.calls, 1); // 1r was cached!

      final pack = await lib.open('cod4135');
      expect(pack.info.edition, contains('Diplomatic HTR'));
      expect(pack.info.edition, contains('kraken-ppocrv6-small-f16.gguf'));
      expect(pack.passageCount, 4);
      expect(pack.refs[0], '1ra.1');
      expect(pack.refs[1], '1rb.1');
      expect(pack.refs[2], '1va.1');
      expect(pack.refs[3], '1vb.1');

      // Strictly diplomatic characters preserved unmodified
      expect(pack.passageText(0), contains('p\u0303ncipio'));
      expect(pack.passageText(0), contains('fake-1r'));
      expect(pack.passageText(1), contains('\u017fcriptu\u0303'));
      expect(pack.passageText(2), contains('fake-1v'));

      // Line annotations & doubt annotations present
      final lineAnns = pack.annotations.where((a) => a.type == 'line').toList();
      expect(lineAnns.length, 4);
      final doubtAnns = pack.annotations.where((a) => a.type == 'doubt').toList();
      expect(doubtAnns.length, 2); // column b lines (0.62 < 0.75)

      // 3. Third run with --again re-transcribes both folios
      final thirdEngine = _FakeHtrEngine(
        (bytes, idx) async => _twoColumnPage('again-${utf8.decode(bytes)}'),
      );
      final exitAgain = await runCli(
        ['transcribe', scans.path, '--id=cod4135', '--again'],
        library: lib,
        htrEngine: thirdEngine,
      );
      expect(exitAgain, 0);
      expect(thirdEngine.calls, 2);

      // 4. What was made with other settings does not count
      final fourthEngine = _FakeHtrEngine((bytes, idx) async => _twoColumnPage('masked'));
      final exitOther = await runCli(
        ['transcribe', scans.path, '--id=cod4135', '--crop=polygon-mask'],
        library: lib,
        htrEngine: fourthEngine,
      );
      expect(exitOther, 0);
      expect(fourthEngine.calls, 2);

      // 5. --redo=all bypasses cache reads even if a cached state file is corrupt
      final stateDir = Directory('${lib.folder.path}/htr_state/cod4135');
      for (final file in stateDir.listSync().whereType<File>()) {
        file.writeAsStringSync('{not valid json');
      }
      final fifthEngine = _FakeHtrEngine((bytes, idx) async => _twoColumnPage('fresh'));
      final exitRedoAll = await runCli(
        ['transcribe', scans.path, '--id=cod4135', '--redo=all'],
        library: lib,
        htrEngine: fifthEngine,
      );
      expect(exitRedoAll, 0);
      expect(fifthEngine.calls, 2);
      expect(
        NativeHtrEngine.supports(
          '${tmp.path}/nonexistent.so',
          recognizer: HtrRecognizerKind.qwen35,
          needSegmenter: false,
        ),
        isFalse,
      );
    },
  );

  test('resolveFolioSources fetches and filters IIIF Presentation v2 manifest canvases', () async {
    final manifestJson = jsonEncode({
      '@context': 'http://iiif.io/api/presentation/2/context.json',
      '@id': 'https://manuscripta.at/iiif/AT5000-4135/manifest',
      'label': 'ÖNB Cod. 4135',
      'license': 'https://creativecommons.org/publicdomain/mark/1.0/',
      'attribution': 'Österreichische Nationalbibliothek',
      'sequences': [
        {
          'canvases': [
            {
              '@id': 'https://example.org/c1',
              'label': '1r',
              'images': [
                {
                  'resource': {
                    '@id': 'https://example.org/img/1r.jpg',
                    'service': {'@id': 'https://example.org/iiif/1r'},
                  },
                },
              ],
            },
            {
              '@id': 'https://example.org/c2',
              'label': '1v',
              'images': [
                {
                  'resource': {
                    '@id': 'https://example.org/img/1v.jpg',
                    'service': {'@id': 'https://example.org/iiif/1v'},
                  },
                },
              ],
            },
            {
              '@id': 'https://example.org/c3',
              'label': '2r',
              'images': [
                {
                  'resource': {
                    '@id': 'https://example.org/img/2r.jpg',
                    'service': {'@id': 'https://example.org/iiif/2r'},
                  },
                },
              ],
            },
          ],
        },
      ],
    });

    final client = MockClient((request) async {
      if (request.url.path.endsWith('/manifest')) {
        return http.Response.bytes(
          utf8.encode(manifestJson),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response.bytes(utf8.encode('img:${request.url.path}'), 200);
    });

    final resolved = await resolveFolioSources(
      ['https://manuscripta.at/iiif/AT5000-4135/manifest'],
      folioRange: '1v-2r',
      client: client,
    );
    expect(resolved.manifest?.title, 'ÖNB Cod. 4135');
    expect(resolved.sources.map((s) => s.folio).toList(), ['1v', '2r']);
    expect(utf8.decode(await resolved.sources.first.loadBytes()), contains('/iiif/1v/'));
  });

  test('folio transcribe --engine=llm uses Qwen OCR and DeepSeek review into a pack', () async {
    final tmp = Directory.systemTemp.createTempSync('folio_llm_transcribe_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final scan = File('${tmp.path}/drey_p111.jpg')..writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0]);
    final lib = FolderLibrary(Directory('${tmp.path}/shelf'));
    lib.services = {
      'local': {'provider': 'ollama', 'model': 'translation-placeholder'},
    };
    final page = {
      'printed_page': '111',
      'running_header': null,
      'blocks': [
        {
          'type': 'paragraph',
          'lines': ['von den erſten Bekennern des Chriſtentums der jüdiſche'],
        },
      ],
    };
    final client = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, Object?>;
      final content = body['model'] == defaultLlmOcrModel
          ? {'schema_version': 1, 'page': page}
          : {
              'schema_version': 1,
              'page': page,
              'review': {'confidence': 'high', 'changes': <Object?>[], 'notes': <Object?>[]},
            };
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'choices': [
              {
                'message': {'content': jsonEncode(content)},
              },
            ],
          }),
        ),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final code = await runCli(
      [
        'transcribe',
        scan.path,
        '--id=drey-llm',
        '--title=Kurze Einleitung',
        '--language=de',
        '--engine=llm',
        '--service=local',
      ],
      library: lib,
      client: client,
    );
    expect(code, 0);
    final pack = await lib.open('drey-llm');
    expect(pack.passageCount, 1);
    expect(pack.passageText(0).trim(), 'von den erſten Bekennern des Chriſtentums der jüdiſche');
    expect(pack.info.edition, contains('Qwen3-VL'));
  });

  test('live NativeHtrEngine smoke test (runs when FOLIO_TEST_HTR_* env vars are set)', () async {
    final libPath = Platform.environment['FOLIO_TEST_HTR_LIB'];
    final segPath = Platform.environment['FOLIO_TEST_HTR_SEG'];
    final recPath = Platform.environment['FOLIO_TEST_HTR_REC'];
    final imgPath = Platform.environment['FOLIO_TEST_HTR_IMG'];
    if (libPath == null || segPath == null || recPath == null || imgPath == null) {
      return;
    }
    final tmp = Directory.systemTemp.createTempSync('folio_live_htr_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final lib = FolderLibrary(Directory('${tmp.path}/shelf'));
    final engine = NativeHtrEngine(
      libPath,
      segmenterModel: segPath,
      recognizerModel: recPath,
      threads: 4,
    );
    try {
      final code = await runCli(
        ['transcribe', imgPath, '--id=live_folio', '--title=Live Folio', '--language=la'],
        library: lib,
        htrEngine: engine,
      );
      expect(code, 0);
      final pack = await lib.open('live_folio');
      expect(pack.passageCount, greaterThanOrEqualTo(4));
      final joined = [for (var i = 0; i < pack.passageCount; i++) pack.passageText(i)].join('\n');
      expect(joined, contains('uerbum'));
      expect(joined, contains('principio'));
    } finally {
      await engine.close();
    }
  });
}
