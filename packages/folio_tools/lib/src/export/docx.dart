part of '../export.dart';

const _w = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"';
const _xml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';

final _xmlControl = RegExp('[\x00-\x08\x0B\x0C\x0E-\x1F]');

/// Characters that XML does not allow would make the document unreadable.
String _run(String text, {bool right = false, String properties = ''}) =>
    '<w:r><w:rPr>$properties${right ? '<w:rtl/>' : ''}</w:rPr><w:t xml:space="preserve">'
    '${_x(text.replaceAll(_xmlControl, ''))}</w:t></w:r>';

/// A line of words, each with what stands below it. With [original], the second
/// row has the words of the original, which are read from the right if it is true.
String _wordTable(List<List<String>> words, {required bool right, bool? original}) {
  final used = [
    for (var k = 0; k < words.first.length; k++)
      if (words.any((w) => w[k].isNotEmpty)) k,
  ];
  String cell(String text, int row) =>
      '<w:tc><w:tcPr><w:tcW w:w="0" w:type="auto"/><w:noWrap/></w:tcPr><w:p><w:pPr>'
      '<w:spacing w:after="0"/>${!right
          ? ''
          : row == 0
          ? '<w:bidi/>'
          : '<w:jc w:val="right"/>'}</w:pPr>'
      '${_run(text, right: row == 0 ? right : row == 1 && (original ?? false), properties: row == 0 || row == 1 && original != null ? '' : '<w:sz w:val="17"/><w:szCs w:val="17"/>')}'
      '</w:p></w:tc>';
  return '<w:tbl><w:tblPr>${right ? '<w:bidiVisual/>' : ''}<w:tblW w:w="0" w:type="auto"/></w:tblPr>'
      '<w:tblGrid>${'<w:gridCol/>' * words.length}</w:tblGrid>'
      '${[for (final k in used) '<w:tr>${words.map((w) => cell(w[k], k)).join()}</w:tr>'].join()}</w:tbl>';
}

Uint8List _docx(
  List<Pack> texts,
  List<_Row> rows,
  List<String> credits,
  ExportLayout layout, {
  bool reverse = false,
}) {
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
  final numbers = _numbers(rows, info);
  const small = '<w:sz w:val="16"/>';
  if (layout == ExportLayout.words || texts.length > 1 && layout == ExportLayout.lines) {
    for (final (i, r) in rows.indexed) {
      if (r.words.isNotEmpty) {
        if (numbers[i].isNotEmpty) body.write(paragraph(_run(numbers[i], properties: small)));
        for (final line in wordLines(r.words, width: 80)) {
          body.write(
            _wordTable(
              line,
              right: info.rightToLeft,
              original: reverse ? texts[1].info.rightToLeft : null,
            ),
          );
          // Tables that touch become one.
          body.write(paragraph(_run('', properties: small)));
        }
      } else if (r.pieces.isNotEmpty) {
        final number = numbers[i].isEmpty
            ? ''
            : _run('${numbers[i]} ', properties: '<w:vertAlign w:val="superscript"/>');
        body.write(
          paragraph(
            '$number${main(r)}',
            style: r.head ? 'Heading1' : null,
            right: info.rightToLeft,
          ),
        );
      }
      for (final (k, o) in r.others.indexed) {
        final right = texts[k + 1].info.rightToLeft;
        if (o.isNotEmpty) {
          body.write(
            paragraph(
              _run(o, right: right),
              style: 'Translation',
              right: right,
            ),
          );
        }
      }
    }
  } else if (texts.length == 1) {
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
    for (final (i, r) in rows.indexed) {
      body.write(
        '<w:tr>${cell(1100, paragraph(_run(numbers[i], properties: small)))}'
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
  for (final c in credits) {
    body.write(paragraph(_run(c, properties: '<w:sz w:val="16"/>')));
  }

  const office = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  const package = 'http://schemas.openxmlformats.org/package/2006';
  const type = 'application/vnd.openxmlformats-officedocument.wordprocessingml';
  String style(String id, String name, int size, {String more = ''}) =>
      '<w:style w:type="paragraph" w:styleId="$id"><w:name w:val="$name"/>'
      '<w:pPr><w:keepNext/><w:spacing w:before="240" w:after="120"/>$more</w:pPr>'
      '<w:rPr><w:b/><w:sz w:val="$size"/></w:rPr></w:style>';
  const translation =
      '<w:style w:type="paragraph" w:styleId="Translation"><w:name w:val="Translation"/>'
      '<w:basedOn w:val="Normal"/><w:pPr><w:ind w:left="400"/></w:pPr>'
      '<w:rPr><w:color w:val="555555"/></w:rPr></w:style>';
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
        '${style('Title', 'Title', 36)}${style('Heading1', 'heading 1', 26)}$translation</w:styles>',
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
