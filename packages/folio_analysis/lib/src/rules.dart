import 'dart:typed_data';

import 'hash.dart';
import 'json_table.dart';
import 'msgpack.dart';
import 'text.dart';
import 'word.dart';

/// The tables in a file of lookups.
class Lookups {
  Lookups(this._file) {
    final reader = MsgpackReader(_file);
    for (var left = _file.isEmpty ? 0 : reader.enterMap(); left > 0; left--) {
      final name = reader.read()! as String;
      _places[name] = reader.at;
      reader.skip();
    }
  }

  final Uint8List _file;
  final Map<String, int> _places = {};

  /// A table that stays in the file.
  MsgpackTable? table(String name) => switch (_places[name]) {
    final at? => MsgpackTable(_file, at),
    null => null,
  };

  /// A table read as a whole. Its keys are numbers of strings.
  Map<Object?, Object?> read(String name) => switch (_places[name]) {
    final at? => MsgpackReader(_file, at).read()! as Map<Object?, Object?>,
    null => const {},
  };
}

/// Rules for the words of one class.
class _Rules {
  _Rules(Object? index, Object? exceptions, Object? rules)
    : index = {...?(index as List<Object?>?)?.cast<String>()},
      exceptions = (exceptions as Map<Object?, Object?>?) ?? const {},
      endings = [
        for (final rule in (rules as List<Object?>?) ?? const <Object?>[])
          if (rule case [final String old, final String fresh]) (old, fresh),
      ];

  final Set<String> index;
  final Map<Object?, Object?> exceptions;
  final List<(String, String)> endings;

  bool get isEmpty => index.isEmpty && exceptions.isEmpty && endings.isEmpty;

  List<String> exceptionsFor(String word) =>
      (exceptions[word] as List<Object?>?)?.cast<String>() ?? const [];

  /// What the endings make of [word]: forms from the index, forms with other
  /// signs than letters, and the rest.
  (List<String>, List<String>, List<String>) formsOf(String word) {
    final known = <String>[], other = <String>[], rest = <String>[];
    for (final (old, fresh) in endings) {
      if (!word.endsWith(old)) continue;
      final form = word.substring(0, word.length - old.length) + fresh;
      if (form.isEmpty) continue;
      (index.contains(form)
              ? known
              : isAlpha(form)
              ? rest
              : other)
          .add(form);
    }
    return (known, other, rest);
  }
}

/// Finds lemmas with word lists and rules for endings, as spaCy's Lemmatizer.
class RuleLemmatizer implements Component {
  RuleLemmatizer(Lookups lookups, this._language, {required bool byRules, required this.overwrite})
    : _byRules = byRules,
      _lookup = lookups.table('lemma_lookup') {
    if (!byRules) return;
    final index = lookups.read('lemma_index'), exceptions = lookups.read('lemma_exc');
    final rules = lookups.read('lemma_rules');
    for (final pos in _classes) {
      final key = keyOf(idOf(pos));
      _rules[pos] = _Rules(index[key], exceptions[key], rules[key]);
    }
  }

  static const _classes = [
    ...['noun', 'verb', 'adj', 'adp', 'adv', 'aux', 'cconj', 'det', 'pron', 'punct', 'sconj'],
    ...['propn', 'num', 'part', 'intj', 'sym', 'x', 'conj'],
  ];

  /// Classes for which French has rules.
  static final _french = {..._classes.take(11)};

  final String _language;
  final bool _byRules;
  final bool overwrite;
  final MsgpackTable? _lookup;
  final Map<String, _Rules> _rules = {};

  @override
  Iterable<void> run(Document document) sync* {
    for (final (i, word) in document.words.indexed) {
      if (overwrite || word.lemma.isEmpty) {
        word.lemma = !_byRules
            ? _find(word.text)
            : _language == 'fr'
            ? _inFrench(word)
            : _byRule(word);
      }
      if (i % 200 == 199) yield null;
    }
  }

  String _find(String text) => switch (_lookup?[text]) {
    final String lemma => lemma,
    [final String lemma, ...] => lemma,
    _ => text,
  };

  String _byRule(Word word) {
    final pos = word.pos.toLowerCase(), text = lower(word.text);
    if (const ['', 'eol', 'space'].contains(pos)) return text;
    if (_language == 'en' && _isEnglishBase(pos, featuresOf(word.morph))) return text;
    final rules = _rules[pos];
    if (rules == null || rules.isEmpty) return pos == 'propn' ? word.text : text;
    final (known, other, rest) = rules.formsOf(text);
    final forms = {...known, ...other}.toList();
    for (final form in rules.exceptionsFor(text)) {
      if (!forms.contains(form)) forms.insert(0, form);
    }
    return [...forms, ...rest, word.text].first;
  }

  static bool _isEnglishBase(String pos, Map<String, String> morph) =>
      pos == 'noun' && morph['Number'] == 'Sing' ||
      pos == 'verb' &&
          morph['VerbForm'] == 'Fin' &&
          morph['Tense'] == 'Pres' &&
          morph['Number'] == null ||
      morph['VerbForm'] == 'Inf' ||
      morph['VerbForm'] == 'None' ||
      morph['Degree'] == 'Pos';

  String _inFrench(Word word) {
    final pos = word.pos.toLowerCase(), text = lower(word.text);
    if (const ['', 'eol', 'space'].contains(pos)) return text;
    if (!_french.contains(pos)) return _find(word.text);
    final rules = _rules[pos]!;
    if (rules.index.contains(text)) return text;
    if (rules.exceptionsFor(text) case [final lemma, ...]) return lemma;
    // Unlike elsewhere, the order of the rules alone decides here.
    String? rest;
    for (final (old, fresh) in rules.endings) {
      if (!text.endsWith(old)) continue;
      final form = text.substring(0, text.length - old.length) + fresh;
      if (form.isEmpty) continue;
      if (rules.index.contains(form) || !isAlpha(form)) return form;
      rest ??= form;
    }
    return rest ?? _find(text);
  }
}

/// Finds lemmas in a list of forms that says how often each lemma was seen with
/// which analysis (from odyCy).
class FrequencyLemmatizer implements Component {
  FrequencyLemmatizer(
    this._table,
    this._lookup, {
    required this.overwrite,
    required this.lookupFirst,
  });

  final JsonTable? _table, _lookup;
  final bool overwrite, lookupFirst;

  static const _order = [
    ...['upos', 'Tense', 'VerbForm', 'Voice', 'Case', 'Gender', 'Number', 'Degree', 'Mood'],
    ...['Person', 'Aspect', 'Definite', 'PronType', 'Polarity', 'Poss', 'Reflex'],
  ];

  @override
  Iterable<void> run(Document document) sync* {
    for (final (i, word) in document.words.indexed) {
      if (overwrite || word.lemma.isEmpty) {
        final form = lower(word.text);
        word.lemma = _byFrequency(form, word) ?? _otherwise(form, word);
      }
      if (i % 200 == 199) yield null;
    }
  }

  String _otherwise(String form, Word word) {
    final hasLemma = word.lemma.isNotEmpty && word.lemma != word.text;
    if (lookupFirst) {
      if (_lookup?[form] case final String found) return found;
    }
    return hasLemma ? word.lemma : word.text;
  }

  String? _byFrequency(String form, Word word) {
    final all = _table?[form];
    if (all is! List<Object?> || all.isEmpty) return null;
    var entries = all.cast<Map<String, Object?>>();
    final wanted = {...featuresOf(word.morph), 'upos': word.pos};
    for (final name in _order) {
      final fitting = [
        for (final entry in entries)
          if ((entry[name] ?? '') == (wanted[name] ?? '')) entry,
      ];
      if (fitting.isEmpty) break;
      entries = fitting;
    }
    var best = entries.first;
    for (final entry in entries) {
      if ((entry['frequency']! as num) > (best['frequency']! as num)) best = entry;
    }
    return best['lemma']! as String;
  }
}

/// Changes what other parts found where a pattern fits (spaCy's
/// AttributeRuler).
class AttributeRuler implements Component {
  AttributeRuler(Uint8List file) {
    for (final rule in MsgpackReader(file).read()! as List<Object?>) {
      if (rule case {
        'patterns': final List<Object?> patterns,
        'attrs': final Map<Object?, Object?> changes,
        'index': final int index,
      }) {
        final ruleIndex = _ruleActions.length;
        final builtPatterns = <(List<_Pattern>, List<Object?>)>[
          for (final pattern in patterns)
            () {
              final raw = pattern! as List<Object?>;
              return ([for (final token in raw) _Pattern(token! as Map<Object?, Object?>)], raw);
            }(),
        ];
        _ruleActions.add((
          {for (final MapEntry(:key, :value) in changes.entries) _settable(key): value! as String},
          index,
        ));
        for (final (pattern, raw) in builtPatterns) {
          _indexPattern(ruleIndex, pattern, raw);
        }
      }
    }
  }

  final List<(Map<String, String>, int)> _ruleActions = [];
  final Map<String, List<(int, List<_Pattern>)>> _byOrth = {};
  final Map<String, List<(int, List<_Pattern>)>> _byLower = {};
  final Map<String, List<(int, List<_Pattern>)>> _byTag = {};
  final Map<String, List<(int, List<_Pattern>)>> _byPos = {};
  final List<(int, List<_Pattern>)> _fallback = [];

  static Set<String>? _exactStrings(Object? wanted) {
    if (wanted is String) return {wanted};
    if (wanted is Map<Object?, Object?> && wanted.containsKey('IN')) {
      final list = wanted['IN']! as List<Object?>;
      final out = <String>{};
      for (final item in list) {
        if (item is String) out.add(item);
      }
      if (out.length <= 32) return out;
    }
    return null;
  }

  void _indexPattern(int ruleIndex, List<_Pattern> pattern, List<Object?> rawPattern) {
    final entry = (ruleIndex, pattern);
    if (pattern.isEmpty) {
      _fallback.add(entry);
      return;
    }
    final first = rawPattern.first! as Map<Object?, Object?>;
    bool indexInto(Map<String, List<(int, List<_Pattern>)>> bucket, Object? key) {
      if (!first.containsKey(key)) return false;
      final values = _exactStrings(first[key]);
      if (values == null) return false;
      for (final value in values) {
        (bucket[value] ??= []).add(entry);
      }
      return true;
    }

    if (indexInto(_byOrth, 'ORTH') ||
        indexInto(_byOrth, 'TEXT') ||
        indexInto(_byLower, 'LOWER') ||
        indexInto(_byTag, 'TAG') ||
        indexInto(_byPos, 'POS')) {
      return;
    }
    _fallback.add(entry);
  }

  static String _settable(Object? name) => switch (name) {
    'TAG' || 'POS' || 'MORPH' || 'LEMMA' || 'DEP' => name! as String,
    _ => throw FormatException('A rule of the pipeline sets $name, which is not supported'),
  };

  @override
  Iterable<void> run(Document document) sync* {
    final words = document.words;
    final found = <(int, int)>[];
    final hasOrth = _byOrth.isNotEmpty;
    final hasLower = _byLower.isNotEmpty;
    final hasTag = _byTag.isNotEmpty;
    final hasPos = _byPos.isNotEmpty;

    void check(List<(int, List<_Pattern>)>? candidates, int i) {
      if (candidates == null) return;
      for (final (r, pattern) in candidates) {
        if (i + pattern.length > words.length) continue;
        var fits = true;
        for (var k = 0; fits && k < pattern.length; k++) {
          fits = pattern[k].fits(words[i + k]);
        }
        if (fits) found.add((r, i));
      }
    }

    for (var i = 0; i < words.length; i++) {
      final word = words[i];
      if (hasOrth) check(_byOrth[word.text], i);
      if (hasLower) check(_byLower[lower(word.text)], i);
      if (hasTag) check(_byTag[word.tag], i);
      if (hasPos) check(_byPos[word.pos], i);
      if (_fallback.isNotEmpty) check(_fallback, i);
      if (i % 200 == 199) yield null;
    }
    // Later rules have the last word.
    found.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    for (final (r, at) in found) {
      final (changes, index) = _ruleActions[r];
      final word = words[at + index];
      changes.forEach((name, value) {
        switch (name) {
          case 'TAG':
            word.tag = value;
          case 'POS':
            word.pos = value;
          case 'MORPH':
            word.morph = value == '_' ? '' : value;
          case 'LEMMA':
            word.lemma = value;
          case 'DEP':
            word.dep = value;
        }
      });
    }
  }
}

/// What a rule wants of one word.
class _Pattern {
  _Pattern(Map<Object?, Object?> pattern) {
    pattern.forEach((name, wanted) {
      final value = switch (name) {
        'ORTH' || 'TEXT' => (Word w) => w.text,
        'LOWER' => (Word w) => lower(w.text),
        'TAG' => (Word w) => w.tag,
        'POS' => (Word w) => w.pos,
        'DEP' => (Word w) => w.dep,
        'LEMMA' => (Word w) => w.lemma,
        'IS_SPACE' => (Word w) => isSpace(w.text),
        'IS_PUNCT' => (Word w) => isPunctuation(w.text),
        _ => throw FormatException('A rule of the pipeline looks at $name, which is not supported'),
      };
      if (wanted is! Map<Object?, Object?>) {
        _tests.add((word) => value(word) == wanted);
        return;
      }
      wanted.forEach((kind, object) {
        final test = switch (kind) {
          'IN' => () {
            final set = {...object! as List<Object?>};
            return (Word w) => set.contains(value(w));
          }(),
          'NOT_IN' => () {
            final set = {...object! as List<Object?>};
            return (Word w) => !set.contains(value(w));
          }(),
          'REGEX' => () {
            final pattern = RegExp(object! as String, unicode: true);
            return (Word w) => pattern.hasMatch(value(w) as String);
          }(),
          _ => throw FormatException('Rules of the pipeline with $kind are not supported'),
        };
        _tests.add(test);
      });
    });
  }

  final List<bool Function(Word)> _tests = [];

  bool fits(Word word) => _tests.every((test) => test(word));
}
