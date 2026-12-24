import 'fold.dart';
import 'numbering.dart';
import 'pack.dart';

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

/// How the words of [translation] are linked to those of [source]: by the name
/// of a layer, or null. The layer `strong` links them if both texts have it,
/// because the same number stands for the same word of the source.
String? linkLayerBetween(Pack source, Pack translation) {
  for (final name in [linkLayer(source.info.id), wordLinkLayer(source.info.language)]) {
    if (translation.layerNames.contains(name)) return name;
  }
  return source.layerNames.contains('strong') && translation.layerNames.contains('strong')
      ? 'strong'
      : null;
}

/// Whether people linked the words of [translation] to those of [source], and
/// not a program.
bool linkedByPeople(Pack source, Pack translation) =>
    switch (linkLayerBetween(source, translation)) {
      null => false,
      final layer => layer != linkLayer(source.info.id),
    };

/// Whether words of these two texts can be shown side by side.
bool linked(Pack a, Pack b) => linkLayerBetween(a, b) != null || linkLayerBetween(b, a) != null;

/// Links between the words of [passage] of [source] and those of
/// [translation], in the order of the translation.
List<TextLink> linksOf(Pack source, int passage, Pack translation) {
  final name = linkLayerBetween(source, translation);
  if (name == null) {
    if (linkLayerBetween(translation, source) == null) return const [];
    return [
      for (final l in _stored(translation, source, passage))
        (source: l.word, word: l.source, sure: l.sure),
    ]..sort((a, b) => a.word.compareTo(b.word));
  }
  final from = source.start(passage), to = source.end(passage);
  return [
    for (final p in alongside(source, passage, translation))
      for (final l in _stored(source, translation, p))
        if (l.source >= from && l.source < to) l,
  ];
}

/// The links stored with [passage] of [translation].
List<TextLink> _stored(Pack source, Pack translation, int passage) {
  final layer = translation.layer(linkLayerBetween(source, translation)!)!;
  if (layer.name == 'strong') return _byNumber(source, translation, passage);
  final start = translation.start(passage), end = translation.end(passage);
  final tokens = _tokensAlongside(translation, passage, source);
  final out = <TextLink>[];
  if (!layer.name.startsWith('link:@')) {
    for (var t = start; t < end; t++) {
      for (final item in layer.value(t).split(' ')) {
        if (item.isEmpty) continue;
        final sure = !item.endsWith('?');
        final n = int.parse(sure ? item : item.substring(0, item.length - 1));
        // The source may have been replaced by another version since.
        if (n <= tokens.length) out.add((source: tokens[n - 1], word: t, sure: sure));
      }
    }
    return out;
  }

  // Written words of this edition, and the words the translator had.
  final words = <({int from, int to, String form})>[];
  final forms = source.layer('form')!, after = source.layer('after')!;
  for (var i = 0; i < tokens.length;) {
    var j = i;
    final form = StringBuffer(forms.value(tokens[i]));
    while (after.value(tokens[j]).isEmpty &&
        j + 1 < tokens.length &&
        source.passageOf(tokens[j]) == source.passageOf(tokens[j + 1])) {
      form.write(forms.value(tokens[++j]));
    }
    words.add((from: tokens[i], to: tokens[j] + 1, form: form.toString()));
    i = j + 1;
  }
  final wanted = <int, String>{};
  for (var t = start; t < end; t++) {
    for (final item in layer.value(t).split(' ')) {
      final colon = item.indexOf(':');
      if (colon > 0) wanted[int.parse(item.substring(0, colon))] = item.substring(colon + 1);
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
  for (var t = start; t < end; t++) {
    for (final item in layer.value(t).split(' ')) {
      final colon = item.indexOf(':');
      final word = colon > 0 ? found[int.parse(item.substring(0, colon))] : null;
      if (word == null) continue;
      for (var s = word.from; s < word.to; s++) {
        out.add((source: s, word: t, sure: true));
      }
    }
  }
  return out;
}

/// For each of [a] the place in [b] where it stands, keeping the order. Words
/// that differ are paired if both sides have the same number of them between
/// two agreements, as when an edition spells a word differently.
List<int?> matchSequences(List<String> a, List<String> b) {
  final width = b.length + 1;
  final best = List.filled((a.length + 1) * width, 0);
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
  final tokens = _tokensAlongside(translation, passage, source);
  final start = translation.start(passage);
  final links = [
    for (final places in linksInNumbers(source, translation, passage))
      [for (final p in places) (p, true)],
  ];
  attachSmallWords(translation, start, links, commonWords(translation));
  return [
    for (final (i, l) in links.indexed)
      for (final (place, sure) in l) (source: tokens[place], word: start + i, sure: sure),
  ];
}

final _sentenceEnd = RegExp(r'[.;:?!·]');

List<int> _tokensAlongside(Pack pack, int passage, Pack other) => [
  for (final p in alongside(pack, passage, other))
    for (var t = other.start(p); t < other.end(p); t++) t,
];

/// For each word of [passage] of [translation], the places of the words with
/// the same Strong's number among those of the source, from 0.
List<List<int>> linksInNumbers(Pack source, Pack translation, int passage) {
  final numbers = source.layer('strong')!, numbered = translation.layer('strong')!;
  final tokens = _tokensAlongside(translation, passage, source);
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
  final cost = List.filled((a.length + 1) * width, 0.0);
  final pairs = List.filled((a.length + 1) * width, 0);
  for (var i = a.length; i >= 0; i--) {
    for (var j = b.length; j >= 0; j--) {
      final at = i * width + j;
      if (i == a.length || j == b.length) continue;
      final both = (cost[at + width + 1] + (a[i] - b[j]).abs(), pairs[at + width + 1] + 1);
      var best = both;
      for (final other in [(cost[at + width], pairs[at + width]), (cost[at + 1], pairs[at + 1])]) {
        if (other.$2 > best.$2 || other.$2 == best.$2 && other.$1 < best.$1) best = other;
      }
      cost[at] = best.$1;
      pairs[at] = best.$2;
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
  final ids = [for (var i = 0; i < forms.terms.length; i++) i]
    ..sort((a, b) => forms.count(b).compareTo(forms.count(a)));
  return ids.take(100).toSet();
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
