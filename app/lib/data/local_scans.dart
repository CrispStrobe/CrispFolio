import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show addPassage;
import 'package:folio_tools/folio_tools.dart';

import '../words/words.dart';
import 'ocr_compare.dart';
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

  /// Follows a change of the lines of [pack]: old line i is now line `moved[i]`
  /// of [count]. The paragraphs of the reading text stay with their pages.
  Future<void> moveLines(Pack pack, List<int> moved, int count) async {
    final id = base(pack.info.id);
    final bytes = id == null ? null : await storage.read('$id.index');
    if (bytes == null) return;
    final data = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    final spans = [for (final s in data['spans'] as List) List<Object?>.of(s as List)];
    if (data['lines'] != moved.length || pack.info.id != id) return;
    var last = 0;
    final starts = <int>[];
    for (final (i, span) in spans.indexed) {
      final from = span[2] as int;
      final to = i + 1 < spans.length ? spans[i + 1][2] as int : moved.length;
      // The first of its lines in the new order. Later spans never go back.
      final start = [for (var l = from; l < to; l++) moved[l]].fold(count, min);
      starts.add(last = start == count ? last : max(last, start));
    }
    // A page begins with its first line, even if that was new.
    for (final (i, span) in spans.indexed) {
      if (i > 0 && spans[i - 1][1] == span[1]) continue;
      final from = span[2] as int;
      starts[i] = from == 0 ? 0 : moved.take(from).fold(-1, max) + 1;
    }
    for (final (i, span) in spans.indexed) {
      span[2] = starts[i];
    }
    await storage.write(
      '$id.index',
      utf8.encode(jsonEncode({...data, 'spans': spans, 'lines': count})),
    );
  }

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
    Future<LocalReading> Function(int, Uint8List, String)? recognize,
    required void Function(int) progress,
  }) async {
    if (base(id) != id || scans.isEmpty || await storage.read('$id.index') != null) {
      throw ArgumentError.value(id);
    }
    final manual = records.isEmpty && recognize == null;
    if (recognize == null && !manual && records.length != scans.length) {
      throw ArgumentError('Incomplete OCR');
    }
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
        final record = records.isEmpty ? null : records[i];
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
        if (recognize != null) {
          final pair = await recognize(i, bytes, hash);
          final page = pair.primary;
          final rows = printedLines(page);
          final evidence = reviewEvidence(rows, pair);
          if (evidence.any((e) => e.containsKey('reason'))) pages[n]!['uncertain'] = true;
          var paragraph = 0;
          for (var j = 0; j < rows.length; j++) {
            if (j == 0 ||
                rows[j].regionId != rows[j - 1].regionId ||
                rows[j].column != rows[j - 1].column) {
              var end = j + 1;
              while (end < rows.length &&
                  rows[end].regionId == rows[j].regionId &&
                  rows[end].column == rows[j].column) {
                end++;
              }
              spans.add([reading.passageCount, n, lines.passageCount]);
              _passage(
                reading,
                '$n.${++paragraph}',
                rows.getRange(j, end).map((r) => r.text).join(' '),
                n,
                scan.imageName,
              );
            }
            _passage(
              lines,
              '$n.${j + 1}',
              rows[j].text,
              n,
              scan.imageName,
              evidence: evidence[j],
              pageData: j == 0
                  ? {
                      'width': '${page.width}',
                      'height': '${page.height}',
                      'sha256': hash,
                      'ocr': jsonEncode(page.toJson()),
                      if (pair.second != null) 'comparison': jsonEncode(pair.second!.toJson()),
                    }
                  : const {},
            );
          }
          continue;
        }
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

  void _passage(
    PackBuilder b,
    String ref,
    String text,
    String n,
    String image, {
    Map<String, String> evidence = const {},
    Map<String, String> pageData = const {},
  }) {
    final start = b.tokenCount;
    if (ref.endsWith('.1')) {
      b.annotations.add(Annotation('page', start, start, {'n': n, 'image': image, ...pageData}));
    }
    addPassage(b, ref, text);
    if (b.tokenCount == start) b.token('');
    b.annotations.add(Annotation('line', start, b.tokenCount, {'id': ref, ...evidence}));
    if (evidence['reason'] case final reason?) {
      b.annotations.add(Annotation('doubt', start, b.tokenCount, {'reason': reason}));
    }
  }
}
