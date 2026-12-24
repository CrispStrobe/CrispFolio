import 'dart:math' show max;

import 'fold.dart';
import 'pack.dart';
import 'similar.dart';
import 'unicode.dart';

/// Finds the dictionary form of each word of a text, from lists of word forms
/// and from texts whose words people have analysed.
///
/// A form that belongs to several words gets the one it was seen for most
/// often. Forms that no source has are taken apart by the habits of the
/// language, as learnt from the sources.
class Lemmatizer {
  /// Learns from [sources]: packs with a layer `lemma`, and lists of forms,
  /// whose references are the words and whose tokens are their forms.
  ///
  /// The tables of a dictionary have a million forms and more. Of these, only
  /// those that [text] can need are read.
  Lemmatizer(this.language, Iterable<Pack> sources, {Pack? text}) {
    if (text != null) _wanted = _needs(text);
    for (final pack in sources) {
      isFormList(pack.info) ? _learnList(pack) : _learnText(pack);
    }
    _known.forEach(_learnEnding);
  }

  final String language;

  /// The forms to look up in tables, or null for all.
  Set<String>? _wanted;

  /// For each form, its words and how often they were seen.
  final _known = <String, Map<String, double>>{};

  /// The same for forms with their accents and vowel signs: `ἤ` is not `ἡ`.
  final _exact = <String, Map<String, double>>{};

  /// How a word is written.
  final _written = <String, String>{};

  /// For the ends of forms, what to cut off and to put in its place.
  final _endings = <String, Map<(int, String), int>>{};

  static bool isFormList(PackInfo info) => info.references == 'forms';

  String _key(String form) => spellingKey(form, language);

  /// The printed form without capitals. A Greek grave stands for an acute.
  String _plain(String text) => compose(
    String.fromCharCodes(decompose(text.toLowerCase()).map((r) => r == 0x300 ? 0x301 : r)),
  );

  void _learn(String form, String exact, String written, double seen) {
    final lemma = _key(fold(written, language));
    if (form.isEmpty || lemma.isEmpty) return;
    _written[lemma] ??= written;
    void add(Map<String, Map<String, double>> to, String key) {
      final words = to[key] ??= {};
      words[lemma] = (words[lemma] ?? 0) + seen;
    }

    add(_known, form);
    if (exact != form) add(_exact, exact);
  }

  void _learnText(Pack pack) {
    final lemmas = pack.layer('lemma');
    if (lemmas == null) return;
    final text = pack.layer('text')!, counts = <(int, int), int>{};
    for (var t = 0; t < pack.tokenCount; t++) {
      counts.update((text.id(t), lemmas.id(t)), (n) => n + 1, ifAbsent: () => 1);
    }
    for (final MapEntry(key: (form, lemma), value: n) in counts.entries) {
      final printed = text.terms[form];
      _learn(_key(fold(printed, language)), _plain(printed), lemmas.terms[lemma], n.toDouble());
    }
  }

  /// How often a form counts that comes from a table and not from a text.
  static const fromTable = 0.01;

  void _learnList(Pack pack) {
    final text = pack.layer('text')!, form = pack.layer('form')!, seen = pack.layer('n')!;
    final table = seen.terms.length == 1 && seen.terms[0] == '$fromTable', wanted = _wanted;
    final use = table && wanted != null
        ? [for (var i = 0; i < form.terms.length; i++) wanted.contains(_key(form.terms[i]))]
        : null;
    for (var p = 0; p < pack.passageCount; p++) {
      late final word = pack.refs[p].replaceFirst(RegExp(r'~\d+$'), '');
      for (var t = pack.start(p); t < pack.end(p); t++) {
        if (use != null && !use[form.id(t)]) continue;
        final n = double.parse(seen.value(t));
        _learn(_key(form.value(t)), _plain(text.value(t)), word, n);
      }
    }
  }

  static const _longest = 9;

  void _learnEnding(String form, Map<String, double> words) {
    for (final lemma in words.keys) {
      var same = 0;
      while (same < form.length && same < lemma.length && form[same] == lemma[same]) {
        same++;
      }
      // Irregular words teach nothing about others.
      if (same < 2) continue;
      final rule = (form.length - same, lemma.substring(same));
      for (var n = max(1, rule.$1); n <= _longest && n < form.length; n++) {
        final rules = _endings[form.substring(form.length - n)] ??= {};
        rules[rule] = (rules[rule] ?? 0) + 1;
      }
    }
  }

  /// Parts written together with a word that are words of their own.
  static final _attached = {
    'latin': (before: <String>[], after: ['que', 'ue', 'ne']),
    'arabic': (
      before: [
        'وال',
        'فال',
        'بال',
        'كال',
        'لل',
        'ال',
        'ول',
        'فل',
        'وب',
        'فب',
        'وس',
        'فس',
        'و',
        'ف',
        'ب',
        'ل',
        'ك',
        'س',
        'ا',
      ], //
      after: ['هما', 'كما', 'هم', 'هن', 'كم', 'كن', 'ها', 'نا', 'ني', 'ه', 'ك', 'ي'],
    ),
  };

  Map<String, double>? _split(String form) =>
      _without(form).map((f) => _known[f]).nonNulls.firstOrNull;

  /// What is left of [form] without the parts that may be attached to it.
  Iterable<String> _without(String form) sync* {
    final parts = _attached[familyOf(language)];
    if (parts == null) return;
    for (final a in ['', ...parts.after]) {
      if (!form.endsWith(a) || form.length - a.length < 2) continue;
      final rest = form.substring(0, form.length - a.length);
      for (final b in ['', ...parts.before]) {
        if (!rest.startsWith(b) || rest.length - b.length < 2) continue;
        yield rest.substring(b.length);
      }
    }
  }

  Set<String> _needs(Pack pack) {
    final terms = pack.layer('text')!.terms, out = <String>{};
    for (var i = 0; i < terms.length; i++) {
      final form = _key(fold(terms[i], language));
      if (form.isNotEmpty) out.addAll([form, ..._without(form)]);
    }
    return out;
  }

  /// What an unknown form may come from, by its ending.
  Map<String, double>? _guess(String form) {
    for (var n = _longest; n >= 2; n--) {
      if (n >= form.length - 1) continue;
      final rules = _endings[form.substring(form.length - n)];
      if (rules == null) continue;
      final total = rules.values.fold(0, (a, b) => a + b);
      if (total < 4) continue;
      return {
        for (final MapEntry(key: (cut, add), value: count) in rules.entries)
          if (count * 10 >= total) form.substring(0, form.length - cut) + add: count / total,
      };
    }
    return null;
  }

  /// The words of [pack], one for each token; empty where nothing is known.
  List<String> run(Pack pack) {
    final text = pack.layer('text')!;
    final options = [
      for (var i = 0; i < text.terms.length; i++)
        if (_key(fold(text.terms[i], language)) case final form when form.isNotEmpty)
          _exact[_plain(text.terms[i])] ?? _known[form] ?? _split(form) ?? _guess(form)
        else
          null,
    ];

    String best(Map<String, double> words) {
      final lemma = words.entries.reduce((a, b) => b.value > a.value ? b : a).key;
      return _written[lemma] ?? lemma;
    }

    final words = [for (final o in options) o == null ? '' : best(o)];
    return [for (var t = 0; t < pack.tokenCount; t++) words[text.id(t)]];
  }
}
