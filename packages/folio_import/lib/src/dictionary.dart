import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:xml/xml.dart';

import 'csv_row.dart';
import 'dictan.dart';
import 'dictunifier.dart';
import 'documents.dart' show About;
import 'lexical_annotations.dart';
import 'report.dart';

/// Makes a dictionary of a user, article by article. One token is one line,
/// and the first line is the headword.
class _Articles {
  _Articles(PackInfo info)
    : result = ImportResult(
        PackBuilder(PackInfo.fromJson({...info.toJson(), 'references': 'lexicon'})),
      );

  final ImportResult result;

  void add(
    String word,
    Iterable<String> lines, {
    Map<String, String> layers = const {},
    Set<int> definitions = const {},
    Map<int, ({String id, String? label})> senseMeta = const {},
    String? label,
    String? reviewStatus,
    List<LexicalSenseRecord> senses = const [],
    List<LexicalFormRecord> forms = const [],
    List<String> notes = const [],
    String structure = 'explicit',
    String? partOfSpeech,
  }) {
    final head = _line(word), body = lines.map(_line).where((l) => l.isNotEmpty).toList();
    if (head.isEmpty || body.isEmpty) return result.warn('entry without a word or text left out');
    final pack = result.pack;
    final start = pack.tokenCount;
    final ref = pack.passage(head.replaceAll(' ', '_'));
    pack.annotations.add(
      Annotation('head', start, start, {
        'text': head,
        if (label != null && label.isNotEmpty) 'articleLabel': label,
        if (reviewStatus != null && reviewStatus.isNotEmpty) 'review': reviewStatus,
      }),
    );
    pack.token(head, after: '\n', layers: {...layers, 'lemma': head});
    var senseOrdinal = 0;
    for (final (i, text) in body.indexed) {
      final isSense = definitions.contains(i);
      final tokenIndex = pack.tokenCount;
      pack.token(text, after: '\n', layers: {if (isSense) 'teiSense': '1'});
      if (isSense) {
        senseOrdinal++;
        final meta = senseMeta[i];
        final senseId = (meta?.id.trim().isNotEmpty ?? false) ? meta!.id.trim() : '$senseOrdinal';
        final cleanText = text.replaceFirst(RegExp(r'^(?:–\s*)?(?:\d+\.|[a-z]+\))\s+'), '').trim();
        final gloss = cleanText.length <= 160
            ? cleanText
            : '${String.fromCharCodes(cleanText.runes.take(156))}…';
        pack.annotations.add(
          Annotation('sense', tokenIndex, tokenIndex, {
            'id': senseId,
            'text': text,
            if (gloss.isNotEmpty) 'gloss': gloss,
            if (meta?.label != null && meta!.label!.trim().isNotEmpty) 'label': meta.label!.trim(),
            if (reviewStatus != null && reviewStatus.isNotEmpty) 'status': 'candidate',
          }),
        );
      }
    }
    if (senses.isNotEmpty || forms.isNotEmpty) {
      final record = LexicalEntryRecord(
        id: ref,
        headword: head,
        language: pack.info.language,
        partOfSpeech: partOfSpeech,
        senses: senses,
        forms: forms,
        notes: notes,
        structure: structure,
        provisional: senses.any((s) => s.provisional) || forms.any((f) => f.provisional),
      );
      pack.annotations.add(
        Annotation('lexical', start, pack.tokenCount, {'json': jsonEncode(record.toJson())}),
      );
    }
  }
}

final _spaces = RegExp(r'\s+');
final _listPrefix = RegExp(r'^\s*(\d+\.|[a-z]+\))( [a-z]+\))? $');
final _pronBrackets = RegExp(r'^[/\[]|[/\]]$');
final _spaceBeforePunct = RegExp(r'\s+(?=[,;])');

String _line(String text) => text.replaceAll(_spaces, ' ').trim();

/// Imports the Arabic headwords and root headings in Alpheios's Lane TEI.
Future<ImportResult> importLane(Stream<String> documents, PackInfo info) async {
  final out = _Articles(info);
  await for (final document in documents) {
    final xml = XmlDocument.parse(document);
    for (final group in xml.findAllElements('div2')) {
      if (group.getAttribute('type') != 'root') continue;
      final root = group.getElement('head')?.findAllElements('foreign').firstOrNull?.innerText;
      for (final entry in group.findAllElements('entryFree')) {
        final form = entry.getElement('form');
        final word = form?.findElements('orth').firstOrNull?.innerText;
        if (word == null || !isArabicWord(word)) continue;
        final body = <String>[];
        var sense = StringBuffer();
        for (final child in entry.children) {
          if (identical(child, form)) continue;
          if (child is XmlElement && child.name.local == 'milestone') {
            if (_line(sense.toString()).isNotEmpty) body.add(sense.toString());
            sense = StringBuffer();
          } else if (child is XmlText) {
            sense.write(child.value);
          } else if (child is XmlElement) {
            sense.write(child.innerText);
          }
        }
        if (_line(sense.toString()).isNotEmpty) body.add(sense.toString());
        if (body.isEmpty) continue;
        final clean = [for (final text in body) _line(text)].where((t) => t.isNotEmpty).toList();
        if (clean.isEmpty) continue;
        out.add(
          word,
          clean,
          layers: {if (root != null) 'root': _line(root)},
          senses: [
            for (final (i, text) in clean.indexed)
              LexicalSenseRecord(
                id: '${word.replaceAll(' ', '_')}.s${i + 1}',
                order: i + 1,
                definition: text,
              ),
          ],
        );
      }
    }
  }
  if (out.result.pack.tokenCount == 0) throw const FormatException('No Lane headwords');
  return out.result;
}

/// Imports the explicitly marked root articles in the OpenITI Lisān al-ʿArab.
ImportResult importLisanOpenIti(Iterable<String> lines, PackInfo info) {
  final out = _Articles(info);
  final article = RegExp(r'^###\s+\$\s+([^:：]+)[:：]\s*(.*)$');
  final pagination = RegExp(r'\b(?:PageV\d+P\d+|ms\d+)\b');
  String? root;
  final paragraphs = <String>[];
  var current = StringBuffer();

  void finishParagraph() {
    if (current.isNotEmpty) paragraphs.add(current.toString());
    current = StringBuffer();
  }

  void finishArticle() {
    finishParagraph();
    if (root case final word?) {
      final clean = [for (final p in paragraphs) _line(p)].where((p) => p.isNotEmpty).toList();
      if (clean.isNotEmpty) {
        out.add(
          word,
          clean,
          layers: {'root': word},
          senses: [
            for (final (i, text) in clean.indexed)
              LexicalSenseRecord(
                id: '${word.replaceAll(' ', '_')}.s${i + 1}',
                order: i + 1,
                definition: text,
              ),
          ],
        );
      }
    }
    paragraphs.clear();
    root = null;
  }

  for (final line in lines) {
    final entry = article.firstMatch(line);
    if (line.startsWith('###')) {
      finishArticle();
      if (entry == null || !isArabicWord(entry[1]!)) continue;
      root = _line(entry[1]!);
      current.write(entry[2]!.replaceAll(pagination, ''));
    } else if (root != null) {
      final continuation = line.startsWith('~~');
      if (line.startsWith('# ')) finishParagraph();
      final text = continuation || line.startsWith('# ') ? line.substring(2) : line;
      current.write(' ${text.replaceAll(pagination, '')}');
    }
  }
  finishArticle();
  if (out.result.pack.tokenCount == 0) throw const FormatException('No OpenITI root articles');
  return out.result;
}

/// Converts ChainBank's derivational edges into articles keyed by headword.
ImportResult importArabicChainBank(String source, PackInfo info) {
  final out = _Articles(info);
  final lines = const LineSplitter().convert(source);
  if (lines.isEmpty) throw const FormatException('Empty Arabic ChainBank');
  final header = csvRow(lines.first.replaceFirst('\uFEFF', ''));
  final fields = ['PAR_LEMMA_AR', 'PAR_POS', 'ROOT', 'LEMMA_Ar', 'POS', 'GLOSS'];
  final indices = fields.map(header.indexOf).toList();
  if (indices.contains(-1)) throw const FormatException('Unknown Arabic ChainBank columns');

  final roots = <String, String>{};
  final edges =
      <(String parent, String parentPos, String root, String word, String pos, String gloss)>[];
  for (final line in lines.skip(1)) {
    if (line.trim().isEmpty) continue;
    final row = csvRow(line);
    if (indices.any((i) => i >= row.length)) {
      out.result.warn('Incomplete Arabic ChainBank row');
      continue;
    }
    final [parent, parentPos, root, word, pos, gloss] = [for (final i in indices) row[i].trim()];
    if (word.isEmpty || root.isEmpty) continue;
    if (parentPos == 'root' && parent.isNotEmpty) roots[root] = parent.replaceAll('.', ' ');
    edges.add((parent, parentPos, root, word, pos, gloss));
  }

  final byWord = <(String word, String root, String pos), Set<String>>{};
  for (final (parent, parentPos, root, word, pos, gloss) in edges) {
    final definition = gloss.replaceAll('_', ' ').replaceAll(';', '; ');
    final article = byWord.putIfAbsent((word, root, pos), () => {});
    if (definition.isNotEmpty) article.add(pos.isEmpty ? definition : '$pos · $definition');
    if (roots[root] case final letters?) article.add('Root: $letters');
    if (parentPos != 'root' && parent.isNotEmpty && parent != word) {
      article.add('Derived from: $parent');
      byWord.putIfAbsent((parent, root, parentPos), () => {}).add('Derivative: $word');
    }
  }
  for (final MapEntry(key: (word, root, pos), value: article) in byWord.entries) {
    if (article.isEmpty) continue;
    final related = [
      for (final line in article)
        if (line.startsWith('Derived from: ') || line.startsWith('Derivative: '))
          line.substring(line.indexOf(': ') + 2),
    ];
    final senseLines = <String>[];
    final metaNotes = <String>[];
    for (final line in article) {
      if (line.startsWith('Root: ') ||
          line.startsWith('Derived from: ') ||
          line.startsWith('Derivative: ')) {
        metaNotes.add(line);
      } else {
        senseLines.add(line);
      }
    }
    final gloss = senseLines.firstOrNull ?? '';
    final clean = article.toList();
    final normPos = normalizeLexiconPos(pos);
    final wordKey = word.replaceAll(' ', '_');
    out.add(
      word,
      clean,
      layers: {
        if (roots[root] case final letters?) 'root': letters.replaceAll(' ', ''),
        if (normPos.isNotEmpty) 'pos': normPos else if (pos.isNotEmpty) 'pos': pos,
        if (gloss.isNotEmpty) 'gloss': gloss,
        if (related.isNotEmpty) 'related': related.join('|'),
      },
      partOfSpeech: pos.isNotEmpty ? pos : null,
      notes: metaNotes,
      senses: [
        for (final (i, line) in senseLines.indexed)
          LexicalSenseRecord(
            id: '$wordKey.${pos.isEmpty ? 'x' : pos}.s${i + 1}',
            order: i + 1,
            definition: line,
          ),
      ],
    );
  }
  return out.result;
}

/// OMW Hebrew. A leading ! qualifies the cross-language mapping, not
/// the Hebrew definition. GAP and PSEUDOGAP are not lexical entries.
ImportResult importHebrewWordNet(String source, PackInfo info) {
  final out = _Articles(info);
  final senses = <String, Map<String, bool>>{};
  final definitions = <String, Set<String>>{};
  final id = RegExp(r'^\d{8}-[nvars]$');
  for (final line in const LineSplitter().convert(source)) {
    final row = line.split('\t');
    if (row.length < 3 || !id.hasMatch(row.first)) continue;
    if (row[1] == 'heb:def' && row.length >= 4) {
      final gloss = row.skip(3).join(' ').trim();
      if (gloss.isNotEmpty) (definitions[row.first] ??= {}).add(gloss);
    } else if (row[1] == 'heb:lemma') {
      final raw = row[2].trim();
      if (const {'GAP!', 'PSEUDOGAP!', 'GAP', 'PSEUDOGAP'}.contains(raw)) continue;
      final word = raw.replaceFirst(RegExp(r'^!'), '').trim();
      if (word.isNotEmpty) (senses[row.first] ??= {})[word] = raw.startsWith('!');
    }
  }
  if (senses.isEmpty) throw const FormatException('No Hebrew WordNet lemmas');
  for (final MapEntry(key: sense, value: words) in senses.entries) {
    final pos = normalizeLexiconPos(sense.split('-').last);
    final glosses = definitions[sense]?.toList() ?? const <String>[];
    for (final MapEntry(key: word, value: approx) in words.entries) {
      final synonyms = words.keys.where((w) => w != word).toList();
      final link = 'Princeton WordNet 3.0 synset: ${approx ? "≈ " : ""}$sense';
      out.add(
        word,
        [...glosses, if (synonyms.isNotEmpty) 'Synonyms: ${synonyms.join(', ')}', link],
        layers: {
          'synset': sense,
          if (approx) 'approximateMapping': '1',
          if (synonyms.isNotEmpty) 'synonyms': synonyms.join('|'),
          if (pos.isNotEmpty) 'pos': pos,
        },
        definitions: {for (var i = 0; i < glosses.length; i++) i},
        partOfSpeech: pos.isEmpty ? null : pos,
        senses: [
          LexicalSenseRecord(
            id: sense,
            order: 1,
            definition: glosses.isNotEmpty
                ? glosses.join(' · ')
                : synonyms.isNotEmpty
                ? synonyms.join(', ')
                : link,
            labels: [link],
          ),
        ],
      );
    }
  }
  return out.result;
}

/// Keeps Arabic WordNet's senses distinct and links words within each synset.
ImportResult importArabicWordNet(String source, PackInfo info) {
  final out = _Articles(info);
  final senses = <String, Set<String>>{};
  for (final line in const LineSplitter().convert(source)) {
    if (line.isEmpty || line.startsWith('#')) continue;
    final row = line.split('\t');
    if (row.length >= 3 && row[1] == 'arb:lemma' && row[2].isNotEmpty) {
      senses.putIfAbsent(row[0], () => {}).add(row[2]);
    }
  }
  if (senses.isEmpty) throw const FormatException('No Arabic WordNet lemmas');
  for (final MapEntry(key: sense, value: words) in senses.entries) {
    final posCode = sense.split('-').lastOrNull ?? '';
    final normPos = normalizeLexiconPos(posCode);
    for (final word in words) {
      final synonyms = words.where((w) => w != word).toList();
      final lines = [
        if (synonyms.isNotEmpty) 'Synonyms: ${synonyms.join('، ')}',
        'Princeton WordNet 3.0 synset: $sense',
      ];
      out.add(
        word,
        lines,
        layers: {
          if (synonyms.isNotEmpty) 'synonyms': synonyms.join('|'),
          'synset': sense,
          if (normPos.isNotEmpty) 'pos': normPos,
        },
        partOfSpeech: normPos.isNotEmpty ? normPos : null,
        senses: [
          LexicalSenseRecord(
            id: sense,
            order: 1,
            definition: synonyms.isNotEmpty
                ? 'Synonyms: ${synonyms.join('، ')}'
                : 'Princeton WordNet 3.0 synset: $sense',
            labels: ['synset $sense'],
          ),
        ],
      );
    }
  }
  return out.result;
}

/// Imports attested verb patterns and transitivity by consonantal root.
ImportResult importArabicVerbTables(Iterable<String> tables, PackInfo info) {
  final out = _Articles(info);
  final entries = <String, Set<String>>{};
  const transitivity = {'ل': 'intransitive', 'م': 'transitive', 'ك': 'transitive or intransitive'};
  for (final table in tables) {
    for (final row in (jsonDecode(table) as List).cast<Map<String, Object?>>()) {
      final root = row['الجذر'] as String?;
      if (root == null || root.isEmpty) continue;
      for (final MapEntry(key: pattern, value: code) in row.entries) {
        if (pattern == 'الجذر' || pattern.startsWith('الحرف ')) continue;
        if (transitivity[code] case final meaning?) {
          entries.putIfAbsent(root, () => {}).add('$pattern · $meaning');
        }
      }
    }
  }
  if (entries.isEmpty) throw const FormatException('No Arabic verb patterns');
  for (final MapEntry(key: root, value: patterns) in entries.entries) {
    final lines = patterns.toList();
    out.add(
      root,
      lines,
      layers: const {'pos': 'verb'},
      partOfSpeech: 'verb',
      senses: [
        for (final (i, line) in lines.indexed)
          LexicalSenseRecord(
            id: '${root.replaceAll(' ', '_')}.s${i + 1}',
            order: i + 1,
            definition: line,
            labels: [if (line.contains(' · ')) line.split(' · ').first.trim()],
          ),
      ],
    );
  }
  return out.result;
}

/// Local imports keep separate articles with matching headwords.
(ImportResult Function(PackInfo), About) readDictan(Uint8List bytes) {
  final db = Dictan(bytes);
  ImportResult make(PackInfo info) {
    final out = _Articles(info);
    for (final (word, body) in db.articles()) {
      out.add(word, _marked(body));
    }
    return out.result;
  }

  return (make, {'title': ?db.title, 'language': ?db.language});
}

ImportResult importDictUnifier(Uint8List bytes, PackInfo info) {
  final out = _Articles(info);
  for (final (word, body) in dictUnifierArticles(bytes)) {
    out.add(word, body.split('\n'));
  }
  return out.result;
}

/// Reads a dictionary in the format of StarDict from [files], which are the
/// `.ifo`, `.idx`, `.dict` and perhaps `.syn` of one dictionary by their names.
/// The last three may be packed as `.gz` or `.dz`.
(ImportResult Function(PackInfo), About) readStarDict(Map<String, Uint8List> files) {
  Uint8List? part(String ending) {
    for (final MapEntry(key: name, value: bytes) in files.entries) {
      final n = name.toLowerCase();
      if (n.endsWith('.$ending')) return bytes;
      if (n.endsWith('.$ending.gz') || n.endsWith('.$ending.dz')) {
        try {
          return GZipDecoder().decodeBytes(bytes, verify: true);
        } on Object {
          throw const FormatException('This file is damaged: it cannot be unpacked');
        }
      }
    }
    return null;
  }

  final about = {
    for (final l in utf8.decode(part('ifo') ?? Uint8List(0), allowMalformed: true).split('\n'))
      if (l.indexOf('=') case final at when at > 0)
        l.substring(0, at).trim(): l.substring(at + 1).trim(),
  };
  final index = part('idx'), articles = part('dict');
  if (index == null || articles == null) {
    throw const FormatException('A StarDict dictionary needs its files .ifo, .idx and .dict');
  }
  final wide = about['idxoffsetbits'] == '64', same = about['sametypesequence'] ?? '';
  final words = <(String, int, int)>[];
  for (final (word, numbers) in _index(index, wide ? 12 : 8)) {
    final from = wide
        ? numbers.getUint32(0) * 0x100000000 + numbers.getUint32(4)
        : numbers.getUint32(0);
    words.add((word, from, numbers.getUint32(wide ? 8 : 4)));
  }
  return (
    (info) {
      final out = _Articles(info);
      for (final (word, from, size) in words) {
        if (from < 0 || size < 0 || from > articles.length || size > articles.length - from) {
          out.result.warn('entry outside of the file left out');
          continue;
        }
        out.add(word, _fields(Uint8List.sublistView(articles, from, from + size), same));
      }
      if (part('syn') case final others?) {
        for (final (word, numbers) in _index(others, 4)) {
          final n = numbers.getUint32(0);
          // Forms that a search takes for the same word need no article.
          if (n < words.length && fold(word, info.language) != fold(words[n].$1, info.language)) {
            out.add(word, ['→ ${words[n].$1}']);
          }
        }
      }
      return out.result;
    },
    {
      'title': ?about['bookname'],
      'author': ?about['author'],
      'language': ?about['lang']?.split('-').first,
      'licence': ?about['description']?.replaceAll(RegExp('<[^>]*>'), ' '),
    }..removeWhere((_, v) => v.trim().isEmpty),
  );
}

/// The words of an index, each with the [size] bytes that follow it.
Iterable<(String, ByteData)> _index(Uint8List bytes, int size) sync* {
  for (var at = 0; at < bytes.length;) {
    final end = bytes.indexOf(0, at);
    if (end < 0 || end + 1 + size > bytes.length) {
      throw const FormatException('The index of this dictionary is damaged');
    }
    yield (
      utf8.decode(Uint8List.sublistView(bytes, at, end), allowMalformed: true),
      ByteData.sublistView(bytes, end + 1, end + 1 + size),
    );
    at = end + 1 + size;
  }
}

/// The lines of an article. A letter says what each of its fields is; if all
/// articles are alike, the letters stand in [same].
Iterable<String> _fields(Uint8List bytes, String same) sync* {
  var at = 0;
  for (var n = 0; at < bytes.length && (same.isEmpty || n < same.length); n++) {
    final kind = same.isEmpty ? String.fromCharCode(bytes[at++]) : same[n];
    final last = same.isNotEmpty && n == same.length - 1;
    var end = bytes.length;
    if (kind == kind.toUpperCase()) {
      if (!last) {
        if (at + 4 > bytes.length) return;
        final length = ByteData.sublistView(bytes, at).getUint32(0);
        at += 4;
        if (length > bytes.length - at) return;
        end = at + length;
      }
    } else if (!last) {
      final zero = bytes.indexOf(0, at);
      if (zero >= 0) end = zero;
    }
    if (end > bytes.length) return;
    final text = kind == kind.toUpperCase()
        ? ''
        : utf8.decode(Uint8List.sublistView(bytes, at, end), allowMalformed: true);
    at = kind == kind.toUpperCase() ? end : end + 1;
    switch (kind) {
      case 'h' || 'g' || 'x':
        yield* _marked(text);
      case 'm' || 'l' || 'n' || 'w' || 'k':
        yield* text.split('\n');
      case 't' || 'y':
        yield '[$text]';
    }
  }
}

const _lines = {
  'div', 'p', 'ul', 'ol', 'li', 'dl', 'dt', 'dd', 'table', 'tr', 'blockquote', //
  'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'def', 'ex',
};

/// The lines of an article in HTML, with the numbers of its lists.
List<String> _marked(String source) {
  final out = <String>[];
  final text = StringBuffer();
  var hasNonSpace = false;
  void flush() {
    if (!hasNonSpace) return;
    out.add(text.toString());
    text.clear();
    hasNonSpace = false;
  }

  void walk(dom.Node node, int depth) {
    if (node is dom.Text) {
      text.write(node.data);
      if (!hasNonSpace && node.data.trim().isNotEmpty) hasNonSpace = true;
    }
    if (node is! dom.Element) return;
    final name = node.localName!;
    // The headword stands above the article already.
    if (const {'script', 'style', 'k'}.contains(name)) return;
    if (name == 'br') return flush();
    // What a number has announced stays on its line.
    if (_lines.contains(name) && hasNonSpace) {
      final current = text.toString();
      if (!_listPrefix.hasMatch(current)) {
        out.add(current);
        text.clear();
        hasNonSpace = false;
      }
    }
    var n = 0;
    for (final child in node.nodes) {
      if (name == 'ol' && child is dom.Element && child.localName == 'li') {
        final letter = n < 26 ? String.fromCharCode(97 + n) : '${n + 1}';
        text.write(depth == 0 ? '${++n}. ' : '$letter) ');
        hasNonSpace = true;
        if (depth > 0) n++;
      }
      walk(child, name == 'ol' ? depth + 1 : depth);
    }
    if (_lines.contains(name)) flush();
  }

  for (final node in html.parseFragment(source).nodes) {
    walk(node, 0);
  }
  flush();
  return out;
}

const _teiTranslationCitTypes = {'trans', 'translation', 'translationEquivalent'};

List<LexicalSenseRecord> _teiSenses(
  XmlElement entry,
  String articleId, {
  bool provisional = false,
}) {
  final out = <LexicalSenseRecord>[];
  var order = 0;
  for (final sense in entry.descendantElements.where((e) => e.localName == 'sense')) {
    final defParts = <String>[];
    for (final child in sense.childElements) {
      if (child.localName == 'def') {
        final t = _line(child.innerText);
        if (t.isNotEmpty) defParts.add(t);
      } else if (child.localName == 'cit' &&
          _teiTranslationCitTypes.contains(child.getAttribute('type'))) {
        final trans = {
          for (final q in child.descendantElements.where(
            (q) => const {'quote', 'orth'}.contains(q.localName),
          ))
            _line(q.innerText),
        }.where((s) => s.isNotEmpty).join(', ');
        if (trans.isNotEmpty) defParts.add(trans);
      }
    }
    if (defParts.isEmpty && sense.childElements.isEmpty) {
      final plain = _line(sense.innerText);
      if (plain.isNotEmpty) defParts.add(plain);
    }
    final definition = defParts.join('; ');
    if (definition.isEmpty) continue;
    order++;
    final examples = <String>[];
    for (final child in sense.childElements) {
      if (child.localName == 'sense') continue;
      if (child.localName == 'cit' &&
          _teiTranslationCitTypes.contains(child.getAttribute('type'))) {
        continue;
      }
      if (child.localName == 'quote') {
        final text = _line(child.innerText);
        if (text.isNotEmpty && !examples.contains(text)) examples.add(text);
      } else {
        for (final quote in child.descendantElements.where((e) => e.localName == 'quote')) {
          final text = _line(quote.innerText);
          if (text.isNotEmpty && !examples.contains(text)) examples.add(text);
        }
      }
    }
    final labels = <String>[];
    final n = sense.getAttribute('n')?.trim() ?? '';
    if (n.isNotEmpty) labels.add('sense $n');
    for (final usg in sense.childElements.where(
      (e) => e.localName == 'usg' || e.localName == 'lbl',
    )) {
      final text = _line(usg.innerText);
      if (text.isNotEmpty && !labels.contains(text)) labels.add(text);
    }
    final id = sense.getAttribute('xml:id')?.trim();
    out.add(
      LexicalSenseRecord(
        id: id != null && id.isNotEmpty ? id : '$articleId.s$order',
        order: order,
        definition: definition,
        examples: examples,
        labels: labels,
        provisional: provisional,
      ),
    );
  }
  return out;
}

/// Whether a file in TEI holds the articles of a dictionary.
bool isTeiDictionary(String source) => RegExp(r'<(entry|entryFree)[\s>]').hasMatch(source);

/// The language of the words that a dictionary in TEI explains, if it says so.
String? teiDictionaryLanguage(String source) {
  final start = source.indexOf(RegExp(r'<(entry|entryFree)[\s>]'));
  if (start < 0) return null;
  final end = source.indexOf('</orth>', start);
  return end < 0
      ? null
      : RegExp(r'xml:lang="([^"]+)"').allMatches(source.substring(start, end)).lastOrNull?[1];
}

/// Reads a dictionary in TEI, such as TEI Lex-0 or the files of FreeDict.
ImportResult importTeiDictionary(String source, PackInfo info) {
  final out = _Articles(info);
  final document = XmlDocument.parse(source, entityMapping: const XmlDefaultEntityMapping.html5());
  for (final e in document.descendantElements) {
    if (e.localName != 'entry' && e.localName != 'entryFree') continue;
    final form = e.descendantElements.where((x) => x.localName == 'orth').firstOrNull;
    if (form == null) {
      out.result.warn('entry without a word or text left out');
      continue;
    }
    final definitions = <int>{};
    final senseMeta = <int, ({String id, String? label})>{};
    final body = _article(e, form, definitions, senseMeta);
    final gramGroups = _named(e, {
      'gramGrp',
    }).followedBy(_named(e, {'form'}).expand((f) => _named(f, {'gramGrp'}))).toList();
    final roots = gramGroups
        .expand((group) => _named(group, {'gram'}))
        .where((g) => g.getAttribute('type') == 'root')
        .map((g) => g.innerText.replaceAll(_spaces, ''))
        .toSet();
    final pos = gramGroups
        .expand(
          (group) => _named(group, {
            'pos',
          }).followedBy(_named(group, {'gram'}).where((g) => g.getAttribute('type') == 'pos')),
        )
        .map((p) => _line(p.innerText))
        .firstWhere((p) => p.isNotEmpty, orElse: () => '');
    var reviewStatus = _named(e, {'note'})
        .where((n) => n.getAttribute('type') == 'review')
        .map((n) => _line(n.innerText))
        .firstWhere((t) => t.isNotEmpty, orElse: () => '');
    if (reviewStatus.isEmpty &&
        _named(e, {'note'}).any((n) {
          final lower = n.innerText.toLowerCase();
          return lower.contains('needs_review') || lower.contains('needs review');
        })) {
      reviewStatus = 'needs_review';
    }
    final entryNotes = <String>[
      for (final etym in _named(e, {'etym'}))
        if (_line(etym.innerText) case final t when t.isNotEmpty) t,
      for (final note in _named(e, {'note'}))
        if (note.getAttribute('type') != 'review')
          if (_line(note.innerText) case final t when t.isNotEmpty) t,
    ];
    String? primaryGloss;
    if (definitions.isNotEmpty) {
      final firstIdx = definitions.reduce((a, b) => a < b ? a : b);
      if (firstIdx < body.length) {
        final cleaned = _line(
          body[firstIdx],
        ).replaceFirst(RegExp(r'^(?:–\s*)?(?:\d+\.|[a-z]+\))\s+'), '').trim();
        if (cleaned.isNotEmpty) {
          primaryGloss = cleaned.length <= 160
              ? cleaned
              : '${String.fromCharCodes(cleaned.runes.take(156))}…';
        }
      }
    }
    final entryId =
        e.getAttribute('xml:id') ??
        e.getAttribute('n') ??
        'entry-${out.result.pack.passageCount + 1}';
    final senses = _teiSenses(
      e,
      entryId,
      provisional: reviewStatus.toLowerCase() == 'needs_review',
    );
    out.add(
      form.innerText,
      body,
      layers: {
        if (info.language == 'ar' && roots.length == 1 && _arabicRoot.hasMatch(roots.single))
          'root': roots.single,
        if (pos.isNotEmpty) 'pos': pos,
        'gloss': ?primaryGloss,
      },
      definitions: definitions,
      senseMeta: senseMeta,
      label: e.getAttribute('n'),
      reviewStatus: reviewStatus.isEmpty ? null : reviewStatus,
      senses: senses,
      notes: entryNotes,
      partOfSpeech: pos.isEmpty ? null : pos,
    );
  }
  return out.result;
}

// Preserve unusual or competing source readings in the article alone.
final _arabicRoot = RegExp(r'^[ء-غف-ي]{3,4}$');

Iterable<XmlElement> _named(XmlElement e, Set<String> names) =>
    e.childElements.where((c) => names.contains(c.localName));

List<String> _article(
  XmlElement entry,
  XmlElement head,
  Set<int> definitions,
  Map<int, ({String id, String? label})> senseMeta,
) {
  final out = <String>[];
  // Keep the offsets aligned with the non-empty tokens written by _Articles.
  void writeLine(String value, {bool definition = false, String? senseId, String? senseLabel}) {
    if (_line(value).isEmpty) return;
    if (definition) {
      definitions.add(out.length);
      if (senseId != null && senseId.isNotEmpty) {
        senseMeta[out.length] = (id: senseId, label: senseLabel);
      }
    }
    out.add(value);
  }

  String joined(Iterable<String> texts, [String between = ', ']) =>
      {for (final t in texts) _line(t)}.where((t) => t.isNotEmpty).join(between);
  final forms = entry.descendantElements.where((x) => x.localName == 'orth' && x != head);
  final grammar = _named(entry, {'gramGrp'})
      .followedBy(_named(entry, {'form'}).expand((f) => _named(f, {'gramGrp'})))
      .expand((g) => g.childElements.isEmpty ? [g] : g.childElements)
      .map((g) => g.innerText);
  final sound = entry.descendantElements.where((x) => x.localName == 'pron').firstOrNull;
  writeLine(
    [
      joined(grammar),
      if (sound != null && sound.innerText.trim().isNotEmpty)
        '[${_line(sound.innerText).replaceAll(_pronBrackets, '')}]',
      if (joined(forms.map((f) => f.innerText)) case final more when more.isNotEmpty) '($more)',
    ].where((s) => s.isNotEmpty).join(' '),
  );

  void sense(XmlElement s, String mark, {String? fallbackId}) {
    final inner = _named(s, {'sense'}).toList();
    final said = <String>[];
    final remarks = <(String, bool)>[];
    var hasDefinition = false;
    final explicitId = s.getAttribute('n')?.trim();
    final senseId = (explicitId != null && explicitId.isNotEmpty) ? explicitId : fallbackId;
    String? senseLabel;
    if (s.childElements.isEmpty) said.add(s.innerText);
    for (final c in s.childElements) {
      switch (c.localName) {
        case 'sense':
          break;
        case 'usg' || 'gramGrp' || 'lbl' when said.isEmpty:
          final lbl = _line(c.innerText);
          if (lbl.isNotEmpty) {
            senseLabel ??= lbl;
            said.add('($lbl)');
          }
        case 'cit'
            when const {
              'trans',
              'translation',
              'translationEquivalent',
            }.contains(c.getAttribute('type')):
          hasDefinition =
              hasDefinition ||
              c.descendantElements.any(
                (q) =>
                    const {'quote', 'orth'}.contains(q.localName) && q.innerText.trim().isNotEmpty,
              );
          said.add(
            '${said.isEmpty || said.last.startsWith('(') ? '' : ', '}'
            '${joined(c.descendantElements.where((q) => const {'quote', 'orth'}.contains(q.localName)).map((q) => q.innerText))}',
          );
        // Two definitions are two lines, but labels stay with what follows.
        case 'def' when said.any((t) => !t.startsWith('(')):
          remarks.add((_line(c.innerText), true));
        case 'def':
          hasDefinition = hasDefinition || c.innerText.trim().isNotEmpty;
          said.add(_line(c.innerText));
        default:
          remarks.add((_line(c.innerText), false));
      }
    }
    final text = said.join(' ').replaceAll(_spaceBeforePunct, '');
    if (text.isNotEmpty) {
      writeLine('$mark$text', definition: hasDefinition, senseId: senseId, senseLabel: senseLabel);
    }
    var subDef = 0;
    for (final (value, definition) in remarks) {
      if (definition) subDef++;
      writeLine(
        value,
        definition: definition,
        senseId: definition && senseId != null ? '$senseId.${subDef + 1}' : null,
        senseLabel: senseLabel,
      );
    }
    for (final (i, child) in inner.indexed) {
      final childId = child.getAttribute('n')?.trim();
      sense(
        child,
        inner.length == 1 ? '– ' : '– ${i + 1}. ',
        fallbackId: (childId != null && childId.isNotEmpty)
            ? childId
            : (senseId != null ? '$senseId.${i + 1}' : '${i + 1}'),
      );
    }
  }

  // Everything else stays where it stands, such as remarks above the meanings.
  final senses = _named(entry, {'sense'}).length;
  var n = 0;
  for (final c in entry.childElements) {
    if (c.localName == 'sense') {
      final idx = ++n;
      sense(
        c,
        senses == 1 && c.getAttribute('n') == null ? '' : '$idx. ',
        fallbackId: c.getAttribute('n')?.trim().isNotEmpty == true ? c.getAttribute('n')! : '$idx',
      );
    } else if (c.localName == 'etym') {
      writeLine('Etymology: ${_line(c.innerText)}');
    } else if (c.localName != 'form' && c.localName != 'gramGrp') {
      writeLine(c.innerText, definition: c.localName == "def");
    }
  }
  // An article may be plain text around its headword.
  for (final t in entry.children.whereType<XmlText>()) {
    writeLine(t.value);
  }
  return out;
}

/// Independent English headwords and searchable definitions. A single token
/// keeps a multiword heading intact for define, with body words indexed separately.
class _BibleArticles {
  _BibleArticles(PackInfo info) : result = ImportResult(PackBuilder(info));

  final ImportResult result;
  var _records = 0, _empty = 0;
  static final _words = RegExp(r'(\S+)(\s*)');

  Never invalid() {
    final title = result.pack.info.title;
    throw FormatException('The text differs from the verified copy of $title');
  }

  void add(String key, String name, String body) {
    if (name.trim().isEmpty || key.isEmpty) invalid();
    _records++;
    if (body.trim().isEmpty) {
      _empty++;
      result.warn('entry without a word or text left out');
      return;
    }
    final head = name.trim();
    final pack = result.pack;
    final start = pack.tokenCount;
    final ref = pack.passage(key);
    pack.annotations.add(Annotation('head', start, start, {'text': head}));
    pack.token(head, after: '\n', layers: {'lemma': head});
    final cleanBody = body.trim();
    for (final m in _words.allMatches(cleanBody)) {
      pack.token(m[1]!, after: m[2]!);
    }
    final lines = [
      for (final line in cleanBody.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final numberedIdx = [
      for (final (i, line) in lines.indexed)
        if (hasLeadingSenseMarker(line)) i,
    ];
    final bibleSenses = numberedIdx.length >= 2
        ? [
            for (final (i, from) in numberedIdx.indexed)
              LexicalSenseRecord(
                id: '$ref.s${i + 1}',
                order: i + 1,
                definition: lines
                    .sublist(from, i + 1 < numberedIdx.length ? numberedIdx[i + 1] : lines.length)
                    .join('\n'),
              ),
          ]
        : [
            if (cleanBody.isNotEmpty)
              LexicalSenseRecord(id: '$ref.s1', order: 1, definition: cleanBody),
          ];
    addLexicalAnnotation(pack, start: start, ref: ref, headword: head, senses: bibleSenses);
  }

  ImportResult finish(int expected, int empty) {
    if (_records != expected || _empty != empty) invalid();
    return result;
  }
}

/// NEUU separated Easton and Smith by definition source but retained a
/// combined scripture_refs list. Only use references inside the actual text.
ImportResult importBibleDictionary(
  PackInfo info,
  Iterable<String> files,
  String source,
  int expected, {
  int empty = 0,
}) {
  final articles = _BibleArticles(info);
  for (final file in files) {
    final entries = jsonDecode(file) as Map<String, Object?>;
    for (final item in entries.entries) {
      final row = item.value as Map<String, Object?>;
      final definitions = (row['definitions'] as List<Object?>).cast<Map<String, Object?>>();
      final body = <String>[];
      for (final definition in definitions) {
        if (definition['source'] != source) articles.invalid();
        body.add(definition['text'] as String);
      }
      articles.add(item.key, row['name'] as String, body.join('\n'));
    }
  }
  return articles.finish(expected, empty);
}

/// Quoted topics often span several physical lines. Doubled quotes contribute
/// an even number of delimiters and are decoded by csvRow after assembly.
ImportResult importNave(PackInfo info, Iterable<String> lines, {int expected = 5319}) {
  final articles = _BibleArticles(info);
  final record = StringBuffer();
  var header = true, quoted = false;
  for (final line in lines) {
    if (header) {
      if (line.replaceFirst('\uFEFF', '') != 'section,subject,entry') articles.invalid();
      header = false;
      continue;
    }
    if (record.isNotEmpty) record.writeln();
    record.write(line);
    if ('"'.allMatches(line).length.isOdd) quoted = !quoted;
    if (quoted) continue;
    final fields = csvRow(record.toString());
    record.clear();
    if (fields.length != 3) articles.invalid();
    articles.add(fields[1], fields[1], fields[2]);
  }
  if (header || quoted) articles.invalid();
  return articles.finish(expected, 0);
}
