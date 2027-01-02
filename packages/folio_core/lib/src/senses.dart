import 'pack.dart';
import 'refs.dart';

/// The places where a word has a certain meaning, written as text in the
/// annotation `sense` of a dictionary. A place is a number made of the verse
/// (see [verseCode]) and the position of the word in it, from 1.
abstract final class SensePlaces {
  static int number(int verse, int word) => verse * 1000 + word;

  /// Ascending [places] as differences to the one before, to base 36.
  static String write(Iterable<int> places) {
    var last = 0;
    final parts = <String>[];
    for (final p in places) {
      parts.add((p - last).toRadixString(36));
      last = p;
    }
    return parts.join(' ');
  }

  static Iterable<int> read(String text) sync* {
    var last = 0;
    if (text.isEmpty) return;
    for (final part in text.split(' ')) {
      last += int.parse(part, radix: 36);
      yield last;
    }
  }
}

/// Another word that a word of a text names, see [wordLayers].
typedef NamedWord = ({String how, int from, int to});

/// Whom a pronoun means, and who does what to whom, for the word at [token].
/// [NamedWord.how] is `refers`, `subject`, `head`, or a part in what a verb says: `A0`
/// for whoever does it, `A1` for whoever or whatever it is done to, and higher
/// numbers for others, such as the receiver.
List<NamedWord> namedBy(Pack pack, int token) {
  final found = <NamedWord>[];
  void add(String how, Iterable<String> numbers) {
    for (final n in numbers) {
      final (from, to) = pack.writtenWord(int.parse(n));
      final word = (how: how, from: from, to: to);
      if (!found.contains(word)) found.add(word);
    }
  }

  for (final name in const ['refers', 'subject', 'head']) {
    final value = pack.layer(name)?.value(token) ?? '';
    if (value.isNotEmpty) add(name, value.split(' '));
  }
  final frame = pack.layer('frame')?.value(token) ?? '';
  for (final part in frame.isEmpty ? const <String>[] : frame.split(' ')) {
    final colon = part.indexOf(':');
    add(part.substring(0, colon), part.substring(colon + 1).split(','));
  }
  return found;
}

/// Whether [pack] is a dictionary that lists where a word has which meaning.
bool listsPlaces(Pack pack) =>
    pack.info.references == 'lexicon' &&
    pack.annotations.any((a) => a.type == 'sense' && (a.data['places']?.isNotEmpty ?? false));

/// The meaning of each word of a biblical [text] at its place, and its
/// semantic domain, from a [dictionary] that [listsPlaces]. Words without one
/// have empty values.
({List<String> senses, List<String> domains}) sensesIn(Pack text, Pack dictionary) {
  final byVerse = <int, List<(int, int, Set<String>, Map<String, String>)>>{};
  final strong = dictionary.layer('strong')!, lemmas = dictionary.layer('lemma~')!;
  for (final a in dictionary.annotations) {
    if (a.type != 'sense') continue;
    final article = dictionary.passageOf(a.start), head = dictionary.start(article);
    // Subdivided numbers, G2424a and H1121b, are not divided alike everywhere.
    final numbers = {for (final s in strong.value(head).split(' ')) _base(s)};
    final keys = {...numbers.where((n) => n.isNotEmpty), lemmas.value(head)};
    for (final p in SensePlaces.read(a.data['places'] ?? '')) {
      (byVerse[p ~/ 1000] ??= []).add((p % 1000, article, keys, a.data));
    }
  }
  final senses = List.filled(text.tokenCount, ''), domains = List.filled(text.tokenCount, '');
  final numbers = text.layer('strong'), words = text.layer('lemma~');
  for (var passage = 0; passage < text.passageCount; passage++) {
    final verse = verseCode(text.refs[passage]);
    final places = verse == null ? null : byVerse[verse];
    if (places == null) continue;
    final start = text.start(passage), end = text.end(passage);
    // A word that comes several times in a verse is matched in order.
    final byArticle = <int, List<(int, int, Set<String>, Map<String, String>)>>{};
    for (final p in places) {
      (byArticle[p.$2] ??= []).add(p);
    }
    for (final list in byArticle.values) {
      list.sort((a, b) => a.$1.compareTo(b.$1));
      final keys = list.first.$3;
      final found = [
        for (var t = start; t < end; t++)
          if (keys.contains(_base(numbers?.value(t) ?? '')) || keys.contains(words?.value(t) ?? ''))
            t,
      ];
      if (found.isEmpty) continue;
      for (final (i, p) in list.indexed) {
        final token = found.length == list.length
            ? found[i]
            : found.reduce(
                (a, b) => (a - start + 1 - p.$1).abs() <= (b - start + 1 - p.$1).abs() ? a : b,
              );
        if (senses[token].isNotEmpty) continue;
        senses[token] = p.$4['gloss'] ?? '';
        domains[token] = p.$4['domain'] ?? '';
      }
    }
  }
  return (senses: senses, domains: domains);
}

String _base(String strong) {
  if (strong.length < 2) return '';
  final first = strong.codeUnitAt(0);
  if (first != 0x47 && first != 0x48) return ''; // 'G' or 'H'
  var i = 1;
  while (i < strong.length) {
    final c = strong.codeUnitAt(i);
    if (c < 0x30 || c > 0x39) break;
    i++;
  }
  return i == 1 ? '' : strong.substring(0, i);
}
