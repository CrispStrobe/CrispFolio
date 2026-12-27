import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// Imports analysed sentences in CoNLL-U, the format of Universal Dependencies
/// and of Coptic Scriptorium.
///
/// Every sentence is a passage, named by its `sent_id`, numbered by file so
/// that names stay unique, or by its place. If the files have [names], each
/// sentence is numbered below the name of its file instead, like `Ruth_1.4`.
/// Set [preserveSentIds] to use the original sentence IDs below those names.
/// Tokens keep their written form, lemma, word class, morphology and dependency.
/// An English translation in `# text_en` becomes a note. Paired [biose] files
/// add a `ner` token layer after checking the sentence and word alignment.
ImportResult importConllu(
  PackInfo info,
  Iterable<String> files, {
  List<String>? names,
  bool preserveSentIds = false,
  List<String>? biose,
}) {
  final pack = PackBuilder(info);
  final warnings = <String, int>{};
  final heads = <String>[], relations = <String>[], entities = <String>[];

  void warn(String problem) => warnings.update(problem, (n) => n + 1, ifAbsent: () => 1);

  for (final (index, file) in files.indexed) {
    final labels = biose == null ? null : _bioseSentences(biose[index]).iterator;
    var rows = <List<String>>[];
    var sentId = '';
    var sentence = 0;
    String? translation;

    void flush() {
      if (rows.isEmpty) return;
      final prefix = names?[index] ?? '${index + 1}';
      final identifier = (names == null || preserveSentIds) && sentId.isNotEmpty
          ? sentId
          : '${sentence + 1}';
      final ref = [if (prefix.isNotEmpty) prefix, identifier].join('.');
      final tags = labels == null ? null : _alignBiose(labels, rows, ref);
      var lostEntityParts = false;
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
          if (tags != null && parts.any((part) => tags[int.parse(part[0])] != 'O')) {
            lostEntityParts = true;
          }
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
      if (tags != null) {
        // A collapsed word can remove a boundary anywhere in a tagged span.
        if (lostEntityParts || tags.length != at.length) {
          warn('sentence without exact named entity alignment');
          entities.addAll(List.filled(pack.tokenCount - first, ''));
        } else {
          final byToken = {for (final MapEntry(key: id, value: t) in at.entries) t: tags[id]!};
          for (var t = first; t < pack.tokenCount; t++) {
            entities.add(byToken[t]!);
          }
        }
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
    if (labels?.moveNext() ?? false) {
      throw FormatException('BIOSE has extra sentences in ${names?[index] ?? index + 1}');
    }
  }
  if (heads.any((h) => h.isNotEmpty)) pack.layer('head', heads);
  if (relations.any((r) => r.isNotEmpty)) pack.layer('relation', relations);
  if (biose != null) pack.layer('ner', entities);
  return ImportResult(pack, warnings);
}

Iterable<List<List<String>>> _bioseSentences(String file) sync* {
  var rows = <List<String>>[];
  for (final line in const LineSplitter().convert(file)) {
    if (line.trim().isNotEmpty) {
      rows.add(line.split('\t'));
    } else if (rows.isNotEmpty) {
      yield rows;
      rows = [];
    }
  }
  if (rows.isNotEmpty) yield rows;
}

Map<int, String> _alignBiose(
  Iterator<List<List<String>>> labels,
  List<List<String>> rows,
  String ref,
) {
  final words = [
    for (final row in rows)
      if (int.tryParse(row[0]) != null) row,
  ];
  if (labels.moveNext() && labels.current.length == words.length) {
    final tags = <int, String>{};
    for (final (index, word) in words.indexed) {
      final label = labels.current[index];
      if (word.length < 2 || label.length != 2 || label[0] != word[1] || label[1].isEmpty) {
        break;
      }
      tags[int.parse(word[0])] = label[1];
    }
    if (tags.length == words.length) return tags;
  }
  throw FormatException('BIOSE words do not match CoNLL-U in $ref');
}
