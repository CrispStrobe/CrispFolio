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
  final matched = {
    for (final (i, t) in (document['tokens'] as List).cast<Json>().indexed)
      if (t['editionRank'] != null) (t['start'], t['end']): (i, t),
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
