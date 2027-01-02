import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'lexical_annotations.dart';
import 'report.dart';

final _spaces = RegExp(r'\s+');
final _words = RegExp(r'(\S+)(\s*)');
String _line(String text) => text.replaceAll(_spaces, ' ').trim();

String _text(XmlNode node) {
  if (node is XmlText) return node.value;
  if (node is XmlCDATA) return node.value;
  if (node is! XmlElement) return '';
  switch (node.localName) {
    case 'figure':
    case 'pb':
      return '';
    case 'bibl':
      return ' [${_line(node.innerText)}] ';
    default:
      return node.children.map(_text).join();
  }
}

/// Reads the Perseus/Alpheios TEI of Autenrieth's Homeric Dictionary (1891).
ImportResult importAutenrieth(String source, PackInfo info) {
  final root = XmlDocument.parse(source).rootElement;
  final pack = PackBuilder(info);
  var count = 0;
  for (final entry in root.findAllElements('entryFree')) {
    var head = _line(entry.getAttribute('key') ?? '');
    final orth = entry.findElements('orth').firstOrNull;
    if (head.isEmpty) head = _line(orth?.innerText ?? '');
    if (head.isEmpty) throw const FormatException('Invalid Autenrieth entry');
    final body = _line(entry.children.map(_text).join());
    if (body.isEmpty) throw FormatException('Invalid Autenrieth entry: $head');
    final glossNode = entry.findAllElements('gloss').firstOrNull;
    final gloss = _line(glossNode?.innerText ?? '');
    final first = gloss.isNotEmpty ? gloss : body;
    final short = first.length > 240 ? '${first.substring(0, 240)}…' : first;
    final start = pack.tokenCount;
    final ref = pack.passage(head.replaceAll(' ', '_'));
    pack.annotations.add(Annotation('head', start, start, {'text': head, 'gloss': short}));
    pack.token(head, after: '\n', layers: {'lemma': head, 'gloss': short});
    for (final m in _words.allMatches(body)) {
      pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
    }
    pack.append('\n');
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: head,
      senses: [LexicalSenseRecord(id: '$ref.s1', order: 1, definition: body)],
    );
    count++;
  }
  if (count == 0) throw const FormatException('Invalid Autenrieth dictionary');
  return ImportResult(pack);
}
