import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry;
import 'package:folio_tools/folio_tools.dart' show CancellationToken, CancelledException;

import 'catalogue_cache.dart';
import 'reading_view.dart';

/// Lifecycle state of an entry in the managed download queue.
enum DownloadStatus { queued, downloading, paused, completed, failed }

/// One item in the persistent download queue.
class DownloadTask {
  const DownloadTask({
    required this.id,
    required this.title,
    this.megabytes = 0,
    this.status = DownloadStatus.queued,
    this.bytesReceived = 0,
    this.error,
    required this.addedAt,
    this.sessionId,
  });

  factory DownloadTask.fromJson(Map<String, Object?> json) {
    final rawStatus = json['status'] as String?;
    var status = DownloadStatus.values.asNameMap()[rawStatus] ?? DownloadStatus.paused;
    // Any download that was in flight when the app closed restores as paused
    // so the user can inspect and restart it cleanly.
    if (status == DownloadStatus.downloading) status = DownloadStatus.paused;
    return DownloadTask(
      id: json['id']! as String,
      title: (json['title'] as String?) ?? (json['id']! as String),
      megabytes: (json['megabytes'] as num?)?.toDouble() ?? 0,
      status: status,
      bytesReceived: (json['bytesReceived'] as num?)?.toInt() ?? 0,
      error: json['error'] as String?,
      addedAt:
          DateTime.tryParse(json['addedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      sessionId: json['sessionId'] as String?,
    );
  }

  final String id;
  final String title;
  final double megabytes;
  final DownloadStatus status;
  final int bytesReceived;
  final String? error;
  final DateTime addedAt;
  final String? sessionId;

  /// Approximate completion fraction in `[0, 1]`, or null while indeterminate.
  double? get progress {
    if (status == DownloadStatus.completed) return 1.0;
    if (megabytes <= 0 || bytesReceived <= 0) return null;
    final share = bytesReceived / 1e6 / megabytes;
    return share < 0.98 ? share : null;
  }

  DownloadTask copyWith({
    String? title,
    double? megabytes,
    DownloadStatus? status,
    int? bytesReceived,
    Object? error = _keep,
    Object? sessionId = _keep,
  }) => DownloadTask(
    id: id,
    title: title ?? this.title,
    megabytes: megabytes ?? this.megabytes,
    status: status ?? this.status,
    bytesReceived: bytesReceived ?? this.bytesReceived,
    error: identical(error, _keep) ? this.error : error as String?,
    addedAt: addedAt,
    sessionId: identical(sessionId, _keep) ? this.sessionId : sessionId as String?,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    if (megabytes > 0) 'megabytes': megabytes,
    'status': status.name,
    if (bytesReceived > 0) 'bytesReceived': bytesReceived,
    if (error != null) 'error': error,
    'addedAt': addedAt.toUtc().toIso8601String(),
    if (sessionId != null) 'sessionId': sessionId,
  };
}

const _keep = Object();

/// A saved reading/study session that names a primary text, optional parallel
/// editions, extra study assets (commentaries, lexicons, etc.), reading place,
/// and reading view. Works identically across Web, Desktop, and Mobile targets.
class StudySession {
  const StudySession({
    required this.id,
    required this.name,
    required this.primaryId,
    this.comparedIds = const [],
    this.extraAssetIds = const [],
    this.ref,
    this.endRef,
    this.paneRefs = const {},
    this.view,
    this.favorite = false,
    required this.updatedAt,
  });

  factory StudySession.fromJson(Map<String, Object?> json) {
    final byView = ReadingView.values.asNameMap();
    final primary = json['primaryId']! as String;
    final seen = <String>{primary};
    final compared = <String>[
      for (final item in (json['comparedIds'] as List? ?? const []).whereType<String>())
        if (item.isNotEmpty && seen.add(item)) item,
    ];
    final extra = <String>[
      for (final item in (json['extraAssetIds'] as List? ?? const []).whereType<String>())
        if (item.isNotEmpty && seen.add(item)) item,
    ];
    final rawPaneRefs = json['paneRefs'];
    final paneRefs = <String, String>{};
    if (rawPaneRefs is Map) {
      for (final entry in rawPaneRefs.entries) {
        final k = entry.key;
        final v = entry.value;
        if (k is String && k.isNotEmpty && v is String && v.isNotEmpty) {
          paneRefs[k] = v;
        }
      }
    }
    return StudySession(
      id: json['id']! as String,
      name: (json['name'] as String?) ?? primary,
      primaryId: primary,
      comparedIds: List.unmodifiable(compared),
      extraAssetIds: List.unmodifiable(extra),
      ref: json['ref'] as String?,
      endRef: json['endRef'] as String?,
      paneRefs: Map<String, String>.unmodifiable(paneRefs),
      view: byView[json['view'] as String?],
      favorite: json['favorite'] == true,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  /// Ready-to-open named workspace pilot for an Arabic philosophical work with
  /// Hebrew, Latin, and modern translations carrying independent scroll/passage
  /// positions across unequal chapter divisions (`PAR-01`).
  static StudySession multilingualPhilosophyPilot({
    String id = 'pilot-guide-multilingual',
    String name = 'Guide for the Perplexed (Arabic · Hebrew · Latin · English)',
    String primaryId = 'guide-jrb',
    List<String> comparedIds = const ['guide-he', 'guide-la', 'guide-en'],
    Map<String, String> paneRefs = const {
      'guide-jrb': '1.68',
      'guide-he': '1.68',
      'guide-la': '1.67',
      'guide-en': '1.68',
    },
    DateTime? updatedAt,
  }) => StudySession(
    id: id,
    name: name,
    primaryId: primaryId,
    comparedIds: List.unmodifiable(comparedIds),
    ref: paneRefs[primaryId],
    paneRefs: Map<String, String>.unmodifiable(paneRefs),
    view: ReadingView.columns,
    updatedAt: updatedAt ?? DateTime.utc(2026, 12, 29),
  );

  final String id;
  final String name;
  final String primaryId;

  /// Parallel texts or commentaries opened alongside [primaryId].
  final List<String> comparedIds;

  /// Additional reference assets (lexicons, cross-references, secondary texts)
  /// belonging to this study session.
  final List<String> extraAssetIds;

  final String? ref;
  final String? endRef;

  /// Independent per-edition passage/scroll positions for unequal parallel
  /// editions in the same named workspace (`PAR-01`).
  final Map<String, String> paneRefs;

  final ReadingView? view;
  final bool favorite;
  final DateTime updatedAt;

  /// Returns the independent saved ref for [editionId], falling back to [ref]
  /// when [editionId] is [primaryId].
  String? refFor(String editionId) => paneRefs[editionId] ?? (editionId == primaryId ? ref : null);

  /// An independent pair, distinct from a single reference in shared columns.
  String? get parallelRef => comparedIds.length == 1 && endRef == null && refFor(primaryId) != null
      ? paneRefs[comparedIds.single]
      : null;

  /// Returns a copy updating the independent reading position for [editionId]
  /// without disturbing the positions of other panes (`PAR-01`).
  StudySession withPaneRef(String editionId, String? newRef, {DateTime? now}) {
    final next = Map<String, String>.of(paneRefs);
    if (newRef == null || newRef.trim().isEmpty) {
      next.remove(editionId);
    } else {
      next[editionId] = newRef.trim();
    }
    return copyWith(
      ref: editionId == primaryId
          ? (newRef?.trim().isEmpty ?? true ? null : newRef!.trim())
          : _keep,
      paneRefs: Map<String, String>.unmodifiable(next),
      updatedAt: now ?? updatedAt,
    );
  }

  /// All distinct asset IDs required by this session, in order.
  List<String> get assetIds {
    final seen = <String>{};
    return [
      for (final id in [primaryId, ...comparedIds, ...extraAssetIds])
        if (id.isNotEmpty && seen.add(id)) id,
    ];
  }

  StudySession copyWith({
    String? name,
    String? primaryId,
    List<String>? comparedIds,
    List<String>? extraAssetIds,
    Object? ref = _keep,
    Object? endRef = _keep,
    Map<String, String>? paneRefs,
    Object? view = _keep,
    bool? favorite,
    DateTime? updatedAt,
  }) => StudySession(
    id: id,
    name: name ?? this.name,
    primaryId: primaryId ?? this.primaryId,
    comparedIds: comparedIds ?? this.comparedIds,
    extraAssetIds: extraAssetIds ?? this.extraAssetIds,
    ref: identical(ref, _keep) ? this.ref : ref as String?,
    endRef: identical(endRef, _keep) ? this.endRef : endRef as String?,
    paneRefs: paneRefs ?? this.paneRefs,
    view: identical(view, _keep) ? this.view : view as ReadingView?,
    favorite: favorite ?? this.favorite,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'primaryId': primaryId,
    if (comparedIds.isNotEmpty) 'comparedIds': comparedIds,
    if (extraAssetIds.isNotEmpty) 'extraAssetIds': extraAssetIds,
    if (ref != null && ref!.isNotEmpty) 'ref': ref,
    if (endRef != null && endRef!.isNotEmpty) 'endRef': endRef,
    if (paneRefs.isNotEmpty) 'paneRefs': paneRefs,
    if (view != null) 'view': view!.name,
    if (favorite) 'favorite': true,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };
}

/// Manages saved [StudySession]s, starred favorite assets, and the persistent
/// download queue (pause / restart / remove / add) across all targets.
class SessionStore extends ChangeNotifier {
  SessionStore({
    required this._persist,
    required this._hasAsset,
    required this._installEntry,
    required this._cancelActive,
    this._resolveEntry,
    this.maxConcurrent = 2,
  });

  final Future<void> Function(Map<String, Object?> json) _persist;
  final bool Function(String id) _hasAsset;
  final Future<Map<String, int>> Function(CatalogueEntry entry, {CancellationToken? cancel})
  _installEntry;
  final void Function(String id) _cancelActive;
  Future<CatalogueEntry?> Function(String id)? _resolveEntry;

  /// Maximum simultaneous queued downloads.
  final int maxConcurrent;

  final _sessions = <StudySession>[];
  List<StudySession>? _sortedSessions;
  final _favoriteAssets = <String>{};
  final _queue = <DownloadTask>[];
  final _entries = <String, CatalogueEntry>{};
  final _tokens = <String, CancellationToken>{};
  final _pausedIds = <String>{};
  final _removedIds = <String>{};
  final _running = <String>{};

  String? _activeSessionId;
  bool _disposed = false;

  /// Installs a resolver for collection entries beyond the built-in catalogue.
  set entryResolver(Future<CatalogueEntry?> Function(String id)? resolver) =>
      _resolveEntry = resolver;

  /// All saved sessions, favorites first and newest first within each group.
  List<StudySession> get sessions => _sortedSessions ??= List.unmodifiable(
    List<StudySession>.of(_sessions)..sort((a, b) {
      if (a.favorite != b.favorite) return a.favorite ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    }),
  );

  /// Asset IDs marked as favorites for quick reuse across sessions.
  Set<String> get favoriteAssets => Set.unmodifiable(_favoriteAssets);

  /// Current download queue in insertion order.
  List<DownloadTask> get downloadQueue => List.unmodifiable(_queue);

  String? get activeSessionId => _activeSessionId;

  int get activeDownloadCount => _queue
      .where((t) => t.status == DownloadStatus.queued || t.status == DownloadStatus.downloading)
      .length;

  bool get hasPausedDownloads => _queue.any((t) => t.status == DownloadStatus.paused);

  bool get hasCompletedDownloads => _queue.any((t) => t.status == DownloadStatus.completed);

  bool isFavoriteAsset(String id) => _favoriteAssets.contains(id);

  StudySession? sessionById(String id) => _sessions.where((s) => s.id == id).firstOrNull;

  /// Returns all asset IDs in [session] that are not currently installed.
  List<String> missingAssets(StudySession session) => [
    for (final id in session.assetIds)
      if (!_hasAsset(id)) id,
  ];

  /// Restores persisted sessions, favorite assets, and download queue state.
  void restore(Map<String, Object?>? json) {
    _sessions.clear();
    _sortedSessions = null;
    _favoriteAssets.clear();
    _queue.clear();
    _activeSessionId = null;
    if (json == null) return;
    _activeSessionId = json['activeSessionId'] as String?;
    for (final raw in json['sessions'] as List? ?? const <Object?>[]) {
      if (raw is Map<String, Object?> && raw['id'] is String && raw['primaryId'] is String) {
        _sessions.add(StudySession.fromJson(raw));
      }
    }
    for (final id in (json['favoriteAssets'] as List? ?? const <Object?>[]).whereType<String>()) {
      if (id.isNotEmpty) _favoriteAssets.add(id);
    }
    for (final raw in json['downloadQueue'] as List? ?? const <Object?>[]) {
      if (raw is Map<String, Object?> && raw['id'] is String) {
        final task = DownloadTask.fromJson(raw);
        if (_hasAsset(task.id) && task.status != DownloadStatus.completed) {
          _queue.add(task.copyWith(status: DownloadStatus.completed, error: null));
        } else if (task.status == DownloadStatus.queued) {
          // Nothing starts by itself with the app, so it would wait for ever.
          _queue.add(task.copyWith(status: DownloadStatus.paused));
        } else {
          _queue.add(task);
        }
      }
    }
    notifyListeners();
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    if (_activeSessionId != null) 'activeSessionId': _activeSessionId,
    'sessions': [for (final s in _sessions) s.toJson()],
    'favoriteAssets': _favoriteAssets.toList()..sort(),
    'downloadQueue': [for (final t in _queue) t.toJson()],
  };

  String exportJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Merges sessions and favorite assets from an exported JSON document.
  Future<({int sessions, int favorites})> importJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Not a CrispFolio sessions document');
    }
    var addedSessions = 0;
    var addedFavorites = 0;
    final existingIds = {for (final s in _sessions) s.id};
    for (final item in decoded['sessions'] as List? ?? const <Object?>[]) {
      if (item is! Map<String, Object?> || item['id'] is! String || item['primaryId'] is! String) {
        continue;
      }
      final parsed = StudySession.fromJson(item);
      if (existingIds.add(parsed.id)) {
        _sessions.add(parsed);
        _sortedSessions = null;
        addedSessions++;
      }
    }
    for (final id
        in (decoded['favoriteAssets'] as List? ?? const <Object?>[]).whereType<String>()) {
      if (id.isNotEmpty && _favoriteAssets.add(id)) addedFavorites++;
    }
    if (addedSessions > 0 || addedFavorites > 0) await _save();
    return (sessions: addedSessions, favorites: addedFavorites);
  }

  Future<void> _save() {
    if (!_disposed) notifyListeners();
    return _persist(toJson());
  }

  // ---------------------------------------------------------------------------
  // Sessions & favorites management
  // ---------------------------------------------------------------------------

  Future<StudySession> createSession({
    required String name,
    required String primaryId,
    List<String> comparedIds = const [],
    List<String> extraAssetIds = const [],
    String? ref,
    String? endRef,
    Map<String, String> paneRefs = const {},
    ReadingView? view,
    bool favorite = false,
  }) async {
    final now = DateTime.now().toUtc();
    final id = 'session-${now.microsecondsSinceEpoch}';
    final session = StudySession(
      id: id,
      name: name.trim().isEmpty ? primaryId : name.trim(),
      primaryId: primaryId,
      comparedIds: List.unmodifiable([
        for (final c in comparedIds)
          if (c.isNotEmpty && c != primaryId) c,
      ]),
      extraAssetIds: List.unmodifiable([
        for (final e in extraAssetIds)
          if (e.isNotEmpty && e != primaryId && !comparedIds.contains(e)) e,
      ]),
      ref: paneRefs[primaryId] ?? ref,
      endRef: endRef,
      paneRefs: Map.unmodifiable(paneRefs),
      view: view,
      favorite: favorite,
      updatedAt: now,
    );
    _sessions.add(session);
    _sortedSessions = null;
    _activeSessionId = session.id;
    await _save();
    return session;
  }

  Future<void> saveSession(StudySession session) async {
    final idx = _sessions.indexWhere((s) => s.id == session.id);
    final updated = session.copyWith(updatedAt: DateTime.now().toUtc());
    if (idx >= 0) {
      _sessions[idx] = updated;
    } else {
      _sessions.add(updated);
    }
    _sortedSessions = null;
    await _save();
  }

  Future<void> setActiveSession(String? id) async {
    if (_activeSessionId == id) return;
    _activeSessionId = id;
    await _save();
  }

  Future<void> deleteSession(String id) async {
    final before = _sessions.length;
    _sessions.removeWhere((s) => s.id == id);
    if (_activeSessionId == id) _activeSessionId = null;
    if (_sessions.length != before) {
      _sortedSessions = null;
      await _save();
    }
  }

  Future<void> renameSession(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final idx = _sessions.indexWhere((s) => s.id == id);
    if (idx < 0) return;
    _sessions[idx] = _sessions[idx].copyWith(name: trimmed, updatedAt: DateTime.now().toUtc());
    _sortedSessions = null;
    await _save();
  }

  Future<void> toggleSessionFavorite(String id) async {
    final idx = _sessions.indexWhere((s) => s.id == id);
    if (idx < 0) return;
    _sessions[idx] = _sessions[idx].copyWith(
      favorite: !_sessions[idx].favorite,
      updatedAt: DateTime.now().toUtc(),
    );
    _sortedSessions = null;
    await _save();
  }

  Future<void> addAssetToSession(String sessionId, String assetId, {bool parallel = true}) async {
    final idx = _sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0 || assetId.isEmpty) return;
    final s = _sessions[idx];
    if (s.assetIds.contains(assetId)) return;
    _sessions[idx] = s.copyWith(
      comparedIds: parallel ? [...s.comparedIds, assetId] : s.comparedIds,
      extraAssetIds: parallel ? s.extraAssetIds : [...s.extraAssetIds, assetId],
      updatedAt: DateTime.now().toUtc(),
    );
    _sortedSessions = null;
    await _save();
  }

  /// Promotes [assetId] to be the primary asset of [sessionId], keeping the
  /// previous primary asset in `comparedIds`.
  Future<void> setPrimaryAsset(String sessionId, String assetId) async {
    final idx = _sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0 || assetId.isEmpty) return;
    final s = _sessions[idx];
    if (s.primaryId == assetId || !s.comparedIds.contains(assetId)) return;
    final nextCompared = <String>[
      s.primaryId,
      for (final id in s.comparedIds)
        if (id != assetId) id,
    ];
    _sessions[idx] = s.copyWith(
      primaryId: assetId,
      ref: s.paneRefs.isEmpty ? s.ref : s.refFor(assetId),
      endRef: s.paneRefs.isEmpty ? s.endRef : null,
      comparedIds: List.unmodifiable(nextCompared),
      updatedAt: DateTime.now().toUtc(),
    );
    _sortedSessions = null;
    await _save();
  }

  Future<void> removeAssetFromSession(String sessionId, String assetId) async {
    final idx = _sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final s = _sessions[idx];
    final remainingRefs = Map.of(s.paneRefs)..remove(assetId);
    if (s.primaryId == assetId) {
      final remainingCompared = [...s.comparedIds];
      final remainingExtra = [...s.extraAssetIds];
      if (remainingCompared.isNotEmpty) {
        final nextPrimary = remainingCompared.removeAt(0);
        _sessions[idx] = s.copyWith(
          primaryId: nextPrimary,
          ref: s.paneRefs.isEmpty ? s.ref : s.refFor(nextPrimary),
          endRef: s.paneRefs.isEmpty ? s.endRef : null,
          paneRefs: Map.unmodifiable(remainingRefs),
          comparedIds: remainingCompared,
          updatedAt: DateTime.now().toUtc(),
        );
      } else if (remainingExtra.isNotEmpty) {
        // A dictionary or notes file cannot stand in for the last reading text.
        return;
      } else {
        // Cannot leave a session with zero assets; remove the session itself.
        _sessions.removeAt(idx);
        if (_activeSessionId == sessionId) _activeSessionId = null;
      }
    } else {
      _sessions[idx] = s.copyWith(
        paneRefs: Map.unmodifiable(remainingRefs),
        comparedIds: [
          for (final id in s.comparedIds)
            if (id != assetId) id,
        ],
        extraAssetIds: [
          for (final id in s.extraAssetIds)
            if (id != assetId) id,
        ],
        updatedAt: DateTime.now().toUtc(),
      );
    }
    _sortedSessions = null;
    await _save();
  }

  Future<void> toggleFavoriteAsset(String id) async {
    if (id.isEmpty) return;
    if (!_favoriteAssets.remove(id)) _favoriteAssets.add(id);
    await _save();
  }

  // ---------------------------------------------------------------------------
  // Download queue management (enqueue / pause / restart / remove)
  // ---------------------------------------------------------------------------

  int _taskIndex(String id) => _queue.indexWhere((t) => t.id == id);

  Future<CatalogueEntry?> _lookupEntry(String id) async {
    if (_entries[id] case final known?) return known;
    if (catalogueLookup()[id] case final hit?) return _entries[id] = hit.entry;
    if (_resolveEntry case final resolve?) {
      final found = await resolve(id);
      if (found != null) _entries[id] = found;
      return found;
    }
    return null;
  }

  /// Queues missing editions once. Only an explicit restart resumes a paused transfer.
  Future<int> enqueueMissing(Iterable<CatalogueEntry> entries, {String? sessionId}) async {
    final seen = <String>{};
    final now = DateTime.now().toUtc();
    var added = 0;
    for (final entry in entries) {
      final info = cachedEntryInfo(entry);
      final id = info.id;
      if (!seen.add(id) || _hasAsset(id)) continue;
      final index = _taskIndex(id);
      if (index >= 0) {
        final existing = _queue[index];
        final status = existing.status;
        if (status != DownloadStatus.failed && status != DownloadStatus.completed) continue;
        _entries[id] = entry;
        _pausedIds.remove(id);
        _removedIds.remove(id);
        final megabytes = entry.megabytes.toDouble();
        _queue[index] = existing.copyWith(
          title: info.title,
          megabytes: megabytes > 0 ? megabytes : existing.megabytes,
          status: DownloadStatus.queued,
          bytesReceived: 0,
          error: null,
          sessionId: sessionId ?? existing.sessionId,
        );
      } else {
        _entries[id] = entry;
        _pausedIds.remove(id);
        _removedIds.remove(id);
        _queue.add(
          DownloadTask(
            id: id,
            title: info.title,
            megabytes: entry.megabytes.toDouble(),
            status: DownloadStatus.queued,
            addedAt: now,
            sessionId: sessionId,
          ),
        );
      }
      added++;
    }
    if (added > 0) {
      await _save();
      _pump();
    }
    return added;
  }

  /// Adds [entry] to the download queue (or restarts it if paused/failed).
  Future<void> enqueue(CatalogueEntry entry, {String? sessionId, bool startNow = true}) async {
    final info = cachedEntryInfo(entry);
    _entries[info.id] = entry;
    await enqueueById(
      info.id,
      title: info.title,
      megabytes: entry.megabytes.toDouble(),
      sessionId: sessionId,
      startNow: startNow,
    );
  }

  /// Adds asset [id] to the download queue by ID.
  Future<void> enqueueById(
    String id, {
    String? title,
    double megabytes = 0,
    String? sessionId,
    bool startNow = true,
  }) async {
    if (_hasAsset(id)) {
      final idx = _taskIndex(id);
      if (idx >= 0) {
        _queue[idx] = _queue[idx].copyWith(status: DownloadStatus.completed, error: null);
        await _save();
      }
      return;
    }
    _pausedIds.remove(id);
    _removedIds.remove(id);
    final idx = _taskIndex(id);
    final targetStatus = startNow ? DownloadStatus.queued : DownloadStatus.paused;
    if (idx >= 0) {
      final existing = _queue[idx];
      if (existing.status == DownloadStatus.downloading) return;
      _queue[idx] = existing.copyWith(
        title: title ?? existing.title,
        megabytes: megabytes > 0 ? megabytes : existing.megabytes,
        status: targetStatus,
        bytesReceived: 0,
        error: null,
        sessionId: sessionId ?? existing.sessionId,
      );
    } else {
      _queue.add(
        DownloadTask(
          id: id,
          title: title ?? id,
          megabytes: megabytes,
          status: targetStatus,
          addedAt: DateTime.now().toUtc(),
          sessionId: sessionId,
        ),
      );
    }
    await _save();
    if (startNow) _pump();
  }

  /// Pauses a queued or active download without removing it from the queue.
  Future<void> pauseDownload(String id) async {
    final idx = _taskIndex(id);
    if (idx < 0) return;
    final task = _queue[idx];
    if (task.status != DownloadStatus.queued && task.status != DownloadStatus.downloading) return;
    _pausedIds.add(id);
    _tokens.remove(id)?.cancel();
    _cancelActive(id);
    _queue[idx] = task.copyWith(status: DownloadStatus.paused, error: null);
    await _save();
    _pump();
  }

  /// Pauses every queued or active download.
  Future<void> pauseAllDownloads() async {
    var changed = false;
    for (var i = 0; i < _queue.length; i++) {
      final t = _queue[i];
      if (t.status == DownloadStatus.queued || t.status == DownloadStatus.downloading) {
        _pausedIds.add(t.id);
        _tokens.remove(t.id)?.cancel();
        _cancelActive(t.id);
        _queue[i] = t.copyWith(status: DownloadStatus.paused, error: null);
        changed = true;
      }
    }
    if (changed) await _save();
  }

  /// Restarts (or resumes) a paused, failed, or active download from the queue.
  Future<void> restartDownload(String id) async {
    final idx = _taskIndex(id);
    if (idx < 0) return;
    final task = _queue[idx];
    if (_hasAsset(id)) {
      _queue[idx] = task.copyWith(status: DownloadStatus.completed, error: null);
      await _save();
      return;
    }
    _pausedIds.remove(id);
    _removedIds.remove(id);
    if (task.status == DownloadStatus.downloading) {
      _tokens.remove(id)?.cancel();
      _cancelActive(id);
      // Keep this slot occupied until the old attempt releases its resources.
      // Its finally block will pick up the replacement from the queue.
    }
    _queue[idx] = task.copyWith(status: DownloadStatus.queued, bytesReceived: 0, error: null);
    await _save();
    _pump();
  }

  /// Restarts every paused or failed download in the queue.
  Future<void> resumeAllDownloads() async {
    var changed = false;
    for (var i = 0; i < _queue.length; i++) {
      final t = _queue[i];
      if (t.status == DownloadStatus.paused || t.status == DownloadStatus.failed) {
        _pausedIds.remove(t.id);
        _removedIds.remove(t.id);
        _queue[i] = t.copyWith(status: DownloadStatus.queued, bytesReceived: 0, error: null);
        changed = true;
      }
    }
    if (changed) {
      await _save();
      _pump();
    }
  }

  /// Cancels (if active) and removes [id] from the download queue.
  Future<void> removeDownload(String id) async {
    final idx = _taskIndex(id);
    if (idx < 0) return;
    _removedIds.add(id);
    _pausedIds.remove(id);
    _tokens.remove(id)?.cancel();
    _cancelActive(id);
    _queue.removeAt(idx);
    await _save();
    _pump();
  }

  /// Removes all finished tasks from the queue list.
  Future<void> clearCompletedDownloads() async {
    final before = _queue.length;
    _queue.removeWhere((t) => t.status == DownloadStatus.completed);
    if (_queue.length != before) await _save();
  }

  /// Called by [Shelf] when a download starts outside the queue (e.g. from an
  /// OfferTile), so the queue reflects every active download in the app.
  void trackDownloadStart(CatalogueEntry entry) {
    final info = cachedEntryInfo(entry);
    _entries[info.id] = entry;
    final idx = _taskIndex(info.id);
    if (idx >= 0) {
      _queue[idx] = _queue[idx].copyWith(
        title: info.title,
        megabytes: entry.megabytes.toDouble(),
        status: DownloadStatus.downloading,
        bytesReceived: 0,
        error: null,
      );
    } else {
      _queue.add(
        DownloadTask(
          id: info.id,
          title: info.title,
          megabytes: entry.megabytes.toDouble(),
          status: DownloadStatus.downloading,
          addedAt: DateTime.now().toUtc(),
        ),
      );
    }
    if (!_disposed) notifyListeners();
  }

  void trackDownloadProgress(String id, int bytes) {
    final idx = _taskIndex(id);
    if (idx < 0) return;
    if (_queue[idx].bytesReceived == bytes) return;
    _queue[idx] = _queue[idx].copyWith(bytesReceived: bytes);
  }

  void trackDownloadFinished(String id, {Object? error, bool cancelled = false}) {
    final idx = _taskIndex(id);
    if (idx < 0) return;
    if (_removedIds.remove(id) || _queue[idx].status == DownloadStatus.queued) return;
    if (_pausedIds.remove(id) || cancelled) {
      if (_queue[idx].status != DownloadStatus.paused) {
        _queue[idx] = _queue[idx].copyWith(status: DownloadStatus.paused, error: null);
      }
    } else if (error != null) {
      _queue[idx] = _queue[idx].copyWith(status: DownloadStatus.failed, error: '$error');
    } else {
      _queue[idx] = _queue[idx].copyWith(status: DownloadStatus.completed, error: null);
    }
    unawaited(_save());
  }

  void _pump() {
    if (_disposed) return;
    final toRun = <String>[];
    while (_running.length < maxConcurrent) {
      final nextIdx = _queue.indexWhere(
        (t) => t.status == DownloadStatus.queued && !_running.contains(t.id),
      );
      if (nextIdx < 0) break;
      final task = _queue[nextIdx];
      _running.add(task.id);
      _queue[nextIdx] = task.copyWith(status: DownloadStatus.downloading, error: null);
      toRun.add(task.id);
    }
    if (toRun.isNotEmpty) {
      // Persist the start so the transfer can resume after reopening the app.
      unawaited(_save());
      for (final id in toRun) {
        unawaited(_runTask(id));
      }
    }
  }

  Future<void> _runTask(String id) async {
    final token = _tokens[id] = CancellationToken();
    try {
      final entry = await _lookupEntry(id);
      if (token.isCancelled || _disposed) return;
      if (entry == null) {
        throw StateError('Nobody offers the text "$id" for download.');
      }
      final idx = _taskIndex(id);
      if (idx >= 0) {
        final info = cachedEntryInfo(entry);
        _queue[idx] = _queue[idx].copyWith(
          title: info.title,
          megabytes: entry.megabytes.toDouble(),
        );
      }
      await _installEntry(entry, cancel: token);
      if (!_disposed && !token.isCancelled) {
        final doneIdx = _taskIndex(id);
        if (doneIdx >= 0 && !_removedIds.contains(id)) {
          _queue[doneIdx] = _queue[doneIdx].copyWith(status: DownloadStatus.completed, error: null);
          await _save();
        }
      }
    } on CancelledException {
      if (!_disposed && identical(_tokens[id], token) && !_removedIds.contains(id)) {
        final idx = _taskIndex(id);
        if (idx >= 0 && _queue[idx].status != DownloadStatus.paused) {
          _queue[idx] = _queue[idx].copyWith(status: DownloadStatus.paused, error: null);
          await _save();
        }
      }
    } catch (e) {
      if (!_disposed && identical(_tokens[id], token) && !_removedIds.contains(id)) {
        final idx = _taskIndex(id);
        if (idx >= 0) {
          _queue[idx] = _queue[idx].copyWith(status: DownloadStatus.failed, error: '$e');
          await _save();
        }
      }
    } finally {
      _tokens.remove(id);
      _running.remove(id);
      _pausedIds.remove(id);
      _removedIds.remove(id);
      _pump();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final token in _tokens.values) {
      token.cancel();
    }
    _tokens.clear();
    super.dispose();
  }
}
