import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// Turns entries of a Wiktionary into a dictionary.
///
/// Articles are not divided into words: one token is one line. Entries that
/// only name the form of another word are left out.
class WiktionaryImport {
  WiktionaryImport(PackInfo info, {this.definitions = 'en'})
    : result = ImportResult(PackBuilder(info));

  final ImportResult result;

  /// The language of the definitions, `en` or `de`.
  final String definitions;

  late final _names = definitions == 'de' ? _german : _english;

  /// Reads one line of the file of a language from kaikki.org, an entry in
  /// JSON.
  void add(String line) {
    if (line.isEmpty) return;
    final e = jsonDecode(line) as Map<String, Object?>;
    final senses = [
      for (final s in _maps(e['senses']))
        if (s['form_of'] == null && s['alt_of'] == null && s['glosses'] != null) s,
    ];
    if (senses.isEmpty || _signs.contains(e['pos'])) return;
    final word = e['word'] as String, body = <String>[];

    final head = _maps(e['head_templates']).firstOrNull?['expansion'] as String?;
    final kind = e['pos_title'] as String? ?? (e['pos'] as String).replaceAll('_', ' ');
    final gender = [for (final t in _strings(e['tags'])) ?_genders[t]].join(', ');
    body.add(
      head != null && head != word
          ? '$head, $kind'
          : [kind, gender].where((s) => s.isNotEmpty).join(', '),
    );

    String? above;
    var number = 0;
    for (final s in senses) {
      final glosses = _strings(s['raw_glosses'] ?? s['glosses']);
      if (glosses.isEmpty) continue;
      // Smaller meanings repeat the larger one they belong to.
      final parent = glosses.length > 1 ? glosses[glosses.length - 2] : null;
      if (parent != null && parent != above) body.add('${++number}. ${_line(parent)}');
      above = parent ?? glosses.last;
      final tags = definitions == 'de' ? _strings(s['raw_tags']).join(', ') : '';
      final text = '${tags.isEmpty ? '' : '($tags) '}${_line(glosses.last)}';
      body.add(parent == null ? '${++number}. $text' : '– $text');
    }

    for (final MapEntry(key: field, value: name) in _names.entries) {
      final byMeaning = <String, List<String>>{};
      for (final from in [e, ...senses]) {
        for (final other in _maps(from[field])) {
          final w = other['word'] as String?;
          final meaning = '${other['sense_index'] ?? ''}';
          if (w == null) continue;
          final list = byMeaning[meaning] ??= [];
          if (!list.contains(w) && list.length < 12) list.add(w);
        }
      }
      if (byMeaning.isEmpty) continue;
      body.add(
        '$name: ${[for (final m in byMeaning.entries) '${m.key.isEmpty || number < 2 ? '' : '[${m.key}] '}${m.value.join(', ')}'].join('; ')}',
      );
    }
    final etymology =
        e['etymology_text'] as String? ??
        [
          for (final t in _strings(e['etymology_texts'])) t.replaceAll(RegExp(r' ?\^\(.*?\)'), ''),
        ].join(' ');
    if (etymology.isNotEmpty) {
      body.add('${definitions == 'de' ? 'Herkunft' : 'Etymology'}: ${_line(etymology)}');
    }

    final pack = result.pack..passage(word.replaceAll(' ', '_'));
    pack.annotations.add(Annotation('head', pack.tokenCount, pack.tokenCount, {'text': word}));
    pack.token(word, after: '\n', layers: {'lemma': word});
    for (final text in body) {
      pack.token(text, after: '\n');
    }
  }
}

String _line(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

Iterable<Map<String, Object?>> _maps(Object? list) => (list as List? ?? const []).cast();
List<String> _strings(Object? list) => (list as List? ?? const []).cast();

const _signs = {'character', 'symbol', 'punct', 'syllable'};
const _genders = {'masculine': 'm', 'feminine': 'f', 'neuter': 'n'};
const _english = {
  'synonyms': 'Synonyms',
  'antonyms': 'Opposites',
  'hypernyms': 'Wider terms',
  'hyponyms': 'Narrower terms',
  'coordinate_terms': 'Related terms',
  'derived': 'Derived',
};
const _german = {
  'synonyms': 'Synonyme',
  'antonyms': 'Gegenwörter',
  'hypernyms': 'Oberbegriffe',
  'hyponyms': 'Unterbegriffe',
  'coordinate_terms': 'Sinnverwandte Wörter',
  'expressions': 'Redewendungen',
};
