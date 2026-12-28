import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tei.dart';

/// Retain translator notes and canonical divisions. The preface and other
/// unnumbered prose must never acquire a fabricated book or section number.
ImportResult importMtp(String source, PackInfo info) {
  if (info.id == 'tlg0016.tlg001.macaulay-eng1') {
    return importTei(source, info, cited: true);
  }
  final patanjali = info.id == 'mtp-sanskrit-b.patanjali.yogasutra-with-bhasya';
  final bhoja = info.id == 'mtp-sanskrit-b.bhoja.rajamartanda';
  if (!patanjali && !bhoja) return importTei(source, info, paragraphs: true);

  // Retain every commentary paragraph, even where an ID is absent, repeated
  // or malformed. Only unique explicit base-text IDs can join two editions.
  final anchors = <String, List<(String, XmlElement)>>{};
  final result = importTei(
    source,
    info,
    cited: true,
    prepare: (text) {
      final pattern = RegExp(r'\.sū\.([0-9]+\.[0-9]+)\.?$');
      for (final element in text.descendantElements) {
        final kind = element.getAttribute('type');
        if (element.localName == 'div') element.removeAttribute('n');
        if (patanjali
            ? element.localName != 'quote' || !const {'sutra', 'base-text'}.contains(kind)
            : element.localName != 'div' || !const {'sutra', 'sūtra'}.contains(kind)) {
          continue;
        }
        final id = element.attributes.where((a) => a.localName == 'id').firstOrNull?.value;
        if (id == null) continue;
        final number = pattern.firstMatch(id.trim())?[1];
        final paragraphs = element.childElements.where((e) => e.localName == 'p');
        if (number == null || paragraphs.length != 1) continue;
        (anchors['ys.$number'] ??= []).add((id, paragraphs.single));
      }
      for (final entry in anchors.entries) {
        if (entry.value.length == 1) entry.value.single.$2.setAttribute('n', entry.key);
      }
    },
  );
  final places = result.pack.places;
  for (final entry in anchors.entries) {
    if (entry.value.length != 1) continue;
    if (places[entry.key] case (final start, final end)) {
      result.pack.annotations.add(
        Annotation('source-reference', start, end, {
          'id': entry.value.single.$1,
          'reference': entry.key,
          'status': 'unreviewed',
        }),
      );
    }
  }
  return result;
}
