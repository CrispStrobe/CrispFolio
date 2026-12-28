/// Compare native or browser line evidence with verified full-page predictions.
/// Writes one review document to stdout. Never edits the underlying OCR.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('dart packages/folio_tools/tool/compare_page_ocr.dart lines.json predictions/');
    exitCode = 64;
    return;
  }
  Map<String, dynamic> read(File f) => jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  final source = read(File(args.first));
  final pages = <Map<String, Object?>>[];
  final seen = <String>{};
  for (final page in (source['pages'] as List<Object?>).cast<Map<String, dynamic>>()) {
    final name = page['image'] as String;
    if (name.contains(RegExp(r'[/\\:\x00]')) || name.startsWith('.') || name.isEmpty) {
      throw const FormatException('Expected a bare image filename.');
    }
    final stem = name.replaceFirst(RegExp(r'\.[^.]+$'), '');
    if (!seen.add(stem.toLowerCase())) throw FormatException('Repeated page name: $stem');
    final base = '${args.last}/$stem';
    final receipt = read(
      File('$base.json').existsSync() ? File('$base.json') : File('$base.receipt'),
    );
    final identity = (receipt['identity'] ?? receipt) as Map<String, dynamic>;
    final data = File('$base.txt').readAsBytesSync();
    if (receipt['ok'] == false ||
        identity['image'] is! String ||
        identity['image'] != page['sha256'] ||
        sha256.convert(data).toString() != (receipt['text_sha256'] ?? receipt['text'])) {
      throw FormatException('Mismatched or failed recognition: $name');
    }
    final ocr = (page['ocr'] ?? page) as Map<String, dynamic>;
    final rows = (ocr['lines'] as List<Object?>).cast<Map<String, dynamic>>();
    List<num> box(int i) => (rows[i]['bbox'] as List<Object?>?)?.whereType<num>().toList() ?? [];
    final warnings = [
      for (var i = 1; i < rows.length; i++)
        if (rows[i]['column'] == rows[i - 1]['column'] && ocrOrderWarning(box(i - 1), box(i)))
          i + 1,
    ];
    final lines = [for (final row in rows) row['text'] as String];
    final secondary = utf8.decode(data, allowMalformed: true);
    final other = projectOcrPage(lines, secondary);
    pages.add({
      'image': name,
      'sha256': page['sha256'],
      'primary': ocr['recognizer'] ?? source['recognizer'],
      'secondary_sha256': identity['model'],
      'aligned': other != null,
      if (secondary.contains('�')) 'replacement_characters': '�'.allMatches(secondary).length,
      if (warnings.isNotEmpty) 'check_order_at': warnings,
      if (other != null)
        'lines': [
          for (final (i, line) in lines.indexed)
            {
              'line': i + 1,
              'id': rows[i]['id'],
              'original': line,
              'alternative': other[i],
              'punctuation': ?ocrPunctuationDraft(line, other[i]),
            },
        ],
    });
  }
  if (pages.isEmpty) throw const FormatException('Empty line export.');
  stdout.writeln(jsonEncode({'pages': pages}));
}
