/// A word in running text: letters with their marks, and digits. An apostrophe
/// or joiner belongs to a word only inside it, except the Greek elision signs,
/// which may end one. The old sign for `et`, `⁊`, is a word.
final wordPattern = RegExp(
  "[\\p{L}\\p{M}\\p{N}⁊]+(?:['’ʼ\u200C\u0640][\\p{L}\\p{M}\\p{N}]+|[᾽ʼ])*",
  unicode: true,
);

/// The words of a quotation. In Persian the verbal prefix and the plural
/// ending are written apart, joined or with a joiner between; all three become
/// one word here.
List<String> wordsOf(String text, String language) {
  final joined = language.split('-').first == 'fa'
      ? text
            .replaceAllMapped(
              RegExp(r'(^|[^\p{L}\p{M}])(ن?می) (?=\p{L})', unicode: true),
              (m) => '${m[1]}${m[2]}\u200C',
            )
            .replaceAllMapped(
              RegExp(r'(\p{L}) (ها(?:ی|یی)?)(?![\p{L}\p{M}])', unicode: true),
              (m) => '${m[1]}\u200C${m[2]}',
            )
      : text;
  return [for (final m in wordPattern.allMatches(joined)) m[0]!];
}
