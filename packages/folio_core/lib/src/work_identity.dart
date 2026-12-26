/// The corpus as scholars name it, `Author → Work → Language → Source / Variant`,
/// whatever collection a text comes from. Editions and translations of a work
/// stand together, and unrelated works are never offered beside each other.
library;

import 'authors.dart';
import 'fold.dart';
import 'cited_places.dart';
import 'pack.dart';
import 'refs.dart';

/// What tells the place of a text in the corpus. [book] is the book of the Bible
/// that it holds, such as `MAT`, if its publisher says so.
typedef WorkFacts = ({
  String id,
  String? author,
  String title,
  String language,
  String references,
  String? book,
});

WorkFacts factsOf(PackInfo info) => (
  id: info.id,
  author: info.author,
  title: info.title,
  language: info.language,
  references: info.references,
  book: null,
);

/// The texts of a work in one language.
typedef CorpusLanguageGroup<T> = ({String language, List<T> variants});

/// A group of editions/translations belonging to the same canonical work.
class CorpusWorkGroup<T> {
  const CorpusWorkGroup({
    required this.key,
    required this.author,
    required this.title,
    required this.languages,
  });

  final String key;
  final String author;
  final String title;

  /// Its languages, with that of the original first.
  final List<CorpusLanguageGroup<T>> languages;

  List<T> get variants => [for (final l in languages) ...l.variants];

  /// The code of the book of the Bible that it is, such as `MAT`, or null.
  String? get book => key.startsWith(_bookKey) ? key.substring(_bookKey.length) : null;
}

/// All works under one canonical author or scriptural collection (e.g. `Bible`,
/// `Qur'an`, `Plato`, `Augustine`, `Al-Ghazali`).
class CorpusAuthorGroup<T> {
  const CorpusAuthorGroup({required this.author, required this.works, this.spellings = const {}});

  /// Normalized spellings drawn from this corpus and the curated name list.
  final Set<String> spellings;

  /// A prefix can start at any word. Platon should not match Neoplatonicus.
  bool matchesName(String query, {String? localized}) {
    final needle = plainName(query);
    if (needle.isEmpty) return true;
    bool matches(String name) => name.startsWith(needle) || name.contains(' $needle');
    return matches(plainName(author)) ||
        (localized != null && matches(plainName(localized))) ||
        spellings.any(matches);
  }

  final String author;
  final List<CorpusWorkGroup<T>> works;

  int get variantCount =>
      works.fold(0, (n, w) => n + w.languages.fold(0, (n, l) => n + l.variants.length));
}

/// Texts of any origin in the order author, work, language, variant.
///
/// The ids of many texts have the numbers of the Thesaurus Linguae Graecae and
/// similar lists for author and work. From them it learns that `Lucianus` is
/// Lucian of Samosata, and which work an `Euthyphro` without a number is.
class Corpus<T> {
  Corpus._(this.authors, this._byId, this._works, this._names, this._numbered);

  factory Corpus.of(Iterable<T> items, WorkFacts Function(T item) factsOf) {
    final all = [for (final item in items) (item: item, facts: factsOf(item))];
    final names = _Names.learnt([for (final a in all) a.facts]);

    // Titles of numbered works. A title that two works of an author have tells nothing.
    final numbered = <String, String?>{};
    for (final (item: _, :facts) in all) {
      final key = _numberedKey(facts.id);
      if (key == null || _scripture(facts) != null) continue;
      final title = _titled(names.of(facts), facts.title);
      numbered.update(title, (other) => other == key ? key : null, ifAbsent: () => key);
    }

    final found = <String, Map<String, List<({T item, WorkFacts facts})>>>{};
    // `Constantinus Imperator` and `Constantinus imperator` are one.
    final spelt = <String, String>{};
    final spellings = <String, Set<String>>{};
    for (final a in all) {
      final name = names.of(a.facts), author = spelt[plainName(name)] ??= name;
      if (author != bibleAuthor && author != quranAuthor) {
        final raw = plainName(a.facts.author ?? '');
        if (raw.isNotEmpty && !_Names._nobody.contains(raw)) {
          (spellings[author] ??= {}).add(raw);
        }
      }
      ((found[author] ??= {})[_keyOf(a.facts, author, numbered)] ??= []).add(a);
    }

    final byId = <String, CorpusWorkGroup<T>>{}, works = <String, CorpusWorkGroup<T>>{};
    final authors = [
      for (final MapEntry(key: author, value: ofAuthor) in found.entries)
        CorpusAuthorGroup<T>(
          author: author,
          spellings: Set.unmodifiable({
            ...?spellings[author],
            ...authorAliases(author).map(plainName),
          }),
          works: [
            for (final MapEntry(:key, value: texts) in ofAuthor.entries)
              () {
                final group = CorpusWorkGroup<T>(
                  key: key,
                  author: author,
                  title: _title(key, texts.map((t) => t.facts)),
                  languages: _languages(texts),
                );
                for (final t in texts) {
                  byId[t.facts.id] = group;
                }
                return works[key] = group;
              }(),
          ]..sort(_byTitle),
        ),
    ]..sort((a, b) => _compareAuthors(a.author, b.author));
    return Corpus._(authors, byId, works, names, numbered);
  }

  /// The Bible and the Qur'an first, then by name, and texts without an author,
  /// whose name is empty, last.
  final List<CorpusAuthorGroup<T>> authors;

  final Map<String, CorpusWorkGroup<T>> _byId, _works;
  final _Names _names;
  final Map<String, String?> _numbered;

  /// The work of which a text with these [facts] is an edition or translation,
  /// whether the corpus has this text itself or not. Null if there is none.
  CorpusWorkGroup<T>? workOf(WorkFacts facts) {
    if (_byId[facts.id] ?? _byId[basePackId(facts.id)] case final found?) return found;
    return _works[_keyOf(facts, _names.of(facts), _numbered)];
  }

  static List<CorpusLanguageGroup<T>> _languages<T>(List<({T item, WorkFacts facts})> texts) {
    final byLanguage = <String, List<({T item, WorkFacts facts})>>{};
    for (final t in texts) {
      (byLanguage[t.facts.language.split('-').first] ??= []).add(t);
    }
    return [
      for (final MapEntry(:key, :value) in byLanguage.entries)
        (
          language: key,
          variants: [
            for (final t in value..sort((a, b) => a.facts.title.compareTo(b.facts.title))) t.item,
          ],
        ),
    ]..sort((a, b) {
      final rank = variantLanguageRank(a.language) - variantLanguageRank(b.language);
      return rank != 0 ? rank : a.language.compareTo(b.language);
    });
  }

  static int _byTitle<T>(CorpusWorkGroup<T> a, CorpusWorkGroup<T> b) {
    // The books of the Bible keep their order, after the whole Bibles.
    int place(CorpusWorkGroup<T> w) => switch (w.book) {
      final book? => 1 + _bookOrder.indexOf(book),
      null => w.key == _bible ? 0 : _bookOrder.length + 1,
    };
    final places = place(a) - place(b);
    return places != 0 ? places : _compareNames(a.title, b.title);
  }
}

/// `1 Enoch` before `10 Homilies`: numbers in names count as numbers.
int _compareNames(String a, String b) {
  final order = _sortKey(a).compareTo(_sortKey(b));
  return order != 0 ? order : a.compareTo(b);
}

String _sortKey(String name) =>
    plainName(name).replaceAllMapped(_digits, (m) => m[0]!.padLeft(6, '0'));

final _digits = RegExp(r'\d+');

int _compareAuthors(String a, String b) {
  int rank(String name) => switch (name) {
    bibleAuthor => 0,
    quranAuthor => 1,
    '' => 3,
    _ => 2,
  };
  final order = rank(a) - rank(b);
  return order != 0 ? order : _compareNames(a, b);
}

/// Stand in place of an author.
const bibleAuthor = 'Bible', quranAuthor = "Qur'an";
const _bible = 'bible', _bookKey = 'bible:';

/// The author of each text, with the names that the numbers in ids have taught.
class _Names {
  _Names._(this._byNumber, this._byName);

  factory _Names.learnt(List<WorkFacts> all) {
    final byNumber = <String, Map<String, int>>{}, byName = <String, Map<String, int>>{};
    for (final f in all) {
      final number = _authorNumber(f.id), raw = f.author?.trim() ?? '';
      if (number == null || raw.isEmpty) continue;
      final name = knownAuthor(raw);
      void count(Map<String, Map<String, int>> of, String key, String value) =>
          (of[key] ??= {}).update(value, (n) => n + 1, ifAbsent: () => 1);
      count(byNumber, number, name);
      count(byName, plainName(raw), number);
      // `Plautus, Titus Maccius` is `Plautus` elsewhere, and `P. Vergilius Maro (Virgil)` Virgil.
      final short = _shortName(raw);
      if (short != null) count(byName, short, number);
    }
    // Nobody's works have numbers, too, and are not one author's for that.
    final shown = {
      for (final MapEntry(key: number, value: names) in byNumber.entries)
        number: _most({
          for (final e in names.entries)
            if (!_nobody.contains(plainName(e.key))) e.key: e.value,
        }, orElse: names.keys.first),
    };
    return _Names._(shown, {
      for (final MapEntry(key: name, value: numbers) in byName.entries)
        if (!_nobody.contains(name))
          if ({for (final n in numbers.keys) shown[n]!} case final one when one.length == 1)
            name: one.single,
    });
  }

  final Map<String, String> _byNumber, _byName;

  String of(WorkFacts facts) {
    if (_scripture(facts) case final name?) return name;
    final raw = facts.author?.trim() ?? '';
    if (_byNumber[_authorNumber(facts.id)] case final name?) return name;
    if (raw.isEmpty) return '';
    final name = knownAuthor(raw);
    return _byName[plainName(name)] ?? _byName[plainName(raw)] ?? name;
  }

  static const _nobody = {'anonymous', 'anonymus', 'anomynus', 'auctor incertus'};

  static String? _shortName(String name) {
    final short =
        RegExp(r'\(([^)]+)\)\s*$').firstMatch(name)?[1] ??
        (name.contains(',') ? name.substring(0, name.indexOf(',')) : null);
    return short == null || short.trim().isEmpty ? null : plainName(short);
  }
}

/// The name that occurs most, and the first of several that occur equally often.
String _most(Map<String, int> counts, {required String orElse}) {
  var best = orElse, most = 0;
  counts.forEach((name, n) {
    if (n > most) (best, most) = (name, n);
  });
  return best;
}

final _number = RegExp(r'^((?:tlg|phi|stoa)\d{4}[a-z]?)\.((?:tlg|phi|stoa|abo)\d{3}[a-z]?)\b');

/// The texts of the Plato Reader, and the German ones named after them, have the
/// numbers of three dialogues in a wrong order. The ids stay, since readers have
/// these texts already: here is the right number of each.
final _platoReader = RegExp(r'\.(?:plato|schleiermacher)-[a-z]+$');
const _misnumbered = {
  'tlg009': 'tlg011', // Symposium
  'tlg010': 'tlg009', // Parmenides
  'tlg011': 'tlg010', // Philebus
};

final _greekNumber = RegExp(r'^(?:glaux|diorisis)\.(\d{4})-(\d{3})\b');
final _machineSuffix = RegExp(r'-[a-z]{2,3}-machine$');
final _matchedSuffix = RegExp(r'-as-(.+)$');
final _parenthetical = RegExp(r'\s*\([^)]*\)\s*$');

/// The numbers of author and work in [id]. GLAUx and Diorisis write those of the
/// Thesaurus Linguae Graecae in their own way.
(String author, String work)? _numbersIn(String id) {
  final base = basePackId(id);
  if (_number.firstMatch(base.toLowerCase()) case final m?) {
    final (author, work) = (m[1]!, m[2]!);
    if (author == 'tlg0059' && _platoReader.hasMatch(base)) {
      return (author, _misnumbered[work] ?? work);
    }
    return (author, work);
  }
  if (_greekNumber.firstMatch(base) case final m?) return ('tlg${m[1]}', 'tlg${m[2]}');
  return null;
}

String? _authorNumber(String id) => _numbersIn(id)?.$1;

String? _numberedKey(String id) => switch (_numbersIn(id)) {
  (final author, final work) => 'cts:$author.$work',
  null => null,
};

/// Strips derived suffixes (`-de-machine`, `-as-<base>`) to recover the base
/// work identifier when a text was derived from another pack.
String basePackId(String id) {
  final asMatch = _matchedSuffix.firstMatch(id);
  if (asMatch != null) return basePackId(asMatch.group(1)!);
  if (_machineSuffix.hasMatch(id)) return id.replaceFirst(_machineSuffix, '');
  return id;
}

/// `Bible` or `Qur'an`, for texts that are one or a part of it.
String? _scripture(WorkFacts f) {
  if (f.references == 'bible') return bibleAuthor;
  if (f.references != 'plain') return null;
  if (const {'tlg0031', 'tlg0527'}.contains(_authorNumber(f.id))) return bibleAuthor;
  final id = basePackId(f.id).toLowerCase();
  if (id == 'quran' || id.startsWith('quran-')) return quranAuthor;
  return _quranTitle.hasMatch(plainName(f.title)) ? quranAuthor : null;
}

final _quranTitle = RegExp(r'(?<!\S)(?:qur ?an|koran|alcoran(?:us)?|القران)(?!\S)');

/// The book of the Bible that a text holds, or null for a whole Bible.
String? _bookOf(WorkFacts f) {
  if (f.book case final book?) return book;
  if (_numbersIn(f.id) case (final author, final work)?) {
    if (bibleBookOf('$author.$work') case final book?) return book;
  }
  // `Mark (Westcott–Hort Greek New Testament)`, `Mark, Bohairic`
  return bookCode(f.title.replaceFirst(_parenthetical, '').split(',').first.trim());
}

bool _named(String author) {
  final name = plainName(author);
  return name.isNotEmpty && !_Names._nobody.contains(name);
}

String _titled(String author, String title) =>
    'work:${plainName(author)}::${plainName(_canonicalTitle(author, title))}';

String _keyOf(WorkFacts f, String author, Map<String, String?> numbered) {
  switch (author) {
    case bibleAuthor:
      final book = _bookOf(f);
      if (book != null) return '$_bookKey$book';
      return f.references == 'bible' ? _bible : _numberedKey(f.id) ?? _bible;
    case quranAuthor:
      return 'quran';
  }
  if (_numberedKey(f.id) case final key?) return key;
  // A generic attribution or an ambiguous title cannot identify an edition.
  if (!_named(author)) return 'id:${basePackId(f.id)}';
  final title = _titled(author, f.title);
  if (title.endsWith('::') || (numbered.containsKey(title) && numbered[title] == null)) {
    return 'id:${basePackId(f.id)}';
  }
  return numbered[title] ?? title;
}

String _title(String key, Iterable<WorkFacts> texts) {
  if (key == _bible) return bibleAuthor;
  if (key == 'quran') return quranAuthor;
  if (key.startsWith(_bookKey)) return bookName(key.substring(_bookKey.length));
  final titles = <String, int>{};
  for (final f in texts) {
    titles.update(f.title.replaceFirst(_parenthetical, '').trim(), (n) => n + 1, ifAbsent: () => 1);
  }
  return _most(titles, orElse: titles.keys.first);
}

final _bookOrder = bookCodes.toList();

/// Canonical author heading for grouping texts in the library and source browser.
///
/// Bibles group under `Bible`, Qur'an editions/translations under `Qur'an`, and
/// authored works under their normalised author name. Works without an author
/// fall back to an empty string (displayed under an unattributed/other group).
String authorGroupOf(PackInfo info) {
  final facts = factsOf(info);
  return _scripture(facts) ?? knownAuthor(facts.author ?? '');
}

/// Shared titles for independently catalogued editions. Keep anthologies and
/// commentaries distinct from the works they contain or discuss.
String workTitleOf(PackInfo info) {
  if (info.references == 'bible') return 'Bible';
  final author = authorGroupOf(info);
  if (author == "Qur'an") return author;
  return _canonicalTitle(author, info.title);
}

String _canonicalTitle(String author, String raw) {
  final title = raw.replaceFirst(_parenthetical, '').trim();
  if (author != 'Pseudo-Dionysius') return title;
  return switch (title.toLowerCase()) {
    'the mystical theology' ||
    'mystical theology' ||
    'de mystica theologia' => 'De mystica theologia',
    'on the divine names' || 'de divinis nominibus' => 'De divinis nominibus',
    'the celestial hierarchy' || 'de caelesti hierarchia' => 'De caelesti hierarchia',
    _ => title,
  };
}

/// Canonical work key shared across editions, languages, and translations of
/// the same work, as far as the text itself tells. A [Corpus] knows more.
String workKeyOf(PackInfo info) => _keyOf(factsOf(info), authorGroupOf(info), const {});

/// Whether [a] and [b] are editions, translations, or derived copies of the
/// same work and therefore sensible parallel-reading / alignment candidates.
///
/// Unrelated authored works (e.g. Augustine vs Kant, or Plato vs Al-Ghazali)
/// return `false` so the reader never offers to align them against each other.
bool isSameWork(PackInfo a, PackInfo b) {
  if (a.id == b.id) return true;
  // A Bible holds each of its books.
  if (a.references == 'bible' && b.references == 'bible') return true;
  if (a.references != b.references) return false;
  if (b.id.endsWith('-as-${a.id}') || a.id.endsWith('-as-${b.id}')) return true;
  if (basePackId(a.id) == basePackId(b.id)) return true;
  if (workKeyOf(a) == workKeyOf(b)) return true;
  // Only one of them has a number: then the title decides.
  if ((_numberedKey(a.id) == null) == (_numberedKey(b.id) == null)) return false;
  final author = authorGroupOf(a);
  return _named(author) &&
      plainName(_canonicalTitle(author, a.title)).isNotEmpty &&
      author == authorGroupOf(b) &&
      _titled(author, a.title) == _titled(author, b.title);
}

/// Whether [candidate] may be offered as a parallel text for [base] in the
/// reader's Compare menu.
///
/// Always allows editions/translations of the same work ([isSameWork]). Also
/// allows two unattributed plain-text imports (`author == null` on both) when
/// neither has a CTS identifier, so ad-hoc user imports of a text and its
/// translation can still be aligned without metadata. Never offers a work by a
/// different named author.
bool isParallelCandidate(PackInfo base, PackInfo candidate) {
  if (base.id == candidate.id) return false;
  if (base.references != candidate.references) return false;
  if (isSameWork(base, candidate)) return true;
  final baseAuthor = authorGroupOf(base);
  final candAuthor = authorGroupOf(candidate);
  if (baseAuthor.isNotEmpty || candAuthor.isNotEmpty) return false;
  if (_numbersIn(base.id) != null || _numbersIn(candidate.id) != null) return false;
  return true;
}

/// Ranks source/original classical languages ahead of modern translations when
/// sorting variants of a work.
int variantLanguageRank(String language) {
  final lang = language.split('-').first;
  return switch (lang) {
    'grc' => 0,
    'hbo' || 'he' || 'arc' => 1,
    'la' => 2,
    'ar' || 'syc' || 'syr' || 'cop' || 'sa' => 3,
    _ => 4,
  };
}

/// A group of editions/translations belonging to the same canonical work.
class WorkGroup<T> {
  const WorkGroup({
    required this.key,
    required this.author,
    required this.title,
    required this.variants,
  });

  final String key;
  final String author;
  final String title;
  final List<T> variants;
}

/// All works under one canonical author or scriptural collection (e.g. `Bible`,
/// `Qur'an`, `Plato`, `Augustine`, `Al-Ghazali`).
class AuthorGroup<T> {
  const AuthorGroup({required this.author, required this.works});

  final String author;
  final List<WorkGroup<T>> works;

  int get variantCount => works.fold(0, (n, w) => n + w.variants.length);
}

/// Groups [items] into the canonical scholarly hierarchy:
/// `Author → Work → Language / Edition / Variant`.
List<AuthorGroup<T>> groupByAuthorAndWork<T>(
  Iterable<T> items,
  PackInfo Function(T item) infoOf, {
  String unattributedAuthor = '',
}) {
  final byAuthor = <String, Map<String, ({String title, List<T> variants})>>{};
  for (final item in items) {
    final info = infoOf(item);
    final rawAuthor = authorGroupOf(info);
    final author = rawAuthor.isEmpty ? unattributedAuthor : rawAuthor;
    final key = workKeyOf(info);
    final works = byAuthor.putIfAbsent(author, () => {});
    final cleanTitle = workTitleOf(info);
    works.putIfAbsent(key, () => (title: cleanTitle, variants: [])).variants.add(item);
  }

  final authors = <AuthorGroup<T>>[];
  final sortedAuthors = byAuthor.keys.toList()
    ..sort((a, b) {
      if (a == b) return 0;
      if (a == unattributedAuthor && b != unattributedAuthor) return 1;
      if (b == unattributedAuthor && a != unattributedAuthor) return -1;
      if (a == 'Bible') return -1;
      if (b == 'Bible') return 1;
      if (a == "Qur'an") return -1;
      if (b == "Qur'an") return 1;
      return fold(a, 'la').compareTo(fold(b, 'la'));
    });

  for (final author in sortedAuthors) {
    final worksMap = byAuthor[author]!;
    final works = <WorkGroup<T>>[
      for (final MapEntry(:key, :value) in worksMap.entries)
        WorkGroup<T>(
          key: key,
          author: author,
          title: value.title,
          variants: List<T>.of(value.variants)
            ..sort((a, b) {
              final ia = infoOf(a), ib = infoOf(b);
              final byRank = variantLanguageRank(
                ia.language,
              ).compareTo(variantLanguageRank(ib.language));
              if (byRank != 0) return byRank;
              return ia.title.compareTo(ib.title);
            }),
        ),
    ]..sort((a, b) => fold(a.title, 'la').compareTo(fold(b.title, 'la')));
    authors.add(AuthorGroup<T>(author: author, works: works));
  }
  return authors;
}

/// A source is scoped to one work and language. Distinct editions retained
/// under it remain selectable by pack id even when their labels coincide.
class SourceGroup<T> {
  const SourceGroup(this.source, this.variants);
  final String source;
  final List<T> variants;
}

class LanguageGroup<T> {
  const LanguageGroup(this.language, this.sources);
  final String language;
  final List<SourceGroup<T>> sources;
}

extension WorkLanguages<T> on WorkGroup<T> {
  List<LanguageGroup<T>> languages(PackInfo Function(T) infoOf) {
    final groups = <String, Map<String, List<T>>>{};
    for (final item in variants) {
      final info = infoOf(item);
      final language = info.language.toLowerCase();
      final source = info.source.trim();
      groups.putIfAbsent(language, () => {}).putIfAbsent(source, () => []).add(item);
    }
    final codes = groups.keys.toList()
      ..sort((a, b) {
        final rank = variantLanguageRank(a).compareTo(variantLanguageRank(b));
        return rank != 0 ? rank : a.compareTo(b);
      });
    final result = <LanguageGroup<T>>[];
    for (final code in codes) {
      final sources = groups[code]!;
      final names = sources.keys.toList()..sort();
      result.add(
        LanguageGroup(code, [
          for (final name in names)
            SourceGroup(
              name,
              sources[name]!..sort((a, b) {
                final x = infoOf(a), y = infoOf(b);
                final order = (x.edition ?? '').compareTo(y.edition ?? '');
                return order != 0 ? order : x.id.compareTo(y.id);
              }),
            ),
        ]),
      );
    }
    return result;
  }
}
