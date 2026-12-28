part of 'learning.dart';

/// Each nonempty reference must resolve. Overlapping ranges count only once.
/// A semicolon or a newline separates references. Biblical commas stay intact.
List<int> learningPassages(Pack pack, String input) {
  final hits = <int>{};
  for (final raw in input.split(RegExp(r'[;\r\n]'))) {
    final ref = raw.trim();
    if (ref.isEmpty) continue;
    final found = pack.find(ref);
    final matches = found.isNotEmpty ? found : pack.resolve(ref);
    if (matches.isEmpty) throw FormatException('Unknown study reference: $ref');
    hits.addAll(matches);
  }
  if (hits.isEmpty) throw const FormatException('Choose a study reference');
  return hits.toList()..sort();
}

/// Extent of real lexical identity overlap, including repeated running words.
class LearningOverlap {
  const LearningOverlap(this.types, this.leftTokens, this.rightTokens);
  final int types, leftTokens, rightTokens;
  Map<String, int> toJson() => {
    'shared_types': types,
    'left_tokens': leftTokens,
    'right_tokens': rightTokens,
  };
}

extension LearningReadiness on LearningVocabulary {
  LearningOverlap overlapWith(LearningVocabulary other) {
    var types = 0, left = 0, right = 0;
    for (final word in words) {
      final match = other.word(word.key.id);
      if (match == null) continue;
      types++;
      left += word.count;
      right += match.count;
    }
    return LearningOverlap(types, left, right);
  }

  Iterable<LearningWord> priorities(LearningProfile profile) => words.where(
    (word) => switch (profile.status(word.key)) {
      LearningStatus.unknown || LearningStatus.learning => true,
      _ => false,
    },
  );
}

class LearningSection {
  const LearningSection(this.label, this.passages, this.coverage, this.next);
  final String label;
  final List<int> passages;
  final LearningCoverage coverage;
  final List<({LearningKey key, int count})> next;
  Map<String, Object?> toJson() => {
    'section': label,
    'passages': passages.length,
    ...coverage.toJson(),
    'priorities': [
      for (final item in next) {'id': item.key.id, 'lemma': item.key.lemma, 'tokens': item.count},
    ],
  };
}

/// Count one section at a time without allocating an entire deck per section.
/// The first dot-separated component is normally the book, the second the
/// chapter. A short reference stays in its own group.
List<LearningSection> learningSections(
  Pack pack,
  LearningProfile profile, {
  int depth = 2,
  int suggestions = 5,
  Iterable<int>? passages,
}) {
  if (depth < 1 || suggestions < 0) throw ArgumentError('Invalid study grouping');
  final groups = <String, List<int>>{};
  for (final p
      in passages == null
          ? Iterable<int>.generate(pack.passageCount)
          : (passages.toSet().toList()..sort())) {
    final ref = pack.refs[p].split('.').take(depth).join('.');
    (groups[ref] ??= []).add(p);
  }
  final sections = <LearningSection>[];
  for (final group in groups.entries) {
    final counts = <String, ({LearningKey key, int count})>{};
    var total = 0, analysed = 0, mastered = 0, declared = 0, learning = 0;
    for (final p in group.value) {
      for (var t = pack.start(p); t < pack.end(p); t++) {
        total++;
        final key = LearningKey.at(pack, t);
        if (key == null) continue;
        analysed++;
        final id = key.id;
        counts[id] = (key: key, count: (counts[id]?.count ?? 0) + 1);
      }
    }
    final missing = <({LearningKey key, int count})>[];
    for (final item in counts.values) {
      switch (profile.status(item.key)) {
        case LearningStatus.mastered:
          mastered += item.count;
        case LearningStatus.declared:
          declared += item.count;
        case LearningStatus.learning:
          learning += item.count;
          missing.add(item);
        default:
          missing.add(item);
      }
    }
    missing.sort((a, b) {
      final cmp = b.count.compareTo(a.count);
      return cmp == 0 ? a.key.id.compareTo(b.key.id) : cmp;
    });
    sections.add(
      LearningSection(
        group.key,
        List.unmodifiable(group.value),
        LearningCoverage(total, analysed, mastered, declared, learning, missing.length),
        missing.take(suggestions).toList(),
      ),
    );
  }
  sections.sort((a, b) {
    final cmp = (b.coverage.includingDeclared ?? -1).compareTo(a.coverage.includingDeclared ?? -1);
    return cmp == 0 ? a.passages.first.compareTo(b.passages.first) : cmp;
  });
  return sections;
}

// Restrict principal parts to explicitly tagged citation forms. An edition
// supplies the actual spelling. No reconstruction of unattested slots.
String? _principalPart(String language, LearningInflection form) {
  final tag = form.morph;
  if (language == 'grc') {
    return switch (tag) {
      'V-PAI-1S' => 'I · present active',
      'V-FAI-1S' => 'II · future active',
      'V-AAI-1S' || 'V-2AAI-1S' => 'III · aorist active',
      'V-RAI-1S' || 'V-2RAI-1S' => 'IV · perfect active',
      'V-RMI-1S' || 'V-RPI-1S' || 'V-REI-1S' => 'V · perfect middle/passive',
      'V-API-1S' || 'V-2API-1S' => 'VI · aorist passive',
      _ => null,
    };
  }
  if (language != 'la' || form.pos != 'VERB') return null;
  final features = tag.split('|').toSet();
  bool has(String s) => features.containsAll(s.split(' '));
  if (has('VerbForm=Inf Tense=Pres Voice=Act')) return 'II · present active infinitive';
  if (has('VerbForm=Fin Person=1 Number=Sing Mood=Ind Voice=Act')) {
    if (has('Tense=Pres')) return 'I · present active';
    if (has('Tense=Past Aspect=Perf') || has('Tense=Perf')) return 'III · perfect active';
  }
  if (has('VerbForm=Sup Case=Acc')) return 'IV · accusative supine';
  return null;
}

/// Adapted from WordUniverse buildConjugationChallenges at 1a22b8e.
/// Index distractors by the requested form and skip prompts that give away
/// their answer. Skip a slot entirely if the source supplies competing forms.
Iterable<LearningExercise> _formExercises(LearningDeck deck, LearningSkill skill) sync* {
  final answers = <(String, String), Set<String>>{};
  final pools = <String, Set<String>>{};
  final candidates = <({LearningWord word, LearningExample source, String slot})>[];
  for (final word in deck.words) {
    for (final f in word.inflections) {
      if (f.morph.isEmpty || f.morph == '_') continue;
      final slot = skill == LearningSkill.principalParts
          ? _principalPart(word.key.language, f)
          : [f.pos, f.morph].where((s) => s.isNotEmpty).join(' · ');
      if (slot == null) continue;
      final form = compose(f.form);
      (answers[(word.key.lemma, slot)] ??= {}).add(form);
      (pools[slot] ??= {}).add(form);
      candidates.add((word: word, source: f.source, slot: slot));
    }
  }
  final seen = <(String, String)>{};
  for (final (:word, :source, :slot) in candidates) {
    final key = (word.key.lemma, slot);
    final form = compose(source.form);
    if (answers[key]!.length != 1 ||
        !seen.add(key) ||
        form.toLowerCase() == word.key.lemma.toLowerCase()) {
      continue;
    }
    final alternatives = pools[slot]!
        .where((v) => v.toLowerCase() != form.toLowerCase() && !word.forms.containsKey(v))
        .take(3);
    final choices = [source.form, ...alternatives];
    final p = deck.pack.passageOf(source.token);
    final explanation = skill == LearningSkill.inflection
        ? explainMorphology(source.morph, word.key.language)
        : null;
    yield LearningExercise(
      word.key,
      skill,
      [word.key.lemma, slot, ?explanation].join(' · '),
      source.form,
      source.ref,
      choices.length < 3 ? const [] : (choices..sort()),
      edition: source.edition,
      source: source,
      contextId: jsonEncode([deck._context(source, source.token - deck.pack.start(p), form), slot]),
    );
  }
}

// A MACULA subject pointer is evidence for a subject question, never a
// dependency label. Null, multiple, reflexive and cross-passage targets are
// excluded while indexing. The marker cannot be a valid dependency label.
const _subjectMarker = '@subject';

Iterable<LearningExercise> _syntaxExercises(LearningDeck deck) sync* {
  final pack = deck.pack;
  final heads = pack.layer('head'), text = pack.layer('text');
  final subjects = pack.layer('subject');
  if (text == null || (heads == null && subjects == null)) return;
  for (final word in deck.words) {
    for (final item in word._syntax.entries) {
      final e = item.value, relation = item.key.$2;
      final askSubject = relation == _subjectMarker;
      final head = int.tryParse((askSubject ? subjects : heads)?.value(e.token) ?? '');
      final p = pack.passageOf(e.token), start = pack.start(p), end = pack.end(p);
      if (head == null ||
          head == e.token ||
          head < start ||
          head >= end ||
          relation == 'root' ||
          (!askSubject && !RegExp(r'^[A-Za-z][A-Za-z0-9:_-]*$').hasMatch(relation))) {
        continue;
      }
      final governor = text.value(head);
      if (governor.isEmpty || e.form.isEmpty) continue;
      if (askSubject && ((head - e.token).abs() > 20 || governor == e.form)) continue;
      final context = [
        for (
          var i = askSubject
              ? math.max(start, math.min(head, e.token) - 3)
              : math.max(start, e.token - 6);
          i <
              (askSubject
                  ? math.min(end, math.max(head, e.token) + 4)
                  : math.min(end, e.token + 7));
          i++
        )
          i == e.token ? '⟦${e.form}⟧' : text.value(i),
      ].join(' ');
      yield LearningExercise(
        word.key,
        LearningSkill.syntax,
        askSubject ? context : '$context · ${e.form} → $governor',
        askSubject ? governor : relation,
        e.ref,
        const [],
        askSubject: askSubject,
        edition: e.edition,
        source: e,
        contextId: jsonEncode([
          deck._context(e, e.token - start, relation),
          head - start,
          governor,
        ]),
      );
    }
  }
}
