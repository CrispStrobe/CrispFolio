import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:xml/xml.dart';

import 'csv_row.dart';
import 'documents.dart' show About;
import 'report.dart';

/// Makes a dictionary of a user, article by article. One token is one line,
/// and the first line is the headword.
class _Articles {
  _Articles(PackInfo info)
    : result = ImportResult(
        PackBuilder(PackInfo.fromJson({...info.toJson(), 'references': 'lexicon'})),
      );

  final ImportResult result;

  void add(String word, Iterable<String> lines) {
    final head = _line(word), body = lines.map(_line).where((l) => l.isNotEmpty).toList();
    if (head.isEmpty || body.isEmpty) return result.warn('entry without a word or text left out');
    final pack = result.pack..passage(head.replaceAll(' ', '_'));
    pack.annotations.add(Annotation('head', pack.tokenCount, pack.tokenCount, {'text': head}));
    pack.token(head, after: '\n', layers: {'lemma': head});
    for (final text in body) {
      pack.token(text, after: '\n');
    }
  }
}

String _line(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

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
  for (final MapEntry(key: (word, _, _), value: article) in byWord.entries) {
    if (article.isNotEmpty) out.add(word, article);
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
    for (final word in words) {
      out.add(word, [
        if (words.length > 1) 'Synonyms: ${words.where((w) => w != word).join('، ')}',
        'Princeton WordNet 3.0 synset: $sense',
      ]);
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
    out.add(root, patterns);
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
  void flush() {
    if (text.toString().trim().isEmpty) return;
    out.add(text.toString());
    text.clear();
  }

  void walk(dom.Node node, int depth) {
    if (node is dom.Text) text.write(node.data);
    if (node is! dom.Element) return;
    final name = node.localName!;
    // The headword stands above the article already.
    if (const {'script', 'style', 'k'}.contains(name)) return;
    if (name == 'br') return flush();
    // What a number has announced stays on its line.
    final numbered = RegExp(r'^\s*(\d+\.|[a-z]+\))( [a-z]+\))? $').hasMatch(text.toString());
    if (_lines.contains(name) && !numbered) flush();
    var n = 0;
    for (final child in node.nodes) {
      if (name == 'ol' && child is dom.Element && child.localName == 'li') {
        final letter = n < 26 ? String.fromCharCode(97 + n) : '${n + 1}';
        text.write(depth == 0 ? '${++n}. ' : '$letter) ');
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
    out.add(form.innerText, _article(e, form));
  }
  return out.result;
}

Iterable<XmlElement> _named(XmlElement e, Set<String> names) =>
    e.childElements.where((c) => names.contains(c.localName));

List<String> _article(XmlElement entry, XmlElement head) {
  final out = <String>[];
  String joined(Iterable<String> texts, [String between = ', ']) =>
      {for (final t in texts) _line(t)}.where((t) => t.isNotEmpty).join(between);
  final forms = entry.descendantElements.where((x) => x.localName == 'orth' && x != head);
  final grammar = _named(entry, {'gramGrp'})
      .followedBy(_named(entry, {'form'}).expand((f) => _named(f, {'gramGrp'})))
      .expand((g) => g.childElements.isEmpty ? [g] : g.childElements)
      .map((g) => g.innerText);
  final sound = entry.descendantElements.where((x) => x.localName == 'pron').firstOrNull;
  out.add(
    [
      joined(grammar),
      if (sound != null && sound.innerText.trim().isNotEmpty)
        '[${_line(sound.innerText).replaceAll(RegExp(r'^[/\[]|[/\]]$'), '')}]',
      if (joined(forms.map((f) => f.innerText)) case final more when more.isNotEmpty) '($more)',
    ].where((s) => s.isNotEmpty).join(' '),
  );

  void sense(XmlElement s, String mark) {
    final inner = _named(s, {'sense'}).toList();
    final said = <String>[], remarks = <String>[];
    if (s.childElements.isEmpty) said.add(s.innerText);
    for (final c in s.childElements) {
      switch (c.localName) {
        case 'sense':
          break;
        case 'usg' || 'gramGrp' || 'lbl' when said.isEmpty:
          said.add('(${_line(c.innerText)})');
        case 'cit'
            when const {
              'trans',
              'translation',
              'translationEquivalent',
            }.contains(c.getAttribute('type')):
          said.add(
            '${said.isEmpty || said.last.startsWith('(') ? '' : ', '}'
            '${joined(c.descendantElements.where((q) => const {'quote', 'orth'}.contains(q.localName)).map((q) => q.innerText))}',
          );
        // Two definitions are two lines, but labels stay with what follows.
        case 'def' when said.any((t) => !t.startsWith('(')):
          remarks.add(_line(c.innerText));
        case 'def':
          said.add(_line(c.innerText));
        default:
          remarks.add(_line(c.innerText));
      }
    }
    final text = said.join(' ').replaceAll(RegExp(r'\s+(?=[,;])'), '');
    if (text.isNotEmpty) out.add('$mark$text');
    out.addAll(remarks);
    for (final (i, child) in inner.indexed) {
      sense(child, inner.length == 1 ? '– ' : '– ${i + 1}. ');
    }
  }

  // Everything else stays where it stands, such as remarks above the meanings.
  final senses = _named(entry, {'sense'}).length;
  var n = 0;
  for (final c in entry.childElements) {
    if (c.localName == 'sense') {
      sense(c, senses == 1 && c.getAttribute('n') == null ? '' : '${++n}. ');
    } else if (c.localName == 'etym') {
      out.add('Etymology: ${_line(c.innerText)}');
    } else if (c.localName != 'form' && c.localName != 'gramGrp') {
      out.add(c.innerText);
    }
  }
  // An article may be plain text around its headword.
  for (final t in entry.children.whereType<XmlText>()) {
    out.add(t.value);
  }
  return out;
}
