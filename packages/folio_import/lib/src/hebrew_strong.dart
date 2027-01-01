import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'lexical_annotations.dart';
import 'report.dart';

final _number = RegExp(r'^H([1-9][0-9]{0,3})$');
final _spaces = RegExp(r'\s+');

String _strong(String? id) {
  final n = _number.firstMatch(id ?? '')?[1];
  if (n == null) throw const FormatException('Invalid HebrewStrong identifier');
  return 'H${n.padLeft(4, '0')}';
}

/// Open Scriptures HebrewStrong. Keep editorial notes out of the prose and
/// preserve the distinction between the article's key and its references.
ImportResult importHebrewStrong(String source, PackInfo info) {
  final pack = PackBuilder(info);
  final ids = <String>{};
  for (final entry in XmlDocument.parse(source).rootElement.findElements('entry')) {
    final id = _strong(entry.getAttribute('id'));
    final word = entry.findElements('w').singleOrNull;
    final head = word?.innerText.trim() ?? '';
    if (!ids.add(id) || word == null || head.isEmpty) {
      throw FormatException('Invalid HebrewStrong entry: $id');
    }
    final links = <String>{};
    String textOf(XmlNode node) {
      if (node is XmlText) return node.value;
      if (node is! XmlElement || node.localName == 'note') return '';
      if (node.localName == 'w' && node.getAttribute('src') != null) {
        final key = _strong(node.getAttribute('src'));
        links.add(key);
        final form = node.innerText.trim();
        return form.isEmpty || int.tryParse(form) != null ? key : '$form ($key)';
      }
      return node.children.map(textOf).join();
    }

    String field(String name) =>
        entry.findElements(name).map(textOf).join(' ').replaceAll(_spaces, ' ').trim();
    final meaning = field('meaning'), origin = field('source'), usage = field('usage');
    final notes = entry.findAllElements('note').map((e) => e.innerText.trim()).join('\n');
    final glosses = <String>{
      for (final m in entry.findElements('meaning'))
        for (final d in m.findAllElements('def'))
          if (d.innerText.trim().isNotEmpty) d.innerText.trim(),
    };
    final lines = [
      if (meaning.isNotEmpty) meaning,
      if (usage.isNotEmpty) usage,
      if (origin.isNotEmpty) origin,
    ];
    if (lines.isEmpty) throw FormatException('Invalid HebrewStrong entry: $id');
    final rawPos = word.getAttribute('pos') ?? '';
    final normPos = normalizeLexiconPos(rawPos);
    final layers = {
      'lemma': head,
      'strong': id,
      'gloss': glosses.isEmpty ? (meaning.isEmpty ? usage : meaning) : glosses.join(', '),
      'translit': ?word.getAttribute('xlit'),
      'pron': ?word.getAttribute('pron'),
      if (rawPos.isNotEmpty) 'morph': rawPos,
      if (normPos.isNotEmpty) 'pos': normPos,
      'source-lang': ?word.getAttribute('xml:lang'),
      if (notes.isNotEmpty) 'editorial-note': notes,
      if (links.isNotEmpty) 'strong-links': links.join(' '),
    };
    final start = pack.tokenCount;
    final ref = pack.passage(id);
    pack.annotations.add(
      Annotation('head', start, start, {
        'text': head,
        'translit': ?layers['translit'],
        'morph': ?layers['morph'],
        'gloss': ?layers['gloss'],
      }),
    );
    pack.token(head, after: '\n', layers: layers);
    for (final line in lines) {
      pack.token(line, after: '\n');
    }
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: head,
      partOfSpeech: layers['morph'],
      senses: [
        LexicalSenseRecord(
          id: '$id.s1',
          order: 1,
          definition: meaning.isNotEmpty ? meaning : usage,
          labels: [
            if (usage.isNotEmpty && meaning.isNotEmpty) 'usage: $usage',
            if (origin.isNotEmpty) 'origin: $origin',
          ],
        ),
      ],
    );
  }
  if (ids.isEmpty) throw const FormatException('Invalid HebrewStrong identifier');
  return ImportResult(pack);
}
