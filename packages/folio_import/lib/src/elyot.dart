import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';

final _spaces = RegExp(r'\s+');
final _word = RegExp(r'(\S+)(\s*)');

String _plain(String text) => text.replaceAll(_spaces, ' ').trim();

String _textWithout(XmlElement item, String head) {
  final full = _plain(item.innerText);
  if (head.isNotEmpty && full.startsWith(head)) return full.substring(head.length).trim();
  return full;
}

/// Reads the dictionary entries in EEBO-TCP's transcription of Sir Thomas
/// Elyot's Latin–English dictionary (1538). The two body divisions are the
/// main dictionary and the addition; historical spelling and long s stay
/// unchanged.
ImportResult importElyot(String source, PackInfo info) {
  final root = XmlDocument.parse(source).rootElement;
  final body = root.findAllElements('body').firstOrNull;
  if (body == null) throw const FormatException('Invalid Elyot dictionary');
  final pack = PackBuilder(info);
  var count = 0;
  for (final div in body.findElements('div')) {
    final type = div.getAttribute('type') ?? '';
    if (type != 'dictionary' && type != 'addition') continue;
    for (final item in div.findAllElements('item')) {
      final label = item.findElements('label').firstOrNull;
      final head = _plain(label?.innerText ?? '');
      if (head.isEmpty) throw const FormatException('Invalid Elyot entry');
      final bodyText = _textWithout(item, head);
      final displayed = bodyText.isEmpty ? head : bodyText;
      final gloss = displayed.length > 240 ? '${displayed.substring(0, 240)}…' : displayed;
      pack.passage(head.replaceAll(' ', '_'));
      pack.annotations.add(
        Annotation('head', pack.tokenCount, pack.tokenCount, {
          'text': head,
          'gloss': gloss,
          'section': type,
        }),
      );
      pack.token(
        head,
        after: '\n',
        layers: {
          'lemma': head,
          'gloss': gloss,
          'section': type,
          if (label?.descendantElements.any((e) => e.localName == 'hi') ?? false)
            'display': 'italic',
        },
      );
      for (final m in _word.allMatches(bodyText)) {
        pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
      }
      pack.append('\n');
      count++;
    }
  }
  if (count == 0) throw const FormatException('Invalid Elyot dictionary');
  return ImportResult(pack);
}
