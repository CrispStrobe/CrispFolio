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
    final rawMorph = cells[5].trim();
    final pos = normalizeLexiconPos(rawMorph);
    final gloss = cells[6].trim();
    final start = pack.tokenCount;
    final ref = pack.passage(id);
    pack.annotations.add(
      Annotation('head', start, start, {
        'text': headword,
        'translit': cells[4].trim(),
        'morph': rawMorph,
        'gloss': gloss,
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
    pack.token(
      headword,
      after: ' ',
      layers: {'lemma': headword, 'gloss': gloss, if (pos.isNotEmpty) 'pos': pos},
    );
    for (final m in RegExp(r'(\S+)(\s*)').allMatches(body)) {
      pack.token(m[1]!, after: m[2]!);
    }
    final lines = [
      for (final line in body.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final stepSenses = <LexicalSenseRecord>[];
    final numberedIdx = [
      for (final (i, line) in lines.indexed)
        if (hasLeadingSenseMarker(line)) i,
    ];
    if (numberedIdx.length >= 2) {
      for (final (i, from) in numberedIdx.indexed) {
        final to = i + 1 < numberedIdx.length ? numberedIdx[i + 1] : lines.length;
        stepSenses.add(
          LexicalSenseRecord(
            id: '$id.s${i + 1}',
            order: i + 1,
            definition: lines.sublist(from, to).join('\n'),
          ),
        );
      }
    } else if (lines.isNotEmpty) {
      for (final (i, line) in lines.indexed) {
        stepSenses.add(LexicalSenseRecord(id: '$id.s${i + 1}', order: i + 1, definition: line));
      }
    }
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: headword,
      partOfSpeech: pos.isNotEmpty ? pos : (rawMorph.isNotEmpty ? rawMorph : null),
      senses: stepSenses,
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
    final rawPos = e.getElement('pos')?.innerText.trim() ?? '';
    final pos = normalizeLexiconPos(rawPos);
    final body = StringBuffer();
    final preamble = StringBuffer();
    final rawSenses = <(String senseId, String gloss, String definition)>[];
    final sensePath = <String>[];
    var senseOrdinal = 0;

    String directDefs(XmlElement el) {
      final defs = <String>[];
      for (final child in el.children.whereType<XmlElement>()) {
        if (child.localName == 'def') {
          final t = child.innerText.replaceAll(RegExp(r'\s+'), ' ').trim();
          if (t.isNotEmpty) defs.add(t);
        }
      }
      return defs.join('; ');
    }

    void write(XmlNode node, {required bool inSense}) {
      if (node is XmlText) {
        final cleaned = node.value.replaceAll(RegExp(r'\s+'), ' ');
        body.write(cleaned);
        if (!inSense) preamble.write(cleaned);
      } else if (node is XmlElement) {
        if (const {'status', 'page'}.contains(node.localName)) return;
        if (node.localName == 'sense') {
          final mark = (node.getAttribute('n') ?? '').trim();
          senseOrdinal++;
          final seg = mark.isNotEmpty ? mark : '$senseOrdinal';
          sensePath.add(seg);
          final sid = sensePath.join('.');
          final localBuf = StringBuffer();
          for (final child in node.children) {
            if (child is XmlText) {
              localBuf.write(child.value.replaceAll(RegExp(r'\s+'), ' '));
            } else if (child is XmlElement &&
                !const {'status', 'page', 'sense'}.contains(child.localName)) {
              localBuf.write(child.innerText.replaceAll(RegExp(r'\s+'), ' '));
            }
          }
          final localDef = localBuf.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
          final gloss = directDefs(node);
          if (localDef.isNotEmpty || gloss.isNotEmpty) {
            rawSenses.add((sid, gloss, localDef.isNotEmpty ? localDef : gloss));
          }
          body.write('\n$mark ');
          for (final child in node.children) {
            write(child, inSense: true);
          }
          sensePath.removeLast();
          return;
        }
        for (final child in node.children) {
          write(child, inSense: inSense);
        }
      }
    }

    for (final child in e.children) {
      write(child, inSense: false);
    }
    if (e.getElement('status')?.innerText == 'base') result.warn('article is only an outline');
    final entryGloss = rawSenses.isNotEmpty
        ? (rawSenses.first.$2.isNotEmpty ? rawSenses.first.$2 : rawSenses.first.$3)
        : directDefs(e);
    final pack = result.pack;
    final start = pack.tokenCount;
    final ref = pack.passage(strong.firstOrNull ?? id);
    pack.annotations.add(
      Annotation('head', start, start, {
        'text': headword,
        if (rawPos.isNotEmpty) 'morph': rawPos,
        if (entryGloss.isNotEmpty) 'gloss': entryGloss,
      }),
    );
    pack.token(
      headword,
      layers: {
        'lemma': headword,
        'strong': strong.join(' '),
        if (pos.isNotEmpty) 'pos': pos,
        if (entryGloss.isNotEmpty) 'gloss': entryGloss,
      },
    );
    final bodyText = body.toString().trim();
    for (final m in RegExp(r'(\S+)(\s*)').allMatches(bodyText)) {
      pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
    }
    final bdbSenses = rawSenses.isNotEmpty
        ? [
            for (final (i, (sid, gloss, def)) in rawSenses.indexed)
              LexicalSenseRecord(
                id: '$id.$sid',
                order: i + 1,
                definition: def,
                labels: [sid, if (gloss.isNotEmpty && gloss != def) gloss],
              ),
          ]
        : [
            if (bodyText.isNotEmpty)
              LexicalSenseRecord(id: '$id.s1', order: 1, definition: bodyText),
          ];
    final cleanPreamble = preamble.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    addLexicalAnnotation(
      pack,
      start: start,
      ref: ref,
      headword: headword,
      partOfSpeech: pos.isNotEmpty ? pos : (rawPos.isNotEmpty ? rawPos : null),
      senses: bdbSenses,
      notes: [
        if (rawSenses.isNotEmpty && cleanPreamble.isNotEmpty && cleanPreamble != headword)
          cleanPreamble,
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
