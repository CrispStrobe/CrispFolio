import 'dart:math';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'documents.dart';

/// Whether [archive] is a file of Excel or LibreOffice with tables.
bool isSpreadsheet(Archive archive) =>
    archive.findFile('xl/workbook.xml') != null ||
    (partOf(archive, 'mimetype')?.startsWith('application/vnd.oasis.opendocument.spreadsheet') ??
        false);

/// The first sheet of a file from Excel (`.xlsx`) or LibreOffice (`.ods`) that has anything in it, as a table
/// with tabs that [parseTable] reads. The others are left out.
String spreadsheetText(List<int> bytes) {
  final archive = openArchive(bytes);
  final rows = archive.findFile('xl/workbook.xml') != null
      ? _excel(archive)
      : _openDocument(archive);
  // Every cell is in quotes, so that signs and lines within it divide nothing.
  return [
    for (final row in rows) [for (final c in row) '"${c.replaceAll('"', '""')}"'].join('\t'),
  ].join('\n');
}

const _error = 'This spreadsheet is damaged';

/// More cells than anybody writes. A file can claim to have millions of empty ones.
const _widest = 5000, _longest = 200000;

List<List<String>> _excel(Archive archive) {
  XmlDocument? part(String name) => switch (partOf(archive, name)) {
    null => null,
    final text => parseXml(text, _error),
  };
  // Pronunciations of Japanese words stand beside them.
  String written(XmlElement e) => [
    for (final t in elementsNamed(e, 't'))
      if (!t.ancestorElements.any((a) => a.localName == 'rPh')) t.innerText,
  ].join();
  final shared = switch (part('xl/sharedStrings.xml')) {
    null => const <String>[],
    final d => [for (final s in elementsNamed(d, 'si')) written(s)],
  };
  final files = {
    if (part('xl/_rels/workbook.xml.rels') case final d?)
      for (final r in elementsNamed(d, 'Relationship'))
        r.getAttribute('Id'): r.getAttribute('Target') ?? '',
  };
  for (final sheet in elementsNamed(part('xl/workbook.xml')!, 'sheet')) {
    final target = files[attributeOf(sheet, 'id')];
    if (target == null) continue;
    final document = part(target.startsWith('/') ? target.substring(1) : 'xl/$target');
    if (document == null) continue;
    final rows = <List<String>>[];
    for (final row in elementsNamed(document, 'row')) {
      final cells = <String>[];
      for (final c in row.childElements.where((e) => e.localName == 'c')) {
        // `AB12` is column 28. Empty cells are not there.
        final at = _column(c.getAttribute('r')) ?? cells.length;
        while (cells.length < min(at, _widest)) {
          cells.add('');
        }
        final value = elementsNamed(c, 'v').firstOrNull?.innerText ?? '';
        cells.add(switch (c.getAttribute('t')) {
          's' => shared.elementAtOrNull(max(int.tryParse(value) ?? 0, 0)) ?? '',
          'inlineStr' => written(c),
          _ => value,
        });
      }
      rows.add(cells);
    }
    if (_trimmed(rows) case final table when table.isNotEmpty) return table;
  }
  return const [];
}

int? _column(String? place) {
  final letters = RegExp('^[A-Z]{1,3}').firstMatch(place ?? '')?[0];
  if (letters == null) return null;
  return letters.codeUnits.fold(0, (n, c) => n * 26 + c - 64) - 1;
}

List<List<String>> _openDocument(Archive archive) {
  final document = parseXml(
    partOf(archive, 'content.xml') ?? (throw const FormatException(_error)),
    _error,
  );
  int times(XmlElement e, String name) => max(int.tryParse(attributeOf(e, name) ?? '') ?? 1, 1);
  String written(XmlNode node) => switch (node) {
    XmlElement(localName: 'annotation') => '',
    XmlElement(localName: 's') => ' ' * min(times(node, 'c'), 100),
    XmlElement(localName: 'tab') => '\t',
    XmlElement(localName: 'line-break') => '\n',
    XmlElement() => node.children.map(written).join(),
    _ => node.value ?? '',
  };
  for (final sheet in elementsNamed(document, 'table')) {
    final rows = <List<String>>[];
    for (final row in elementsNamed(sheet, 'table-row')) {
      final cells = <String>[];
      for (final c in row.childElements) {
        if (!const {'table-cell', 'covered-table-cell'}.contains(c.localName)) continue;
        final text = [
          for (final p in c.childElements)
            if (p.localName == 'p') written(p),
        ].join('\n');
        for (var n = times(c, 'number-columns-repeated'); n > 0 && cells.length < _widest; n--) {
          cells.add(text);
        }
      }
      for (var n = times(row, 'number-rows-repeated'); n > 0 && rows.length < _longest; n--) {
        rows.add(cells);
        // The rest of the sheet is one empty row that is there a million times.
        if (cells.every((c) => c.trim().isEmpty)) break;
      }
    }
    if (_trimmed(rows) case final table when table.isNotEmpty) return table;
  }
  return const [];
}

/// Without the empty rows and the empty cells at the ends.
List<List<String>> _trimmed(List<List<String>> rows) {
  final width = rows.fold(0, (n, r) => max(n, r.lastIndexWhere((c) => c.trim().isNotEmpty) + 1));
  return [
    for (final r in rows)
      if (r.any((c) => c.trim().isNotEmpty))
        [...r.take(width), for (var i = r.length; i < width; i++) ''],
  ];
}
