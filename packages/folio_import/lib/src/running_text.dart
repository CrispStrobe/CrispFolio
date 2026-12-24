import 'package:folio_core/folio_core.dart';

final _attribute = RegExp(r'([\w:]+)="([^"]*)"');

/// The attributes of a tag. Reading large files tag by tag is many times faster
/// than making a tree of them.
Map<String, String> attributesOf(String tag) => {
  for (final m in _attribute.allMatches(tag)) m[1]!: _plain(m[2]!),
};

String _plain(String s) => !s.contains('&')
    ? s
    : s
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&quot;', '"')
          .replaceAll('&apos;', "'")
          .replaceAllMapped(
            RegExp(r'&#(x?)([0-9A-Fa-f]+);'),
            (m) => String.fromCharCode(int.parse(m[2]!, radix: m[1]!.isEmpty ? 10 : 16)),
          )
          .replaceAll('&amp;', '&');

/// Puts words and signs back into running text.
class RunningText {
  RunningText(this.pack);

  final PackBuilder pack;
  String _ref = '1', _lead = '';
  bool _new = true;

  /// Goes on with the passage [ref]. It begins with its first word.
  void at(String ref) {
    if (ref == _ref) return;
    _ref = ref;
    _new = true;
  }

  void word(String text, Map<String, String> layers) {
    if (_new) pack.passage(_ref, lead: _lead);
    if (_new) _lead = '';
    _new = false;
    pack.token(text, layers: layers);
  }

  /// Adds a sign: to the word before it, or before the next one if it opens.
  void sign(String text) {
    final opens = const {'(', '[', '<', '⟨', '«', '“', '‘', '{'}.contains(text);
    if (_new && (opens || pack.tokenCount == 0)) {
      _lead += text;
    } else if (opens) {
      pack.append(text);
    } else {
      pack.lastGap = '${pack.lastGap.trimRight()}$text ';
    }
  }
}
