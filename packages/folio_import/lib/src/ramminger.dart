import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'lexical_annotations.dart';
import 'report.dart';

final _spaces = RegExp(r'\s+');
final _words = RegExp(r'(\S+)(\s*)');

String _line(String text) => text.replaceAll(_spaces, ' ').trim();

/// Reads the compact JSON Lines conversion of the LiLa RDF Neulateinische
/// Wortliste. Ordered senses retain German definitions, citation abbreviations
/// and attestation quotations.
ImportResult importRammingerJsonl(String source, PackInfo info) {
  final pack = PackBuilder(info);
  var count = 0;
  for (final line in const LineSplitter().convert(source)) {
    if (line.trim().isEmpty) continue;
    final Object? raw = jsonDecode(line);
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Invalid Ramminger entry');
    }
    final id = (raw['id'] as String? ?? '').trim();
    final head = _line(raw['headword'] as String? ?? '');
    final senses = raw['senses'];
    if (id.isEmpty || head.isEmpty || senses is! List || senses.isEmpty) {
      throw FormatException('Invalid Ramminger entry: $id');
    }
    final rawPos = _line(raw['pos'] as String? ?? '');
    final pos = normalizeLexiconPos(rawPos);
    final body = <String>[];
    final lexicalSenses = <LexicalSenseRecord>[];
    String? gloss;
    var order = 0;
    for (final (i, rawSense) in senses.indexed) {
      if (rawSense is! Map<String, Object?>) {
        throw FormatException('Invalid Ramminger entry: $id');
      }
      final def = _line(rawSense['definition'] as String? ?? '');
      final label = _line(rawSense['label'] as String? ?? '');
      final definition = def.isNotEmpty ? def : label;
      if (definition.isEmpty) continue;
      gloss ??= definition;
      final citations = [
        for (final c in (rawSense['citations'] as List? ?? const []))
          if (c is String && c.trim().isNotEmpty) c.trim(),
      ];
      body.add(
        '${i + 1}. $definition'
        '${citations.isEmpty ? '' : ' [${citations.join('; ')}]'}',
      );
      final examples = <String>[];
      final attestations = rawSense['attestations'];
      if (attestations is List) {
        for (final a in attestations) {
          if (a is String && a.trim().isNotEmpty) {
            final cleanAtt = _line(a);
            body.add('· $cleanAtt');
            examples.add(cleanAtt);
          }
        }
      }
      order++;
      lexicalSenses.add(
        LexicalSenseRecord(
          id: '$id.s$order',
          order: order,
          definition: definition,
          labels: [if (label.isNotEmpty && label != definition) label, ...citations],
          examples: examples,
        ),
      );
    }
    if (body.isEmpty) throw FormatException('Invalid Ramminger entry: $id');
    final start = pack.tokenCount;
    final ref = pack.passage(id);
    pack.annotations.add(Annotation('head', start, start, {'text': head, 'gloss': ?gloss}));
    pack.token(
      head,
      after: '\n',
      layers: {
        'lemma': head,
        if (pos.isNotEmpty) 'pos': pos,
        'gloss': ?gloss,
        'senses': '${senses.length}',
      },
    );
    for (final text in body) {
      for (final m in _words.allMatches(text)) {
        pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
      }
      pack.append('\n');
    }
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: head,
      partOfSpeech: pos.isNotEmpty ? pos : (rawPos.isNotEmpty ? rawPos : null),
      senses: lexicalSenses,
    );
    count++;
  }
  if (count == 0) throw const FormatException('Invalid Ramminger file');
  return ImportResult(pack);
}
