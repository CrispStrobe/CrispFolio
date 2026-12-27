import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show addPassage;
import 'package:folio_tools/folio_tools.dart';

import '../words/words.dart';
import 'scan_proof.dart';
import 'storage.dart';

/// Scans stay out of exported packs and are shared by both local editions.
/// Only generated numeric keys, never page labels or filenames, reach Storage.
class LocalScans {
  LocalScans(this.storage);
  final Storage storage;
  static String? base(String id) =>
      RegExp(r'^(scan-[0-9]+)(?:-reading)?$').firstMatch(id)?.group(1);

  Future<ScanProof?> index(Pack pack) async {
    final id = base(pack.info.id);
    if (id == null) return null;
    final bytes = await storage.read('$id.index');
    if (bytes == null) return null;
    final proof = ScanProof.fromJson(jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>);
    return proof.localId == id && proof.matches(pack) ? proof : null;
  }

  Future<Uint8List?> read(ScanProof proof, String label) =>
      storage.read('${proof.localId}.${proof.page(label)['index'] as int}.scan');

  Future<void> delete(String id) async {
    final bytes = await storage.read('$id.index');
    if (bytes == null) return;
    final data = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    await _clear(id, (data['pages'] as Map).length);
  }

  Future<void> _clear(String id, int count) async {
    for (var i = 0; i < count; i++) {
      await storage.delete('$id.$i.scan');
    }
    await storage.delete('$id.index');
  }

  /// Page-only projects have one editable empty passage per scan. Two-pass
  /// projects keep printed lines, footnotes and paragraphs in parallel.
  Future<List<Uint8List>> create({
    required String id,
    required String title,
    required String language,
    required String author,
    required String source,
    required String licence,
    required List<HistoricalOcrScan> scans,
    required List<HistoricalOcrRecord> records,
    required Future<Uint8List> Function(int) render,
    required void Function(int) progress,
  }) async {
    if (base(id) != id || scans.isEmpty || await storage.read('$id.index') != null) {
      throw ArgumentError.value(id);
    }
    final manual = records.isEmpty;
    if (!manual && records.length != scans.length) throw ArgumentError('Incomplete OCR');
    PackBuilder builder(String key, String name) => PackBuilder(
      PackInfo(
        id: key,
        title: name,
        language: language,
        author: author,
        source: source,
        attribution: source,
        licence: Licence.parse(licence),
        revision: 'local:$id',
      ),
    );
    final lines = builder(id, title);
    final reading = builder('$id-reading', '$title · ${tr('Reading text')}');
    final pages = <String, Map<String, Object>>{};
    final spans = <List<Object>>[];
    final paragraphs = historicalParagraphs(records.map((p) => p.result.page));
    var written = 0;
    try {
      for (final (i, scan) in scans.indexed) {
        progress(i);
        final bytes = await render(i);
        final hash = scan.checkImage(bytes);
        final record = manual ? null : records[i];
        if (record?.imageSha256 != null && record!.imageSha256 != hash) {
          throw FormatException('Image changed: ${scan.imageName}');
        }
        await storage.write('$id.$i.scan', bytes);
        written++;
        final n = scan.printedPage;
        final review = record?.result.review;
        final notes = [
          ...?review?.notes,
          ...?record?.warnings,
          if (review != null && review.confidence != 'high')
            tr('Check the scan against the transcription.'),
        ];
        pages[n] = {
          'index': i,
          'witness': scan.witness ?? scan.imageName,
          if (scan.leaf != null) 'leaf': scan.leaf!,
          if (notes.isNotEmpty) ...{'note': notes.join('\n'), 'uncertain': true},
        };
        final texts = manual
            ? ['']
            : [for (final block in record!.result.page.blocks) ...block.fullLines];
        if (texts.isEmpty) throw FormatException('No lines on page $n');
        var paragraphNumber = 0;
        for (final (j, text) in texts.indexed) {
          final line = lines.passageCount;
          final start =
              reading.passageCount < paragraphs.length &&
              paragraphs[reading.passageCount].line == line;
          if (start) {
            final paragraph = paragraphs[reading.passageCount];
            _passage(reading, '$n.${++paragraphNumber}', paragraph.text, n, scan.imageName);
          }
          if (j == 0 || start) spans.add([manual ? i : reading.passageCount - 1, n, line]);
          _passage(lines, '$n.${j + 1}', text, n, scan.imageName);
        }
      }
      final packs = [lines.build(), if (!manual) reading.build()];
      await storage.write(
        '$id.index',
        utf8.encode(
          jsonEncode({
            'localId': id,
            'wholePage': manual,
            'pages': pages,
            'spans': spans,
            'reading': reading.info.revision,
            'diplomatic': lines.info.revision,
            'lines': lines.passageCount,
            'paragraphs': reading.passageCount,
          }),
        ),
      );
      return packs;
    } catch (_) {
      await _clear(id, written);
      rethrow;
    }
  }

  void _passage(PackBuilder b, String ref, String text, String n, String image) {
    final start = b.tokenCount;
    if (ref.endsWith('.1')) {
      b.annotations.add(Annotation('page', start, start, {'n': n, 'image': image}));
    }
    addPassage(b, ref, text);
    if (b.tokenCount == start) b.token('');
    b.annotations.add(Annotation('line', start, b.tokenCount, {'id': ref}));
  }
}
