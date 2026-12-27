import 'line_projection.dart';
import 'pack.dart';
import 'places.dart';
import 'wroot_evidence.dart';

/// Repeatable citations for an identified reading edition. Each line marker
/// retains its placement evidence; suggested positions are never promoted to
/// exact source citations. Edition-local chunk references are always present.
class EditionCitation {
  EditionCitation._(
    this.info,
    this.firstRef,
    this.lastRef,
    this.text,
    this.printedPlace,
    this.marks,
  );

  final PackInfo info;
  final String firstRef, lastRef, text;
  final String? printedPlace;
  final List<({String reference, String unit, String evidence})> marks;

  factory EditionCitation.passages(Pack pack, int first, int last) {
    if (first < 0 || last < first || last >= pack.passageCount) {
      throw RangeError('Invalid citation passage range');
    }
    final from = pack.start(first), to = pack.end(last);
    final marks = <({String reference, String unit, String evidence})>[];
    for (final a in pack.annotations) {
      final n = a.data['n'];
      if (n == null || n.trim().isEmpty || a.start < from || a.start >= to) continue;
      if (a.type == 'page') {
        marks.add((reference: n, unit: 'page', evidence: 'source-marker'));
      } else if (a.type == 'milestone' && a.data['unit'] == 'line' && hasBekkerColumns(pack)) {
        final placement = a.data['placement'];
        marks.add((
          reference: n,
          unit: 'edition line',
          evidence: switch (placement) {
            'source' || 'printed' || 'reviewed' || 'aligned' || 'approximate' => placement!,
            _ => pack.info.language == 'grc' ? 'source' : 'approximate',
          },
        ));
      }
    }
    return EditionCitation._(
      pack.info,
      pack.refs[first],
      pack.refs[last],
      [for (var p = first; p <= last; p++) pack.passageText(p)].join('\n'),
      citedPlace(pack, from, to),
      List.unmodifiable(marks),
    );
  }

  /// Human-readable reference, including exact edition and source. Page
  /// markers within the selected text are described as markers rather than
  /// silently extrapolating page ranges from neighbouring text.
  String get reference {
    final range = firstRef == lastRef ? firstRef : '$firstRef–$lastRef';
    final lines = marks
        .where(
          (m) =>
              m.unit == 'edition line' &&
              const {'source', 'printed', 'reviewed'}.contains(m.evidence),
        )
        .toList();
    final estimated = marks.any(
      (m) => m.unit == 'edition line' && const {'aligned', 'approximate'}.contains(m.evidence),
    );
    final pages = marks.where((m) => m.unit == 'page').map((m) => m.reference).toSet().toList();
    return [
      ?info.author,
      info.title,
      ?info.edition,
      if (info.translator case final translator?) 'trans. $translator',
      range,
      ?printedPlace,
      if (pages.isNotEmpty) 'page markers: ${pages.join(', ')}',
      if (lines.isNotEmpty)
        'attested line markers: ${lines.first.reference}'
            '${lines.length == 1 ? '' : '–${lines.last.reference}'}',
      if (estimated) 'other line placements approximate',
      if (isWrootReading(info)) 'working draft; source chunk reference',
    ].where((s) => s.isNotEmpty).join('; ');
  }

  String get quotation =>
      '$text\n\n$reference\n'
      'Source: ${info.source}${info.revision == null ? '' : ' (revision ${info.revision})'}\n'
      '${info.licence.id}; ${info.attribution}';

  Map<String, Object?> toJson() => {
    'edition': info.toJson(),
    'ref': firstRef,
    if (firstRef != lastRef) 'endRef': lastRef,
    'reference': reference,
    'text': text,
    if (printedPlace != null) 'printedPlace': printedPlace,
    'markers': [
      for (final m in marks) {'reference': m.reference, 'unit': m.unit, 'evidence': m.evidence},
    ],
  };
}
