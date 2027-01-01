import 'dart:convert';
import 'dart:typed_data';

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
  final detectedPos = entryPosOf(dictionary, passage);
  final anns = dictionary.annotationsOf(passage).toList(growable: false);

  final provisional = _provisional(info);
  for (final annotation in anns) {
    if (annotation.type != 'lexical') continue;
    final raw = annotation.data['json'];
    if (raw == null || raw.isEmpty) continue;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final record = LexicalEntryRecord.fromJson(decoded.cast<String, Object?>());
        if (record.senses.isNotEmpty || record.forms.isNotEmpty) {
          final expandedSenses = _expandLatinWordNetLexicalSenses(record.senses);
          final needsPos = (record.partOfSpeech ?? '').isEmpty && detectedPos.isNotEmpty;
          final needsProvisional = provisional && !record.provisional;
          if (needsPos || needsProvisional || !identical(expandedSenses, record.senses)) {
            return LexicalEntryRecord(
              id: record.id,
              headword: record.headword,
              language: record.language,
              partOfSpeech: needsPos ? detectedPos : record.partOfSpeech,
              senses: expandedSenses,
              forms: record.forms,
              structure: record.structure,
              provisional: record.provisional || provisional,
              notes: record.notes,
            );
          }
          return record;
        }
      }
    } on FormatException {
      // A malformed annotation must not hide the readable article.
    }
  }

  final headword =
      dictionary.layer('lemma')?.value(start) ??
      (text == null || start >= end ? ref : text.value(start));
  if (text == null || start >= end) {
    return LexicalEntryRecord(
      id: ref,
      headword: headword,
      language: info.language,
      partOfSpeech: detectedPos.isNotEmpty ? detectedPos : null,
      structure: 'fallback',
      provisional: true,
    );
  }

  // A headword is the first token in imported articles; body lines follow it.
  var bodyStart = start + 1;
  if (bodyStart > end) bodyStart = end;

  final senses = <LexicalSenseRecord>[];
  var hasExplicitSense = false;

  // Explicit `sense` annotations (e.g. UBS Greek/Hebrew dictionaries, Ramminger).
  final senseAnns = [
    for (final a in anns)
      if (a.type == 'sense') a,
  ];
  if (senseAnns.isNotEmpty) {
    var order = 0;
    for (final a in senseAnns) {
      final gloss = (a.data['gloss'] ?? '').trim();
      final explicitDef = (a.data['definition'] ?? a.data['text'] ?? '').trim();
      final spanText = a.end > a.start ? dictionary.text(a.start, a.end).trim() : '';
      final definition = explicitDef.isNotEmpty
          ? explicitDef
          : (spanText.isNotEmpty ? spanText : gloss);
      if (definition.isEmpty) continue;
      order++;
      final domain = (a.data['domain'] ?? a.data['label'] ?? '').trim();
      final statusRaw = (a.data['status'] ?? '').trim().toLowerCase();
      final labels = <String>[
        if (domain.isNotEmpty) domain,
        if (gloss.isNotEmpty && gloss != definition) gloss,
      ];
      final id = (a.data['id'] ?? '').trim();
      senses.add(
        LexicalSenseRecord(
          id: id.isNotEmpty ? id : '$ref.s$order',
          order: order,
          definition: definition,
          labels: labels,
          provisional: provisional || statusRaw == 'candidate' || statusRaw == 'needs_review',
        ),
      );
    }
    hasExplicitSense = senses.isNotEmpty;
  }

  // Older Abbott-Smith packs store hierarchical sense paths in `sensePath`.
  if (senses.isEmpty) {
    final sensePath = dictionary.layer('sensePath');
    if (sensePath != null) {
      var order = 0;
      for (var t = bodyStart; t < end; t++) {
        final path = sensePath.value(t).trim();
        if (path.isEmpty) continue;
        final line = text.value(t).trim();
        if (line.isEmpty) continue;
        order++;
        senses.add(
          LexicalSenseRecord(
            id: '$ref.$path',
            order: order,
            definition: line,
            labels: [path],
            provisional: provisional,
          ),
        );
      }
      hasExplicitSense = senses.isNotEmpty;
    }
  }

  var hasTeiSenses = false;
  if (senses.isEmpty) {
    final teiSense = dictionary.layer('teiSense');
    hasTeiSenses =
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
  }

  var hasWordnet = false;
  if (senses.isEmpty) {
    final wordnet = [
      for (final a in anns)
        if (a.type == 'wordnet') a,
    ]..sort((a, b) => a.start.compareTo(b.start));
    if (wordnet.isNotEmpty) {
      hasWordnet = true;
      var order = 0;
      for (final a in wordnet) {
        final from = a.start.clamp(bodyStart, end);
        final to = a.end.clamp(from, end);
        if (from >= to) continue;
        final definition = dictionary.text(from, to).trim();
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

  var numbered = false;
  if (senses.isEmpty) {
    final bodyText = bodyStart < end ? dictionary.text(bodyStart, end) : '';
    final lines = [
      for (final line in bodyText.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final starts = [
      for (final (i, line) in lines.indexed)
        if (hasLeadingSenseMarker(line)) i,
    ];
    if (starts.length >= 2) {
      numbered = true;
      for (final (i, from) in starts.indexed) {
        final to = i + 1 < starts.length ? starts[i + 1] : lines.length;
        _addSense(senses, ref, i + 1, lines.sublist(from, to).join('\n'), provisional);
      }
    } else if (lines.isNotEmpty) {
      _addSense(senses, ref, 1, lines.join('\n'), true);
    }
  }
  return LexicalEntryRecord(
    id: ref,
    headword: headword,
    language: info.language,
    partOfSpeech: detectedPos.isNotEmpty ? detectedPos : null,
    senses: _expandLatinWordNetLexicalSenses(senses),
    structure: hasExplicitSense
        ? 'explicit'
        : hasTeiSenses
        ? 'teiSense'
        : hasWordnet
        ? 'wordnet'
        : numbered
        ? 'numbered'
        : 'fallback',
    provisional: provisional,
  );
}

List<LexicalSenseRecord> _expandLatinWordNetLexicalSenses(List<LexicalSenseRecord> senses) {
  if (!senses.any((s) => latinSynsetPos(s.definition) != null)) return senses;
  final out = <LexicalSenseRecord>[];
  var order = 0;
  for (final s in senses) {
    if (latinSynsetPos(s.definition) == null) {
      order++;
      out.add(
        LexicalSenseRecord(
          id: s.id,
          order: order,
          definition: s.definition,
          labels: s.labels,
          examples: s.examples,
          provisional: s.provisional,
        ),
      );
      continue;
    }
    final parts = latinSynsets(s.definition).toList(growable: false);
    for (var j = 0; j < parts.length; j++) {
      final syn = parts[j];
      final posTag = latinSynsetPos(syn);
      final normPos = posTag == null ? '' : normalizeLexiconPos(posTag);
      order++;
      out.add(
        LexicalSenseRecord(
          id: parts.length == 1 ? s.id : '${s.id}.${j + 1}',
          order: order,
          definition: syn,
          labels: [
            if (normPos.isNotEmpty && !s.labels.any((l) => matchesLexiconPos(l, normPos))) normPos,
            ...s.labels,
          ],
          examples: s.examples,
          provisional: s.provisional,
        ),
      );
    }
  }
  return out;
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
    final forms = pack.layer('form') ?? pack.layer('text~');
    final text = pack.layer('text');
    if (text == null) continue;
    final weights = pack.layer('n');
    final weightsByLemma = <String, double>{};
    void take(int t) {
      final passage = pack.passageOf(t);
      final lemma = pack.refs[passage].replaceFirst(RegExp(r'~\d+$'), '');
      final weight = double.tryParse(weights?.value(t) ?? '') ?? 1;
      weightsByLemma.update(lemma, (n) => n + weight, ifAbsent: () => weight);
    }

    if (forms != null) {
      final term = forms.terms.lowerBound(foldedQuery);
      if (term < forms.terms.length && forms.terms[term] == foldedQuery) {
        if (forms.indexed) {
          final positions = Uint32List(forms.count(term));
          forms.positions(term, positions, 0);
          for (final t in positions) {
            take(t);
          }
        } else {
          for (var t = 0; t < pack.tokenCount; t++) {
            if (forms.id(t) == term) take(t);
          }
        }
      }
    } else {
      for (var t = 0; t < pack.tokenCount; t++) {
        if (fold(text.value(t), wantedLanguage) == foldedQuery) take(t);
      }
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

/// Forms of a dictionary lemma from installed form lists and Wiktionary
/// inflection tables. Unlike [lexicalFormLemmas], this walks from the lemma to
/// its recorded forms for display beside a dictionary article.
Future<List<LexicalFormRecord>> lexicalFormsForLemma(
  Library library,
  String language,
  String lemma, {
  int limit = 100,
}) async {
  final wantedLanguage = language.split('-').first;
  final wanted = fold(lemma.trim(), wantedLanguage);
  if (wanted.isEmpty || limit <= 0) return const [];
  final found = <String, LexicalFormRecord>{};
  for (final info in library.packs) {
    if (info.language.split('-').first != wantedLanguage) continue;
    if (info.references != 'forms' && !info.id.startsWith('inflection-')) continue;
    final pack = await library.open(info.id);
    final cache = _lemmaFormCache[pack] ??= {};
    final key = wanted;
    var rows = cache[key];
    if (rows == null) {
      // A wildcard lookup can return dozens of headwords from one table.
      // Index its folded references once instead of rescanning for each hit.
      final byLemma = _lemmaPassages[pack] ??= _indexLemmas(pack, wantedLanguage);
      final passages = byLemma[wanted] ?? const <int>[];
      final text = pack.layer('text'), weights = pack.layer('n');
      rows = [];
      for (final passage in passages) {
        final ref = pack.refs[passage];
        final seen = <String>{};
        for (var t = pack.start(passage); t < pack.end(passage); t++) {
          final form = text?.value(t).trim() ?? '';
          if (form.isEmpty || !seen.add(form)) continue;
          rows.add(
            LexicalFormRecord(
              form: form,
              lemma: cleanRef(ref),
              source: info.id,
              weight: double.tryParse(weights?.value(t) ?? '') ?? 1,
            ),
          );
        }
      }
      rows.sort((a, b) => (b.weight ?? 0).compareTo(a.weight ?? 0));
      cache[key] = rows;
    }
    for (final row in rows) {
      final keyForm = row.form.toLowerCase();
      final existing = found[keyForm];
      if (existing == null || (row.weight ?? 0) > (existing.weight ?? 0)) {
        found[keyForm] = row;
      }
    }
  }
  final ranked = found.values.toList()..sort((a, b) => (b.weight ?? 0).compareTo(a.weight ?? 0));
  return ranked.take(limit).toList(growable: false);
}

final _lemmaPassages = Expando<Map<String, List<int>>>('lemmaPassages');

Map<String, List<int>> _indexLemmas(Pack pack, String language) {
  final index = <String, List<int>>{};
  for (var p = 0; p < pack.passageCount; p++) {
    final key = fold(cleanRef(pack.refs[p]), language);
    (index[key] ??= []).add(p);
  }
  return index;
}

String cleanRef(String ref) => ref.replaceFirst(RegExp(r'~\d+$'), '');

final _lemmaFormCache = Expando<Map<String, List<LexicalFormRecord>>>('lemmaForms');
