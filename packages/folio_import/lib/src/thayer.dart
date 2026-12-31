import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';

final _strong = RegExp(r'^([GH])0*(\d{1,4})([a-z]?)$', caseSensitive: false);
final _words = RegExp(r'(\S+)(\s*)');

String? _normal(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final parts = raw.trim().split(RegExp(r'\s+'));
  final out = <String>[];
  for (final part in parts) {
    final m = _strong.firstMatch(part);
    if (m == null) continue;
    out.add('${m[1]!.toUpperCase()}${m[2]!.padLeft(4, '0')}${m[3]!.toLowerCase()}');
  }
  return out.isEmpty ? null : out.join(' ');
}

String _line(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Reads the CC0 JSON Lines export of Thayer's 1889 Greek–English lexicon.
/// The extraction is machine-made and labelled `needs_review`; the catalogue
/// entry keeps that warning visible and keeps provisional T ids and Strong
/// numbers distinct.
ImportResult importThayerJsonl(String source, PackInfo info) {
  final pack = PackBuilder(info);
  var count = 0;
  for (final line in const LineSplitter().convert(source)) {
    if (line.trim().isEmpty) continue;
    final Object? raw = jsonDecode(line);
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Invalid Thayer entry');
    }
    final id = (raw['id'] as String? ?? '').trim();
    final head = _line((raw['lemma'] as String? ?? ''));
    if (id.isEmpty || head.isEmpty) {
      throw const FormatException('Invalid Thayer entry');
    }
    final paragraphs = <String>[
      for (final p in (raw['paragraphs'] as List? ?? const []))
        if (p is String && _line(p).isNotEmpty) _line(p),
    ];
    if (paragraphs.isEmpty) {
      final text = _line(raw['text'] as String? ?? '');
      if (text.isNotEmpty) paragraphs.add(text);
    }
    final strong = _normal(raw['strongs']?.toString());
    final grammar = _line(raw['grammar'] as String? ?? '');
    final first = paragraphs.isEmpty
        ? (grammar.isNotEmpty ? grammar : head)
        : paragraphs.first;
    final gloss = first.length > 240 ? '${first.substring(0, 240)}…' : first;
    final extraction = raw['extraction'] is Map
        ? raw['extraction'] as Map<String, Object?>
        : const <String, Object?>{};
    final review = extraction['review_status'] as String? ?? '';
    final sourceMap = raw['source'] is Map
        ? raw['source'] as Map<String, Object?>
        : const <String, Object?>{};
    final pages = [
      for (final p in (sourceMap['print_pages'] as List? ?? const [])) '$p',
    ].join(', ');
    final layers = {
      'lemma': head,
      'gloss': gloss,
      'strong': ?strong,
      if (grammar.isNotEmpty) 'grammar': grammar,
      if (review.isNotEmpty) 'review': review,
      if (pages.isNotEmpty) 'source-page': pages,
      if (raw['transliteration'] case final String t when t.isNotEmpty) 'translit': t,
    };
    pack.passage(id);
    pack.annotations.add(
      Annotation('head', pack.tokenCount, pack.tokenCount, {
        'text': head,
        'gloss': gloss,
        'strong': ?strong,
      }),
    );
    pack.token(head, after: '\n', layers: layers);
    for (final paragraph in paragraphs) {
      for (final m in _words.allMatches(paragraph)) {
        pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
      }
      pack.append('\n');
    }
    count++;
  }
  if (count == 0) throw const FormatException('Invalid Thayer file');
  return ImportResult(pack);
}
