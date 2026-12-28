import 'vn_links.g.dart';

/// A source-declared link to a commentary section in Vetera Novis.
/// Neither an independently checked lemma alignment nor a local edition ref.
class VeteraCommentaryLink {
  VeteraCommentaryLink._(List<String> cells)
    : targetId = cells[0],
      slug = cells[1],
      author = cells[2],
      sectionId = int.parse(cells[3]),
      section = cells[4],
      locus = cells[5],
      greekEdition = cells[6] == '-' ? null : cells[6],
      englishEdition = cells[7] == '-' ? null : cells[7];

  final String targetId, slug, author, section, locus;

  String get firstColumn => _columnRef(locus.split('-').first);
  String get lastColumn => _columnRef(locus.split('-').last);
  final int sectionId;
  final String? greekEdition, englishEdition;

  String get localRef => 'section-$sectionId';
  String get reference => localRef;

  /// Only exact sections observed at the published pins are candidates.
  Iterable<({String id, String language})> get candidates sync* {
    if (greekEdition case final id?) yield (id: id, language: 'grc');
    if (englishEdition case final id?) yield (id: id, language: 'en');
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
String _columnRef(String value) => value.replaceFirst(RegExp(r'(?<=[a-e])\d+$'), '');

int? _column(String value) {
  final m = RegExp(r'^(\d+)([a-e])\d*$').firstMatch(value);
  return m == null ? null : int.parse(m[1]!) * 5 + m[2]!.codeUnitAt(0) - 97;
}

final _byTarget = <String, List<VeteraCommentaryLink>>{
  for (final id in greekCommentariesByText.keys)
    id: [
      for (final row in vnLinkRows.split('\n'))
        if (row.startsWith('$id\t')) VeteraCommentaryLink._(row.split('\t')),
    ],
};

/// Find source links intersecting a selected canonical column or column
/// range. Refuse editions for which its reference scheme is not established.
List<VeteraCommentaryLink> veteraCommentariesAt(
  String editionId,
  String firstRef, [
  String? lastRef,
]) {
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

/// Reverse lookup only on exact, byte-verified paired witness section IDs.
List<VeteraCommentaryLink> veteraPrimaryLinks(String editionId, String sectionRef) => [
  for (final links in _byTarget.values)
    for (final link in links)
      if ((link.greekEdition == editionId || link.englishEdition == editionId) &&
          link.localRef == sectionRef)
        link,
];
