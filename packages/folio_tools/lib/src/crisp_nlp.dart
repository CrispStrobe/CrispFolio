import 'dart:convert';

import 'package:crisp_language/classical.dart' show classicalStemPos;
import 'package:folio_core/folio_core.dart';

import 'commands.dart' show Json;
import 'library.dart';

final _radicals = RegExp(r'^[ء-غف-ي](?:\.[ء-غف-ي]){2,3}$');

/// A lexical hint for display only. Preserve the document tag and dependency
/// tree, including a conjunction or preposition belonging to the first segment.
String? _stemHint(Json token, Json selected) {
  final pos = selected['pos'];
  if (token['classical_rule'] case final String rule) {
    final hint = classicalStemPos(
      token['text'] as String,
      rule,
      pos as String,
      selected['diac'] as String,
    );
    if (hint != null) return hint;
  }
  if (selected['source'] != 'lex' || !const {'noun', 'adj', 'verb'}.contains(pos)) {
    return null;
  }
  final stem = (pos as String).toUpperCase();
  final parts = token['segments'];
  final tags = token['segment_pos'];
  if (parts is! List) return null;
  if (token['pos'] == 'X' && parts.isEmpty && tags == null) return stem;
  if (parts.length != 2 ||
      tags is! List ||
      tags.length != 2 ||
      parts[1] is! String ||
      !isArabicWord(parts[1] as String) ||
      compose(parts.join()) != compose(token['text'] as String)) {
    return null;
  }
  final prefix = switch ((parts.first, tags.first)) {
    ('و', 'CCONJ') => selected['prc2'] == 'wa_conj',
    ('ف', 'CCONJ') => selected['prc2'] == 'fa_conj',
    ('ب', 'ADP') => selected['prc1'] == 'bi_prep',
    ('ل', 'ADP') => selected['prc1'] == 'li_prep',
    _ => false,
  };
  if (!prefix || token['pos'] != tags.first || tags.last != stem) return null;
  return stem;
}

/// Keep the native choice first. Alternative lemmas must share its grammar.
/// A second word class applies only to the selected lemma, never to the list.
({List<String> lemmas, String form, String pos, String? alternatePos, String? stemHint})?
arabicNlpMorphology(Json token) {
  final index = token['selected'];
  final analyses = token['analyses'];
  final source = token['text'];
  if (source is! String ||
      !isArabicWord(source) ||
      index is! int ||
      analyses is! List ||
      index < 0 ||
      index >= analyses.length) {
    return null;
  }
  final selected = analyses[index];
  if (selected is! Json) return null;
  final lemma = selected['lex'], form = selected['diac'], pos = selected['pos'];
  if (lemma is! String ||
      lemma.isEmpty ||
      form is! String ||
      pos is! String ||
      pos.isEmpty ||
      !compatibleArabicReading(source, form)) {
    return null;
  }
  final lemmas = {compose(lemma): lemma};
  String? alternatePos;
  final counterpart = switch (pos) {
    'noun' => 'adj',
    'adj' => 'noun',
    _ => null,
  };
  for (final other in analyses) {
    if (other is! Json ||
        identical(other, selected) ||
        other.length != selected.length ||
        !sameArabicReading(other['diac'], form)) {
      continue;
    }
    final lex = other['lex'];
    if (lex is! String || lex.isEmpty) continue;
    final crossClass = other['pos'] != pos;
    if (crossClass) {
      // CAMeL marks rationality differently on adjectives and nouns. Require
      // an explicit shared root, case and lemma before ignoring that feature.
      final root = selected['root'];
      if (counterpart == null ||
          other['pos'] != counterpart ||
          compose(lex) != compose(lemma) ||
          root is! String ||
          !_radicals.hasMatch(root) ||
          !const {'n', 'g', 'a'}.contains(selected['cas']) ||
          !const {'r', 'i', 'n'}.contains(selected['rat']) ||
          !const {'r', 'i', 'n'}.contains(other['rat'])) {
        continue;
      }
    }
    final agrees = selected.entries.every(
      (e) =>
          e.key == 'diac' ||
          e.key == 'lex' ||
          (crossClass && (e.key == 'pos' || e.key == 'rat')) ||
          (other.containsKey(e.key) && other[e.key] == e.value),
    );
    if (!agrees) continue;
    if (crossClass) {
      alternatePos = counterpart;
    } else {
      lemmas.putIfAbsent(compose(lex), () => lex);
    }
  }
  return (
    lemmas: lemmas.values.toList(),
    form: form,
    pos: pos,
    alternatePos: alternatePos,
    stemHint: _stemHint(token, selected),
  );
}

/// Validate native byte ranges against the exact passage, without normalization.
Json parseCrispNlp(String source, String output) {
  final Object? result = jsonDecode(output);
  // The standalone crisp-ar helper emits native JSON directly. The full
  // crispnlp CLI supplies a parallel reading for each native token.
  if (result case {'native': final Json native, 'readings': final List<Object?> readings}) {
    final doc = _validate(source, native);
    final tokens = (doc['tokens']! as List<Object?>).cast<Json>();
    if (tokens.length != readings.length) {
      throw UserError('Invalid token in the CrispNLP analysis.');
    }
    final enriched = <Json>[];
    for (final (i, token) in tokens.indexed) {
      final reading = readings[i];
      if (reading is! Json || reading['lemma'] is! String || reading['feats'] is! String) {
        throw UserError('Invalid token in the CrispNLP analysis.');
      }
      enriched.add({
        ...token,
        'lemma': reading['lemma'],
        'feats': reading['feats'],
        if (reading['upos'] case final String pos when pos.isNotEmpty) 'pos': pos,
      });
    }
    return {...doc, 'tokens': enriched, 'readings': readings};
  }
  return _validate(source, result);
}

Json _validate(String source, Object? doc) {
  final utf = utf8.encode(source);
  if (doc is! Json || doc['text'] != source || doc['tokens'] is! List<Object?>) {
    throw UserError('CrispNLP returned a different passage.');
  }
  final tokens = doc['tokens']! as List<Object?>;
  var previous = 0;
  for (final item in tokens) {
    final segmentPos = item is Json ? item['segment_pos'] : null;
    if (item case {
      'start': final int start,
      'end': final int end,
      'text': final String word,
      'head': final int head,
      'dep': final String relation,
      'pos': final String pos,
      'segments': final List<Object?> parts,
    }) {
      if (start >= previous &&
          end > start &&
          end <= utf.length &&
          head >= 0 &&
          head < tokens.length &&
          relation.isNotEmpty &&
          pos.isNotEmpty &&
          parts.every((p) => p is String) &&
          (segmentPos == null ||
              segmentPos is List<Object?> &&
                  parts.length > 1 &&
                  segmentPos.length == parts.length &&
                  segmentPos.every((p) => p is String && p.isNotEmpty) &&
                  parts.join() == word) &&
          utf8.decode(utf.sublist(start, end)) == word &&
          utf8.decode(utf.sublist(previous, start)).trim().isEmpty) {
        previous = end;
        continue;
      }
    }
    throw UserError('Invalid token in the CrispNLP analysis.');
  }
  if (utf8.decode(utf.sublist(previous)).trim().isNotEmpty) {
    throw UserError('CrispNLP returned a different passage.');
  }
  return doc;
}

/// A second reading of vocalized Arabic. Skip only vowel signs, shadda,
/// sukun and superscript alif attached to Arabic letters. Do not fold letters,
/// remove hamza or rewrite the edition. Native offsets are UTF-8 bytes.
class ArabicNlpInput {
  ArabicNlpInput(this.source) {
    final buffer = StringBuffer();
    var before = 0, after = 0, attached = false;
    for (final rune in source.runes) {
      final size = rune < 128
          ? 1
          : rune < 2048
          ? 2
          : rune < 65536
          ? 3
          : 4;
      before += size;
      if (attached && (rune >= 0x64b && rune <= 0x652 || rune == 0x670)) {
        // A removed sign belongs to the preceding letter, including when
        // the next retained character starts another token.
        _original[after] = before;
        continue;
      }
      attached =
          rune >= 0x621 && rune <= 0x64a ||
          rune == 0x671 ||
          attached && rune >= 0x653 && rune <= 0x655;
      buffer.writeCharCode(rune);
      after += size;
      _original[after] = before;
    }
    input = buffer.toString();
  }

  final String source;
  late final String input;
  final _original = <int, int>{0: 0};

  /// Translate edition word boundaries for a prediction without vowel marks.
  Map<int, int> get modelOffsets => {for (final e in _original.entries) e.value: e.key};

  /// Keep model spelling explicit and revalidate the complete source ranges.
  Json restore(Json document) {
    _validate(input, document);
    if (input == source) return document;
    final bytes = utf8.encode(source);
    final words = <Json>[];
    for (final word in (document['tokens']! as List<Object?>).cast<Json>()) {
      final start = _original[word['start']], end = _original[word['end']];
      if (start == null || end == null || start >= end) {
        throw UserError('Invalid token in the CrispNLP analysis.');
      }
      words.add({
        ...word,
        'modelText': word['text'],
        'start': start,
        'end': end,
        'text': utf8.decode(bytes.sublist(start, end)),
      });
    }
    return _validate(source, {
      ...document,
      'inputMode': 'arabic-without-vowel-marks',
      'text': source,
      'tokens': words,
    });
  }
}

/// UTF-8 ranges in the edition's own passage text, excluding gaps and
/// punctuation. A written word can consist of several morphological tokens.
Iterable<({int start, int end, int from, int to})> editionWordSpans(Pack pack, int passage) sync* {
  final text = pack.layer('text')!, gap = pack.layer('after')!;
  var byte = utf8.encode(pack.lead(passage)).length;
  for (var t = pack.start(passage); t < pack.end(passage);) {
    final from = t, start = byte;
    final (_, to) = pack.writtenWord(t);
    for (; t < to; t++) {
      byte += utf8.encode(text.value(t)).length;
    }
    if (byte > start) yield (start: start, end: byte, from: from, to: to);
    byte += utf8.encode(gap.value(to - 1)).length;
  }
}

/// A punctuation-delimited sentence. Keep the unmodified model document
/// sentence-relative, but match its tokens to edition layers by passage byte.
class ArabicNlpSentence {
  ArabicNlpSentence._(this.text, this.byteStart);
  final String text;
  final int byteStart;
  late final int byteEnd = byteStart + utf8.encode(text).length;

  static final _stop = RegExp(r'[.؟?!…۔]');
  static bool endsAt(String gap) => _stop.hasMatch(gap);

  static ArabicNlpSentence? at(Pack book, int passage, int token) {
    if (token < book.start(passage) || token >= book.end(passage)) return null;
    final after = book.layer('after')!;
    var first = book.start(passage), start = 0;
    for (final span in editionWordSpans(book, passage)) {
      final gap = after.value(span.to - 1);
      if (span.to < book.end(passage) && !endsAt(gap)) continue;
      if (token < span.to) {
        final lead = first == book.start(passage) ? book.lead(passage) : '';
        return ArabicNlpSentence._('$lead${book.text(first, span.to)}', start);
      }
      first = span.to;
      start = span.end + utf8.encode(gap).length;
    }
    return null;
  }

  /// Only for joining against edition tags and CAMeL candidates. Head indices
  /// stay local to the model token list, even if the same sentence repeats.
  Json forEdition(Pack book, int passage, Json document) {
    if (document['text'] != text || document['sentenceByteStart'] != byteStart) {
      throw UserError('CrispNLP returned a different passage.');
    }
    return {
      'text': book.passageText(passage),
      'tokens': [
        for (final token in (document['tokens']! as List).cast<Json>())
          {
            ...token,
            'start': (token['start'] as int) + byteStart,
            'end': (token['end'] as int) + byteStart,
          },
      ],
    };
  }
}

/// The worker decodes candidate JSON off the UI thread. Only submit entire,
/// unpointed, unedited words. Missing spans break the worker's context.
String? arabicRankInput(
  Pack pack,
  int passage, {
  ArabicNlpInput? input,
  ArabicNlpSentence? sentence,
}) {
  final layer = pack.layer('camelCandidates');
  if (layer == null || pack.info.language != 'ar') return null;
  final offsets = input?.modelOffsets;
  final base = sentence?.byteStart ?? 0;
  final text = pack.layer('text')!;
  final rows = <List<Object>>[];
  final letters = RegExp(r'^[ء-غف-ي]+$');
  var size = 0;
  for (final span in editionWordSpans(pack, passage)) {
    if (span.start < base || span.to != span.from + 1) continue;
    if (sentence != null && span.end > sentence.byteEnd) break;
    final word = text.value(span.from);
    if (!letters.hasMatch(word) || AddedMarks.of(pack, span.from)?.chosen == true) continue;
    final raw = layer.value(span.from);
    if (raw.isEmpty || raw.length > 128 * 1024) continue;
    size += raw.length;
    if (size > 4 * 1024 * 1024) return null;
    final start = offsets == null ? span.start - base : offsets[span.start - base];
    final end = offsets == null ? span.end - base : offsets[span.end - base];
    if (start != null && end != null) rows.add([start, end, word, raw]);
  }
  return rows.isEmpty ? null : jsonEncode(rows);
}

/// Never transfer a token's analysis to a different edition, a partial
/// segment, or a token with just the same spelling elsewhere in the verse.
Map<int, List<String>> matchingEditionTags(Pack pack, int passage, Json document) {
  if (document['text'] != pack.passageText(passage)) return const {};
  final tag = pack.layer('tag'), pos = pack.layer('pos'), morph = pack.layer('morph');
  if (tag == null && pos == null && morph == null) return const {};
  final index = {
    for (final (i, token) in (document['tokens']! as List<Object?>).cast<Json>().indexed)
      if (token['start'] is int && token['end'] is int) (token['start'], token['end']): i,
  };
  final matches = <int, List<String>>{};
  for (final span in editionWordSpans(pack, passage)) {
    final i = index[(span.start, span.end)];
    if (i == null) continue;
    final labels = <String>[];
    for (var t = span.from; t < span.to; t++) {
      final label = [
        tag?.value(t),
        pos?.value(t),
        morph?.value(t),
      ].whereType<String>().where((s) => s.isNotEmpty).firstOrNull;
      if (label != null) labels.add(label);
    }
    if (labels.length == span.to - span.from) matches[i] = labels;
  }
  return matches;
}
