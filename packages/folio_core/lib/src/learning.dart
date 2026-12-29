/// Independent offline learning engine. Uses the exact evidence of a Pack;
/// never silently folds a Greek accent, Hebrew point, Arabic vowel or sense ID.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'morphology.dart';
import 'pack.dart';
import 'passage_token_anchor.dart';
import 'unicode.dart';

part 'learning_practice.dart';
part 'learning_progress.dart';
part 'learning_relations.dart';

enum LearningSkill {
  recognition,
  production,
  spelling,
  morphology,
  diacritics,
  inflection,
  principalParts,
  syntax,
}

enum LearningOutcome { correct, incorrect, assisted, selfAssessed }

enum LearningStatus { unknown, learning, mastered, declared, unanalysed }

/// A stable lexical identity. Strong numbers are only used when supplied;
/// no guess that a same-spelled lemma in another edition has the same sense.
class LearningKey {
  const LearningKey(this.language, this.lemma, [this.lexicalId = '']);
  final String language, lemma, lexicalId;

  String get id => jsonEncode([language, lemma, lexicalId]);

  static final _strongId = RegExp(r'^[GH][0-9]+[a-z]?$');
  static final _senseId = RegExp(r'^[a-z][a-z0-9._-]{1,63}:[A-Za-z0-9._~/-]{1,128}$');

  static LearningKey? at(Pack pack, int token) {
    final lemma = pack.layer('lemma')?.value(token).trim() ?? '';
    if (lemma.isEmpty) return null;
    final guess = pack.layer('guess')?.value(token).trim() ?? '';
    if (guess.isNotEmpty && guess != 'false' && guess != '0') return null;
    final strong = pack.layer('strong')?.value(token).trim() ?? '';
    // A curated, namespace-qualified identity is an explicit pack assertion.
    // The human-readable 'sense' layer is not an identifier. A malformed
    // supplied ID must never fall back to a portable Strong number.
    final sense = pack.layer('learningSense')?.value(token).trim() ?? '';
    final lexicalId = sense.isNotEmpty
        ? (_senseId.hasMatch(sense)
              ? jsonEncode(['sense', sense])
              : jsonEncode([
                  'edition',
                  pack.info.id,
                  pack.layer('pos')?.value(token) ?? '',
                  strong,
                  sense,
                ]))
        : _strongId.hasMatch(strong)
        ? strong
        : jsonEncode(['edition', pack.info.id, pack.layer('pos')?.value(token) ?? '', strong]);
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
    this.root, {
    this.edition = '',
  });
  final String ref, form, gloss, pos, morph, root, edition;
  final int token;

  /// Resolve only against the same passage text, edition and lexical analysis.
  PassageTokenAnchor? anchor(LearningVocabulary deck, LearningKey key, Pack installed) {
    final original = deck.sourcePack(edition);
    if (original == null) return null;
    final anchor = PassageTokenAnchor.capture(original, token);
    final current = anchor?.resolve(installed);
    if (current == null ||
        anchor?.reference != ref ||
        LearningKey.at(installed, current)?.id != key.id) {
      return null;
    }
    String value(String layer) => installed.layer(layer)?.value(current).trim() ?? '';
    if (value('text') != form ||
        value('gloss') != gloss ||
        value('pos') != pos ||
        value('morph') != morph ||
        value('root') != root) {
      return null;
    }
    return anchor;
  }
}

/// An attested form/POS/parsing combination, not a generated paradigm slot.
/// Count each occurrence and retain its first source passage.
class LearningInflection {
  LearningInflection(this.source, [this._count = 1]);
  final LearningExample source;
  int _count;
  int get count => _count;
  String get form => source.form;
  String get pos => source.pos;
  String get morph => source.morph;
}

class LearningWord {
  LearningWord(this.key);
  final LearningKey key;
  int count = 0;
  final Map<String, int> glosses = {};
  final Map<String, int> forms = {};
  final Set<String> roots = {};
  final List<LearningExample> examples = [];

  final _inflections = <(String, String, String), LearningInflection>{};
  late final List<LearningInflection> inflections = List.unmodifiable(
    _inflections.values.toList()..sort((a, b) {
      final count = b.count.compareTo(a.count);
      if (count != 0) return count;
      final form = a.form.compareTo(b.form);
      if (form != 0) return form;
      final pos = a.pos.compareTo(b.pos);
      return pos == 0 ? a.morph.compareTo(b.morph) : pos;
    }),
  );

  // A later gloss can win even after the bounded example list has filled.
  final _syntax = <(String, String), LearningExample>{};
  final _glossSources = <String, LearningExample>{};
  LearningExample? get glossSource => _glossSources[gloss];

  Iterable<LearningExample> get attestations sync* {
    final source = glossSource;
    if (source != null) yield source;
    yield* examples.where((e) => !identical(e, source));
  }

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
  double? get fraction => analysed == 0 ? null : mastered / total;
  double? get includingDeclared => analysed == 0 ? null : (mastered + declared) / total;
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
class LearningDeck extends LearningVocabulary {
  LearningDeck(this.pack, {Iterable<int>? passages}) {
    final relation = pack.layer('relation');
    final subject = pack.layer('subject');
    final selected = passages == null
        ? Iterable<int>.generate(pack.passageCount)
        : (passages.toSet().toList()..sort());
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
        final pos = value('pos'), morph = value('morph');
        final formKey = (form, pos, morph);
        final tagged = form.isNotEmpty && (pos.isNotEmpty || morph.isNotEmpty);
        final existing = word._inflections[formKey];
        if (existing != null) existing._count++;
        if (gloss.isNotEmpty) word.glosses.update(gloss, (n) => n + 1, ifAbsent: () => 1);
        if (form.isNotEmpty) word.forms.update(form, (n) => n + 1, ifAbsent: () => 1);
        if (root.isNotEmpty) word.roots.add(root);
        final pointer = int.tryParse(subject?.value(t) ?? '');
        final syntax =
            pointer != null && pointer != t && pointer >= pack.start(p) && pointer < pack.end(p)
            ? _subjectMarker
            : relation?.value(t).trim() ?? '';
        final newSyntax =
            syntax.isNotEmpty && syntax != '_' && !word._syntax.containsKey((form, syntax));
        if (word.examples.length < 6 ||
            newSyntax ||
            (tagged && existing == null) ||
            (gloss.isNotEmpty && !word._glossSources.containsKey(gloss))) {
          final example = LearningExample(
            pack.refs[p],
            t,
            form,
            gloss,
            pos,
            morph,
            root,
            edition: pack.info.id,
          );
          if (word.examples.length < 6) word.examples.add(example);
          if (newSyntax) word._syntax[(form, syntax)] = example;
          if (tagged && existing == null) word._inflections[formKey] = LearningInflection(example);
          if (gloss.isNotEmpty) word._glossSources.putIfAbsent(gloss, () => example);
        }
      }
    }
  }

  final Pack pack;
  @override
  Pack? sourcePack(String id) => id == pack.info.id ? pack : null;
  @override
  String get title => pack.info.title;
  @override
  List<String> get editions => [pack.info.id];

  @override
  Iterable<LearningExercise> contextualExercises(LearningSkill skill) => switch (skill) {
    LearningSkill.diacritics => _diacriticExercises(),
    LearningSkill.spelling => _clozeExercises(),
    LearningSkill.morphology => _morphologyExercises(),
    LearningSkill.inflection || LearningSkill.principalParts => _formExercises(this, skill),
    LearningSkill.syntax => _syntaxExercises(this),
    _ => const [],
  };

  List<LearningExercise> diacriticExercises({int limit = 30}) =>
      limit <= 0 ? const [] : _diacriticExercises().take(limit).toList();

  List<LearningExercise> morphologyExercises({int limit = 30}) =>
      limit <= 0 ? const [] : _morphologyExercises().take(limit).toList();

  // Binding to the exact supplied answer prevents changed annotations from
  // inheriting mastery of an earlier exercise.
  String _context(LearningExample e, int offset, String answer) =>
      jsonEncode([pack.info.id, e.ref, offset, e.form, answer]);

  /// Same unmarked spelling, different actual edition forms. Exact attested
  /// forms are the answers, not a judgement of every possible grammatical form.
  Iterable<LearningExercise> _diacriticExercises() sync* {
    final groups = <String, Map<String, LearningExample>>{};
    for (final w in words) {
      for (final e in w.examples) {
        final exact = compose(e.form);
        if (exact.isEmpty) continue;
        final unmarked = String.fromCharCodes(decompose(exact).where((r) => !isMark(r)));
        groups.putIfAbsent(unmarked, () => {})[exact] = e;
      }
    }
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
        yield LearningExercise(
          w.key,
          LearningSkill.diacritics,
          prompt,
          exact,
          e.ref,
          alternatives.keys.toList()..sort(),
          source: e,
          contextId: _context(e, e.token - before, exact),
          edition: pack.info.id,
        );
      }
    }
  }

  /// Restore the exact attested surface form in a bounded context. Identical
  /// displayed prompts with conflicting source answers are excluded, rather
  /// than presenting a potentially ambiguous exercise as a spelling test.
  Iterable<LearningExercise> _clozeExercises() sync* {
    final candidates = <LearningExercise>[];
    final answers = <String, Set<String>>{};
    final text = pack.layer('text');
    if (text == null) return;
    for (final word in words) {
      for (final example in word.examples) {
        final answer = compose(example.form);
        if (answer.isEmpty) continue;
        final passage = pack.passageOf(example.token);
        final start = pack.start(passage), end = pack.end(passage);
        final visible = [
          for (
            var i = math.max(start, example.token - 6);
            i < math.min(end, example.token + 7);
            i++
          )
            i == example.token ? '____' : text.value(i),
        ];
        if (visible.length < 2) continue;
        final prompt = [
          visible.join(' '),
          example.gloss,
          example.pos,
          example.morph,
        ].where((s) => s.isNotEmpty).join(' · ');
        (answers[prompt] ??= {}).add(answer);
        candidates.add(
          LearningExercise(
            word.key,
            LearningSkill.spelling,
            prompt,
            answer,
            example.ref,
            const [],
            source: example,
            contextId: _context(example, example.token - start, answer),
            edition: pack.info.id,
          ),
        );
      }
    }
    for (final exercise in candidates) {
      if (answers[exercise.prompt]!.length == 1) yield exercise;
    }
  }

  /// Source-attested parsing prompts. Keep the token context and exact tag;
  /// grammar review never promotes vocabulary mastery.
  Iterable<LearningExercise> _morphologyExercises() sync* {
    for (final word in words) {
      for (final inflection in word.inflections) {
        final e = inflection.source;
        final p = pack.passageOf(e.token);
        final answer = [e.pos, e.morph].where((s) => s.isNotEmpty).join(' · ');
        final start = pack.start(p);
        yield LearningExercise(
          word.key,
          LearningSkill.morphology,
          '${e.form} — ${pack.passageText(p)}',
          answer,
          e.ref,
          const [],
          source: e,
          contextId: _context(e, e.token - start, answer),
          edition: pack.info.id,
        );
      }
    }
  }
}

/// Shared vocabulary operations for one edition or an explicit collection.
abstract class LearningVocabulary {
  String get title;
  List<String> get editions;

  Pack? sourcePack(String id);
  Iterable<LearningExercise> contextualExercises(LearningSkill skill);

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
    bool savedOnly = false,
  }) {
    if (limit < 0 || newLimit < 0) throw ArgumentError('Negative session limit');
    final due = <LearningWord>[], fresh = <LearningWord>[];
    final glossCounts = <String, int>{}, lemmaCounts = <String, int>{};
    String lemmaKey(LearningWord w) => jsonEncode([w.key.language, w.key.lemma]);
    for (final w in words) {
      lemmaCounts.update(lemmaKey(w), (n) => n + 1, ifAbsent: () => 1);
    }
    if (skill == LearningSkill.production) {
      for (final w in words) {
        final g = compose(w.gloss.trim()).toLowerCase();
        if (g.isNotEmpty) glossCounts.update(g, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    for (final word in words) {
      if (savedOnly && !profile.saved(word.key)) continue;
      if (word.gloss.isEmpty || lemmaCounts[lemmaKey(word)] != 1) continue;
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
      final ease = profile
          .review(a.key, skill)!
          .easinessFactor
          .compareTo(profile.review(b.key, skill)!.easinessFactor);
      if (ease != 0) return ease;
      final frequency = b.count.compareTo(a.count);
      return frequency == 0 ? a.key.id.compareTo(b.key.id) : frequency;
    });
    return [...due, ...fresh.take(newLimit)].take(limit).toList();
  }

  /// Relations attested by a supplied root layer only. A shared spelling or
  /// a similar stem is not by itself evidence of historical derivation.
  List<LearningWord> family(LearningWord word) => word.roots.isEmpty
      ? const []
      : words
            .where(
              (w) =>
                  w != word &&
                  w.key.language == word.key.language &&
                  w.roots.any(word.roots.contains),
            )
            .toList();

  /// Inspect every playable representative once, keep overdue reviews ahead
  /// of fresh prompts, and avoid returning already reviewed future cards.
  List<LearningExercise> contextualSession(
    LearningProfile profile,
    DateTime now, {
    required LearningSkill skill,
    int limit = 20,
    int newLimit = 5,
    bool savedOnly = false,
    bool multipleChoice = true,
  }) {
    if (limit < 0 || newLimit < 0) throw ArgumentError('Negative session limit');
    final due = <LearningExercise>[], fresh = <LearningExercise>[];
    final seen = <String>{};
    LearningReview? review(LearningExercise e) =>
        profile.review(e.key, e.skill, contextId: e.contextId);
    for (final e in contextualExercises(skill)) {
      if (savedOnly && !profile.saved(e.key)) continue;
      if (!seen.add(jsonEncode([e.key.id, e.contextId]))) continue;
      final r = review(e);
      if (r == null) {
        if (fresh.length < newLimit) fresh.add(e);
      } else if (!r.due.isAfter(now)) {
        due.add(e);
      }
    }
    due.sort((a, b) {
      final n = review(a)!.due.compareTo(review(b)!.due);
      if (n != 0) return n;
      final ease = review(a)!.easinessFactor.compareTo(review(b)!.easinessFactor);
      if (ease != 0) return ease;
      return a.contextId.compareTo(b.contextId);
    });
    return [
      for (final e in [...due, ...fresh].take(limit))
        if (multipleChoice || e.options.isEmpty)
          e
        else
          LearningExercise(
            e.key,
            e.skill,
            e.prompt,
            e.answer,
            e.ref,
            const [],
            source: e.source,
            askSubject: e.askSubject,
            contextId: e.contextId,
            edition: e.edition,
          ),
    ];
  }
}

/// Distinct selected editions remain distinct witnesses in the denominator.
/// Portable lexical IDs share one review card.
class LearningCollection extends LearningVocabulary {
  LearningCollection(Iterable<Pack> packs) {
    for (final pack in packs) {
      if (_decks.containsKey(pack.info.id)) {
        if (!identical(_decks[pack.info.id]!.pack, pack)) {
          throw ArgumentError('Choose only one installed version of each edition');
        }
        continue;
      }
      final deck = LearningDeck(pack);
      _decks[pack.info.id] = deck;
      total += deck.total;
      analysed += deck.analysed;
      for (final word in deck.words) {
        final target = _words.putIfAbsent(word.key.id, () => LearningWord(word.key));
        target.count += word.count;
        for (final e in word.glosses.entries) {
          target.glosses.update(e.key, (n) => n + e.value, ifAbsent: () => e.value);
        }
        for (final e in word.forms.entries) {
          target.forms.update(e.key, (n) => n + e.value, ifAbsent: () => e.value);
        }
        for (final e in word._inflections.entries) {
          final existing = target._inflections[e.key];
          if (existing == null) {
            target._inflections[e.key] = LearningInflection(e.value.source, e.value.count);
          } else {
            existing._count += e.value.count;
          }
        }
        for (final e in word._glossSources.entries) {
          target._glossSources.putIfAbsent(e.key, () => e.value);
        }
        target.roots.addAll(word.roots);
        target.examples.addAll(word.examples.take(math.max(0, 12 - target.examples.length)));
      }
    }
    if (_decks.isEmpty) throw ArgumentError('Select at least one edition');
  }

  final _decks = <String, LearningDeck>{};
  LearningDeck? editionDeck(String id) => _decks[id];

  @override
  Pack? sourcePack(String id) => _decks[id]?.pack;
  @override
  List<String> get editions => List.unmodifiable(_decks.keys);
  @override
  String get title => _decks.values.map((d) => d.title).join(' · ');
  @override
  Iterable<LearningExercise> contextualExercises(LearningSkill skill) sync* {
    for (final deck in _decks.values) {
      yield* deck.contextualExercises(skill);
    }
  }

  Map<String, LearningCoverage> coverageByEdition(LearningProfile profile) => {
    for (final e in _decks.entries) e.key: e.value.coverage(profile),
  };
}

class LearningExercise {
  const LearningExercise(
    this.key,
    this.skill,
    this.prompt,
    this.answer,
    this.ref,
    this.options, {
    this.source,
    this.askSubject = false,
    this.contextId = '',
    this.edition = '',
  });
  final LearningKey key;
  final LearningSkill skill;
  final LearningExample? source;
  final bool askSubject;
  final String prompt, answer, ref, contextId, edition;
  final List<String> options;

  bool accepts(String input) {
    final a = compose(input.trim()), b = compose(answer.trim());
    return a.isNotEmpty &&
        (skill == LearningSkill.recognition ? a.toLowerCase() == b.toLowerCase() : a == b);
  }

  static LearningExercise vocabulary(
    LearningVocabulary deck,
    LearningWord word,
    LearningSkill skill, {
    bool multipleChoice = false,
  }) {
    final reverse = skill == LearningSkill.production;
    final gloss = word.gloss;
    final source = word._glossSources[gloss];
    final prompt = reverse ? gloss : word.key.lemma;
    final answer = reverse ? word.key.lemma : gloss;
    final options = <String>{answer};
    if (multipleChoice) {
      final seen = {compose(answer).toLowerCase()};
      for (final other in deck.words) {
        if (other == word ||
            other.key.language != word.key.language ||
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
      source?.ref ?? '',
      multipleChoice && options.length >= 2 ? (options.toList()..sort()) : const [],
      source: source,
      edition: source?.edition ?? '',
    );
  }
}

int _day(DateTime date) => date.toUtc().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

class LearningReview {
  LearningReview({required this.due});
  DateTime due;
  int successes = 0, failures = 0, assisted = 0, selfAssessed = 0, streak = 0;
  // Observed only since this counter was introduced. Never infer delayed recall
  // from a streak, an imported interval or an aggregate count of successes.
  int delayedAttempts = 0, delayedCorrect = 0;
  int? lastDay;
  DateTime? lastAttempt;
  double easinessFactor = 2.5;
  bool get mastered => streak >= 5;

  // SM-2 ease update adapted from our WordUniverse SriService._recordResponse
  // (1a22b8effbd65f4093481159ee28d970c6f4527c). The stricter five-distinct-day
  // evidence rule and ten-minute lapse retry remain CrispFolio-specific.
  void _adjustEase(int quality) {
    easinessFactor = math.max(
      1.3,
      easinessFactor + 0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02),
    );
  }

  void answer(LearningOutcome outcome, DateTime time) {
    final now = time.toUtc(), today = _day(time);
    if (lastAttempt != null && now.isBefore(lastAttempt!)) {
      throw ArgumentError('Review time precedes last attempt');
    }
    final first = lastDay != today;
    if (lastAttempt != null &&
        first &&
        !now.isBefore(due) &&
        now.difference(lastAttempt!) >= const Duration(hours: 24) &&
        outcome != LearningOutcome.selfAssessed) {
      delayedAttempts++;
      if (outcome == LearningOutcome.correct) delayedCorrect++;
    }
    lastDay = today;
    lastAttempt = now;
    switch (outcome) {
      case LearningOutcome.correct:
        successes++;
        if (first) {
          streak++;
          _adjustEase(5);
          final days = switch (streak) {
            1 => 1,
            2 => 3,
            _ => math.min(30, (streak - 1) * easinessFactor.round()),
          };
          due = now.add(Duration(days: days));
        } else if (!due.isAfter(now)) {
          // A completed ten-minute retry exits today's queue. A same-day
          // repeat never advances ease, streak or a future due date.
          due = DateTime.utc(now.year, now.month, now.day + 1);
        }
      case LearningOutcome.incorrect:
        failures++;
        _adjustEase(1);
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
    'ease': easinessFactor,
    if (delayedAttempts > 0) ...{
      'delayed_attempts': delayedAttempts,
      'delayed_correct': delayedCorrect,
    },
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
      ..delayedAttempts = json.containsKey('delayed_attempts') ? count('delayed_attempts') : 0
      ..delayedCorrect = json.containsKey('delayed_correct') ? count('delayed_correct') : 0
      ..streak = count('streak')
      ..easinessFactor = (json['ease'] as num?)?.toDouble() ?? 2.5
      ..lastDay = json['last_day'] as int?
      ..lastAttempt = json['last'] == null ? null : DateTime.parse(json['last'] as String).toUtc();
    if ((review.lastAttempt != null && review.lastDay != _day(review.lastAttempt!)) ||
        review.streak > review.successes ||
        review.delayedCorrect > review.delayedAttempts ||
        review.delayedCorrect > review.successes ||
        review.delayedAttempts - review.delayedCorrect > review.failures + review.assisted ||
        !review.easinessFactor.isFinite ||
        review.easinessFactor < 1.3) {
      throw const FormatException('Invalid review evidence');
    }
    return review;
  }
}

/// Review settings travel with the private profile, not with a corpus pack.
class LearningPreferences {
  const LearningPreferences({
    this.skill = LearningSkill.recognition,
    this.newLimit = 5,
    this.multipleChoice = false,
  });
  static const supportedNewLimits = [0, 3, 5, 8, 12];
  final LearningSkill skill;
  final int newLimit;
  final bool multipleChoice;

  LearningPreferences copyWith({LearningSkill? skill, int? newLimit, bool? multipleChoice}) =>
      LearningPreferences(
        skill: skill ?? this.skill,
        newLimit: newLimit ?? this.newLimit,
        multipleChoice: multipleChoice ?? this.multipleChoice,
      );

  Map<String, Object?> toJson() => {
    'skill': skill.name,
    'new_limit': newLimit,
    'multiple_choice': multipleChoice,
  };

  factory LearningPreferences.fromJson(Map<String, Object?> json) {
    final skill = LearningSkill.values.asNameMap()[json['skill']];
    final limit = json['new_limit'], multiple = json['multiple_choice'];
    if (skill == null ||
        limit is! int ||
        !supportedNewLimits.contains(limit) ||
        multiple is! bool) {
      throw const FormatException('Invalid review preferences');
    }
    return LearningPreferences(skill: skill, newLimit: limit, multipleChoice: multiple);
  }
}

/// Local, transportable profile. Explicit declaration is not measured mastery.
/// Unknown/malformed versions fail closed instead of overwriting progress.
class LearningProfile {
  final Map<String, LearningReview> _reviews = {};
  final Set<String> _declared = {};
  final Set<String> _saved = {};
  bool saved(LearningKey key) => _saved.contains(key.id);
  void saveWord(LearningKey key, bool save) {
    if (save) {
      _saved.add(key.id);
    } else {
      _saved.remove(key.id);
    }
  }

  final Map<String, String> _mnemonics = {};

  LearningPreferences _preferences = const LearningPreferences();
  LearningPreferences get preferences => _preferences;
  void setPreferences(LearningPreferences value) {
    if (!LearningPreferences.supportedNewLimits.contains(value.newLimit)) {
      throw ArgumentError('Unsupported new-card limit');
    }
    _preferences = value;
  }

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

  /// Aggregate private review progress without leaking lexical IDs or notes.
  /// A contextual card is counted separately from vocabulary recognition.
  Map<String, Object?> summary(DateTime now) {
    final skills = <String, Object?>{};
    final bySkill = <String, List<LearningReview>>{};
    for (final entry in _reviews.entries) {
      final parts = jsonDecode(entry.key) as List;
      (bySkill[parts[1] as String] ??= []).add(entry.value);
    }
    for (final skill in LearningSkill.values) {
      var scheduled = 0, due = 0, mastered = 0, correct = 0, missed = 0;
      var assisted = 0, selfAssessed = 0;
      var delayedAttempts = 0, delayedCorrect = 0;
      for (final review in bySkill[skill.name] ?? const <LearningReview>[]) {
        scheduled++;
        if (!review.due.isAfter(now)) due++;
        if (review.mastered) mastered++;
        correct += review.successes;
        missed += review.failures;
        delayedAttempts += review.delayedAttempts;
        delayedCorrect += review.delayedCorrect;
        assisted += review.assisted;
        selfAssessed += review.selfAssessed;
      }
      skills[skill.name] = {
        'scheduled': scheduled,
        'due': due,
        'mastered': mastered,
        'correct': correct,
        'incorrect': missed,
        'assisted': assisted,
        'self_assessed': selfAssessed,
        'delayed_attempts': delayedAttempts,
        'delayed_correct': delayedCorrect,
      };
    }
    return {'skills': skills, 'declared': _declared.length};
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'preferences': _preferences.toJson(),
    'declared': _declared.toList()..sort(),
    if (_saved.isNotEmpty) 'saved': _saved.toList()..sort(),
    'mnemonics': {for (final key in _mnemonics.keys.toList()..sort()) key: _mnemonics[key]},
    'reviews': {for (final key in _reviews.keys.toList()..sort()) key: _reviews[key]!.toJson()},
  };

  factory LearningProfile.fromJson(Map<String, Object?> json) {
    if (json['version'] != 1) throw const FormatException('Unsupported learning profile version');
    final profile = LearningProfile();
    if (json.containsKey('preferences')) {
      final preferences = json['preferences'];
      if (preferences is! Map) throw const FormatException('Invalid review preferences');
      profile._preferences = LearningPreferences.fromJson(Map<String, Object?>.from(preferences));
    }
    final saved = json['saved'] ?? const <Object>[];
    if (saved is! List) throw const FormatException('Invalid saved vocabulary');
    for (final value in saved) {
      if (value is! String || !_validKey(value)) {
        throw const FormatException('Invalid saved vocabulary');
      }
      profile._saved.add(value);
    }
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

  /// Isolated copy for local edits. External input must still use fromJson.
  /// Avoid sorting and reparsing every lexical ID and date on each grade.
  LearningProfile copyForEdit() {
    final copy = LearningProfile().._preferences = _preferences;
    copy._declared.addAll(_declared);
    copy._saved.addAll(_saved);
    copy._mnemonics.addAll(_mnemonics);
    for (final entry in _reviews.entries) {
      final r = entry.value;
      copy._reviews[entry.key] = LearningReview(due: r.due)
        ..successes = r.successes
        ..failures = r.failures
        ..assisted = r.assisted
        ..selfAssessed = r.selfAssessed
        ..delayedAttempts = r.delayedAttempts
        ..delayedCorrect = r.delayedCorrect
        ..streak = r.streak
        ..easinessFactor = r.easinessFactor
        ..lastDay = r.lastDay
        ..lastAttempt = r.lastAttempt;
    }
    return copy;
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

const _stableTsvColumns = 'CrispFolio ID\tLemma\tGloss\tEdition\tReference\tLicence\tAttribution';

String _learningTsvId(LearningKey key) =>
    'cf1:${base64Url.encode(utf8.encode(key.id)).replaceAll('=', '')}';
String _learningTsvText(String value) => value.replaceAll(RegExp(r'[\t\r\n]'), ' ');

String _learningTsvField(String value) {
  final text = _learningTsvText(value);
  return text.contains('"') ? '"${text.replaceAll('"', '""')}"' : text;
}

/// One TSV record, including Anki's doubled quotes. Exported fields never
/// span physical lines. Reject malformed quoting instead of guessing fields.
List<String>? _learningTsvFields(String line) {
  final fields = <String>[];
  var i = 0;
  while (true) {
    final field = StringBuffer();
    if (i < line.length && line[i] == '"') {
      i++;
      var closed = false;
      while (i < line.length) {
        final c = line[i++];
        if (c == '"') {
          if (i < line.length && line[i] == '"') {
            field.write('"');
            i++;
          } else {
            closed = true;
            break;
          }
        } else {
          field.write(c);
        }
      }
      if (!closed || (i < line.length && line[i] != '\t')) return null;
    } else {
      while (i < line.length && line[i] != '\t') {
        field.write(line[i++]);
      }
    }
    fields.add(field.toString());
    if (i == line.length) return fields;
    i++; // tab
  }
}

/// Anki-compatible TSV of edition evidence, without exporting personal state.
/// By default retain the original simple four-field format. Stable-identity
/// export uses the first note field (not Anki's internal GUID), so homographs
/// and separate editions cannot overwrite each other. Include source rights.
String learningDeckTsv(LearningVocabulary deck, {bool stableIdentity = false}) {
  PackInfo? source(LearningWord word) {
    final edition = word.glossSource?.edition;
    return edition == null ? null : deck.sourcePack(edition)?.info;
  }

  return [
    '#separator:Tab',
    '#html:false',
    '#columns:${stableIdentity ? _stableTsvColumns : 'Lemma\tGloss\tEdition\tReference'}',
    for (final w in deck.words)
      if (w.gloss.isNotEmpty)
        [
          if (stableIdentity) _learningTsvId(w.key),
          w.key.lemma,
          w.gloss,
          w.glossSource?.edition ?? '',
          w.glossSource?.ref ?? '',
          if (stableIdentity) ...[source(w)?.licence.id ?? '', source(w)?.attribution ?? ''],
        ].map(_learningTsvField).join('\t'),
  ].join('\n');
}

/// Import user-provided tab-separated vocabulary without treating it as proof
/// of mastery. A stable-ID export must match the exact lexical ID AND lemma
/// and attested gloss; never fall back to another homograph. Legacy lists match
/// only unique lemma/gloss pairs. HTML and multiline records are unsupported.
({int enrolled, int unmatched, int ambiguous}) enrollLearningTsv(
  LearningVocabulary deck,
  LearningProfile profile,
  String input,
  DateTime now,
) {
  final byLemma = <String, List<LearningWord>>{};
  final byId = <String, LearningWord>{};
  for (final word in deck.words) {
    (byLemma[word.key.lemma] ??= []).add(word);
    byId[_learningTsvId(word.key)] = word;
  }
  var enrolled = 0, unmatched = 0, ambiguous = 0;
  final seen = <String>{};
  final lines = const LineSplitter().convert(input);
  final stable = lines.contains('#columns:$_stableTsvColumns');
  String glossKey(String value) => compose(_learningTsvText(value).trim()).toLowerCase();
  for (final line in lines) {
    if (line.trim().isEmpty || line.startsWith('#')) continue;
    final fields = _learningTsvFields(line);
    if (fields == null || fields.length < (stable ? 3 : 2)) {
      unmatched++;
      continue;
    }
    final lemma = compose(fields[stable ? 1 : 0].trim());
    final gloss = glossKey(fields[stable ? 2 : 1]);
    final candidates = stable ? [?byId[fields[0]]] : byLemma[lemma] ?? const <LearningWord>[];
    final matches = candidates
        .where(
          (word) => word.key.lemma == lemma && word.glosses.keys.any((g) => glossKey(g) == gloss),
        )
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
