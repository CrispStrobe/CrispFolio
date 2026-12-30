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

int _cachedClassical(Pack pack, int token, List<Json> forms) {
  final raw = pack.layer(classicalLayer)?.value(token);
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
