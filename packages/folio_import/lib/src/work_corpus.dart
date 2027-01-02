import 'package:folio_core/folio_core.dart';

import 'catalogue.dart';
import 'collections.dart';
import 'church_contents.dart';
import 'mgh_contents.dart';
import 'graeca_contents.dart';
import 'translators.dart';
import 'vn_links.g.dart';

/// A text to download: one line of a [collection], or an entry of the catalogue.
/// Or a facsimile of a work, which is only looked at.
class CorpusText {
  CorpusText.of(Collection this.collection, Work this.work) : _single = null, _scan = null;
  CorpusText.single(CatalogueEntry this._single) : collection = null, work = null, _scan = null;
  CorpusText.scan(PackInfo this._scan) : collection = null, work = null, _single = null;

  /// Null for the single texts of the catalogue.
  final Collection? collection;
  final Work? work;
  final CatalogueEntry? _single;
  final PackInfo? _scan;

  /// Whether it is a facsimile. That has no [entry], since there is nothing to download.
  bool get isScan => _scan != null;

  late final CatalogueEntry entry = _single ?? collection!.entry(work!);
  late final PackInfo info = _scan ?? entry.info();

  String get id => work?.id ?? info.id;
  String get language => work?.language ?? info.language;

  /// Who translated it, see [translatorOf].
  late final String? translator = switch (work) {
    _ when isScan => null,
    final w? => translatorOf(
      id: w.id,
      language: w.language,
      title: w.title,
      edition: w.edition,
      credit: w.credit,
    ),
    null => translatorOfPack(info),
  };

  Licence get licence => work == null
      ? info.licence
      : _licences[work!.licence ?? collection!.licence] ??= Licence.parse(
          work!.licence ?? collection!.licence,
        );

  // There are thousands of texts, and few licences.
  static final _licences = <String, Licence>{};

  WorkFacts get facts => switch (work) {
    final w? => (
      id: w.id,
      author: w.author,
      title: w.title,
      language: w.language,
      references: w.references,
      book: w.book,
    ),
    null => factsOf(info),
  };
}

/// All texts to read, of the catalogue and of the collections in [from].
Future<List<CorpusText>> corpusTexts(
  Iterable<Collection> from, {
  Future<List<Work>> Function(Collection) read = worksOf,
}) async {
  // Each index is a file of its own on the web, so they come side by side.
  final works = await Future.wait([
    for (final c in from) read(c).then((works) => [for (final w in works) CorpusText.of(c, w)]),
  ]);
  return [
    for (final e in catalogue)
      if (const {'bible', 'plain'}.contains(e.info().references)) CorpusText.single(e),
    for (final some in works) ...some,
  ];
}

// The HF registry groups editions under the same author/work path.
// Only use full, revision- and digest-pinned reading tickets.
final _pinnedEdition = RegExp(
  r'^authors/([a-z0-9-]+)/works/([a-z0-9-]+)/[^|]+\|[a-f0-9]{40}\|[a-f0-9]{64}$',
);

String? _datasetWork(CorpusText text) {
  final place = text.work?.place;
  if (place == null || !place.startsWith('authors/')) return null;
  final match = _pinnedEdition.firstMatch(place);
  return match == null ? null : '${match[1]}/${match[2]}';
}

/// [texts] by author, work and language, see [Corpus].
Corpus<CorpusText> corpusOf(Iterable<CorpusText> texts) => Corpus.of(
  texts,
  (t) => t.facts,
  translatorOf: (t) => t.translator,
  datasetWork: _datasetWork,
  within: volumeContents(texts),
);

/// Locate an exact reviewed work in the offered corpus. Match the authority
/// via the shared fast author index before checking titles, not by scanning
/// every author's script variants. A missing work is not a similar title.
List<WorkGroup<CorpusText>> catalogueWorksForAuthority(
  Corpus<CorpusText> corpus,
  ScholarlyWorkRecord target,
) {
  final authority = lookupScholarlyAuthor(target.authorId);
  if (authority == null) return const [];
  return [
    for (final author in corpus.authors)
      if (matchesCatalogueAuthority(author.author, authority))
        for (final work in author.works)
          if (lookupScholarlyWork(work.title, author: author.author)?.id == target.id) work,
  ];
}

/// Which works the volumes hold that are named after none of them. Those of the Patrologia Graeca
/// are told by the places of [texts].
Map<String, List<WorkWithin>> volumeContents(Iterable<CorpusText> texts) => {
  ...churchContents,
  ...mghContents,
  ...worksInGraeca([
    for (final t in texts)
      if (t.collection?.id == 'patrologia-graeca-works') (id: t.id, edition: t.work?.edition),
  ]),
};

/// Edition IDs for work-level commentary links. Chapter numbering can differ.
const commentariesByText = <String, List<String>>{
  'sefaria-classics.guide-for-the-perplexed': [
    'hq-hebrew.efodi-on-guide-for-the-perplexed',
    'hq-hebrew.crescas-on-guide-for-the-perplexed',
    'hq-hebrew.abarbanel-on-guide-for-the-perplexed',
    'hq-hebrew.shem-tov-on-guide-for-the-perplexed',
    'hq-hebrew.narboni-on-guide-for-the-perplexed',
  ],
  'hq-hebrew.sefer-yetzirah-gra-version': [
    'hq-hebrew.ra-avad-on-sefer-yetzirah',
    'hq-hebrew.rasag-on-sefer-yetzirah',
    'hq-hebrew.ramban-on-sefer-yetzirah',
  ],
  'hq-hebrew.sefer-hamitzvot': ['hq-hebrew.hasagot-haramban-on-sefer-hamitzvot'],
  'sefaria-vocalized.duties-of-the-heart': ['transmission-tov-halevanon'],
};

extension Books on WorkGroup<CorpusText> {
  /// Related texts outside the work, in either direction.
  Set<String> get relatedIds {
    final ids = variants.map((t) => t.id).toSet();
    final related = <String>{};
    for (final entry in [...commentariesByText.entries, ...greekCommentariesByText.entries]) {
      if (ids.contains(entry.key)) related.addAll(entry.value);
      if (entry.value.any(ids.contains)) related.add(entry.key);
    }
    return related..removeAll(ids);
  }

  /// The books of the edition that the text with this [id] is a book of, in order, if
  /// books are texts of their own. Otherwise there are none.
  List<CorpusText> booksWith(String id) {
    final text = variants.where((t) => t.id == id).firstOrNull;
    if (text == null || partOf(id) == null) return const [];
    return [
      for (final t in variants)
        if (partOf(t.id) != null &&
            !t.isScan &&
            t.language == text.language &&
            t.collection?.id == text.collection?.id)
          t,
    ];
  }
}
