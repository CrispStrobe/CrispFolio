import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_tools/scan_document_io.dart';
import 'package:folio_tools/scan_inputs.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as image;
import 'package:test/test.dart';

class _Library extends FolderLibrary {
  _Library(super.folder);
  @override
  TranslationService serviceNamed(String name) =>
      TranslationService(ServiceKind.chat, address: 'https://example.org/v1', key: 'test');
}

// Two one-pixel greyscale pages with different samples in a little-endian TIFF.
Uint8List _tiff() {
  final b = BytesBuilder();
  void u16(int value) => b.add([value & 255, value >> 8]);
  void u32(int value) {
    u16(value);
    u16(0);
  }

  b.add([73, 73, 42, 0]);
  u32(8);
  const size = 2 + 9 * 12 + 4;
  for (var i = 0; i < 2; i++) {
    final fields = {
      256: 1,
      257: 1,
      258: 8,
      259: 1,
      262: 1,
      273: 8 + size * 2 + i,
      277: 1,
      278: 1,
      279: 1,
    };
    u16(fields.length);
    for (final e in fields.entries) {
      u16(e.key);
      u16(e.key == 273 ? 4 : 3);
      u32(1);
      u32(e.value);
    }
    u32(i == 0 ? 8 + size : 0);
  }
  b.add([32, 223]);
  return b.toBytes();
}

void main() {
  test('TIFF pages expand in order and decode independently', () async {
    final inputs = ScanInputs();
    addTearDown(inputs.close);
    await inputs.add((name: 'sheet.TiF', readAsBytes: () async => _tiff()), openDocument);
    expect(inputs.pages.map((p) => p.name), ['sheet-0001.png', 'sheet-0002.png']);
    for (final n in [1, 0, 1]) {
      final bytes = await inputs.pages[n].readAsBytes();
      expect(image.decodePng(bytes)!.getPixel(0, 0).r, n == 0 ? 32 : 223);
    }
  });

  test('CLI reads one TIFF, accepts unnumbered pages and checkpoints the PNGs', () async {
    final dir = await Directory.systemTemp.createTemp('folio-tiff-');
    addTearDown(() => dir.delete(recursive: true));
    final library = _Library(dir);
    addTearDown(library.close);
    final file = await File('${dir.path}/pages.tiff').writeAsBytes(_tiff());
    final out = '${dir.path}/out';
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      expect(request.body, isNot(contains('This book is set in Fraktur')));
      final obj = {
        'schema_version': 1,
        'page': {
          'printed_page': null,
          'blocks': [
            {
              'type': 'paragraph',
              'lines': ['A Latin sentence.'],
            },
          ],
        },
        'review': {'confidence': 'high', 'changes': <String>[], 'notes': <String>[]},
      };
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {'content': jsonEncode(obj)},
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final code = await runCli(
      [
        'historical-ocr',
        file.path,
        '--page-order',
        '--service=mock',
        '--id=test',
        '--out=$out',
        '--language=la',
      ],
      library: library,
      cancel: CancellationToken(),
      client: client,
    );
    expect(code, 0);
    expect(calls, 4);
    for (final n in [1, 2]) {
      expect(await File('$out/scans/pages-000$n.png').exists(), isTrue);
      final record = HistoricalOcrRecord.fromJson(
        jsonDecode(await File('$out/pages/pages-000$n.json').readAsString())
            as Map<String, dynamic>,
      );
      expect(record.scan.printedPage, '$n');
      expect(record.result.page.printedPage, isNull);
    }
  });
}
