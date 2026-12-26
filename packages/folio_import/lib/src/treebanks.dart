import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'running_text.dart';

final _hasLetter = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Reads a text of the GLAUx corpus (Keersmaekers, KU Leuven): every word with
/// its dictionary form, its form, its class and what it depends on.
///
/// The file is read line by line, since it is up to 60 MB large. Words that an
/// annotator supplied in thought are left out; what depends on them depends on
/// the word above them.
ImportResult importGlaux(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info)), pack = result.pack, line = RunningText(pack);
  final numbers = <String, int>{}, above = <String, String>{}, heads = <String>[];
  final marks = <String>{};
  for (final m in RegExp(r'<word ([^>]*)/>').allMatches(source)) {
    final a = attributesOf(m[1]!);
    final id = a['id'] ?? '', form = compose(a['form'] ?? '');
    if (a.containsKey('artificial')) {
      above[id] = a['head'] ?? '0';
      continue;
    }
    if (form.isEmpty) continue;
    final (:ref, :cited) = _glauxRef(a);
    line.at(ref);
    if (cited != null && marks.add(cited)) {
      pack.annotations.add(
        Annotation('milestone', pack.tokenCount, pack.tokenCount, {'unit': 'section', 'n': cited}),
      );
    }
    final code = a['postag'] ?? '';
    if (code.startsWith('u') || !_hasLetter.hasMatch(form)) {
      above[id] = a['head'] ?? '0';
      line.sign(form);
      continue;
    }
    numbers[id] = pack.tokenCount;
    heads.add(a['head'] ?? '0');
    final relation = (a['relation'] ?? '').replaceFirst(RegExp(r'_(CO|AP|PA)$'), '');
    // The second part of a word such as οὔτε: `-τε`.
    final joined = form.length > 1 && form.startsWith('-') && pack.tokenCount > 0;
    if (joined) pack.lastGap = '';
    line.word(joined ? form.substring(1) : form, {
      'lemma': compose(a['lemma'] ?? '').replaceFirst(RegExp(r'\d+$'), ''),
      'pos': _classes[code.isEmpty ? '' : code[0]] ?? '',
      'morph': featuresOfPostag(code),
      'relation': relation == 'UNLINKED' ? '' : relation.toLowerCase(),
      'sense': (a['sense'] ?? '').replaceFirst(RegExp(r'\.\w\.\d+$'), '').replaceAll('_', ' '),
    });
  }
  String head(String id) {
    for (var steps = 0; steps < 50; steps++) {
      if (numbers[id] case final n?) return '$n';
      final next = above[id];
      if (next == null) return '';
      id = next;
    }
    return '';
  }

  pack.layer('head', [for (final (i, h) in heads.indexed) head(h) == '$i' ? '' : head(h)]);
  return result;
}

/// The place of a word. `line` or the last `div_` names it: `1.2.3`. The pages
/// of Plato and Aristotle do not name the book, so that is put in front, and
/// [cited] is the number by which readers know the place.
({String ref, String? cited}) _glauxRef(Map<String, String> a) {
  final divisions = [
    for (final e in a.entries)
      if (e.key.startsWith('div_') && e.value.isNotEmpty) e.value,
  ];
  final place = a['line'] ?? divisions.lastOrNull ?? '1';
  final part = divisions.firstOrNull;
  String clean(String s) => s.trim().replaceAll(RegExp(r'\s+'), '_');
  if (part == null || place == part || place.startsWith('$part.')) {
    return (ref: clean(place), cited: null);
  }
  return (ref: '${clean(part)}.${clean(place)}', cited: a.containsKey('line') ? null : place);
}

const _classes = {
  'n': 'noun', 'v': 'verb', 'a': 'adj', 'd': 'adv', 'l': 'det', 'g': 'ptcl', 'c': 'conj', //
  'b': 'conj', 'r': 'prep', 'p': 'pron', 'm': 'num', 'i': 'intj',
};

const _features = [
  ('Person', {'1': '1', '2': '2', '3': '3'}),
  ('Number', {'s': 'Sing', 'p': 'Plur', 'd': 'Dual'}),
  (
    'Tense',
    {'p': 'Pres', 'i': 'Imp', 'r': 'Perf', 'l': 'Pqp', 't': 'FutPerf', 'f': 'Fut', 'a': 'Aor'},
  ),
  ('Mood', {'i': 'Ind', 's': 'Sub', 'o': 'Opt', 'm': 'Imp', 'n': 'Inf', 'p': 'Part', 'g': 'Ger'}),
  ('Voice', {'a': 'Act', 'p': 'Pass', 'm': 'Mid', 'e': 'Mid,Pass'}),
  ('Gender', {'m': 'Masc', 'f': 'Fem', 'n': 'Neut', 'c': 'Com'}),
  ('Case', {'n': 'Nom', 'g': 'Gen', 'd': 'Dat', 'a': 'Acc', 'v': 'Voc', 'b': 'Abl', 'l': 'Loc'}),
  ('Degree', {'c': 'Cmp', 's': 'Sup'}),
];

/// `Case=Nom|Number=Sing` for a code of the Ancient Greek and Latin Dependency
/// Treebank, such as `n-s---mn-`.
String featuresOfPostag(String code) {
  if (code.length < 9) return '';
  final out = <String>[];
  for (final (i, (name, values)) in _features.indexed) {
    final value = values[code[i + 1]];
    if (value == null) continue;
    final infinite = const {'Inf', 'Part', 'Ger'}.contains(value);
    out.add('${name == 'Mood' && infinite ? 'VerbForm' : name}=$value');
  }
  return (out..sort()).join('|');
}

/// Reads a volume of the Patrologia Graeca as recognised and analysed by Calfa
/// and GREgORI: a word, its letters, its dictionary form and its class in each
/// block. The places are the pages and lines of the scan. Where Migne's columns and their letters begin
/// is in [columns], for each page, before the line `at`, counted from 1 (see [greekPlaces]).
ImportResult importCalfa(
  Iterable<String> lines,
  PackInfo info, {
  Map<int, List<({int at, String n})>> columns = const {},
}) {
  final result = ImportResult(PackBuilder(info)), line = RunningText(result.pack);
  final place = RegExp(r'Page (\d+), Line (\d+)');
  var page = 0;
  var waiting = <({int at, String n})>[];
  for (final l in lines) {
    if (l.startsWith('<')) {
      final m = l.startsWith('<w') ? place.firstMatch(l) : null;
      if (m != null) {
        line.at('${m[1]}.${m[2]}');
        final (now, row) = (int.parse(m[1]!), int.parse(m[2]!));
        if (now != page) {
          // One whose first line is not in the text begins on the page all the same.
          waiting = [...?columns[page = now]];
        }
        while (waiting.isNotEmpty && waiting.first.at <= row) {
          final token = result.pack.tokenCount;
          result.pack.annotations.add(
            Annotation('milestone', token, token, {'unit': 'PG', 'n': waiting.removeAt(0).n}),
          );
        }
      }
      continue;
    }
    final cells = l.split('\t');
    if (cells.length < 5) {
      if (l.trim().isNotEmpty) result.warn('line without an analysis left out');
      continue;
    }
    final word = cells[0].trim();
    final core = wordPattern.firstMatch(word);
    if (core == null) {
      line.sign(word);
      continue;
    }
    // GREgORI writes τν9 and the like where it knows no word.
    final known = !cells[2].contains(RegExp(r'\d'));
    line.word(core[0]!, {
      if (known) 'lemma': compose(cells[2].trim()),
      if (known) 'pos': _calfaClass(cells[4].trim()),
    });
    if (word.substring(core.end) case final sign when sign.isNotEmpty) line.sign(sign);
  }
  return result;
}

String _calfaClass(String code) => switch (code) {
  'V' => 'verb',
  'A' => 'adj',
  'DET' => 'det',
  'I+Adv' => 'adv',
  'I+Prep' => 'prep',
  'I+Part' => 'ptcl',
  'I+Conj' => 'conj',
  'I+Intj' => 'intj',
  'N+Com' => 'noun',
  _ when code.startsWith('N+') => 'name',
  _ when code.startsWith('NUM') => 'num',
  _ when code.startsWith('PRO') => 'pron',
  _ => '',
};
