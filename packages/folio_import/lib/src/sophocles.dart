import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'lexical_annotations.dart';
import 'report.dart';

final _spaces = RegExp(r'\s+');
final _words = RegExp(r'(\S+)(\s*)');

String _line(String text) => text.replaceAll(_spaces, ' ').trim();

String _htmlText(String source) {
  final marked = source.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
  return marked
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&gt;', '>')
      .replaceAll('&lt;', '<')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&');
}

/// Reads the PatristicTextArchive JSON list of Sophocles's Greek Lexicon
/// (New York 1887), compiled from the Ionian University OCR/TEI. The OCR is
/// not proofread; entries carry a `needs_review` layer.
ImportResult importSophoclesJson(String source, PackInfo info) {
  final decoded = jsonDecode(source);
  if (decoded is! List) throw const FormatException('Invalid Sophocles file');
  final pack = PackBuilder(info);
  var count = 0;
  for (final raw in decoded) {
    if (raw is! Map) throw const FormatException('Invalid Sophocles entry');
    final head = _line(raw['w']?.toString() ?? '');
    final html = raw['d']?.toString() ?? '';
    if (head.isEmpty || html.trim().isEmpty) {
      throw const FormatException('Invalid Sophocles entry');
    }
    final lines = [
      for (final line in _htmlText(html).split('\n'))
        if (_line(line).isNotEmpty) _line(line),
    ];
    if (lines.isEmpty) throw const FormatException('Invalid Sophocles entry');
    final body = lines.join(' ');
    final gloss = body.length > 240 ? '${body.substring(0, 240)}…' : body;
    final start = pack.tokenCount;
    final ref = pack.passage(head.replaceAll(' ', '_'));
    pack.annotations.add(
      Annotation('head', start, start, {'text': head, 'gloss': gloss, 'review': 'needs_review'}),
    );
    pack.token(
      head,
      after: '\n',
      layers: {'lemma': head, 'gloss': gloss, 'review': 'needs_review'},
    );
    for (final line in lines) {
      for (final m in _words.allMatches(line)) {
        pack.token(m[1]!, after: m[2]!);
      }
      pack.append('\n');
    }
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: head,
      senses: [
        LexicalSenseRecord(id: '$ref.s1', order: 1, definition: lines.join(' '), provisional: true),
      ],
      provisional: true,
    );
    count++;
  }
  if (count == 0) throw const FormatException('Invalid Sophocles file');
  return ImportResult(pack);
}
