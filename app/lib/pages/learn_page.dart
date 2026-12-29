import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/learning_session.dart';
import '../data/shelf.dart';
import '../data/learning_voice.dart';
import '../parts/save_file.dart';
import '../parts/hits.dart' show isText;
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart' show openReader;

bool _studyText(PackInfo info) =>
    isText(info) ||
    info.id == 'gltp-stoffel-epitome-vocabulary' ||
    info.id == 'dodson-greek-lexicon';

/// Local learner workspace. A degree of vocabulary recognition is not
/// equivalent to comprehension, parsing or translation expertise.
class LearnPage extends StatefulWidget {
  const LearnPage({
    super.key,
    this.initialPack,
    this.initialPassage,
    this.initialKey,
  });
  final Pack? initialPack;
  final int? initialPassage;
  final LearningKey? initialKey;
  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  LearningVocabulary? _deck;
  String? _selected;
  List<int>? _passages;
  bool _savedOnly = false;
  String _filter = '';
  bool _loading = false, _started = false, _saving = false, _revealed = false;
  Object? _error;
  int _generation = 0, _cursor = 0, _correct = 0;
  LearningSession? _active;
  List<LearningExercise> _queue = [];
  List<(PackInfo, LearningCoverage, LearningOverlap)>? _ranking;
  final _answer = TextEditingController();
  LearningExercise? get _exercise =>
      _cursor < _queue.length ? _queue[_cursor] : null;

  LearningVocabulary? _statsDeck;
  LearningProfile? _statsProfile;
  ({LearningCoverage coverage, List<LearningWord> priorities, bool hasGloss})? _stats;

  LearningVocabulary? _visibleDeck;
  LearningProfile? _visibleProfile;
  bool _visibleSavedOnly = false;
  String _visibleFilter = '';
  LearningKey? _visibleInitialKey;
  List<LearningWord>? _visibleCache;

  ({LearningCoverage coverage, List<LearningWord> priorities, bool hasGloss}) _deckStats(
    LearningVocabulary deck,
    LearningProfile profile,
  ) {
    final cached = _stats;
    if (cached != null && identical(_statsDeck, deck) && identical(_statsProfile, profile)) {
      return cached;
    }
    final coverage = deck.coverage(profile);
    final priorities = coverage.unknownTypes > 0
        ? deck.priorities(profile).take(5).toList()
        : const <LearningWord>[];
    final hasGloss = cached != null && identical(_statsDeck, deck)
        ? cached.hasGloss
        : deck.analysed > 0 && deck.words.any((word) => word.gloss.isNotEmpty);
    _statsDeck = deck;
    _statsProfile = profile;
    return _stats = (coverage: coverage, priorities: priorities, hasGloss: hasGloss);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final shelf = ShelfScope.of(context);
    _selected = widget.initialPack?.info.id;
    if (widget.initialPassage case final index?) _passages = [index];
    unawaited(_initialise(shelf));
  }

  Future<void> _initialise(Shelf shelf) async {
    try {
      await shelf.openLearningProfile();
      if (!mounted) return;
      if (widget.initialPack case final pack?) {
        _showPack(pack);
      } else {
        setState(() {});
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _showPack(Pack pack) {
    _selected = pack.info.id;
    _deck = LearningDeck(pack, passages: _passages);
    _active = null;
    _queue = [];
    _cursor = 0;
    _correct = 0;
    _revealed = false;
    _answer.clear();
    _ranking = null;
    setState(() {});
  }

  Future<void> _select(Shelf shelf, String id) async {
    final generation = ++_generation;
    setState(() {
      _selected = id;
      _deck = null;
      _passages = null;
      _loading = true;
      _error = null;
      _active = null;
      _queue = [];
      _cursor = 0;
      _ranking = null;
    });
    try {
      final pack = await shelf.openTransient(id);
      if (mounted && generation == _generation) _showPack(pack);
    } catch (e) {
      if (mounted && generation == _generation) setState(() => _error = e);
    } finally {
      if (mounted && generation == _generation)
        setState(() => _loading = false);
    }
  }

  Future<void> _selectCollection(Shelf shelf) async {
    final editions = shelf.items.where((i) => _studyText(i.info) && i.lemmas).toList();
    final available = editions.map((item) => item.info.id).toSet();
    final selected = <String>{...?_deck?.editions}..retainAll(available);
    final origin = editions.where((i) => i.info.id == _selected).firstOrNull?.info;
    final author = origin?.author?.trim();
    final authority = origin == null ? null : studyAuthorId(origin);
    final ids = await showDialog<List<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(tr('Choose editions to study together')),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: [
                if (author != null && authority != null)
                  TextButton(
                    onPressed: () => update(() {
                      selected
                        ..clear()
                        ..addAll(
                          editions
                              .where((i) => studyAuthorId(i.info) == authority)
                              .map((i) => i.info.id),
                        );
                    }),
                    child: Text('${tr('Select all by')} $author'),
                  ),
                for (final item in editions)
                  CheckboxListTile(
                    title: Text(item.info.shownTitle),
                    subtitle: Text(
                      [
                        ?item.info.author,
                        ?item.info.edition,
                        ?studyAuthorId(item.info),
                      ].join(' · '),
                    ),
                    value: selected.contains(item.info.id),
                    onChanged: (v) => update(() {
                      if (v == true) {
                        selected.add(item.info.id);
                      } else {
                        selected.remove(item.info.id);
                      }
                    }),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('Cancel')),
            ),
            FilledButton(
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.pop(context, selected.toList()),
              child: Text(tr('Open')),
            ),
          ],
        ),
      ),
    );
    if (!mounted || ids == null) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final packs = <Pack>[];
      for (final id in ids) {
        packs.add(await shelf.openTransient(id));
        if (!mounted || generation != _generation) return;
      }
      final collection = LearningCollection(packs);
      setState(() {
        _selected = null;
        _passages = null;
        _deck = collection;
        _active = null;
        _queue = [];
        _cursor = _correct = 0;
        _revealed = false;
        _answer.clear();
        _ranking = null;
      });
    } catch (e) {
      if (mounted && generation == _generation) setState(() => _error = e);
    } finally {
      if (mounted && generation == _generation)
        setState(() => _loading = false);
    }
  }

  void _clearReview() {
    _active = null;
    _queue = [];
    _cursor = _correct = 0;
    _revealed = false;
    _answer.clear();
    _ranking = null;
  }

  List<LearningWord> _visibleWords(LearningVocabulary deck, LearningProfile profile) {
    final cached = _visibleCache;
    final initialKey = widget.initialKey;
    if (cached != null &&
        identical(_visibleDeck, deck) &&
        identical(_visibleProfile, profile) &&
        _visibleSavedOnly == _savedOnly &&
        _visibleFilter == _filter &&
        identical(_visibleInitialKey, initialKey)) {
      return cached;
    }
    bool matches(LearningWord w) =>
        (!_savedOnly || profile.saved(w.key)) &&
        (_filter.isEmpty ||
            w.key.lemma.toLowerCase().contains(_filter) ||
            w.gloss.toLowerCase().contains(_filter));

    final initial = initialKey == null ? null : deck.word(initialKey.id);
    final out = <LearningWord>[];
    if (initial != null && matches(initial)) out.add(initial);
    for (final w in deck.words) {
      if (out.length == 50) break;
      if (w == initial || !matches(w)) continue;
      out.add(w);
    }
    _visibleDeck = deck;
    _visibleProfile = profile;
    _visibleSavedOnly = _savedOnly;
    _visibleFilter = _filter;
    _visibleInitialKey = initialKey;
    return _visibleCache = out;
  }

  Future<void> _learners(Shelf shelf) async {
    var name = '';
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Switch learner')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final learner in shelf.learningProfiles)
                ListTile(
                  title: Text(learner),
                  selected: learner == shelf.activeLearner,
                  onTap: () => Navigator.pop(context, learner),
                ),
              TextField(
                maxLength: 64,
                decoration: InputDecoration(labelText: tr('New learner name')),
                onChanged: (v) => name = v.trim(),
                onSubmitted: (v) => Navigator.pop(context, v.trim()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, name), child: Text(tr('Open'))),
        ],
      ),
    );
    if (!mounted || chosen == null || chosen.isEmpty || chosen == shelf.activeLearner) return;
    setState(() => _saving = true);
    try {
      await shelf.selectLearner(chosen);
      if (mounted) {
        setState(() {
          _savedOnly = false;
          _filter = '';
          _clearReview();
        });
      }
    } catch (e) {
      if (mounted) _message(explain(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sections(LearningDeck deck, LearningProfile profile) async {
    var depth = 2;
    var sections = learningSections(deck.pack, profile, passages: _passages);
    final chosen = await showDialog<LearningSection>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(tr('Compare sections')),
          content: SizedBox(
            width: 440,
            height: MediaQuery.sizeOf(context).height * 0.6,
            child: Column(
              children: [
                DropdownButton<int>(
                  isExpanded: true,
                  value: depth,
                  items: [
                    DropdownMenuItem(value: 1, child: Text(tr('Book or first level'))),
                    DropdownMenuItem(value: 2, child: Text(tr('Chapter or second level'))),
                    DropdownMenuItem(value: 3, child: Text(tr('Third level'))),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    update(() {
                      depth = v;
                      sections = learningSections(
                        deck.pack,
                        profile,
                        depth: depth,
                        passages: _passages,
                      );
                    });
                  },
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: sections.length,
                    itemBuilder: (context, i) {
                      final section = sections[i], c = section.coverage;
                      final ready = c.includingDeclared;
                      return ListTile(
                        title: Text(
                          '${section.label} · ${ready == null ? '—' : '${(ready * 100).toStringAsFixed(1)}%'}',
                        ),
                        subtitle: Text(
                          [
                            '${c.mastered}/${c.total} ${tr('mastered running tokens')}',
                            '${c.declared} ${tr('declared known')} · ${c.unanalysed} ${tr('unanalysed')}',
                            if (section.next.isNotEmpty)
                              '${tr('Study next')} · ${section.next.map((w) => '${w.key.lemma} ×${w.count}').join(', ')}',
                          ].join('\n'),
                        ),
                        onTap: () => Navigator.pop(context, section),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
        ),
      ),
    );
    if (!mounted || chosen == null || deck != _deck) return;
    _passages = chosen.passages;
    _showPack(deck.pack);
  }

  Future<void> _resume(Shelf shelf, LearningSession saved) async {
    final generation = ++_generation;
    setState(() => _loading = true);
    try {
      final packs = <Pack>[];
      for (final id in saved.editions) {
        packs.add(await shelf.openTransient(id));
        if (!mounted || generation != _generation || saved != shelf.study.pendingSession) return;
      }
      final passages = saved.passages(packs.first);
      final LearningVocabulary deck = packs.length == 1
          ? LearningDeck(packs.first, passages: passages)
          : LearningCollection(packs);
      final queue = saved.restore(deck);
      if (queue == null) throw StateError('Review evidence changed');
      setState(() {
        _clearReview();
        _error = null;
        _selected = packs.length == 1 ? packs.first.info.id : null;
        _passages = passages;
        _deck = deck;
        _savedOnly = saved.savedOnly;
        _queue = queue;
        _active = saved;
        _cursor = saved.cursor;
        _correct = saved.correct;
        _revealed = saved.revealed;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        _message(tr('Review unavailable. Check the installed editions or start a new session.'));
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _loading = false);
    }
  }

  Future<void> _reveal(Shelf shelf) async {
    final session = _active;
    if (session == null || _saving) return;
    setState(() => _saving = true);
    try {
      await shelf.study.revealSession(session);
      if (mounted && _active == session) {
        setState(() {
          _active = shelf.study.pendingSession;
          _revealed = true;
        });
      }
    } catch (e) {
      if (mounted) _message(explain(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _skillLabel(LearningSkill skill) => switch (skill) {
    LearningSkill.recognition => tr('Word → meaning'),
    LearningSkill.production => tr('Meaning → word'),
    LearningSkill.spelling => tr('Spelling from context'),
    LearningSkill.diacritics => tr('Diacritics'),
    LearningSkill.inflection => tr('Inflected forms'),
    LearningSkill.principalParts => tr('Principal parts'),
    LearningSkill.syntax => tr('Syntax'),
    LearningSkill.morphology => tr('Morphology'),
  };

  Future<void> _practice(Shelf shelf, LearningVocabulary deck, LearningProfile profile) async {
    final skill = profile.preferences.skill;
    final progress = profile.skillProgress(skill);
    final boxes = progress.boxes;
    final now = DateTime.now();
    final routes = [
      for (final route in practiceRoutes)
        deck.playableSteps(route, profile, now, savedOnly: _savedOnly),
    ];
    final choice = await showDialog<LearningSkill>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('Guided practice')),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              '${tr('All editions')} · ${_skillLabel(skill)}\n'
              '${tr('Review boxes')} · ${[for (final (i, n) in boxes.indexed) "${i + 1}: $n"].join(" · ")}',
            ),
          ),
          if (progress.delayedAttempts > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                '${tr('Unaided recall after at least 24 hours')} · '
                '${progress.delayedCorrect}/${progress.delayedAttempts}',
              ),
            ),
          for (final (i, steps) in routes.indexed) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 6),
              child: Text(
                i == 0 ? tr('Vocabulary practice') : tr('Grammar practice'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (steps.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(tr('No playable reviews due in this scope.')),
              ),
            for (final step in steps)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, step),
                child: Text(_skillLabel(step)),
              ),
          ],
          SimpleDialogOption(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
        ],
      ),
    );
    if (!mounted || choice == null || profile != shelf.learningProfile || deck != _deck) return;
    await _start(shelf, profile, selectedSkill: choice);
  }

  Future<void> _start(Shelf shelf, LearningProfile profile, {LearningSkill? selectedSkill}) async {
    final deck = _deck!;
    final now = DateTime.now();
    final preferences = profile.preferences;
    final skill = selectedSkill ?? preferences.skill;
    List<LearningExercise> queue;
    switch (skill) {
      case LearningSkill.spelling:
      case LearningSkill.diacritics:
      case LearningSkill.morphology:
      case LearningSkill.inflection:
      case LearningSkill.principalParts:
      case LearningSkill.syntax:
        queue = deck.contextualSession(
          profile,
          now,
          skill: skill,
          savedOnly: _savedOnly,
          multipleChoice: preferences.multipleChoice,
          newLimit: preferences.newLimit,
          limit: 30,
        );
      default:
        queue = deck
            .session(
              profile,
              now,
              skill: skill,
              savedOnly: _savedOnly,
              newLimit: preferences.newLimit,
              limit: 30,
            )
            .map(
              (word) => LearningExercise.vocabulary(
                deck,
                word,
                skill,
                multipleChoice: preferences.multipleChoice,
              ),
            )
            .toList();
    }
    if (queue.isEmpty) {
      _message(tr('No playable reviews due in this scope.'));
      return;
    }
    final session = LearningSession.start(
      deck,
      _passages,
      queue,
      choice: preferences.multipleChoice,
      savedOnly: _savedOnly,
    );
    setState(() => _saving = true);
    try {
      await shelf.study.startSession(profile, session);
      if (!mounted || deck != _deck) return;
      setState(() {
        _clearReview();
        _active = session;
        _queue = queue;
      });
    } catch (e) {
      if (mounted) _message(explain(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _mutate(
    Shelf shelf,
    void Function(LearningProfile) change,
  ) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await shelf.updateLearningProfile(change);
      if (mounted) setState(() => _ranking = null);
    } catch (e) {
      if (mounted) _message(explain(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _preferences(Shelf shelf, LearningPreferences preferences) async {
    await _mutate(shelf, (profile) => profile.setPreferences(preferences));
    if (mounted) {
      setState(() {
        _active = null;
        _queue = [];
        _cursor = _correct = 0;
        _revealed = false;
        _answer.clear();
      });
    }
  }

  Future<void> _grade(Shelf shelf, LearningOutcome outcome) async {
    final e = _exercise;
    final session = _active;
    if (e == null || session == null || _saving) return;
    setState(() => _saving = true);
    try {
      await shelf.study.gradeSession(session, e, outcome, DateTime.now());
      if (!mounted || _active != session) return;
      setState(() {
        _ranking = null;
        _active = shelf.study.pendingSession;
        if (outcome == LearningOutcome.correct) _correct++;
        _cursor++;
        _revealed = false;
        _answer.clear();
      });
      final due = shelf.learningProfile
          ?.review(e.key, e.skill, contextId: e.contextId)
          ?.due
          .toLocal();
      final result = outcome == LearningOutcome.correct
          ? tr('Correct')
          : '${tr('Answer')}: ${e.answer}';
      _message(
        due == null ? result : '$result · ${tr('Next review')} ${due.toString().substring(0, 16)}',
      );
    } catch (err) {
      if (mounted) _message(explain(err));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _compare(Shelf shelf, LearningProfile profile) async {
    if (_loading) return;
    final generation = ++_generation;
    setState(() => _loading = true);
    final ranking = <(PackInfo, LearningCoverage, LearningOverlap)>[];
    try {
      final deck = _deck!;
      final language = deck is LearningDeck ? deck.pack.info.language : null;
      for (final item in shelf.items.where(
        (i) => i.lemmas && (language == null || i.info.language == language) && _studyText(i.info),
      )) {
        final pack = await shelf.openTransient(item.info.id);
        if (!mounted || generation != _generation) return;
        final other = LearningDeck(pack);
        ranking.add((item.info, other.coverage(profile), deck.overlapWith(other)));
        await Future<void>.delayed(Duration.zero);
      }
      ranking.sort((a, b) => (b.$2.includingDeclaredRank).compareTo(a.$2.includingDeclaredRank));
      if (mounted && generation == _generation) setState(() => _ranking = ranking);
    } catch (e) {
      if (mounted) _message(explain(e));
    } finally {
      if (mounted && generation == _generation)
        setState(() => _loading = false);
    }
  }

  Future<void> _importProfile(Shelf shelf) async {
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          const XTypeGroup(label: 'Learning JSON', extensions: ['json']),
        ],
      );
      if (file == null || !mounted) return;
      if (await file.length() > 10 * 1024 * 1024) {
        throw const FormatException('Profile is too large');
      }
      final next = LearningProfile.fromJson(
        Map<String, Object?>.from(jsonDecode(await file.readAsString()) as Map),
      );
      if (!mounted) return;
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr('Replace local vocabulary progress?')),
          content: Text(tr('Export your current profile before replacing it.')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('Replace')),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
      await shelf.replaceLearningProfile(next);
      if (mounted) {
        setState(() {
          _active = null;
          _queue = [];
          _cursor = 0;
          _ranking = null;
        });
      }
    } catch (e) {
      if (mounted) _message(explain(e));
    }
  }

  Future<void> _importTsv(Shelf shelf, LearningVocabulary deck) async {
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          const XTypeGroup(label: 'TSV', extensions: ['tsv', 'txt']),
        ],
      );
      if (file == null || !mounted) return;
      if (await file.length() > 5 * 1024 * 1024) {
        throw const FormatException('Vocabulary list is too large');
      }
      final input = await file.readAsString();
      if (!mounted) return;
      await _mutate(shelf, (p) {
        final result = enrollLearningTsv(deck, p, input, DateTime.now());
        if (mounted) {
          _message(
            '${result.enrolled} ${tr('enrolled')}; ${result.unmatched} ${tr('unmatched')}; ${result.ambiguous} ${tr('ambiguous')}',
          );
        }
      });
    } catch (e) {
      if (mounted) _message(explain(e));
    }
  }

  Future<void> _editMnemonic(Shelf shelf, LearningWord word) async {
    var field = shelf.learningProfile?.mnemonic(word.key) ?? '';
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Personal memory aid')),
        content: TextFormField(initialValue: field, onChanged: (v) => field = v, maxLines: 3),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, field), child: Text(tr('Save'))),
        ],
      ),
    );
    if (mounted && value != null) await _mutate(shelf, (p) => p.setMnemonic(word.key, value));
  }

  Future<void> _save(String name, String contents) async {
    try {
      await saveFile(name, utf8.encode(contents));
    } catch (e) {
      if (mounted) _message(explain(e));
    }
  }

  Future<void> _pronounce(LearningWord word) async {
    final language = word.key.language;
    final owner = ShelfScope.of(context).activeLearner;
    final voices = await localLearningVoices(language);
    if (!mounted) return;
    if (owner != ShelfScope.of(context).activeLearner) return;
    if (voices.isEmpty) {
      _message(tr('No matching offline device voice is available.'));
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Device pronunciation')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr(
                  'Device voices use modern pronunciation. They are not verified historical reconstructions.',
                ),
              ),
              for (final (id, label) in voices)
                ListTile(
                  title: Text(label),
                  leading: const Icon(Icons.volume_up),
                  subtitle: Text(tr('Synthetic device speech')),
                  onTap: () async {
                    Navigator.pop(context);
                    if (!mounted ||
                        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
                      return;
                    }
                    final played = await speakLearningWord(language, id, word.key.lemma);
                    if (!played && mounted) {
                      _message(
                        tr('No matching offline device voice is available.'),
                      );
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _coverage(LearningVocabulary deck, LearningProfile profile) {
    final stats = _deckStats(deck, profile);
    final c = stats.coverage;
    final pct = c.fraction == null ? '—' : '${(100 * c.fraction!).toStringAsFixed(1)}%';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${tr('Measured vocabulary coverage')} · $pct',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (c.fraction != null) LinearProgressIndicator(value: c.fraction),
            const SizedBox(height: 8),
            Text('${c.mastered}/${c.total} ${tr('mastered running tokens')}'),
            Text(
              '${c.declared} ${tr('declared known')} · ${c.learning} ${tr('learning')} · '
              '${c.unanalysed} ${tr('unanalysed')} · ${c.unknownTypes} ${tr('unknown lemmas')}',
            ),
            if (c.unknownTypes > 0)
              Text(
                '${tr('Study next')} · '
                '${stats.priorities.map((w) => '${w.key.lemma} ×${w.count}').join(', ')}',
              ),
            Text(tr('Vocabulary coverage is not a comprehension score.')),
          ],
        ),
      ),
    );
  }

  Future<void> _openExample(
    Shelf shelf,
    LearningVocabulary deck,
    LearningKey key,
    LearningExample example,
  ) async {
    try {
      final installed = await shelf.open(example.edition);
      if (!mounted || _deck != deck) return;
      final anchor = example.anchor(deck, key, installed);
      if (anchor == null) {
        _message(tr('Reference not present in the installed edition'));
        return;
      }
      await openReader(context, example.edition, ref: example.ref, word: anchor);
    } catch (error) {
      if (mounted) _message(explain(error));
    }
  }

  Widget _quiz(Shelf shelf, LearningVocabulary deck) {
    final e = _exercise;
    if (e == null) {
      return _queue.isEmpty
          ? const SizedBox.shrink()
          : Card(
              child: ListTile(
                title: Text(tr('Session complete')),
                subtitle: Text(
                  '$_correct/${_queue.length} ${tr('correct unaided')}',
                ),
              ),
            );
    }
    final word = deck.word(e.key.id);
    final fam = word != null && _revealed ? deck.family(word) : const <LearningWord>[];
    final title = deck.sourcePack(e.edition)?.info.shownTitle ?? e.edition;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${_cursor + 1}/${_queue.length} · $title · ${e.ref}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            if (e.skill == LearningSkill.recognition || e.skill == LearningSkill.production)
              Text(tr('Edition gloss'), style: Theme.of(context).textTheme.labelMedium),
            Semantics(
              liveRegion: true,
              header: true,
              key: ValueKey((_cursor, e.key.id, e.contextId)),
              label:
                  '${_skillLabel(e.skill)} · ${_cursor + 1}/${_queue.length} · $title · ${e.ref}',
              child: Text(e.prompt, style: readingStyle(context, e.key.language, 27)),
            ),
            if (e.skill == LearningSkill.spelling)
              Text(
                tr('Restore the exact source form, including its diacritics.'),
              ),
            if (e.skill == LearningSkill.morphology)
              Text(tr('Give the edition’s POS and morphology tags.')),
            if (e.skill == LearningSkill.syntax)
              Text(
                e.askSubject
                    ? tr('Which word is the subject of the marked form?')
                    : tr('Give the dependency label for the marked word and its head.'),
              ),
            if (e.skill == LearningSkill.inflection || e.skill == LearningSkill.principalParts)
              Text(tr('Give the attested form for this slot.')),
            if (e.skill == LearningSkill.diacritics)
              Text(tr('Restore the exact form in this edition.')),
            const SizedBox(height: 12),
            if (_revealed) ...[
              Semantics(
                liveRegion: true,
                label: tr('Answer'),
                child: SelectableText(e.answer, style: Theme.of(context).textTheme.titleLarge),
              ),
              if (e.source case final source?)
                TextButton.icon(
                  onPressed: () => unawaited(_openExample(shelf, deck, e.key, source)),
                  icon: const Icon(Icons.menu_book),
                  label: Text(tr('Open source occurrence')),
                ),
              FilledButton(
                onPressed: _saving
                    ? null
                    : () => _grade(shelf, LearningOutcome.assisted),
                child: Text(tr('Continue (assisted)')),
              ),
            ] else if (e.options.isNotEmpty) ...[
              for (final option in e.options)
                OutlinedButton(
                  onPressed: _saving
                      ? null
                      : () => _grade(
                          shelf,
                          e.accepts(option)
                              ? LearningOutcome.correct
                              : LearningOutcome.incorrect,
                        ),
                  child: Text(option),
                ),
            ] else ...[
              TextField(
                key: const ValueKey('learning-answer'),
                controller: _answer,
                decoration: InputDecoration(labelText: tr('Your answer')),
                onSubmitted: (_) {
                  if (!_saving && _answer.text.trim().isNotEmpty) {
                    unawaited(
                      _grade(
                        shelf,
                        e.accepts(_answer.text)
                            ? LearningOutcome.correct
                            : LearningOutcome.incorrect,
                      ),
                    );
                  }
                },
              ),
              FilledButton(
                onPressed: _saving
                    ? null
                    : () {
                        if (_answer.text.trim().isEmpty) return;
                        unawaited(
                          _grade(
                            shelf,
                            e.accepts(_answer.text)
                                ? LearningOutcome.correct
                                : LearningOutcome.incorrect,
                          ),
                        );
                      },
                child: Text(tr('Check')),
              ),
            ],
            if (!_revealed)
              TextButton(
                onPressed: _saving ? null : () => _reveal(shelf),
                child: Text(tr('Show answer')),
              ),
            if (word != null && _revealed) ...[
              if (shelf.learningProfile?.mnemonic(word.key) case final aid?)
                Text(aid),
              Text('${word.key.lemma} · ${word.count} ${tr('occurrences')}'),
              if (fam.isNotEmpty)
                Text(
                  '${tr('Attested root family')}: '
                  '${fam.map((w) => w.key.lemma).take(12).join(', ')}',
                ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final profile = shelf.learningProfile;
    final deck = _deck;
    final editions = shelf.items.where((i) => _studyText(i.info)).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Learn')),
        actions: [
          if (profile != null)
            IconButton(
              tooltip: tr('Switch learner'),
              icon: const Icon(Icons.person_outline),
              onPressed: _loading || _saving ? null : () => _learners(shelf),
            ),
          if (profile != null)
            PopupMenuButton<String>(
              key: const ValueKey('learning-menu'),
              enabled: !_saving && !_loading,
              onSelected: (action) {
                switch (action) {
                  case 'practice':
                    if (deck != null) unawaited(_practice(shelf, deck, profile));
                  case 'profile':
                    unawaited(
                      _save(
                        'crispfolio-learning.json',
                        jsonEncode(profile.toJson()),
                      ),
                    );
                  case 'import':
                    unawaited(_importProfile(shelf));
                  case 'summary':
                    if (deck != null) {
                      final c = _deckStats(deck, profile).coverage;
                      unawaited(
                        Clipboard.setData(
                          ClipboardData(
                            text:
                                '${deck.title} — ${c.mastered}/${c.total} ${tr('mastered running tokens')}; '
                                '${c.declared} ${tr('declared known')}; ${c.unanalysed} ${tr('unanalysed')}',
                          ),
                        ),
                      );
                    }
                  case 'import-tsv':
                    if (deck != null) unawaited(_importTsv(shelf, deck));
                  case 'anki':
                    if (deck != null) {
                      unawaited(
                        _save(
                          'crispfolio-vocabulary.tsv',
                          learningDeckTsv(deck),
                        ),
                      );
                    }
                  case 'anki-stable':
                    if (deck != null) {
                      unawaited(
                        _save(
                          'crispfolio-vocabulary-ids.tsv',
                          learningDeckTsv(deck, stableIdentity: true),
                        ),
                      );
                    }
                }
              },
              itemBuilder: (_) => [
                if (deck != null && deck.analysed > 0)
                  PopupMenuItem(value: 'practice', child: Text(tr('Guided practice'))),
                PopupMenuItem(value: 'profile', child: Text(tr('Export private learning profile'))),
                PopupMenuItem(value: 'import', child: Text(tr('Import learning profile'))),
                if (deck != null) ...[
                  PopupMenuItem(
                    value: 'anki',
                    child: Text(tr('Export vocabulary TSV (Anki)')),
                  ),
                  PopupMenuItem(
                    value: 'anki-stable',
                    child: Text(tr('Export Anki TSV with stable identity and rights')),
                  ),
                  PopupMenuItem(
                    value: 'import-tsv',
                    child: Text(tr('Enroll matching TSV vocabulary')),
                  ),
                  PopupMenuItem(
                    value: 'summary',
                    child: Text(tr('Copy progress summary')),
                  ),
                ],
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_error != null) Text(explain(_error!)),
          if (profile != null && shelf.learningProfiles.length > 1)
            Text('${tr('Learner')} · ${shelf.activeLearner}'),
          if (profile == null && _error == null) const LinearProgressIndicator(),
          if (shelf.study.pendingSession case final pending?)
            if (_active == null && !_saving) ...[
              FilledButton.icon(
                onPressed: _loading ? null : () => _resume(shelf, pending),
                icon: const Icon(Icons.play_arrow),
                label: Text('${tr('Resume review')} · ${pending.cursor + 1}/${pending.total}'),
              ),
              TextButton(
                onPressed: _loading
                    ? null
                    : () async {
                        try {
                          await shelf.study.discardSession(pending);
                        } catch (e) {
                          if (mounted) _message(explain(e));
                        }
                      },
                child: Text(tr('Discard review')),
              ),
            ],
          if (editions.isEmpty) Text(tr('Install or import a text to start learning.')),
          if (editions.isNotEmpty)
            DropdownButton<String>(
              isExpanded: true,
              value: editions.any((i) => i.info.id == _selected)
                  ? _selected
                  : null,
              hint: Text(tr('Choose an installed text')),
              items: [
                for (final item in editions)
                  DropdownMenuItem(
                    value: item.info.id,
                    child: Text(item.info.shownTitle, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _loading || _saving
                  ? null
                  : (id) {
                      if (id != null) unawaited(_select(shelf, id));
                    },
            ),
          if (editions.any((item) => item.lemmas))
            OutlinedButton(
              onPressed: _loading || _saving
                  ? null
                  : () => unawaited(_selectCollection(shelf)),
              child: Text(tr('Study a collection')),
            ),
          if (_loading) const LinearProgressIndicator(),
          if (deck != null && profile != null) ...[
            if (deck is LearningCollection) Text('${deck.editions.length} · ${deck.title}'),
            if (deck is LearningDeck && _passages != null)
              TextButton(
                onPressed: _saving
                    ? null
                    : () {
                        _passages = null;
                        _showPack(deck.pack);
                      },
                child: Text(tr('Study the whole edition')),
              ),
            if (deck is LearningDeck && deck.pack.passageCount > 0)
              OutlinedButton(
                onPressed: _saving
                    ? null
                    : () async {
                        var field = '';
                        final ref = await showDialog<String>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text(tr('Study a passage')),
                            content: TextFormField(
                              onChanged: (v) => field = v,
                              maxLines: 3,
                              decoration: InputDecoration(
                                labelText: tr('References or ranges'),
                                helperText: tr('Separate selections with a semicolon.'),
                                helperMaxLines: 2,
                                hintText: '1.1; 2.1-2.4',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, field),
                                child: Text(tr('Open')),
                              ),
                            ],
                          ),
                        );
                        if (!mounted || ref == null) return;
                        try {
                          _passages = learningPassages(deck.pack, ref);
                        } on FormatException {
                          _message(tr('Check the references. Selection unchanged.'));
                          return;
                        }
                        _showPack(deck.pack);
                      },
                child: Text(tr('Study a passage')),
              ),
            if (deck is LearningDeck && deck.analysed > 0) ...[
              if (_passages case final chosen?)
                Text(
                  '${chosen.length} ${tr('selected passages')} · ${deck.pack.refs[chosen.first]}'
                  '${chosen.length > 1 ? ' … ${deck.pack.refs[chosen.last]}' : ''}',
                ),
              OutlinedButton(
                onPressed: _loading || _saving ? null : () => _sections(deck, profile),
                child: Text(tr('Compare sections')),
              ),
            ],
            _coverage(deck, profile),
            if (deck.analysed == 0)
              Text(tr('No supplied lemma layer in this text. Analyse it before vocabulary study.')),
            if (deck.analysed > 0 && !_deckStats(deck, profile).hasGloss)
              Text(
                tr(
                  'No gloss layer. Use the existing word meanings tools before translation drills.',
                ),
              ),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: DropdownButton<LearningSkill>(
                    isExpanded: true,
                    value: profile.preferences.skill,
                    onChanged: _saving
                        ? null
                        : (s) {
                            if (s != null) {
                              unawaited(
                                _preferences(shelf, profile.preferences.copyWith(skill: s)),
                              );
                            }
                          },
                    items: [
                      for (final step in practiceRoutes.expand((route) => route))
                        DropdownMenuItem(
                          value: step,
                          child: Text(_skillLabel(step), overflow: TextOverflow.ellipsis),
                        ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: profile.preferences.newLimit,
                    onChanged: _saving
                        ? null
                        : (n) {
                            if (n != null) {
                              unawaited(
                                _preferences(shelf, profile.preferences.copyWith(newLimit: n)),
                              );
                            }
                          },
                    items: [
                      for (final n in LearningPreferences.supportedNewLimits)
                        DropdownMenuItem(
                          value: n,
                          child: Text(
                            n == 0 ? tr('Due reviews only') : '$n ${tr('new words')}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            SwitchListTile(
              title: Text(tr('Saved words only')),
              value: _savedOnly,
              onChanged: _saving
                  ? null
                  : (v) => setState(() {
                      _savedOnly = v;
                      _clearReview();
                    }),
            ),
            if (profile.preferences.skill == LearningSkill.recognition ||
                profile.preferences.skill == LearningSkill.inflection ||
                profile.preferences.skill == LearningSkill.principalParts ||
                profile.preferences.skill == LearningSkill.production)
              SwitchListTile(
                title: Text(tr('Multiple choice')),
                value: profile.preferences.multipleChoice,
                onChanged: _saving
                    ? null
                    : (v) => unawaited(
                        _preferences(shelf, profile.preferences.copyWith(multipleChoice: v)),
                      ),
              ),
            FilledButton(
              onPressed: _saving || deck.analysed == 0 ? null : () => _start(shelf, profile),
              child: Text(tr('Start review session')),
            ),
            _quiz(shelf, deck),
            OutlinedButton(
              onPressed: _loading
                  ? null
                  : () => unawaited(_compare(shelf, profile)),
              child: Text(tr('Compare reading readiness')),
            ),
            if (_ranking case final ranking?)
              for (final (info, c, overlap) in ranking)
                ListTile(
                  title: Text(info.title),
                  subtitle: Text(
                    '${c.mastered}/${c.total} ${tr('mastered running tokens')} · '
                    '${c.declared} ${tr('declared known')}\n'
                    '${overlap.types} ${tr('shared lemmas')} · ${overlap.rightTokens}/${c.total} ${tr('tokens')}',
                  ),
                  trailing: Text(
                    c.includingDeclared == null
                        ? '—'
                        : '${(100 * c.includingDeclared!).toStringAsFixed(1)}%',
                  ),
                  onTap: _loading
                      ? null
                      : () => unawaited(_select(shelf, info.id)),
                ),
            Text(
              tr('Vocabulary · most frequent first'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            TextFormField(
              initialValue: _filter,
              key: ValueKey(shelf.activeLearner),
              decoration: InputDecoration(labelText: tr('Filter by lemma or meaning')),
              onChanged: (v) => setState(() => _filter = v.trim().toLowerCase()),
            ),
            for (final w in _visibleWords(deck, profile))
              ListTile(
                title: Text(
                  '${w.key.lemma} · ${w.gloss}',
                  style: readingStyle(context, w.key.language, 18),
                ),
                subtitle: Text(
                  '${w.count} · ${learningStatusLabel(profile.status(w.key))} · ${w.attestations.firstOrNull?.ref ?? ''}',
                ),
                trailing: PopupMenuButton<String>(
                  enabled: !_saving,
                  icon: Icon(profile.saved(w.key) ? Icons.bookmark : Icons.more_vert),
                  onSelected: (action) {
                    setState(_clearReview);
                    unawaited(
                      _mutate(shelf, (p) {
                        if (action == 'save') p.saveWord(w.key, !p.saved(w.key));
                        if (action == 'review') {
                          p.declare(w.key, false);
                          p.enroll(w.key, DateTime.now());
                        }
                        if (action == 'known') p.declare(w.key, true);
                        if (action == 'unknown') p.declare(w.key, false);
                      }),
                    );
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'save',
                      child: Text(
                        profile.saved(w.key) ? tr('Remove from saved words') : tr('Save word'),
                      ),
                    ),
                    PopupMenuItem(value: 'review', child: Text(tr('Add to review'))),
                    PopupMenuItem(value: 'known', child: Text(tr('Declare known'))),
                    PopupMenuItem(value: 'unknown', child: Text(tr('Remove known declaration'))),
                  ],
                ),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) {
                    final fam = deck.family(w);
                    return AlertDialog(
                      title: Text(w.key.lemma),
                      content: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(w.gloss),
                            if (profile.mnemonic(w.key) case final aid?) Text(aid),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                                unawaited(_editMnemonic(shelf, w));
                              },
                              child: Text(tr('Personal memory aid')),
                            ),
                            TextButton.icon(
                              icon: const Icon(Icons.volume_up),
                              label: Text(tr('Device pronunciation')),
                              onPressed: () {
                                Navigator.pop(context);
                                unawaited(_pronounce(w));
                              },
                            ),
                            Text(w.forms.keys.join(', ')),
                            if (w.inflections.isNotEmpty)
                              ExpansionTile(
                                title: Text(
                                  '${tr('Attested inflections')} (${w.inflections.length})',
                                ),
                                children: [
                                  for (final f in w.inflections.take(20))
                                    ListTile(
                                      title: Text(f.form),
                                      subtitle: Text(
                                        [
                                          f.pos,
                                          f.morph,
                                          '${f.source.edition} ${f.source.ref}',
                                        ].where((part) => part.isNotEmpty).join(' · '),
                                      ),
                                      trailing: Text('${f.count}'),
                                      onTap: () {
                                        Navigator.pop(context);
                                        unawaited(_openExample(shelf, deck, w.key, f.source));
                                      },
                                    ),
                                  if (w.inflections.length > 20)
                                    Text(tr('First 20 forms shown; all are available in the CLI.')),
                                ],
                              ),
                            for (final link in w.key.lexicalLinks)
                              ListTile(
                                title: Text(
                                  '${link.lemma} → ${link.related} (${link.relatedLanguage})',
                                ),
                                subtitle: Text(
                                  '${switch (link.relation) {
                                    LexicalRelation.derivative => tr('Derived from'),
                                    LexicalRelation.compound => tr('Compound element'),
                                    LexicalRelation.cognate => tr('Cognate'),
                                  }} · ${Uri.parse(link.source).host}',
                                ),
                                trailing: const Icon(Icons.open_in_new),
                                onTap: () async {
                                  if (!await launchUrl(Uri.parse(link.source))
                                          .catchError((_) => false) &&
                                      mounted) {
                                    _message(link.source);
                                  }
                                },
                              ),
                            if (w.roots.isNotEmpty)
                              Text('${tr('Attested roots')}: ${w.roots.join(', ')}'),
                            if (fam.isNotEmpty) Text(fam.map((a) => a.key.lemma).join(', ')),
                            for (final e in w.attestations)
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                  unawaited(_openExample(shelf, deck, w.key, e));
                                },
                                icon: const Icon(Icons.menu_book),
                                label: Text(
                                  [
                                    deck.sourcePack(e.edition)?.info.shownTitle ?? e.edition,
                                    e.ref,
                                    e.form,
                                    if (e.gloss.isNotEmpty) e.gloss,
                                  ].join(' · '),
                                ),
                              ),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(tr('Close')),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    _generation++;
    _answer.dispose();
    super.dispose();
  }
}

extension on LearningCoverage {
  double get includingDeclaredRank => includingDeclared ?? -1;
}

/// Localised display label for a [LearningStatus] value.
String learningStatusLabel(LearningStatus status) => switch (status) {
  LearningStatus.mastered => tr('mastered'),
  LearningStatus.declared => tr('declared'),
  LearningStatus.learning => tr('learning'),
  LearningStatus.unknown => tr('unknown'),
  LearningStatus.unanalysed => tr('unanalysed'),
};
