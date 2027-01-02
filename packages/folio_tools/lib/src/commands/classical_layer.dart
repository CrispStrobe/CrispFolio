part of '../commands.dart';

const classicalLayer = 'crispNlpClassical1';

/// Bind the suggestion to the candidate and the rule's local context.
/// An editorial change or a new chosen reading invalidates it.
String? _classicalContext(Pack pack, int token) {
  final passage = pack.passageOf(token);
  final text = pack.layer('text')!, after = pack.layer('after')!;
  final words = <String>[];
  final start = math.max(pack.start(passage), token - 6);
  for (var i = start; i < math.min(pack.end(passage), token + 7); i++) {
    if (AddedMarks.of(pack, i)?.chosen == true) return null;
    words.addAll([text.value(i), after.value(i)]);
  }
  return sha256
      .convert(utf8.encode(jsonEncode([token - start, words])))
      .toString()
      .substring(0, 24);
}

String classicalSuggestion(Pack pack, int token, int index, Json reading, String rule) {
  final context = _classicalContext(pack, token);
  if (context == null) return '';
  return jsonEncode([
    index,
    reading['diac'],
    reading['lex'],
    reading['pos'],
    reading['cas'],
    context,
    rule,
  ]);
}

int _cachedClassical(Pack pack, int token, List<Json> forms, String? raw) {
  if (raw == null || raw.isEmpty || raw.length > 1024) return -1;
  try {
    if (jsonDecode(raw) case [final int i, final String diac, _, _, _, _, final String rule]) {
      if (rule.startsWith('ichkil:')) {
        final parts = rule.split(':');
        if (parts.length != 5 ||
            _ichkilFingerprint(
                  pack,
                  token,
                  int.tryParse(parts[1]) ?? -1,
                  int.tryParse(parts[2]) ?? -1,
                ) !=
                parts[3]) {
          return -1;
        }
      }
      if (i >= 0 &&
          i < forms.length &&
          rule.isNotEmpty &&
          compatibleArabicReading(pack.layer('text')!.value(token), diac) &&
          raw == classicalSuggestion(pack, token, i, forms[i], rule)) {
        return i;
      }
    }
  } on FormatException {
    // An unknown or damaged optional layer cannot supersede the Dart reader.
  }
  return -1;
}

/// Resolve live choices against the actual edition after restoring offsets.
/// Persist neither model tokens nor indices in the edition.
Map<int, String> arabicEditionSuggestions(
  Pack pack,
  int passage,
  Json document, {
  void Function(int index, Json reading, String rule)? onReading,
}) {
  final layer = pack.layer('camelCandidates');
  if (layer == null || document['text'] != pack.passageText(passage)) return const {};
  final cached = pack.layer(classicalLayer);
  final matched = {
    for (final (i, t) in (document['tokens'] as List).cast<Json>().indexed)
      if (cached != null || t['editionRank'] != null) (t['start'], t['end']): (i, t),
  };
  if (matched.isEmpty) return const {};
  final hints = <int, String>{};
  for (final span in editionWordSpans(pack, passage)) {
    if (span.to != span.from + 1) continue;
    final match = matched[(span.start, span.end)];
    if (match == null) continue;
    final (i, t) = match;
    final word = pack.layer('text')!.value(span.from);
    if (t['text'] != word || !RegExp(r'^[ء-غف-ي]+$').hasMatch(word)) continue;
    final stored = cached?.value(span.from);
    if (stored != null && stored.contains('"ichkil:')) {
      final forms = decodeArabicCandidates(layer.value(span.from));
      final n = _cachedClassical(pack, span.from, forms, stored);
      if (n >= 0) {
        final rule = (jsonDecode(stored) as List).last as String;
        hints[span.from] = stored;
        onReading?.call(i, forms[n], rule.split(':').last);
        continue;
      }
    }
    if (t['editionRank'] case [
      final int n,
      final String rule,
    ] when n >= 0 && rule.isNotEmpty && rule.length <= 80) {
      final forms = decodeArabicCandidates(layer.value(span.from));
      if (n >= forms.length ||
          forms[n]['diac'] is! String ||
          !compatibleArabicReading(word, forms[n]['diac'] as String)) {
        continue;
      }
      final hint = classicalSuggestion(pack, span.from, n, forms[n], rule);
      if (hint.isNotEmpty) {
        hints[span.from] = hint;
        onReading?.call(i, forms[n], rule);
      }
    }
  }
  return hints;
}

String? _editionFingerprint(Pack pack, int token) {
  final context = _classicalContext(pack, token);
  final layer = pack.layer('camelCandidates');
  if (context == null || layer == null) return null;
  return sha256
      .convert(
        utf8.encode(
          jsonEncode([pack.info.id, pack.info.revision, token, context, layer.value(token)]),
        ),
      )
      .toString();
}

// Munqidh 1.8: إنما blocks government by إن. مطلوبي is a singular
// substantive with a possessive suffix; العلم is its nominative predicate.
// The next two instances of العلم are respectively genitive and accusative.
int _reviewedReading(Pack pack, int token, List<Json> forms) {
  if (pack.info.id != 'munqidh') return -1;
  if (_munqidhReview[token] case (final first, final end, final index, final digest)) {
    if (index >= forms.length || _ichkilFingerprint(pack, token, first, end) != digest) return -1;
    // The public ranking API can also receive a filtered or reordered list.
    final raw = pack.layer('camelCandidates')!.value(token);
    final original = decodeArabicCandidates(raw)[index];
    return jsonEncode(forms[index]) == jsonEncode(original) ? index : -1;
  }
  final review = switch (token) {
    458 => ('2a00e2df0988f5c13fb071c03f843cdd68bc53ea92a8edc0d0624d7cf83e65b7', 'مَطْلُوبِي'),
    459 => ('d0272d9d5ea167c765f15347552ff6ad29ea50df512b2b107cc9f94bbb134f3e', 'العِلْمُ'),
    _ => null,
  };
  if (review == null || _editionFingerprint(pack, token) != review.$1) return -1;
  return forms.indexWhere(
    (f) => f['diac'] == review.$2 && f['cas'] == 'n' && f['num'] == 's' && f['pos'] == 'noun',
  );
}

/// Map a native document to the edition's indices. Native candidate order
/// and token boundaries may differ. Never transfer an ambiguous analysis.
Map<int, String> ichkilSuggestions(Pack pack, int start, int end, Json doc) {
  final layer = pack.layer('camelCandidates');
  if (layer == null ||
      start < 0 ||
      end > pack.tokenCount ||
      start >= end ||
      pack.passageOf(start) != pack.passageOf(end - 1) ||
      end - start > 45) {
    return const {};
  }
  final text = pack.layer('text')!;
  final words = [for (var i = start; i < end; i++) text.value(i)];
  final tokens = doc['tokens'];
  if (doc['text'] != words.join(' ') || tokens is! List || tokens.length != words.length) {
    return const {};
  }
  for (var j = 0; j < words.length; j++) {
    if (tokens[j] is! Json ||
        (tokens[j] as Json)['text'] != words[j] ||
        AddedMarks.of(pack, start + j)?.chosen == true) {
      return const {};
    }
  }
  final results = <int, String>{};
  for (final (j, token) in tokens.cast<Json>().indexed) {
    final rule = token['classical_rule'],
        selected = token['selected'],
        analyses = token['analyses'];
    if (rule is! String ||
        !RegExp(r'^[a-z-]{1,60}$').hasMatch(rule) ||
        selected is! int ||
        selected < 0 ||
        analyses is! List ||
        selected >= analyses.length) {
      continue;
    }
    final pick = analyses[selected];
    if (pick is! Json ||
        pick['diac'] is! String ||
        pick['lex'] is! String ||
        pick['pos'] is! String ||
        !compatibleArabicReading(words[j], pick['diac'] as String)) {
      continue;
    }
    final i = start + j;
    final raw = layer.value(i);
    if (raw.isEmpty) continue;
    final forms = decodeArabicCandidates(raw);
    final matches = [
      for (final (k, f) in forms.indexed)
        if (const ['lex', 'diac', 'pos', 'cas'].every((key) => (f[key] ?? '') == (pick[key] ?? '')))
          k,
    ];
    if (matches.length != 1) continue;
    final k = matches.single;
    final fingerprint = _ichkilFingerprint(pack, i, start, end);
    if (fingerprint == null) continue;
    final hint = classicalSuggestion(pack, i, k, forms[k], 'ichkil:$start:$end:$fingerprint:$rule');
    if (hint.isNotEmpty) results[i] = hint;
  }
  return results;
}

String? _ichkilFingerprint(Pack pack, int token, int start, int end) {
  if (start < 0 ||
      start > token ||
      end <= token ||
      end > pack.tokenCount ||
      end - start > 45 ||
      pack.passageOf(start) != pack.passageOf(end - 1)) {
    return null;
  }
  final id = _editionFingerprint(pack, token);
  if (id == null) return null;
  for (var i = start; i < end; i++) {
    if (AddedMarks.of(pack, i)?.chosen == true) return null;
  }
  return sha256.convert(utf8.encode(jsonEncode([id, pack.text(start, end)]))).toString();
}
