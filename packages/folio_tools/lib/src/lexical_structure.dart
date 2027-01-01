import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Reads the structured lexical record attached to a dictionary [passage].
///
/// New imports write an explicit `lexical` annotation. Older packs are read
/// conservatively from their `teiSense` definition markers, WordNet annotation
/// spans, or finally the whole article as one provisional sense. That fallback
/// never invents sense boundaries that the source did not provide.
LexicalEntryRecord lexicalEntryRecord(Pack dictionary, int passage) {
  final start = dictionary.start(passage);
  final end = dictionary.end(passage);
  final text = dictionary.layer('text');
  final info = dictionary.info;
  final ref = dictionary.refs[passage];

  for (final annotation in dictionary.annotationsOf(passage)) {
    if (annotation.type != 'lexical') continue;
    final raw = annotation.data['json'];
    if (raw == null || raw.isEmpty) continue;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final record = LexicalEntryRecord.fromJson(decoded.cast<String, Object?>());
        if (record.senses.isNotEmpty || record.forms.isNotEmpty) return record;
      }
    } on FormatException {
      // A malformed annotation must not hide the readable article.
    }
  }

  final headword =
      dictionary.layer('lemma')?.value(start) ??
      (text == null || start >= end ? ref : text.value(start));
  final provisional = _provisional(info);
  if (text == null || start >= end) {
    return LexicalEntryRecord(
      id: ref,
      headword: headword,
      language: info.language,
      structure: 'fallback',
      provisional: true,
    );
  }

  // A headword is the first token in imported articles; body lines follow it.
  var bodyStart = start + 1;
  if (bodyStart > end) bodyStart = end;

  final senses = <LexicalSenseRecord>[];
  final teiSense = dictionary.layer('teiSense');
  final hasTeiSenses =
      teiSense != null &&
      [for (var t = bodyStart; t < end; t++) teiSense.value(t)].any((v) => v == '1');
  if (hasTeiSenses) {
    StringBuffer? current;
    var order = 0;
    for (var t = bodyStart; t < end; t++) {
      final line = text.value(t).trim();
      if (line.isEmpty) continue;
      if (teiSense.value(t) == '1') {
        if (current != null) {
          order++;
          _addSense(senses, ref, order, current.toString(), provisional);
        }
        current = StringBuffer(line);
      } else if (current != null) {
        current
          ..writeln()
          ..write(line);
      }
    }
    if (current != null) {
      order++;
      _addSense(senses, ref, order, current.toString(), provisional);
    }
  }

  var hasWordnet = false;
  if (senses.isEmpty) {
    final wordnet = [
      for (final a in dictionary.annotationsOf(passage))
        if (a.type == 'wordnet') a,
    ]..sort((a, b) => a.start.compareTo(b.start));
    if (wordnet.isNotEmpty) {
      hasWordnet = true;
      var order = 0;
      for (final a in wordnet) {
        final from = a.start.clamp(bodyStart, end);
        final to = a.end.clamp(from, end);
        if (from >= to) continue;
        final definition = [
          for (var t = from; t < to; t++)
            if (text.value(t).trim().isNotEmpty) text.value(t).trim(),
        ].join('\n');
        if (definition.isEmpty) continue;
        order++;
        final labels = <String>[
          if (a.data['sense']?.isNotEmpty == true) 'sense ${a.data['sense']}',
          if (a.data['synset']?.isNotEmpty == true) 'synset ${a.data['synset']}',
          if (a.data['ili']?.isNotEmpty == true) 'ILI ${a.data['ili']}',
          if (a.data['pos']?.isNotEmpty == true) a.data['pos']!,
        ];
        senses.add(
          LexicalSenseRecord(
            id: a.data['sense']?.isNotEmpty == true ? a.data['sense']! : '$ref.s$order',
            order: order,
            definition: definition,
            labels: labels,
            provisional: a.data['definition_status'] == 'unreviewed',
          ),
        );
      }
    }
  }

  if (senses.isEmpty) {
    final definition = [
      for (var t = bodyStart; t < end; t++)
        if (text.value(t).trim().isNotEmpty) text.value(t).trim(),
    ].join('\n');
    if (definition.isNotEmpty) {
      _addSense(senses, ref, 1, definition, true);
    }
  }
  return LexicalEntryRecord(
    id: ref,
    headword: headword,
    language: info.language,
    senses: senses,
    structure: hasTeiSenses
        ? 'teiSense'
        : hasWordnet
        ? 'wordnet'
        : 'fallback',
    provisional: provisional,
  );
}

void _addSense(
  List<LexicalSenseRecord> out,
  String ref,
  int order,
  String definition,
  bool provisional,
) {
  final clean = definition.trim();
  if (clean.isEmpty) return;
  out.add(
    LexicalSenseRecord(
      id: '$ref.s$order',
      order: order,
      definition: clean,
      provisional: provisional,
    ),
  );
}

bool _provisional(PackInfo info) {
  final words = '${info.title} ${info.edition} ${info.notes.join(' ')}'.toLowerCase();
  return words.contains('needs_review') ||
      words.contains('needs review') ||
      words.contains('ocr,') ||
      words.contains('ocr ');
}

/// Candidate lemmas for a written [form], read from installed form lists and
/// Wiktionary inflection tables. These are candidates, not a claim that every
/// occurrence of the form belongs to every returned lemma.
///
/// The result is cached per opened table and folded query. The returned list
/// is ranked by the table's observed/weighted frequency and capped by [limit].
Future<List<LexicalFormRecord>> lexicalFormLemmas(
  Library library,
  String language,
  String form, {
  int limit = 20,
}) async {
  if (form.trim().isEmpty || limit <= 0) return const [];
  final wantedLanguage = language.split('-').first;
  final foldedQuery = fold(form.trim(), wantedLanguage);
  if (foldedQuery.isEmpty) return const [];
  final found = <String, LexicalFormRecord>{};
  for (final info in library.packs) {
    if (info.language.split('-').first != wantedLanguage) continue;
    if (info.references != 'forms' && !info.id.startsWith('inflection-')) continue;
    final pack = await library.open(info.id);
    final cache = _formCache[pack] ??= {};
    final key = '$wantedLanguage|$foldedQuery';
    final cached = cache[key];
    if (cached != null) {
      for (final row in cached) {
        final existing = found[row.lemma ?? ''];
        if (existing == null || (row.weight ?? 0) > (existing.weight ?? 0)) {
          found[row.lemma ?? ''] = row;
        }
      }
      continue;
    }
    final text = pack.layer('text');
    if (text == null) continue;
    final weights = pack.layer('n');
    final weightsByLemma = <String, double>{};
    for (var t = 0; t < pack.tokenCount; t++) {
      if (fold(text.value(t), wantedLanguage) != foldedQuery) continue;
      final passage = pack.passageOf(t);
      final lemma = pack.refs[passage].replaceFirst(RegExp(r'~\d+$'), '');
      final weight = double.tryParse(weights?.value(t) ?? '') ?? 1;
      weightsByLemma.update(lemma, (n) => n + weight, ifAbsent: () => weight);
    }
    final rows = [
      for (final MapEntry(:key, :value) in weightsByLemma.entries)
        LexicalFormRecord(
          form: form.trim(),
          lemma: key,
          source: info.id,
          weight: value,
          provisional: false,
        ),
    ]..sort((a, b) => (b.weight ?? 0).compareTo(a.weight ?? 0));
    cache[key] = rows;
    for (final row in rows) {
      final existing = found[row.lemma ?? ''];
      if (existing == null || (row.weight ?? 0) > (existing.weight ?? 0)) {
        found[row.lemma ?? ''] = row;
      }
    }
  }
  final ranked = found.values.toList()..sort((a, b) => (b.weight ?? 0).compareTo(a.weight ?? 0));
  return ranked.take(limit).toList(growable: false);
}

final _formCache = Expando<Map<String, List<LexicalFormRecord>>>('lexicalForms');
