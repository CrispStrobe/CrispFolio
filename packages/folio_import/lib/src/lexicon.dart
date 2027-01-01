import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'lexical_annotations.dart';
import 'report.dart';

/// Turns a STEPBible lexicon (TBESG, TFLSJ) into a pack: one passage
/// per entry, named by its Strong number, with the headword as heading. The
/// headword is also the lemma of the entry's first word, so `lemma:λογος`
/// finds the article.
ImportResult importStepLexicon(String source, PackInfo info) {
  final pack = PackBuilder(info);
  for (final line in source.split(RegExp(r'\r?\n'))) {
    final cells = line.split('\t');
    if (cells.length < 8 || !RegExp(r'^(?:\d+:)?[GH]\d{4}').hasMatch(cells[0])) continue;
    // Column 2 is the exact number, `G2424G = a Name of`; column 3 names the
    // entry it is grouped under.
    final id = cells[1].split(' ').first;
    final headword = cells[3].trim();
    final start = pack.tokenCount;
    final ref = pack.passage(id);
    pack.annotations.add(
      Annotation('head', start, start, {
        'text': headword,
        'translit': cells[4].trim(),
        'morph': cells[5].trim(),
        'gloss': cells[6].trim(),
      }),
    );
    final body = cells[7]
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        // The full LSJ hides its citations in link titles. They are the entry.
        .replaceAllMapped(RegExp(r'<a [^>]*?title="([^"]*)"[^>]*>[^<]*</a>'), (m) => m[1]!)
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\s*\n\s*'), '\n')
        // The depth of a sense is shown by underscores.
        .replaceAll(RegExp(r'^_+\s*', multiLine: true), '')
        .trim();
    pack.token(headword, after: ' ', layers: {'lemma': headword, 'gloss': cells[6].trim()});
    for (final m in RegExp(r'(\S+)(\s*)').allMatches(body)) {
      pack.token(m[1]!, after: m[2]!);
    }
    final lines = [
      for (final line in body.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: headword,
      senses: [
        for (final (i, line) in lines.indexed)
          LexicalSenseRecord(id: '$id.s${i + 1}', order: i + 1, definition: line),
      ],
    );
  }
  return ImportResult(pack);
}

/// Reads the Brown-Driver-Briggs lexicon of Open Scriptures. [index] and
/// [augmented] connect its articles with the Strong numbers that the Hebrew
/// text uses, such as `H1121a`. An article for several numbers is named by
/// the first and lists all in its `strong` layer.
ImportResult importBdb(String lexicon, String index, String augmented, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final articleOf = <String, String>{};
  for (final e in XmlDocument.parse(index).findAllElements('entry')) {
    final article = e.getElement('xref')?.getAttribute('bdb');
    if (article != null) articleOf[e.getAttribute('id')!] = article;
  }
  final numbers = <String, List<String>>{};
  for (final w in XmlDocument.parse(augmented).findAllElements('w')) {
    final article = articleOf[w.innerText];
    final number = RegExp(r'^(\d+)(\w?)$').firstMatch(w.getAttribute('aug') ?? '');
    if (article == null || number == null) continue;
    numbers.putIfAbsent(article, () => []).add('H${number[1]!.padLeft(4, '0')}${number[2]}');
  }
  for (final e in XmlDocument.parse(lexicon).findAllElements('entry')) {
    final id = e.getAttribute('id')!;
    final headword = e.getElement('w')?.innerText.trim() ?? '';
    if (headword.isEmpty) {
      result.warn('article without a headword left out');
      continue;
    }
    final strong = numbers[id] ?? const [];
    final body = StringBuffer();
    void write(XmlNode node) {
      if (node is XmlText) {
        body.write(node.value.replaceAll(RegExp(r'\s+'), ' '));
      } else if (node is XmlElement) {
        if (const {'status', 'page'}.contains(node.localName)) return;
        if (node.localName == 'sense') {
          body.write('\n${node.getAttribute('n') ?? ''} ');
        }
        node.children.forEach(write);
      }
    }

    e.children.forEach(write);
    if (e.getElement('status')?.innerText == 'base') result.warn('article is only an outline');
    final pack = result.pack;
    final start = pack.tokenCount;
    final ref = pack.passage(strong.firstOrNull ?? id);
    pack.annotations.add(Annotation('head', start, start, {'text': headword}));
    pack.token(headword, layers: {'lemma': headword, 'strong': strong.join(' ')});
    final bodyText = body.toString().trim();
    for (final m in RegExp(r'(\S+)(\s*)').allMatches(bodyText)) {
      pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
    }
    final lines = [
      for (final line in bodyText.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: headword,
      senses: [
        for (final (i, line) in lines.indexed)
          LexicalSenseRecord(id: '$id.s${i + 1}', order: i + 1, definition: line),
      ],
    );
  }
  return result;
}

/// Reads one content file of a Bible Aquifer resource into [result]:
/// dictionary articles, named by their key, or study notes, named by the
/// verses they cover, such as `JHN.1.1-JHN.1.18`.
void importAquifer(List<Object?> articles, ImportResult result) {
  for (final a in articles.cast<Map<String, Object?>>()) {
    final index = a['index_reference'] as String;
    var ref = index;
    if (RegExp(r'^\d{8}(?:-\d{8})?$').hasMatch(index)) {
      ref = index.split('-').map((c) => verseRef(int.parse(c)) ?? c).join('-');
    }
    final title = (a['title'] as String).trim();
    final pack = result.pack;
    pack.passage(ref);
    pack.annotations.add(Annotation('head', pack.tokenCount, pack.tokenCount, {'text': title}));
    pack.token(title, after: '\n', layers: {'lemma': title});
    final body = (a['content'] as String)
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'</(?:p|h\d|li|tr)>|<br\s*/?>'), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAllMapped(RegExp(r'&(#?\w+);'), (m) {
          final text = _entities[m[1]];
          if (text == null) result.warn('unknown entity ${m[0]}');
          return text ?? m[0]!;
        });
    for (final m in RegExp(r'(\S+)(\s*)').allMatches(body)) {
      pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
    }
  }
}

const _entities = {
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
  '#39': "'",
  'nbsp': '\u00A0',
  'shy': '', //
};
