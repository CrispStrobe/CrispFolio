/// Build the full Persian–Persian Dehkhoda pack from the converted JSONL.gz
/// produced by `tool/dehkhoda_full.py`.
///
/// Usage:
///   dart run tool/dehkhoda_full_pack.dart dehkhoda-full.jsonl.gz dehkhoda-full.folio.gz
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    throw ArgumentError('Expected input.jsonl.gz output.folio.gz');
  }
  final input = File(args[0]);
  final info = PackInfo(
    id: 'dehkhoda-fa',
    title: 'Dehkhoda Dictionary · لغت‌نامهٔ دهخدا (full Persian–Persian OCR/text release)',
    author: 'Ali-Akbar Dehkhoda and collaborators',
    edition: 'Tehran/University of Tehran website dump · DehkhodaProject CC0 release 1.0',
    language: 'fa',
    licence: Licence.parse('CC0-1.0'),
    attribution:
        'Ali-Akbar Dehkhoda, Loghatnameh (Dehkhoda Dictionary). Scraped release by '
        'DehkhodaProject/DehkhodaProject 1.0, released under CC0 1.0 '
        '(https://github.com/DehkhodaProject/DehkhodaProject). Converted by CrispFolio '
        'without the original website navigation or footnotes (which the source never '
        'published). Check the print dictionary before quoting.',
    source: 'https://github.com/DehkhodaProject/DehkhodaProject/releases/tag/1.0',
    revision: 'release 1.0 · dehkhoda.zip · 343,316 entries (506 printed entries absent)',
    references: 'lexicon',
    notes: const [
      'Full Persian–Persian Dehkhoda from the CC0 DehkhodaProject release ZIP; not the '
          'AI-assisted Maani Persian–English subset.',
      'Output of the original University of Tehran website scrape: 506 printed entries and '
          'footnotes are absent; poetry line breaks are joined in the clean text. Search '
          'and definitions are marked needs_review and should be checked against print.',
      'Raw release ZIP and this derived JSONL.gz are mirrored under lexicons/a/dehkhoda-fa/.',
    ],
  );
  final pack = PackBuilder(info);
  var count = 0;
  final lines = input
      .openRead()
      .transform(gzip.decoder)
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  await for (final line in lines) {
    if (line.trim().isEmpty) continue;
    final row = jsonDecode(line) as Map<String, dynamic>;
    final id = row['id'] as String;
    final head = (row['headword'] as String).trim();
    final text = (row['text'] as String).trim();
    if (id.isEmpty || head.isEmpty || text.isEmpty) continue;
    final start = pack.tokenCount;
    final ref = pack.passage('dehkhoda-$id');
    pack.annotations.add(
      Annotation('head', start, start, {'text': head, 'articleLabel': head}),
    );
    pack.token(head, after: '\n', layers: {'lemma': head});
    for (final part in text.split('||')) {
      final p = part.trim();
      if (p.isEmpty) continue;
      for (final l in p.split('\n')) {
        if (l.trim().isNotEmpty) pack.token(l.trim(), after: '\n');
      }
    }
    final senses = <LexicalSenseRecord>[];
    var n = 0;
    for (final part in text.split('||')) {
      final p = part.trim();
      if (p.isEmpty) continue;
      n++;
      senses.add(
        LexicalSenseRecord(
          id: '$ref.s$n',
          order: n,
          definition: p,
          labels: const ['needs_review'],
        ),
      );
    }
    final record = LexicalEntryRecord(
      id: ref,
      headword: head,
      language: 'fa',
      senses: senses,
      notes: const ['DehkhodaProject CC0 website dump; needs_review'],
      structure: 'explicit',
      provisional: true,
    );
    pack.annotations.add(
      Annotation('lexical', start, pack.tokenCount, {'json': jsonEncode(record.toJson())}),
    );
    count++;
  }
  final raw = pack.build();
  final open = Pack.open(raw);
  if (open.passageCount != count) throw StateError('passage count mismatch');
  final gz = gzip.encode(raw);
  File(args[1]).writeAsBytesSync(gz);
  stdout.writeln(
    '$count articles · ${raw.length} raw · ${gz.length} gz · ${sha256.convert(gz)}',
  );
}
