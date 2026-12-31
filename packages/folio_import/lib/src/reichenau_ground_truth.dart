import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// Read the text-only derivative of BLB PAGE ground truth. Use one passage per
/// source line, keeping page and line IDs as evidence, without stitching
/// fragments into a continuous edition or modifying their diplomatic spelling.
ImportResult importReichenauGroundTruth(String source, PackInfo info) {
  final XmlDocument document;
  try {
    document = XmlDocument.parse(source);
  } on XmlException catch (e) {
    throw FormatException('Malformed Reichenau TEI: ${e.message}');
  }
  final result = ImportResult(PackBuilder(info));
  final pages = document.descendantElements.where(
    (e) => e.localName == 'div' && e.getAttribute('type') == 'page-excerpt',
  );
  final ids = <String>{};
  String uniqueId(XmlElement element) {
    final id = element.getAttribute('xml:id');
    if (id == null || id.isEmpty || !ids.add(id)) {
      throw const FormatException('Missing or duplicate Reichenau source ID');
    }
    return id;
  }

  for (final (pageIndex, page) in pages.indexed) {
    final pageId = uniqueId(page);
    final breaks = page.childElements.where((e) => e.localName == 'pb').toList();
    final label = breaks.length == 1 ? breaks.single.getAttribute('n') : null;
    if (label == null || label.isEmpty) {
      throw const FormatException('Missing Reichenau page identifier');
    }
    final lines = page.childElements.where((e) => e.localName == 'l');
    final first = result.pack.tokenCount;
    if (lines.isEmpty) {
      result.warn('Training page without nonempty lines: $label');
      continue;
    }
    result.pack.annotations.add(Annotation('page', first, first, {'n': label, 'id': pageId}));
    for (final (lineIndex, line) in lines.indexed) {
      final id = uniqueId(line);
      final n = line.getAttribute('n');
      final text = line.innerText;
      if (n == null || n.isEmpty || text.trim().isEmpty || line.childElements.isNotEmpty) {
        throw const FormatException('Invalid Reichenau source line');
      }
      final start = result.pack.tokenCount;
      final ref = '${pageIndex + 1}.${lineIndex + 1}';
      addPassage(result.pack, ref, text);
      result.pack.annotations.add(
        Annotation('line', start, result.pack.tokenCount, {'id': id, 'n': n, 'sourceRef': ref}),
      );
    }
  }
  if (result.pack.tokenCount == 0) {
    throw const FormatException('No readable Reichenau ground-truth lines');
  }
  return result;
}
