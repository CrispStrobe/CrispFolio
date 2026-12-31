import 'pack.dart';

/// Declarative corpus facet expression for a reusable [SearchScope] (CAT-07).
///
/// Matches installed or offered [PackInfo] records using only verifiable
/// local metadata — never inferring undisclosed properties or making network
/// calls.
class SearchScopeFacets {
  SearchScopeFacets({
    Iterable<String> languages = const [],
    Iterable<String> authors = const [],
    Iterable<String> licences = const [],
    Iterable<String> sources = const [],
    Iterable<String> referenceKinds = const [],
    String? titleContains,
    this.requireLemmas = false,
  }) : languages = _cleanUnique(languages, lower: true),
       authors = _cleanUnique(authors),
       licences = _cleanUnique(licences),
       sources = _cleanUnique(sources),
       referenceKinds = _cleanUnique(referenceKinds, lower: true),
       titleContains = _cleanOrNull(titleContains);

  factory SearchScopeFacets.fromJson(Map<String, Object?> json) => SearchScopeFacets(
    languages: _stringList(json['languages']),
    authors: _stringList(json['authors']),
    licences: _stringList(json['licences']),
    sources: _stringList(json['sources']),
    referenceKinds: _stringList(json['referenceKinds']),
    titleContains: json['titleContains'] as String?,
    requireLemmas: json['requireLemmas'] == true,
  );

  /// Primary ISO / BCP-47 language codes (e.g. `grc`, `ar`, `la`, `he`).
  final List<String> languages;

  /// Case-insensitive author substring matchers (any matches).
  final List<String> authors;

  /// Exact SPDX/licence IDs (e.g. `CC0-1.0`, `CC-BY-4.0`; any matches).
  final List<String> licences;

  /// Case-insensitive source substring matchers (any matches).
  final List<String> sources;

  /// Reference schemes (e.g. `bible`, `plain`; any matches).
  final List<String> referenceKinds;

  /// Optional case-insensitive title substring filter.
  final String? titleContains;

  /// When true, restricts matches to packs known to carry a `lemma` layer.
  final bool requireLemmas;

  bool get isEmpty =>
      languages.isEmpty &&
      authors.isEmpty &&
      licences.isEmpty &&
      sources.isEmpty &&
      referenceKinds.isEmpty &&
      titleContains == null &&
      !requireLemmas;

  /// Returns true when [info] satisfies all non-empty facet constraints.
  bool matches(PackInfo info, {bool? hasLemmas}) {
    if (languages.isNotEmpty) {
      final full = info.language.toLowerCase();
      final primary = full.split('-').first;
      if (!languages.any((l) => l == full || l == primary)) return false;
    }
    if (authors.isNotEmpty) {
      final author = (info.author ?? '').toLowerCase();
      if (author.isEmpty || !authors.any((a) => author.contains(a.toLowerCase()))) return false;
    }
    if (licences.isNotEmpty) {
      final lic = info.licence.id.toLowerCase();
      if (!licences.any((l) => l.toLowerCase() == lic)) return false;
    }
    if (sources.isNotEmpty) {
      final source = info.source.toLowerCase();
      if (!sources.any((s) => source.contains(s.toLowerCase()))) return false;
    }
    if (referenceKinds.isNotEmpty) {
      final ref = info.references.toLowerCase();
      if (!referenceKinds.contains(ref)) return false;
    }
    if (titleContains != null) {
      if (!info.title.toLowerCase().contains(titleContains!.toLowerCase())) return false;
    }
    if (requireLemmas && hasLemmas == false) return false;
    return true;
  }

  /// Compact human-readable summary of active facet constraints.
  String get summary {
    final parts = <String>[
      if (languages.isNotEmpty) 'lang:${languages.join(',')}',
      if (authors.isNotEmpty) 'author:${authors.join(',')}',
      if (licences.isNotEmpty) 'licence:${licences.join(',')}',
      if (sources.isNotEmpty) 'source:${sources.join(',')}',
      if (referenceKinds.isNotEmpty) 'ref:${referenceKinds.join(',')}',
      if (titleContains != null) 'title:$titleContains',
      if (requireLemmas) 'lemmas:yes',
    ];
    return parts.join(' · ');
  }

  Map<String, Object?> toJson() => {
    if (languages.isNotEmpty) 'languages': languages,
    if (authors.isNotEmpty) 'authors': authors,
    if (licences.isNotEmpty) 'licences': licences,
    if (sources.isNotEmpty) 'sources': sources,
    if (referenceKinds.isNotEmpty) 'referenceKinds': referenceKinds,
    if (titleContains != null) 'titleContains': titleContains,
    if (requireLemmas) 'requireLemmas': true,
  };
}

/// A revision mismatch detected when resolving a saved [SearchScope] against
/// the currently installed corpus.
class ScopeRevisionChange {
  const ScopeRevisionChange({
    required this.editionId,
    required this.savedRevision,
    required this.currentRevision,
  });

  final String editionId;
  final String savedRevision;
  final String currentRevision;

  Map<String, Object?> toJson() => {
    'editionId': editionId,
    'savedRevision': savedRevision,
    'currentRevision': currentRevision,
  };
}

/// A named, reusable research search scope over stable edition IDs and/or
/// corpus [SearchScopeFacets] (CAT-07).
///
/// Kept deliberately distinct from reading workspaces: a search scope defines
/// *which texts are searched* across search, concordance, statistics,
/// quotations, CLI, and MCP without changing reading panes.
class SearchScope {
  SearchScope({
    required String id,
    required String name,
    String? description,
    Iterable<String> editionIds = const [],
    Iterable<String> excludedIds = const [],
    SearchScopeFacets? facets,
    Map<String, String> pinnedRevisions = const {},
    String? createdAt,
    String? updatedAt,
  }) : id = id.trim(),
       name = name.trim(),
       description = _cleanOrNull(description),
       editionIds = _cleanUnique(editionIds),
       excludedIds = _cleanUnique(excludedIds),
       facets = (facets == null || facets.isEmpty) ? null : facets,
       pinnedRevisions = Map.unmodifiable({
         for (final e in pinnedRevisions.entries)
           if (e.key.trim().isNotEmpty && e.value.trim().isNotEmpty) e.key.trim(): e.value.trim(),
       }),
       createdAt = createdAt ?? DateTime.now().toUtc().toIso8601String(),
       updatedAt = updatedAt ?? createdAt ?? DateTime.now().toUtc().toIso8601String();

  factory SearchScope.fromJson(Map<String, Object?> json) {
    final rawFacets = json['facets'];
    final rawRevs = json['pinnedRevisions'];
    return SearchScope(
      id: (json['id'] as String? ?? '').trim(),
      name: (json['name'] as String? ?? '').trim(),
      description: json['description'] as String?,
      editionIds: _stringList(json['editionIds']),
      excludedIds: _stringList(json['excludedIds']),
      facets: rawFacets is Map<Object?, Object?>
          ? SearchScopeFacets.fromJson(rawFacets.cast<String, Object?>())
          : null,
      pinnedRevisions: rawRevs is Map<Object?, Object?>
          ? {
              for (final e in rawRevs.entries)
                if (e.key is String && e.value is String) e.key! as String: e.value! as String,
            }
          : const {},
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  /// Stable slug/identifier (never changes on rename unless replaced).
  final String id;

  /// Human-readable scope name shown in chips, CLI, and MCP.
  final String name;

  /// Optional researcher note describing the scope.
  final String? description;

  /// Explicit stable edition/pack IDs included in this scope.
  final List<String> editionIds;

  /// Explicit edition/pack IDs excluded even if matched by [facets].
  final List<String> excludedIds;

  /// Optional declarative metadata facet expression.
  final SearchScopeFacets? facets;

  /// Snapshot of pack revisions at save time so scope resolution detects
  /// updated or replaced editions explicitly.
  final Map<String, String> pinnedRevisions;

  final String createdAt;
  final String updatedAt;

  /// Derives a clean URL/CLI-safe slug ID from a user-supplied scope [name].
  static String slugFor(String name) {
    final slug = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'scope' : slug;
  }

  /// Captures [pinnedRevisions] from currently installed [packs] for all
  /// explicit [editionIds] that report a revision.
  static Map<String, String> snapshotRevisions(
    Iterable<String> editionIds,
    Iterable<PackInfo> packs,
  ) {
    final byId = {for (final p in packs) p.id: p};
    return {
      for (final id in editionIds)
        if (byId[id]?.revision case final String rev when rev.trim().isNotEmpty) id: rev.trim(),
    };
  }

  SearchScope copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? editionIds,
    List<String>? excludedIds,
    SearchScopeFacets? facets,
    bool clearFacets = false,
    Map<String, String>? pinnedRevisions,
    String? updatedAt,
  }) => SearchScope(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    editionIds: editionIds ?? this.editionIds,
    excludedIds: excludedIds ?? this.excludedIds,
    facets: clearFacets ? null : (facets ?? this.facets),
    pinnedRevisions: pinnedRevisions ?? this.pinnedRevisions,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now().toUtc().toIso8601String(),
  );

  /// Resolves this scope against currently [installed] packs (and optional
  /// [offeredIds] from the catalogue), explicitly surfacing missing editions,
  /// downloadable offered editions, and revision drift.
  ///
  /// Only readable text packs (`bible`, `plain`, `numbers`) are admitted by
  /// default unless explicitly named in [editionIds].
  ResolvedSearchScope resolve(
    Iterable<PackInfo> installed, {
    Iterable<String> offeredIds = const [],
    Map<String, bool> lemmasById = const {},
    bool readableOnly = true,
  }) {
    final installedById = <String, PackInfo>{};
    for (final p in installed) {
      installedById[p.id] = p;
    }
    final offeredSet = offeredIds.toSet();
    final excluded = excludedIds.toSet();
    final matched = <PackInfo>[];
    final seen = <String>{};
    final missing = <String>[];
    final availableToInstall = <String>[];
    final changed = <ScopeRevisionChange>[];

    // 1. Resolve explicit edition IDs in saved order.
    for (final eid in editionIds) {
      if (excluded.contains(eid)) continue;
      final info = installedById[eid];
      if (info == null) {
        missing.add(eid);
        if (offeredSet.contains(eid)) availableToInstall.add(eid);
        continue;
      }
      if (seen.add(info.id)) matched.add(info);
    }

    // 2. Resolve facet expression across installed readable packs.
    if (facets != null) {
      for (final info in installed) {
        if (excluded.contains(info.id) || seen.contains(info.id)) continue;
        if (readableOnly && !_isReadablePack(info)) continue;
        if (facets!.matches(info, hasLemmas: lemmasById[info.id])) {
          seen.add(info.id);
          matched.add(info);
        }
      }
    }

    // 3. Detect revision changes for any matched pack with a saved revision.
    for (final info in matched) {
      final savedRev = pinnedRevisions[info.id];
      if (savedRev == null) continue;
      final currentRev = (info.revision ?? '').trim();
      if (currentRev != savedRev) {
        changed.add(
          ScopeRevisionChange(
            editionId: info.id,
            savedRevision: savedRev,
            currentRevision: currentRev.isEmpty ? 'unversioned' : currentRev,
          ),
        );
      }
    }

    return ResolvedSearchScope(
      scope: this,
      matched: List.unmodifiable(matched),
      missingIds: List.unmodifiable(missing),
      availableToInstallIds: List.unmodifiable(availableToInstall),
      changedRevisions: List.unmodifiable(changed),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (description != null) 'description': description,
    if (editionIds.isNotEmpty) 'editionIds': editionIds,
    if (excludedIds.isNotEmpty) 'excludedIds': excludedIds,
    if (facets != null) 'facets': facets!.toJson(),
    if (pinnedRevisions.isNotEmpty) 'pinnedRevisions': pinnedRevisions,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
}

/// Resolution result for a [SearchScope] against the current local/offered corpus.
class ResolvedSearchScope {
  const ResolvedSearchScope({
    required this.scope,
    required this.matched,
    required this.missingIds,
    required this.availableToInstallIds,
    required this.changedRevisions,
  });

  final SearchScope scope;
  final List<PackInfo> matched;
  final List<String> missingIds;
  final List<String> availableToInstallIds;
  final List<ScopeRevisionChange> changedRevisions;

  bool get hasWarnings => missingIds.isNotEmpty || changedRevisions.isNotEmpty;

  List<String> get matchedIds => [for (final p in matched) p.id];

  Map<String, Object?> toJson() => {
    'scopeId': scope.id,
    'scopeName': scope.name,
    'matchedCount': matched.length,
    'matchedIds': matchedIds,
    if (missingIds.isNotEmpty) 'missingIds': missingIds,
    if (availableToInstallIds.isNotEmpty) 'availableToInstallIds': availableToInstallIds,
    if (changedRevisions.isNotEmpty)
      'changedRevisions': [for (final c in changedRevisions) c.toJson()],
  };
}

/// Saved scroll/passage position within a search result set.
class SearchResultPosition {
  const SearchResultPosition({this.packId, this.ref, this.offset = 0});

  factory SearchResultPosition.fromJson(Map<String, Object?> json) => SearchResultPosition(
    packId: _cleanOrNull(json['packId'] as String?),
    ref: _cleanOrNull(json['ref'] as String?),
    offset: (json['offset'] as num?)?.toInt() ?? 0,
  );

  final String? packId;
  final String? ref;
  final int offset;

  Map<String, Object?> toJson() => {
    if (packId != null) 'packId': packId,
    if (ref != null) 'ref': ref,
    if (offset != 0) 'offset': offset,
  };
}

/// A locally persisted search query (recent or starred/saved) with its scope,
/// exact query layer/normalization settings, and optional result position.
///
/// Always stays strictly local — never transmitted over the network.
class SearchQueryEntry {
  SearchQueryEntry({
    required String id,
    required String query,
    String? scopeId,
    String? scopeName,
    Iterable<String> layers = const [],
    Map<String, Object?> normalization = const {},
    this.resultPosition,
    this.starred = false,
    String? label,
    String? lastRunAt,
    this.lastMatchCount,
  }) : id = id.trim(),
       query = query.trim(),
       scopeId = _cleanOrNull(scopeId),
       scopeName = _cleanOrNull(scopeName),
       layers = _cleanUnique(layers),
       normalization = Map.unmodifiable(normalization),
       label = _cleanOrNull(label),
       lastRunAt = lastRunAt ?? DateTime.now().toUtc().toIso8601String();

  factory SearchQueryEntry.fromJson(Map<String, Object?> json) {
    final rawNorm = json['normalization'];
    final rawPos = json['resultPosition'];
    return SearchQueryEntry(
      id: (json['id'] as String? ?? '').trim(),
      query: (json['query'] as String? ?? '').trim(),
      scopeId: json['scopeId'] as String?,
      scopeName: json['scopeName'] as String?,
      layers: _stringList(json['layers']),
      normalization: rawNorm is Map<Object?, Object?> ? rawNorm.cast<String, Object?>() : const {},
      resultPosition: rawPos is Map<Object?, Object?>
          ? SearchResultPosition.fromJson(rawPos.cast<String, Object?>())
          : null,
      starred: json['starred'] == true,
      label: json['label'] as String?,
      lastRunAt: json['lastRunAt'] as String?,
      lastMatchCount: (json['lastMatchCount'] as num?)?.toInt(),
    );
  }

  final String id;
  final String query;
  final String? scopeId;
  final String? scopeName;
  final List<String> layers;
  final Map<String, Object?> normalization;
  final SearchResultPosition? resultPosition;
  final bool starred;
  final String? label;
  final String lastRunAt;
  final int? lastMatchCount;

  SearchQueryEntry copyWith({
    String? scopeId,
    bool clearScope = false,
    String? scopeName,
    List<String>? layers,
    Map<String, Object?>? normalization,
    SearchResultPosition? resultPosition,
    bool? starred,
    String? label,
    bool clearLabel = false,
    String? lastRunAt,
    int? lastMatchCount,
  }) => SearchQueryEntry(
    id: id,
    query: query,
    scopeId: clearScope ? null : (scopeId ?? this.scopeId),
    scopeName: clearScope ? null : (scopeName ?? this.scopeName),
    layers: layers ?? this.layers,
    normalization: normalization ?? this.normalization,
    resultPosition: resultPosition ?? this.resultPosition,
    starred: starred ?? this.starred,
    label: clearLabel ? null : (label ?? this.label),
    lastRunAt: lastRunAt ?? this.lastRunAt,
    lastMatchCount: lastMatchCount ?? this.lastMatchCount,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'query': query,
    if (scopeId != null) 'scopeId': scopeId,
    if (scopeName != null) 'scopeName': scopeName,
    if (layers.isNotEmpty) 'layers': layers,
    if (normalization.isNotEmpty) 'normalization': normalization,
    if (resultPosition != null) 'resultPosition': resultPosition!.toJson(),
    if (starred) 'starred': true,
    if (label != null) 'label': label,
    'lastRunAt': lastRunAt,
    if (lastMatchCount != null) 'lastMatchCount': lastMatchCount,
  };
}

/// Resolution of a [SearchQueryEntry]'s scope against installed packs, safely
/// reporting when the saved scope itself was deleted or packs were uninstalled.
class ResolvedQueryTarget {
  const ResolvedQueryTarget({
    required this.packs,
    this.resolvedScope,
    this.scopeDeleted = false,
    this.deletedScopeName,
  });

  final List<PackInfo> packs;
  final ResolvedSearchScope? resolvedScope;
  final bool scopeDeleted;
  final String? deletedScopeName;
}

/// Local-only persistence container for named [SearchScope]s, recent search
/// queries, and starred saved queries (CAT-07).
///
/// Separate from reading workspaces: reading panes and saved search scopes
/// never overwrite or conflate one another.
class SearchScopeStore {
  SearchScopeStore({this.maxRecent = 50});

  static const int schemaVersion = 1;

  final int maxRecent;
  final List<SearchScope> _scopes = [];
  final List<SearchQueryEntry> _recent = [];
  final List<SearchQueryEntry> _saved = [];
  bool _historyEnabled = true;
  int _seq = 0;

  List<SearchScope> get scopes => List.unmodifiable(_scopes);
  List<SearchQueryEntry> get recentQueries => List.unmodifiable(_recent);
  List<SearchQueryEntry> get savedQueries => List.unmodifiable(_saved);
  bool get historyEnabled => _historyEnabled;

  SearchScope? scopeById(String id) {
    final wanted = id.trim();
    for (final s in _scopes) {
      if (s.id == wanted) return s;
    }
    return null;
  }

  SearchScope? scopeByName(String name) {
    final wanted = name.trim().toLowerCase();
    for (final s in _scopes) {
      if (s.name.toLowerCase() == wanted || s.id.toLowerCase() == wanted) return s;
    }
    return null;
  }

  /// Inserts or updates a named [SearchScope] by `id` (or generates a unique
  /// slug ID when [scope.id] is empty).
  SearchScope upsertScope(SearchScope scope) {
    final id = scope.id.isEmpty ? _uniqueScopeId(scope.name) : scope.id;
    final normalized = scope.id == id ? scope : scope.copyWith(id: id);
    final idx = _scopes.indexWhere((s) => s.id == id);
    if (idx >= 0) {
      _scopes[idx] = normalized;
    } else {
      _scopes.add(normalized);
    }
    return normalized;
  }

  bool deleteScope(String id) {
    final before = _scopes.length;
    _scopes.removeWhere((s) => s.id == id.trim());
    return _scopes.length != before;
  }

  void setHistoryEnabled(bool enabled) {
    _historyEnabled = enabled;
  }

  /// Records a search execution into local recent history unless
  /// [historyEnabled] is `false`. Returns the recorded entry, or `null` when
  /// logging is disabled or [query] is blank.
  SearchQueryEntry? recordQuery({
    required String query,
    String? scopeId,
    String? scopeName,
    Iterable<String> layers = const [],
    Map<String, Object?> normalization = const {},
    SearchResultPosition? resultPosition,
    int? lastMatchCount,
    DateTime? at,
  }) {
    final trimmed = query.trim();
    if (!_historyEnabled || trimmed.isEmpty) return null;
    final now = (at ?? DateTime.now()).toUtc().toIso8601String();
    final normScopeId = _cleanOrNull(scopeId);
    final effectiveScopeName =
        _cleanOrNull(scopeName) ?? (normScopeId != null ? scopeById(normScopeId)?.name : null);

    // Deduplicate identical (query, scopeId) recent entries while preserving star state.
    final existingIdx = _recent.indexWhere((e) => e.query == trimmed && e.scopeId == normScopeId);
    final isStarred =
        (existingIdx >= 0 && _recent[existingIdx].starred) ||
        _saved.any((e) => e.query == trimmed && e.scopeId == normScopeId);
    final existingId = existingIdx >= 0 ? _recent[existingIdx].id : _nextEntryId();
    if (existingIdx >= 0) _recent.removeAt(existingIdx);

    final entry = SearchQueryEntry(
      id: existingId,
      query: trimmed,
      scopeId: normScopeId,
      scopeName: effectiveScopeName,
      layers: layers,
      normalization: normalization,
      resultPosition: resultPosition,
      starred: isStarred,
      lastRunAt: now,
      lastMatchCount: lastMatchCount,
    );
    _recent.insert(0, entry);
    if (_recent.length > maxRecent) {
      _recent.removeRange(maxRecent, _recent.length);
    }
    // Keep matching starred entry's lastRunAt / matchCount / position fresh too.
    final savedIdx = _saved.indexWhere((e) => e.query == trimmed && e.scopeId == normScopeId);
    if (savedIdx >= 0) {
      _saved[savedIdx] = _saved[savedIdx].copyWith(
        scopeName: effectiveScopeName,
        layers: entry.layers,
        normalization: entry.normalization,
        resultPosition: resultPosition ?? _saved[savedIdx].resultPosition,
        lastRunAt: now,
        lastMatchCount: lastMatchCount ?? _saved[savedIdx].lastMatchCount,
      );
    }
    return entry;
  }

  /// Stars or unstars a query entry by ID, keeping [savedQueries] independent
  /// from [recentQueries].
  SearchQueryEntry? toggleStar(String entryId, {String? label}) {
    final savedIdx = _saved.indexWhere((e) => e.id == entryId);
    if (savedIdx >= 0) {
      final removed = _saved.removeAt(savedIdx);
      final recentIdx = _recent.indexWhere(
        (e) => e.id == entryId || (e.query == removed.query && e.scopeId == removed.scopeId),
      );
      if (recentIdx >= 0) {
        _recent[recentIdx] = _recent[recentIdx].copyWith(starred: false);
        return _recent[recentIdx];
      }
      return removed.copyWith(starred: false);
    }
    final recentIdx = _recent.indexWhere((e) => e.id == entryId);
    if (recentIdx < 0) return null;
    final promoted = _recent[recentIdx].copyWith(starred: true, label: label);
    _recent[recentIdx] = promoted;
    _saved.removeWhere((e) => e.query == promoted.query && e.scopeId == promoted.scopeId);
    _saved.insert(0, promoted);
    return promoted;
  }

  /// Directly saves/stars a query even if recent history logging is paused.
  SearchQueryEntry saveStarredQuery({
    required String query,
    String? scopeId,
    String? scopeName,
    Iterable<String> layers = const [],
    Map<String, Object?> normalization = const {},
    SearchResultPosition? resultPosition,
    String? label,
    int? lastMatchCount,
    DateTime? at,
  }) {
    final trimmed = query.trim();
    final normScopeId = _cleanOrNull(scopeId);
    final effectiveScopeName =
        _cleanOrNull(scopeName) ?? (normScopeId != null ? scopeById(normScopeId)?.name : null);
    final now = (at ?? DateTime.now()).toUtc().toIso8601String();
    final existingIdx = _saved.indexWhere((e) => e.query == trimmed && e.scopeId == normScopeId);
    final id = existingIdx >= 0 ? _saved[existingIdx].id : _nextEntryId();
    if (existingIdx >= 0) _saved.removeAt(existingIdx);
    final entry = SearchQueryEntry(
      id: id,
      query: trimmed,
      scopeId: normScopeId,
      scopeName: effectiveScopeName,
      layers: layers,
      normalization: normalization,
      resultPosition: resultPosition,
      starred: true,
      label: label,
      lastRunAt: now,
      lastMatchCount: lastMatchCount,
    );
    _saved.insert(0, entry);
    final recentIdx = _recent.indexWhere((e) => e.query == trimmed && e.scopeId == normScopeId);
    if (recentIdx >= 0) {
      _recent[recentIdx] = _recent[recentIdx].copyWith(starred: true, label: label);
    }
    return entry;
  }

  /// Dismisses a single recent history item without affecting starred queries.
  bool dismissRecent(String entryId) {
    final before = _recent.length;
    _recent.removeWhere((e) => e.id == entryId);
    return _recent.length != before;
  }

  /// Clears all recent query history while keeping starred [savedQueries] intact.
  void clearRecent() {
    _recent.clear();
  }

  /// Removes a starred saved query by ID.
  bool deleteSavedQuery(String entryId) {
    final idx = _saved.indexWhere((e) => e.id == entryId);
    if (idx < 0) return false;
    final removed = _saved.removeAt(idx);
    final recentIdx = _recent.indexWhere(
      (e) => e.id == entryId || (e.query == removed.query && e.scopeId == removed.scopeId),
    );
    if (recentIdx >= 0) {
      _recent[recentIdx] = _recent[recentIdx].copyWith(starred: false);
    }
    return true;
  }

  /// Updates the saved scroll/passage position for an entry (in recent and/or saved).
  void updateResultPosition(String entryId, SearchResultPosition position) {
    final rIdx = _recent.indexWhere((e) => e.id == entryId);
    if (rIdx >= 0) _recent[rIdx] = _recent[rIdx].copyWith(resultPosition: position);
    final sIdx = _saved.indexWhere((e) => e.id == entryId);
    if (sIdx >= 0) _saved[sIdx] = _saved[sIdx].copyWith(resultPosition: position);
  }

  /// Resolves the target packs for a persisted [entry], safely handling both
  /// removed packs and a deleted scope (falling back cleanly to readable
  /// installed packs while flagging `scopeDeleted: true`).
  ResolvedQueryTarget resolveQueryTarget(
    SearchQueryEntry entry,
    Iterable<PackInfo> installed, {
    Iterable<String> offeredIds = const [],
    Map<String, bool> lemmasById = const {},
  }) {
    final readable = [
      for (final p in installed)
        if (_isReadablePack(p)) p,
    ];
    if (entry.scopeId == null) {
      return ResolvedQueryTarget(packs: List.unmodifiable(readable));
    }
    final scope = scopeById(entry.scopeId!);
    if (scope == null) {
      return ResolvedQueryTarget(
        packs: List.unmodifiable(readable),
        scopeDeleted: true,
        deletedScopeName: entry.scopeName ?? entry.scopeId,
      );
    }
    final resolved = scope.resolve(installed, offeredIds: offeredIds, lemmasById: lemmasById);
    return ResolvedQueryTarget(packs: resolved.matched, resolvedScope: resolved);
  }

  /// Parses an inline facet expression like `lang:grc,author:Plato,lemmas:yes`
  /// into a temporary [SearchScope] for CLI/MCP one-off scope previews.
  static SearchScope parseInlineExpression(String expression, {String name = 'inline'}) {
    final languages = <String>[];
    final authors = <String>[];
    final licences = <String>[];
    final sources = <String>[];
    final refs = <String>[];
    final editions = <String>[];
    final excluded = <String>[];
    String? titleContains;
    var requireLemmas = false;
    for (final raw in expression.split(';')) {
      final token = raw.trim();
      if (token.isEmpty) continue;
      final sep = token.indexOf(':');
      if (sep <= 0) {
        for (final id in token.split(',')) {
          if (id.trim().isNotEmpty) editions.add(id.trim());
        }
        continue;
      }
      final key = token.substring(0, sep).trim().toLowerCase();
      final val = token.substring(sep + 1).trim();
      if (val.isEmpty) continue;
      final parts = [
        for (final p in val.split(','))
          if (p.trim().isNotEmpty) p.trim(),
      ];
      switch (key) {
        case 'lang' || 'language' || 'languages':
          languages.addAll(parts);
        case 'author' || 'authors':
          authors.addAll(parts);
        case 'licence' || 'license' || 'licences':
          licences.addAll(parts);
        case 'source' || 'sources':
          sources.addAll(parts);
        case 'ref' || 'refs' || 'references':
          refs.addAll(parts);
        case 'title':
          titleContains = val;
        case 'lemmas' || 'require_lemmas':
          requireLemmas = val.toLowerCase() == 'yes' || val.toLowerCase() == 'true';
        case 'id' || 'ids' || 'edition' || 'editions':
          editions.addAll(parts);
        case 'exclude' || 'not':
          excluded.addAll(parts);
      }
    }
    return SearchScope(
      id: SearchScope.slugFor(name),
      name: name,
      editionIds: editions,
      excludedIds: excluded,
      facets: SearchScopeFacets(
        languages: languages,
        authors: authors,
        licences: licences,
        sources: sources,
        referenceKinds: refs,
        titleContains: titleContains,
        requireLemmas: requireLemmas,
      ),
    );
  }

  Map<String, Object?> toJson() => {
    'version': schemaVersion,
    'historyEnabled': _historyEnabled,
    'scopes': [for (final s in _scopes) s.toJson()],
    'recentQueries': [for (final q in _recent) q.toJson()],
    'savedQueries': [for (final q in _saved) q.toJson()],
  };

  void restore(Map<String, Object?>? json) {
    _scopes.clear();
    _recent.clear();
    _saved.clear();
    _historyEnabled = true;
    if (json == null) return;
    _historyEnabled = json['historyEnabled'] != false;
    if (json['scopes'] case final List<Object?> rawScopes) {
      for (final item in rawScopes) {
        if (item is Map<Object?, Object?>) {
          final scope = SearchScope.fromJson(item.cast<String, Object?>());
          if (scope.id.isNotEmpty && scope.name.isNotEmpty) _scopes.add(scope);
        }
      }
    }
    if (json['recentQueries'] case final List<Object?> rawRecent) {
      for (final item in rawRecent) {
        if (item is Map<Object?, Object?>) {
          final entry = SearchQueryEntry.fromJson(item.cast<String, Object?>());
          if (entry.id.isNotEmpty && entry.query.isNotEmpty) _recent.add(entry);
        }
      }
      if (_recent.length > maxRecent) _recent.removeRange(maxRecent, _recent.length);
    }
    if (json['savedQueries'] case final List<Object?> rawSaved) {
      for (final item in rawSaved) {
        if (item is Map<Object?, Object?>) {
          final entry = SearchQueryEntry.fromJson(item.cast<String, Object?>());
          if (entry.id.isNotEmpty && entry.query.isNotEmpty) {
            _saved.add(entry.starred ? entry : entry.copyWith(starred: true));
          }
        }
      }
    }
  }

  String _uniqueScopeId(String name) {
    final base = SearchScope.slugFor(name);
    if (scopeById(base) == null) return base;
    var n = 2;
    while (scopeById('$base-$n') != null) {
      n++;
    }
    return '$base-$n';
  }

  String _nextEntryId() => 'q-${DateTime.now().toUtc().microsecondsSinceEpoch}-${++_seq}';
}

bool _isReadablePack(PackInfo info) =>
    const {'bible', 'plain', 'numbers'}.contains(info.references);

String? _cleanOrNull(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

List<String> _cleanUnique(Iterable<String> items, {bool lower = false}) {
  final out = <String>[];
  final seen = <String>{};
  for (final raw in items) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) continue;
    final val = lower ? trimmed.toLowerCase() : trimmed;
    if (seen.add(val)) out.add(val);
  }
  return List.unmodifiable(out);
}

List<String> _stringList(Object? raw) => [
  if (raw is List<Object?>)
    for (final item in raw)
      if (item is String && item.trim().isNotEmpty) item.trim(),
];
