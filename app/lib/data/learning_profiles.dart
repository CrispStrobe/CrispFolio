import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'learning_session.dart';
import 'storage.dart';

/// Shared by the native folder and IndexedDB implementations of the shelf.
/// All changes commit to storage before notifying the view.
class LearningProfiles {
  LearningProfiles(this._storage, this._changed);

  final Storage _storage;
  final void Function() _changed;

  Future<Map<String, Object?>?> _json(String name) async {
    final bytes = await _storage.read(name);
    if (bytes == null) return null;
    final value = jsonDecode(utf8.decode(bytes));
    if (value is! Map<String, Object?>) throw const FormatException('Invalid learner file');
    return value;
  }

  Future<void> _save(String name, Map<String, Object?> value) =>
      _storage.write(name, utf8.encode(jsonEncode(value)));

  Future<void> restoreOverlay() async {
    await _openProfiles();
    if (_overlays.contains(_learner)) await openLearningProfile();
  }

  LearningSession? _session;
  LearningSession? get pendingSession => _session;
  int _generation = 0;
  LearningProfile? _learningProfile;
  LearningProfile? get learningProfile => _learningProfile;
  Future<LearningProfile>? _learningLoad;
  Future<void> _learningWrites = Future<void>.value();
  static const _learningIndex = 'learning-profiles.json';
  List<String> _learners = ['Default'];
  int _learner = 0;
  Set<int> _overlays = {};
  Future<void>? _profilesLoad;
  List<String> get learningProfiles => List.unmodifiable(_learners);
  String get activeLearner => _learners[_learner];
  bool get learningOverlay => _overlays.contains(_learner) && _learningProfile != null;

  // Preserve the original v1 file at slot 0. Only integer slots enter paths.
  String _profilePath(int slot) =>
      slot == 0 ? 'learning-profile.json' : 'learning-profile-$slot.json';

  Future<void> _openProfiles() => _profilesLoad ??= () async {
    final data = await _json(_learningIndex);
    if (data == null) return;
    final names = (data['names'] as List).cast<String>();
    final active = data['active'] as int;
    final overlays = (data['overlays'] as List).cast<int>().toSet();
    bool invalid(int n) => n < 0 || n >= names.length;
    if (data['version'] != 1 ||
        invalid(active) ||
        overlays.any(invalid) ||
        names.first != 'Default' ||
        names.toSet().length != names.length ||
        names.any((s) => s.trim().isEmpty || s.length > 64)) {
      throw const FormatException('Invalid learner index');
    }
    _learners = names.toList();
    _learner = active;
    _overlays = overlays;
  }();

  Future<void> _saveProfiles(List<String> names, int active, Set<int> overlays) => _save(
    _learningIndex,
    {'version': 1, 'names': names, 'active': active, 'overlays': overlays.toList()..sort()},
  );

  Future<(LearningProfile, LearningSession?)> _readLearner(int slot) async {
    final stored = await _json(_profilePath(slot));
    return (
      stored == null ? LearningProfile() : LearningProfile.fromJson(stored),
      LearningSession.read(stored?['session']),
    );
  }

  Future<LearningProfile> openLearningProfile() => _learningLoad ??= () async {
    await _openProfiles();
    final generation = _generation;
    try {
      final (profile, session) = await _readLearner(_learner);
      if (generation != _generation) return _learningProfile!;
      _session = session;
      return _learningProfile = profile;
    } catch (_) {
      if (generation != _generation) return _learningProfile!;
      _learningLoad = null;
      rethrow;
    }
  }();

  Future<void> _serialLearning(Future<void> Function() edit) {
    final write = _learningWrites.then((_) => edit());
    _learningWrites = write.then((_) {}, onError: (_) {});
    return write;
  }

  void _showLearner(LearningProfile next) {
    _learningProfile = next;
    _learningLoad = Future<LearningProfile>.value(next);
    _changed();
  }

  Future<void> selectLearner(String name) => _serialLearning(() async {
    await _openProfiles();
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 64) throw ArgumentError('Invalid learner name');
    final names = [..._learners];
    if (!names.contains(trimmed)) names.add(trimmed);
    final slot = names.indexOf(trimmed);
    if (slot == _learner) return;
    final (next, session) = await _readLearner(slot);
    await _saveProfiles(names, slot, _overlays);
    _learners = names;
    _learner = slot;
    _generation++;
    _session = session;
    _showLearner(next);
  });

  Future<void> _writeLearning(
    LearningProfile Function(LearningProfile) edit, {
    LearningSession? Function()? checkpoint,
  }) => _serialLearning(() async {
    final current = await openLearningProfile();
    final next = edit(current);
    final session = checkpoint == null ? _session : checkpoint();
    await _save(_profilePath(_learner), {...next.toJson(), 'session': ?session?.toJson()});
    _session = session;
    _showLearner(next);
  });

  Future<void> updateLearningProfile(void Function(LearningProfile) edit) =>
      _writeLearning((current) {
        final next = current.clone();
        edit(next);
        return next;
      });

  Future<void> replaceLearningProfile(LearningProfile profile) =>
      _writeLearning((_) => profile.clone(), checkpoint: () => null);

  Future<void> _checkpoint(LearningSession? next, bool Function() valid) =>
      _serialLearning(() async {
        final owner = await openLearningProfile();
        if (!valid()) throw StateError('Review session changed');
        await _save(_profilePath(_learner), {...owner.toJson(), 'session': ?next?.toJson()});
        _session = next;
        _changed();
      });

  Future<void> startSession(LearningProfile owner, LearningSession session) =>
      _checkpoint(session, () => identical(owner, _learningProfile));

  Future<void> revealSession(LearningSession expected) =>
      _checkpoint(expected.reveal(), () => identical(expected, _session));

  Future<void> discardSession(LearningSession expected) =>
      _checkpoint(null, () => identical(expected, _session));

  Future<void> gradeSession(
    LearningSession expected,
    LearningExercise card,
    LearningOutcome outcome,
    DateTime now,
  ) => _writeLearning((current) {
    if (!identical(expected, _session)) throw StateError('Review session changed');
    final next = current.clone();
    next.answer(card, outcome, now);
    return next;
  }, checkpoint: () => expected.advance(card, outcome));

  Future<void> toggleLearningOverlay() => _serialLearning(() async {
    await openLearningProfile();
    final next = {..._overlays};
    if (!next.remove(_learner)) next.add(_learner);
    await _saveProfiles(_learners, _learner, next);
    _overlays = next;
    _changed();
  });
}
