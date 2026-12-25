import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

Uint8List _minimalGgufWithArch(String arch) {
  final out = BytesBuilder();
  void u32(int v) {
    final b = ByteData(4)..setUint32(0, v, Endian.little);
    out.add(b.buffer.asUint8List());
  }

  void u64(int v) {
    final b = ByteData(8)..setUint64(0, v, Endian.little);
    out.add(b.buffer.asUint8List());
  }

  void str(String s) {
    final bytes = utf8.encode(s);
    u64(bytes.length);
    out.add(bytes);
  }

  out.add(ascii.encode('GGUF'));
  u32(3); // version
  u64(0); // tensor count
  u64(2); // kv count
  // Put a dummy uint32 key first to exercise skipping.
  str('general.file_type');
  u32(4); // uint32
  u32(1);
  // Then general.architecture
  str('general.architecture');
  u32(8); // string
  str(arch);
  return out.toBytes();
}

class _TwoStageHtrEngine implements HtrEngine, HtrLineRecognizer {
  _TwoStageHtrEngine({required this.recognizerName, required this.redoReadings});

  @override
  final String recognizerName;

  final Map<String, (String text, double conf)> redoReadings;
  int pageCalls = 0;
  final List<List<String>> redoLineIds = [];

  @override
  Future<HtrPageResult> transcribeImage(
    Uint8List imageBytes, {
    double baselineThreshold = 0.30,
    double regionThreshold = 0.50,
    HtrCropMode cropMode = HtrCropMode.band,
  }) async {
    pageCalls++;
    return const HtrPageResult(
      width: 1000,
      height: 1400,
      segmenter: 'blla-f16.gguf',
      recognizer: 'kraken-ppocrv6-small.gguf',
      regions: [
        HtrRegion(
          id: 'r0',
          type: 'MainZone',
          bbox: [50, 100, 900, 400],
          polygon: [HtrPoint(50, 100), HtrPoint(900, 100), HtrPoint(900, 400), HtrPoint(50, 400)],
          score: 0.95,
        ),
      ],
      lines: [
        HtrLine(
          id: 'l0',
          type: 'default',
          regionId: 'r0',
          column: 0,
          baseline: [HtrPoint(60, 150), HtrPoint(850, 150)],
          boundary: [HtrPoint(60, 120), HtrPoint(850, 120), HtrPoint(850, 165), HtrPoint(60, 165)],
          bbox: [60, 120, 850, 165],
          score: 0.96,
          text: 'In p̃ncipio erat uerbū',
          confidence: 0.94,
        ),
        HtrLine(
          id: 'l1',
          type: 'default',
          regionId: 'r0',
          column: 0,
          baseline: [HtrPoint(60, 230), HtrPoint(850, 230)],
          boundary: [HtrPoint(60, 200), HtrPoint(850, 200), HtrPoint(850, 245), HtrPoint(60, 245)],
          bbox: [60, 200, 850, 245],
          score: 0.91,
          text: '⁊ dñs dixit',
          confidence: 0.42, // doubtful!
        ),
      ],
    );
  }

  @override
  Future<List<HtrLine>> recognizeLines(
    Uint8List imageBytes,
    List<HtrLine> lines, {
    HtrCropMode cropMode = HtrCropMode.band,
  }) async {
    redoLineIds.add([for (final l in lines) l.id]);
    return [
      for (final l in lines)
        if (redoReadings[l.id] case final r?) l.withReading(text: r.$1, confidence: r.$2) else l,
    ];
  }
}

void main() {
  test('peekGgufArchitecture and detectHtrRecognizerKind identify all three HTR engines', () {
    expect(peekGgufArchitecture(_minimalGgufWithArch('ppocrv6')), 'ppocrv6');
    expect(detectHtrRecognizerKind(_minimalGgufWithArch('ppocrv6')), HtrRecognizerKind.ppocrv6);

    expect(peekGgufArchitecture(_minimalGgufWithArch('trocr')), 'trocr');
    expect(detectHtrRecognizerKind(_minimalGgufWithArch('trocr')), HtrRecognizerKind.trocr);

    expect(peekGgufArchitecture(_minimalGgufWithArch('qwen35_ocr')), 'qwen35_ocr');
    expect(detectHtrRecognizerKind(_minimalGgufWithArch('qwen35_ocr')), HtrRecognizerKind.qwen35);

    expect(peekGgufArchitecture(Uint8List(10)), isNull);
    expect(detectHtrRecognizerKind(Uint8List(10)), HtrRecognizerKind.ppocrv6);
  });

  test(
    'transcribe --redo=doubtful re-recognizes only low-confidence lines via HtrLineRecognizer',
    () async {
      final tmp = Directory.systemTemp.createTempSync('folio_fh3_redo_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final lib = FolderLibrary(Directory('${tmp.path}/lib'));
      final folioFile = File('${tmp.path}/cod_001r.png')..writeAsBytesSync([1, 2, 3, 4]);

      final pass1 = _TwoStageHtrEngine(
        recognizerName: 'kraken-ppocrv6-small.gguf',
        redoReadings: const {},
      );
      final s1 = await transcribeManuscript(
        lib,
        sources: [
          FolioImageSource(
            folio: '1r',
            imageRef: folioFile.path,
            loadBytes: () => folioFile.readAsBytes(),
          ),
        ],
        engine: pass1,
        info: PackInfo(
          id: 'cod1',
          title: 'Codex 1',
          language: 'la',
          licence: Licence.parse('CC-BY-4.0'),
          attribution: 'Test',
          source: 'local',
          references: 'numbered',
        ),
      );
      expect(s1.doubtfulLines, 1);
      expect(pass1.pageCalls, 1);

      // Second pass with --redo=doubtful upgrades ONLY line l1 using a higher-tier recognizer.
      final pass2 = _TwoStageHtrEngine(
        recognizerName: 'manicule-2026-f16.gguf',
        redoReadings: const {'l1': ('⁊ dn̄s dixit ad eos', 0.91)},
      );
      final code = await runCli(
        ['transcribe', folioFile.path, '--id=cod1', '--redo=doubtful', '--json'],
        library: lib,
        htrEngine: pass2,
      );
      expect(code, 0);
      expect(pass2.pageCalls, 0); // No full re-segmentation!
      expect(pass2.redoLineIds, [
        ['l1'],
      ]);

      final pack = await lib.open('cod1');
      expect(pack.passageText(0), 'In p̃ncipio erat uerbū'); // Untouched high-conf diplomatic line
      expect(pack.passageText(1), '⁊ dn̄s dixit ad eos'); // Upgraded diplomatic reading
      expect(pack.annotations.where((a) => a.type == 'doubt'), isEmpty);
      expect(pack.info.edition, contains('manicule-2026-f16.gguf'));
    },
  );

  test(
    'folio expand via BYOK service creates provenance-tagged linked pack without mutating diplomatic base',
    () async {
      final tmp = Directory.systemTemp.createTempSync('folio_fh3_expand_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final lib = FolderLibrary(Directory('${tmp.path}/lib'));
      final folioFile = File('${tmp.path}/cod_001r.png')..writeAsBytesSync([1, 2, 3, 4]);

      final htr = _TwoStageHtrEngine(recognizerName: 'ppocrv6', redoReadings: const {});
      await transcribeManuscript(
        lib,
        sources: [
          FolioImageSource(
            folio: '1r',
            imageRef: folioFile.path,
            loadBytes: () => folioFile.readAsBytes(),
          ),
        ],
        engine: htr,
        info: PackInfo(
          id: 'cod1',
          title: 'Codex 1',
          language: 'la',
          licence: Licence.parse('CC-BY-4.0'),
          attribution: 'ÖNB',
          source: 'https://manuscripta.at/example',
          references: 'numbered',
        ),
      );
      final diplomaticBefore = File('${lib.folder.path}/cod1.folio').readAsBytesSync();

      var apiCalls = 0;
      final mockClient = MockClient((req) async {
        apiCalls++;
        final body = jsonDecode(req.body) as Map<String, Object?>;
        expect(body['model'], 'gpt-4o-mini');
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'choices': [
                {
                  'finish_reason': 'stop',
                  'message': {'content': '[[1]] In principio erat uerbum\n[[2]] et dominus dixit'},
                },
              ],
              'usage': {'prompt_tokens': 40, 'completion_tokens': 20},
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = TranslationService(
        ServiceKind.chat,
        address: 'https://api.openai.com/v1',
        key: 'test-key',
        model: 'gpt-4o-mini',
      );
      final backend = ServiceExpansionBackend(service, client: mockClient);

      final exitCode = await runCli(
        ['expand', 'cod1', '--mode=expand', '--json'],
        library: lib,
        expansionBackend: backend,
      );
      expect(exitCode, 0);
      expect(apiCalls, 1);

      // 1. Diplomatic base pack is strictly immutable (byte-for-byte identical).
      final diplomaticAfter = File('${lib.folder.path}/cod1.folio').readAsBytesSync();
      expect(diplomaticAfter, diplomaticBefore);

      // 2. Derived pack exists with matching refs, provenance, and coordinates.
      final expanded = await lib.open('cod1-expanded');
      expect([for (var i = 0; i < expanded.passageCount; i++) expanded.refs[i]], ['1r.1', '1r.2']);
      expect(expanded.passageText(0), 'In principio erat uerbum');
      expect(expanded.passageText(1), 'et dominus dixit');
      expect(expanded.info.edition, contains('Abbreviation expansion'));
      expect(expanded.info.edition, contains('cod1'));
      expect(expanded.info.attribution, contains('gpt-4o-mini'));
      expect(expanded.info.licence.id, 'CC-BY-4.0');
      expect(expanded.info.notes.last, contains('diplomatic pack "cod1"'));
      final lineAnns = expanded.annotations.where((a) => a.type == 'line').toList();
      expect(lineAnns.length, 2);
      expect(lineAnns.first.data['derived_from'], 'cod1');
      expect(lineAnns.first.data['derivation'], 'expand');
      expect(expanded.annotations.where((a) => a.type == 'page').length, 1);

      // 3. Re-running with default --redo=nothing uses cached state (0 new API calls).
      final s2 = await expandManuscript(lib, sourceId: 'cod1', backend: backend);
      expect(s2.passagesExpanded, 0);
      expect(s2.passagesCached, 2);
      expect(apiCalls, 1);
    },
  );

  test(
    'folio expand via local HtrExpansionBackend re-recognizes lines into separate pack',
    () async {
      final tmp = Directory.systemTemp.createTempSync('folio_fh3_htr_expand_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final lib = FolderLibrary(Directory('${tmp.path}/lib'));
      final folioFile = File('${tmp.path}/cod_001r.png')..writeAsBytesSync([9, 8, 7, 6]);

      await transcribeManuscript(
        lib,
        sources: [
          FolioImageSource(
            folio: '1r',
            imageRef: folioFile.path,
            loadBytes: () => folioFile.readAsBytes(),
          ),
        ],
        engine: _TwoStageHtrEngine(recognizerName: 'manicule.gguf', redoReadings: const {}),
        info: PackInfo(
          id: 'cod2',
          title: 'Codex 2',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Archive',
          source: 'local',
          references: 'numbered',
        ),
      );

      final semiDiplomatic = _TwoStageHtrEngine(
        recognizerName: 'tridis_v2-f16.gguf',
        redoReadings: const {
          'l0': ('In principio erat verbum', 0.96),
          'l1': ('et dominus dixit', 0.92),
        },
      );
      final summary = await expandManuscript(
        lib,
        sourceId: 'cod2',
        outputId: 'cod2-tridis',
        backend: HtrExpansionBackend(semiDiplomatic),
      );
      expect(summary.outputId, 'cod2-tridis');
      expect(summary.passagesExpanded, 2);
      expect(semiDiplomatic.redoLineIds, [
        ['l0', 'l1'],
      ]);

      final base = await lib.open('cod2');
      final derived = await lib.open('cod2-tridis');
      expect(base.passageText(0), 'In p̃ncipio erat uerbū');
      expect(derived.passageText(0), 'In principio erat verbum');
      expect(derived.passageText(1), 'et dominus dixit');
      expect(derived.info.attribution, contains('tridis_v2-f16.gguf'));
    },
  );
}
