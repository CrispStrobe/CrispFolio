import 'vn_ethics.g.dart';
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
      locus = cells[5],
      greekEdition = cells[6] == '-' ? null : cells[6],
      englishEdition = cells[7] == '-' ? null : cells[7];

  final String targetId, slug, author, section, locus;

  String get firstColumn => _columnRef(locus.split('-').first);
  String get lastColumn => _columnRef(locus.split('-').last);
  final int sectionId;
  final String? greekEdition, englishEdition;

  String get localRef => 'section-$sectionId';

  Uri get url => Uri.https('veteranovis.org', '/works/$slug', {'sec': '$sectionId'});

  late final (int, int) _bounds = (
    _column(locus.split('-').first)!,
    _column(locus.split('-').last)!,
  );
}

final _columnLineSuffix = RegExp(r'(?<=[a-e])\d+$');
final _columnPattern = RegExp(r'^(\d+)([a-e])\d*$');

// A column, never an approximate token offset. Bekker a/b and Stephanus a–e
// have distinct work IDs. Source line suffixes are deliberately ignored
// for column intersection, but retained verbatim in the displayed locus.
String _columnRef(String value) => value.replaceFirst(_columnLineSuffix, '');

int? _column(String value) {
  final m = _columnPattern.firstMatch(value);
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

/// Reverse lookup only on exact, byte-verified paired witness section IDs.
List<VeteraCommentaryLink> veteraPrimaryLinks(String editionId, String sectionRef) {
  if (!editionId.startsWith('vetera-commentaries-') || !sectionRef.startsWith('section-')) {
    return const [];
  }
  return [
    for (final links in _byTarget.values)
      for (final link in links)
        if ((link.greekEdition == editionId || link.englishEdition == editionId) &&
            link.localRef == sectionRef)
          link,
  ];
}

/// The Hayduck paragraph belongs to the independent First1K Greek edition.
/// The English Aristotle Reader can support only the column, never a line.
class EthicsLemmaLink {
  const EthicsLemmaLink(this.id, this.ref, this.printed, this.line, this.vnSection);

  static const michael = 'tlg4034.tlg006.1st1k-grc1';
  static const greek = 'tlg0086.tlg010.reader-grc';
  static const english = 'tlg0086.tlg010.reader-eng';

  final String id, ref, printed, line;
  final int? vnSection;

  String get language => id == english ? 'en' : 'grc';
  String get title => id == michael ? 'Michael of Ephesus · Hayduck' : 'Aristotle';
  String get collection => id == michael ? 'first1k' : 'aristotle';
}

final _ethics = _indexEthics();

Map<(String, String), List<EthicsLemmaLink>> _indexEthics() {
  final index = <(String, String), List<EthicsLemmaLink>>{};
  for (final row in ethicsLemmaRows.trim().split('\n')) {
    final [paragraph, printed, line, section] = row.split('\t');
    final column = _columnRef(line);
    final vn = int.tryParse(section);
    for (final reader in [EthicsLemmaLink.greek, EthicsLemmaLink.english]) {
      (index[(reader, column)] ??= []).add(
        EthicsLemmaLink(EthicsLemmaLink.michael, paragraph, printed, line, vn),
      );
      (index[(EthicsLemmaLink.michael, paragraph)] ??= []).add(
        EthicsLemmaLink(reader, column, printed, line, vn),
      );
    }
  }
  return index;
}

/// Both directions involve First1K (CC BY-SA). Never offer it in the store build.
List<EthicsLemmaLink> ethicsLemmaLinks(String id, String ref, {required bool forStore}) {
  if (forStore ||
      (id != EthicsLemmaLink.michael &&
          id != EthicsLemmaLink.greek &&
          id != EthicsLemmaLink.english)) {
    return const [];
  }
  return List<EthicsLemmaLink>.unmodifiable(_ethics[(id, ref)] ?? const <EthicsLemmaLink>[]);
}
