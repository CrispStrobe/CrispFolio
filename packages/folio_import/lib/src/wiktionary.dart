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

    final rawPos = (e['pos'] as String? ?? '').trim();
    final normPos = normalizeLexiconPos(rawPos.isNotEmpty ? rawPos : kind);
    final notes = <String>[];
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
      final noteLine =
          '$name: ${[for (final m in byMeaning.entries) '${m.key.isEmpty || number < 2 ? '' : '[${m.key}] '}${m.value.join(', ')}'].join('; ')}';
      body.add(noteLine);
      notes.add(noteLine);
    }
    final etymology =
        e['etymology_text'] as String? ??
        [
          for (final t in _strings(e['etymology_texts'])) t.replaceAll(RegExp(r' ?\^\(.*?\)'), ''),
        ].join(' ');
    if (etymology.isNotEmpty) {
      final etymLine = '${definitions == 'de' ? 'Herkunft' : 'Etymology'}: ${_line(etymology)}';
      body.add(etymLine);
      notes.add(etymLine);
    }

    final pack = result.pack;
    final start = pack.tokenCount;
    final ref = pack.passage(word.replaceAll(' ', '_'));
    pack.annotations.add(Annotation('head', start, start, {'text': word}));
    pack.token(word, after: '\n', layers: {'lemma': word, if (normPos.isNotEmpty) 'pos': normPos});
    for (final text in body) {
      pack.token(text, after: '\n');
    }
    final records = <LexicalSenseRecord>[];
    var order = 0;
    for (final s in senses) {
      final glosses = _strings(s['raw_glosses'] ?? s['glosses']);
      if (glosses.isEmpty) continue;
      final definition = _line(glosses.last);
      if (definition.isEmpty) continue;
      order++;
      final labels = _strings(s['tags']).where((t) => t.isNotEmpty).toList();
      records.add(
        LexicalSenseRecord(
          id: '$ref.s$order',
          order: order,
          definition: definition,
          labels: labels,
        ),
      );
    }
    if (records.isNotEmpty) {
      pack.annotations.add(
        Annotation('lexical', start, pack.tokenCount, {
          'json': jsonEncode(
            LexicalEntryRecord(
              id: ref,
              headword: word,
              language: pack.info.language,
              partOfSpeech: kind.isNotEmpty ? kind : (normPos.isNotEmpty ? normPos : null),
              senses: records,
              notes: notes,
              structure: 'explicit',
            ).toJson(),
          ),
        }),
      );
    }
  }
}

/// Turns the inflection tables of Wiktionary into a list of word forms for a
/// [Lemmatizer]. The tables do not say how frequent a form is, so what was seen
/// in texts counts more.
class InflectionImport {
  InflectionImport(PackInfo info) : result = ImportResult(PackBuilder(info));

  final ImportResult result;
  final _forms = <String, Set<String>>{};

  /// Reads one line of the file of a language from kaikki.org.
  void add(String line) {
    if (line.isEmpty) return;
    final e = jsonDecode(line) as Map<String, Object?>;
    final word = e['word'] as String, senses = _maps(e['senses']);
    if (word.contains(' ') || word.startsWith('-') || word.endsWith('-')) return;
    if (senses.isNotEmpty && senses.every((s) => s['form_of'] != null || s['alt_of'] != null)) {
      return;
    }
    final forms = _forms[word] ??= {_plain(word)};
    for (final f in _maps(e['forms'])) {
      final form = f['form'] as String? ?? '';
      // Only tables name their source. The rest are notes and other spellings.
      if (f['source'] == null || form.isEmpty || form == '-' || form.contains(' ')) continue;
      if (_strings(f['tags']).any(_noForms.contains)) continue;
      forms.add(_plain(form));
    }
  }

  /// Texts do not print the signs for long and short vowels.
  static String _plain(String form) =>
      compose(String.fromCharCodes(decompose(form).where((r) => r != 0x304 && r != 0x306)));

  /// Puts together what was added.
  ImportResult finish() {
    _forms.forEach((word, forms) {
      result.pack.passage(word);
      for (final form in forms) {
        result.pack.token(form, layers: const {'n': '${Lemmatizer.fromTable}'});
      }
    });
    _forms.clear();
    return result;
  }
}

const _noForms = {
  'table-tags', 'inflection-template', 'romanization', 'class', 'error-unrecognized-form', //
  'multiword-construction',
};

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
