import 'dart:convert';

/// The settings of a pipeline, from `config.cfg`: sections with values in JSON.
class Config {
  Config(String text) {
    var section = _sections[''] = <String, String>{};
    String? key;
    for (final line in const LineSplitter().convert(text)) {
      final plain = line.trim();
      if (plain.isEmpty || plain.startsWith('#') || plain.startsWith(';')) continue;
      if (plain.startsWith('[') && plain.endsWith(']') && !line.startsWith(' ')) {
        section = _sections[plain.substring(1, plain.length - 1)] = {};
        key = null;
        continue;
      }
      final at = line.indexOf('=');
      if (key != null && line.startsWith(RegExp(r'\s'))) {
        // A long value goes on.
        section[key] = '${section[key]}$plain';
      } else if (at > 0) {
        section[key = line.substring(0, at).trim()] = line.substring(at + 1).trim();
      }
    }
  }

  final Map<String, Map<String, String>> _sections = {};

  /// The value of [key] in [section], or null.
  Object? value(String section, String key) {
    final text = _sections[section]?[key];
    if (text == null) return null;
    // A reference to another value: ${section.key}, or with a colon.
    final other = RegExp(r'^\$\{([\w.]+)[.:](\w+)\}$').firstMatch(text);
    if (other != null) return value(other[1]!, other[2]!);
    try {
      return jsonDecode(text);
    } on FormatException {
      return text;
    }
  }
}
