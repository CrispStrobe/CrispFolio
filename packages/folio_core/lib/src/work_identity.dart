/// The corpus as scholars name it, `Author → Work → Language → Source / Variant`,
/// whatever collection a text comes from. Editions and translations of a work
/// stand together, and unrelated works are never offered beside each other.
library;

import 'authors.dart';
import 'edition_graph.dart';
import 'authors_within.dart';
import 'speakers_within.dart';
import 'cited_places.dart';
import 'facing_columns.dart';
import 'pack.dart';
import 'refs.dart';
import 'vetera_sections.dart';
import 'source_recensions.dart';
import 'work_parts.dart';
import 'work_titles.dart';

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

/// The texts of a work that one translator made in a language, from any source. Or those that are the original,
/// or whose sources name no translator: then [translator] is null.
class TranslatorGroup<T> {
  const TranslatorGroup(this.translator, this.variants);

  /// See [PackInfo.translator].
  final String? translator;
  final List<T> variants;
}

/// The texts of a work in one language.
class LanguageGroup<T> {
  const LanguageGroup(this.language, this.translators, {required this.original});

  final String language;

  /// Whether the work was written in this language, as far as we can tell.
  final bool original;

  /// First the texts of the original, in other languages first those with a name.
  final List<TranslatorGroup<T>> translators;

  List<T> get variants => [for (final t in translators) ...t.variants];

  /// Who translated [variant], if its source says so.
  String? translatorOf(T variant) =>
      translators.where((t) => t.variants.contains(variant)).firstOrNull?.translator;
}

/// What a text that holds several works has of one of them. It is told by the id of another text of the [work], or
/// by [author] and [title] if there may be none.
class WorkWithin {
  const WorkWithin({this.work, this.author, this.title, this.place, this.translator, this.language})
    : assert(work != null || title != null);

  final String? work, author, title;

  /// Where it begins, as a reader would write it: `PG 124, 1033`.
  final String? place;

  /// Who translated it, if not all of the text is by the same translator.
  final String? translator;

  /// The language in which it was written, if that is known. A text in another one is a translation, even if nobody
  /// tells by whom.
  final String? language;
}

/// A group of editions/translations belonging to the same canonical work.
class WorkGroup<T> {
  const WorkGroup({
    required this.key,
    required this.author,
    required this.title,
    required this.languages,
    this._parts = const {},
    this._volumes = const {},
    this._begins = const {},
  });

  /// The texts that hold other works besides this one, by their ids: where this one
  /// begins there, if that is known.
  final Map<String, String?> _volumes;

  /// By the ids of these texts, where any of their works begin, if [WorkWithin] told so.
  final Map<String, List<String>> _begins;

  /// Whether the text with this [id] holds other works, too, as a volume of an
  /// author's collected writings does.
  bool holdsMore(String id) => _volumes.containsKey(basePackId(id));

  /// The place where the work begins in the text with this [id], if that is a volume and
  /// the place is known.
  String? placeIn(String id) => _volumes[basePackId(id)];

  /// Where to go on reading the work in a [volume]: at the [last] place if that is in this
  /// work, else where it begins. Null if nothing is known of the volume.
  String? readingPlaceIn(Pack volume, {String? last}) {
    final id = basePackId(volume.info.id);
    int? passageAt(String? ref) =>
        ref == null ? null : volume.find(ref).firstOrNull ?? volume.resolve(ref).firstOrNull;
    var place = placeIn(id);
    // A volume from before its long parts were divided has only these.
    while (place != null && passageAt(place) == null) {
      final above = place.lastIndexOf('.');
      place = above < 0 ? null : place.substring(0, above);
    }
    final begin = passageAt(place), at = passageAt(last);
    if (begin == null) return null;
    if (at == null || at < begin) return place;
    for (final other in [
      ...?placesWithin[id]?.values,
      ...?authorsWithin[id]?.values,
      ...?speakersWithin[id]?.values,
      ...?_begins[id],
    ]) {
      if (passageAt(other) case final next? when next > begin && next <= at) return place;
    }
    return last;
  }

  /// By the ids of the texts that hold only a part: which one.
  final Map<String, List<int>> _parts;

  /// The part of the work that the text with this [id] holds, such as `[2]` for
  /// its second book, or null for all of it.
  List<int>? partOf(String id) => _parts[id] ?? _parts[basePackId(id)];

  /// Whether two of its texts cannot stand side by side: they hold nothing in
  /// common, as two books do, or one is a volume, which counts its own pages.
  bool areApart(String a, String b) {
    if (a != b && (holdsMore(a) || holdsMore(b))) return true;
    final (one, other) = (partOf(a), partOf(b));
    if (one == null || other == null) return false;
    for (var i = 0; i < one.length && i < other.length; i++) {
      if (one[i] != other[i]) return true;
    }
    return false;
  }

  /// How two parts follow each other: `[1]`, `[2]`, `[2, 1]`, `[10]`. A whole text
  /// comes first.
  static int compareParts(List<int> a, List<int> b) {
    for (var i = 0; i < a.length && i < b.length; i++) {
      if (a[i] != b[i]) return a[i] - b[i];
    }
    return a.length - b.length;
  }

  final String key;
  final String author;
  final String title;

  /// Its languages, with that of the original first.
  final List<LanguageGroup<T>> languages;

  List<T> get variants => [for (final l in languages) ...l.variants];

  /// Everybody who translated it, as far as the sources tell.
  Set<String> get translators => {
    for (final l in languages)
      for (final t in l.translators) ?t.translator,
  };

  /// The code of the book of the Bible that it is, such as `MAT`, or null.
  String? get book => key.startsWith(_bookKey) ? key.substring(_bookKey.length) : null;
}

/// All works under one canonical author or scriptural collection (e.g. `Bible`,
/// `Qur'an`, `Plato`, `Augustine`, `Al-Ghazali`).
class AuthorGroup<T> {
  const AuthorGroup({required this.author, required this.works, this.spellings = const {}});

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
  final List<WorkGroup<T>> works;

  /// A text that stands under several works counts once.
  int get variantCount => {for (final w in works) ...w.variants}.length;
}

/// Texts of any origin in the order author, work, language, variant.
///
/// The ids of many texts have the numbers of the Thesaurus Linguae Graecae and
/// similar lists for author and work. From them it learns that `Lucianus` is
/// Lucian of Samosata, and which work an `Euthyphro` without a number is.
class Corpus<T> {
  Corpus._(this.authors, this._byId, this._works, this._names, this._titles);

  /// With [once], a text that holds several works stands only where its own title and
  /// author put it, as in a list of what is on a device. [translatorOf] tells who translated a text,
  /// and [within] which works the texts with these ids hold, besides [worksWithin].
  factory Corpus.of(
    Iterable<T> items,
    WorkFacts Function(T item) factsOf, {
    bool once = false,
    String? Function(T item)? datasetWork,
    String? Function(T item)? translatorOf,
    Map<String, List<WorkWithin>> within = const {},
  }) {
    final all = [for (final item in items) (item: item, facts: factsOf(item))];
    final names = _Names.learnt([for (final a in all) a.facts]);

    final titles = _WorkTitles.of([
      for (final a in all)
        if (_scripture(a.facts) == null) (names.of(a.facts), a.facts),
    ]);

    final found = <String, Map<String, List<({T item, WorkFacts facts})>>>{};
    // `Constantinus Imperator` and `Constantinus imperator` are one.
    final spelt = <String, String>{};
    final spellings = <String, Set<String>>{};
    for (final a in all) {
      final name = names.of(a.facts), author = spelt[plainName(name)] ??= name;
      if (author != bibleAuthor && author != quranAuthor) {
        final raw = plainName(a.facts.author ?? '');
        final own = !textAuthors.containsKey(basePackId(a.facts.id));
        if (own && raw.isNotEmpty && !_Names._nobody.contains(raw)) {
          (spellings[author] ??= {}).add(raw);
        }
      }
      ((found[author] ??= {})[_keyOf(a.facts, author, titles)] ??= []).add(a);
    }

    // Bridge the existing title groups only when independent evidence
    // agrees. This changes discovery, never the numbering of either text.
    final edges = <String, Set<(String, String)>>{};
    final identities = <(String, String), Set<String>>{};
    for (final MapEntry(key: author, value: groups) in found.entries) {
      if (author == bibleAuthor || author == quranAuthor) continue;
      for (final MapEntry(key: key, value: texts) in groups.entries) {
        final node = (author, key);
        for (final t in texts) {
          final f = t.facts;
          if (f.references != 'plain' || titles.partOf(author, f) != null) continue;
          final authority = reviewedEditions.identify(f.author, _titleOf(f));
          if (authority != null) {
            (edges[authority.id] ??= {}).add(node);
            (identities[node] ??= {}).add(authority.id);
          }
          if (datasetWork?.call(t.item) case final path?) {
            (edges['dataset:$path'] ??= {}).add(node);
          }
        }
      }
    }
    final adjacent = <(String, String), Set<(String, String)>>{};
    for (final nodes in edges.values) {
      if (nodes.length < 2) continue;
      for (final node in nodes.skip(1)) {
        (adjacent[nodes.first] ??= {}).add(node);
        (adjacent[node] ??= {}).add(nodes.first);
      }
    }
    final aliases = <String, String>{};
    final visited = <(String, String)>{};
    for (final node in adjacent.keys) {
      if (!visited.add(node)) continue;
      final component = [node];
      for (var i = 0; i < component.length; i++) {
        for (final other in adjacent[component[i]]!) {
          if (visited.add(other)) component.add(other);
        }
      }
      final numbered = component.where((n) => n.$2.startsWith('cts:')).toList();
      final known = {for (final n in component) ...?identities[n]};
      if (numbered.length > 1 || known.length > 1) continue;
      component.sort((a, b) => a.$2.compareTo(b.$2));
      final anchor = numbered.firstOrNull ?? component.first;
      final group = found[anchor.$1]![anchor.$2]!;
      for (final other in component) {
        if (other == anchor) continue;
        final moved = found[other.$1]!.remove(other.$2)!;
        aliases[other.$2] = anchor.$2;
        group.addAll(moved);
        if (other.$1 != anchor.$1) {
          (spellings[anchor.$1] ??= {}).add(plainName(other.$1));
        }
      }
    }
    found.removeWhere((_, groups) => groups.isEmpty);

    // Before a volume comes to the works that it holds, since it is no name for them.
    final titled = {
      for (final MapEntry(key: author, value: ofAuthor) in found.entries)
        author: _shownTitles(author, titles, {
          for (final MapEntry(:key, value: texts) in ofAuthor.entries)
            key: [for (final t in texts) t.facts],
        }),
    };
    final (:volumes, :own) = _placeVolumes(found, once: once);
    // Of volumes by several translators, by the work.
    final translators = <(String, String), String?>{};
    if (!once) {
      String known(String name) {
        final author = names.of((
          id: '',
          author: name,
          title: '',
          language: '',
          references: '',
          book: null,
        ));
        return spelt[plainName(author)] ??= author;
      }

      _placeAuthors(all, found, titled, volumes, known);
      _placeWithin(all, found, titled, volumes, translators, within, titles, known);
    }
    final begins = {
      for (final MapEntry(:key, value: parts) in within.entries)
        key: [for (final p in parts) ?p.place],
    };

    final byId = <String, WorkGroup<T>>{}, works = <String, WorkGroup<T>>{};
    final authors = [
      for (final MapEntry(key: author, value: ofAuthor) in found.entries)
        AuthorGroup<T>(
          author: author,
          spellings: Set.unmodifiable({
            ...?spellings[author],
            ...authorAliases(author).map(plainName),
          }),
          works: [
            for (final MapEntry(:key, value: texts) in ofAuthor.entries)
              () {
                final group = WorkGroup<T>(
                  key: key,
                  author: author,
                  title: titled[author]![key]!,
                  languages: _languages(
                    [
                      for (final t in texts)
                        if (!volumes.containsKey((key, basePackId(t.facts.id)))) t,
                    ],
                    (f) => titles.partOf(author, f)?.part ?? const [],
                    volumes: [
                      for (final t in texts)
                        if (volumes.containsKey((key, basePackId(t.facts.id)))) t,
                    ],
                    translatorOf: (t) =>
                        translators[(key, basePackId(t.facts.id))] ?? translatorOf?.call(t.item),
                    isTranslation: (t) => translators.containsKey((key, basePackId(t.facts.id))),
                  ),
                  begins: begins,
                  parts: {
                    for (final t in texts)
                      if (titles.partOf(author, t.facts) case final p?) t.facts.id: p.part,
                  },
                  volumes: {
                    for (final t in texts)
                      if (volumes.containsKey((key, basePackId(t.facts.id))))
                        basePackId(t.facts.id): volumes[(key, basePackId(t.facts.id))],
                  },
                );
                for (final t in texts) {
                  // Its own work comes before those that it holds.
                  if (own[t.facts.id] == key) byId[t.facts.id] = group;
                }
                return works[key] = group;
              }(),
          ]..sort(_byTitle),
        ),
    ]..sort((a, b) => _compareAuthors(a.author, b.author));
    for (final entry in aliases.entries) {
      if (works[entry.value] case final group?) works.putIfAbsent(entry.key, () => group);
    }
    return Corpus._(authors, byId, works, names, titles);
  }

  /// The Bible and the Qur'an first, then by name, and texts without an author,
  /// whose name is empty, last.
  final List<AuthorGroup<T>> authors;

  final Map<String, WorkGroup<T>> _byId, _works;
  final _Names _names;
  final _WorkTitles _titles;

  /// The work of which a text with these [facts] is an edition or translation,
  /// whether the corpus has this text itself or not. Null if there is none.
  WorkGroup<T>? workOf(WorkFacts facts) {
    if (_byId[facts.id] ?? _byId[basePackId(facts.id)] case final found?) return found;
    return _works[_keyOf(facts, _names.of(facts), _titles)];
  }

  /// Puts the texts that hold several works under each of these, and those of other
  /// authors under both. Tells which are [volumes] there, by the keys of the works and
  /// their ids, with the place where the work begins, and which work of each text is its [own].
  static ({Map<(String, String), String?> volumes, Map<String, String> own}) _placeVolumes<T>(
    Map<String, Map<String, List<({T item, WorkFacts facts})>>> found, {
    required bool once,
  }) {
    final own = <String, String>{}, authorOf = <String, String>{};
    final moved = <(String author, String key, {T item, WorkFacts facts})>[];
    found.forEach((author, ofAuthor) {
      ofAuthor.forEach((key, texts) {
        authorOf[key] = author;
        for (final t in texts) {
          own[t.facts.id] = key;
          final id = basePackId(t.facts.id);
          if (!once && (worksWithin.containsKey(id) || alsoWorks.containsKey(id))) {
            moved.add((author, key, item: t.item, facts: t.facts));
          }
        }
      });
    });
    final before = {...own}, volumes = <(String, String), String?>{};
    for (final (author, key, :item, :facts) in moved) {
      final id = basePackId(facts.id);
      final targets = <String>{};
      for (final work in worksWithin[id] ?? alsoWorks[id]!) {
        final target = authorOf.containsKey('cts:$work') ? 'cts:$work' : before[work];
        if (target == null) continue;
        targets.add(target);
        if (worksWithin.containsKey(id)) volumes[(target, id)] = placesWithin[id]?[work];
      }
      // It may be called after one of them.
      targets.remove(key);
      if (targets.isEmpty) continue;
      for (final target in targets) {
        found[authorOf[target]]![target]!.add((item: item, facts: facts));
      }
      if (!underWorksAlone.contains(id)) continue;
      own[facts.id] = targets.first;
      final works = found[author]!;
      works[key]!.removeWhere((t) => t.facts.id == facts.id);
      if (works[key]!.isEmpty) works.remove(key);
      if (works.isEmpty) found.remove(author);
    }
    return (volumes: volumes, own: own);
  }

  /// Puts the collections of fragments under each author in them who has no work of a number
  /// there: under the fragments that others have of the same author, if there are any. The
  /// catenae stand together under each Father whom they quote, and the Anthology under its poets.
  static void _placeAuthors<T>(
    List<({T item, WorkFacts facts})> all,
    Map<String, Map<String, List<({T item, WorkFacts facts})>>> found,
    Map<String, Map<String, String>> titled,
    Map<(String, String), String?> volumes,
    String Function(String) known,
  ) {
    for (final text in all) {
      final id = basePackId(text.facts.id);
      for (final MapEntry(key: name, value: place) in (authorsWithin[id] ?? const {}).entries) {
        final author = known(name), titles = titled[author] ??= {};
        final key =
            titles.entries.where((t) => _fragments.hasMatch(t.value)).firstOrNull?.key ??
            _titled(author, 'Fragmenta');
        titles[key] ??= 'Fragmenta';
        final texts = (found[author] ??= {})[key] ??= [];
        if (texts.any((t) => t.facts.id == text.facts.id)) continue;
        texts.add(text);
        volumes[(key, id)] = place;
      }
      for (final MapEntry(key: name, value: place) in (speakersWithin[id] ?? const {}).entries) {
        final author = known(name), titles = titled[author] ??= {};
        final epigrams = id.startsWith('tlg7000.');
        final title = switch (id.split('.').first) {
          'tlg7000' => 'Epigrammata',
          'tlg0008' => 'Apud Athenaeum',
          'phi1254' => 'Apud Gellium',
          _ => 'Fragmenta in catenis',
        };
        final key =
            titles.entries
                .where((t) => epigrams ? _epigrams.hasMatch(t.value) : t.value == title)
                .firstOrNull
                ?.key ??
            _titled(author, title);
        titles[key] ??= title;
        ((found[author] ??= {})[key] ??= []).add(text);
        volumes[(key, id)] = place;
      }
    }
  }

  /// Puts the texts [within] which other works are known under each of these.
  static void _placeWithin<T>(
    List<({T item, WorkFacts facts})> all,
    Map<String, Map<String, List<({T item, WorkFacts facts})>>> found,
    Map<String, Map<String, String>> titled,
    Map<(String, String), String?> volumes,
    Map<(String, String), String?> translators,
    Map<String, List<WorkWithin>> within,
    _WorkTitles titles,
    String Function(String) known,
  ) {
    if (within.isEmpty) return;
    final placeOf = <String, (String author, String key)>{
      for (final MapEntry(key: author, value: works) in found.entries)
        for (final MapEntry(:key, value: texts) in works.entries)
          for (final t in texts)
            if (!volumes.containsKey((key, basePackId(t.facts.id)))) t.facts.id: (author, key),
    };
    for (final text in all) {
      final id = basePackId(text.facts.id);
      for (final part in within[id] ?? const <WorkWithin>[]) {
        String author, key;
        if (placeOf[part.work] case final place?) {
          (author, key) = place;
        } else if (part.title case final title?) {
          author = known(part.author ?? '');
          key = _keyOf(
            (
              // The title alone tells a work of nobody known. Whoever lists what is in the
              // volumes sees to it that the same title is the same work.
              id: 'within:${plainName(title)}',
              author: author,
              title: title,
              language: part.language ?? 'grc',
              references: 'plain',
              book: null,
            ),
            author,
            titles,
          );
          (titled[author] ??= {})[key] ??= title;
        } else {
          continue;
        }
        final texts = (found[author] ??= {})[key] ??= [];
        // A work can begin twice in a volume, as its second part after the notes on the first.
        if (texts.any((t) => t.facts.id == text.facts.id)) continue;
        texts.add(text);
        volumes[(key, id)] = part.place;
        final language = part.language;
        if (part.translator != null ||
            language != null && language != text.facts.language.split('-').first) {
          translators[(key, id)] = part.translator;
        }
      }
    }
  }

  static final _epigrams = RegExp(r'^Epigram(?:ma|mata|s)$');
  static final _fragments = RegExp('^(?:Testimonia et )?Fragment(?!a in catenis)');

  /// The texts by language, and after them the [volumes] that hold more than the work.
  static List<LanguageGroup<T>> _languages<T>(
    List<({T item, WorkFacts facts})> texts,
    List<int> Function(WorkFacts) part, {
    required List<({T item, WorkFacts facts})> volumes,
    required String? Function(({T item, WorkFacts facts}) text) translatorOf,
    required bool Function(({T item, WorkFacts facts}) text) isTranslation,
  }) {
    final byLanguage = <String, List<({T item, WorkFacts facts})>>{};
    for (final t in _ordered(texts, part).followedBy(_ordered(volumes, part))) {
      (byLanguage[t.facts.language.split('-').first] ??= []).add(t);
    }
    final groups = <({String language, bool translated, Map<String?, List<T>> by})>[
      for (final MapEntry(key: language, value: texts) in byLanguage.entries)
        () {
          final by = <String?, List<T>>{};
          var translated = true;
          for (final t in texts) {
            final name = translatorOf(t);
            (by[name] ??= []).add(t.item);
            if (name == null && !isTranslation(t)) translated = false;
          }
          return (language: language, translated: translated, by: by);
        }(),
    ];
    // Avicenna in Arabic comes before the Latin of his translators, and that before English.
    final modern = variantLanguageRank('en');
    final old = groups.any((g) => !g.translated && variantLanguageRank(g.language) < modern);
    int rank(({String language, bool translated, Map<String?, List<T>> by}) g) {
      final own = variantLanguageRank(g.language);
      return own +
          (!g.translated
              ? (own < modern ? 0 : 20)
              : own < modern && old
              ? 10
              : 30);
    }

    groups.sort((a, b) {
      final order = rank(a) - rank(b);
      return order != 0 ? order : a.language.compareTo(b.language);
    });
    final scripture = [...texts, ...volumes].any((t) => _scripture(t.facts) == bibleAuthor);
    return [
      for (final (i, g) in groups.indexed)
        () {
          final original =
              !g.translated &&
              (scripture ? const {'grc', 'he', 'hbo', 'arc'}.contains(g.language) : i == 0);
          return LanguageGroup(g.language, original: original, [
            if (original) TranslatorGroup(null, g.by[null]!),
            for (final MapEntry(key: name, value: variants) in g.by.entries)
              if (name != null) TranslatorGroup(name, variants),
            if (!original && g.by.containsKey(null)) TranslatorGroup(null, g.by[null]!),
          ]);
        }(),
    ];
  }

  /// Whole texts first, then the parts as they follow each other.
  static Iterable<({T item, WorkFacts facts})> _ordered<T>(
    List<({T item, WorkFacts facts})> texts,
    List<int> Function(WorkFacts) part,
  ) {
    final parted = [for (final t in texts) (t, part(t.facts))]
      ..sort((a, b) {
        final order = WorkGroup.compareParts(a.$2, b.$2);
        return order != 0 ? order : _byTitleAndId(a.$1, b.$1);
      });
    return parted.map((p) => p.$1);
  }

  static int _byTitleAndId<T>(({T item, WorkFacts facts}) a, ({T item, WorkFacts facts}) b) {
    final order = a.facts.title.compareTo(b.facts.title);
    // `…grc6` before `…grc10`, as with names.
    return order != 0 ? order : _compareNames(a.facts.id, b.facts.id);
  }

  static int _byTitle<T>(WorkGroup<T> a, WorkGroup<T> b) {
    // The books of the Bible keep their order, after the whole Bibles.
    int place(WorkGroup<T> w) => switch (w.book) {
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
        if (!_nobody.contains(plainName(knownAuthor(name))))
          if ({for (final n in numbers.keys) shown[n]!} case final one when one.length == 1)
            name: one.single,
    });
  }

  final Map<String, String> _byNumber, _byName;

  String of(WorkFacts facts) {
    if (_scripture(facts) ?? textAuthors[basePackId(facts.id)] case final name?) return name;
    final raw = facts.author?.trim() ?? '';
    if (_byNumber[_authorNumber(facts.id)] case final name?) return name;
    if (raw.isEmpty) return '';
    final name = knownAuthor(raw);
    return _byName[plainName(name)] ?? _byName[plainName(raw)] ?? name;
  }

  static const _nobody = {'anonymous', 'anomynus', 'uarious authors'};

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

/// Texts without numbers in their ids whose works share a title with others, and one that has
/// another number than the same work elsewhere.
const _numberOf = {
  'pg36.oratio-29': ('tlg2022', 'tlg009'), // the first speech on the Son
  'pg36.oratio-30': ('tlg2022', 'tlg010'), // the second
  'stoa0249a.stoa001.opp-lat1': ('stoa0249a', 'stoa004'), // Salvian, Ad ecclesiam
  // Two other works have its title, too, in some of our sources.
  'eebo.plutarch-apophthegmata-laconica': ('tlg0007', 'tlg082'),
};

final _greekNumber = RegExp(r'^(?:glaux|diorisis)\.(\d{4})-(\d{3})([a-z])?\b');

/// Where GLAUx and Diorisis add a letter: with some of these the halves of a work have
/// numbers of their own, and with the others they have one together.
const _halves = {
  '0007-051': false, // Agis and Cleomenes
  '0007-052': false, // Tiberius and Caius Gracchus
  '0007-082': true, // Instituta Laconica, Lacaenarum Apophthegmata
  '0007-084': true, // Quaestiones Romanae, Quaestiones Graecae
  '0541-042': false, // Menandri Sententiae
  '0627-024': true, // De genitura, De natura pueri
};
final _machineSuffix = RegExp(r'-[a-z]{2,3}-machine$');
final _matchedSuffix = RegExp(r'-as-(.+)$');
final _parenthetical = RegExp(r'\s*\([^)]*\)\s*$');

/// The numbers of author and work in [id]. GLAUx and Diorisis write those of the
/// Thesaurus Linguae Graecae in their own way.
(String author, String work)? _numbersIn(String id) {
  final base = basePackId(id);
  if (_numberOf[base] case final known?) return known;
  if (_number.firstMatch(base.toLowerCase()) case final m?) {
    final (author, work) = (m[1]!, m[2]!);
    if (author == 'tlg0059' && _platoReader.hasMatch(base)) {
      return (author, _misnumbered[work] ?? work);
    }
    return (author, work);
  }
  if (_greekNumber.firstMatch(base) case final m?) {
    final letter = m[3], own = letter == null ? false : _halves['${m[1]}-${m[2]}'];
    if (own != null) return ('tlg${m[1]}', 'tlg${m[2]}${own ? letter : ''}');
  }
  return null;
}

String? _authorNumber(String id) => _numbersIn(id)?.$1;

String? _numberedKey(String id) => switch (_numbersIn(id)) {
  (final author, final work) when !textTitles.containsKey(basePackId(id)) => 'cts:$author.$work',
  _ => null,
};

/// The title of [f], or what it is if that is wrong. That a text is the Latin translation,
/// as in `Fragmenta in Latin`, does not belong to the title of the work.
String _titleOf(WorkFacts f) =>
    textTitles[basePackId(f.id)] ??
    (f.language == 'la' && f.title.endsWith(_inLatin)
        ? f.title.substring(0, f.title.length - _inLatin.length)
        : f.title);

const _inLatin = ' in Latin';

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
  // The collection `quran-studies.` has books about it.
  if (id == 'quran' || id.startsWith('quran-') && !id.contains('.')) return quranAuthor;
  if (_quranTitle.hasMatch(plainName(f.title))) return quranAuthor;
  // Some publishers name those who wrote the books, `Matthew the Evangelist`, or nobody.
  final written =
      _apostle.hasMatch(plainName(f.author ?? '')) || f.title.contains('(Peshitta Version)');
  if (written && _bookOf(f) != null || _testament.hasMatch(f.title)) return bibleAuthor;
  return null;
}

// plainName writes `u` for `v`.
final _apostle = RegExp(r' the (?:euangelist|apostle)$');
final _testament = RegExp(r'^(?:Old|New) Testament(?:,|$)');

/// The Qur'an itself, `Der edle Qurʾān`, and not a book about it, `al-Itqān fī ʿulūm al-Qurʾān`.
final _quranTitle = RegExp(
  r'^(?:(?:the|holy|noble|glorious|meanings?|of|translation|der|die|das|des|edle|edlen|heilige|heiligen|bedeutung|'
  r'le|saint|noble|el|il|sagrado|al) )*(?:al)?(?:qur ?an|koran|coran|alcoran(?:us)?|القران)(?!\S)',
);

/// The book of the Bible that a text holds, or null for a whole Bible.
String? _bookOf(WorkFacts f) {
  if (f.book case final book?) return book;
  if (_numbersIn(f.id) case (final author, final work)?) {
    if (bibleBookOf('$author.$work') case final book?) return book;
  }
  // `Mark (Westcott–Hort Greek New Testament)`, `Mark, Bohairic`, `Gospel of Mark`
  final title = f.title.replaceFirst(_parenthetical, '').split(',').first.trim();
  return bookCode(
    title == 'Acts of the Apostles' ? 'Acts' : title.replaceFirst(RegExp('^Gospel of '), ''),
  );
}

bool _named(String author) {
  final name = plainName(author);
  return name.isNotEmpty && !_Names._nobody.contains(name);
}

/// The work that the title of a numbered text names.
String _titled(String author, String title) =>
    'work:${plainName(author)}::${plainName(title.replaceFirst(_parenthetical, ''))}';

/// The same for a text without a number, which may have another title for it.
String _otherwiseTitled(String author, String title) =>
    _titled(author, knownTitle(author, title.replaceFirst(_parenthetical, '')));

/// What the titles of all texts together tell.
class _WorkTitles {
  const _WorkTitles(this.numbers, this.divided);

  factory _WorkTitles.of(Iterable<(String author, WorkFacts facts)> texts) {
    final numbers = <String, Map<String, bool>>{};
    final otherwise = <String, Set<String>>{};
    final parts = <String, Set<int>>{};
    for (final (author, facts) in texts) {
      if (_numberedKey(facts.id) case final key?) {
        final whole = !_parenthetical.hasMatch(facts.title);
        (numbers[_titled(author, facts.title)] ??= {}).update(
          key,
          (before) => before && whole,
          ifAbsent: () => whole,
        );
        (otherwise[_otherwiseTitled(author, facts.title)] ??= {}).add(key);
      } else if (_named(author)) {
        if (_part(facts) case final p?) {
          (parts[_otherwiseTitled(author, p.whole)] ??= {}).add(p.part.first);
        }
      }
    }
    return _WorkTitles(
      {
        // The list may have a better title for a work than its numbered texts.
        for (final MapEntry(key: title, value: works) in otherwise.entries)
          title: works.length == 1 ? works.single : null,
        for (final MapEntry(key: title, value: works) in numbers.entries)
          title: switch (works.length) {
            1 => works.keys.single,
            _ => switch (works.keys.where((key) => works[key]!).toList()) {
              [final only] => only,
              _ => null,
            },
          },
      },
      {
        for (final MapEntry(key: title, value: some) in parts.entries)
          if (some.length > 1) title,
      },
    );
  }

  static const none = _WorkTitles({}, {});

  /// Which number has the work with a title, for texts that have none. A title
  /// that two works of an author have tells nothing (null), unless it is the whole
  /// title of only one: `Data`, and not `Data (demonstrationes alterae)`.
  final Map<String, String?> numbers;

  /// Titles of works of which there are parts as texts of their own.
  final Set<String> divided;

  static ({String whole, List<int> part})? _part(WorkFacts f) =>
      workPartOf(_titleOf(f).replaceFirst(_parenthetical, ''));

  /// The part of a work that [f] is, if there are others.
  ({String whole, List<int> part})? partOf(String author, WorkFacts f) {
    if (divided.isEmpty || _numberedKey(f.id) != null) return null;
    // `Alcibiades 2` is no second book: there is a work with a number that is called so.
    if (numbers[_otherwiseTitled(author, _titleOf(f))] != null) return null;
    final part = _part(f);
    return part != null && divided.contains(_otherwiseTitled(author, part.whole)) ? part : null;
  }
}

String _keyOf(WorkFacts f, String author, _WorkTitles titles) {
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
  final title = _otherwiseTitled(author, titles.partOf(author, f)?.whole ?? _titleOf(f));
  final numbers = titles.numbers;
  if (title.endsWith('::') || (numbers.containsKey(title) && numbers[title] == null)) {
    return 'id:${basePackId(f.id)}';
  }
  return numbers[title] ?? title;
}

/// The titles of an [author]'s [works] by their keys. Where two would look the
/// same, they keep what their texts say in parentheses: `Benedictio Cerei (II)`.
Map<String, String> _shownTitles(
  String author,
  _WorkTitles known,
  Map<String, List<WorkFacts>> works,
) {
  final titles = {
    for (final MapEntry(:key, value: texts) in works.entries)
      key: _title(key, texts, author, known),
  };
  final count = <String, int>{};
  void add(String title) => count.update(plainName(title), (n) => n + 1, ifAbsent: () => 1);
  titles.values.forEach(add);
  // The better titles of the list, unless another work is called so.
  for (final MapEntry(:key, value: title) in titles.entries.toList()) {
    final better = knownTitle(author, title);
    if (count.containsKey(plainName(better)) || count[plainName(title)] != 1) continue;
    titles[key] = better;
    add(better);
  }
  return {
    for (final MapEntry(:key, value: title) in titles.entries)
      key: count[plainName(title)] == 1
          ? title
          : '$title${works[key]!.map((f) => _parenthetical.stringMatch(f.title)).nonNulls.firstOrNull ?? ''}',
  };
}

String _title(String key, Iterable<WorkFacts> texts, String author, _WorkTitles known) {
  if (key == _bible) return bibleAuthor;
  if (key == 'quran') return quranAuthor;
  if (key.startsWith(_bookKey)) return bookName(key.substring(_bookKey.length));
  // That of the numbered texts, if there are any: others only join them.
  final numbered = [
    for (final f in texts)
      if (_numberedKey(f.id) != null) f,
  ];
  final titles = <String, int>{};
  for (final f in numbered.isEmpty ? texts : numbered) {
    final title =
        known.partOf(author, f)?.whole ?? _titleOf(f).replaceFirst(_parenthetical, '').trim();
    titles.update(title, (n) => n + 1, ifAbsent: () => 1);
  }
  final title = _most(titles, orElse: titles.keys.first);
  if (numbered.isEmpty) return knownTitle(author, title);
  return title;
}

final _bookOrder = bookCodes.toList();

/// Canonical author heading for grouping texts in the library and source browser.
///
/// Bibles group under `Bible`, Qur'an editions/translations under `Qur'an`, and
/// authored works under their normalised author name. Works without an author
/// fall back to an empty string (displayed under an unattributed/other group).
String authorGroupOf(PackInfo info) {
  final facts = factsOf(info);
  return _scripture(facts) ?? textAuthors[basePackId(facts.id)] ?? knownAuthor(facts.author ?? '');
}

/// Canonical work key shared across editions, languages, and translations of
/// the same work, as far as the text itself tells. A [Corpus] knows more.
String workKeyOf(PackInfo info) => _keyOf(factsOf(info), authorGroupOf(info), _WorkTitles.none);

/// Whether [a] and [b] are editions, translations, or derived copies of the
/// same work and therefore sensible parallel-reading / alignment candidates.
///
/// Unrelated authored works (e.g. Augustine vs Kant, or Plato vs Al-Ghazali)
/// return `false` so the reader never offers to align them against each other.
bool isSameWork(PackInfo a, PackInfo b) {
  if (a.id == b.id) return true;
  if (isSourceRecensionPair(a, b)) return sharesSourceRecension(a, b);
  if (isVeteraSectionPair(a, b)) return sameVeteraWork(a, b);
  // A Bible holds each of its books.
  if (a.references == 'bible' && b.references == 'bible') return true;
  if (a.references != b.references) return false;
  if (b.id.endsWith('-as-${a.id}') || a.id.endsWith('-as-${b.id}')) return true;
  if (basePackId(a.id) == basePackId(b.id)) return true;
  if (workKeyOf(a) == workKeyOf(b)) return true;
  if (a.references == 'plain' && (_numberedKey(a.id) == null || _numberedKey(b.id) == null)) {
    final work = reviewedEditions.identify(a.author, a.title);
    if (work != null && reviewedEditions.identify(b.author, b.title)?.id == work.id) return true;
  }
  // Only one of them has a number: then the title decides.
  if ((_numberedKey(a.id) == null) == (_numberedKey(b.id) == null)) return false;
  final author = authorGroupOf(a);
  return _named(author) &&
      plainName(a.title.replaceFirst(_parenthetical, '')).isNotEmpty &&
      author == authorGroupOf(b) &&
      _otherwiseTitled(author, a.title) == _otherwiseTitled(author, b.title);
}

/// Whether [commentary] explains [text] and counts as it does. What a commentary on a tractate
/// of the Babylonian Talmud says on a line has the number of the line, and what one on the Mishnah
/// or the Jerusalem Talmud says on a paragraph has the number of that. A comment on the Shulchan
/// Arukh or the Tur has the number of the section before its own. (A commentary on the Bible has [PackInfo.references]
/// of its own, and explains every Bible.)
bool explains(PackInfo commentary, PackInfo text) {
  if (basePackId(text.id) == 'mishnah') return _onMishnah.hasMatch(basePackId(commentary.id));
  if (_onShulchanArukh.firstMatch(basePackId(commentary.id)) case final m?) {
    final part = [
      for (final (i, part) in _shulchanArukh.indexed)
        if (m[i + 1] != null) part,
    ].single;
    return basePackId(text.id) == 'sefaria-classics.$part';
  }
  if (_onTur.firstMatch(basePackId(commentary.id)) case final m?) {
    return basePackId(text.id) == 'hebrew-law.tur-${m[1]}';
  }
  if (_onMaimonides.firstMatch(basePackId(commentary.id)) case final m?) {
    return basePackId(text.id) == 'mishneh-torah.${m[1]}';
  }
  final other = _onJerusalem.firstMatch(basePackId(commentary.id))?[1];
  if (other != null) return basePackId(text.id) == 'sefaria.yerushalmi.$other';
  final tractate = _onTalmud.firstMatch(basePackId(commentary.id))?[1];
  return tractate != null && basePackId(text.id) == 'sefaria.bavli.$tractate';
}

final _onMaimonides = RegExp(r'^mishneh-torah-commentaries\.[a-z-]+\.([a-z]+)$');

// Yachin and Boaz have numbers of their own.
final _onMishnah = RegExp(r'^mishnah-commentaries\.(?!yachin$|boaz$)');

const _shulchanArukh = ['orach-chayim', 'yoreh-deah', 'even-haezer', 'choshen-mishpat'];

// Those whose places are known. Others only count their comments on a chapter.
final _onShulchanArukh = RegExp(
  '^hebrew-law\\.(?:'
  '(biur-halacha|magen-avraham|mishnah-berurah|(?:ateret-zekenim|beer-hagolah|beur-hagra|'
  'chatam-sofer|chok-yaakov|chokhmat-shlomo|eshel-avraham|levushei-serad|netiv-chayim|'
  'rabbi-akiva-eiger|shaarei-teshuvah|turei-zahav|yad-ephraim)-on-shulchan-arukh-orach-chayim)|'
  '((?:beer-hagolah|beur-hagra|chiddushei-hilkhot-niddah|kereti|mateh-yehonatan|'
  'nekudot-hakesef|peleti|pitchei-teshuva|rabbi-akiva-eiger|siftei-kohen|torat-hashlamim|'
  'turei-zahav|yad-avraham|yad-ephraim)-on-shulchan-arukh-yoreh-deah)|'
  '(beit-shmuel|chelkat-mechokek|(?:beer-hagolah|beur-hagra|chokhmat-shlomo|pitchei-teshuva|'
  'rabbi-akiva-eiger|turei-zahav)-on-shulchan-arukh-even-haezer)|'
  '(urim-vetumim-.+|(?:beer-hagolah|beur-hagra|chatam-sofer|chokhmat-shlomo|'
  'haggahot-imrei-barukh|kessef-hakodashim|ketzot-hachoshen|meirat-einayim|'
  'netivot-hamishpat-beurim|netivot-hamishpat-hidushim|pitchei-teshuva|rabbi-akiva-eiger|'
  'siftei-kohen)'
  '-on-shulchan-arukh-choshen-mishpat))\$',
);

final _onTur = RegExp(
  r'^hebrew-law\.(?:(?:bach|beit-yosef|drisha|prisha)-|darkhei-moshe-(?!choshen))'
  r'(orach-chayim|yoreh-deah|even-haezer|choshen-mishpat)$',
);

final _onJerusalem = RegExp(r'^yerushalmi-commentaries\.[a-z-]+\.(.+)$');

final _onTalmud = RegExp(
  r'^talmud-(?:commentaries|novellae|acharonim)\.[a-z-]+\.(.+?)(?:-(?:first|second|third)-recension)?$',
);

/// Whether [candidate] may be offered as a parallel text for [base] in the
/// reader's Compare menu.
///
/// Always allows editions/translations of the same work ([isSameWork]). Also
/// allows two unattributed plain-text imports (`author == null` on both) when
/// neither has a CTS identifier, so ad-hoc user imports of a text and its
/// translation can still be aligned without metadata. Never offers a work by a
/// different named author, but for a commentary that [explains] the text.
bool isParallelCandidate(PackInfo base, PackInfo candidate) {
  if (base.id == candidate.id) return false;
  if (explains(candidate, base) || explains(base, candidate)) return true;
  if (sameVolume(base.id).contains(candidate.id)) return true;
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
