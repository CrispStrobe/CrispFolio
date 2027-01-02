import 'authors.dart';
import 'scholarly_identity.dart';

/// Exact authority aliases only. An ambiguous spelling cannot bridge works.
/// A title is always scoped to one author, including across scripts.
class EditionGraph {
  EditionGraph({
    Iterable<ScholarlyAuthorRecord> authors = canonicalScholarlyAuthors,
    Iterable<ScholarlyWorkRecord> works = canonicalScholarlyWorks,
  }) {
    for (final author in authors) {
      for (final name in author.allNames) {
        if (isAmbiguousShortAuthorName(name)) continue;
        final key = plainName(name);
        if (key.isEmpty) continue;
        _authors.update(key, (old) => old == author.id ? old : null, ifAbsent: () => author.id);
      }
    }
    for (final work in works) {
      for (final title in work.allTitles) {
        final key = (work.authorId, plainName(title));
        if (key.$2.isEmpty) continue;
        _works.update(key, (old) => old?.id == work.id ? old : null, ifAbsent: () => work);
      }
    }
  }

  final _authors = <String, String?>{};
  final _works = <(String, String), ScholarlyWorkRecord?>{};

  ScholarlyWorkRecord? identify(String? author, String title) {
    if (author == null || author.isEmpty) return null;
    final id = _authors[plainName(author)];
    return id == null ? null : _works[(id, plainName(title))];
  }
}

final reviewedEditions = EditionGraph();
