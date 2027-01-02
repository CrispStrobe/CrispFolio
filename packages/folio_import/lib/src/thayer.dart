import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'lexical_annotations.dart';
import 'report.dart';

final _strong = RegExp(r'^([GH])0*(\d{1,4})([a-z]?)$', caseSensitive: false);
final _words = RegExp(r'(\S+)(\s*)');
final _tokens = RegExp(r'[\p{L}\p{N}]+', unicode: true);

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

String _key(String text) =>
    fold(text, 'en').replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');

Set<String> _tokenSet(String text) => {
  for (final m in _tokens.allMatches(text.toLowerCase())) m[0]!,
};

double _overlap(String a, String b) {
  final x = _tokenSet(a), y = _tokenSet(b);
  if (x.isEmpty || y.isEmpty) return 0;
  final common = x.intersection(y).length;
  return common / (x.length < y.length ? x.length : y.length);
}

/// Reads the CC0 JSON Lines export of Thayer's 1889 Greek–English lexicon.
/// The extraction is machine-made and labelled `needs_review`.
///
/// The source splits a number of articles into one row per scanned page, and
/// repeats a few rows from overlapping pages. Rows sharing an id are merged in
/// order with exact/overlapping duplicates collapsed, so that G792 and the other
/// continuation articles form one article while all source pages are retained.
ImportResult importThayerJsonl(String source, PackInfo info) {
  final grouped = <String, List<Map<String, Object?>>>{};
  final order = <String>[];
  final groupIds = <String, String>{};
  for (final line in const LineSplitter().convert(source)) {
    if (line.trim().isEmpty) continue;
    final Object? raw = jsonDecode(line);
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Invalid Thayer entry');
    }
    final id = (raw['id'] as String? ?? '').trim();
    final head = _line(raw['lemma'] as String? ?? '');
    if (id.isEmpty || head.isEmpty) {
      throw const FormatException('Invalid Thayer entry');
    }
    final key = '$id\u0000$head';
    if (grouped.putIfAbsent(key, () => []).isEmpty) {
      order.add(key);
      groupIds[key] = id;
    }
    grouped[key]!.add(raw);
  }
  if (grouped.isEmpty) throw const FormatException('Invalid Thayer file');

  final pack = PackBuilder(info);
  for (final key in order) {
    final rows = grouped[key]!;
    final first = rows.first;
    final id = groupIds[key]!;
    final head = _line(first['lemma'] as String? ?? '');
    final strong = _normal(first['strongs']?.toString());
    final grammar = rows
        .map((r) => _line(r['grammar'] as String? ?? ''))
        .firstWhere((g) => g.isNotEmpty, orElse: () => '');
    final translit = rows
        .map((r) => _line(r['transliteration'] as String? ?? ''))
        .firstWhere((t) => t.isNotEmpty, orElse: () => '');
    final review = rows
        .map(
          (r) => r['extraction'] is Map
              ? ((r['extraction'] as Map)['review_status'] as String? ?? '')
              : '',
        )
        .firstWhere((s) => s.isNotEmpty, orElse: () => '');
    final pages = <String>[];
    for (final row in rows) {
      final src = row['source'] is Map ? row['source'] as Map : const <String, Object?>{};
      for (final p in (src['print_pages'] as List? ?? const [])) {
        final text = '$p'.trim();
        if (text.isNotEmpty && !pages.contains(text)) pages.add(text);
      }
    }
    final bodies = <String>[];
    void add(String text) {
      final c = _line(text);
      if (c.isEmpty || c == '-' || c == '—') return;
      final key = _key(c);
      if (key.isEmpty) return;
      for (var i = 0; i < bodies.length; i++) {
        final existing = bodies[i], existingKey = _key(existing);
        if (existingKey == key || existingKey.contains(key)) return;
        if (key.contains(existingKey)) {
          bodies[i] = c;
          return;
        }
        if (_overlap(existing, c) >= 0.65) {
          if (c.length > existing.length) bodies[i] = c;
          return;
        }
      }
      bodies.add(c);
    }

    for (final row in rows) {
      final paragraphs = <String>[
        for (final p in (row['paragraphs'] as List? ?? const []))
          if (p is String && _line(p).isNotEmpty) _line(p),
      ];
      if (paragraphs.isEmpty) {
        final text = _line(row['text'] as String? ?? '');
        if (text.isNotEmpty && text != '-' && text != '—') paragraphs.add(text);
      }
      if (paragraphs.isEmpty) {
        final g = _line(row['grammar'] as String? ?? '');
        if (g.isNotEmpty) paragraphs.add(g);
      }
      for (final p in paragraphs) {
        add(p);
      }
    }
    if (bodies.isEmpty) {
      final g = _line(first['grammar'] as String? ?? '');
      if (g.isNotEmpty) bodies.add(g);
    }
    if (bodies.isEmpty) {
      throw const FormatException('Invalid Thayer entry');
    }
    final firstBody = bodies.first;
    final gloss = firstBody.length > 240 ? '${firstBody.substring(0, 240)}…' : firstBody;
    final layers = {
      'lemma': head,
      'gloss': gloss,
      'strong': ?strong,
      if (grammar.isNotEmpty) 'grammar': grammar,
      if (review.isNotEmpty) 'review': review,
      if (pages.isNotEmpty) 'source-page': pages.join(', '),
      if (translit.isNotEmpty) 'translit': translit,
    };
    final start = pack.tokenCount;
    final ref = pack.passage(id);
    pack.annotations.add(
      Annotation('head', start, start, {
        'text': head,
        'gloss': gloss,
        'strong': ?strong,
        if (pages.isNotEmpty) 'source-page': pages.join(', '),
      }),
    );
    pack.token(head, after: '\n', layers: layers);
    for (final paragraph in bodies) {
      for (final m in _words.allMatches(paragraph)) {
        pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
      }
      pack.append('\n');
    }
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: head,
      senses: [
        LexicalSenseRecord(
          id: '$id.s1',
          order: 1,
          definition: bodies.join('\n'),
          labels: [if (grammar.isNotEmpty) grammar],
          provisional: review == 'needs_review',
        ),
      ],
      provisional: review == 'needs_review',
    );
  }
  return ImportResult(pack);
}
