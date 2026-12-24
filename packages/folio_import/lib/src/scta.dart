import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports the TEI of a work from the Scholastic Commentaries and Texts
/// Archive (SCTA). Each paragraph becomes a passage named by the `xml:id` of
/// its `<p>`, which is the identifier SCTA uses for citations. Headings are
/// kept as passages of their own.
ImportResult importScta(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final document = XmlDocument.parse(source);
  final texts = document.descendantElements
      .where((e) => e.localName == 'text')
      .where((e) => !e.ancestorElements.any((a) => a.localName == 'text'))
      .toList();
  final used = <String>{};
  var doc = 0;

  String idOf(XmlElement e) =>
      e.attributes
          .where((a) => a.localName == 'id')
          .map((a) => a.value)
          .firstOrNull
          ?.replaceAll(RegExp(r'\s+'), '_') ??
      '';

  String unique(String wanted, String fallback) {
    final base = wanted.isNotEmpty ? wanted : fallback;
    var ref = base;
    for (var n = 2; !used.add(ref); n++) {
      ref = '$base-$n';
    }
    return ref;
  }

  // Text of a paragraph or heading, without notes, apparatus and figures.
  String read(XmlElement e) {
    final out = StringBuffer();
    void walk(XmlNode node) {
      if (node is XmlText || node is XmlCDATA) {
        out.write(node.value ?? '');
      } else if (node is XmlElement) {
        final name = node.localName;
        if (const {
          'note',
          'app',
          'figure',
          'table',
          'teiHeader',
          'del',
          'surplus',
        }.contains(name)) {
          return;
        }
        if (const {'lb', 'pb', 'milestone'}.contains(name)) {
          out.write(' ');
          return;
        }
        if (name == 'choice') {
          final shown =
              node.childElements
                  .where((c) => const {'orig', 'sic', 'abbr'}.contains(c.localName))
                  .firstOrNull ??
              node.childElements.firstOrNull;
          if (shown != null) walk(shown);
          return;
        }
        for (final child in node.children) {
          walk(child);
        }
      }
    }

    walk(e);
    return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  for (final text in texts) {
    doc++;
    var heads = 0, paragraphs = 0;
    void walk(XmlElement e) {
      final name = e.localName;
      if (name == 'teiHeader' || name == 'note' || name == 'app' || name == 'figure') return;
      if (name == 'head' || name == 'p') {
        final written = read(e);
        if (!wordPattern.hasMatch(written)) return;
        final isHead = name == 'head';
        final fallback = 'd$doc.${isHead ? 'h' : 'p'}${isHead ? ++heads : ++paragraphs}';
        final ref = unique(idOf(e), fallback);
        final first = result.pack.tokenCount;
        addPassage(result.pack, ref, written);
        if (isHead) {
          result.pack.annotations.add(
            Annotation('head', first, result.pack.tokenCount, {'text': written}),
          );
        }
        return;
      }
      for (final child in e.childElements) {
        walk(child);
      }
    }

    if (text.descendantElements.where((e) => e.localName == 'body').firstOrNull case final body?) {
      walk(body);
    } else {
      walk(text);
    }
  }
  return result;
}
