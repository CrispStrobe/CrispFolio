import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// Both language exports carry identical Vetera Novis section identifiers.
/// Preserve those identifiers irrespective of translated headings or differing
/// sentence and word counts. The raw TEI retains the editorial structure.
ImportResult importVeteraCommentary(String source, PackInfo info) {
  final kind = switch (info.language) {
    'grc' => 'edition',
    'en' => 'translation',
    _ => throw const FormatException('Unsupported commentary language'),
  };
  return importVeteraSections(source, info, kind: kind);
}

/// Import a single verified language witness while preserving upstream section IDs.
/// The caller selects edition vs translation from verified receipt metadata.
ImportResult importVeteraSections(String source, PackInfo info, {required String kind}) {
  if (!const {'edition', 'translation'}.contains(kind)) {
    throw const FormatException('Unsupported VN witness kind');
  }
  final document = XmlDocument.parse(source);
  final body = document.rootElement.descendantElements.where((e) => e.localName == 'body').single;
  final result = ImportResult(PackBuilder(info));
  final seen = <String>{};
  for (final section in body.descendantElements.where((e) => e.localName == 'div')) {
    if (!const {'edition', 'translation'}.contains(section.getAttribute('type'))) continue;
    if (section.getAttribute('type') != kind ||
        section.attributes.where((a) => a.localName == 'lang').singleOrNull?.value !=
            info.language) {
      throw const FormatException('Wrong commentary witness language');
    }
    final parent = section.parentElement;
    final ref = parent?.attributes.where((a) => a.localName == 'id').singleOrNull?.value;
    if (ref == null || !RegExp(r'^section-\d+$').hasMatch(ref) || !seen.add(ref)) {
      throw const FormatException('Missing or repeated commentary section ID');
    }
    final buffer = StringBuffer();
    void read(XmlNode node) {
      if (node is XmlText || node is XmlCDATA) {
        buffer.write(node.value);
      } else if (node is XmlElement) {
        final tag = node.localName;
        // Apparatus remains in the raw TEI, not conflated with reading text.
        if (tag == 'note') return;
        if (const {'p', 'list', 'item', 'table', 'row', 'cell', 'lb'}.contains(tag)) {
          buffer.write(' ');
        }
        for (final child in node.children) {
          read(child);
        }
        if (const {'p', 'item', 'cell', 'row'}.contains(tag)) buffer.write(' ');
      }
    }

    read(section);
    String readingText() => buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    var reading = readingText();
    final headingOnly = reading.isEmpty;
    // A structural division can start immediately with its first child.
    // Frassen V, for example, has only an editor's footnote in the parent
    // body. Preserve its attested heading as an anchor, never the footnote.
    if (reading.isEmpty &&
        parent != null &&
        section.descendantElements.any((e) => e.localName == 'note') &&
        parent.childElements.any(
          (e) =>
              e.localName == 'div' &&
              e.childElements.any((d) => d.localName == 'div' && d.getAttribute('type') == kind),
        )) {
      final heading = parent.childElements.where((e) => e.localName == 'head').singleOrNull;
      if (heading != null) {
        read(heading);
        reading = readingText();
        result.warn('Heading-only structural section $ref');
      }
    }
    if (reading.isEmpty) throw const FormatException('Empty commentary section');
    final caution = veteraSectionCaution(info, ref);
    if (caution != null) result.warn('$ref · $caution');
    final first = result.pack.tokenCount;
    addPassage(result.pack, ref, reading);
    if (headingOnly) {
      if (first == result.pack.tokenCount) throw const FormatException('Empty structural heading');
      result.pack.annotations.add(Annotation('head', first, result.pack.tokenCount));
    }
  }
  if (seen.isEmpty) throw const FormatException('No commentary sections');
  return result;
}
