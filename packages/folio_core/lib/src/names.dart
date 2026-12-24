import 'fold.dart';
import 'pack.dart';

/// The layer that says which words are names, and of what: see [nameKinds].
const nameLayer = 'name';

/// What a name can stand for.
const nameKinds = ['person', 'place', 'people', 'other'];

/// The kind of name for a [label] of a model, in the usual sets of labels, or
/// nothing: `PER` and `PERSON` are persons, but a `DATE` is no name.
String nameKindOf(String label) => _kinds[label] ?? '';

/// NORP stands for nationalities, religious and political groups, GPE for
/// countries and cities, FAC for buildings.
const _kinds = {
  'PER': 'person', 'PERSON': 'person', //
  'LOC': 'place', 'GPE': 'place', 'FAC': 'place',
  'NORP': 'people',
  'ORG': 'other', 'MISC': 'other', 'WORK_OF_ART': 'other', 'EVENT': 'other', 'LAW': 'other',
  'PRODUCT': 'other',
};

/// A name in all its forms, and the words where it stands.
typedef FoundName = ({String name, String kind, List<int> tokens});

/// The names in a text, the most frequent first. They are brought together by
/// their dictionary forms, or where there are none, only by their spelling.
List<FoundName> namesIn(Pack pack, {String? kind, Iterable<int>? passages}) {
  final names = pack.layer(nameLayer);
  if (names == null) return const [];
  final lemmas = pack.layer('lemma'), written = pack.layer('text')!;
  final found = <(String, String), FoundName>{};
  for (final p in passages ?? Iterable<int>.generate(pack.passageCount)) {
    for (var t = pack.start(p); t < pack.end(p); t++) {
      final of = names.value(t);
      if (of.isEmpty || kind != null && of != kind) continue;
      final lemma = lemmas?.value(t) ?? '';
      final name = _capital(lemma.isEmpty ? written.value(t) : lemma);
      final key = (fold(name, pack.info.language), of);
      (found[key] ??= (name: name, kind: of, tokens: [])).tokens.add(t);
    }
  }
  return found.values.toList()..sort((a, b) {
    final order = b.tokens.length.compareTo(a.tokens.length);
    return order != 0 ? order : a.tokens.first.compareTo(b.tokens.first);
  });
}

/// Some lists of dictionary forms write names small.
String _capital(String word) {
  if (word.isEmpty) return word;
  final first = String.fromCharCode(word.runes.first);
  return '${first.toUpperCase()}${word.substring(first.length)}';
}
