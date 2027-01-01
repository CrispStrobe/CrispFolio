import 'dart:io';
import 'package:folio_core/folio_core.dart';

Pack _pack(String id, String lang, List<(String ref, String text)> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: lang,
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'Ed. $id',
      source: 'test',
      references: 'numbers',
    ),
  );
  for (final (ref, text) in passages) {
    b.passage(ref);
    final words = text.split(' ');
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  return Pack.open(b.build());
}

/// Pass three English plain-text files with one paragraph per line.
/// Synthetic transformations test lexical behavior, not semantic accuracy.
void main(List<String> args) {
  if (args.length != 3) throw ArgumentError('Expected three text files');
  final rows = <(String, String)>[];
  for (final path in args) {
    final lines = File(path)
        .readAsLinesSync()
        .map((line) => line.trim().split(RegExp(r'\s+')))
        .where((words) => words.length >= 30)
        .take(30);
    for (final words in lines) {
      rows.add((rows.length.toString(), words.skip(5).take(16).join(' ')));
    }
  }
  if (rows.length != 90) throw ArgumentError('Need 30 eligible paragraphs per file');
  final changed = _pack('changed', 'en', [
    for (final (ref, text) in rows)
      (
        ref,
        [for (final (i, w) in text.split(' ').indexed) i % 4 == 3 ? 'replacement' : w].join(' '),
      ),
  ]);
  final edited = <EchoKind?, int>{};
  final a = _pack('a', 'en', rows);
  final b = _pack('b', 'en', [for (final (ref, text) in rows) (ref, 'He said: $text')]);
  final c = _pack('c', 'en', [
    for (final (ref, text) in rows) (ref, text.split(' ').reversed.join(' ')),
  ]);
  final terms = TerminologyConcordance(concepts: []);
  final exact = <EchoKind?, int>{}, reversed = <EchoKind?, int>{}, control = <EchoKind?, int>{};
  for (var i = 0; i < rows.length; i++) {
    final q = PassageEchoQuery(a, i, registry: terms);
    void add(Map<EchoKind?, int> results, PassageEcho? h) {
      results[h?.kind] = (results[h?.kind] ?? 0) + 1;
    }

    add(edited, q.match(changed, i));
    add(exact, q.match(b, i));
    add(reversed, q.match(c, i));
    add(control, q.match(b, (i + 30) % rows.length));
  }
  print('Exact: $exact, edited: $edited, reversed: $reversed, unrelated: $control');
}
