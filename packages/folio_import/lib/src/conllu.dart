import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// Imports analysed sentences in CoNLL-U, the format of Universal Dependencies
/// and of Coptic Scriptorium.
///
/// Every sentence is a passage, named by its `sent_id`, numbered by file so
/// that names stay unique, or by its place. If the files have [names], each
/// sentence is numbered below the name of its file instead: `Ruth_1.4`. Tokens keep their written form,
/// lemma, word class, morphology and dependency; the parts of a written word
/// stay together. An English translation in `# text_en` becomes a note.
ImportResult importConllu(PackInfo info, Iterable<String> files, {List<String>? names}) {
  final pack = PackBuilder(info);
  final warnings = <String, int>{};
  final heads = <String>[], relations = <String>[];

  void warn(String problem) => warnings.update(problem, (n) => n + 1, ifAbsent: () => 1);

  for (final (index, file) in files.indexed) {
    var rows = <List<String>>[];
    var sentId = '';
    var sentence = 0;
    String? translation;

    void flush() {
      if (rows.isEmpty) return;
      final ref = names == null
          ? '${index + 1}.${sentId.isEmpty ? sentence + 1 : sentId}'
          : [if (names[index].isNotEmpty) names[index], sentence + 1].join('.');
      final first = pack.tokenCount;
      final at = <int, int>{}; // word number -> index of its first token
      final ownHeads = <int, int>{}, ownRelations = <int, String>{};
      String? passage;

      bool noSpace(List<String> c) => c.length > 9 && c[9].contains('SpaceAfter=No');

      void emit(List<String> c, {String? after}) {
        if (c.length < 8) {
          warn('line with too few columns');
          return;
        }
        final id = int.tryParse(c[0]);
        if (id == null) return;
        final form = c[1];
        if (form.isEmpty || form == '_') {
          warn('word without a form');
          return;
        }
        final own = pack.tokenCount;
        passage ??= pack.passage(ref);
        final lemma = c[2], upos = c[3], xpos = c[4], feats = c[5], head = c[6], relation = c[7];
        pack.token(
          form,
          after: after ?? (noSpace(c) ? '' : ' '),
          layers: {
            if (lemma != '_') 'lemma': lemma,
            if (upos != '_') 'pos': upos,
            if ((feats != '_' ? feats : xpos) case final morph when morph != '_') 'morph': morph,
          },
        );
        at[id] = own;
        if (relation != '_') ownRelations[own] = relation;
        if (int.tryParse(head) case final n? when n > 0) ownHeads[own] = n;
      }

      for (var i = 0; i < rows.length; i++) {
        final c = rows[i];
        final range = RegExp(r'^(\d+)-(\d+)$').firstMatch(c[0]);
        if (range == null) {
          emit(c);
          continue;
        }
        // A written word of several parts, such as "du" from "de" and "le".
        final a = int.parse(range[1]!), b = int.parse(range[2]!);
        final parts = <List<String>>[];
        var j = i + 1;
        while (j < rows.length) {
          final id = int.tryParse(rows[j][0]);
          if (id == null || id < a || id > b) break;
          parts.add(rows[j++]);
        }
        i = j - 1;
        // The written word says what follows it; its parts need not.
        final gap = noSpace(c) || parts.isNotEmpty && noSpace(parts.last) ? '' : ' ';
        if (parts.isEmpty) {
          warn('written word without parts');
        } else if (parts.map((p) => p[1]).join() == c[1]) {
          for (final (k, part) in parts.indexed) {
            emit(part, after: k == parts.length - 1 ? gap : '');
          }
        } else {
          warn('parts of a written word spell it differently, so they are one word');
          emit([parts.first[0], c[1], ...parts.first.skip(2)], after: gap);
          for (final part in parts) {
            if (int.tryParse(part[0]) case final id? when at.isNotEmpty) {
              at[id] = pack.tokenCount - 1;
            }
          }
        }
      }

      for (var t = first; t < pack.tokenCount; t++) {
        final head = ownHeads[t];
        heads.add(head == null ? '' : at[head]?.toString() ?? '');
        if (head != null && heads.last.isEmpty) warn('head outside the sentence');
        relations.add(ownRelations[t] ?? '');
      }
      if (translation case final text? when text.isNotEmpty && pack.tokenCount > first) {
        pack.annotations.add(Annotation('note', first, pack.tokenCount, {'text': text}));
      }
      rows = [];
      translation = null;
      sentId = '';
      sentence++;
    }

    for (final line in file.split('\n')) {
      if (line.startsWith('#')) {
        final equals = line.indexOf('=');
        if (equals < 0) continue;
        final name = line.substring(1, equals).trim(), value = line.substring(equals + 1).trim();
        if (name == 'sent_id') sentId = value;
        if (name == 'text_en') translation = value;
      } else if (line.trim().isEmpty) {
        flush();
      } else {
        rows.add(line.split('\t'));
      }
    }
    flush();
  }
  if (heads.any((h) => h.isNotEmpty)) pack.layer('head', heads);
  if (relations.any((r) => r.isNotEmpty)) pack.layer('relation', relations);
  return ImportResult(pack, warnings);
}
