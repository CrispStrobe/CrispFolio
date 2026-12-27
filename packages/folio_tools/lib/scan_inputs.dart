import 'dart:typed_data';

import 'package:image/image.dart' deferred as img;

import 'src/library.dart' show UserError;

typedef ScanDocument = ({
  int count,
  Future<Uint8List> Function(int) render,
  Future<void> Function() close,
});
typedef OpenDocument = Future<ScanDocument> Function(String name, Uint8List bytes);
typedef ScanInput = ({String name, Future<Uint8List> Function() readAsBytes});

const scanExtensions = ['jpg', 'jpeg', 'png', 'webp', 'tif', 'tiff', 'pdf', 'djvu', 'djv'];
const maxScanBytes = 512 * 1024 * 1024;
bool isScanFile(String name) => scanExtensions.contains(name.split('.').last.toLowerCase());

/// Keep the compressed document, decoding a single page only when requested.
class ScanInputs {
  final pages = <ScanInput>[];
  final _documents = <ScanDocument>[];

  Future<void> add(ScanInput file, OpenDocument open) async {
    final ext = file.name.split('.').last.toLowerCase();
    if (!isScanFile(file.name)) throw FormatException('Unsupported scan: ${file.name}');
    if (pages.length >= 10000) throw const FormatException('Too many pages');
    if (const ['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
      pages.add((
        name: file.name,
        readAsBytes: () async {
          final bytes = await file.readAsBytes();
          final jpeg = bytes.length >= 3 && bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255;
          final png =
              bytes.length >= 8 &&
              bytes[0] == 137 &&
              bytes[1] == 80 &&
              bytes[2] == 78 &&
              bytes[3] == 71;
          final webp =
              bytes.length >= 12 &&
              String.fromCharCodes(bytes, 0, 4) == 'RIFF' &&
              String.fromCharCodes(bytes, 8, 12) == 'WEBP';
          if (!jpeg && !png && !webp) throw FormatException('Unsupported scan: ${file.name}');
          return bytes;
        },
      ));
      return;
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > maxScanBytes) throw UserError('Scan document exceeds 512 MiB');
    final doc = ext == 'tif' || ext == 'tiff' ? await _tiff(bytes) : await open(file.name, bytes);
    _documents.add(doc);
    if (doc.count < 1 || pages.length + doc.count > 10000) {
      throw FormatException('Invalid page count: ${doc.count}');
    }
    final stem = file.name.substring(0, file.name.lastIndexOf('.'));
    for (var i = 0; i < doc.count; i++) {
      pages.add((
        name: '$stem-${(i + 1).toString().padLeft(4, '0')}.png',
        readAsBytes: () => doc.render(i),
      ));
    }
  }

  Future<void> close() async {
    final docs = _documents.toList();
    _documents.clear();
    await Future.wait([for (final doc in docs) doc.close()]);
  }
}

Future<ScanDocument> _tiff(Uint8List bytes) async {
  await img.loadLibrary();
  final decoder = img.TiffDecoder(maxPixels: 48000000);
  if (decoder.startDecode(bytes) == null) throw const FormatException('Invalid TIFF');
  return (
    count: decoder.numFrames(),
    render: (int i) async {
      final frame = decoder.decodeFrame(i);
      if (frame == null) throw FormatException('Cannot decode TIFF page ${i + 1}');
      var page = img.bakeOrientation(frame);
      if (page.width > 2560 || page.height > 2560) {
        page = page.width > page.height
            ? img.copyResize(page, width: 2560)
            : img.copyResize(page, height: 2560);
      }
      return img.encodePng(page, singleFrame: true, level: 2);
    },
    close: () async {},
  );
}
