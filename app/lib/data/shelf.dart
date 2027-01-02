import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute, kIsWeb, mapEquals, setEquals;
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../pages/patristic_links_vm.dart'
    if (dart.library.js_interop) '../pages/patristic_links_web.dart'
    as patristic_links;
import '../words/words.dart';
import 'arabic_letters.dart';
import 'arabic_study.dart';
import 'compact_dictionaries.dart';
import 'build.dart' as build;
import 'diacritics_fonts.dart';
import 'learning_profiles.dart';
import 'mark.dart';
import 'notices.dart';
import 'reading_view.dart';
import 'reading_workspace.dart';
import 'secrets.dart';
import 'sessions.dart';
import 'shelf_notifiers.dart';
import 'local_scans.dart';
import 'storage.dart';
import 'study_preset.dart';

({ParallelSuggestions result, Uint8List? replacement}) _comparePacks(
  (Pack, int, Pack, Uint8List?) job,
) => compareWithMap(job.$1, job.$2, job.$3, job.$4);

typedef AddTo = Future<Uint8List> Function(build.TextJob job, {CancellationToken? cancel});
typedef Linker = Future<Uint8List> Function(
  build.LinkJob job,
  void Function(double) onProgress, {
  CancellationToken? cancel,
});
typedef Downloader = Future<Download> Function(
  String id,
  void Function(int bytes) onBytes, {
  CancellationToken? cancel,
});

/// An installed text as the library lists it.
class ShelfItem {
  ShelfItem(
    this.info,
    this.incipit,
    this.words, {
    required this.lemmas,
    this.abbreviations = false,
  });

  factory ShelfItem.of(Pack pack) => ShelfItem(
    pack.info,
    _incipit(pack),
    pack.tokenCount,
    lemmas: pack.layerNames.contains('lemma'),
    abbreviations: hasAbbreviations(pack),
  );

  factory ShelfItem.fromJson(Json j) => ShelfItem(
    PackInfo.fromJson(j['info'] as Json),
    j['incipit'] as String,
    j['words'] as int,
    lemmas: j['lemmas'] as bool? ?? true,
    abbreviations: j['abbreviations'] as bool? ?? false,
  );

  final PackInfo info;

  /// The opening words. Texts without a title were always listed this way.
  final String incipit;
  final int words;

  /// Whether its words have dictionary forms.
  final bool lemmas;

  /// Whether it is an old Latin print whose abbreviations are not written out.
  final bool abbreviations;

  Json toJson() => {
    'info': info.toJson(),
    'incipit': incipit,
    'words': words,
    'lemmas': lemmas,
    if (abbreviations) 'abbreviations': true,
  };

  static String _incipit(Pack pack) {
    if (!const {'bible', 'plain'}.contains(pack.info.references)) return '';
    for (var p = 0; p < pack.passageCount; p++) {
      final start = pack.start(p), end = pack.end(p);
      final heading = pack.annotationsOf(p).any((a) => a.type == 'head' && a.end == end);
      if (heading || end - start < 2) continue;
      var to = start, words = 0;
      final after = pack.layer('after')!;
      while (to < end && words < 6) {
        if (after.value(to++).isNotEmpty) words++;
      }
      return pack.text(start, to).replaceAll(RegExp(r'[\s,.:;·/׃]+$'), '');
    }
    return '';
  }
}

/// How many parts of a text are ready for the search by meaning.
typedef Prepared = ({int done, int of});

/// Languages for which there are translations or dictionaries.
Map<String, String> get readerLanguages => {
  'de': tr('German'),
  'en': tr('English'),
  'fr': tr('French'),
  'es': tr('Spanish'),
  'it': tr('Italian'),
  'pt': tr('Portuguese'),
  'nl': tr('Dutch'),
};

/// The user's texts and settings.
class Shelf extends ChangeNotifier
    implements
        WritableLibrary,
        SearchScopeLibrary,
        GraphOverlayLibrary,
        SidecarIndexLibrary,
        StudyJobLibrary,
        StandoffAlignmentLibrary,
        CommentaryMapLibrary,
        TransientLibrary,
        ModelLibrary,
        MeaningLibrary,
        MarkingLibrary {
  Shelf(
    this._storage, {
    this._secrets,
    AddTo? addTo,
    Downloader? downloader,
    Linker? linker,
    build.OpenModels? openModels,
    Future<LatinToArabic> Function()? arabicReader,
    int cacheBytes = 96 * 1024 * 1024,
    this.forStore = storeBuild,
  }) : _download = downloader ?? build.downloadPack,
       _link = linker ?? build.linkWords,
       _addTo = addTo ?? build.addTo,
       _openModels = openModels ?? build.openModels,
       _loadArabicReader = arabicReader ?? loadArabicReader,
       _open = PackCache<Future<Pack>>(maxBytes: cacheBytes);

  static const _serviceKeySlot = 'service.api_key';

  @override
  final SidecarStore sidecarStore = MemorySidecarStore();

  @override
  late final StudyJobStore studyJobStore = _StorageStudyJobStore(_storage);

  @override
  late final StandoffAlignmentStore standoffAlignmentStore = _StorageStandoffAlignmentStore(
    _storage,
  );

  @override
  late final CommentaryMapStore commentaryMapStore = _StorageCommentaryMapStore(_storage);

  /// Persists a declarative [CommentaryMapDocument] so any matching work page
  /// can browse bidirectional commentary links and export gaps offline.
  Future<void> importCommentaryMap(CommentaryMapDocument doc) async {
    await commentaryMapStore.writeMap(doc);
    notifyListeners();
  }

  /// Removes a persisted commentary map by [id].
  Future<bool> removeCommentaryMap(String id) async {
    final removed = await commentaryMapStore.deleteMap(id);
    if (removed) notifyListeners();
    return removed;
  }

  /// Lists persisted commentary maps, optionally filtered by [packId],
  /// [workId], or [packIds].
  Future<List<CommentaryMapDocument>> listCommentaryMaps({
    String? packId,
    String? workId,
    Iterable<String> packIds = const [],
  }) => commentaryMapStore.listMaps(packId: packId, workId: workId, packIds: packIds);

  /// Hydrates any persisted stand-off alignment between [source] and [target]
  /// onto both packs in memory. Safe to call repeatedly.
  Future<StandoffAlignment?> hydrateStandoff(
    Pack source,
    Pack target, {
    double sureThreshold = defaultStandoffSureThreshold,
  }) => hydrateStandoffAlignment(this, source, target, sureThreshold: sureThreshold);

  /// Opens any available alignment for an explicitly selected pair.
  Future<void> prepareStandoff(Pack source, Pack target) async {
    if (StandoffAlignment.of(source, target) != null) return;
    final a = source.info.id, b = target.info.id;
    final saved = await standoffAlignmentStore.readAlignment(a, b);
    if (saved != null) {
      // A revision mismatch must never turn a local edit into a cache miss.
      StandoffAlignment.register(source, target, saved);
      return;
    }
    if (offlineOnly ||
        standTogether(source, target) ||
        explains(source.info, target.info) ||
        explains(target.info, source.info)) {
      return;
    }
    try {
      // Only time out the read. A timed-out Future keeps running, so do not
      // let it write to the shelf after the reader has offered local matching.
      final fetched = await _fetchPublishedPair(a, b).timeout(const Duration(seconds: 8));
      if (fetched == null || offlineOnly) return;
      final local = await standoffAlignmentStore.readAlignment(a, b);
      if (local != null) {
        StandoffAlignment.register(source, target, local);
        return;
      }
      if (offlineOnly || !StandoffAlignment.register(source, target, fetched.doc)) return;
      await standoffAlignmentStore.writeAlignment(fetched.doc);
      notifyListeners();
    } on Exception {
      // The reader can still offer local matching when a published pair is unavailable.
    } on StateError {
      // Offline mode may have changed while opening the edition.
    }
  }

  /// Persists a stand-off [AlignmentExchangeDocument] and immediately hydrates
  /// it onto live cached [Pack] instances if both editions are open.
  Future<bool> importStandoffAlignment(
    AlignmentExchangeDocument doc, {
    double sureThreshold = defaultStandoffSureThreshold,
  }) async {
    await standoffAlignmentStore.writeAlignment(doc);
    final src = _lately[doc.provenance.sourceEditionId]?.target;
    final tgt = _lately[doc.provenance.targetEditionId]?.target;
    final hydrated = src != null && tgt != null
        ? StandoffAlignment.register(src, tgt, doc, sureThreshold: sureThreshold)
        : false;
    notifyListeners();
    return hydrated;
  }

  /// Removes a persisted stand-off alignment for ([editionA], [editionB]) and
  /// unregisters it from live cached [Pack] instances if open.
  Future<bool> removeStandoffAlignment(String editionA, String editionB) async {
    final removed = await standoffAlignmentStore.deleteAlignment(editionA, editionB);
    final a = _lately[editionA]?.target;
    final b = _lately[editionB]?.target;
    if (a != null && b != null) {
      StandoffAlignment.unregister(a, b);
    }
    notifyListeners();
    return removed;
  }

  /// Lists all persisted stand-off alignments, optionally filtered to
  /// [editionId].
  Future<List<AlignmentExchangeDocument>> listStandoffAlignments({String? editionId}) =>
      standoffAlignmentStore.listAlignments(editionId: editionId);

  RemoteStandoffAlignmentIndex? _remoteStandoffIndex;

  /// Loads and caches the pinned remote stand-off alignment catalog index from
  /// `cstr/crispfolio-sources` (`PAIR-05B`). Returns `null` in [offlineOnly] mode.
  Future<RemoteStandoffAlignmentIndex?> loadRemoteStandoffCatalog({
    bool forceRefresh = false,
  }) async {
    if (offlineOnly) return null;
    if (!forceRefresh && _remoteStandoffIndex != null) {
      return _remoteStandoffIndex;
    }
    final index = await fetchRemoteStandoffIndex(
      client: standoffRemoteClientOverride,
      baseUri: standoffRemoteBaseUriOverride,
    );
    _remoteStandoffIndex = index;
    return index;
  }

  /// Looks up a published, digest-pinned stand-off alignment for ([editionA],
  /// [editionB]) in either order. Returns `null` when [offlineOnly] or absent.
  Future<RemoteStandoffAlignmentEntry?> findPublishedStandoffAlignment(
    String editionA,
    String editionB,
  ) async {
    final index = await loadRemoteStandoffCatalog();
    return index?.findForPair(editionA, editionB);
  }

  /// Explicitly downloads, SHA-256-verifies, persists, and hydrates a published
  /// stand-off alignment for ([editionA], [editionB]) from
  /// `cstr/crispfolio-sources`.
  Future<({RemoteStandoffAlignmentEntry entry, bool hydrated})?> downloadPublishedStandoffAlignment(
    String editionA,
    String editionB, {
    double sureThreshold = defaultStandoffSureThreshold,
  }) async {
    if (offlineOnly) {
      throw StateError('Cannot download published stand-off alignments in offline mode.');
    }
    final fetched = await _fetchPublishedPair(editionA, editionB);
    if (fetched == null || offlineOnly) return null;
    final hydrated = await importStandoffAlignment(fetched.doc, sureThreshold: sureThreshold);
    return (entry: fetched.entry, hydrated: hydrated);
  }

  Future<({RemoteStandoffAlignmentEntry entry, AlignmentExchangeDocument doc})?>
  _fetchPublishedPair(String editionA, String editionB) async {
    final entry = await findPublishedStandoffAlignment(editionA, editionB);
    if (entry == null || offlineOnly) return null;
    final doc = await fetchRemoteStandoffAlignment(
      entry,
      client: standoffRemoteClientOverride,
      baseUri: standoffRemoteBaseUriOverride,
    );
    return (entry: entry, doc: doc);
  }

  /// Whether nothing may be installed that app stores do not allow.
  final bool forStore;

  final Storage _storage;
  late final arabicStudy = ArabicStudy(
    CompactDictionaries(_storage, isOfflineOnly: () => offlineOnly),
  );
  late final scans = LocalScans(_storage);

  late final _study = LearningProfiles(_storage, notifyListeners);
  LearningProfiles get study => _study;
  LearningProfile? get learningProfile => _study.learningProfile;
  List<String> get learningProfiles => _study.learningProfiles;
  String get activeLearner => _study.activeLearner;
  bool get learningOverlay => _study.learningOverlay;
  Future<LearningProfile> openLearningProfile() => _study.openLearningProfile();
  Future<void> selectLearner(String name) => _study.selectLearner(name);
  Future<void> updateLearningProfile(void Function(LearningProfile) edit) =>
      _study.updateLearningProfile(edit);
  Future<void> replaceLearningProfile(LearningProfile profile) =>
      _study.replaceLearningProfile(profile);
  Future<void> toggleLearningOverlay() => _study.toggleLearningOverlay();

  final SecretStore? _secrets;
  final Downloader _download;
  final Linker _link;
  final AddTo _addTo;
  final build.OpenModels _openModels;
  final Future<LatinToArabic> Function() _loadArabicReader;
  build.ModelStore? _openedModels;
  build.ModelStore get _models => _openedModels ??= _openModels(_storage);
  final PackCache<Future<Pack>> _open;
  final _opening = <String, Future<Pack>>{};

  /// Reads under way for [openTransient], and packs that something still uses.
  final _reading = <String, Future<Pack>>{};
  final _lately = <String, WeakReference<Pack>>{};
  Future<void> _serviceWrite = Future<void>.value();

  /// Whether service API keys are stored in platform secure storage instead of
  /// `service.json`. Not if it has refused one.
  bool get usesSecureKeyStorage => _secrets != null && !_secretsRefused;
  bool _secretsRefused = false;

  /// Puts [key] into the secure storage, or takes it out if it is empty.
  /// Returns whether it is safe there, so that no file needs to have it.
  Future<bool> _keepSecret(SecretStore secrets, String key) async {
    try {
      key.isEmpty
          ? await secrets.delete(_serviceKeySlot)
          : await secrets.write(_serviceKeySlot, key);
      _secretsRefused = false;
    } on Exception {
      _secretsRefused = true;
    }
    return !_secretsRefused;
  }

  List<ShelfItem> items = [];

  /// What the app has to say about its work.
  final notices = Notices();

  /// Scoped notifier for app-level [theme] and UI language only.
  late final appearance = AppearanceNotifier(theme, activeLanguage);

  /// Scoped notifier for installed texts and models.
  final library = LibraryNotifier();

  /// Scoped notifier for bookmarks and notes.
  final marksNotifier = MarksNotifier();

  /// Persistent reading/study sessions, favorite assets, and managed download queue.
  late final SessionStore sessions = SessionStore(
    persist: (json) => _save('sessions.json', json),
    hasAsset: has,
    installEntry: (entry, {cancel}) => install(entry, cancel: cancel),
    cancelActive: cancelDownload,
  );

  /// Per-task progress notifiers that never trigger full [Shelf] rebuilds.
  final progress = TaskProgressNotifier();

  /// Persisted scholarly terminology review overrides (`SCH-03`), keyed by
  /// `conceptId|editionId|ref|matchedForm`.
  final Map<String, TermReviewStatus> terminologyReviews = {};

  /// User-authored multilingual philosophical concepts persisted locally (`SCH-03`).
  final List<TermConcept> customTerms = [];
  TerminologyConcordance? _terminology;
  bool _terminologyHasBuiltins = false;

  /// Active terminology concordance combining built-in and custom concepts.
  TerminologyConcordance get terminology {
    if (_terminology == null || (!_terminologyHasBuiltins && terminologyLoaded)) {
      _terminologyHasBuiltins = terminologyLoaded;
      _terminology = TerminologyConcordance(concepts: [...pilotPhilosophicalTerms, ...customTerms]);
    }
    return _terminology!;
  }

  /// Ensures the deferred built-in terminology registry is loaded on web and
  /// notifies listeners once available.
  Future<void> ensureTerminologyReady() async {
    if (terminologyLoaded) return;
    await ensureTerminologyLoaded();
    _terminology = null;
    notifyListeners();
  }

  Future<void> _saveTerminology() => _save('terminology.json', {
    'reviews': {for (final e in terminologyReviews.entries) e.key: e.value.name},
    'customTerms': [for (final c in customTerms) c.toJson()],
  });

  /// Records or clears a scholarly review status for a terminology attestation.
  Future<void> setTerminologyReview(String key, TermReviewStatus? status) async {
    if (status == null) {
      terminologyReviews.remove(key);
    } else {
      terminologyReviews[key] = status;
    }
    notifyListeners();
    await _saveTerminology();
  }

  /// Adds or updates a user-authored philosophical concept and persists it locally.
  Future<void> addCustomTerm(TermConcept concept) async {
    customTerms.removeWhere((c) => c.id == concept.id);
    customTerms.add(concept);
    _terminology = null;
    notifyListeners();
    await _saveTerminology();
  }

  /// Removes a user-authored philosophical concept by [id] and persists the change.
  Future<void> removeCustomTerm(String id) async {
    customTerms.removeWhere((c) => c.id == id);
    _terminology = null;
    notifyListeners();
    await _saveTerminology();
  }

  /// Named reusable search scopes and local query history (`CAT-07`).
  /// Persisted locally in `search_scopes.json`, separate from reading workspaces.
  @override
  final SearchScopeStore searchScopes = SearchScopeStore();

  @override
  Future<void> saveSearchScopes() => _save('search_scopes.json', searchScopes.toJson());

  Future<SearchScope> upsertSearchScope(SearchScope scope) async {
    final saved = searchScopes.upsertScope(scope);
    notifyListeners();
    await saveSearchScopes();
    return saved;
  }

  Future<void> deleteSearchScope(String id) async {
    if (!searchScopes.deleteScope(id)) return;
    notifyListeners();
    await saveSearchScopes();
  }

  Future<SearchQueryEntry?> recordSearchQuery({
    required String query,
    String? scopeId,
    String? scopeName,
    Iterable<String> layers = const [],
    Map<String, Object?> normalization = const {},
    SearchResultPosition? resultPosition,
    int? lastMatchCount,
  }) async {
    final entry = searchScopes.recordQuery(
      query: query,
      scopeId: scopeId,
      scopeName: scopeName,
      layers: layers,
      normalization: normalization,
      resultPosition: resultPosition,
      lastMatchCount: lastMatchCount,
    );
    if (entry == null) return null;
    notifyListeners();
    await saveSearchScopes();
    return entry;
  }

  Future<void> toggleStarredQuery(String entryId, {String? label}) async {
    searchScopes.toggleStar(entryId, label: label);
    notifyListeners();
    await saveSearchScopes();
  }

  Future<void> saveStarredSearchQuery({
    required String query,
    String? scopeId,
    String? scopeName,
    Iterable<String> layers = const [],
    Map<String, Object?> normalization = const {},
    String? label,
    int? lastMatchCount,
  }) async {
    searchScopes.saveStarredQuery(
      query: query,
      scopeId: scopeId,
      scopeName: scopeName,
      layers: layers,
      normalization: normalization,
      label: label,
      lastMatchCount: lastMatchCount,
    );
    notifyListeners();
    await saveSearchScopes();
  }

  Future<void> dismissRecentSearchQuery(String entryId) async {
    if (!searchScopes.dismissRecent(entryId)) return;
    notifyListeners();
    await saveSearchScopes();
  }

  Future<void> clearRecentSearchQueries() async {
    searchScopes.clearRecent();
    notifyListeners();
    await saveSearchScopes();
  }

  Future<void> deleteSavedSearchQuery(String entryId) async {
    if (!searchScopes.deleteSavedQuery(entryId)) return;
    notifyListeners();
    await saveSearchScopes();
  }

  Future<void> setSearchHistoryEnabled(bool enabled) async {
    searchScopes.setHistoryEnabled(enabled);
    notifyListeners();
    await saveSearchScopes();
  }

  /// Bytes received so far, for texts being downloaded.
  final downloads = <String, int>{};

  ThemeMode theme = ThemeMode.system;
  double textSize = 19;
  double resultTextSize = 16;
  double panelWidth = 400;

  /// Last place read, by text.
  Map<String, String> places = {};
  List<String> recentTexts = [];

  // The key is the source language. A Greek order must not affect
  // translations or preferences for the other study languages.
  final dictionaryOrders = <String, List<String>>{};
  List<PackInfo> orderedDictionaries(PackInfo book, Iterable<PackInfo> dictionaries) {
    final language = book.language.split('-').first;
    final manual = dictionaryOrders[language] ?? const <String>[];
    final historical =
        studyPreset == StudyPreset.historical ||
        const {'la', 'grc', 'hbo', 'arc', 'syc', 'jrb', 'gmh', 'goh', 'ota'}.contains(language) ||
        book.references == 'bible' ||
        book.references == 'quran' ||
        book.id == 'munqidh';
    final list = dictionaries.toList();
    int priority(PackInfo p) {
      final at = manual.indexOf(p.id);
      if (at >= 0) return at;
      final base = manual.length;
      if (preferredSources.contains(p.id)) return base;
      final edition = lookupHistoricalDictionary(p.id);
      final target = edition?.targetLanguage;
      final reader = target == null ? -1 : readers.indexOf(target);
      final historicalMatch =
          edition != null ||
          const {'lane-ar', 'lisan-ar', 'qamus-ar', 'qamus-ilc-pilot'}.contains(p.id);
      return base +
          1 +
          (historical && !historicalMatch ? readers.length + 2 : 0) +
          (reader < 0 ? readers.length : reader);
    }

    final rank = {for (final p in list) p.id: priority(p)};
    list.sort((a, b) {
      final byRank = rank[a.id]!.compareTo(rank[b.id]!);
      if (byRank != 0) return byRank;
      if (a.id == 'lane-ar' || b.id == 'lane-ar') {
        return a.id == b.id
            ? 0
            : a.id == 'lane-ar'
            ? -1
            : 1;
      }
      final name = a.title.compareTo(b.title);
      return name == 0 ? a.id.compareTo(b.id) : name;
    });
    return list;
  }

  Set<String> preferredSources = {};
  Map<String, String> studyTasks = {};

  StudyPreset studyPreset = StudyPreset.automatic;
  final studyLayouts = <String, Map<String, String>>{};
  // The detail pane is replaced when moving between passage and word study.
  // Remember one explicit prediction, without retaining its book or saving
  // any text to settings. Pasted input never enters this cache.
  ({
    WeakReference<Pack> book,
    int passage,
    Json result,
    Map<int, String> hints,
    List<Json>? display,
  })?
  _arabicPrediction;

  // Keep the original JSON and its neural POS separate from edition evidence.
  List<Json>? arabicDisplayTokens(Json? result) {
    final last = _arabicPrediction;
    return last != null && identical(last.result, result) ? last.display : null;
  }

  String? liveArabicReading(Pack book, int passage, int token) {
    final last = _arabicPrediction;
    if (last == null ||
        !identical(last.book.target, book) ||
        last.passage != passage ||
        last.result['model'] != passageModel('ar')?.id ||
        !installedModels.contains(last.result['model'])) {
      return null;
    }
    return last.hints[token];
  }

  Json? arabicPrediction(Pack book, int passage, String model) {
    final last = _arabicPrediction;
    if (last == null ||
        !identical(last.book.target, book) ||
        last.passage != passage ||
        last.result['model'] != model ||
        !installedModels.contains(model)) {
      return null;
    }
    return last.result;
  }

  void rememberArabicPrediction(
    Pack book,
    int passage,
    Json? result, {
    ArabicNlpSentence? sentence,
  }) {
    if (result != null) {
      List<Json>? display;
      final hints = arabicEditionSuggestions(
        book,
        passage,
        sentence?.forEdition(book, passage, result) ?? result,
        onReading: (i, reading, rule) {
          final tokens = (result['tokens'] as List).cast<Json>();
          if (tokens[i]['selected'] case final int selected when selected >= 0) return;
          final view = {
            ...tokens[i],
            'analyses': [reading],
            'selected': 0,
            'classical_rule': rule,
          };
          if (arabicNlpMorphology(view)?.stemHint == null) return;
          (display ??= tokens.toList())[i] = view;
        },
      );
      final refresh = hints.isNotEmpty || (_arabicPrediction?.hints.isNotEmpty ?? false);
      _arabicPrediction = (
        book: WeakReference(book),
        passage: passage,
        result: result,
        hints: hints,
        display: display,
      );
      if (refresh) notifyListeners();
    } else if (identical(_arabicPrediction?.book.target, book) &&
        _arabicPrediction?.passage == passage) {
      final refresh = _arabicPrediction!.hints.isNotEmpty;
      _arabicPrediction = null;
      if (refresh) notifyListeners();
    }
  }

  final _nlpSelections = <String, String>{};

  CrispNlpModel? passageModel(String language) {
    final fallback = crispNlpFor(language);
    final choice = _nlpSelections[fallback?.language];
    if (choice == null) return fallback;
    return crispNlpOptions(language).where((m) => m.id == choice).firstOrNull ?? fallback;
  }

  Future<void> selectPassageModel(CrispNlpModel model) async {
    if (!crispNlpOptions(model.language).contains(model)) return;
    if (model.language == 'ar' && _arabicPrediction?.result['model'] != model.id) {
      _arabicPrediction = null;
    }
    _nlpSelections[model.language] = model.id;
    await saveSettings();
  }

  Future<void> rememberStudyTask(String id, String task) async {
    if (!has(id) || studyTasks[id] == task) return;
    if (task == 'all') {
      studyTasks.remove(id);
    } else {
      studyTasks[id] = task;
    }
    await saveSettings(quiet: true);
  }

  Future<void> togglePreferred(String id) async {
    if (!has(id)) return;
    if (!preferredSources.remove(id)) preferredSources.add(id);
    await saveSettings();
  }

  void recordReading(String id) {
    final item = itemById(id);
    if (recentTexts.firstOrNull == id ||
        item == null ||
        !const {'plain', 'bible'}.contains(item.info.references)) {
      return;
    }
    recentTexts = [id, ...recentTexts.where((other) => other != id && has(other)).take(4)];
    unawaited(saveSettings());
  }

  /// The text shown beside another one.
  Map<String, String> beside = {};

  /// Quran home preferences. A null parallel follows language and study
  /// preferences. An empty string explicitly selects single-edition reading.
  String? quranReading, quranParallel;
  final parallelHistory = ParallelHistory();

  Future<ParallelSuggestions> comparePassages(Pack a, int passage, Pack b) async {
    final name = parallelMapName(a.info.id, b.info.id);
    Uint8List? cached;
    try {
      cached = await _storage.read(name);
    } catch (_) {
      // Cache access is optional, including on read-only storage.
    }
    final job = (a, passage, b, cached);
    final match = a.tokenCount + b.tokenCount < 2000
        ? _comparePacks(job)
        : await compute(_comparePacks, job);
    if (match.replacement case final bytes?) {
      try {
        await _storage.write(name, bytes);
      } catch (_) {
        // A storage quota must not hide an available comparison.
      }
    }
    return match.result;
  }

  /// Refine one bounded window, reusing checked model and edition bytes.
  /// Derived proposals live in disposable local storage, not in either pack.
  Future<ParallelRefinement?> refineParallel(
    Pack a,
    int passage,
    Pack b, {
    MeaningSearchModel? model,
  }) async {
    final window = refinementWindow(a, passage, b);
    if (window == null) return null;
    final key = refinementModelKey(model);
    final name = '${parallelMapName(a.info.id, b.info.id)}.refined';
    final entry = key == null ? null : refinementMapName(a, b, window, key);
    Future<Map<String, String>> cached() async {
      try {
        final bytes = await _storage.read(name);
        if (bytes != null && bytes.length <= 4 * 1024 * 1024) {
          final data = jsonDecode(utf8.decode(bytes));
          if (data is Map<String, dynamic>) {
            return {
              for (final e in data.entries)
                if (e.value is String) e.key: e.value as String,
            };
          }
        }
      } catch (_) {
        // Old, unavailable or damaged derived cache.
      }
      return {};
    }

    if (entry != null) {
      final data = await cached();
      if (data[entry] case final encoded?) {
        try {
          final found = ParallelRefinement.decode(a, b, window, key!, base64Decode(encoded));
          if (found != null) return found;
        } on FormatException {
          // Recompute damaged entries.
        }
      }
    }
    final result = await ParallelRefinement.build(
      a,
      b,
      window,
      model: model,
      encoder: model == null ? null : await encoder(model),
    );
    final bytes = entry == null ? null : result.encode(a, b);
    if (entry != null && bytes != null) {
      try {
        final data = await cached();
        data.remove(entry);
        data[entry] = base64Encode(bytes);
        while (data.length > 64) {
          data.remove(data.keys.first);
        }
        final encoded = Uint8List.fromList(utf8.encode(jsonEncode(data)));
        if (encoded.length <= 4 * 1024 * 1024) await _storage.write(name, encoded);
      } catch (_) {
        // Storage is optional.
      }
    }
    return result;
  }

  Future<void> forgetComparison(String a, String b) async {
    parallelHistory.forget(a, b);
    for (final name in [
      parallelMapName(a, b),
      parallelMapName(b, a),
      '${parallelMapName(a, b)}.refined',
      '${parallelMapName(b, a)}.refined',
    ]) {
      try {
        await _storage.delete(name);
      } catch (_) {
        // Disposable files must not prevent edition removal.
      }
    }
  }

  final workspaces = <ReadingWorkspace>[];

  Future<void> saveWorkspace(ReadingWorkspace item) {
    workspaces.removeWhere((w) => w.source == item.source && w.name == item.name);
    workspaces.insert(0, item);
    return saveSettings(quiet: true);
  }

  Future<void> deleteWorkspace(ReadingWorkspace item) {
    workspaces.remove(item);
    return saveSettings();
  }

  // Only hashes live here. The actual links are layers on installed packs.
  final _alignmentCache = <(String, String), (String, String, String)>{};

  /// How each text is shown, where the reader has chosen.
  Map<String, ReadingView> views = {};

  /// Whether sentences that belong together stand together, or whole passages.
  bool bySentence = true;

  /// Whether the words of a text and the translation beside it are linked
  /// without asking, where that is soon done.
  bool linkAlone = true;

  /// Places the reader marked, text by text and in the order of each text.
  List<Mark> marks = [];
  List<Mark>? _indexedMarks;
  Map<(String, String), Mark> _marksIndex = const {};

  Mark? markAt(String text, String ref) {
    if (!identical(_indexedMarks, marks)) {
      _indexedMarks = marks;
      _marksIndex = {for (final m in marks) (m.text, m.ref): m};
    }
    return _marksIndex[(text, ref)];
  }

  /// Adds [mark], or puts it in place of the one there.
  Future<void> setMark(Mark mark) async {
    final others = marks.where((m) => m.text != mark.text || m.ref != mark.ref).toList();
    final pack = has(mark.text) ? await open(mark.text) : null;
    final count = pack?.passageCount ?? 0;
    int pos(String ref) => pack == null ? count : (pack.find(ref).firstOrNull ?? count);
    final same = [...others.where((m) => m.text == mark.text), mark]
      ..sort((a, b) => pos(a.ref).compareTo(pos(b.ref)));
    marks = [...others.where((m) => m.text != mark.text), ...same];
    await _saveMarks();
  }

  Future<void> removeMark(String text, String ref) {
    marks = marks.where((m) => m.text != text || m.ref != ref).toList();
    return _saveMarks();
  }

  /// Merges [backup] into the current bookmarks, notes, reading places, and
  /// chosen readings without discarding existing ones.
  Future<({int added, int updated, int places, int readings})> importMarksBackup(
    MarksBackup backup,
  ) async {
    final byKey = <(String, String), Mark>{for (final m in marks) (m.text, m.ref): m};
    var added = 0, updated = 0;
    final touchedTexts = <String>{};
    for (final incoming in await _marksHere(backup.marks)) {
      final key = (incoming.text, incoming.ref);
      final existing = byKey[key];
      if (existing == null) {
        byKey[key] = incoming;
        added++;
        touchedTexts.add(incoming.text);
      } else if (incoming.note.isNotEmpty && existing.note != incoming.note) {
        final mergedNote = existing.note.isEmpty
            ? incoming.note
            : existing.note.contains(incoming.note)
            ? existing.note
            : '${existing.note}\n\n${incoming.note}';
        if (mergedNote != existing.note) {
          byKey[key] = Mark(
            text: existing.text,
            title: existing.title,
            references: existing.references,
            ref: existing.ref,
            words: existing.words,
            note: mergedNote,
          );
          updated++;
        }
      }
    }
    var restoredPlaces = 0;
    for (final MapEntry(:key, :value) in backup.places.entries) {
      if (!places.containsKey(key)) {
        places[key] = value;
        restoredPlaces++;
      }
    }
    if (added > 0 || updated > 0) {
      final byText = <String, List<Mark>>{};
      for (final m in byKey.values) {
        (byText[m.text] ??= []).add(m);
      }
      for (final textId in touchedTexts) {
        if (!has(textId)) continue;
        final pack = await open(textId);
        final count = pack.passageCount;
        int pos(String ref) => pack.find(ref).firstOrNull ?? count;
        byText[textId]!.sort((a, b) => pos(a.ref).compareTo(pos(b.ref)));
      }
      marks = [for (final list in byText.values) ...list];
      await _saveMarks();
    }
    if (restoredPlaces > 0) {
      await saveSettings(quiet: added > 0 || updated > 0);
    }
    return (
      added: added,
      updated: updated,
      places: restoredPlaces,
      readings: await _importChoices(backup.choices),
    );
  }

  /// [marks] of several texts, at the places that their passages have in the texts here.
  Future<List<Mark>> _marksHere(List<Mark> marks) async {
    final byText = <String, List<Mark>>{};
    for (final m in marks) {
      (byText[m.text] ??= []).add(m);
    }
    return [
      for (final MapEntry(key: id, value: list) in byText.entries)
        ...has(id) ? marksIn(await open(id), list) : list,
    ];
  }

  /// Adds the readings of [incoming] for words where none was chosen here, also
  /// in the texts that are marked already. Returns how many.
  Future<int> _importChoices(Choices incoming) async {
    var added = 0;
    for (final MapEntry(key: id, value: list) in incoming.entries) {
      String word(Object? choice) => jsonEncode((choice! as List).take(3).toList());
      final own = choices[id] ?? const [], known = own.map(word).toSet();
      final more = [
        for (final c in list)
          if (known.add(word(c))) c,
      ];
      if (more.isEmpty) continue;
      added += more.length;
      choices[id] = [...own, ...more];
      if (!has(id) || !hasAddedMarks((await open(id)).info)) continue;
      final cancel = CancellationToken();
      await _inTurn(id, cancel, () => _change(id, cancel, (text) => _putBack(id, text, cancel)));
    }
    if (added > 0) await _save('choices.json', choices);
    return added;
  }

  /// [text] with the readings that were chosen in it before.
  Future<Uint8List> _putBack(String id, Uint8List text, CancellationToken cancel) => _addTo((
    add: build.Addition.choices,
    text: text,
    sources: [utf8.encode(jsonEncode(choices[id]))],
    read: null,
  ), cancel: cancel);

  Future<void> _saveMarks() {
    marksNotifier.notify();
    notifyListeners();
    return _save('marks.json', {
      'marks': [for (final m in marks) m.toJson()],
    });
  }

  /// The language of the app if the user chose one, or null as on the device.
  String? language;

  /// Languages the user reads, the best first, for translations and dictionaries.
  List<String> readers = readersOf(WidgetsBinding.instance.platformDispatcher.locales);

  static List<String> readersOf(Iterable<Locale> locales) => {
    for (final l in locales)
      if (readerLanguages.containsKey(l.languageCode)) l.languageCode,
    'en',
  }.toList();

  /// Additions being worked out, by text, with the share that is done, if that
  /// is known.
  final adding = <(String, AidKind), double?>{};

  /// What stands below each word there, besides the translation.
  bool showTransliteration = true;
  bool showLemmas = false, showMorphology = false, showSyntax = false;
  bool showJudaeoArabicScript = false;
  final glossEditions = <String>{};

  /// Whether words are shown with the points or accents that were added.
  bool showPoints = true;

  /// Whether Arabic words are shown with their final case and mood vowels.
  ({double mt, double al}) scoreLimits = (mt: .5, al: .5);
  bool scoreColors = false;
  bool scoreLabels = false;
  bool showCaseEndings = true;

  /// The letters in which Arabic is shown.
  ArabicLetters arabicLetters = ArabicLetters.plain;

  /// Chooses the letters for Arabic and loads their font (bundled or on-demand).
  Future<void> showArabicIn(
    ArabicLetters letters, {
    Future<Uint8List> Function(String url)? fetch,
    Future<void> Function(String family, Uint8List bytes)? register,
    String? expectedSha256,
  }) async {
    final previous = arabicLetters;
    arabicLetters = letters;
    await saveSettings();
    try {
      if (letters.fileName != null && letters.downloadUrl != null) {
        await notices.during(
          tr('Loading font: {0}', [letters.family]),
          DiacriticsFontLoader.ensureLoaded(
            family: letters.family,
            version: letters.version!,
            fileName: letters.fileName!,
            downloadUrl: letters.downloadUrl!,
            storage: _storage,
            expectedSha256: expectedSha256 ?? (fetch == null ? letters.sha256 : null),
            fetch: fetch ?? _offlineFontGuard,
            register: register,
          ),
        );
      } else {
        await letters.load();
      }
      if (!_disposed) notifyListeners();
    } catch (error) {
      notices.say(explain(error), kind: NoticeKind.error);
      if (arabicLetters == letters) {
        arabicLetters = previous;
        await saveSettings();
      }
    }
  }

  /// The letters in which Hebrew and Aramaic texts are shown.
  HebrewLetters hebrewLetters = HebrewLetters.plain;

  /// OpenType stylistic-set options for `Niqqud Noto`:
  /// - [hebrewNoDagesh] (`ss01`): vowels & shin/sin dots only
  /// - [hebrewKnownOnly] (`ss03`): known lexicon words only
  /// - [hebrewBareYhwh] (`ss04`): leave the Tetragrammaton bare
  /// - [hebrewDotsOnly] (`ss05`): dagesh, mappiq & shin/sin dots only
  /// - [hebrewMishnah] (`ss06`): the Mishnah as in the Kaufmann manuscript
  bool hebrewNoDagesh = false,
      hebrewKnownOnly = false,
      hebrewBareYhwh = false,
      hebrewDotsOnly = false,
      hebrewMishnah = false;

  /// Chooses the font for Hebrew texts and loads it on demand (cached locally).
  Future<void> showHebrewIn(
    HebrewLetters letters, {
    Future<Uint8List> Function(String url)? fetch,
    Future<void> Function(String family, Uint8List bytes)? register,
    String? expectedSha256,
  }) async {
    final previous = hebrewLetters;
    hebrewLetters = letters;
    await saveSettings();
    if (letters.fileName == null || letters.downloadUrl == null) return;
    try {
      await notices.during(
        tr('Loading font: {0}', [letters.family]),
        DiacriticsFontLoader.ensureLoaded(
          family: letters.family,
          version: letters.version!,
          fileName: letters.fileName!,
          downloadUrl: letters.downloadUrl!,
          storage: _storage,
          expectedSha256: expectedSha256 ?? (fetch == null ? letters.sha256 : null),
          fetch: fetch ?? _offlineFontGuard,
          register: register,
        ),
      );
      if (!_disposed) notifyListeners();
    } catch (error) {
      notices.say(explain(error), kind: NoticeKind.error);
      if (hebrewLetters == letters) {
        hebrewLetters = previous;
        await saveSettings();
      }
    }
  }

  /// The letters in which Ancient Greek texts are shown.
  GreekLetters greekLetters = GreekLetters.plain;

  /// OpenType stylistic-set options for `Polytonic Gentium`:
  /// - [greekBreathingsOnly] (`ss02`): breathings & iota subscript only
  /// - [greekAcuteOnly] (`ss06`): acute in place of every grave
  /// - [greekBareOnly] (`ss08`): words with accents stay as they are
  bool greekBreathingsOnly = false, greekAcuteOnly = false, greekBareOnly = false;

  /// Chooses the font for Ancient Greek texts and loads it on demand (cached
  /// locally).
  Future<void> showGreekIn(
    GreekLetters letters, {
    Future<Uint8List> Function(String url)? fetch,
    Future<void> Function(String family, Uint8List bytes)? register,
    String? expectedSha256,
  }) async {
    final previous = greekLetters;
    greekLetters = letters;
    await saveSettings();
    if (letters.fileName == null || letters.downloadUrl == null) return;
    try {
      await notices.during(
        tr('Loading font: {0}', [letters.family]),
        DiacriticsFontLoader.ensureLoaded(
          family: letters.family,
          version: letters.version!,
          fileName: letters.fileName!,
          downloadUrl: letters.downloadUrl!,
          storage: _storage,
          expectedSha256: expectedSha256 ?? (fetch == null ? letters.sha256 : null),
          fetch: fetch ?? _offlineFontGuard,
          register: register,
        ),
      );
      if (!_disposed) notifyListeners();
    } catch (error) {
      notices.say(explain(error), kind: NoticeKind.error);
      if (greekLetters == letters) {
        greekLetters = previous;
        await saveSettings();
      }
    }
  }

  bool _disposed = false;

  /// Whether Latin letters become Arabic in fields for words of any language.
  bool typesArabic = false;

  /// Whether all outbound network downloads and remote requests are blocked
  /// (`PARITY-08`). Locally installed packs, cached fonts, and local imports
  /// remain fully usable.
  bool offlineOnly = false;

  Future<Uint8List> Function(String url)? get _offlineFontGuard => offlineOnly
      ? (_) => Future<Uint8List>.error(UserError(tr('Offline-only mode is enabled')))
      : null;

  /// Enables or disables offline-only mode and persists the preference.
  Future<void> setOfflineOnly(bool value) async {
    if (offlineOnly == value) return;
    offlineOnly = value;
    await saveSettings();
  }

  Future<LatinToArabic>? _arabicReader;

  /// Reads Arabic typed in Latin letters. Loaded when it is first needed.
  Future<LatinToArabic> get arabicReader =>
      _arabicReader ??= _loadArabicReader().catchError((Object error, StackTrace stack) {
        _arabicReader = null;
        Error.throwWithStackTrace(error, stack);
      });

  /// Whether texts with an expanded/normalised edition layer show that layer
  /// instead of the strictly diplomatic transcription.
  bool showEdition = true;

  /// Whether the columns and leaves of a print or a manuscript are shown within the text.
  bool showPlaces = true;

  /// Whether registered philosophical terms are underlined inline in the reader.
  bool showTerms = false;

  /// Whether the sentence of a word is shown as a tree.
  bool showSentence = false;

  @override
  Set<String> installedModels = {};
  Set<String> storedModels = {};

  /// How much is done, for models being downloaded.
  final modelDownloads = <String, double>{};

  /// What language models are told besides the text: a line for each word, such
  /// as "deus = Gott", and wishes.
  String glossary = '', wishes = '';

  /// Optional CrispFolio server endpoints (e.g. `https://folio.crispstro.be/api/contributions`,
  /// `https://folio.crispstro.be/api/ocr`, and `https://folio.crispstro.be/api/iiif-proxy`)
  /// for uploading translations/OCR, server-side OCR, and CORS-safe IIIF scans.
  /// Empty means local/BYOK mode.
  String hubEndpoint = '', ocrEndpoint = '', iiifProxyEndpoint = '';

  /// Local CrispEmbed GGUF paths for on-device OCR/HTR (desktop & mobile).
  String htrLayoutPath = '', htrComparePath = '';
  String? get ocrFolder => _storage.folder;
  String htrSegmenterPath = '', htrRecognizerPath = '';
  HtrRecognizerKind htrKind = HtrRecognizerKind.auto;

  /// Models for the two-pass LLM OCR pipeline (uses [service] for address/key).
  String llmOcrModel = defaultLlmOcrModel;
  String llmReviewModel = defaultLlmReviewModel;

  /// Whether on-device CrispEmbed OCR is available on this platform.
  bool get supportsLocalOcr => _models.supportsLocalOcr;

  /// Runs on-device CrispEmbed OCR on [imageBytes] using the configured GGUF models.
  Future<HtrPageResult> ocrImage(
    Uint8List imageBytes, {
    List<HtrLine>? lines,
    String language = 'und',
    bool compare = false,
  }) => _models.ocrImage(
    imageBytes,
    recognizerPath: kIsWeb
        ? language
        : compare
        ? htrComparePath
        : htrRecognizerPath,
    layoutPath: htrLayoutPath,
    segmenterPath: htrSegmenterPath,
    kind: compare ? HtrRecognizerKind.auto : htrKind,
    lines: lines,
  );

  /// Reads raw `.folio` pack bytes for export or contribution packaging.
  Future<Uint8List?> readPackBytes(String id) => _storage.read('$id.folio');

  /// Machine translations under way, by text: passages done and wanted.
  final translating = <String, (int, int)>{};
  final _stopped = <String>{};

  /// How much is done, for translations whose words are being linked.
  final linking = <(String, String), double>{};

  List<ShelfItem>? _indexedItems;
  List<PackInfo> _cachedPacks = const [];
  Set<String> _cachedItemIds = const {};
  Map<String, ShelfItem> _cachedItemsById = const {};

  void _syncItemCache() {
    if (identical(_indexedItems, items)) return;
    _indexedItems = items;
    _cachedPacks = List.unmodifiable([for (final i in items) i.info]);
    _cachedItemIds = {for (final i in items) i.info.id};
    _cachedItemsById = {for (final i in items) i.info.id: i};
  }

  @override
  List<PackInfo> get packs {
    _syncItemCache();
    return _cachedPacks;
  }

  ShelfItem? itemById(String id) {
    _syncItemCache();
    return _cachedItemsById[id];
  }

  PackInfo? packById(String id) => itemById(id)?.info;

  /// Whether the text [id] is here. So is each state of a text that is here, see [packOfState].
  bool has(String id) {
    _syncItemCache();
    return _cachedItemIds.contains(id) ||
        switch (stateOfId(id)) {
          (final text, _) => _cachedItemIds.contains(text),
          _ => false,
        };
  }

  Future<void> load() async {
    // Restore only the overlay profile at startup. Corrupt learner data must
    // not block the rest of the library or be silently overwritten.
    try {
      await _study.restoreOverlay();
    } catch (_) {
      // Learn reports the stored failure when the learner opens it.
    }
    final Json? index,
        meaning,
        storedMarks,
        storedChoices,
        s,
        storedSessions,
        storedTerminology,
        storedSearchScopes;
    final TranslationService? storedService;
    if (_storage case final BatchStorage batch) {
      final files = await batch.readMany(const [
        'index.json',
        'meaning.json',
        'service.json',
        'marks.json',
        'choices.json',
        'settings.json',
        'sessions.json',
        'terminology.json',
        'search_scopes.json',
      ]);
      index = _decodeJson(files['index.json']);
      meaning = _decodeJson(files['meaning.json']);
      storedService = await _loadServiceFrom(_decodeJson(files['service.json']));
      storedMarks = _decodeJson(files['marks.json']);
      storedChoices = _decodeJson(files['choices.json']);
      s = _decodeJson(files['settings.json']);
      storedSessions = _decodeJson(files['sessions.json']);
      storedTerminology = _decodeJson(files['terminology.json']);
      storedSearchScopes = _decodeJson(files['search_scopes.json']);
    } else {
      (
        index,
        meaning,
        storedService,
        storedMarks,
        storedChoices,
        s,
        storedSessions,
        storedTerminology,
        storedSearchScopes,
      ) = await (
        _json('index.json'),
        _json('meaning.json'),
        _loadService(),
        _json('marks.json'),
        _json('choices.json'),
        _json('settings.json'),
        _json('sessions.json'),
        _json('terminology.json'),
        _json('search_scopes.json'),
      ).wait;
    }
    items = [for (final i in (index?['items'] as List? ?? const [])) ShelfItem.fromJson(i as Json)];
    _setPrepared(meaning);
    service = storedService;
    marks = [
      for (final m in (storedMarks?['marks'] as List? ?? const [])) Mark.fromJson(m as Json),
    ];
    choices = {...?storedChoices?.cast()};
    sessions.restore(storedSessions);
    searchScopes.restore(storedSearchScopes);
    terminologyReviews.clear();
    customTerms.clear();
    _terminology = null;
    if (storedTerminology?['reviews'] case final Map<Object?, Object?> rawReviews) {
      for (final entry in rawReviews.entries) {
        final status = TermReviewStatus.values.asNameMap()[entry.value];
        if (entry.key is String && status != null) {
          terminologyReviews[entry.key! as String] = status;
        }
      }
    }
    if (storedTerminology?['customTerms'] case final List<Object?> rawTerms) {
      for (final raw in rawTerms) {
        if (raw is Map<Object?, Object?>) {
          final concept = TermConcept.fromJson(raw.cast<String, Object?>());
          if (concept.id.isNotEmpty && concept.expressions.isNotEmpty) {
            customTerms.add(concept);
          }
        }
      }
    }
    if (s != null) {
      final settings = s;
      theme = ThemeMode.values.asNameMap()[settings['theme']] ?? theme;
      textSize = (settings['textSize'] as num?)?.toDouble() ?? textSize;
      resultTextSize = ((settings['resultTextSize'] as num?)?.toDouble() ?? resultTextSize).clamp(
        13,
        28,
      );
      panelWidth = ((settings['panelWidth'] as num?)?.toDouble() ?? panelWidth).clamp(280, 620);
      Set<String> installed(String key) =>
          (settings[key] as List?)?.whereType<String>().where(has).toSet() ?? {};
      final readable = {
        for (final p in packs)
          if (const {'plain', 'bible'}.contains(p.references)) p.id,
      };
      recentTexts = installed('recentTexts').where(readable.contains).take(5).toList();
      dictionaryOrders.clear();
      if (settings['dictionaryOrders'] case final Json orders) {
        for (final e in orders.entries) {
          if (e.value case final List<Object?> items) {
            dictionaryOrders[e.key] = items.whereType<String>().toSet().toList();
          }
        }
      }
      preferredSources = installed('preferredSources');
      studyPreset =
          StudyPreset.values.asNameMap()[settings['studyPreset']] ?? StudyPreset.automatic;
      studyLayouts.clear();
      if (settings['studyLayouts'] case final Json layouts) {
        for (final entry in layouts.entries) {
          if (entry.value case final Json rows) {
            studyLayouts[entry.key] = {
              for (final row in rows.entries)
                if (const {'open', 'closed', 'hidden'}.contains(row.value))
                  row.key: row.value as String,
            };
          }
        }
      }
      _nlpSelections.clear();
      if (settings['nlpSelections'] case final Json choices) {
        for (final m in allModels.whereType<CrispNlpModel>()) {
          if (choices[m.language] == m.id) _nlpSelections[m.language] = m.id;
        }
      }
      studyTasks = {
        for (final e in (settings['studyTasks'] as Json? ?? const {}).entries)
          if (has(e.key) && e.value is String) e.key: e.value as String,
      };
      places = {...?(settings['places'] as Json?)?.cast()};
      beside = {...?(settings['beside'] as Json?)?.cast()};
      if (settings['quranReading'] case final String id when has(id)) quranReading = id;
      if (settings['quranParallel'] case final String id when id.isEmpty || has(id)) {
        quranParallel = id;
      }
      parallelHistory.restore(settings['parallelHistory']);
      workspaces.clear();
      if (settings['workspaces'] case final List<Object?> saved) {
        workspaces.addAll(saved.map(ReadingWorkspace.parse).whereType<ReadingWorkspace>());
      }
      _alignmentCache.clear();
      if (settings['alignmentCache'] case final List<Object?> entries) {
        for (final entry in entries.take(128)) {
          if (entry case [
            final String a,
            final String b,
            final String key,
            final String id,
            final String digest,
          ]) {
            if (id == b || id == matchedId(a, b)) _alignmentCache[(a, b)] = (key, id, digest);
          }
        }
      }
      final byName = ReadingView.values.asNameMap();
      views = {
        // How earlier versions kept it.
        for (final id in settings['interlinear'] as List? ?? const <Object?>[])
          id! as String: ReadingView.words,
        for (final MapEntry(:key, :value)
            in ((settings['views'] as Json?) ?? const <String, Object?>{}).entries)
          key: ?byName[value],
      };
      bySentence = settings['bySentence'] as bool? ?? true;
      linkAlone = settings['linkAlone'] as bool? ?? true;
      showLemmas = settings['inlineLemmas'] == true;
      showMorphology = settings['inlineMorphology'] == true;
      showSyntax = settings['inlineSyntax'] == true;
      showTransliteration = settings['transliteration'] as bool? ?? true;
      showJudaeoArabicScript = settings['judaeoArabicScript'] as bool? ?? false;
      glossEditions
        ..clear()
        ..addAll((settings['glossEditions'] as List? ?? const []).whereType<String>());
      showPoints = settings['points'] as bool? ?? true;
      double limit(String key) {
        final n = settings[key];
        return n is num && n >= 0.05 && n <= 0.95 ? n.toDouble() : .5;
      }

      scoreLimits = (mt: limit('mtLimit'), al: limit('alLimit'));
      scoreColors = s['scoreColors'] == true;
      scoreLabels = s['scoreLabels'] == true;
      showCaseEndings = s['caseEndings'] as bool? ?? true;
      arabicLetters = ArabicLetters.values.asNameMap()[s['arabicLetters']] ?? arabicLetters;
      hebrewLetters = HebrewLetters.values.asNameMap()[s['hebrewLetters']] ?? hebrewLetters;
      hebrewNoDagesh = s['hebrewNoDagesh'] as bool? ?? false;
      hebrewKnownOnly = s['hebrewKnownOnly'] as bool? ?? false;
      hebrewBareYhwh = s['hebrewBareYhwh'] as bool? ?? false;
      hebrewDotsOnly = s['hebrewDotsOnly'] as bool? ?? false;
      hebrewMishnah = s['hebrewMishnah'] as bool? ?? false;
      greekLetters = GreekLetters.values.asNameMap()[s['greekLetters']] ?? greekLetters;
      greekBreathingsOnly = s['greekBreathingsOnly'] as bool? ?? false;
      greekAcuteOnly = s['greekAcuteOnly'] as bool? ?? false;
      greekBareOnly = s['greekBareOnly'] as bool? ?? false;
      typesArabic = s['typesArabic'] as bool? ?? false;
      offlineOnly = s['offlineOnly'] as bool? ?? false;
      showEdition = s['edition'] as bool? ?? true;
      showPlaces = s['placeMarks'] as bool? ?? true;
      showTerms = s['philosophicalTerms'] as bool? ?? false;
      showSentence = s['sentence'] as bool? ?? false;
      glossary = s['glossary'] as String? ?? '';
      wishes = s['wishes'] as String? ?? '';
      hubEndpoint = s['hubEndpoint'] as String? ?? '';
      ocrEndpoint = s['ocrEndpoint'] as String? ?? '';
      iiifProxyEndpoint = s['iiifProxyEndpoint'] as String? ?? '';
      htrSegmenterPath = s['htrSegmenterPath'] as String? ?? '';
      htrRecognizerPath = s['htrRecognizerPath'] as String? ?? '';
      htrLayoutPath = s['htrLayoutPath'] as String? ?? '';
      htrComparePath = s['htrComparePath'] as String? ?? '';
      htrKind = HtrRecognizerKind.values.asNameMap()[s['htrKind']] ?? HtrRecognizerKind.auto;
      llmOcrModel = s['llmOcrModel'] as String? ?? defaultLlmOcrModel;
      llmReviewModel = s['llmReviewModel'] as String? ?? defaultLlmReviewModel;
      language = s['language'] as String?;
      readers = [...?(s['readers'] as List?)?.cast()];
      if (readers.isEmpty) {
        readers = readersOf(WidgetsBinding.instance.platformDispatcher.locales);
      }
    }
    void notifyOnLoaded(Future<void> job) => unawaited(
      job.then((_) {
        if (!_disposed) notifyListeners();
      }, onError: (Object _) {}),
    );
    if (arabicLetters.fileName != null && arabicLetters.downloadUrl != null) {
      notifyOnLoaded(
        DiacriticsFontLoader.ensureLoaded(
          family: arabicLetters.family,
          version: arabicLetters.version!,
          fileName: arabicLetters.fileName!,
          downloadUrl: arabicLetters.downloadUrl!,
          storage: _storage,
          expectedSha256: arabicLetters.sha256,
          fetch: _offlineFontGuard,
        ),
      );
    } else if (arabicLetters != ArabicLetters.plain) {
      notifyOnLoaded(arabicLetters.load());
    }
    if (hebrewLetters.fileName != null && hebrewLetters.downloadUrl != null) {
      notifyOnLoaded(
        DiacriticsFontLoader.ensureLoaded(
          family: hebrewLetters.family,
          version: hebrewLetters.version!,
          fileName: hebrewLetters.fileName!,
          downloadUrl: hebrewLetters.downloadUrl!,
          storage: _storage,
          expectedSha256: hebrewLetters.sha256,
          fetch: _offlineFontGuard,
        ),
      );
    }
    if (greekLetters.fileName != null && greekLetters.downloadUrl != null) {
      notifyOnLoaded(
        DiacriticsFontLoader.ensureLoaded(
          family: greekLetters.family,
          version: greekLetters.version!,
          fileName: greekLetters.fileName!,
          downloadUrl: greekLetters.downloadUrl!,
          storage: _storage,
          expectedSha256: greekLetters.sha256,
          fetch: _offlineFontGuard,
        ),
      );
    }
    await _speak();
  }

  /// The effective UI language code (`en`, `de`, or `fr`).
  String get activeLanguage => appLanguages.containsKey(language)
      ? language!
      : languageFor(WidgetsBinding.instance.platformDispatcher.locales);

  int _languageRequest = 0;

  /// Sets the language of the app, as chosen or as on the device.
  void speak() => unawaited(_speak());

  Future<void> _speak() async {
    final request = ++_languageRequest;
    final code = activeLanguage;
    if (!languageReady(code)) {
      try {
        await prepareLanguage(code);
      } catch (error) {
        if (request != _languageRequest) return;
        appearance.update(theme, appLanguage);
        notices.say(explain(error), kind: NoticeKind.error);
        return;
      }
      if (request != _languageRequest) return;
    }
    appLanguage = code;
    appearance.update(theme, code);
    library.notify();
    marksNotifier.notify();
    notifyListeners();
  }

  /// Reading progress belongs to the exact installed edition and stays local.
  Future<Json?> readReadingProgress(String id) => _json('reading-plan-$id.json');

  Future<void> writeReadingProgress(String id, Json progress) =>
      _save('reading-plan-$id.json', progress);

  static Json? _decodeJson(Uint8List? bytes) =>
      bytes == null ? null : jsonDecode(utf8.decode(bytes)) as Json;

  Future<Json?> _json(String name) async => _decodeJson(await _storage.read(name));

  Future<void> _save(String name, Json value) =>
      _storage.write(name, utf8.encode(jsonEncode(value)));

  Future<void> _saveIndex() => _save('index.json', {
    'items': [for (final i in items) i.toJson()],
  });

  bool _modelsKnown = false;

  Future<void> ensureModelsLoaded() async {
    if (!_modelsKnown) await loadModels();
  }

  /// Finds out which models there are. Opening the folder can wait until
  /// somebody wants to translate.
  Future<void> loadModels() async {
    final wasKnown = _modelsKnown;
    final prevModels = installedModels;
    final prevStored = storedModels;
    final prevPrepared = prepared;
    installedModels = await _models.installed();
    storedModels = switch (_models) {
      build.StoredModelFiles(:final storedFiles) => storedFiles,
      _ => installedModels,
    };
    _modelsKnown = true;
    await _loadPrepared();
    if (!wasKnown ||
        !setEquals(prevModels, installedModels) ||
        !setEquals(prevStored, storedModels) ||
        !mapEquals(prevPrepared, prepared)) {
      library.notify();
      notifyListeners();
    }
  }

  Future<void> _loadPrepared() async => _setPrepared(await _json('meaning.json'));

  void _setPrepared(Json? list) {
    prepared = {
      for (final MapEntry(:key, :value) in (list ?? const {}).entries)
        if (has(key.split(' ').first)) key: (done: (value as List)[0] as int, of: value[1] as int),
    };
  }

  bool canHold(LocalModel model) => (!forStore || model.storeSafe) && _models.canHold(model);

  Future<Json> predictPassage(
    CrispNlpModel model,
    String text,
    CancellationToken cancel, {
    Pack? book,
    int? passage,
    ArabicNlpInput? input,
    ArabicNlpSentence? sentence,
  }) {
    final models = _models;
    if (model.language == 'ar' &&
        book != null &&
        passage != null &&
        models is build.ArabicEditionPredictor &&
        (input?.source ?? text) == (sentence?.text ?? book.passageText(passage))) {
      final rows = arabicRankInput(book, passage, input: input, sentence: sentence);
      if (rows != null) {
        return (models as build.ArabicEditionPredictor).predictArabic(model, text, cancel, rows);
      }
    }
    return models.predictPassage(model, text, cancel);
  }

  /// Whether models link words with the native library, much faster.
  bool get linksFast => _models.linksFast;

  final _downloadCancels = <String, CancellationToken>{};
  final _modelCancels = <String, CancellationToken>{};
  final _linkCancels = <(String, String), CancellationToken>{};
  final _addCancels = <(String, AidKind), CancellationToken>{};

  void cancelDownload(String id) => _downloadCancels[id]?.cancel();

  void cancelModelDownload(String id) => _modelCancels[id]?.cancel();

  void cancelLinking(String source, String translation) =>
      _linkCancels[(source, translation)]?.cancel();

  void cancelAdding(String id, AidKind kind) => _addCancels[(id, kind)]?.cancel();

  final _modelsComing = <String, Future<void>>{};

  /// Downloads [model]. If that is under way, waits for it.
  Future<void> getModel(LocalModel model, {CancellationToken? cancel}) {
    if (offlineOnly) return Future<void>.error(UserError(tr('Offline-only mode is enabled')));
    return _once(_modelsComing, model.id, () => _getModel(model, cancel), cancel);
  }

  /// Does [work], unless it is among those [underWay] already. Then waits for
  /// that, and [cancel] ends only the waiting.
  static Future<T> _once<T>(
    Map<String, Future<T>> underWay,
    String id,
    Future<T> Function() work,
    CancellationToken? cancel,
  ) {
    if (underWay[id] case final running?) return _orCancelled(running, cancel);
    final own = underWay[id] = work();
    return own.whenComplete(() {
      underWay.remove(id)?.ignore();
    });
  }

  /// What [work] brings, or a [CancelledException] as soon as [cancel] says so.
  static Future<T> _orCancelled<T>(Future<T> work, CancellationToken? cancel) async {
    if (cancel == null) return work;
    final stopped = Completer<T>();
    final remove = cancel.onCancel(() => stopped.completeError(const CancelledException()));
    try {
      return await Future.any([stopped.future, work]);
    } finally {
      remove();
    }
  }

  Future<void> _getModel(LocalModel model, CancellationToken? cancel) async {
    final token = _modelCancels[model.id] = cancel ?? CancellationToken();
    modelDownloads[model.id] = 0;
    progress.setModel(model.id, 0);
    notifyListeners();
    try {
      await _models.get(model, (done) {
        modelDownloads[model.id] = done;
        progress.setModel(model.id, done);
      }, cancel: token);
    } finally {
      _modelCancels.remove(model.id);
      modelDownloads.remove(model.id);
      progress.setModel(model.id, null);
      await loadModels();
    }
  }

  Future<void> removeModel(String id) async {
    // A file in use cannot be deleted everywhere.
    for (final Object? engine in [_engines.remove(id), _encoders.remove(id)]) {
      if (engine is Closeable) await engine.close();
    }
    await _models.remove(id);
    if (_arabicPrediction?.result['model'] == id) _arabicPrediction = null;
    await loadModels();
  }

  final _engines = <String, Translator>{};

  @override
  Future<Translator> translator(TranslationModel model) async =>
      _engines[model.id] ??= await _models.open(model.id);

  final _encoders = <String, Encoder>{};

  @override
  Future<Encoder> encoder(MeaningSearchModel model) async =>
      _encoders[model.id] ??= await _models.openEncoder(model.id);

  @override
  Future<Uint8List?> readDirections(String text, String model) =>
      _storage.read('$text.$model.meaning');

  @override
  Future<void> writeDirections(String text, String model, Uint8List bytes) =>
      _storage.write('$text.$model.meaning', bytes);

  @override
  Future<Uint8List?> finishedDirections(Uri address) async {
    if (offlineOnly) return null;
    final client = http.Client();
    try {
      return await fetchFile(address, client);
    } finally {
      client.close();
    }
  }

  /// How much of a text can be searched by meaning. See [preparation].
  Map<String, Prepared> prepared = {};

  /// The key in [prepared] of a text, for a certain [model] if one is given.
  static String preparation(String text, [String? model]) => model == null ? text : '$text $model';

  /// The key of what is being prepared.
  String? preparing;
  bool _pause = false;

  Future<void> prepare(String id, {String? model}) async {
    if (preparing != null) return;
    final key = preparing = preparation(id, model);
    _pause = false;
    notifyListeners();
    try {
      final index = await beginMeaning(this, await open(id), model: model);
      if (index == null) throw UserError(tr('This needs a model'));
      final clock = Stopwatch()..start();
      await for (final done in prepareMeaning(this, index)) {
        prepared[key] = (done: done, of: index.pieces.length);
        progress.setPreparing(key, (done, index.pieces.length));
        // The app may be closed at any time.
        if (clock.elapsed.inSeconds >= 30) {
          await _savePrepared();
          clock.reset();
        }
        if (_pause || !has(id)) break;
      }
      if (index.complete) prepared[key] = (done: index.done, of: index.done);
    } finally {
      preparing = null;
      progress.setPreparing(key, null);
      await _savePrepared();
      notifyListeners();
    }
  }

  void stopPreparing() => _pause = true;

  /// Takes back that the text of [key] can be searched by meaning.
  Future<void> forgetPrepared(String key) async {
    if (prepared.remove(key) == null) return;
    await _savePrepared();
    notifyListeners();
  }

  /// Deletes what was prepared of the text [id], which is gone or has other words.
  Future<void> _dropPrepared(String id) async {
    if (preparing?.split(' ').first == id) _pause = true;
    for (final m in meaningModels) {
      await _storage.delete('$id.${m.id}.meaning');
    }
    prepared.removeWhere((key, _) => key.split(' ').first == id);
    await _savePrepared();
  }

  /// Whether something was prepared of the text that [pack] is to replace, and
  /// the words are no longer the same.
  Future<bool> _outdates(Pack pack) async {
    final id = pack.info.id;
    if (!has(id) || !prepared.keys.any((key) => key.split(' ').first == id)) return false;
    final Pack before;
    try {
      before = await open(id);
    } on Exception {
      return true; // A damaged file is to be replaced.
    }
    if (before.tokenCount != pack.tokenCount || before.passageCount != pack.passageCount) {
      return true;
    }
    for (var p = 0; p < pack.passageCount; p++) {
      if (before.end(p) != pack.end(p)) return true;
    }
    for (final name in const ['text', 'after']) {
      final old = before.layer(name)!, now = pack.layer(name)!;
      for (var t = 0; t < pack.tokenCount; t++) {
        if (old.value(t) != now.value(t)) return true;
      }
    }
    return false;
  }

  Future<void> _savePrepared() => _save('meaning.json', {
    for (final MapEntry(:key, :value) in prepared.entries) key: [value.done, value.of],
  });

  /// The service that may translate, if the user has chosen one.
  TranslationService? service;

  Future<TranslationService?> _loadService() async => _loadServiceFrom(await _json('service.json'));

  Future<TranslationService?> _loadServiceFrom(Json? raw) async {
    final loaded = TranslationService.fromJson(raw);
    final secrets = _secrets;
    if (loaded == null || secrets == null) return loaded;
    if (loaded.key.isNotEmpty) {
      // One-time migration: move plaintext key out of service.json into secure storage.
      // It stays there if the storage refuses it.
      if (!await _keepSecret(secrets, loaded.key)) return loaded;
      final keyless = loaded.toJson()..remove('key');
      await _save('service.json', keyless);
      return loaded;
    }
    var storedKey = '';
    try {
      storedKey = await secrets.read(_serviceKeySlot) ?? '';
    } on Exception {
      _secretsRefused = true;
    }
    return TranslationService(
      loaded.kind,
      address: loaded.address,
      key: storedKey,
      model: loaded.model,
    );
  }

  /// Updates [service] in memory for live feedback without writing to storage.
  void previewService(TranslationService? chosen) {
    service = chosen;
    notifyListeners();
  }

  Future<void> setService(TranslationService? chosen) {
    service = chosen;
    notifyListeners();
    final run = _serviceWrite.then(
      (_) => _persistService(chosen),
      onError: (_) => _persistService(chosen),
    );
    _serviceWrite = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<void> _persistService(TranslationService? chosen) async {
    final secrets = _secrets;
    final json = chosen?.toJson();
    if (secrets != null) {
      final before = _secretsRefused;
      if (await _keepSecret(secrets, chosen?.key ?? '')) json?.remove('key');
      if (before != _secretsRefused) notifyListeners();
    }
    await _save('service.json', json ?? const {});
  }

  /// What can translate [text] now, models on this device first.
  List<Machine> machinesFor(PackInfo text, String target) => [
    for (final m in models)
      if (installedModels.contains(m.id) && m.fits(text, target)) LocalMachine(this, m),
    if (!offlineOnly)
      if (service case final s? when s.missing == null) s,
  ];

  /// Interactive alternatives only. Never reuse a configured key or silently
  /// send a failed request to another host.
  Iterable<TranslationService> get oneOffServices sync* {
    if (offlineOnly) return;
    for (final kind in [ServiceKind.lingva, ServiceKind.myMemory]) {
      if (service?.kind != kind) yield TranslationService(kind);
    }
  }

  static bool isMachine(String id) => id.endsWith('-machine');

  /// What is translated of [source], and which places look wrong.
  Future<TextTranslation> translationOf(String source, String target) async {
    final id = machineId(source, target);
    return TextTranslation(
      await open(source),
      target,
      earlier: has(id) ? await open(id) : null,
      guide: Guide(glossary: Guide.parseGlossary(glossary), wishes: wishes.trim()),
    );
  }

  /// Translates [passages] of [source] and adds them to its machine
  /// translation, which grows as the work goes on. With [ifBetter], what is
  /// there already stays unless the new translation looks better. The notes of
  /// the passages [notesIn] are translated too, as far as they are not yet.
  Future<TextTranslation?> translateInto(
    String source,
    Machine machine,
    String target,
    List<int> passages, {
    bool ifBetter = false,
    List<int> notesIn = const [],
  }) async {
    if (offlineOnly && machine is! LocalMachine) {
      throw UserError(tr('Offline-only mode is enabled'));
    }
    if (translating.containsKey(source)) return null;
    translating[source] = (0, passages.length);
    progress.setTranslating(source, (0, passages.length));
    notifyListeners();
    try {
      final work = await translationOf(source, target);
      Future<void> save() => add(work.build(machineId(source, target)));
      final clock = Stopwatch()..start();
      var count = 0, done = 0;
      await for (final p in work.run([machine], passages, ifBetter: ifBetter)) {
        final tick = (++count, passages.length);
        translating[source] = tick;
        if (!work.failed.containsKey(p)) done++;
        if (done == 1 || done > 0 && clock.elapsed.inSeconds >= 20) {
          await save();
          clock.reset();
        }
        progress.setTranslating(source, tick);
        if (_stopped.contains(source)) work.stop();
      }
      if (work.broken == null && !_stopped.contains(source)) {
        final notes = work.missingNotes(notesIn), all = passages.length + notes.length;
        await for (final _ in work.runNotes([machine], notes)) {
          final tick = (++count, all);
          translating[source] = tick;
          if (clock.elapsed.inSeconds >= 20) {
            await save();
            clock.reset();
          }
          progress.setTranslating(source, tick);
          if (_stopped.contains(source)) work.stop();
        }
        if (notes.isNotEmpty) await save();
      }
      if (done > 0) await save();
      if (done == 0 && work.failed.isNotEmpty) throw UserError(work.failed.values.last);
      return work;
    } finally {
      translating.remove(source);
      _stopped.remove(source);
      progress.setTranslating(source, null);
      notifyListeners();
    }
  }

  /// Ends the translation of [source] after the present passages.
  void stopTranslating(String source) => _stopped.add(source);

  /// Updates [textSize] in memory for live preview without writing to storage.
  void previewTextSize(double size) {
    textSize = size;
    notifyListeners();
  }

  /// Updates [resultTextSize] in memory for live preview without writing to storage.
  void previewResultTextSize(double size) {
    resultTextSize = size.clamp(13, 28);
    notifyListeners();
  }

  /// Updates [panelWidth] in memory for live side/contents panel resizing.
  void previewPanelWidth(double width) {
    final clamped = width.clamp(280.0, 620.0);
    if (panelWidth == clamped) return;
    panelWidth = clamped;
    notifyListeners();
  }

  Future<void> saveSettings({bool quiet = false}) {
    appearance.update(theme, languageReady(activeLanguage) ? activeLanguage : appLanguage);
    if (!quiet) notifyListeners();
    return _save('settings.json', {
      'theme': theme.name,
      'textSize': textSize,
      'resultTextSize': resultTextSize,
      'panelWidth': panelWidth,
      'places': places,
      'recentTexts': recentTexts,
      'dictionaryOrders': dictionaryOrders,
      'preferredSources': preferredSources.toList(),
      'studyTasks': studyTasks,
      'studyPreset': studyPreset.name,
      'studyLayouts': studyLayouts,
      'nlpSelections': _nlpSelections,
      'beside': beside,
      'quranReading': ?quranReading,
      'quranParallel': ?quranParallel,
      'parallelHistory': parallelHistory.toJson(),
      'workspaces': [for (final item in workspaces) item.toJson()],
      'alignmentCache': [
        for (final e in _alignmentCache.entries)
          [e.key.$1, e.key.$2, e.value.$1, e.value.$2, e.value.$3],
      ],
      'views': {for (final MapEntry(:key, :value) in views.entries) key: value.name},
      'bySentence': bySentence,
      'linkAlone': linkAlone,
      'transliteration': showTransliteration,
      'inlineLemmas': showLemmas,
      'inlineMorphology': showMorphology,
      'inlineSyntax': showSyntax,
      'judaeoArabicScript': showJudaeoArabicScript,
      'glossEditions': glossEditions.toList(),
      'points': showPoints,
      'mtLimit': scoreLimits.mt,
      'alLimit': scoreLimits.al,
      'scoreColors': scoreColors,
      'scoreLabels': scoreLabels,
      'caseEndings': showCaseEndings,
      'arabicLetters': arabicLetters.name,
      'hebrewLetters': hebrewLetters.name,
      'hebrewNoDagesh': hebrewNoDagesh,
      'hebrewKnownOnly': hebrewKnownOnly,
      'hebrewBareYhwh': hebrewBareYhwh,
      'hebrewDotsOnly': hebrewDotsOnly,
      'hebrewMishnah': hebrewMishnah,
      'greekLetters': greekLetters.name,
      'greekBreathingsOnly': greekBreathingsOnly,
      'greekAcuteOnly': greekAcuteOnly,
      'greekBareOnly': greekBareOnly,
      'typesArabic': typesArabic,
      'offlineOnly': offlineOnly,
      'edition': showEdition,
      'placeMarks': showPlaces,
      'philosophicalTerms': showTerms,
      'sentence': showSentence,
      'glossary': glossary,
      'wishes': wishes,
      'hubEndpoint': hubEndpoint,
      'ocrEndpoint': ocrEndpoint,
      'iiifProxyEndpoint': iiifProxyEndpoint,
      'htrSegmenterPath': htrSegmenterPath,
      'htrRecognizerPath': htrRecognizerPath,
      'htrKind': htrKind.name,
      'htrComparePath': htrComparePath,
      'htrLayoutPath': htrLayoutPath,
      'llmOcrModel': llmOcrModel,
      'llmReviewModel': llmReviewModel,
      'readers': readers,
      'language': ?language,
    });
  }

  Future<Pack> _readPack(String id) async {
    if (stateOfId(id) case (final text, final state) when !items.any((i) => i.info.id == id)) {
      final made = packOfState(await open(text), state);
      if (made == null) throw UserError(tr('The text "{0}" is not installed', [id]));
      _made.add(id);
      return made;
    }
    final bytes = has(id) ? await _storage.read('$id.folio') : null;
    if (bytes == null) throw UserError(tr('The text "{0}" is not installed', [id]));
    return Pack.open(bytes);
  }

  @override
  Future<Pack> open(String id) => WordPairs.greekLatin == null && sameVolume(id).isNotEmpty
      // Its other language may come to stand beside it.
      ? WordPairs.load().then((_) => _opened(id))
      : _opened(id);

  Future<Pack> _opened(String id) {
    if (_open.get(id) case final cached?) return cached;
    if (_opening[id] case final opening?) return opening;
    // The text may be replaced or removed while the old file is still read.
    late final Future<Pack> own;
    bool current() => identical(_opening[id], own);
    own = () async {
      try {
        final info = packById(id);
        if (!latinMorphologyLoaded && info != null && info.language.split('-').first == 'la') {
          await ensureLatinMorphologyLoaded();
        }
        if (!chabadNotesLoaded && isChabadNotePack(id)) {
          await ensureChabadNotesLoaded();
        }
        if (!alcorpusCitedDataLoaded && info != null && isAlcorpusCitedPack(info)) {
          await ensureAlcorpusCitedDataLoaded();
        }
        if (!patristic_links.patristicLinksLoaded && info != null && info.references == 'bible') {
          await patristic_links.ensurePatristicLinksLoaded();
        }
        final pack = await _readPack(id);
        if (current()) _keep(id, pack, pack.byteLength);
        return pack;
      } finally {
        if (current()) _opening.remove(id)?.ignore();
      }
    }();
    return _opening[id] = own;
  }

  void _keep(String id, Pack pack, int bytes) {
    _open.put(id, Future.value(pack), bytes);
    _lately[id] = WeakReference(pack);
  }

  /// The states of texts that were asked for.
  final _made = <String>{};

  /// Makes sure that nobody gets the text [id] as it was.
  void _forget(String id) {
    if (_arabicPrediction?.book.target?.info.id == id) _arabicPrediction = null;
    for (final own in _made.where((m) => stateOfId(m)!.$1 == id).toList()) {
      _made.remove(own);
      _forget(own);
    }
    _opening.remove(id)?.ignore();
    _reading.remove(id)?.ignore();
    _open.remove(id)?.ignore();
    _lately.remove(id);
  }

  /// Many places of a page ask for the same texts at once. They share one copy,
  /// which goes as soon as nobody uses it.
  @override
  Future<Pack> openTransient(String id) {
    if (_open.get(id) ?? _opening[id] case final known?) return known;
    if (_lately[id]?.target case final pack?) return Future.value(pack);
    if (_reading[id] case final reading?) return reading;
    late final Future<Pack> own;
    bool current() => identical(_reading[id], own);
    own = () async {
      try {
        final info = packById(id);
        if (!latinMorphologyLoaded && info != null && info.language.split('-').first == 'la') {
          await ensureLatinMorphologyLoaded();
        }
        if (!chabadNotesLoaded && isChabadNotePack(id)) {
          await ensureChabadNotesLoaded();
        }
        if (!alcorpusCitedDataLoaded && info != null && isAlcorpusCitedPack(info)) {
          await ensureAlcorpusCitedDataLoaded();
        }
        if (!patristic_links.patristicLinksLoaded && info != null && info.references == 'bible') {
          await patristic_links.ensurePatristicLinksLoaded();
        }
        final pack = await _readPack(id);
        if (current()) _lately[id] = WeakReference(pack);
        return pack;
      } finally {
        if (current()) _reading.remove(id)?.ignore();
      }
    }();
    return _reading[id] = own;
  }

  final _coming = <String, Future<Map<String, int>>>{};

  bool _allowed(CatalogueEntry entry) =>
      entry.info().licence.availableInCorpus(forStore: forStore || storeBuild);

  /// Downloads a text of the catalogue or a collection. If that is under way,
  /// waits for it.
  Future<Map<String, int>> install(
    CatalogueEntry entry, {
    CancellationToken? cancel,
    Uint8List? archive,
  }) async {
    final info = entry.info();
    if (!_allowed(entry)) {
      throw UserError('This version of the app cannot offer texts under ${info.licence.name}');
    }
    if (archive == null && offlineOnly) {
      throw UserError(tr('Offline-only mode is enabled'));
    }
    if (archive != null && has(info.id)) return const <String, int>{};
    return _once(_coming, info.id, () => _install(entry, info.id, cancel, archive), cancel);
  }

  Future<Map<String, int>> _install(
    CatalogueEntry entry,
    String id,
    CancellationToken? cancel,
    Uint8List? archive,
  ) async {
    final token = _downloadCancels[id] = cancel ?? CancellationToken();
    downloads[id] = 0;
    progress.setDownload(id, 0);
    sessions.trackDownloadStart(entry);
    notifyListeners();
    Object? failure;
    var cancelled = false;
    try {
      final built = archive != null
          ? await verifiedLocalArchive(entry, archive, cancel: token)
          : await _download(entry.ticket, (bytes) {
              final before = downloads[id] ?? 0;
              downloads[id] = bytes;
              if (bytes ~/ 500000 != before ~/ 500000) {
                progress.setDownload(id, bytes);
                sessions.trackDownloadProgress(id, bytes);
              }
            }, cancel: token);
      token.throwIfCancelled();
      if (archive != null) {
        // A picker can return after another reader has added a personal copy.
        await _inTurn(id, token, () async {
          if (!has(id)) await add(built.bytes);
        });
      } else if (id == 'munqidh' && has(id)) {
        await _inTurn(id, token, () async {
          if (!has(id)) return;
          await _change(
            id,
            token,
            (text) => _addTo((
              add: build.Addition.arabicReadings,
              text: text,
              sources: [built.bytes],
              read: null,
            ), cancel: token),
          );
        });
      } else {
        await add(await _withOwnReadings(built.bytes));
      }
      return built.warnings;
    } on CancelledException {
      cancelled = true;
      rethrow;
    } catch (e) {
      failure = e;
      rethrow;
    } finally {
      _downloadCancels.remove(id);
      downloads.remove(id);
      progress.setDownload(id, null);
      sessions.trackDownloadFinished(id, error: failure, cancelled: cancelled);
      notifyListeners();
    }
  }

  /// Works out which words of [translation] render which of [source]. Returns
  /// the id of the linked text: a new one if the two were divided differently.
  /// An installed [model] does it better but more slowly. If the texts are divided
  /// differently, an installed model for meaning helps to match the sentences.
  Future<String> linkWords(
    String source,
    String translation, {
    WordLinkModel? model,
    MeaningSearchModel? semantic,
    bool morphology = false,
    bool autoSemantic = true,
    bool reuse = true,
  }) async {
    final key = (source, translation);
    if (linking.containsKey(key)) return translation;
    final token = _linkCancels[key] = CancellationToken();
    linking[key] = 0;
    progress.setLinking(key, 0);
    notifyListeners();
    try {
      final texts = (await open(source), await open(translation));
      if (morphology &&
          (model != null ||
              semantic != null ||
              !supportsMorphology(texts.$1.info.language, texts.$2.info.language))) {
        throw ArgumentError('Morphology requires offline Latin–German alignment.');
      }
      final helpers = await alignmentHelpers(this, texts.$1, texts.$2);
      token.throwIfCancelled();
      final version = _versions[translation], sourceVersion = _versions[source];
      final reader =
          semantic ??
          (autoSemantic && !morphology
              ? alignmentModel(installedModels, texts.$1, texts.$2, fast: linksFast)
              : null);
      var job = (
        morphology: morphology,
        directions: null as SentenceDirections?,
        source: await _bytes(source),
        translation: await _bytes(translation),
        helpers: [
          for (final h in helpers)
            (await _bytes(h.source.info.id), await _bytes(h.translation.info.id)),
        ],
      );
      token.throwIfCancelled();
      final signature = alignmentFingerprint(
        job.source,
        job.translation,
        job.helpers,
        model,
        reader,
        morphology: morphology,
      );
      final cached = _alignmentCache[key];
      if (reuse &&
          signature != null &&
          cached != null &&
          cached.$1 == signature &&
          has(cached.$2)) {
        final output = cached.$2 == translation ? job.translation : await _bytes(cached.$2);
        token.throwIfCancelled();
        if (alignmentOutputHash(output) == cached.$3 &&
            _versions[source] == sourceVersion &&
            _versions[translation] == version) {
          return cached.$2;
        }
      }
      final read = reader == null ? 0.0 : build.readingShare;
      void show(double done) {
        linking[key] = done;
        progress.setLinking(key, done);
      }

      void tell(double done) => show(read + (1 - read) * done);
      if (reader != null) {
        final pieces = await _models.pieces(job);
        token.throwIfCancelled();
        final directions = await sentenceDirections(
          await encoder(reader),
          reader,
          pieces!,
          onProgress: (done) {
            token.throwIfCancelled();
            show(read * done);
          },
        );
        job = (
          source: job.source,
          translation: job.translation,
          morphology: morphology,
          helpers: job.helpers,
          directions: directions,
        );
      }
      final bytes = await (model == null
          ? _link(job, tell, cancel: token)
          : _models.link(job, model, tell, cancel: token));
      token.throwIfCancelled();
      final id = PackInfo.peek(bytes)!.id;
      await _inTurn(translation, token, () async {
        // It may have been removed meanwhile, or something was added to it.
        if (!has(translation) || !has(source) || _versions[source] != sourceVersion) return;
        if (id != translation && _versions[translation] != version) return;
        final unchanged = _versions[translation] == version;
        Uint8List? done = bytes;
        if (id == translation && !unchanged) {
          done = withLinksOf(await _bytes(id), bytes, source);
        } else if (id != translation && has(id)) {
          final existing = await _bytes(id);
          if (Pack.open(existing).layerNames.any((n) => n.startsWith('link:='))) {
            // Reviewed positions are valid only on the same segmentation.
            done = withLinksOf(existing, bytes, source);
            if (done == null) {
              throw UserError(tr('Saved word corrections use different passage boundaries.'));
            }
          }
        }
        if (done == null) return;
        await add(done);
        _alignmentCache.remove(key);
        if (signature != null && unchanged) {
          // For equal divisions the newly linked edition replaces the input.
          final next = id == translation
              ? alignmentFingerprint(
                  job.source,
                  done,
                  job.helpers,
                  model,
                  reader,
                  morphology: morphology,
                )!
              : signature;
          _alignmentCache[key] = (next, id, alignmentOutputHash(done));
          if (_alignmentCache.length > 128) _alignmentCache.remove(_alignmentCache.keys.first);
          await saveSettings(quiet: true);
        }
      });
      return id;
    } finally {
      _linkCancels.remove(key);
      linking.remove(key);
      progress.setLinking(key, null);
      notifyListeners();
    }
  }

  /// Whether [findLemmas] has something to do for a text and could do it.
  bool canFindLemmas(ShelfItem item) {
    if (item.lemmas) return false;
    final forms = formsFor(item.info);
    return forms != null && (_allowed(forms) || _knowsLemmas(item.info));
  }

  /// Whether there is a text to learn the dictionary forms for [text] from, as
  /// far as the list of texts tells. See [lemmaSources].
  bool _knowsLemmas(PackInfo text) => items.any(
    (i) =>
        i.info.id != text.id &&
        i.info.language.split('-').first == text.language.split('-').first &&
        (Lemmatizer.isFormList(i.info) ||
            i.lemmas && const {'bible', 'plain'}.contains(i.info.references) && !isGuessed(i.info)),
  );

  /// Finds the dictionary forms of a text. Downloads a list of word forms for
  /// its language first if there is nothing to learn them from.
  Future<void> findLemmas(String id) =>
      _adding(id, AidKind.words, (cancel) => _findLemmas(id, cancel));

  Future<void> _adding(
    String id,
    AidKind kind,
    Future<void> Function(CancellationToken cancel) work,
  ) async {
    final key = (id, kind);
    if (adding.containsKey(key)) return;
    final token = _addCancels[key] = CancellationToken();
    adding[key] = null;
    progress.setAdding(key, null);
    notifyListeners();
    try {
      await _inTurn(id, token, () async {
        // It may have been removed while this waited.
        if (has(id)) await work(token);
      });
    } finally {
      _addCancels.remove(key);
      adding.remove(key);
      progress.setAdding(key, null);
      notifyListeners();
    }
  }

  final _turns = <String, Future<void>>{};

  /// Does [work] on the text [id] once all earlier work on it is done. Each reads
  /// the whole text and stores it again, so two at a time would undo each other.
  Future<void> _inTurn(String id, CancellationToken cancel, Future<void> Function() work) async {
    final before = _turns[id] ?? Future<void>.value(), done = Completer<void>();
    // Who comes next also waits for what this one waits for, if it gives up.
    late final Future<void> own;
    own = _turns[id] = Future.wait([before, done.future]).whenComplete(() {
      if (identical(_turns[id], own)) _turns.remove(id)?.ignore();
    });
    try {
      await _orCancelled(before, cancel);
      cancel.throwIfCancelled();
      await work();
    } finally {
      done.complete();
    }
  }

  /// The new version [bytes] of a text with the readings that the reader added to the one that is here.
  Future<Uint8List> _withOwnReadings(Uint8List bytes) async {
    final id = PackInfo.peek(bytes)?.id;
    if (id == null || !has(id)) return bytes;
    final Pack old;
    try {
      old = await openTransient(id);
    } catch (_) {
      // A file that cannot be read is about to be replaced by one that can.
      return bytes;
    }
    final own = keepOwnReadings(old, Pack.open(bytes));
    if (own == null) return bytes;
    if (own.lost > 0) {
      notices.say(
        tr(
          '{0} of the readings you added to "{1}" are gone, since their passages are different now.',
          ['${own.lost}', old.info.shownTitle],
        ),
        kind: NoticeKind.warning,
      );
    }
    return own.bytes;
  }

  /// Stores what [change] makes of [pack], a text whose readings the reader edits.
  Future<void> changeReadings(Pack pack, Uint8List Function(Pack text) change) async {
    final id = pack.info.id, cancel = CancellationToken();
    await _inTurn(id, cancel, () async {
      if (!has(id)) throw UserError(tr('The text "{0}" is not installed', [id]));
      await _change(id, cancel, (bytes) async {
        final now = Pack.open(bytes);
        // The places of the readings are counted in words.
        if (!_sameWords(now, pack)) {
          throw UserError(tr('The text has changed meanwhile. Open it again.'));
        }
        return change(now);
      });
    });
  }

  static bool _sameWords(Pack a, Pack b) {
    if (a.tokenCount != b.tokenCount || a.passageCount != b.passageCount) return false;
    for (var p = 0; p < a.passageCount; p++) {
      if (a.start(p) != b.start(p)) return false;
    }
    return true;
  }

  /// How often each text was stored.
  final _versions = <String, int>{};

  /// Stores what [work] makes of the text [id], and does the work again if
  /// another text took its place meanwhile.
  Future<void> _change(
    String id,
    CancellationToken cancel,
    Future<Uint8List> Function(Uint8List text) work,
  ) async {
    while (true) {
      cancel.throwIfCancelled();
      final version = _versions[id];
      final bytes = await work(await _bytes(id));
      cancel.throwIfCancelled();
      if (!has(id)) return;
      if (_versions[id] == version) return add(bytes);
    }
  }

  Future<void> _findLemmas(String id, CancellationToken cancel) async {
    final info = packById(id)!;
    if ((await lemmaSources(this, info)).isEmpty) await install(formsFor(info)!, cancel: cancel);
    cancel.throwIfCancelled();
    if (inflectionFor(info) case final tables? when _allowed(tables) && !has(tables.info().id)) {
      try {
        await install(tables, cancel: cancel);
      } on CancelledException {
        rethrow;
      } on Exception {
        // They make it better, but it works without them.
      }
    }
    await _change(
      id,
      cancel,
      (text) async => _addTo((
        add: build.Addition.lemmas,
        text: text,
        sources: [for (final s in await lemmaSources(this, info)) await _bytes(s)],
        read: null,
      ), cancel: cancel),
    );
  }

  /// The texts that [correct] would compare [item] with, the longest ones first.
  List<ShelfItem> _correctors(ShelfItem item) {
    final ids = {for (final p in correctionSources(this, item.info)) p.id};
    return [
      for (final i in items)
        if (ids.contains(i.info.id)) i,
    ]..sort((a, b) => b.words - a.words);
  }

  /// The texts to correct the text [id] by, the longest first.
  Future<List<Uint8List>> _correctorsOf(String id) async {
    final sources = <Uint8List>[];
    // More words than these make it slower, and hardly better.
    var words = 0;
    for (final i in _correctors(itemById(id)!)) {
      if (words > 3000000) break;
      words += i.words;
      sources.add(await _bytes(i.info.id));
    }
    return sources;
  }

  bool _hasCorrectors(ShelfItem item) =>
      _correctors(item).fold(0, (n, i) => n + i.words) >= correctionWords;

  /// Whether [item] has abbreviations, and there are texts that tell what they stand for.
  bool canWriteOut(ShelfItem item) => item.abbreviations && _hasCorrectors(item);

  /// Writes out the abbreviations of the text [id] beside what is printed, and tells how
  /// many words that are.
  Future<int> writeOut(String id) async {
    final cancel = CancellationToken();
    await _inTurn(id, cancel, () async {
      if (!has(id)) return;
      final sources = await _correctorsOf(id);
      await _change(
        id,
        cancel,
        (text) => _addTo((
          add: build.Addition.abbreviations,
          text: text,
          sources: sources,
          read: null,
        ), cancel: cancel),
      );
    });
    return has(id) ? wordsWrittenOut(await open(id)) : 0;
  }

  /// Whether a program read [item] from pictures, and there are texts to correct it by.
  bool canCorrect(ShelfItem item) =>
      isScanned(item.info) && !isCorrected(item.info) && _hasCorrectors(item);

  /// Stores a copy of the text [id] with its misread words corrected, and tells how many
  /// words that are.
  Future<int> correct(String id) async {
    final sources = await _correctorsOf(id);
    final bytes = await _addTo((
      add: build.Addition.corrections,
      text: await _bytes(id),
      sources: sources,
      read: null,
    ));
    await add(bytes);
    return correctedWords(Pack.open(bytes));
  }

  /// Adds the vowel points or accents that the writing of a text leaves out.
  /// Downloads a text that has them if there is none to learn from. A model that
  /// is installed reads the words that such texts leave in doubt.
  /// An explicitly selected model can also run without downloading a source.
  Future<void> addPoints(String id, {bool mishnah = false, MarkModel? selected}) =>
      _adding(id, AidKind.points, (cancel) => _addPoints(id, cancel, mishnah, selected));

  Future<void> _addPoints(
    String id,
    CancellationToken cancel,
    bool mishnah,
    MarkModel? selected,
  ) async {
    final info = packById(id)!, entry = marksFor(info)!;
    if (selected != null) {
      if (mishnah ||
          !markModelsFor(info.language).contains(selected) ||
          !installedModels.contains(selected.id)) {
        throw StateError('Choose an installed vowel model for this language.');
      }
    } else if (markSources(this, info.language, but: id).isEmpty) {
      await install(entry, cancel: cancel);
    }
    final normal = selected ?? markModelFor(this, info.language);
    if (mishnah && normal?.id != mishnahRules.id) {
      throw StateError('Install marks-older-hebrew-rules for Kaufmann readings.');
    }
    final model = mishnah ? mishnahRules : normal;
    // Who chooses the readings of Kaufmann wants those, not what the model makes of them.
    final helper = mishnah || selected != null ? null : helperOf(this, model, info.language);
    await _change(id, cancel, (text) async {
      final read = model == null
          ? null
          : await readByModel(
              this,
              model,
              Pack.open(text),
              helper: helper,
              onProgress: (done) {
                cancel.throwIfCancelled();
                adding[(id, AidKind.points)] = done;
                progress.setAdding((id, AidKind.points), done);
              },
            );
      Future<Uint8List> learn(Uint8List text) async {
        cancel.throwIfCancelled();
        return _addTo((
          add: build.Addition.points,
          text: text,
          sources: [for (final s in markSources(this, info.language, but: id)) await _bytes(s)],
          read: read,
        ), cancel: cancel);
      }

      Uint8List marked;
      try {
        marked = await learn(text);
      } on UserError {
        // What is installed may be written without them, too.
        if (selected != null || has(entry.info().id)) rethrow;
        await install(entry, cancel: cancel);
        // In browsers, the first attempt has given its bytes away.
        marked = await learn(await _bytes(id));
      }
      // The text may have been downloaded anew since the reader chose.
      return choices[id] == null ? marked : _putBack(id, marked, cancel);
    });
  }

  /// Shows [reading] for the words [tokens] from now on, one of those that were
  /// named beside the marks of a program.
  Future<Pack> chooseReading(String id, List<int> tokens, String reading) async {
    final cancel = CancellationToken(), choice = utf8.encode(jsonEncode([tokens, reading]));
    await _inTurn(id, cancel, () async {
      if (!has(id)) return;
      await _change(
        id,
        cancel,
        (text) => _addTo((
          add: build.Addition.reading,
          text: text,
          sources: [Uint8List.fromList(choice)],
          read: null,
        ), cancel: cancel),
      );
    });
    final pack = await open(id);
    choices[id] = choicesToJson(chosenReadings(pack));
    await _save('choices.json', choices);
    return pack;
  }

  /// The readings that the user chose, by text. As notes, they outlast its file.
  Choices choices = {};

  /// Stores how a reader corrected the links between two texts, and gives the
  /// one that holds them.
  Future<Pack> correctLinks(LinkChange change) async {
    final id = change.stored, cancel = CancellationToken();
    await _inTurn(id, cancel, () async {
      if (!has(id)) return;
      await _change(
        id,
        cancel,
        (text) async => _addTo((
          add: build.Addition.links,
          text: text,
          sources: [await _bytes(change.source), linksToJson(change.links)],
          read: null,
        ), cancel: cancel),
      );
    });
    return open(id);
  }

  /// Exports word-level alignments (including reader edits, unaligned spans,
  /// and provenance) between [sourceId] and [targetId] as a portable
  /// [AlignmentExchangeDocument] (`EVD-02`).
  Future<AlignmentExchangeDocument> exportAlignmentExchange(
    String sourceId,
    String targetId, {
    bool includeUnaligned = true,
  }) async {
    if (!has(sourceId) || !has(targetId)) {
      throw UserError('Install both editions before exporting alignments.');
    }
    final first = await open(sourceId);
    final second = await open(targetId);
    // Preserve the stored direction when links reside on the first pack.
    final (
      source,
      target,
    ) = linkLayerBetween(first, second) == null && linkLayerBetween(second, first) != null
        ? (second, first)
        : (first, second);
    return AlignmentExchangeDocument.extractWordLinks(
      source,
      target,
      includeUnaligned: includeUnaligned,
    );
  }

  /// Imports a portable [AlignmentExchangeDocument] JSON payload, merges it
  /// with local alignments according to [policy], and persists accepted edits
  /// into the target edition's corrected link layer (`EVD-02`).
  Future<AlignmentMergeResult> importAlignmentExchange(
    String jsonText, {
    AlignmentConflictResolution policy = AlignmentConflictResolution.keepReaderEdits,
  }) async {
    final AlignmentExchangeDocument incoming;
    try {
      incoming = AlignmentExchangeDocument.decodeJson(jsonText);
    } on FormatException catch (e) {
      throw UserError('Invalid alignment exchange file: ${e.message}');
    }
    final sourceId = incoming.provenance.sourceEditionId;
    final targetId = incoming.provenance.targetEditionId;
    if (!has(sourceId) || !has(targetId)) {
      throw UserError('Alignment file requires installed editions "$sourceId" and "$targetId".');
    }
    final source = await open(sourceId);
    final target = await open(targetId);
    final local = AlignmentExchangeDocument.extractWordLinks(
      source,
      target,
      includeUnaligned: true,
    );
    final localByAnchor = {for (final u in local.units) u.anchorKey: u};
    final result = local.merge(incoming, policy: policy);

    // Apply all reader-edited units plus any newly added or policy-accepted incoming units.
    final toApply = [
      for (final u in result.document.units)
        if (u.editedByReader ||
            !localByAnchor.containsKey(u.anchorKey) ||
            localByAnchor[u.anchorKey]!.conflictKey != u.conflictKey)
          u,
    ];
    final changes = AlignmentExchangeDocument(
      schemaVersion: result.document.schemaVersion,
      provenance: result.document.provenance,
      units: toApply,
    ).toLinkChanges(source, target);
    if (changes.isNotEmpty) {
      await correctLinks((stored: targetId, source: sourceId, links: changes));
    }
    return result;
  }

  /// Adds what each word means at its place. Downloads the dictionary that
  /// knows it if it is not there yet.
  Future<void> addMeanings(String id) =>
      _adding(id, AidKind.meanings, (cancel) => _addMeanings(id, cancel));

  Future<void> _addMeanings(String id, CancellationToken cancel) async {
    final text = packById(id)!;
    final entry = meaningsFor(text, readers: readers)!, dictionary = entry.info().id;
    if (!has(dictionary)) await install(entry, cancel: cancel);
    await _change(
      id,
      cancel,
      (text) async => _addTo((
        add: build.Addition.meanings,
        text: text,
        sources: [await _bytes(dictionary)],
        read: null,
      ), cancel: cancel),
    );
  }

  /// Takes over the analysis of another [edition] of the same work, which is
  /// downloaded if it is not there yet.
  Future<void> addAnalysisOf(String id, CatalogueEntry edition) =>
      _adding(id, AidKind.edition, (cancel) async {
        final other = edition.info().id;
        if (!has(other)) await install(edition, cancel: cancel);
        await _change(
          id,
          cancel,
          (text) async => _addTo((
            add: build.Addition.analysis,
            text: text,
            sources: [await _bytes(other)],
            read: null,
          ), cancel: cancel),
        );
      });

  /// Finds class, form and syntax of each word, or the names, as the [model]
  /// can. Downloads it if it is not there yet.
  Future<void> addAnalysis(String id, AnalysisModel model) {
    final kind = model.names ? AidKind.names : AidKind.analysis;
    return _adding(id, kind, (cancel) async {
      if (!installedModels.contains(model.id)) await getModel(model, cancel: cancel);
      await _change(id, cancel, (text) {
        var told = 0.0;
        return _models.analyse(text, model, (done) {
          if (done - told < 0.01) return;
          adding[(id, kind)] = told = done;
          progress.setAdding((id, kind), told);
        }, cancel: cancel);
      });
    });
  }

  @override
  Future<Uint8List> analyse(Uint8List text, AnalysisModel model) =>
      _models.analyse(text, model, (_) {});

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) =>
      _models.mark(model, texts);

  Future<Uint8List> _bytes(String id) async =>
      await _storage.read('$id.folio') ??
      (throw UserError(tr('The text "{0}" is not installed', [id])));

  @override
  Future<void> store(Uint8List bytes) => add(bytes);

  Future<void> add(Uint8List bytes) async {
    final pack = Pack.open(bytes);
    final id = pack.info.id;
    if (await _outdates(pack)) await _dropPrepared(id);
    final reading = await _readingPlace(id);
    // Whoever reads the text while it is written cannot know which one it gets.
    void count() => _versions[id] = (_versions[id] ?? 0) + 1;
    count();
    await _storage.write('$id.folio', bytes);
    count();
    _forget(id);
    _keep(id, pack, bytes.length);
    await _keepPlaces(pack, reading);
    final item = ShelfItem.of(pack);
    items = has(id) ? [for (final i in items) i.info.id == id ? item : i] : [...items, item];
    await _saveIndex();
    library.notify();
    notifyListeners();
  }

  /// The passage of [id] that was read last, as a mark, if it is still known.
  Future<Mark?> _readingPlace(String id) async {
    final ref = places[id];
    if (ref == null || !has(id)) return null;
    try {
      final before = await openTransient(id);
      return switch (before.find(ref)) {
        [final passage, ...] when before.refs[passage] == ref => Mark.at(before, passage),
        _ => null,
      };
    } catch (_) {
      // A file that cannot be read is about to be replaced by one that can.
      return null;
    }
  }

  /// Lets marks and the place read last ([reading]) follow their passages into [pack], which may
  /// number them in another way than the edition that was here.
  Future<void> _keepPlaces(Pack pack, Mark? reading) async {
    final id = pack.info.id;
    if (reading != null) {
      final now = marksIn(pack, [reading]).single.ref;
      if (now != reading.ref && places[id] == reading.ref) {
        places[id] = now;
        await saveSettings(quiet: true);
      }
    }
    final before = marks.where((m) => m.text == id).toList();
    if (before.isEmpty) return;
    final now = marksIn(pack, before);
    if (identical(now, before)) return;
    marks = [...marks.where((m) => m.text != id), ...now];
    await _saveMarks();
  }

  // A single atomic storage write keeps the ordered layers and their IDs
  // together on both IndexedDB and disk. Each layer retains its own header.
  @override
  Future<List<GraphOverlay>> overlaysOf(String textId) async {
    final data = await _storage.read('$textId.layers');
    if (data == null) return const [];
    final bytes = ByteData.sublistView(data);
    final layers = <GraphOverlay>[];
    for (var start = 0; start < data.length;) {
      final length = bytes.getUint32(start, Endian.little);
      start += 4;
      layers.add(GraphOverlay.open(Uint8List.sublistView(data, start, start + length)));
      start += length;
    }
    return layers;
  }

  Future<void> _writeLayers(String id, List<GraphOverlay> layers) async {
    if (layers.isEmpty) return _storage.delete('$id.layers');
    final data = BytesBuilder(copy: false);
    for (final layer in layers) {
      final size = ByteData(4)..setUint32(0, layer.bytes.length, Endian.little);
      data.add(size.buffer.asUint8List());
      data.add(layer.bytes);
    }
    await _storage.write('$id.layers', data.takeBytes());
  }

  @override
  Future<void> saveOverlay(String textId, Uint8List bytes) async {
    final layer = GraphOverlay.open(bytes);
    checkOverlayAnchor(await open(textId), layer);
    final layers = await overlaysOf(textId);
    await _writeLayers(textId, [
      for (final o in layers)
        if (o.info.id != layer.info.id) o,
      layer,
    ]);
  }

  @override
  Future<bool> deleteOverlay(String textId, String overlayId) async {
    final layers = await overlaysOf(textId);
    final keep = layers.where((o) => o.info.id != overlayId).toList();
    if (keep.length == layers.length) return false;
    await _writeLayers(textId, keep);
    return true;
  }

  Future<void> remove(String id) async {
    items = [
      for (final i in items)
        if (i.info.id != id) i,
    ];
    _forget(id);
    recentTexts.remove(id);
    preferredSources.remove(id);
    studyTasks.remove(id);
    views.remove(id);
    if (quranReading == id) quranReading = null;
    if (quranParallel == id) quranParallel = null;
    beside.removeWhere((a, b) => a == id || b == id || stateOfId(b)?.$1 == id);
    for (final partner in parallelHistory.partners(id)) {
      await forgetComparison(id, partner);
    }
    parallelHistory.removeEdition(id);
    _alignmentCache.removeWhere((k, v) => k.$1 == id || k.$2 == id || v.$2 == id);
    await _saveIndex();
    await saveSettings(quiet: true);
    await _storage.delete('$id.folio');
    await _storage.delete('$id.layers');
    final base = LocalScans.base(id);
    if (base != null && !has(base) && !has('$base-reading')) await scans.delete(base);
    await _dropPrepared(id);
    library.notify();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _languageRequest++;
    // Disposing a shelf must never open a model store just to close it.
    if (_openedModels case Closeable store) unawaited(store.close());
    for (final t in [
      ..._downloadCancels.values,
      ..._modelCancels.values,
      ..._linkCancels.values,
      ..._addCancels.values,
    ]) {
      t.cancel();
    }
    arabicStudy.dispose();
    appearance.dispose();
    library.dispose();
    marksNotifier.dispose();
    sessions.dispose();
    progress.dispose();
    super.dispose();
  }
}

/// Makes the shelf available to all pages.
class ShelfScope extends InheritedNotifier<Shelf> {
  const ShelfScope({super.key, required Shelf shelf, required super.child})
    : super(notifier: shelf);

  static Shelf of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShelfScope>()!.notifier!;

  /// Returns the [Shelf] if a [ShelfScope] is present above [context].
  static Shelf? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShelfScope>()?.notifier;

  /// Reads the [Shelf] without subscribing [context] to rebuilds.
  static Shelf read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ShelfScope>()!.notifier!;

  /// Reads the [Shelf] without subscribing if a [ShelfScope] is present.
  static Shelf? maybeRead(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ShelfScope>()?.notifier;
}

/// What went wrong, in words for the reader.
String explain(Object error) => switch (error) {
  UserError(:final message) => trMessage(message),
  FormatException(:final message) => trMessage(message),
  _ => trMessage('$error'),
};

/// Cross-platform [StudyJobStore] backed by [Storage] (local files on desktop/
/// mobile, IndexedDB on web) so background study checkpoints survive restarts
/// everywhere (STUDY-02).
class _StorageStudyJobStore implements StudyJobStore {
  _StorageStudyJobStore(this._storage);

  final Storage _storage;
  static const _indexSlot = 'study_jobs.index.json';
  static String _jobSlot(String jobId) => 'study_job.$jobId.json';

  Future<Set<String>> _readIndex() async {
    final raw = await _storage.read(_indexSlot);
    if (raw == null) return <String>{};
    try {
      final decoded = jsonDecode(utf8.decode(raw));
      if (decoded is List<Object?>) {
        return {
          for (final item in decoded)
            if (item is String && isValidStudyJobId(item)) item,
        };
      }
    } on FormatException {
      // Recover cleanly from a corrupt index slot.
    }
    return <String>{};
  }

  Future<void> _writeIndex(Set<String> ids) async {
    final sorted = ids.toList()..sort();
    await _storage.write(_indexSlot, Uint8List.fromList(utf8.encode(jsonEncode(sorted))));
  }

  @override
  Future<StudyJobRecord?> readJob(String jobId) async {
    if (!isValidStudyJobId(jobId)) {
      throw FormatException('Invalid study job id "$jobId"');
    }
    final raw = await _storage.read(_jobSlot(jobId));
    if (raw == null) return null;
    final decoded = jsonDecode(utf8.decode(raw));
    if (decoded is! Map<Object?, Object?>) return null;
    return StudyJobRecord.fromJson(decoded.cast<String, Object?>());
  }

  @override
  Future<void> writeJob(StudyJobRecord record) async {
    if (!isValidStudyJobId(record.jobId)) {
      throw FormatException('Invalid study job id "${record.jobId}"');
    }
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(record.toJson())));
    await _storage.write(_jobSlot(record.jobId), bytes);
    final ids = await _readIndex();
    if (ids.add(record.jobId)) {
      await _writeIndex(ids);
    }
  }

  @override
  Future<bool> deleteJob(String jobId) async {
    if (!isValidStudyJobId(jobId)) {
      throw FormatException('Invalid study job id "$jobId"');
    }
    final ids = await _readIndex();
    final existed = ids.remove(jobId) || await _storage.read(_jobSlot(jobId)) != null;
    await _storage.delete(_jobSlot(jobId));
    await _writeIndex(ids);
    return existed;
  }

  @override
  Future<List<StudyJobRecord>> listJobs() async {
    final ids = await _readIndex();
    final out = <StudyJobRecord>[];
    for (final id in ids) {
      try {
        final rec = await readJob(id);
        if (rec != null) out.add(rec);
      } on FormatException {
        // Skip corrupt checkpoint entries cleanly.
      }
    }
    out.sort((a, b) => b.updatedAtIso.compareTo(a.updatedAtIso));
    return out;
  }
}

/// Cross-platform [StandoffAlignmentStore] backed by [Storage] (local files on
/// desktop/mobile, IndexedDB on web) storing compact gzipped `.align.json.gz`
/// bytes so stand-off alignments survive restarts everywhere (`PAIR-05`).
class _StorageStandoffAlignmentStore implements StandoffAlignmentStore {
  _StorageStandoffAlignmentStore(this._storage);

  final Storage _storage;
  static const _indexSlot = 'standoff_align.index.json';
  static String _pairSlot(String pairKey) => 'standoff_align.$pairKey.gz';

  Future<Set<String>> _readIndex() async {
    final raw = await _storage.read(_indexSlot);
    if (raw == null) return <String>{};
    try {
      final decoded = jsonDecode(utf8.decode(raw));
      if (decoded is List<Object?>) {
        return {
          for (final item in decoded)
            if (item is String && isValidStandoffPairKey(item)) item,
        };
      }
    } on FormatException {
      // Recover cleanly from a corrupt index slot.
    }
    return <String>{};
  }

  Future<void> _writeIndex(Set<String> keys) async {
    final sorted = keys.toList()..sort();
    await _storage.write(_indexSlot, Uint8List.fromList(utf8.encode(jsonEncode(sorted))));
  }

  @override
  Future<AlignmentExchangeDocument?> readAlignment(String editionA, String editionB) async {
    final key = standoffPairKey(editionA, editionB);
    final raw = await _storage.read(_pairSlot(key));
    if (raw == null) return null;
    return decodeStandoffAlignmentBytes(raw);
  }

  @override
  Future<void> writeAlignment(AlignmentExchangeDocument doc) async {
    final key = standoffPairKey(doc.provenance.sourceEditionId, doc.provenance.targetEditionId);
    final bytes = encodeStandoffAlignmentGzip(doc);
    await _storage.write(_pairSlot(key), bytes);
    final keys = await _readIndex();
    if (keys.add(key)) {
      await _writeIndex(keys);
    }
  }

  @override
  Future<bool> deleteAlignment(String editionA, String editionB) async {
    final key = standoffPairKey(editionA, editionB);
    final keys = await _readIndex();
    final existed = keys.remove(key) || await _storage.read(_pairSlot(key)) != null;
    await _storage.delete(_pairSlot(key));
    await _writeIndex(keys);
    return existed;
  }

  @override
  Future<List<AlignmentExchangeDocument>> listAlignments({String? editionId}) async {
    final filter = editionId?.trim() ?? '';
    final keys = (await _readIndex()).toList()..sort();
    final out = <AlignmentExchangeDocument>[];
    for (final key in keys) {
      final raw = await _storage.read(_pairSlot(key));
      if (raw == null) continue;
      try {
        final doc = decodeStandoffAlignmentBytes(raw);
        if (filter.isEmpty ||
            doc.provenance.sourceEditionId == filter ||
            doc.provenance.targetEditionId == filter) {
          out.add(doc);
        }
      } on FormatException {
        // Skip corrupt alignment entries cleanly.
      }
    }
    return out;
  }
}

/// Cross-platform [CommentaryMapStore] backed by [Storage] (local files on
/// desktop/mobile, IndexedDB on web) storing compact gzipped
/// `.commentary-map.json.gz` payloads for any base text & commentary tradition.
class _StorageCommentaryMapStore implements CommentaryMapStore {
  _StorageCommentaryMapStore(this._storage);

  final Storage _storage;
  static const _indexSlot = 'commentary_map.index.json';
  static String _mapSlot(String id) => 'commentary_map.$id.gz';

  Future<Set<String>> _readIndex() async {
    final raw = await _storage.read(_indexSlot);
    if (raw == null) return <String>{};
    try {
      final decoded = jsonDecode(utf8.decode(raw));
      if (decoded is List<Object?>) {
        return {
          for (final item in decoded)
            if (item is String && isValidCommentaryMapId(item)) item,
        };
      }
    } on FormatException {
      // Recover cleanly from a corrupt index slot.
    }
    return <String>{};
  }

  Future<void> _writeIndex(Set<String> ids) async {
    final sorted = ids.toList()..sort();
    await _storage.write(_indexSlot, Uint8List.fromList(utf8.encode(jsonEncode(sorted))));
  }

  @override
  Future<CommentaryMapDocument?> readMap(String id) async {
    if (!isValidCommentaryMapId(id)) return null;
    final raw = await _storage.read(_mapSlot(id));
    if (raw == null) return null;
    return decodeCommentaryMapBytes(raw, fallbackId: id);
  }

  @override
  Future<void> writeMap(CommentaryMapDocument doc) async {
    if (!isValidCommentaryMapId(doc.id)) {
      throw FormatException('Unsafe commentary map id "${doc.id}"');
    }
    await _storage.write(_mapSlot(doc.id), encodeCommentaryMapGzip(doc));
    final ids = await _readIndex();
    if (ids.add(doc.id)) {
      await _writeIndex(ids);
    }
  }

  @override
  Future<bool> deleteMap(String id) async {
    if (!isValidCommentaryMapId(id)) return false;
    final ids = await _readIndex();
    final existed = ids.remove(id) || await _storage.read(_mapSlot(id)) != null;
    await _storage.delete(_mapSlot(id));
    await _writeIndex(ids);
    return existed;
  }

  @override
  Future<List<CommentaryMapDocument>> listMaps({
    String? packId,
    String? workId,
    Iterable<String> packIds = const [],
  }) async {
    final hasFilter =
        (packId != null && packId.trim().isNotEmpty) ||
        (workId != null && workId.trim().isNotEmpty) ||
        packIds.any((p) => p.trim().isNotEmpty);
    final ids = (await _readIndex()).toList()..sort();
    final out = <CommentaryMapDocument>[];
    for (final id in ids) {
      final raw = await _storage.read(_mapSlot(id));
      if (raw == null) continue;
      try {
        final doc = decodeCommentaryMapBytes(raw, fallbackId: id);
        if (!hasFilter || doc.matchesWork(packId: packId, workId: workId, packIds: packIds)) {
          out.add(doc);
        }
      } on FormatException {
        // Skip corrupt map entries cleanly.
      }
    }
    return out;
  }
}
