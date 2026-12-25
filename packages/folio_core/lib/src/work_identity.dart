/// Canonical scholarly hierarchy (`Author → Work → Language → Source / Variant`)
/// and work-identity matching so editions and translations of the same work
/// group together naturally and unrelated works are never offered as parallel
/// alignment candidates.
library;

import 'fold.dart';
import 'pack.dart';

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

final _ctsWork = RegExp(r'^((?:tlg|phi|stoa)\d{4}\.(?:tlg|phi|stoa)\d{3})\b', caseSensitive: false);
final _machineSuffix = RegExp(r'-[a-z]{2,3}-machine$');
final _matchedSuffix = RegExp(r'-as-(.+)$');
final _parenthetical = RegExp(r'\s*\([^)]*\)\s*$');

/// Strips derived suffixes (`-de-machine`, `-as-<base>`) to recover the base
/// work identifier when a text was derived from another pack.
String basePackId(String id) {
  final asMatch = _matchedSuffix.firstMatch(id);
  if (asMatch != null) return basePackId(asMatch.group(1)!);
  if (_machineSuffix.hasMatch(id)) return id.replaceFirst(_machineSuffix, '');
  return id;
}

/// Canonical author heading for grouping texts in the library and source browser.
///
/// Bibles group under `Bible`, Qur'an editions/translations under `Qur'an`, and
/// authored works under their normalised author name. Works without an author
/// fall back to an empty string (displayed under an unattributed/other group).
String authorGroupOf(PackInfo info) {
  if (info.references == 'bible') return 'Bible';
  final idLow = basePackId(info.id).toLowerCase();
  final titleLow = fold(info.title, 'en');
  if (idLow == 'quran' ||
      idLow.startsWith('quran-') ||
      titleLow == 'quran' ||
      titleLow.contains('qur an') ||
      titleLow.contains('koran')) {
    return "Qur'an";
  }
  final raw = info.author?.trim();
  if (raw == null || raw.isEmpty) return '';
  // Normalise common Latin/German/English spellings of major authors so works
  // from different collections merge under one author heading.
  final folded = fold(raw, 'la').replaceAll(RegExp(r'\s+'), ' ').trim();
  return switch (folded) {
    'plato' || 'platon' => 'Plato',
    'aristotle' || 'aristoteles' => 'Aristotle',
    'augustine' || 'augustinus' || 'aurelius augustinus' || 'augustine of hippo' => 'Augustine',
    'thomas aquinas' || 'aquinas' || 'thomas von aquin' => 'Thomas Aquinas',
    'al ghazali' || 'al-ghazali' || 'ghazali' || 'abu hamid al ghazali' => 'Al-Ghazali',
    'cicero' || 'marcus tullius cicero' => 'Cicero',
    'seneca' || 'lucius annaeus seneca' => 'Seneca',
    'immanuel kant' || 'kant' => 'Immanuel Kant',
    'georg wilhelm friedrich hegel' || 'hegel' => 'Georg Wilhelm Friedrich Hegel',
    'johann gottlieb fichte' || 'fichte' => 'Johann Gottlieb Fichte',
    'friedrich wilhelm joseph schelling' || 'schelling' => 'Friedrich Wilhelm Joseph Schelling',
    _ => raw,
  };
}

/// Canonical work key shared across editions, languages, and translations of
/// the same work.
String workKeyOf(PackInfo info) {
  if (info.references == 'bible') return 'bible';
  final baseId = basePackId(info.id);
  final cts = _ctsWork.firstMatch(baseId);
  if (cts != null) return 'cts:${cts.group(1)!.toLowerCase()}';
  final author = authorGroupOf(info);
  if (author == "Qur'an") return 'quran';
  final cleanTitle = info.title.replaceFirst(_parenthetical, '').trim();
  final titleKey = fold(
    cleanTitle,
    'la',
  ).replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ').trim();
  if (author.isNotEmpty) {
    final authorKey = fold(
      author,
      'la',
    ).replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ').trim();
    return 'work:$authorKey::$titleKey';
  }
  return 'id:$baseId';
}

/// Whether [a] and [b] are editions, translations, or derived copies of the
/// same work and therefore sensible parallel-reading / alignment candidates.
///
/// Unrelated authored works (e.g. Augustine vs Kant, or Plato vs Al-Ghazali)
/// return `false` so the reader never offers to align them against each other.
bool isSameWork(PackInfo a, PackInfo b) {
  if (a.id == b.id) return true;
  if (a.references == 'bible' && b.references == 'bible') return true;
  if (a.references != b.references) return false;
  if (b.id.startsWith('${a.id}-') || a.id.startsWith('${b.id}-')) return true;
  if (b.id.endsWith('-as-${a.id}') || a.id.endsWith('-as-${b.id}')) return true;
  if (basePackId(a.id) == basePackId(b.id)) return true;
  return workKeyOf(a) == workKeyOf(b);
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
  if (_ctsWork.hasMatch(base.id) || _ctsWork.hasMatch(candidate.id)) return false;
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
    final cleanTitle = info.references == 'bible'
        ? 'Bible'
        : author == "Qur'an"
        ? "Qur'an"
        : info.title.replaceFirst(_parenthetical, '').trim();
    works.putIfAbsent(key, () => (title: cleanTitle, variants: [])).variants.add(item);
  }

  final authors = <AuthorGroup<T>>[];
  final sortedAuthors = byAuthor.keys.toList()
    ..sort((a, b) {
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
