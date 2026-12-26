/// The forms of a word as a grammar arranges them, but only those that a text
/// really has.
library;

import 'fold.dart';
import 'morphology.dart';
import 'pack.dart';
import 'strongs.dart';
import 'unicode.dart';

/// A form of the word, how often it occurs and the first passage with it.
typedef AttestedForm = ({String form, int count, int first});

/// The forms that share all but their endings, such as `aorist active indicative`.
class ParadigmTable {
  const ParadigmTable(this.title, this.columns, this.rows);

  /// What all forms here have in common, in the words of [explainMorphology].
  /// Empty if the text says no more than the ending.
  final String title;

  /// The numbers that occur: `singular`, `dual` and `plural`. The only column of
  /// forms without number, such as infinitives, has an empty name.
  final List<String> columns;

  /// Cases, persons or states, each with the forms for every column, the most
  /// frequent first.
  final List<({String name, List<List<AttestedForm>> cells})> rows;

  int get count => [
    for (final r in rows)
      for (final c in r.cells)
        for (final f in c) f.count,
  ].fold(0, (a, b) => a + b);
}

const _persons = ['1st person', '2nd person', '3rd person'];
const _cases = [
  'nominative', 'genitive', 'dative', 'accusative', 'ablative', 'locative', 'vocative', //
];
const _numbers = ['singular', 'dual', 'plural'];
const _genders = ['masculine', 'feminine', 'neuter', 'common'];
const _states = ['absolute', 'construct', 'determined'];
const _endings = [_persons, _cases, _numbers, _genders, _states];

/// The order of the tables: by what comes first here.
const _titles = [
  [
    'present', 'imperfect', 'future', 'aorist', 'past', 'perfect', 'pluperfect', //
  ],
  ['active', 'middle', 'passive'],
  [
    'indicative', 'subjunctive', 'optative', 'imperative', 'infinitive', 'participle', //
  ],
  _persons,
  _genders,
];

/// The same for Hebrew and Aramaic, whose verbs have their stems in the order of
/// the grammars.
const _semiticTitles = [
  [
    'Qal', 'Niphal', 'Piel', 'Pual', 'Hiphil', 'Hophal', 'Hithpael', //
    'Peal', 'Peil', 'Hithpeel', 'Pael', 'Hithpaal', 'Aphel', 'Haphel',
  ],
  [
    'perfect', 'imperfect', 'cohortative', 'jussive', 'imperative', 'infinitive', 'participle', //
  ],
];

final _ending = RegExp('^(?:(?:${[for (final e in _endings) ...e].join('|')})(?: |\$))+\$');
final _own = RegExp(' of (?:one|several)(?= )');

/// Arranges the forms of [query], a dictionary form or a Strong’s number, that
/// occur in [pack]. A dictionary form written exactly as in the text means only
/// that word, so `εἰμί` leaves out `εἶμι`; otherwise accents do not matter.
///
/// Empty if the text does not say how its words are inflected, or if the word
/// is not inflected at all.
List<ParadigmTable> paradigmOf(Pack pack, String query, {bool? byStrong}) {
  final wanted = query.trim();
  final strong = byStrong ?? isStrongNumber(wanted);
  final keys = pack.layer(strong ? 'strong' : 'lemma');
  final morph = pack.layer('morph'), text = pack.layer('text');
  if (wanted.isEmpty || keys == null || morph == null || text == null) return const [];
  final language = pack.info.language;
  final languages = pack.layer('lang');

  // Values repeat, so that each is compared only once.
  final known = <String, bool>{};
  final exact = compose(wanted), folded = fold(wanted, language);
  bool isExact(String value) => compose(value.trim()) == exact;
  final hasNumber = strongMatcher(wanted) ?? (_) => false;
  bool isNear(String value) => strong ? hasNumber(value) : fold(value, language) == folded;
  final all = [
    for (var t = 0; t < pack.tokenCount; t++)
      if (keys.value(t) case final v when v.isNotEmpty && (known[v] ??= isNear(v))) t,
  ];
  final same = strong
      ? const <int>[]
      : [
          for (final t in all)
            if (isExact(keys.value(t))) t,
        ];

  final tables = <String, Map<String, Map<String, Map<String, (int, int)>>>>{};
  final lemmas = pack.layer('lemma'), after = pack.layer('after');
  var inflected = false;
  for (final t in same.isEmpty ? all : same) {
    final code = morph.value(t).trim();
    if (code.isEmpty) continue;
    String? explain(int token) {
      final own = languages?.value(token) ?? '';
      return explainMorphology(morph.value(token).trim(), own.isEmpty ? language : own);
    }

    final said = explain(t);
    if (said == null) continue;
    var (:title, :row, :column, whole: _) = _place(said);
    var written = text.value(t);
    // A Hebrew pronoun at the end is a word of its own in these texts, but the
    // form is only whole with it.
    final next = t + 1 < pack.tokenCount && after!.value(t).isEmpty ? explain(t + 1) : null;
    if (next != null && next.startsWith(_suffix)) {
      title = [if (title.isNotEmpty) title, 'with suffix'].join(', ');
      written += text.value(t + 1);
      // The person of a verb is its own.
      if (!row.contains('person')) row = _place(next.substring(_suffix.length)).whole;
    }
    if (row.isNotEmpty || column.isNotEmpty) inflected = true;
    final form = usualForm(written, language, lemma: lemmas?.value(t) ?? '');
    tables
        .putIfAbsent(title, () => {})
        .putIfAbsent(row, () => {})
        .putIfAbsent(column, () => {})
        .update(form, (v) => (v.$1 + 1, v.$2), ifAbsent: () => (1, pack.passageOf(t)));
  }
  if (!inflected) return const [];

  final order = familyOf(language) == 'hebrew' ? _semiticTitles : _titles;
  final titles = tables.keys.toList()..sort((a, b) => _compare(a, b, order));
  return [
    for (final title in titles)
      () {
        final rows = tables[title]!;
        final columns = {for (final r in rows.values) ...r.keys}.toList()
          ..sort((a, b) => _compare(a, b, const [_numbers]));
        final names = rows.keys.toList()..sort((a, b) => _compare(a, b, _endings));
        return ParadigmTable(title, columns, [
          for (final name in names)
            (
              name: name,
              cells: [
                for (final column in columns)
                  [
                    for (final MapEntry(key: form, value: (count, first))
                        in (rows[name]![column] ?? const {}).entries)
                      (form: form, count: count, first: first),
                  ]..sort((a, b) => b.count - a.count),
              ],
            ),
        ]);
      }(),
  ];
}

const _suffix = 'suffix, pronominal, ';

/// Where a form belongs that [explainMorphology] describes as [said].
({String title, String row, String column, String whole}) _place(String said) {
  final title = <String>[], found = <String>{};
  String? owner;
  var suffix = false;
  for (var part in said.split(', ')) {
    // Such as `mine`: `1st person of one genitive singular`.
    if (_own.firstMatch(part)?[0] case final found?) {
      owner = found;
      part = part.replaceFirst(found, '');
    }
    // What follows describes the pronoun at the end, not the word itself.
    suffix = suffix || part.startsWith('with suffix');
    if (!suffix && _ending.hasMatch(part)) {
      found.addAll([
        for (final names in _endings)
          for (final n in names)
            if (' $part '.contains(' $n ')) n,
      ]);
    } else if (part != 'Attic form') {
      title.add(part);
    }
  }
  // That a form with tense and mood is one of a verb goes without saying.
  if (title.length > 1 && title.first == 'verb') title.removeAt(0);
  List<String> of(List<String> names) => [
    for (final n in names)
      if (found.contains(n)) n,
  ];
  final cases = of(_cases);
  final rest = [...of(_persons), ...of(_genders)];
  if (cases.isNotEmpty && rest.isNotEmpty) {
    title.add(
      owner == null ? rest.join(' ') : [of(_persons).join(' ') + owner, ...of(_genders)].join(', '),
    );
  }
  return (
    title: title.join(', '),
    row: (cases.isEmpty ? [...rest, ...of(_states)] : cases).join(' '),
    column: of(_numbers).join(' '),
    whole: [...rest, ...of(_numbers)].join(' '),
  );
}

/// Compares by the first of [orders] in which the names are not at the same place.
int _compare(String a, String b, List<List<String>> orders) {
  final inA = ' ${a.replaceAll(',', '')} ', inB = ' ${b.replaceAll(',', '')} ';
  for (final names in orders) {
    int place(String s) => names.indexWhere((n) => s.contains(' $n '));
    final by = place(inA) - place(inB);
    if (by != 0) return by;
  }
  return a.compareTo(b);
}

const _acute = 0x301, _grave = 0x300, _circumflex = 0x342;
const _dagesh = 0x5BC;

/// [written] without what its neighbours in the sentence do to it: the grave
/// accent and the second one before an enclitic in Greek, the capital at the
/// beginning, the accents of Hebrew and the dagesh of its first letter.
///
/// [lemma] tells whether the word has a capital of its own.
String usualForm(String written, String language, {String lemma = ''}) {
  var form = written.trim();
  final family = familyOf(language);
  if (family == 'greek' || family == 'latin') {
    if (lemma.isNotEmpty && lemma == lemma.toLowerCase()) form = form.toLowerCase();
  }
  if (family == 'greek') {
    var accented = false;
    return compose(
      String.fromCharCodes([
        for (final r in decompose(form))
          if (r != _acute && r != _grave && r != _circumflex)
            r
          else if (!accented)
            () {
              accented = true;
              return r == _grave ? _acute : r;
            }(),
      ]),
    );
  }
  if (family == 'hebrew') {
    final runes = [
      for (final r in decompose(form))
        // Letters, vowel points, dagesh and the points of shin.
        if (r >= 0x5D0 && r <= 0x5EA ||
            r >= 0x5B0 && r <= 0x5BC ||
            r == 0x5C1 ||
            r == 0x5C2 ||
            r == 0x5C7)
          r,
    ];
    if (runes.isEmpty) return form;
    // Vav with a point is a vowel.
    if (runes.first == 0x5D5) return compose(String.fromCharCodes(runes));
    var end = 1;
    while (end < runes.length && isMark(runes[end])) {
      end++;
    }
    final marks = [
      for (final r in runes.sublist(1, end))
        if (r != _dagesh) r,
    ];
    if ('בגדכפת'.runes.contains(runes.first)) marks.add(_dagesh);
    marks.sort((a, b) => combiningClass(a) - combiningClass(b));
    return compose(String.fromCharCodes([runes.first, ...marks, ...runes.skip(end)]));
  }
  return form;
}
