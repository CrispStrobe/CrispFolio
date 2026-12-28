import 'vn_links.g.dart';

/// A source-declared link to a commentary section in Vetera Novis.
/// Check the exact section in the installed witness before navigating.
class VeteraCommentaryLink {
  VeteraCommentaryLink._(List<String> cells)
    : targetId = cells[0],
      slug = cells[1],
      author = cells[2],
      sectionId = int.parse(cells[3]),
      section = cells[4],
      locus = cells[5];

  final String targetId, slug, author, section, locus;
  final int sectionId;

  /// Paired exports use the same source ID in each language. Legacy Greek
  /// editions have different segmentation and must never be substituted.
  String get reference => 'section-$sectionId';

  Iterable<({String id, String language})> get candidates sync* {
    for (final tier in ['a', 'b']) {
      yield (id: 'vetera-commentaries-$tier.$slug-grc', language: 'grc');
    }
    yield (id: 'vetera-commentaries-a.$slug-en', language: 'en');
  }

  Uri get url => Uri.https('veteranovis.org', '/works/$slug', {'sec': '$sectionId'});

  late final (int, int) _bounds = (
    _column(locus.split('-').first)!,
    _column(locus.split('-').last)!,
  );
}

// A column, never an approximate token offset. Bekker a/b and Stephanus a–e
// have distinct work IDs. Source line suffixes are deliberately ignored
// for column intersection, but retained verbatim in the displayed locus.
int? _column(String value) {
  final m = RegExp(r'^(\d+)([a-e])\d*$').firstMatch(value);
  return m == null ? null : int.parse(m[1]!) * 5 + m[2]!.codeUnitAt(0) - 97;
}

final _byTarget = _indexLinks();

Map<String, List<VeteraCommentaryLink>> _indexLinks() {
  final index = <String, List<VeteraCommentaryLink>>{};
  for (final row in vnLinkRows.trim().split('\n')) {
    final link = VeteraCommentaryLink._(row.split('\t'));
    (index[link.targetId] ??= []).add(link);
  }
  return index;
}

/// Find source links intersecting a selected canonical column or column
/// range. Refuse editions for which its reference scheme is not established.
List<VeteraCommentaryLink> veteraCommentariesAt(
  String editionId,
  String firstRef, [
  String? lastRef,
]) {
  if (!greekCommentariesByText.containsKey(editionId)) return const [];
  final list = _byTarget[editionId];
  if (list == null) return const [];
  final canonical = RegExp(editionId.contains('.plato-') ? r'^\d+[a-e]$' : r'^\d+[ab]$');
  if (!canonical.hasMatch(firstRef) || !canonical.hasMatch(lastRef ?? firstRef)) return const [];
  final first = _column(firstRef), last = _column(lastRef ?? firstRef);
  if (first == null || last == null || last < first) return const [];
  return [
    for (final link in list)
      if (link._bounds.$1 <= last && link._bounds.$2 >= first) link,
  ];
}
