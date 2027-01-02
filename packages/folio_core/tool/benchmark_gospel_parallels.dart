import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';

Pack _pack(String id, String lang, List<(String ref, String text)> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: lang,
      licence: Licence.parse('LicenseRef-Unknown'),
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

/// Input: thiagobodruk/bible JSON with optional --lang=grc. Matthew/Luke parallels
/// are retrieval probes, not assertions about literary dependence.
/// The second half is reserved for checking changes after tuning.
const pairs = [
  ('5.3', '6.20'),
  ('5.6', '6.21'),
  ('5.39', '6.29'),
  ('5.44', '6.27'),
  ('6.11', '11.3'),
  ('6.24', '16.13'),
  ('6.27', '12.25'),
  ('7.1', '6.37'),
  ('7.3', '6.41'),
  ('7.7', '11.9'),
  ('7.8', '11.10'),
  ('7.12', '6.31'),
  ('8.20', '9.58'),
  ('9.37', '10.2'),
  ('10.16', '10.3'),
  ('10.30', '12.7'),
  ('12.34', '6.45'),
  ('13.33', '13.21'),
  ('16.26', '9.25'),
  ('24.35', '21.33'),
];

void main(List<String> args) {
  final books = jsonDecode(File(args.first).readAsStringSync()) as List;
  final lang = args.where((a) => a.startsWith('--lang=')).firstOrNull?.substring(7) ?? 'en';
  List<dynamic> chapters(Set<String> ids) =>
      books.singleWhere((b) => ids.contains(b['abbrev']))['chapters'] as List<dynamic>;
  final matt = chapters({'mt'});
  final luke = chapters({'lk', 'lc'});
  final queries = _pack('Matthew', lang, [
    for (final (ref, _) in pairs)
      (
        ref,
        matt[int.parse(ref.split('.').first) - 1][int.parse(ref.split('.').last) - 1] as String,
      ),
  ]);
  final targets = _pack('Luke', lang, [
    for (final (c, chapter) in luke.indexed)
      for (final (v, text) in (chapter as List).indexed) ('${c + 1}.${v + 1}', text as String),
  ]);
  final lexical = TerminologyConcordance(concepts: []);
  for (final start in [0, 10]) {
    if (args.contains('--train') && start == 10) break;
    var found = 0, extras = 0;
    for (var i = start; i < start + 10; i++) {
      final q = PassageEchoQuery(queries, i, registry: lexical);
      final expected = pairs[i].$2;
      final matches = <String>[];
      for (var p = 0; p < targets.passageCount; p++) {
        final h = q.match(targets, p);
        if (h != null) matches.add(h.ref);
      }
      if (matches.contains(expected)) {
        found++;
      } else if (args.contains('--verbose')) {
        print(queries.passageText(i));
        print(targets.passageText(targets.find(expected).single));
      }
      extras += matches.where((r) => r != expected).length;
      print('${pairs[i].$1} -> $expected: $matches');
    }
    print(
      'Group $start: $found/10, $extras additional matches among ${targets.passageCount} verses',
    );
  }
}
