import 'dart:convert';

import 'commands.dart' show Json;
import 'library.dart';

/// Validate native byte ranges against the exact passage, without normalization.
Json parseCrispNlp(String source, String output) {
  final doc = jsonDecode(output);
  final utf = utf8.encode(source);
  if (doc is! Json || doc['text'] != source || doc['tokens'] is! List<Object?>) {
    throw UserError('CrispNLP returned a different passage.');
  }
  final tokens = doc['tokens']! as List<Object?>;
  var previous = 0;
  for (final item in tokens) {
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
