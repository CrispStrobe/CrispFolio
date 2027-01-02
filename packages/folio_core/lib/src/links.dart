import 'dart:convert';
import 'dart:typed_data';

import 'facing_columns.dart';
import 'fold.dart';
import 'line_groups.dart';
import 'numbering.dart';
import 'pack.dart';
import 'standoff_alignment.dart';

/// A word of a translation and the word of the source it renders, as token
/// positions. [sure] is false where a program was in doubt.
typedef TextLink = ({int source, int word, bool sure});

/// Name of the layer that links the words of a translation to pack [id].
///
/// Its values list words of the source: `3`, `3 4` or `3?`, counted from 1 in
/// the passage or passages that correspond to the one the word stands in.
String linkLayer(String id) => 'link:$id';

/// Name of the layer that links the words of a translation to any edition of
/// its source in [language]. Its values also hold the word, folded: `3:λογοσ`.
/// So the links find their place in editions that add or leave out words.
String wordLinkLayer(String language) => 'link:@$language';

/// Name of the layer with the links to pack [id] that a reader corrected. For
/// the words that it names it goes before every other layer, also after the
/// texts were linked anew. Its values are those of [linkLayer]; `0` stands for a
/// word that renders nothing.
String correctedLinkLayer(String id) => 'link:=$id';

final _linkLayerCache = Expando<Expando<(String?,)>>();

/// How the words of [translation] are linked to those of [source]: by the name
/// of a layer, or null. The layer `strong` links them if both texts have it,
/// because the same number stands for the same word of the source.
String? linkLayerBetween(Pack source, Pack translation) {
  final byTranslation = _linkLayerCache[source] ??= Expando<(String?,)>();
  final cached = byTranslation[translation];
  if (cached != null) return cached.$1;
  String? found;
  final direct = linkLayer(source.info.id);
  if (translation.hasLayer(direct)) {
    found = direct;
  } else {
    final byLang = wordLinkLayer(source.info.language);
    if (translation.hasLayer(byLang)) {
      found = byLang;
    } else if (source.hasLayer('strong') && translation.hasLayer('strong')) {
      found = 'strong';
    }
  }
  byTranslation[translation] = (found,);
  return found;
}

/// Whether people linked the words of [translation] to those of [source], and
/// not a program.
bool linkedByPeople(Pack source, Pack translation) =>
    switch (linkLayerBetween(source, translation)) {
      null => StandoffAlignment.of(source, translation)?.isEditorial ?? false,
      final layer => layer != linkLayer(source.info.id),
    };

/// Whether words of these two texts can be shown side by side.
bool linked(Pack a, Pack b) =>
    hasLinks(a, b) ||
    (StandoffAlignment.of(a, b)?.hasWordLinks ?? false) ||
    (FacingColumns.of(a, b)?.linksWords ?? false);

/// Whether one of these texts has links to the other in it, which can be corrected.
bool hasLinks(Pack a, Pack b) => linkLayerBetween(a, b) != null || linkLayerBetween(b, a) != null;

final _linksOfCache = Expando<Expando<Map<int, List<TextLink>>>>();
const _linksOfCacheMax = 256;

/// Clears cached [linksOf] results between [a] and [b] in both directions when
/// a stand-off alignment is registered or unregistered.
void clearLinksCacheFor(Pack a, Pack b) {
  _linksOfCache[a]?[b]?.clear();
  _linksOfCache[b]?[a]?.clear();
}

/// Links between the words of [passage] of [source] and those of
/// [translation], in the order of the translation.
List<TextLink> linksOf(Pack source, int passage, Pack translation) {
  final byTranslation = _linksOfCache[source] ??= Expando<Map<int, List<TextLink>>>();
  final cache = byTranslation[translation] ??= <int, List<TextLink>>{};
  final cached = cache[passage];
  if (cached != null) return cached;
  final computed = _computeLinksOf(source, passage, translation);
  final result = computed.isEmpty ? const <TextLink>[] : List<TextLink>.unmodifiable(computed);
  if (cache.length >= _linksOfCacheMax) {
    cache.remove(cache.keys.first);
  }
  return cache[passage] = result;
}

List<TextLink> _computeLinksOf(Pack source, int passage, Pack translation) {
  final name = linkLayerBetween(source, translation);
  if (name == null) {
    if (linkLayerBetween(translation, source) == null) {
      if (StandoffAlignment.of(source, translation)?.wordLinksFor(source, passage, translation)
          case final standoff?) {
        return standoff;
      }
      return _facing(source, passage, translation);
    }
    return [
      for (final l in _stored(translation, source, passage))
        (source: l.word, word: l.source, sure: l.sure),
    ]..sort((a, b) => a.word.compareTo(b.word));
  }
  final from = source.start(passage), to = source.end(passage);
  final others = alongside(source, passage, translation);
  if (others.isEmpty) return const [];
  return [
    for (final p in others)
      for (final l in _stored(source, translation, p))
        if (l.source >= from && l.source < to) l,
  ];
}

/// Concordance evidence prefers an explicit edition link over a generic
/// language/Strong layer in the opposite direction. Never synthesize facing
/// column links when neither edition has a stored link layer.
List<TextLink> concordanceLinksOf(Pack source, int passage, Pack target) {
  if (!hasLinks(source, target)) return const [];
  if (!target.hasLayer(linkLayer(source.info.id)) && source.hasLayer(linkLayer(target.info.id))) {
    return [
      for (final l in _stored(target, source, passage))
        (source: l.word, word: l.source, sure: l.sure),
    ]..sort((a, b) => a.word.compareTo(b.word));
  }
  return linksOf(source, passage, target);
}

/// The links between columns that face each other, which nobody has to prepare.
List<TextLink> _facing(Pack source, int passage, Pack translation) => [
  for (final l
      in FacingColumns.of(source, translation)?.links(source.start(passage), source.end(passage)) ??
          const <Never>[])
    (source: l.here, word: l.there, sure: l.sure > .8),
]..sort((a, b) => a.word.compareTo(b.word));

/// The links stored with [passage] of [translation], as a reader corrected them.
List<TextLink> _stored(Pack source, Pack translation, int passage) {
  final own = _correctedIn(source, translation, passage);
  final found = _byProgram(source, translation, passage);
  if (own.isEmpty) return found;
  return [
    for (final l in found)
      if (!own.containsKey(l.word)) l,
    for (final MapEntry(key: word, value: sources) in own.entries)
      for (final t in sources) (source: t, word: word, sure: true),
  ]..sort((a, b) => a.word == b.word ? a.source.compareTo(b.source) : a.word.compareTo(b.word));
}

/// The words of [passage] of [translation] whose links a reader corrected, with
/// the words of [source] that they render.
Map<int, List<int>> _correctedIn(Pack source, Pack translation, int passage) {
  final layer = translation.layer(correctedLinkLayer(source.info.id));
  if (layer == null) return const {};
  final out = <int, List<int>>{};
  List<int>? tokens;
  for (var t = translation.start(passage); t < translation.end(passage); t++) {
    final value = layer.value(t);
    if (value.isEmpty) continue;
    tokens ??= linkPlaces(source, translation, passage);
    out[t] = [
      for (final n in value.split(' ').map(int.parse))
        if (n > 0 && n <= tokens.length) tokens[n - 1],
    ];
  }
  return out;
}

/// The words of [other] that are linked to the word [from] to [to] of [pack].
Set<int> linkedTo(Pack pack, int from, int to, Pack other) => {
  for (final l in linksOf(pack, pack.passageOf(from), other))
    if (l.source >= from && l.source < to) l.word,
};

/// What a reader changed about the links of a word: for words of the text
/// [stored] the words of the text [source] that they render from now on, or
/// null to follow the program again.
typedef LinkChange = ({String stored, String source, Map<int, List<int>?> links});

/// Whether [a] or [b] keeps the links between the two.
(Pack source, Pack translation) _sides(Pack a, Pack b) =>
    linkLayerBetween(a, b) != null ? (a, b) : (b, a);

/// Links the word [from] to [to] of [pack] to the words [chosen] of [other], and
/// to no others there.
///
/// A word that the reader adds loses what a program linked it to, because that
/// was most likely the mistake. What readers linked it to themselves stays, so a
/// word can render two.
LinkChange linkChange(Pack pack, int from, int to, Pack other, Set<int> chosen) {
  final (source, translation) = _sides(pack, other);
  final passage = pack.passageOf(from);
  final links = <int, List<int>?>{};
  if (identical(translation, pack)) {
    for (var t = from; t < to; t++) {
      links[t] = chosen.toList()..sort();
    }
    return (stored: translation.info.id, source: source.info.id, links: links);
  }
  for (final p in alongside(pack, passage, other)) {
    final own = _correctedIn(source, translation, p);
    final now = <int, Set<int>>{}, doubtful = <int>{};
    for (final l in _stored(source, translation, p)) {
      (now[l.word] ??= {}).add(l.source);
      if (!l.sure) doubtful.add(l.word);
    }
    final word = {for (var t = from; t < to; t++) t};
    for (var t = translation.start(p); t < translation.end(p); t++) {
      final before = now[t] ?? const {};
      final Set<int> after;
      if (!chosen.contains(t)) {
        after = before.difference(word);
      } else if (before.containsAll(word)) {
        after = before;
      } else {
        after = {if (own.containsKey(t)) ...before, ...word};
      }
      if (after.length == before.length && after.containsAll(before)) {
        if (!chosen.contains(t) || !doubtful.contains(t)) continue;
      }
      links[t] = after.toList()..sort();
    }
  }
  return (stored: translation.info.id, source: source.info.id, links: links);
}

/// Takes back what a reader changed about the links of the word [from] to [to]
/// of [pack] with [other], or null if nothing was.
LinkChange? linkUndo(Pack pack, int from, int to, Pack other) {
  final (source, translation) = _sides(pack, other);
  final links = <int, List<int>?>{};
  bool ours(int t) => t >= from && t < to;
  if (identical(translation, pack)) {
    links.addEntries([
      for (final t in _correctedIn(source, pack, pack.passageOf(from)).keys)
        if (ours(t)) MapEntry(t, null),
    ]);
  } else {
    for (final p in alongside(pack, pack.passageOf(from), other)) {
      final own = _correctedIn(source, translation, p);
      if (own.isEmpty) continue;
      final before = {
        for (final l in _byProgram(source, translation, p))
          if (ours(l.source)) l.word,
      };
      for (final MapEntry(key: t, value: sources) in own.entries) {
        if (before.contains(t) || sources.any(ours)) links[t] = null;
      }
    }
  }
  return links.isEmpty ? null : (stored: translation.info.id, source: source.info.id, links: links);
}

/// [translation] with the links to [source] that a reader corrected.
Uint8List withLinks(Pack source, Pack translation, Map<int, List<int>?> links) {
  final name = correctedLinkLayer(source.info.id), layer = translation.layer(name);
  final values = [for (var t = 0; t < translation.tokenCount; t++) layer?.value(t) ?? ''];
  final places = <int, Map<int, int>>{};
  for (final MapEntry(key: t, value: sources) in links.entries) {
    final passage = translation.passageOf(t);
    final place = places[passage] ??= {
      for (final (i, s) in linkPlaces(source, translation, passage).indexed) s: i + 1,
    };
    values[t] = switch (sources) {
      null => '',
      [] => '0',
      _ => [
        for (final s in sources) place[s] ?? (throw ArgumentError('$s is elsewhere')),
      ].join(' '),
    };
  }
  return (PackBuilder.from(translation)..layer(name, values)).build();
}

/// A [LinkChange] for a worker, which only takes bytes. See [withCorrectedLinks].
Uint8List linksToJson(Map<int, List<int>?> links) => utf8.encode(
  jsonEncode([
    for (final e in links.entries) [e.key, e.value],
  ]),
);

/// As [withLinks], for the files of two texts and what [linksToJson] gave.
Uint8List withCorrectedLinks(Uint8List source, Uint8List translation, Uint8List links) =>
    withLinks(Pack.open(source), Pack.open(translation), {
      for (final [word, sources] in (jsonDecode(utf8.decode(links)) as List).cast<List<dynamic>>())
        word as int: (sources as List?)?.cast(),
    });

/// The links stored with [passage] of [translation], without corrections.
List<TextLink> _byProgram(Pack source, Pack translation, int passage) {
  final layer = translation.layer(linkLayerBetween(source, translation)!)!;
  if (layer.name == 'strong') return _byNumber(source, translation, passage);
  final start = translation.start(passage), end = translation.end(passage);
  if (!layer.name.startsWith('link:@')) {
    // Fast path: when a single contiguous source passage corresponds to this
    // translation passage (the normal 1:1 verse case), resolve token offsets
    // directly without allocating the intermediate [linkPlaces] token list.
    List<int>? tokens;
    var base = 0, tokenCount = 0;
    if (LineGroups.of(translation, source) == null) {
      final side = alongside(translation, passage, source);
      if (side.isEmpty) return const [];
      if (side.length == 1) {
        final p = side.single;
        base = source.start(p);
        tokenCount = source.end(p) - base;
      } else {
        tokens = linkPlaces(source, translation, passage);
        tokenCount = tokens.length;
      }
    } else {
      tokens = linkPlaces(source, translation, passage);
      tokenCount = tokens.length;
    }
    if (tokenCount == 0) return const [];
    final out = <TextLink>[];
    for (var t = start; t < end; t++) {
      final raw = layer.value(t);
      if (raw.isEmpty) continue;
      final len = raw.length;
      var i = 0;
      while (i < len) {
        while (i < len && raw.codeUnitAt(i) == 0x20) {
          i++;
        }
        if (i >= len) break;
        var n = 0;
        while (i < len) {
          final c = raw.codeUnitAt(i);
          if (c < 0x30 || c > 0x39) break;
          // A stale or malformed index must never wrap onto a real word.
          if (n <= tokenCount) n = n * 10 + (c - 0x30);
          i++;
        }
        var sure = true;
        if (i < len && raw.codeUnitAt(i) == 0x3F) {
          sure = false;
          i++;
        }
        if (n > 0 && n <= tokenCount && (i == len || raw.codeUnitAt(i) == 0x20)) {
          out.add((source: tokens == null ? base + n - 1 : tokens[n - 1], word: t, sure: sure));
        }
        while (i < len && raw.codeUnitAt(i) != 0x20) {
          i++;
        }
      }
    }
    return out;
  }

  final tokens = linkPlaces(source, translation, passage);
  final out = <TextLink>[];

  // Written words of this edition, and the words the translator had.
  final words = <({int from, int to, String form})>[];
  final forms = source.layer('form')!, after = source.layer('after')!;
  var pStart = 0, pEnd = 0;
  for (var i = 0; i < tokens.length;) {
    final first = tokens[i];
    if (first < pStart || first >= pEnd) {
      final p = source.passageOf(first);
      pStart = source.start(p);
      pEnd = source.end(p);
    }
    var j = i;
    while (after.value(tokens[j]).isEmpty &&
        j + 1 < tokens.length &&
        tokens[j + 1] >= pStart &&
        tokens[j + 1] < pEnd) {
      j++;
    }
    final String form;
    if (j == i) {
      form = forms.value(first);
    } else {
      final buf = StringBuffer(forms.value(first));
      for (var k = i + 1; k <= j; k++) {
        buf.write(forms.value(tokens[k]));
      }
      form = buf.toString();
    }
    words.add((from: first, to: tokens[j] + 1, form: form));
    i = j + 1;
  }
  final wanted = <int, String>{};
  final refs = <(int, int)>[];
  for (var t = start; t < end; t++) {
    final raw = layer.value(t);
    if (raw.isEmpty) continue;
    for (final item in raw.split(' ')) {
      final colon = item.indexOf(':');
      if (colon > 0) {
        final num = int.parse(item.substring(0, colon));
        wanted[num] = item.substring(colon + 1);
        refs.add((t, num));
      }
    }
  }
  final numbers = wanted.keys.toList()..sort();
  final place = matchSequences(
    [for (final n in numbers) wanted[n]!],
    [for (final w in words) w.form],
  );
  final found = {
    for (final (i, n) in numbers.indexed)
      if (place[i] != null) n: words[place[i]!],
  };
  for (final (t, num) in refs) {
    final word = found[num];
    if (word == null) continue;
    for (var s = word.from; s < word.to; s++) {
      out.add((source: s, word: t, sure: true));
    }
  }
  return out;
}

/// For each of [a] the place in [b] where it stands, keeping the order. Words
/// that differ are paired if both sides have the same number of them between
/// two agreements, as when an edition spells a word differently.
List<int?> matchSequences(List<String> a, List<String> b) {
  final width = b.length + 1;
  final best = Int32List((a.length + 1) * width);
  for (var i = a.length - 1; i >= 0; i--) {
    for (var j = b.length - 1; j >= 0; j--) {
      final skipA = best[(i + 1) * width + j], skipB = best[i * width + j + 1];
      final both = a[i] == b[j] ? best[(i + 1) * width + j + 1] + 1 : -1;
      best[i * width + j] = both >= skipA && both >= skipB ? both : (skipA > skipB ? skipA : skipB);
    }
  }
  final out = List<int?>.filled(a.length, null);
  var i = 0, j = 0, gapA = 0, gapB = 0;
  void close() {
    if (i - gapA == j - gapB) {
      for (var k = 0; k < i - gapA; k++) {
        out[gapA + k] = gapB + k;
      }
    }
  }

  while (i < a.length && j < b.length) {
    if (a[i] == b[j] && best[i * width + j] == best[(i + 1) * width + j + 1] + 1) {
      close();
      out[i++] = j++;
      gapA = i;
      gapB = j;
    } else if (best[(i + 1) * width + j] >= best[i * width + j + 1]) {
      i++;
    } else {
      j++;
    }
  }
  i = a.length;
  j = b.length;
  close();
  return out;
}

/// The value of a [wordLinkLayer] for word [number] of a passage.
String wordLink(int number, String word, String language) => '$number:${fold(word, language)}';

/// Links the words of [passage] of [translation] that have the same number in
/// Strong's concordance as a word of [source]. Small words without a number go
/// with the numbered word after them.
List<TextLink> _byNumber(Pack source, Pack translation, int passage) {
  final tokens = linkPlaces(source, translation, passage);
  final start = translation.start(passage);
  final links = [
    for (final places in _linksInNumbers(source, translation, passage, tokens))
      [for (final p in places) (p, true)],
  ];
  attachSmallWords(translation, start, links, commonWords(translation));
  return [
    for (final (i, l) in links.indexed)
      for (final (place, sure) in l) (source: tokens[place], word: start + i, sure: sure),
  ];
}

final _sentenceEnd = RegExp(r'[.;:?!·]');

/// The words of [source] that the words of [passage] of [translation] can be linked to, in the order in which
/// links count them.
///
/// What has the same number comes first, and then the rest of a group of lines ([LineGroups]). So links from
/// before such groups were known still mean the same words.
List<int> linkPlaces(Pack source, Pack translation, int passage) {
  final Iterable<int> passages = LineGroups.of(translation, source) == null
      ? alongside(translation, passage, source)
      : {
          ...besideByNumber(translation, passage, source),
          ...alongside(translation, passage, source),
        };
  return [
    for (final p in passages)
      for (var t = source.start(p); t < source.end(p); t++) t,
  ];
}

/// For each word of [passage] of [translation], the places of the words with
/// the same Strong's number among those of the source, from 0.
List<List<int>> linksInNumbers(Pack source, Pack translation, int passage) =>
    _linksInNumbers(source, translation, passage, linkPlaces(source, translation, passage));

List<List<int>> _linksInNumbers(Pack source, Pack translation, int passage, List<int> tokens) {
  final numbers = source.layer('strong')!, numbered = translation.layer('strong')!;
  final there = <String, List<int>>{};
  for (final (i, t) in tokens.indexed) {
    for (final n in numbers.value(t).split(' ')) {
      if (n.isNotEmpty) there.putIfAbsent(n, () => []).add(i);
    }
  }
  final start = translation.start(passage), end = translation.end(passage);
  // Neighbours with one number render one word together, unless the same word
  // stands there twice or a sentence ends between them: "zeugte Isaak. Isaak
  // zeugte".
  final forms = translation.layer('form')!, after = translation.layer('after')!;
  bool apart(int from, int t) {
    if (_sentenceEnd.hasMatch(after.value(t - 1))) return true;
    for (var u = from; u < t; u++) {
      if (forms.id(u) == forms.id(t)) return true;
    }
    return false;
  }

  final here = <String, List<({int from, int to})>>{};
  for (var t = start; t < end;) {
    final n = numbered.value(t);
    var to = t + 1;
    while (to < end && n.isNotEmpty && numbered.value(to) == n && !apart(t, to)) {
      to++;
    }
    if (there.containsKey(n)) here.putIfAbsent(n, () => []).add((from: t, to: to));
    t = to;
  }
  final links = List.generate(end - start, (_) => <int>[]);
  for (final MapEntry(key: n, value: groups) in here.entries) {
    final places = there[n]!;
    final chosen = _inOrder(
      [for (final g in groups) (g.from - start) / (end - start)],
      [for (final p in places) p / tokens.length],
    );
    for (final (i, g) in groups.indexed) {
      final place = chosen[i];
      if (place == null) continue;
      for (var t = g.from; t < g.to; t++) {
        links[t - start].add(places[place]);
      }
    }
  }
  return links;
}

/// Pairs the occurrences of a word on both sides, keeping their order and as
/// near to their relative places as can be. Without a partner: null.
List<int?> _inOrder(List<double> a, List<double> b) {
  // As many pairs as possible come first, then their distance.
  final width = b.length + 1;
  final size = (a.length + 1) * width;
  final cost = Float64List(size);
  final pairs = Int32List(size);
  for (var i = a.length - 1; i >= 0; i--) {
    for (var j = b.length - 1; j >= 0; j--) {
      final at = i * width + j;
      var bestCost = cost[at + width + 1] + (a[i] - b[j]).abs();
      var bestPairs = pairs[at + width + 1] + 1;
      final skipACost = cost[at + width], skipAPairs = pairs[at + width];
      if (skipAPairs > bestPairs || (skipAPairs == bestPairs && skipACost < bestCost)) {
        bestCost = skipACost;
        bestPairs = skipAPairs;
      }
      final skipBCost = cost[at + 1], skipBPairs = pairs[at + 1];
      if (skipBPairs > bestPairs || (skipBPairs == bestPairs && skipBCost < bestCost)) {
        bestCost = skipBCost;
        bestPairs = skipBPairs;
      }
      cost[at] = bestCost;
      pairs[at] = bestPairs;
    }
  }
  final out = List<int?>.filled(a.length, null);
  for (var i = 0, j = 0; i < a.length && j < b.length;) {
    final at = i * width + j;
    if (pairs[at + width] == pairs[at] && cost[at + width] == cost[at]) {
      i++;
    } else if (pairs[at + 1] == pairs[at] && cost[at + 1] == cost[at]) {
      j++;
    } else {
      out[i++] = j++;
    }
  }
  return out;
}

/// The hundred most frequent words. Articles, prepositions and auxiliaries
/// often have no word of their own in the source.
Set<int> commonWords(Pack pack) => _common[pack] ??= () {
  final forms = pack.layer('form')!;
  final n = forms.terms.length;
  if (n <= 100) return {for (var i = 0; i < n; i++) i};
  if (n <= 256) {
    final ids = [for (var i = 0; i < n; i++) i]
      ..sort((a, b) => forms.count(b).compareTo(forms.count(a)));
    return ids.take(100).toSet();
  }
  // Min-heap of size 100 ordered by (count asc, id desc) so the root is the
  // weakest entry and smaller ids win ties, matching stable descending sort.
  const k = 100;
  final topIds = Int32List(k);
  final topCounts = Int32List(k);
  for (var i = 0; i < k; i++) {
    topIds[i] = i;
    topCounts[i] = forms.count(i);
  }
  void siftDown(int idx) {
    final id = topIds[idx], c = topCounts[idx];
    var i = idx;
    while (true) {
      var child = (i << 1) + 1;
      if (child >= k) break;
      final right = child + 1;
      if (right < k &&
          (topCounts[right] < topCounts[child] ||
              (topCounts[right] == topCounts[child] && topIds[right] > topIds[child]))) {
        child = right;
      }
      if (c < topCounts[child] || (c == topCounts[child] && id > topIds[child])) break;
      topIds[i] = topIds[child];
      topCounts[i] = topCounts[child];
      i = child;
    }
    topIds[i] = id;
    topCounts[i] = c;
  }

  for (var i = (k >> 1) - 1; i >= 0; i--) {
    siftDown(i);
  }
  for (var i = k; i < n; i++) {
    final c = forms.count(i);
    // Since i > every id currently in the heap, a tie cannot beat any existing entry.
    if (c <= topCounts[0]) continue;
    topIds[0] = i;
    topCounts[0] = c;
    siftDown(0);
  }
  return {for (var i = 0; i < k; i++) topIds[i]};
}();

final _common = Expando<Set<int>>();

/// Lets a small word without a counterpart follow the word it introduces, so
/// that `of the genealogy` stands below one Greek word. It never reaches across
/// punctuation.
void attachSmallWords(Pack translation, int start, List<List<(int, bool)>> links, Set<int> common) {
  final forms = translation.layer('form')!, after = translation.layer('after')!;
  for (var j = links.length - 2; j >= 0; j--) {
    if (links[j].isEmpty &&
        links[j + 1].isNotEmpty &&
        common.contains(forms.id(start + j)) &&
        after.value(start + j).trim().isEmpty) {
      links[j].addAll(links[j + 1]);
    }
  }
}
