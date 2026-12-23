import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// A paragraph of a document, or a heading of the [level] 1 and up, with notes
/// at character positions of [text].
class Block {
  Block(this.text, {this.level = 0, this.notes = const []});

  final String text;
  final int level;
  final List<(int, String)> notes;
}

/// What a document says about itself: `title`, `author`, `language`,
/// `licence`.
typedef About = Map<String, String>;

/// Makes the paragraphs of a document to passages. If it has several headings
/// of a kind, they count its parts: `2.7` is the seventh paragraph of the
/// second part. Without them, the paragraphs are numbered throughout.
ImportResult importBlocks(List<Block> blocks, PackInfo info) {
  final result = ImportResult(PackBuilder(info)), pack = result.pack;
  final levels = <int, int>{};
  for (final b in blocks) {
    if (b.level > 0) levels[b.level] = (levels[b.level] ?? 0) + 1;
  }
  final parts = (levels.keys.where((l) => levels[l]! > 1).toList()..sort()).firstOrNull;
  var part = 0, number = 0, heads = 0;
  for (final b in blocks) {
    final (text, notes) = _tidy(b.text, b.notes);
    if (text.isEmpty) continue;
    if (parts != null && b.level == parts) {
      part++;
      number = heads = 0;
    }
    final own = b.level > 0 ? 'head${heads++ == 0 ? '' : heads}' : '${++number}';
    final first = pack.tokenCount;
    final at = addPassage(
      pack,
      parts == null ? own : '$part.$own',
      text,
      marks: [for (final (at, _) in notes) at],
    );
    if (b.level > 0) pack.annotations.add(Annotation('head', first, pack.tokenCount));
    for (final (i, (_, note)) in notes.indexed) {
      // A note stands after the word it belongs to.
      final word = at[i] > first ? at[i] - 1 : first;
      pack.annotations.add(
        Annotation('note', word, word < pack.tokenCount ? word + 1 : word, {'text': note}),
      );
    }
  }
  return result;
}

final _spaces = RegExp(r'[ \t\r\n\u00A0]+');

/// Joins spaces and moves the notes along.
(String, List<(int, String)>) _tidy(String text, List<(int, String)> notes) {
  final out = StringBuffer(), moved = <(int, String)>[];
  var from = 0;
  void add(String part) {
    var s = part.replaceAll(_spaces, ' ');
    if (s.startsWith(' ') && (out.isEmpty || out.toString().endsWith(' '))) s = s.substring(1);
    out.write(s);
  }

  for (final (at, note) in notes) {
    add(text.substring(from, at));
    from = at;
    if (note.trim().isNotEmpty) moved.add((out.length, note.replaceAll(_spaces, ' ').trim()));
  }
  add(text.substring(from));
  return (out.toString().trimRight(), moved);
}

Archive _open(List<int> bytes) {
  try {
    return ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw const FormatException('This file is damaged: it cannot be unpacked');
  }
}

String? _part(Archive archive, String name) {
  final file = archive.findFile(name);
  return file == null ? null : utf8.decode(file.content as List<int>, allowMalformed: true);
}

/// Imports a Word document. Deleted text is left out, inserted text is kept.
(ImportResult Function(PackInfo), About) readDocx(Uint8List bytes) {
  final archive = _open(bytes);
  final source =
      _part(archive, 'word/document.xml') ??
      (throw const FormatException('This is not a Word document'));
  final headings = <String, int>{};
  if (_part(archive, 'word/styles.xml') case final styles?) {
    for (final s in _named(XmlDocument.parse(styles), 'style')) {
      final name = _value(_named(s, 'name').firstOrNull)?.toLowerCase() ?? '';
      final level = RegExp(r'^heading (\d)$').firstMatch(name)?[1];
      final id = _attribute(s, 'styleId');
      if (id != null && level != null) headings[id] = int.parse(level) + 1;
      if (id != null && name == 'title') headings[id] = 1;
    }
  }
  Map<String, String> notes(String kind) {
    final part = _part(archive, 'word/${kind}s.xml');
    return {
      if (part != null)
        for (final n in _named(XmlDocument.parse(part), kind))
          if (_attribute(n, 'type') == null)
            _attribute(n, 'id') ?? '': [
              for (final p in _named(n, 'p')) _paragraph(p, const {}, const {}).$1,
            ].join(' ').trim(),
    };
  }

  final footnotes = notes('footnote'), endnotes = notes('endnote');
  final blocks = <Block>[];
  for (final p in _named(XmlDocument.parse(source), 'p')) {
    // Word stores text boxes twice.
    if (p.ancestorElements.any((a) => a.localName == 'Fallback')) continue;
    final (text, at) = _paragraph(p, footnotes, endnotes);
    final style = _value(_named(p, 'pStyle').firstOrNull);
    blocks.add(Block(text, level: headings[style] ?? 0, notes: at));
  }
  final about = <String, String>{};
  if (_part(archive, 'docProps/core.xml') case final core?) {
    for (final e in XmlDocument.parse(core).descendantElements) {
      final value = e.innerText.trim();
      if (value.isEmpty) continue;
      switch (e.localName) {
        case 'title' || 'language':
          about[e.localName] = value;
      }
    }
  }
  return ((info) => importBlocks(blocks, info), about);
}

Iterable<XmlElement> _named(XmlNode node, String name) =>
    node.descendantElements.where((e) => e.localName == name);

String? _attribute(XmlElement e, String name) =>
    e.attributes.where((a) => a.localName == name).firstOrNull?.value;

String? _value(XmlElement? e) => e == null ? null : _attribute(e, 'val');

(String, List<(int, String)>) _paragraph(
  XmlElement p,
  Map<String, String> footnotes,
  Map<String, String> endnotes,
) {
  final text = StringBuffer(), notes = <(int, String)>[];
  void walk(XmlElement e) {
    for (final c in e.childElements) {
      switch (c.localName) {
        case 't':
          text.write(c.innerText);
        case 'tab' || 'br' || 'cr':
          text.write(' ');
        case 'noBreakHyphen':
          text.write('\u2011');
        case 'footnoteReference' || 'endnoteReference':
          final all = c.localName.startsWith('foot') ? footnotes : endnotes;
          if (all[_attribute(c, 'id')] case final note?) notes.add((text.length, note));
        // Paragraphs in text boxes are passages of their own.
        case 'del' || 'moveFrom' || 'pPr' || 'rPr' || 'p' || 'Fallback':
          break;
        default:
          walk(c);
      }
    }
  }

  walk(p);
  return (text.toString(), notes);
}

const _blockTags = {
  'p', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'li', 'blockquote', 'div', 'section', 'article', //
  'main', 'body', 'dd', 'dt', 'td', 'th', 'tr', 'table', 'tbody', 'thead', 'ul', 'ol', 'dl', 'pre',
  'figure', 'figcaption', 'aside', 'hr', 'header', 'center', 'address',
};
const _silentTags = {
  'script',
  'style',
  'nav',
  'footer',
  'svg',
  'math',
  'template',
  'noscript',
  'head',
  'button',
  'form',
  'rt',
  'rp',
};

/// Imports a web page: its paragraphs, headings and lists, without menus.
/// Links to notes on the same page become notes.
(ImportResult Function(PackInfo), About) readHtml(String source) {
  final page = html.parse(source);
  final metas = {
    for (final m in page.querySelectorAll('meta[name][content]'))
      m.attributes['name']!.toLowerCase(): m.attributes['content']!.trim(),
  };
  final blocks = _blocks(page.body);
  final licence =
      page
          .querySelectorAll('a[rel], link[rel]')
          .where((e) => e.attributes['rel'] == 'license')
          .firstOrNull
          ?.attributes['href'] ??
      metas['dc.rights'];
  return (
    (info) => importBlocks(blocks, info),
    {
      'title': ?(metas['dc.title'] ?? page.querySelector('title')?.text.trim()),
      'author': ?(metas['dc.creator'] ?? metas['author']),
      'language': ?page.documentElement?.attributes['lang'],
      'licence': ?licence,
    }..removeWhere((_, v) => v.trim().isEmpty),
  );
}

List<Block> _blocks(dom.Element? body) {
  if (body == null) return const [];
  final notes = <dom.Element, String>{}, out = <Block>[];
  final byId = {for (final e in body.querySelectorAll('[id]')) e.id: e};

  /// The element with the note that a link leads to.
  dom.Element? noteOf(dom.Element a) {
    final href = a.attributes['href'] ?? '';
    if (!href.startsWith('#') || href.length < 2) return null;
    final kind = '${a.attributes['epub:type']} ${a.attributes['role']} ${a.className}'
        .toLowerCase();
    final raised = a.parent?.localName == 'sup' || a.querySelector('sup') != null;
    if (!raised && !kind.contains('noteref') && !kind.contains('footnote-ref')) return null;
    final target = byId[href.substring(1)];
    // Not the way back from the note to the text.
    if (target == null || target.contains(a)) return null;
    // The link may lead to a mark at the beginning of the note.
    var e = target;
    while (!_blockTags.contains(e.localName) && e.parent != null) {
      e = e.parent!;
    }
    return e.localName == 'body' || e.contains(a) ? null : e;
  }

  for (final a in body.querySelectorAll('a[href]')) {
    if (noteOf(a) case final note?) {
      notes[note] ??= note.text
          .replaceFirst(RegExp(r'^\s*[\[(]?(\d+|\*)[\])]?[.:]?\s+'), '')
          .replaceAll(RegExp(r'[↩↑]\uFE0E?'), '')
          .trim();
    }
  }

  var text = StringBuffer();
  var at = <(int, String)>[];
  void flush([int level = 0]) {
    if (text.toString().trim().isNotEmpty) out.add(Block(text.toString(), level: level, notes: at));
    text = StringBuffer();
    at = [];
  }

  void walk(dom.Node node) {
    if (node is dom.Text) text.write(node.data);
    if (node is! dom.Element) return;
    final name = node.localName!;
    if (_silentTags.contains(name) || notes.containsKey(node)) return;
    if (node.attributes.containsKey('hidden')) return;
    if (name == 'br') return text.write(' ');
    if (name == 'a' && node.attributes.containsKey('href')) {
      if (noteOf(node) case final note?) return at.add((text.length, notes[note]!));
    }
    final block = _blockTags.contains(name);
    if (block) flush();
    node.nodes.forEach(walk);
    if (block) {
      flush(RegExp(r'^h[1-6]$').hasMatch(name) ? int.parse(name.substring(1)) : 0);
    }
  }

  walk(body);
  flush();
  return out;
}

/// Imports an EPUB, in the order in which it is read.
(ImportResult Function(PackInfo), About) readEpub(Uint8List bytes) {
  final archive = _open(bytes);
  Never damaged() => throw const FormatException('This is not an EPUB');
  final container = _part(archive, 'META-INF/container.xml') ?? damaged();
  final path =
      _named(XmlDocument.parse(container), 'rootfile').firstOrNull?.getAttribute('full-path') ??
      damaged();
  final book = XmlDocument.parse(_part(archive, path) ?? damaged());
  final items = {for (final i in _named(book, 'item')) i.getAttribute('id'): i};
  final blocks = <Block>[];
  for (final i in _named(book, 'itemref')) {
    final item = items[i.getAttribute('idref')];
    final href = item?.getAttribute('href');
    if (href == null || (item!.getAttribute('properties') ?? '').contains('nav')) continue;
    final name = Uri.parse(path).resolve(href).path;
    final page = _part(archive, Uri.decodeComponent(name)) ?? _part(archive, name);
    if (page != null) blocks.addAll(_blocks(html.parse(page).body));
  }
  String? about(String name) {
    final value = _named(book, name).firstOrNull?.innerText.trim();
    return value == null || value.isEmpty ? null : value;
  }

  return (
    (info) => importBlocks(blocks, info),
    {
      'title': ?about('title'),
      'author': ?about('creator'),
      'language': ?about('language'),
      'licence': ?about('rights'),
    },
  );
}

/// Imports Markdown: headings, paragraphs, lists, quotes and footnotes. What
/// stands at the top between lines of `---` describes the text.
(ImportResult Function(PackInfo), About) readMarkdown(String source) {
  var lines = const LineSplitter().convert(source.replaceAll('\uFEFF', ''));
  final about = <String, String>{};
  if (lines.firstOrNull?.trim() == '---') {
    final end = lines.indexWhere((l) => l.trim() == '---' || l.trim() == '...', 1);
    if (end > 0) {
      for (final l in lines.sublist(1, end)) {
        final m = RegExp(r'^(\w+)\s*:\s*(.+)$').firstMatch(l);
        if (m == null) continue;
        final value = m[2]!.trim().replaceAll(RegExp('^["\']|["\']\$'), '');
        switch (m[1]!.toLowerCase()) {
          case 'title':
            about['title'] = value;
          case 'author':
            about['author'] = value;
          case 'language' || 'lang':
            about['language'] = value;
          case 'licence' || 'license' || 'rights':
            about['licence'] = value;
        }
      }
      lines = lines.sublist(end + 1);
    }
  }
  final notes = <String, String>{}, texts = <(String, int)>[];
  final paragraph = <String>[];
  String? note;
  void flush([int level = 0]) {
    if (paragraph.isNotEmpty) {
      final text = paragraph.join(' ');
      note == null ? texts.add((text, level)) : notes[note] = '${notes[note] ?? ''} $text'.trim();
    }
    paragraph.clear();
  }

  for (final line in lines) {
    final text = line.trim();
    if (text.isEmpty) {
      flush();
      continue;
    }
    // Further paragraphs of a note are indented.
    if (note != null && paragraph.isEmpty && !RegExp(r'^( {4}|\t)').hasMatch(line)) note = null;
    if (RegExp(r'^\[\^([^\]]+)\]:\s*(.*)$').firstMatch(text) case final m?) {
      flush();
      note = m[1];
      paragraph.add(m[2]!);
    } else if (RegExp(r'^(#{1,6})\s+(.*?)\s*#*$').firstMatch(text) case final m?) {
      flush();
      paragraph.add(m[2]!);
      flush(m[1]!.length);
    } else if (paragraph.length == 1 && note == null && RegExp(r'^(=+|-+)$').hasMatch(text)) {
      flush(text[0] == '=' ? 1 : 2);
    } else if (RegExp(r'^([-*_] ?){3,}$|^(```|~~~)').hasMatch(text)) {
      flush();
    } else if (RegExp(r'^([-*+]|\d+[.)])\s+(.*)$').firstMatch(text) case final m?) {
      flush();
      paragraph.add(m[2]!);
    } else {
      paragraph.add(text.replaceFirst(RegExp(r'^(> ?)+'), ''));
    }
  }
  flush();
  String plain(String s) => s
      .replaceAllMapped(RegExp(r'!?\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!)
      .replaceAllMapped(RegExp(r'(\*\*|`|~~)(?=\S)(.+?)(?<=\S)\1'), (m) => m[2]!)
      .replaceAllMapped(RegExp(r'\*(?=\S)(.+?)(?<=\S)\*'), (m) => m[1]!)
      .replaceAllMapped(
        // Inside a word they are part of it.
        RegExp(r'(?<![\p{L}\d_])(__?)(?=\S)(.+?)(?<=\S)\1(?![\p{L}\d_])', unicode: true),
        (m) => m[2]!,
      )
      .replaceAllMapped(RegExp(r'\\([\\`*_{}\[\]()#+.!>-])'), (m) => m[1]!);
  final blocks = <Block>[];
  for (final (text, level) in texts) {
    final out = StringBuffer(), at = <(int, String)>[];
    var from = 0;
    for (final m in RegExp(r'\[\^([^\]]+)\]').allMatches(text)) {
      final known = notes[m[1]];
      if (known == null) continue;
      out.write(plain(text.substring(from, m.start)));
      at.add((out.length, plain(known)));
      from = m.end;
    }
    out.write(plain(text.substring(from)));
    blocks.add(Block(out.toString(), level: level, notes: at));
  }
  return ((info) => importBlocks(blocks, info), about);
}

/// One text in several languages, as tables and translation memories hold it.
/// The first language is that of the original.
class ParallelTexts {
  ParallelTexts(this.languages, this.rows);

  final List<String> languages;

  /// The reference of each row, a text for each language, and a note.
  final List<(String, List<String>, String)> rows;

  ImportResult of(int language, PackInfo info) {
    final result = ImportResult(PackBuilder(info)), pack = result.pack;
    for (final (ref, texts, note) in rows) {
      final text = texts[language].replaceAll(_spaces, ' ').trim();
      if (text.isEmpty) continue;
      final first = pack.tokenCount;
      addPassage(pack, ref, text);
      if (note.isNotEmpty && language == 0 && pack.tokenCount > first) {
        pack.annotations.add(
          Annotation('note', pack.tokenCount - 1, pack.tokenCount, {'text': note}),
        );
      }
    }
    return result;
  }
}

const _refNames = {'ref', 'id', 'n', 'nr', 'no', 'number', 'nummer', 'stelle', 'passage', 'verse'};
const _textNames = {'text', 'source', 'quelle', 'original', 'quelltext'};
const _noteNames = {'note', 'notes', 'anmerkung', 'anmerkungen', 'comment', 'kommentar'};
final _languageName = RegExp(r'^[a-z]{2,3}(-[A-Za-z0-9-]+)?$');

/// Reads a table with commas, semicolons or tabs, or a list of JSON objects
/// with one on each line. The columns are named: `ref`, `text`, `note`, and
/// languages such as `la` and `de`. [language] is that of the column `text`.
ParallelTexts readTable(String source, {String language = ''}) {
  final text = source.replaceAll('\uFEFF', '').trim();
  final List<List<String>> table;
  if (text.startsWith('{')) {
    final objects = [
      for (final (i, line) in const LineSplitter().convert(text).indexed)
        if (line.trim().isNotEmpty)
          switch (_json(line)) {
            final Map<String, Object?> o => o,
            _ => throw FormatException('Line ${i + 1} is not a JSON object'),
          },
    ];
    final names = {for (final o in objects) ...o.keys}.toList();
    table = [
      names,
      for (final o in objects) [for (final n in names) '${o[n] ?? ''}'],
    ];
  } else {
    table = parseTable(text);
  }
  if (table.isEmpty) return ParallelTexts([language], const []);
  final names = [for (final n in table.first) n.trim()];
  int? column(Set<String> of) {
    final i = names.indexWhere((n) => of.contains(n.toLowerCase()));
    return i < 0 ? null : i;
  }

  final ref = column(_refNames), own = column(_textNames), note = column(_noteNames);
  final columns = [
    if (own != null) (language, own),
    for (final (i, n) in names.indexed)
      if (i != ref && i != note && i != own && _languageName.hasMatch(n)) (n, i),
  ];
  if (columns.isEmpty) {
    if (names.length == 1) {
      return ParallelTexts(
        [language],
        [
          for (final (i, row) in table.indexed) ('${i + 1}', [row.first], ''),
        ],
      );
    }
    throw const FormatException(
      'The first line must name the columns: ref, text, note, or languages such as la and de',
    );
  }
  return ParallelTexts(
    [for (final (l, _) in columns) l],
    [
      for (final (i, row) in table.skip(1).indexed)
        (
          switch (ref == null || ref >= row.length ? '' : row[ref].trim()) {
            '' => '${i + 1}',
            final r => r.replaceAll(_spaces, '_'),
          },
          [for (final (_, c) in columns) c < row.length ? row[c] : ''],
          note == null || note >= row.length ? '' : row[note].trim(),
        ),
    ],
  );
}

Object? _json(String line) {
  try {
    return jsonDecode(line);
  } on FormatException {
    return null;
  }
}

/// The cells of a table with commas, semicolons or tabs, whichever the first
/// line has most of.
List<List<String>> parseTable(String text) {
  final head = text.split('\n').first;
  final mark = [
    '\t',
    ';',
    ',',
  ].reduce((a, b) => b.allMatches(head).length > a.allMatches(head).length ? b : a);
  final rows = <List<String>>[];
  var row = <String>[], quoted = false;
  final cell = StringBuffer();
  void endCell() {
    row.add(cell.toString());
    cell.clear();
  }

  void endRow() {
    endCell();
    if (row.any((c) => c.trim().isNotEmpty)) rows.add(row);
    row = [];
  }

  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"' && cell.isEmpty) {
      quoted = true;
    } else if (c == mark) {
      endCell();
    } else if (c == '\n') {
      endRow();
    } else if (c != '\r') {
      cell.write(c);
    }
  }
  endRow();
  return rows;
}

/// Reads a translation memory (TMX).
ParallelTexts readTmx(String source) {
  final document = XmlDocument.parse(source);
  final first = _named(document, 'header').firstOrNull?.getAttribute('srclang')?.toLowerCase();
  final languages = <String>{if (first != null && first != '*all*') first};
  final units = <(String, Map<String, String>, String)>[];
  final ids = <String>{};
  for (final (i, unit) in _named(document, 'tu').indexed) {
    final texts = <String, String>{};
    for (final v in unit.childElements.where((e) => e.localName == 'tuv')) {
      final language = _attribute(v, 'lang')?.toLowerCase();
      final segment = _named(v, 'seg').firstOrNull;
      if (language == null || segment == null) continue;
      texts[language] = segment.innerText;
      languages.add(language);
    }
    final id = unit.getAttribute('tuid')?.trim().replaceAll(_spaces, '_') ?? '';
    final note = unit.childElements.where((e) => e.localName == 'note').firstOrNull;
    units.add((
      id.isNotEmpty && ids.add(id) ? id : '${i + 1}',
      texts,
      note?.innerText.trim() ?? '',
    ));
  }
  final all = languages.toList();
  return ParallelTexts(all, [
    for (final (ref, texts, note) in units) (ref, [for (final l in all) texts[l] ?? ''], note),
  ]);
}
