import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:folio_core/folio_core.dart';

import '../../data/reading_view.dart';
import '../../data/shelf.dart';
import '../../parts/details.dart';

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

/// Manages reading position, jump history, parallel text selection, detail
/// selection, and word-link highlights for a single open [Pack].
class ReaderController extends ChangeNotifier {
  ReaderController({required Pack pack, required this.shelf, String? ref, Query? query})
    : _pack = pack,
      marked = {for (final h in query?.run(pack) ?? const <Hit>[]) h.passage: h.spans} {
    final target = ref ?? shelf.places[pack.info.id];
    _anchor = target == null ? 0 : pack.find(target).firstOrNull ?? 0;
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

  Detail? _detail;
  Detail? get detail => _detail;

  Pack? _beside;
  Pack? get beside => _beside;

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
    if (d != null) {
      _detail = d.token == null || !identical(d.pack, previous)
          ? null
          : Detail.word(_pack, d.token!);
    }
    notifyListeners();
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
    savePlace();
    notifyListeners();
  }

  /// Persists the current passage reference and returns it.
  String savePlace() {
    final ref = _pack.refs[current.value];
    shelf.places[info.id] = ref;
    unawaited(shelf.saveSettings(quiet: true));
    return ref;
  }

  void selectDetail(Detail? detail) {
    if (identical(_detail, detail)) return;
    _detail = detail;
    notifyListeners();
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

  /// Texts with the same reference scheme; derived texts come first.
  List<PackInfo> get others {
    final all = [
      for (final p in shelf.packs)
        if (p.id != info.id && p.references == info.references) p,
    ];
    bool made(PackInfo p) => p.id.startsWith('${info.id}-') || p.id.endsWith('-as-${info.id}');
    return [...all.where(made), ...all.where((p) => !made(p))];
  }

  /// Words of the other text that correspond to the currently selected word.
  (Pack, Set<int>)? get counterparts {
    final word = _detail?.word, other = _beside;
    if (word == null || other == null || !linked(_pack, other)) return null;
    final (sourcePack, from, to) = word;
    bool chosen(int token) => token >= from && token < to;
    if (identical(sourcePack, _pack)) {
      final links = linksOf(_pack, _pack.passageOf(from), other);
      return (
        other,
        {
          for (final l in links)
            if (chosen(l.source)) l.word,
        },
      );
    }
    return (
      _pack,
      {
        for (final p in alongside(other, other.passageOf(from), _pack))
          for (final l in linksOf(_pack, p, other))
            if (chosen(l.word)) l.source,
      },
    );
  }

  /// Updates the reading view and pins the current passage as anchor.
  Future<void> setView(ReadingView view) async {
    shelf.views[info.id] = view;
    _anchor = current.value;
    notifyListeners();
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
      notifyListeners();
      return const BesideCleared();
    }
    // Whoever chooses a text wants to see it.
    if (save && viewFor(roomy: roomy) == ReadingView.text) shelf.views.remove(info.id);
    if (!dividedAlike(_pack, other)) {
      shelf.beside.remove(info.id);
      if (info.references != 'bible') return BesideNeedsMatching(other.info);
      return BesideIncompatible(other.info);
    }
    // Rows change height, so hold on to the passage being read.
    _anchor = current.value;
    _beside = other;
    notifyListeners();
    return BesideShown(other, isMachine: Shelf.isMachine(other.info.id));
  }

  /// Takes the text beside anew after links were added to it. The page stays
  /// where it is.
  Future<void> renewBeside() async {
    final id = _beside?.info.id;
    if (id == null || !shelf.has(id)) return;
    final next = await shelf.open(id);
    if (_beside?.info.id != id || identical(_beside, next)) return;
    _beside = next;
    notifyListeners();
  }

  @override
  void dispose() {
    current.dispose();
    super.dispose();
  }
}
