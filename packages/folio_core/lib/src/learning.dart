/// Independent offline learning engine. Uses the exact evidence of a Pack;
/// never silently folds a Greek accent, Hebrew point, Arabic vowel or sense ID.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'pack.dart';
import 'unicode.dart';

enum LearningSkill { recognition, production, spelling, morphology, diacritics }

enum LearningOutcome { correct, incorrect, assisted, selfAssessed }

enum LearningStatus { unknown, learning, mastered, declared, unanalysed }

/// A stable lexical identity. Strong numbers are only used when supplied;
/// no guess that a same-spelled lemma in another edition has the same sense.
class LearningKey {
  const LearningKey(this.language, this.lemma, [this.lexicalId = '']);
  final String language, lemma, lexicalId;

  String get id => jsonEncode([language, lemma, lexicalId]);

  static LearningKey? at(Pack pack, int token) {
    final lemma = pack.layer('lemma')?.value(token).trim() ?? '';
    if (lemma.isEmpty) return null;
    final guess = pack.layer('guess')?.value(token).trim() ?? '';
    if (guess.isNotEmpty && guess != 'false' && guess != '0') return null;
    final lexicalId = pack.layer('strong')?.value(token).trim() ?? '';
    return LearningKey(pack.info.language, compose(lemma), lexicalId);
  }
}

/// One edition-local attestation, kept separate from the durable learning key.
class LearningExample {
  const LearningExample(
    this.ref,
    this.token,
    this.form,
    this.gloss,
    this.pos,
    this.morph,
    this.root,
  );
  final String ref, form, gloss, pos, morph, root;
  final int token;
}

class LearningWord {
  LearningWord(this.key);
  final LearningKey key;
  int count = 0;
  final Map<String, int> glosses = {};
  final Map<String, int> forms = {};
  final Set<String> roots = {};
  final List<LearningExample> examples = [];

  String get gloss {
    final choices = glosses.keys.toList()
      ..sort((a, b) {
        final n = glosses[b]!.compareTo(glosses[a]!);
        return n == 0 ? a.compareTo(b) : n;
      });
    return choices.firstOrNull ?? '';
  }
}

class LearningCoverage {
  const LearningCoverage(
    this.total,
    this.analysed,
    this.mastered,
    this.declared,
    this.learning,
    this.unknownTypes,
  );
  final int total, analysed, mastered, declared, learning, unknownTypes;
  int get unanalysed => total - analysed;
  double? get fraction => total == 0 ? null : mastered / total;
  double? get includingDeclared => total == 0 ? null : (mastered + declared) / total;
  Map<String, Object?> toJson() => {
    'tokens': total,
    'analysed': analysed,
    'unanalysed': unanalysed,
    'mastered': mastered,
    'declared': declared,
    'learning': learning,
    'unknown_types': unknownTypes,
    'mastered_fraction': fraction,
    'including_declared_fraction': includingDeclared,
  };
}

/// Count one exact witness; scope uses source passage indices, not silently
/// merged editions. Missing lemma tokens are in the denominator, not mastered.
class LearningDeck {
  LearningDeck(this.pack, {Iterable<int>? passages}) {
    final selected = (passages ?? Iterable<int>.generate(pack.passageCount)).toSet().toList()
      ..sort();
    for (final p in selected) {
      if (p < 0 || p >= pack.passageCount) throw RangeError.index(p, pack.refs);
      for (var t = pack.start(p); t < pack.end(p); t++) {
        total++;
        final key = LearningKey.at(pack, t);
        if (key == null) continue;
        final word = _words.putIfAbsent(key.id, () => LearningWord(key));
        word.count++;
        analysed++;
        String value(String layer) => pack.layer(layer)?.value(t).trim() ?? '';
        final gloss = value('gloss'), form = value('text'), root = value('root');
        if (gloss.isNotEmpty) word.glosses.update(gloss, (n) => n + 1, ifAbsent: () => 1);
        if (form.isNotEmpty) word.forms.update(form, (n) => n + 1, ifAbsent: () => 1);
        if (root.isNotEmpty) word.roots.add(root);
        if (word.examples.length < 6) {
          word.examples.add(
            LearningExample(pack.refs[p], t, form, gloss, value('pos'), value('morph'), root),
          );
        }
      }
    }
  }

  final Pack pack;
  int total = 0, analysed = 0;
  final Map<String, LearningWord> _words = {};
  late final List<LearningWord> words = List.unmodifiable(
    _words.values.toList()..sort((a, b) {
      final n = b.count.compareTo(a.count);
      return n == 0 ? a.key.id.compareTo(b.key.id) : n;
    }),
  );

  LearningWord? word(String id) => _words[id];

  LearningCoverage coverage(LearningProfile profile) {
    var mastered = 0, declared = 0, learning = 0, unknownTypes = 0;
    for (final w in words) {
      switch (profile.status(w.key)) {
        case LearningStatus.mastered:
          mastered += w.count;
        case LearningStatus.declared:
          declared += w.count;
        case LearningStatus.learning:
          learning += w.count;
          unknownTypes++;
        default:
          unknownTypes++;
      }
    }
    return LearningCoverage(total, analysed, mastered, declared, learning, unknownTypes);
  }

  /// Next cards: all due playable cards first, then a bounded number of new
  /// ones, ordered by payoff. An unavailable gloss is not a guessed answer.
  List<LearningWord> session(
    LearningProfile profile,
    DateTime now, {
    LearningSkill skill = LearningSkill.recognition,
    int limit = 20,
    int newLimit = 5,
  }) {
    if (limit < 0 || newLimit < 0) throw ArgumentError('Negative session limit');
    final due = <LearningWord>[], fresh = <LearningWord>[];
    final glossCounts = <String, int>{}, lemmaCounts = <String, int>{};
    for (final w in words) {
      lemmaCounts.update(w.key.lemma, (n) => n + 1, ifAbsent: () => 1);
    }
    if (skill == LearningSkill.production) {
      for (final w in words) {
        final g = compose(w.gloss.trim()).toLowerCase();
        if (g.isNotEmpty) glossCounts.update(g, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    for (final word in words) {
      if (word.gloss.isEmpty || lemmaCounts[word.key.lemma] != 1) continue;
      if (skill == LearningSkill.production &&
          glossCounts[compose(word.gloss.trim()).toLowerCase()] != 1) {
        continue;
      }
      final r = profile.review(word.key, skill);
      if (r == null) {
        if (skill != LearningSkill.recognition || !profile.isDeclared(word.key)) fresh.add(word);
      } else if (!r.due.isAfter(now)) {
        due.add(word);
      }
    }
    due.sort((a, b) {
      final n = profile.review(a.key, skill)!.due.compareTo(profile.review(b.key, skill)!.due);
      if (n != 0) return n;
      final frequency = b.count.compareTo(a.count);
      return frequency == 0 ? a.key.id.compareTo(b.key.id) : frequency;
    });
    return [...due, ...fresh.take(newLimit)].take(limit).toList();
  }

  /// Relations attested by a supplied root layer only. A shared spelling or
  /// a similar stem is not by itself evidence of historical derivation.
  List<LearningWord> family(LearningWord word) => word.roots.isEmpty
      ? const []
      : words.where((w) => w != word && w.roots.any(word.roots.contains)).toList();

  /// Same unmarked spelling, different actual edition forms. Exact attested
  /// forms are the answers, not a judgement of every possible grammatical form.
  List<LearningExercise> diacriticExercises({int limit = 30}) {
    if (limit <= 0) return const [];
    final groups = <String, Map<String, LearningExample>>{};
    for (final w in words) {
      for (final e in w.examples) {
        final exact = compose(e.form);
        if (exact.isEmpty) continue;
        final unmarked = String.fromCharCodes(decompose(exact).where((r) => !isMark(r)));
        groups.putIfAbsent(unmarked, () => {})[exact] = e;
      }
    }
    final result = <LearningExercise>[];
    for (final w in words) {
      for (final e in w.examples) {
        final exact = compose(e.form);
        final unmarked = String.fromCharCodes(decompose(exact).where((r) => !isMark(r)));
        final alternatives = groups[unmarked];
        if (alternatives == null || alternatives.length < 2) continue;
        final p = pack.passageOf(e.token);
        final before = pack.start(p), after = pack.end(p);
        final prompt = [
          for (var i = math.max(before, e.token - 6); i < math.min(after, e.token + 7); i++)
            i == e.token ? '____' : pack.layer('text')!.value(i),
        ].join(' ');
        result.add(
          LearningExercise(
            w.key,
            LearningSkill.diacritics,
            prompt,
            exact,
            e.ref,
            alternatives.keys.toList()..sort(),
            contextId: '${pack.info.id}:${e.ref}:${e.token - before}',
          ),
        );
        if (result.length >= limit) return result;
      }
    }
    return result;
  }

  /// Source-attested parsing prompts. Keep the token context and exact tag;
  /// grammar review never promotes vocabulary mastery.
  List<LearningExercise> morphologyExercises({int limit = 30}) {
    if (limit <= 0) return const [];
    final out = <LearningExercise>[];
    for (final word in words) {
      for (final e in word.examples) {
        if (e.morph.isEmpty && e.pos.isEmpty) continue;
        final p = pack.passageOf(e.token);
        final answer = [e.pos, e.morph].where((s) => s.isNotEmpty).join(' · ');
        final start = pack.start(p);
        out.add(
          LearningExercise(
            word.key,
            LearningSkill.morphology,
            '${e.form} — ${pack.passageText(p)}',
            answer,
            e.ref,
            const [],
            contextId: '${pack.info.id}:${e.ref}:${e.token - start}',
          ),
        );
        if (out.length >= limit) return out;
      }
    }
    return out;
  }
}

class LearningExercise {
  const LearningExercise(
    this.key,
    this.skill,
    this.prompt,
    this.answer,
    this.ref,
    this.options, {
    this.contextId = '',
  });
  final LearningKey key;
  final LearningSkill skill;
  final String prompt, answer, ref, contextId;
  final List<String> options;

  bool accepts(String input) {
    final a = compose(input.trim()), b = compose(answer.trim());
    return a.isNotEmpty &&
        (skill == LearningSkill.recognition ? a.toLowerCase() == b.toLowerCase() : a == b);
  }

  static LearningExercise vocabulary(
    LearningDeck deck,
    LearningWord word,
    LearningSkill skill, {
    bool multipleChoice = false,
  }) {
    final reverse = skill == LearningSkill.production;
    final prompt = reverse ? word.gloss : word.key.lemma;
    final answer = reverse ? word.key.lemma : word.gloss;
    final options = <String>{answer};
    if (multipleChoice) {
      final seen = {compose(answer).toLowerCase()};
      for (final other in deck.words) {
        if (other == word ||
            other.gloss.isEmpty ||
            other.glosses.keys.any(word.glosses.containsKey) ||
            other.key.lemma == word.key.lemma) {
          continue;
        }
        final candidate = reverse ? other.key.lemma : other.gloss;
        if (seen.add(compose(candidate).toLowerCase())) options.add(candidate);
        if (options.length == 4) break;
      }
    }
    return LearningExercise(
      word.key,
      skill,
      prompt,
      answer,
      word.examples.firstOrNull?.ref ?? '',
      multipleChoice && options.length >= 2 ? (options.toList()..sort()) : const [],
    );
  }
}

int _day(DateTime date) => date.toUtc().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

class LearningReview {
  LearningReview({required this.due});
  DateTime due;
  int successes = 0, failures = 0, assisted = 0, selfAssessed = 0, streak = 0;
  int? lastDay;
  DateTime? lastAttempt;
  bool get mastered => streak >= 5;

  void answer(LearningOutcome outcome, DateTime time) {
    final now = time.toUtc(), today = _day(time);
    if (lastAttempt != null && now.isBefore(lastAttempt!)) {
      throw ArgumentError('Review time precedes last attempt');
    }
    final first = lastDay != today;
    lastDay = today;
    lastAttempt = now;
    switch (outcome) {
      case LearningOutcome.correct:
        successes++;
        if (first) streak++;
        // Later same-day successes never shorten a successful interval.
        final days = 1 << (streak - 1).clamp(0, 6).toInt();
        final next = now.add(Duration(days: days));
        if (due.isBefore(next)) due = next;
      case LearningOutcome.incorrect:
        failures++;
        streak = 0;
        due = now.add(const Duration(minutes: 10));
      case LearningOutcome.assisted:
        assisted++;
        due = now.add(const Duration(minutes: 10));
      case LearningOutcome.selfAssessed:
        selfAssessed++;
        due = now.add(const Duration(minutes: 10));
    }
  }

  Map<String, Object?> toJson() => {
    'due': due.toIso8601String(),
    'successes': successes,
    'failures': failures,
    'assisted': assisted,
    'self_assessed': selfAssessed,
    'streak': streak,
    'last_day': lastDay,
    'last': lastAttempt?.toIso8601String(),
  };

  factory LearningReview.fromJson(Map<String, Object?> json) {
    int count(String key) {
      final value = json[key];
      if (value is! int || value < 0) throw FormatException('Invalid $key');
      return value;
    }

    final review = LearningReview(due: DateTime.parse(json['due'] as String).toUtc())
      ..successes = count('successes')
      ..failures = count('failures')
      ..assisted = count('assisted')
      ..selfAssessed = count('self_assessed')
      ..streak = count('streak')
      ..lastDay = json['last_day'] as int?
      ..lastAttempt = json['last'] == null ? null : DateTime.parse(json['last'] as String).toUtc();
    if (review.streak > review.successes) throw const FormatException('Invalid streak');
    return review;
  }
}

/// Local, transportable profile. Explicit declaration is not measured mastery.
/// Unknown/malformed versions fail closed instead of overwriting progress.
class LearningProfile {
  final Map<String, LearningReview> _reviews = {};
  final Set<String> _declared = {};
  final Map<String, String> _mnemonics = {};

  String? mnemonic(LearningKey key) => _mnemonics[key.id];
  void setMnemonic(LearningKey key, String value) {
    if (value.trim().isEmpty) {
      _mnemonics.remove(key.id);
    } else {
      _mnemonics[key.id] = value.trim();
    }
  }

  String _id(LearningKey key, LearningSkill skill, String contextId) =>
      jsonEncode([key.id, skill.name, contextId]);

  LearningReview? review(LearningKey key, LearningSkill skill, {String contextId = ''}) =>
      _reviews[_id(key, skill, contextId)];

  bool isDeclared(LearningKey key) => _declared.contains(key.id);

  void declare(LearningKey key, bool known) {
    if (known) {
      _declared.add(key.id);
    } else {
      _declared.remove(key.id);
    }
  }

  LearningStatus status(LearningKey? key) {
    if (key == null) return LearningStatus.unanalysed;
    if (review(key, LearningSkill.recognition)?.mastered == true) return LearningStatus.mastered;
    if (isDeclared(key)) return LearningStatus.declared;
    return review(key, LearningSkill.recognition) == null
        ? LearningStatus.unknown
        : LearningStatus.learning;
  }

  void enroll(LearningKey key, DateTime now) {
    _reviews.putIfAbsent(
      _id(key, LearningSkill.recognition, ''),
      () => LearningReview(due: now.toUtc()),
    );
  }

  void answer(LearningExercise exercise, LearningOutcome outcome, DateTime now) {
    final id = _id(exercise.key, exercise.skill, exercise.contextId);
    final state = _reviews.putIfAbsent(id, () => LearningReview(due: now.toUtc()));
    state.answer(outcome, now);
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'declared': _declared.toList()..sort(),
    'mnemonics': {for (final key in _mnemonics.keys.toList()..sort()) key: _mnemonics[key]},
    'reviews': {for (final key in _reviews.keys.toList()..sort()) key: _reviews[key]!.toJson()},
  };

  factory LearningProfile.fromJson(Map<String, Object?> json) {
    if (json['version'] != 1) throw const FormatException('Unsupported learning profile version');
    final profile = LearningProfile();
    final declared = json['declared'] as List;
    final reviews = json['reviews'] as Map;
    for (final value in declared) {
      if (value is! String || !_validKey(value)) {
        throw const FormatException('Invalid vocabulary ID');
      }
      profile._declared.add(value);
    }
    for (final entry in (json['mnemonics'] as Map? ?? {}).entries) {
      final key = entry.key, value = entry.value;
      if (key is! String || !_validKey(key) || value is! String) {
        throw const FormatException('Invalid mnemonic');
      }
      profile._mnemonics[key] = value;
    }
    for (final entry in reviews.entries) {
      final key = entry.key as String;
      final parts = jsonDecode(key) as List;
      if (parts.length != 3 ||
          parts[0] is! String ||
          !_validKey(parts[0] as String) ||
          LearningSkill.values.asNameMap()[parts[1]] == null ||
          parts[2] is! String) {
        throw const FormatException('Invalid review ID');
      }
      profile._reviews[key] = LearningReview.fromJson(
        Map<String, Object?>.from(entry.value as Map),
      );
    }
    return profile;
  }
  LearningProfile();

  static bool _validKey(String raw) {
    final v = jsonDecode(raw);
    return v is List &&
        v.length == 3 &&
        v.every((x) => x is String) &&
        (v[0] as String).isNotEmpty &&
        (v[1] as String).isNotEmpty;
  }
}

/// Anki-compatible TSV of edition evidence, without exporting personal state.
/// Tabs/newlines are escaped as spaces; the original ref remains visible.
String learningDeckTsv(LearningDeck deck) {
  String field(String s) => s.replaceAll(RegExp(r'[\t\r\n]'), ' ');
  return [
    '#separator:Tab',
    '#html:false',
    '#columns:Lemma\tGloss\tEdition\tReference',
    for (final w in deck.words)
      if (w.gloss.isNotEmpty)
        [
          w.key.lemma,
          w.gloss,
          deck.pack.info.id,
          w.examples.firstOrNull?.ref ?? '',
        ].map(field).join('\t'),
  ].join('\n');
}

/// Import a user-provided tab-separated Anki list without treating it as
/// proof of mastery. Match an exact normalized lemma and source gloss, and
/// refuse ambiguous lexical IDs; do not strip markup or interpret HTML.
({int enrolled, int unmatched, int ambiguous}) enrollLearningTsv(
  LearningDeck deck,
  LearningProfile profile,
  String input,
  DateTime now,
) {
  final byLemma = <String, List<LearningWord>>{};
  for (final word in deck.words) {
    (byLemma[word.key.lemma] ??= []).add(word);
  }
  var enrolled = 0, unmatched = 0, ambiguous = 0;
  final seen = <String>{};
  for (final line in const LineSplitter().convert(input)) {
    if (line.trim().isEmpty || line.startsWith('#')) continue;
    final fields = line.split('\t');
    if (fields.length < 2) {
      unmatched++;
      continue;
    }
    final lemma = compose(fields.first.trim()), gloss = compose(fields[1].trim()).toLowerCase();
    final matches = (byLemma[lemma] ?? const <LearningWord>[])
        .where((w) => w.glosses.keys.any((g) => compose(g.trim()).toLowerCase() == gloss))
        .toList();
    if (matches.isEmpty) {
      unmatched++;
      continue;
    }
    if (matches.length != 1) {
      ambiguous++;
      continue;
    }
    if (seen.add(matches.single.key.id)) {
      profile.enroll(matches.single.key, now);
      enrolled++;
    }
  }
  return (enrolled: enrolled, unmatched: unmatched, ambiguous: ambiguous);
}
