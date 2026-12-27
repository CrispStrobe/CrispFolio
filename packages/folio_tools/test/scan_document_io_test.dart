import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart' show UserError;
import 'package:folio_tools/scan_document_io.dart';
import 'package:image/image.dart' as image;
import 'package:test/test.dart';

// Two 16x8 monochrome pages with opposite stripes made with cjb2 and djvm.
final _djvu = base64Decode(
  'QVQmVEZPUk0AAACMREpWTURJUk0AAAAggQACAAAAOAAAAGj//+i/ih/qJI9IXyvUud0VLyAEfj9G'
  'T1JNAAAAKERKVlVJTkZPAAAACgAQAAgYACwBFgFTamJ6AAAACoejUE3AuyC3GIdGT1JNAAAAKERK'
  'VlVJTkZPAAAACgAQAAgYACwBFgFTamJ6AAAACoejUE3AuxiKbiE=',
);

Uint8List _pdf() {
  const black = '0 g 0 0 144 72 re f\n';
  final objects = [
    '<</Type/Catalog/Pages 2 0 R>>',
    '<</Type/Pages/Count 2/Kids [3 0 R 4 0 R]/MediaBox [0 0 144 72]>>',
    '<</Type/Page/Parent 2 0 R/Resources<<>>/Contents 5 0 R>>',
    '<</Type/Page/Parent 2 0 R/Resources<<>>>>',
    '<</Length ${black.length}>>\nstream\n${black}endstream',
  ];
  final pdf = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (final (i, object) in objects.indexed) {
    offsets.add(pdf.length);
    pdf.writeln('${i + 1} 0 obj\n$object\nendobj');
  }
  final xref = pdf.length;
  pdf.writeln('xref\n0 6\n0000000000 65535 f ');
  for (final offset in offsets) {
    pdf.writeln('${offset.toString().padLeft(10, "0")} 00000 n ');
  }
  pdf.writeln('trailer\n<</Size 6/Root 1 0 R>>\nstartxref\n$xref\n%%EOF');
  return ascii.encode(pdf.toString());
}

bool _available(String tool) {
  final dirs = [
    ...?Platform.environment['PATH']?.split(Platform.isWindows ? ';' : ':'),
    if (Platform.isMacOS) ...['/opt/homebrew/bin', '/usr/local/bin'],
  ];
  return dirs.any((dir) => File('$dir/$tool${Platform.isWindows ? ".exe" : ""}').existsSync());
}

void main() {
  test('unsupported, empty, indirect, and unreadable scans are rejected', () async {
    final indirect = Uint8List.fromList(_djvu)..[24] = 1;
    for (final (name, data) in [
      ('x.zip', _djvu),
      ('x.djvu', indirect),
      ('x.pdf', Uint8List(0)),
      ('x.pdf', ascii.encode('unreadable')),
    ]) {
      await expectLater(openDocument(name, data), throwsA(isA<UserError>()));
    }
  });

  for (final (name, bytes, tools) in [
    ('a.PDF', _pdf(), ['pdfinfo', 'pdftoppm']),
    ('a.DjVu', _djvu, ['djvused', 'ddjvu']),
  ]) {
    test('render $name in reverse order and close with a pending page', () async {
      final doc = await openDocument(name, bytes);
      addTearDown(doc.close);
      expect(doc.count, 2);
      await expectLater(doc.render(-1), throwsRangeError);
      await expectLater(doc.render(2), throwsRangeError);
      final last = doc.render(1);
      final first = doc.render(0);
      final closing = doc.close();
      for (final (page, value) in [(last, 255), (first, 0)]) {
        final raster = image.decodePng(await page)!;
        expect(raster.width, lessThanOrEqualTo(2560));
        expect(raster.width, raster.height * 2);
        expect(raster.getPixel(0, 0).r, value);
      }
      await closing;
      await expectLater(doc.render(0), throwsA(isA<UserError>()));
    }, skip: tools.every(_available) ? false : 'requires ${tools.join(" and ")}');
  }
}
