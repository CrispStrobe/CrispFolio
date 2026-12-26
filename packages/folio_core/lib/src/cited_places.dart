import 'pack.dart';
import 'refs.dart';

/// Name of the layer with the places that a line of a dictionary article names.
const placesLayer = 'places';

/// A place in a text that a dictionary names: where in the line that stands, as
/// [start] and [end], the [work] as `tlg0012.tlg001`, and the place in it.
///
/// Dictionaries do not always count like the texts, so [ref] says how it counts:
/// * `24.83`: like the text
/// * `4.(14).33`: with a chapter that the text may lack, because sections are
///   counted on from chapter to chapter, as in Cicero
/// * `10.§133`: a section that the text may only have as a mark, as in Pliny
/// * `2.2.#43`: the 43rd verse of a scene, as in Plautus
typedef CitedPlace = ({int start, int end, String work, String ref});

/// [places] of a line as the value of a layer. A work is named once in a row.
String writePlaces(Iterable<CitedPlace> places) {
  final out = <String>[];
  String? work;
  for (final p in places) {
    out.add('${p.start}+${p.end - p.start}=${p.work == work ? '' : p.work}:${p.ref}');
    work = p.work;
  }
  return out.join(' ');
}

/// What [writePlaces] has written. What it cannot have written is left out.
List<CitedPlace> readPlaces(String value) {
  final out = <CitedPlace>[];
  var work = '';
  for (final m in _place.allMatches(value)) {
    if (m[3]!.isNotEmpty) work = m[3]!;
    final start = int.parse(m[1]!);
    if (work.isEmpty) continue;
    out.add((start: start, end: start + int.parse(m[2]!), work: work, ref: m[4]!));
  }
  return out;
}

final _place = RegExp(r'(?<!\S)(\d{1,9})\+(\d{1,9})=([^\s:]*):(\S+)');

/// The books of the Greek Bible by the numbers that dictionaries use.
final _greekBible = {
  for (final (i, book) in newTestament.indexed) 'tlg0031.tlg${'${i + 1}'.padLeft(3, '0')}': book,
  'tlg0031.tlg126': 'JUD',
  for (final MapEntry(:key, :value) in const {
    1: 'GEN', 2: 'EXO', 3: 'LEV', 4: 'NUM', 5: 'DEU', 6: 'JOS', 9: 'JDG', 10: 'RUT', 11: '1SA', //
    12: '2SA', 13: '1KI', 14: '2KI', 15: '1CH', 16: '2CH', 17: '1ES', 19: 'EST', 20: 'JDT',
    21: 'TOB', 23: '1MA', 24: '2MA', 25: '3MA', 26: '4MA', 27: 'PSA', 29: 'PRO', 30: 'ECC',
    31: 'SNG', 32: 'JOB', 33: 'WIS', 34: 'SIR', 36: 'HOS', 37: 'AMO', 38: 'MIC', 39: 'JOL',
    40: 'OBA', 41: 'JON', 42: 'NAM', 43: 'HAB', 44: 'ZEP', 45: 'HAG', 46: 'ZEC', 47: 'MAL',
    48: 'ISA', 49: 'JER', 50: 'BAR', 51: 'LAM', 53: 'EZK', 56: 'DAN',
  }.entries)
    'tlg0527.tlg${'$key'.padLeft(3, '0')}': value,
};

/// The book of the Bible that [work] is, such as `MAT` for `tlg0031.tlg001`, or null.
String? bibleBookOf(String work) => _greekBible[work];

/// Whether [info] may be an edition or translation of [work], as its id tells.
bool holdsWork(PackInfo info, String work) {
  if (idHoldsWork(info.id, work)) return true;
  if (info.references == 'bible') {
    // Of the Old Testament the Septuagint is meant, which the Vulgate mostly follows.
    return _greekBible.containsKey(work) &&
        (work.startsWith('tlg0031') ||
            info.language == 'la' ||
            info.language == 'grc' && (info.numbering ?? '').startsWith('lxx'));
  }
  return false;
}

/// Whether a dictionary may cite the work that [info] has, as far as its id and its
/// kind tell. For all others there is no need to open a dictionary.
bool isCitedByDictionaries(PackInfo info) =>
    info.references == 'bible' || _numbered.hasMatch(info.id);

final _numbered = RegExp(r'^(?:tlg|phi|glaux\.)\d{4}');

/// On Youth and On Respiration, which are parts of one treatise in some editions.
const _treatise = {'tlg0086.tlg018', 'tlg0086.tlg037'};

/// Whether a text with this [id] is an edition or translation of [work].
bool idHoldsWork(String id, String work) {
  // This number is that of De Plantis elsewhere.
  if (work == 'tlg0086.tlg039') return idHoldsWork(id, 'tlg0086.tlg040');
  if (_treatise.contains(work) && idHoldsWork(id, 'tlg0086.tlg918')) return true;
  if (id.startsWith('$work.')) return true;
  final m = _number.firstMatch(work);
  if (m == null) return false;
  // GLAUx has its own form, and Perseus has other numbers for Suetonius and Nepos.
  return m[1] == 'tlg' ? id == 'glaux.${m[2]}-${m[3]}' : id.startsWith('phi${m[2]}.abo${m[3]}.');
}

final _number = RegExp(r'^(tlg|phi)(\d{4})\.(?:tlg|phi)(\d{3})$');

/// The passages of [pack] at [ref] of [work], in the ways of [CitedPlace]. Empty
/// if it does not have the place.
List<int> findCitedPlace(Pack pack, String work, String ref) {
  if (pack.info.references == 'bible') {
    final book = _greekBible[work];
    if (book == null) return const [];
    final found = pack.find('$book.$ref');
    // Books of a single chapter are cited without it.
    return found.isNotEmpty || ref.contains('.') || pack.find('$book.2').isNotEmpty
        ? found
        : pack.find('$book.1.$ref');
  }
  if (ref.contains('#')) return _verseOfScene(pack, ref);
  if (ref.contains('§')) {
    final marked = _section(pack, ref);
    return marked.isNotEmpty ? marked : pack.resolve(ref.replaceAll('§', ''));
  }
  if (ref.contains('(')) {
    final whole = pack.resolve(ref.replaceAll(RegExp('[()]'), ''));
    return whole.isNotEmpty ? whole : pack.resolve(ref.replaceAll(RegExp(r'\([^)]*\)\.?'), ''));
  }
  final exact = pack.resolve(ref);
  if (exact.isNotEmpty) return exact;
  final parts = ref.split('.');
  if (parts.length == 1) return _onlyLine(pack, ref);
  // The line of a page in Plato or Aristotle, and what a text does not divide.
  if (parts.length > 2 || _page.hasMatch(parts.first)) {
    final part = pack.resolve(parts.take(parts.length - 1).join('.'));
    if (part.isNotEmpty) return part;
  }
  // Books before the page, `5.1022b.32`, are not needed to find it.
  final page = parts.where(_page.hasMatch).firstOrNull;
  return page == null || page == ref ? const [] : pack.resolve(page);
}

final _page = RegExp(r'^\d+[a-e]$');

/// The word of [passage] where the place at [ref] begins, if the text marks it: a
/// passage may be a whole column of Bekker's Aristotle. Otherwise its first word.
int startOfCitedPlace(Pack pack, int passage, String ref) {
  final from = pack.start(passage), to = pack.end(passage), parts = ref.split('.');
  final line = parts.length > 1 && _page.hasMatch(parts[parts.length - 2])
      ? '${parts[parts.length - 2]}${parts.last}'
      : null;
  final section = parts.last.startsWith('§') ? int.tryParse(parts.last.substring(1)) : null;
  var at = from;
  for (final a in pack.annotations) {
    if (a.type != 'milestone' || a.start < from || a.start >= to) continue;
    final n = a.data['n'];
    if (n == null) continue;
    if (n == line) return a.start;
    if (section != null && a.data['unit'] == 'section') {
      final number = int.tryParse(n);
      if (number != null && number <= section && a.start > at) at = a.start;
    }
  }
  return at;
}

/// Songs in tragedies count their lines below a number of their own, `1.107`.
/// A line is found if there is only one with its number.
List<int> _onlyLine(Pack pack, String line) {
  int? found;
  for (var p = 0; p < pack.passageCount; p++) {
    if (!pack.refs[p].endsWith('.$line')) continue;
    if (found != null) return const [];
    found = p;
  }
  return [?found];
}

/// The marks for sections in a text, where they stand and their numbers.
final _sections = Expando<List<(int, int)>>();

List<(int, int)> _sectionsOf(Pack pack) => [
  for (final a in pack.annotations)
    if (a.type == 'milestone' && a.data['unit'] == 'section')
      if (int.tryParse(a.data['n'] ?? '') case final n?) (a.start, n),
]..sort((a, b) => a.$1 - b.$1);

/// The passage that has section `10.§133`, or begins it, by the marks for sections
/// in its book.
List<int> _section(Pack pack, String ref) {
  final [...book, last] = ref.split('.');
  final wanted = int.tryParse(last.substring(1));
  final within = book.isEmpty ? const <int>[] : pack.find(book.join('.'));
  if (wanted == null || within.isEmpty) return const [];
  final from = pack.start(within.first), to = pack.end(within.last);
  int? at, number;
  for (final (start, n) in _sections[pack] ??= _sectionsOf(pack)) {
    if (start < from) continue;
    if (start >= to) break;
    if (n <= wanted && n >= (number ?? 0)) (at, number) = (start, n);
  }
  return at == null ? const [] : [pack.passageOf(at)];
}

/// `2.2.#43`: names of speakers are passages too, but no verses, and the parts of
/// a verse that speakers share, `634` and `634b`, are one.
List<int> _verseOfScene(Pack pack, String ref) {
  final [...scene, last] = ref.split('.');
  final verses = <String, List<int>>{};
  for (final p in pack.find(scene.join('.'))) {
    if (_verse.firstMatch(pack.refs[p])?[1] case final number?) (verses[number] ??= []).add(p);
  }
  final n = int.tryParse(last.substring(1)) ?? 0;
  return verses.isEmpty ? const [] : verses.values.elementAt((n - 1).clamp(0, verses.length - 1));
}

final _verse = RegExp(r'\.(\d+)[a-z]?$');

/// Where a dictionary cites a passage of a text: in the line [token] of
/// [article], from [start] to [end], as the place [ref].
typedef DictionaryCitation = ({int article, int token, int start, int end, String ref});

/// The passages of [text] that [dictionary] cites, each with where. A place that
/// covers more than a few passages, such as a whole book, says nothing about any
/// of them and is left out.
///
/// The app does other things in between where [pause] says so.
Future<Map<int, List<DictionaryCitation>>> dictionaryCitations(
  Pack dictionary,
  Pack text, {
  Future<void>? Function()? pause,
}) async {
  const most = 8;
  final out = <int, List<DictionaryCitation>>{}, layer = dictionary.layer(placesLayer);
  if (layer == null) return out;
  // Lines often name the same place, and few lines name this work.
  final holds = <String, bool>{}, named = <int, List<CitedPlace>>{};
  for (var i = 0; i < layer.terms.length; i++) {
    final places = [
      for (final p in readPlaces(layer.terms[i]))
        if (holds[p.work] ??= holdsWork(text.info, p.work)) p,
    ];
    if (places.isNotEmpty) named[i] = places;
    if (pause?.call() case final wait?) await wait;
  }
  if (named.isEmpty) return out;
  final found = <(String, String), List<int>>{};
  for (var article = 0; article < dictionary.passageCount; article++) {
    for (var t = dictionary.start(article); t < dictionary.end(article); t++) {
      for (final p in named[layer.id(t)] ?? const <CitedPlace>[]) {
        final passages = found[(p.work, p.ref)] ??= findCitedPlace(text, p.work, p.ref);
        if (passages.length > most) continue;
        for (final passage in passages) {
          (out[passage] ??= []).add((
            article: article,
            token: t,
            start: p.start,
            end: p.end,
            ref: p.ref,
          ));
        }
      }
    }
    if (pause?.call() case final wait?) await wait;
  }
  return out;
}

/// Where the place that [at] cites begins in the text of its article, which does
/// not count the headword.
int placeInArticle(Pack dictionary, DictionaryCitation at) {
  final text = dictionary.layer('text')!, after = dictionary.layer('after')!;
  var before = 0;
  for (var t = dictionary.start(at.article) + 1; t < at.token; t++) {
    before += text.value(t).length + after.value(t).length;
  }
  return before + at.start;
}

/// The words of an article up to the place that it cites: what the dictionary
/// says there, and mostly the quotation.
String beforeCitation(Pack dictionary, DictionaryCitation at) {
  const most = 110;
  final line = dictionary.layer('text')!.value(at.token);
  final end = at.end.clamp(0, line.length);
  var from = at.start.clamp(0, end) - most;
  if (from <= 0) return line.substring(0, end).trim();
  final space = line.indexOf(RegExp(r'\s'), from);
  if (space >= 0 && space < at.start) from = space;
  return '… ${line.substring(from, end).trim()}';
}
