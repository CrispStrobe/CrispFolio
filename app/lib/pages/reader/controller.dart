import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry, catalogue, stateOfId;
import 'package:folio_tools/folio_tools.dart' show TextTranslation, UserError, machineId;

import '../../data/reading_view.dart';
import '../../data/reading_workspace.dart';
import '../../data/shelf.dart';
import '../../parts/details.dart';
import '../../words/words.dart';

/// Outcome of attempting to show another text beside the current one.
sealed class BesideOutcome {
  const BesideOutcome();
}

final class BesideCleared extends BesideOutcome {
  const BesideCleared();
}

final class BesideShown extends BesideOutcome {
  const BesideShown(this.pack, {required this.isMachine});
  final Pack pack;
  final bool isMachine;
}

final class BesideNeedsMatching extends BesideOutcome {
  const BesideNeedsMatching(this.other);
  final PackInfo other;
}

final class BesideIncompatible extends BesideOutcome {
  const BesideIncompatible(this.other);
  final PackInfo other;
}

/// Outcome of opening editions requested by a shareable link alongside the
/// base text, without silently substituting missing or incompatible editions.
class CompareResult {
  const CompareResult({
    this.opened = const [],
    this.commentaries = const [],
    this.missing = const [],
    this.incompatible = const [],
  });

  final List<Pack> opened;
  final List<PackInfo> commentaries;
  final List<String> missing;
  final List<PackInfo> incompatible;
}

/// Manages reading position, jump history, parallel text selection, cited
/// ranges, detail selection, and word-link highlights for a single open [Pack].
class ReaderController extends ChangeNotifier {
  ReaderController({
    required Pack pack,
    required this.shelf,
    String? ref,
    String? endRef,
    Query? query,
  }) : _pack = pack,
       marked = {for (final h in query?.run(pack) ?? const <Hit>[]) h.passage: h.spans} {
    final trimmedRef = ref?.trim();
    final trimmedEnd = endRef?.trim();
    if (trimmedRef != null && trimmedRef.isNotEmpty) {
      if (trimmedEnd != null && trimmedEnd.isNotEmpty && trimmedEnd != trimmedRef) {
        final combined = '$trimmedRef-$trimmedEnd';
        var found = pack.find(combined);
        if (found.isEmpty) found = pack.resolve(combined);
        if (found.isNotEmpty) {
          _anchor = found.first;
          _citedRange = (start: found.first, end: found.last);
        } else {
          final startFound = pack.resolve(trimmedRef);
          final endFound = pack.resolve(trimmedEnd);
          if (startFound.isNotEmpty && endFound.isNotEmpty && startFound.first <= endFound.last) {
            _anchor = startFound.first;
            _citedRange = (start: startFound.first, end: endFound.last);
          } else if (startFound.isNotEmpty) {
            _anchor = startFound.first;
            _missingRef = trimmedEnd;
          } else {
            _anchor = 0;
            _missingRef = combined;
          }
        }
      } else {
        var found = pack.find(trimmedRef);
        if (found.isEmpty) found = pack.resolve(trimmedRef);
        if (found.isNotEmpty) {
          _anchor = found.first;
          if (found.length > 1) {
            _citedRange = (start: found.first, end: found.last);
          }
        } else {
          _anchor = 0;
          _missingRef = trimmedRef;
        }
      }
    } else {
      final target = shelf.places[pack.info.id];
      _anchor = target == null ? 0 : pack.find(target).firstOrNull ?? 0;
    }
    current = ValueNotifier<int>(_anchor);
  }

  final Shelf shelf;
  Pack _pack;
  Pack get pack => _pack;
  PackInfo get info => _pack.info;

  /// Search hits to highlight, by passage index.
  final Map<int, List<Span>> marked;

  /// The list grows in both directions from this passage.
  late int _anchor;
  int get anchor => _anchor;

  /// Passage currently at the top of the viewport.
  late final ValueNotifier<int> current;

  /// Inclusive passage indices of a cited range opened by link or Go To.
  ({int start, int end})? _citedRange;
  ({int start, int end})? get citedRange => _citedRange;

  /// Reference that could not be found in [pack] when opened by link.
  String? _missingRef;
  String? get missingRef => _missingRef;

  /// Commentaries explicitly requested in the opening link.
  List<PackInfo> _requestedCommentaries = const [];
  List<PackInfo> get requestedCommentaries => _requestedCommentaries;

  /// Edition IDs requested in the opening link that are not installed.
  List<String> _missingCompared = const [];
  List<String> get missingCompared => _missingCompared;

  /// Editions requested in the opening link that share no passages with [pack].
  List<PackInfo> _incompatibleCompared = const [];
  List<PackInfo> get incompatibleCompared => _incompatibleCompared;

  bool get hasLinkNotices =>
      _missingCompared.isNotEmpty || _incompatibleCompared.isNotEmpty || _missingRef != null;

  bool isInCitedRange(int passage) {
    final range = _citedRange;
    return range != null && passage >= range.start && passage <= range.end;
  }

  String? get citedRangeStartRef => _citedRange == null ? null : _pack.refs[_citedRange!.start];

  String? get citedRangeEndRef => _citedRange == null || _citedRange!.start == _citedRange!.end
      ? null
      : _pack.refs[_citedRange!.end];

  void setCitedRange(int start, int end) {
    final lo = start <= end ? start : end;
    final hi = start <= end ? end : start;
    if (lo < 0 || hi >= _pack.passageCount) return;
    _citedRange = (start: lo, end: hi);
    _missingRef = null;
    _notifyLayout();
  }

  void clearCitedRange() {
    if (_citedRange == null) return;
    _citedRange = null;
    _notifyLayout();
  }

  void dismissLinkNotices() {
    if (!hasLinkNotices) return;
    _missingCompared = const [];
    _incompatibleCompared = const [];
    _missingRef = null;
    _notifyLayout();
  }

  Detail? _detail;
  Detail? get detail => _detail;

  bool _following = false;
  bool get following => _following;

  /// Incremented on every [detail] or [following] change so only the study pane
  /// and affected passage rows rebuild when tapping a word or following study.
  final detailChanges = ValueNotifier<int>(0);

  /// Incremented on structural reader changes (pack, parallel texts, view,
  /// anchor, cited range, link notices, or opening/closing the detail pane).
  final layoutChanges = ValueNotifier<int>(0);

  (Pack, Set<int>)? _cachedCounterparts;
  Detail? _counterpartsDetail;
  Pack? _counterpartsBeside;
  Pack? _counterpartsPack;

  void _notifyLayout() {
    layoutChanges.value++;
    detailChanges.value++;
    notifyListeners();
  }

  void _notifyDetail({required bool structural}) {
    if (structural) layoutChanges.value++;
    detailChanges.value++;
    notifyListeners();
  }

  Detail get currentStudy => Detail.passage(
    _pack,
    current.value,
    commentaryIds: requestedCommentaries.isEmpty
        ? null
        : [for (final p in requestedCommentaries) p.id],
  );

  void followStudy() {
    final wasNull = _detail == null;
    _following = true;
    _detail = currentStudy;
    _notifyDetail(structural: wasNull);
  }

  /// Update after scrolling settles so that intermediate verses do not start
  /// new lookups while the text is moving.
  void settleStudy() {
    if (_following && _detail?.passage != current.value) followStudy();
  }

  Pack? _beside;
  Pack? get beside => _beside;

  /// Additional Bible editions displayed alongside [_beside] in multi-column
  /// side-by-side comparison (e.g. Luther + Vulgate + Greek NT).
  final _extraColumns = <Pack>[];
  List<Pack> get extraColumns =>
      _extraColumns.isEmpty ? const [] : List.unmodifiable(_extraColumns);

  /// All texts chosen to stand beside [pack].
  List<Pack> get compared =>
      _beside == null && _extraColumns.isEmpty ? const [] : [?_beside, ..._extraColumns];

  /// Those of them that [view] has room for: only columns show more than one.
  List<Pack> comparedIn(ReadingView view) => switch (view) {
    ReadingView.text => const [],
    ReadingView.columns => compared,
    ReadingView.words || ReadingView.lines => [?_beside],
  };

  final _earlier = <int>[];
  final _later = <int>[];

  bool get canGoBack => _earlier.isNotEmpty;
  bool get canGoForward => _later.isNotEmpty;

  bool get isMachine => Shelf.isMachine(info.id);

  /// Updates the open pack when analysis or links are added to it in place.
  void updatePack(Pack next) {
    if (identical(_pack, next)) return;
    final previous = _pack;
    _pack = next;
    final d = _detail;
    if (_following) {
      _detail = currentStudy;
    } else if (d != null) {
      bool stays(int passage) =>
          passage < next.passageCount && next.refs[passage] == previous.refs[passage];
      _detail = switch (d) {
        _ when !identical(d.pack, previous) => null,
        Detail(:final token?) => Detail.word(next, token),
        // Whoever changes a reading there goes on reading about the passage.
        Detail(:final passage, :final lastPassage) when stays(passage) && stays(lastPassage) =>
          Detail.range(next, passage, lastPassage, commentaryIds: d.commentaryIds),
        _ => null,
      };
    }
    _notifyLayout();
  }

  var _closed = false;

  /// Makes the texts of manuscripts that stand beside this edition anew after its readings were changed.
  Future<void> refreshStates() async {
    final fresh = <String, Pack?>{};
    for (final Pack(info: PackInfo(:id)) in compared) {
      if (stateOfId(id)?.$1 != info.id) continue;
      try {
        fresh[id] = await shelf.open(id);
      } on UserError {
        // Its last reading was taken out.
        fresh[id] = null;
      }
    }
    if (fresh.isEmpty || _closed) return;
    final now = [for (final p in compared) fresh.containsKey(p.info.id) ? fresh[p.info.id] : p]
        .nonNulls
        .toList();
    _beside = now.firstOrNull;
    _extraColumns
      ..clear()
      ..addAll(now.skip(1));
    if (fresh[shelf.beside[info.id]] == null && fresh.containsKey(shelf.beside[info.id])) {
      shelf.beside.remove(info.id);
    }
    _notifyLayout();
  }

  /// Updates the tracked top visible passage without rebuilding the full reader.
  void trackPassage(int passage) {
    if (passage >= 0 && passage < _pack.passageCount && current.value != passage) {
      current.value = passage;
    }
  }

  /// Jumps to [passage], recording the previous position in history.
  /// Returns true if the anchor changed.
  bool jump(int passage) {
    if (passage == current.value || passage < 0 || passage >= _pack.passageCount) return false;
    _earlier.add(current.value);
    _later.clear();
    _moveTo(passage);
    return true;
  }

  /// Returns to the previous jump location. Returns true if history moved.
  bool goBack() => _step(_earlier, _later);

  /// Moves forward in jump history. Returns true if history moved.
  bool goForward() => _step(_later, _earlier);

  bool _step(List<int> from, List<int> to) {
    if (from.isEmpty) return false;
    to.add(current.value);
    _moveTo(from.removeLast());
    return true;
  }

  void _moveTo(int passage) {
    _anchor = passage;
    current.value = passage;
    if (_following) _detail = currentStudy;
    savePlace();
    _notifyLayout();
  }

  /// Persists the current passage reference and returns it. When [persist] is
  /// false, updates the in-memory reading place without writing settings yet.
  String savePlace({bool persist = true}) {
    final ref = _pack.refs[current.value];
    shelf.places[info.id] = ref;
    if (persist) unawaited(shelf.saveSettings(quiet: true));
    return ref;
  }

  void selectDetail(Detail? detail) {
    if (!_following && identical(_detail, detail)) return;
    final structural = (_detail == null) != (detail == null);
    _following = false;
    _detail = detail;
    _notifyDetail(structural: structural);
  }

  void clearDetail() => selectDetail(null);

  /// How the text is shown given whether the viewport is [roomy].
  ReadingView viewFor({required bool roomy}) {
    final chosen = shelf.views[info.id];
    if (_beside == null) {
      return chosen == ReadingView.words ? ReadingView.words : ReadingView.text;
    }
    return chosen ?? (roomy ? ReadingView.columns : ReadingView.lines);
  }

  Pack? _othersPack;
  List<PackInfo>? _othersShelfPacks;
  List<PackInfo> _cachedOthers = const [];

  /// Texts of the same work (or Bibles for a Bible); derived texts come first, and what Migne
  /// printed beside this one.
  /// Unrelated authored works (e.g. Augustine vs Kant) are never offered as
  /// alignment candidates. For Bibles, original-language editions (`grc`, `hbo`,
  /// `la`) come first so scholars can directly compare a translation with its
  /// source.
  List<PackInfo> get others {
    final packs = shelf.packs;
    if (identical(_othersPack, _pack) && identical(_othersShelfPacks, packs)) {
      return _cachedOthers;
    }
    _othersPack = _pack;
    _othersShelfPacks = packs;
    final all = [
      for (final p in packs)
        if (isParallelCandidate(info, p)) p,
    ];
    if (info.references == 'bible') {
      all.sort((a, b) {
        final byRank = variantLanguageRank(a.language).compareTo(variantLanguageRank(b.language));
        if (byRank != 0) return byRank;
        return a.title.compareTo(b.title);
      });
      return _cachedOthers = all;
    }
    final volumes = sameVolume(info.id);
    bool made(PackInfo p) =>
        volumes.contains(p.id) || p.id.startsWith('${info.id}-') || p.id.endsWith('-as-${info.id}');
    return _cachedOthers = [...all.where(made), ...all.where((p) => !made(p))];
  }

  /// Whether [other] can stand beside this text as it is. A commentary has nothing on many lines,
  /// and much on others.
  bool _fitsBeside(Pack other) =>
      explains(other.info, info) || explains(info, other.info) || standTogether(_pack, other);

  static final Map<String, ({CatalogueEntry entry, bool storeSafe})> _coreBibleEntries = () {
    const wanted = {
      'sblgnt',
      'nestle1904',
      'wlc',
      'lxx-swete',
      'vulgata',
      'luther',
      'segond',
      'kjv',
    };
    final out = <String, ({CatalogueEntry entry, bool storeSafe})>{};
    for (final e in catalogue) {
      final i = e.info();
      if (wanted.contains(i.id)) {
        out.putIfAbsent(i.id, () => (entry: e, storeSafe: i.licence.storeSafe));
      }
    }
    return out;
  }();

  Pack? _suggestedPack;
  List<PackInfo>? _suggestedShelfPacks;
  String? _suggestedLanguage;
  bool? _suggestedForStore;
  List<CatalogueEntry> _cachedSuggestedBibles = const [];

  /// The original texts and the great versions of the Bible that are not
  /// installed yet, for the menu of texts to compare with. Only those that have
  /// what is read: the Hebrew Bible has no Gospels.
  List<CatalogueEntry> get suggestedBibles {
    if (info.references != 'bible') return const [];
    final packs = shelf.packs;
    final lang = appLanguage;
    final forStore = shelf.forStore;
    if (identical(_suggestedPack, _pack) &&
        identical(_suggestedShelfPacks, packs) &&
        _suggestedLanguage == lang &&
        _suggestedForStore == forStore) {
      return _cachedSuggestedBibles;
    }
    _suggestedPack = _pack;
    _suggestedShelfPacks = packs;
    _suggestedLanguage = lang;
    _suggestedForStore = forStore;
    final (old, young) = _testaments;
    final core = [
      if (young) ...['sblgnt', 'nestle1904'],
      if (old) ...['wlc', 'lxx-swete'],
      'vulgata',
      if (lang == 'de') 'luther',
      if (lang == 'fr') 'segond',
      'kjv',
    ];
    return _cachedSuggestedBibles = [
      for (final id in core)
        if (!shelf.has(id))
          if (_coreBibleEntries[id] case final found? when !forStore || found.storeSafe)
            found.entry,
    ];
  }

  Pack? _testamentsPack;
  (bool, bool) _cachedTestaments = (false, false);

  /// Whether the text has books of the Old and of the New Testament.
  (bool, bool) get _testaments {
    if (identical(_testamentsPack, _pack)) return _cachedTestaments;
    _testamentsPack = _pack;
    var hasOld = false, hasNew = false;
    final count = _pack.passageCount;
    for (var i = 0; i < count; i++) {
      final ref = _pack.refs[i];
      final dot = ref.indexOf('.');
      final book = dot < 0 ? ref : ref.substring(0, dot);
      if (inNewTestament(book)) {
        hasNew = true;
      } else {
        hasOld = true;
      }
      if (hasOld && hasNew) break;
    }
    return _cachedTestaments = (hasOld, hasNew);
  }

  /// Words of the other text that correspond to the currently selected word.
  (Pack, Set<int>)? get counterparts {
    if (identical(_counterpartsDetail, _detail) &&
        identical(_counterpartsBeside, _beside) &&
        identical(_counterpartsPack, _pack)) {
      return _cachedCounterparts;
    }
    _counterpartsDetail = _detail;
    _counterpartsBeside = _beside;
    _counterpartsPack = _pack;
    final word = _detail?.word, other = _beside;
    if (word == null || other == null || !linked(_pack, other)) {
      return _cachedCounterparts = null;
    }
    final (sourcePack, from, to) = word;
    return _cachedCounterparts = identical(sourcePack, _pack)
        ? (other, linkedTo(_pack, from, to, other))
        : (_pack, linkedTo(other, from, to, _pack));
  }

  /// Updates the reading view and pins the current passage as anchor.
  Future<void> setView(ReadingView view) async {
    shelf.views[info.id] = view;
    _anchor = current.value;
    _notifyLayout();
    await shelf.saveSettings();
  }

  /// Loads and attaches [id] beside the current text, or clears it when null.
  Future<BesideOutcome> setBeside(String? id, {bool save = true, required bool roomy}) async {
    if (save) {
      id == null ? shelf.beside.remove(info.id) : shelf.beside[info.id] = id;
      await shelf.saveSettings(quiet: true);
    }
    final other = id == null || !shelf.has(id) ? null : await shelf.open(id);
    if (other == null) {
      _anchor = current.value;
      _beside = null;
      _extraColumns.clear();
      _notifyLayout();
      return const BesideCleared();
    }
    // Whoever chooses a text wants to see it.
    if (save && viewFor(roomy: roomy) == ReadingView.text) shelf.views.remove(info.id);
    if (!_fitsBeside(other)) {
      shelf.beside.remove(info.id);
      if (info.references != 'bible') return BesideNeedsMatching(other.info);
      return BesideIncompatible(other.info);
    }
    // Rows change height, so hold on to the passage being read.
    _anchor = current.value;
    _beside = other;
    _extraColumns.removeWhere((p) => p.info.id == other.info.id);
    _notifyLayout();
    return BesideShown(other, isMachine: Shelf.isMachine(other.info.id));
  }

  ReadingWorkspace snapshot(String name, {required bool roomy}) => ReadingWorkspace(
    name: name.trim(),
    source: info.id,
    ref: _pack.refs[current.value],
    start: citedRangeStartRef,
    end: citedRangeEndRef,
    editions: [for (final p in compared) p.info.id, for (final c in requestedCommentaries) c.id],
    alignments: {for (final p in compared) p.info.id: ReadingWorkspace.alignment(_pack, p)},
    view: viewFor(roomy: roomy),
    preset: shelf.studyPreset,
    bySentence: shelf.bySentence,
  );

  /// Leave the current study untouched if its saved reference no longer resolves.
  /// Stale columns are cleared even when every requested edition is missing.
  Future<CompareResult?> restoreWorkspace(ReadingWorkspace item, {required bool roomy}) async {
    if (item.source != info.id) return null;
    int? resolve(String? ref) {
      if (ref == null) return null;
      final matches = _pack.find(ref);
      return matches.length == 1 && _pack.refs[matches.single] == ref ? matches.single : null;
    }

    final at = resolve(item.ref), start = resolve(item.start), end = resolve(item.end);
    if (at == null || item.start != null && start == null || item.end != null && end == null) {
      return null;
    }
    final result = await compareWith(item.editions, roomy: roomy, replace: true);
    if (_closed) return null;
    _citedRange = start == null ? null : (start: start, end: end ?? start);
    _missingRef = null;
    _detail = null;
    _following = false;
    shelf.studyPreset = item.preset;
    shelf.bySentence = item.bySentence;
    if (_beside == null) {
      shelf.beside.remove(info.id);
    } else {
      shelf.beside[info.id] = _beside!.info.id;
    }
    shelf.views[info.id] = item.view;
    if (current.value != at) {
      _earlier.add(current.value);
      _later.clear();
    }
    _anchor = current.value = at;
    savePlace(persist: false);
    notifyListeners();
    await shelf.saveSettings();
    return result;
  }

  /// Puts the texts with [ids] beside this one, as a link asks for: one in any
  /// view that shows two, and several compatible editions (Bibles, Plato
  /// Burnet + Loeb + Jowett, etc.) side by side in columns. Commentaries are
  /// tracked for the study-notes pane, and missing or incompatible editions are
  /// recorded explicitly without silently substituting another edition.
  Future<CompareResult> compareWith(
    Iterable<String> ids, {
    required bool roomy,
    bool replace = false,
  }) async {
    final others = <Pack>[];
    final commentaries = <PackInfo>[];
    final missing = <String>[];
    final incompatible = <PackInfo>[];
    for (final id in ids) {
      if (id == info.id) continue;
      final Pack other;
      if (shelf.has(id)) {
        other = await shelf.open(id);
      } else {
        // A shared reader link may refer to a machine translation that was
        // made on another device. Only use aligned material from this edition.
        final language = _pack.annotations
            .where((a) => a.type == 'machineTranslation')
            .map((a) => a.data['language'])
            .whereType<String>()
            .where((code) => machineId(info.id, code) == id)
            .firstOrNull;
        final supplied = language == null ? null : TextTranslation(_pack, language);
        if (supplied == null || supplied.done.isEmpty) {
          missing.add(id);
          continue;
        }
        other = Pack.open(supplied.build(id));
      }
      if ((other.info.references == 'commentary' && info.references == 'bible') ||
          (isTafsir(other) && isQuran(_pack))) {
        commentaries.add(other.info);
      } else if (_fitsBeside(other)) {
        others.add(other);
      } else {
        incompatible.add(other.info);
      }
    }
    if (_closed) return const CompareResult();
    if (replace) {
      _beside = null;
      _extraColumns.clear();
    }
    _requestedCommentaries = commentaries;
    _missingCompared = missing;
    _incompatibleCompared = incompatible;
    if (others.isNotEmpty) {
      if (others.length > 1) {
        shelf.views[info.id] = ReadingView.columns;
      } else if (viewFor(roomy: roomy) == ReadingView.text) {
        shelf.views.remove(info.id);
      }
      _anchor = current.value;
      _beside = others.first;
      _extraColumns
        ..clear()
        ..addAll(others.skip(1));
    }
    _notifyLayout();
    return CompareResult(
      opened: others,
      commentaries: commentaries,
      missing: missing,
      incompatible: incompatible,
    );
  }

  /// Toggles [id] in or out of multi-column parallel comparison (for Bibles as
  /// well as any other work with aligned editions, e.g. Plato Burnet + Loeb +
  /// Jowett).
  Future<BesideOutcome> toggleColumn(String id, {required bool roomy}) async {
    final view = viewFor(roomy: roomy);
    // What is chosen but not to be seen counts as not chosen.
    if (view == ReadingView.text) {
      _extraColumns.clear();
      return setBeside(id, roomy: roomy);
    }
    final extra = _extraColumns.where((p) => p.info.id == id).firstOrNull;
    if (extra != null && view != ReadingView.columns) {
      await setView(ReadingView.columns);
      return BesideShown(extra, isMachine: Shelf.isMachine(id));
    }
    if (extra != null) {
      _extraColumns.removeWhere((p) => p.info.id == id);
      _anchor = current.value;
      _notifyLayout();
      return _beside == null
          ? const BesideCleared()
          : BesideShown(_beside!, isMachine: Shelf.isMachine(_beside!.info.id));
    }
    if (_beside?.info.id == id) {
      if (_extraColumns.isNotEmpty && view == ReadingView.columns) {
        final next = _extraColumns.removeAt(0);
        shelf.beside[info.id] = next.info.id;
        await shelf.saveSettings(quiet: true);
        _beside = next;
        _anchor = current.value;
        _notifyLayout();
        return BesideShown(next, isMachine: Shelf.isMachine(next.info.id));
      }
      return setBeside(null, roomy: roomy);
    }
    // One text can stand in any view. A phone has it line by line.
    if (_beside == null) return setBeside(id, roomy: roomy);
    if (!shelf.has(id)) return const BesideCleared();
    final other = await shelf.open(id);
    if (!_fitsBeside(other)) {
      return info.references != 'bible'
          ? BesideNeedsMatching(other.info)
          : BesideIncompatible(other.info);
    }
    // Somebody may have tapped twice while it was opened.
    if (!compared.any((p) => p.info.id == id)) _extraColumns.add(other);
    shelf.views[info.id] = ReadingView.columns;
    _anchor = current.value;
    _notifyLayout();
    await shelf.saveSettings(quiet: true);
    return BesideShown(other, isMachine: Shelf.isMachine(other.info.id));
  }

  /// Compatibility alias for [toggleColumn].
  Future<BesideOutcome> toggleBibleColumn(String id, {required bool roomy}) =>
      toggleColumn(id, roomy: roomy);

  /// Refresh only the column whose word links changed. Never resurrect an
  /// edition removed while the aligner or the shelf was busy.
  Future<void> renewBeside({Pack? column, String? linkedId}) async {
    final previous = column ?? _beside;
    if (previous == null || !compared.contains(previous)) return;
    final id = linkedId ?? previous.info.id;
    if (!shelf.has(id)) return;
    final next = await shelf.open(id);
    if (_closed || identical(previous, next) || !compared.contains(previous)) return;
    if (id != previous.info.id && compared.any((p) => p.info.id == id)) return;
    if (_detail case final d? when d.token != null && identical(d.pack, previous)) {
      _detail = id == previous.info.id ? Detail.word(next, d.token!) : null;
    }
    if (identical(_beside, previous)) {
      _beside = next;
    } else {
      _extraColumns[_extraColumns.indexOf(previous)] = next;
    }
    _notifyLayout();
  }

  @override
  void dispose() {
    _closed = true;
    current.dispose();
    detailChanges.dispose();
    layoutChanges.dispose();
    super.dispose();
  }
}
