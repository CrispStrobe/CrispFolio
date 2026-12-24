import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Formats a text can be written in, with their names and file endings.
const exportFormats = {
  'docx': ('Word document', 'docx'),
  'html': ('Web page', 'html'),
  'markdown': ('Markdown', 'md'),
  'text': ('Plain text', 'txt'),
  'csv': ('Table (CSV)', 'csv'),
  'jsonl': ('JSON lines', 'jsonl'),
  'tmx': ('Translation memory (TMX)', 'tmx'),
  'tei': ('TEI XML (dictionaries: TEI Lex-0)', 'xml'),
};

/// A stretch of text, and the note that stands after it.
typedef _Piece = ({String text, String? note});

/// A passage with its counterparts in the other texts.
typedef _Row = ({String ref, bool head, List<_Piece> pieces, List<String> others});

/// Writes [passages] of [pack], or all, together with their counterparts in
/// the texts [beside]. Editions, licences and credits always go with them.
Uint8List exportText(
  Pack pack,
  String format, {
  List<Pack> beside = const [],
  Iterable<int>? passages,
}) {
  final rows = <_Row>[
    for (final p in passages ?? Iterable<int>.generate(pack.passageCount))
      if (pack.end(p) > pack.start(p) || pack.lead(p).trim().isNotEmpty)
        (
          ref: pack.refs[p],
          head: pack
              .annotationsOf(p)
              .any((a) => a.type == 'head' && a.end == pack.end(p) && a.end > a.start),
          pieces: _pieces(pack, p),
          others: [
            for (final other in beside)
              alongside(pack, p, other).map(other.passageText).join(' ').trim(),
          ],
        ),
  ];
  final texts = [pack, ...beside];
  if (format == 'tei' && pack.info.references == 'lexicon') {
    return utf8.encode(_lex0(pack, passages ?? Iterable<int>.generate(pack.passageCount)));
  }
  return switch (format) {
    'docx' => _docx(texts, rows),
    'html' => utf8.encode(_html(texts, rows)),
    'markdown' => utf8.encode(_markdown(texts, rows)),
    'text' => utf8.encode(_plain(texts, rows)),
    // Spreadsheets need the mark at the beginning to see that it is UTF-8.
    'csv' => utf8.encode('\uFEFF${_csv(texts, rows)}'),
    'jsonl' => utf8.encode(_jsonl(texts, rows)),
    'tmx' => utf8.encode(_tmx(texts, rows)),
    'tei' => utf8.encode(_tei(texts, rows)),
    _ => throw UserError('Unknown format "$format". There are ${exportFormats.keys.join(', ')}'),
  };
}

List<_Piece> _pieces(Pack pack, int passage) {
  final start = pack.start(passage), end = pack.end(passage);
  final notes = [
    for (final a in pack.annotationsOf(passage))
      if (a.type == 'note' && (a.data['text'] ?? '').isNotEmpty) a,
  ];
  final out = <_Piece>[];
  final text = pack.layer('text')!, after = pack.layer('after')!;
  final part = StringBuffer(pack.lead(passage));
  for (var t = start; t < end; t++) {
    part.write(text.value(t));
    final here = [
      for (final n in notes)
        if ((n.end > n.start ? n.end : n.start.clamp(start + 1, end)) == t + 1) n.data['text']!,
    ];
    final gap = after.value(t);
    if (here.isEmpty) {
      part.write(gap);
      continue;
    }
    // The sign of a note stands after the punctuation.
    final space = gap.indexOf(RegExp(r'\s'));
    part.write(space < 0 ? gap : gap.substring(0, space));
    out.add((text: part.toString(), note: here.join(' ')));
    part
      ..clear()
      ..write(space < 0 ? '' : gap.substring(space));
  }
  out.add((text: part.toString().trimRight(), note: null));
  return out;
}

String _text(_Row r) => r.pieces.map((p) => p.text).join().trim();

/// Titles, editions, licences and credits.
List<String> _credits(List<Pack> texts) => [
  for (final (i, t) in texts.indexed) ...[
    [
      '${t.info.title}${t.info.author == null ? '' : ', ${t.info.author}'}',
      ?t.info.edition,
      t.info.attribution,
      if (t.info.licence.id != 'LicenseRef-Unknown') 'Licence: ${t.info.licence.name}',
    ].join('. '),
    if (i > 0) ...t.info.notes,
  ],
];

String _shown(_Row r, PackInfo info) => displayRef(r.ref, info.references);

const _escape = HtmlEscape(HtmlEscapeMode.element);
String _x(String s) => _escape.convert(s);
String _attribute(String s) => const HtmlEscape(HtmlEscapeMode.attribute).convert(s);

String _plain(List<Pack> texts, List<_Row> rows) => [
  for (final r in rows) ...[
    [_text(r), ...r.others].where((t) => t.isNotEmpty).join('\n'),
    '',
  ],
  '* * *',
  '',
  ..._credits(texts),
  '',
].join('\n');

String _markdown(List<Pack> texts, List<_Row> rows) {
  final notes = <String>[], out = <String>[];
  String safe(String s) => s.replaceAllMapped(RegExp(r'[\\*_`\[\]]'), (m) => '\\${m[0]}');
  final info = texts.first.info;
  out.addAll(['---', 'title: ${info.title}']);
  if (info.author != null) out.add('author: ${info.author}');
  out.addAll(['language: ${info.language}', 'licence: ${info.licence.id}', '---', '']);
  for (final r in rows) {
    final text = [
      for (final p in r.pieces) ...[
        safe(p.text),
        if (p.note case final note?) '[^${(notes..add(note)).length}]',
      ],
    ].join().trim();
    out.addAll(['${r.head ? '## ' : ''}$text', '']);
    for (final o in r.others) {
      if (o.isNotEmpty) out.addAll(['> ${safe(o)}', '']);
    }
  }
  for (final (i, n) in notes.indexed) {
    out.addAll(['[^${i + 1}]: ${safe(n)}', '']);
  }
  out.addAll([
    '---',
    '',
    for (final c in _credits(texts)) ...[safe(c), ''],
  ]);
  return out.join('\n');
}

String _html(List<Pack> texts, List<_Row> rows) {
  final info = texts.first.info, notes = <String>[];
  String cell(String tag, PackInfo i, String content) =>
      '<$tag lang="${_attribute(i.language)}"${i.rightToLeft ? ' dir="rtl"' : ''}>$content</$tag>';
  final out = StringBuffer(
    '<!DOCTYPE html>\n<html lang="${_attribute(info.language)}"><head><meta charset="utf-8">'
    '<title>${_x(info.title)}</title>'
    '${info.author == null ? '' : '<meta name="author" content="${_attribute(info.author!)}">'}'
    '<style>body{max-width:${texts.length > 1 ? 70 : 40}em;margin:2em auto;padding:0 1em;'
    'font:1.05em/1.6 Georgia,serif}td{vertical-align:top;padding:.3em .8em}td:first-child,small'
    '{color:#666;font-size:.8em}</style></head><body>\n<h1>${_x(info.title)}</h1>\n',
  );
  final table = texts.length > 1;
  if (table) out.write('<table>\n');
  for (final r in rows) {
    final text = [
      for (final p in r.pieces) ...[
        _x(p.text),
        if (p.note case final note?)
          '<sup><a href="#n${(notes..add(note)).length}">${notes.length}</a></sup>',
      ],
    ].join().trim();
    if (table) {
      out.write('<tr><td>${_x(_shown(r, info))}</td>${cell('td', info, text)}');
      for (final (i, o) in r.others.indexed) {
        out.write(cell('td', texts[i + 1].info, _x(o)));
      }
      out.write('</tr>\n');
    } else {
      out.write('${cell(r.head ? 'h2' : 'p', info, text)}\n');
    }
  }
  if (table) out.write('</table>\n');
  if (notes.isNotEmpty) {
    out.write('<ol>\n');
    for (final (i, n) in notes.indexed) {
      out.write('<li id="n${i + 1}">${_x(n)}</li>\n');
    }
    out.write('</ol>\n');
  }
  out.write('<footer>\n');
  for (final c in _credits(texts)) {
    out.write('<p><small>${_x(c)}</small></p>\n');
  }
  out.write('</footer>\n</body></html>\n');
  return out.toString();
}

/// Names of columns: the languages, or the ids where two are alike.
List<String> _columns(List<Pack> texts) {
  final languages = [for (final t in texts) t.info.language];
  return languages.toSet().length == languages.length
      ? languages
      : [for (final t in texts) t.info.id];
}

String _csv(List<Pack> texts, List<_Row> rows) {
  String cell(String s) {
    // A spreadsheet would take these for a formula.
    final safe = RegExp('^[=+@]').hasMatch(s) ? ' $s' : s;
    return RegExp('[",\n;]').hasMatch(safe) ? '"${safe.replaceAll('"', '""')}"' : safe;
  }

  return [
    ['ref', ..._columns(texts), 'note'].join(','),
    for (final r in rows)
      [
        r.ref,
        _text(r),
        ...r.others,
        [for (final p in r.pieces) ?p.note].join(' | '),
      ].map(cell).join(','),
    '',
  ].join('\r\n');
}

String _jsonl(List<Pack> texts, List<_Row> rows) {
  final names = _columns(texts);
  return [
    for (final r in rows)
      jsonEncode({
        'ref': r.ref,
        names.first: _text(r),
        for (final (i, o) in r.others.indexed) names[i + 1]: o,
        if (r.pieces.any((p) => p.note != null))
          'note': [for (final p in r.pieces) ?p.note].join(' | '),
      }),
    '',
  ].join('\n');
}

String _tmx(List<Pack> texts, List<_Row> rows) {
  if (texts.length < 2) throw UserError('A translation memory needs a translation beside the text');
  String segment(PackInfo i, String text) =>
      text.isEmpty ? '' : '<tuv xml:lang="${_attribute(i.language)}"><seg>${_x(text)}</seg></tuv>';
  return [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<tmx version="1.4"><header creationtool="CrispFolio" creationtoolversion="1" '
        'segtype="paragraph" o-tmf="folio" adminlang="en" datatype="plaintext" '
        'srclang="${_attribute(texts.first.info.language)}">',
    for (final c in _credits(texts)) '<note>${_x(c)}</note>',
    '</header><body>',
    for (final r in rows)
      if (r.others.any((o) => o.isNotEmpty))
        '<tu tuid="${_attribute(r.ref)}">${segment(texts.first.info, _text(r))}'
            '${[for (final (i, o) in r.others.indexed) segment(texts[i + 1].info, o)].join()}</tu>',
    '</body></tmx>',
    '',
  ].join('\n');
}

List<String> _teiHead(List<Pack> texts, {String type = ''}) {
  final info = texts.first.info;
  return [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<TEI xmlns="http://www.tei-c.org/ns/1.0"$type><teiHeader><fileDesc>',
    '<titleStmt><title>${_x(info.title)}</title>'
        '${info.author == null ? '' : '<author>${_x(info.author!)}</author>'}</titleStmt>',
    '<publicationStmt><availability><licence>${_x(info.licence.id)}</licence></availability>'
        '</publicationStmt>',
    '<sourceDesc>${[for (final c in _credits(texts)) '<p>${_x(c)}</p>'].join()}</sourceDesc>',
    '</fileDesc><profileDesc><langUsage><language ident="${_attribute(info.language)}"/></langUsage>'
        '</profileDesc></teiHeader>',
  ];
}

/// A dictionary as TEI Lex-0. Numbered lines are the meanings; what stands
/// above them describes the word.
String _lex0(Pack pack, Iterable<int> passages) {
  final info = pack.info, language = _attribute(info.language), text = pack.layer('text')!;
  final out = _teiHead([pack], type: ' type="lex-0"')..add('<text><body>');
  for (final p in passages) {
    final start = pack.start(p), end = pack.end(p);
    if (start == end) continue;
    final id = 'e${p + 1}';
    final lines = pack.text(start + 1, end).split('\n').map((l) => l.trim());
    final senses = <StringBuffer>[], above = <String>[], below = <String>[];
    final number = RegExp(r'^(\d+)[.)] (.+)$');
    for (final l in lines.where((l) => l.isNotEmpty)) {
      if (number.firstMatch(l) case final m?) {
        final n = senses.length + 1;
        senses.add(StringBuffer('<sense xml:id="$id.s$n" n="${m[1]}"><def>${_x(m[2]!)}</def>'));
      } else if (RegExp('^(Etymology|Herkunft): ').hasMatch(l)) {
        below.add('<etym>${_x(l.substring(l.indexOf(' ') + 1))}</etym>');
      } else if (senses.isEmpty) {
        above.add(l);
      } else if (_afterMeanings.hasMatch(l)) {
        below.add('<note>${_x(l)}</note>');
      } else {
        senses.last.write('<note>${_x(l)}</note>');
      }
    }
    out.add(
      '<entry xml:id="$id" xml:lang="$language" n="${_attribute(pack.refs[p])}">'
      '<form type="lemma"><orth>${_x(text.value(start))}</orth></form>'
      '${senses.isEmpty
          ? above.isEmpty
                ? ''
                : '<sense xml:id="$id.s1">${above.map((l) => '<def>${_x(l)}</def>').join()}</sense>'
          : above.map((l) => '<note type="grammar">${_x(l)}</note>').join()}'
      '${senses.map((s) => '$s</sense>').join()}${below.join()}</entry>',
    );
  }
  return (out..addAll(['</body></text>', '</TEI>', ''])).join('\n');
}

/// The lists that Wiktionary puts below all meanings.
final _afterMeanings = RegExp(
  '^(Synonyms|Opposites|Wider terms|Narrower terms|Related terms|Derived|Synonyme|Gegenwörter|'
  'Oberbegriffe|Unterbegriffe|Sinnverwandte Wörter|Redewendungen): ',
);

String _tei(List<Pack> texts, List<_Row> rows) {
  String body(int text) => [
    for (final r in rows)
      if (text == 0)
        '<ab n="${_attribute(r.ref)}">${[
          for (final p in r.pieces) ...[_x(p.text), if (p.note case final n?) '<note>${_x(n)}</note>'],
        ].join().trim()}</ab>'
      else if (r.others[text - 1].isNotEmpty)
        '<ab n="${_attribute(r.ref)}">${_x(r.others[text - 1])}</ab>',
  ].join('\n');
  String one(int i) =>
      '<text xml:lang="${_attribute(texts[i].info.language)}"'
      '${texts.length > 1 ? ' n="${_attribute(texts[i].info.id)}"' : ''}><body>\n${body(i)}\n</body></text>';
  return [
    ..._teiHead(texts),
    if (texts.length == 1)
      one(0)
    else
      '<text><group>\n${[for (var i = 0; i < texts.length; i++) one(i)].join('\n')}\n</group></text>',
    '</TEI>',
    '',
  ].join('\n');
}

const _w = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"';
const _xml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';

/// Characters that XML does not allow would make the document unreadable.
String _run(String text, {bool right = false, String properties = ''}) =>
    '<w:r><w:rPr>$properties${right ? '<w:rtl/>' : ''}</w:rPr><w:t xml:space="preserve">'
    '${_x(text.replaceAll(RegExp('[\x00-\x08\x0B\x0C\x0E-\x1F]'), ''))}</w:t></w:r>';

Uint8List _docx(List<Pack> texts, List<_Row> rows) {
  final info = texts.first.info, notes = <String>[];
  String paragraph(String runs, {String? style, bool right = false}) =>
      '<w:p><w:pPr>${style == null ? '' : '<w:pStyle w:val="$style"/>'}'
      '${right ? '<w:bidi/>' : ''}</w:pPr>$runs</w:p>';
  String main(_Row r) => [
    for (final p in r.pieces) ...[
      if (p.text.isNotEmpty) _run(p.text, right: info.rightToLeft),
      if (p.note case final note?)
        '<w:r><w:rPr><w:vertAlign w:val="superscript"/></w:rPr>'
            '<w:footnoteReference w:id="${(notes..add(note)).length}"/></w:r>',
    ],
  ].join();
  final body = StringBuffer(paragraph(_run(info.title), style: 'Title'));
  if (texts.length == 1) {
    final numbered = info.references != 'plain';
    for (final r in rows) {
      final number = numbered && !r.head
          ? _run('${_shown(r, info)} ', properties: '<w:vertAlign w:val="superscript"/>')
          : '';
      body.write(
        paragraph('$number${main(r)}', style: r.head ? 'Heading1' : null, right: info.rightToLeft),
      );
    }
  } else {
    final width = 8800 ~/ texts.length;
    String cell(int w, String p) =>
        '<w:tc><w:tcPr><w:tcW w:w="$w" w:type="dxa"/></w:tcPr>$p</w:tc>';
    body.write(
      '<w:tbl><w:tblPr><w:tblW w:w="9900" w:type="dxa"/><w:tblLayout w:type="fixed"/></w:tblPr>'
      '<w:tblGrid><w:gridCol w:w="1100"/>${'<w:gridCol w:w="$width"/>' * texts.length}</w:tblGrid>',
    );
    for (final r in rows) {
      body.write(
        '<w:tr>${cell(1100, paragraph(_run(_shown(r, info), properties: '<w:sz w:val="16"/>')))}'
        '${cell(width, paragraph(main(r), right: info.rightToLeft))}',
      );
      for (final (i, o) in r.others.indexed) {
        final right = texts[i + 1].info.rightToLeft;
        body.write(cell(width, paragraph(o.isEmpty ? '' : _run(o, right: right), right: right)));
      }
      body.write('</w:tr>');
    }
    body.write('</w:tbl>');
  }
  body.write(paragraph(''));
  for (final c in _credits(texts)) {
    body.write(paragraph(_run(c, properties: '<w:sz w:val="16"/>')));
  }

  const office = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  const package = 'http://schemas.openxmlformats.org/package/2006';
  const type = 'application/vnd.openxmlformats-officedocument.wordprocessingml';
  String style(String id, String name, int size, {String more = ''}) =>
      '<w:style w:type="paragraph" w:styleId="$id"><w:name w:val="$name"/>'
      '<w:pPr><w:keepNext/><w:spacing w:before="240" w:after="120"/>$more</w:pPr>'
      '<w:rPr><w:b/><w:sz w:val="$size"/></w:rPr></w:style>';
  final parts = {
    '[Content_Types].xml':
        '<Types xmlns="$package/content-types"><Default Extension="rels" '
        'ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/word/document.xml" ContentType="$type.document.main+xml"/>'
        '<Override PartName="/word/styles.xml" ContentType="$type.styles+xml"/>'
        '<Override PartName="/word/footnotes.xml" ContentType="$type.footnotes+xml"/>'
        '<Override PartName="/docProps/core.xml" '
        'ContentType="application/vnd.openxmlformats-package.core-properties+xml"/></Types>',
    '_rels/.rels':
        '<Relationships xmlns="$package/relationships"><Relationship Id="r1" '
        'Type="$office/officeDocument" Target="word/document.xml"/><Relationship Id="r2" '
        'Type="$package/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        '</Relationships>',
    'docProps/core.xml':
        '<cp:coreProperties xmlns:cp="$package/metadata/core-properties" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>${_x(info.title)}</dc:title>'
        '<dc:language>${_x(info.language)}</dc:language></cp:coreProperties>',
    'word/_rels/document.xml.rels':
        '<Relationships xmlns="$package/relationships"><Relationship Id="r1" '
        'Type="$office/styles" Target="styles.xml"/><Relationship Id="r2" '
        'Type="$office/footnotes" Target="footnotes.xml"/></Relationships>',
    'word/styles.xml':
        '<w:styles $_w><w:style w:type="paragraph" w:default="1" w:styleId="Normal">'
        '<w:name w:val="Normal"/><w:pPr><w:spacing w:after="120"/></w:pPr>'
        '<w:rPr><w:sz w:val="22"/></w:rPr></w:style>'
        '${style('Title', 'Title', 36)}${style('Heading1', 'heading 1', 26)}</w:styles>',
    'word/footnotes.xml':
        '<w:footnotes $_w><w:footnote w:type="separator" w:id="-1"><w:p><w:r><w:separator/></w:r>'
        '</w:p></w:footnote><w:footnote w:type="continuationSeparator" w:id="0"><w:p><w:r>'
        '<w:continuationSeparator/></w:r></w:p></w:footnote>${[for (final (i, n) in notes.indexed) '<w:footnote w:id="${i + 1}"><w:p><w:r><w:rPr>'
              '<w:vertAlign w:val="superscript"/></w:rPr><w:footnoteRef/></w:r>${_run(' $n')}</w:p>'
              '</w:footnote>'].join()}</w:footnotes>',
    'word/document.xml':
        '<w:document $_w><w:body>$body<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
        '<w:pgMar w:top="1000" w:right="1000" w:bottom="1000" w:left="1000" w:header="500" '
        'w:footer="500" w:gutter="0"/></w:sectPr></w:body></w:document>',
  };
  final archive = Archive();
  parts.forEach((name, content) => archive.addFile(ArchiveFile.string(name, '$_xml$content')));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}
