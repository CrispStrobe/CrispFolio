import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports a text in OpenITI mARkdown. Headings count as levels, so `2.3` is
/// the third paragraph of the second section, `2.h` its heading.
ImportResult importOpenIti(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final lines = source.split(RegExp(r'\r?\n'));
  if (!lines.first.contains('OpenITI')) {
    throw const FormatException('No OpenITI magic value in the first line');
  }
  final end = lines.indexWhere((l) => l.startsWith('#META#Header#End#'));
  final blocks = <String>[];
  for (final line in lines.skip(end + 1)) {
    if (line.startsWith('~~')) {
      if (blocks.isEmpty) blocks.add('# ');
      blocks.last += ' ${line.substring(2)}';
    } else if (line.trim().isNotEmpty) {
      blocks.add(line);
    }
  }
  final path = <int>[];
  var paragraph = 0;
  var pageStart = 0; // first token of the page whose marker is still to come
  for (final block in blocks) {
    final heading = RegExp(r'^### (\|+)\s*').firstMatch(block);
    var body = block;
    String ref;
    if (heading != null) {
      final level = heading[1]!.length;
      while (path.length < level) {
        path.add(0);
      }
      path.length = level;
      path[level - 1]++;
      paragraph = 0;
      // OpenITI marks automatically identified headings in some editions.
      body = block.substring(heading.end).replaceFirst(RegExp(r'^AUTO\s+'), '');
      ref = [...path, 'h'].join('.');
    } else {
      if (block.startsWith('### ')) {
        result.warn('structural tag ${block.split(' ')[1]} read as text');
      }
      body = block.replaceFirst(RegExp(r'^#+\s*'), '');
      ref = '';
    }
    // `Page...` closes a page, so its text begins at the previous marker.
    final text = StringBuffer();
    final pages = <({int at, String n})>[];
    var from = 0;
    body = body.replaceAll(RegExp(r'\bms[A-Z]?\d+\b'), '').replaceAll('%~%', ' / ');
    for (final m in RegExp(r'PageV(\d+)P(\d+)').allMatches(body)) {
      text.write(body.substring(from, m.start));
      pages.add((at: text.length, n: '${int.parse(m[1]!)}:${int.parse(m[2]!)}'));
      from = m.end;
    }
    text.write(body.substring(from));
    final clean = text.toString();
    if (clean.trim().isEmpty) {
      for (final p in pages) {
        result.pack.annotations.add(Annotation('page', pageStart, pageStart, {'n': p.n}));
        pageStart = result.pack.tokenCount;
      }
      continue;
    }
    if (heading == null) ref = [...path, ++paragraph].join('.');
    final first = result.pack.tokenCount;
    final at = addPassage(
      result.pack,
      ref,
      clean.trimRight(),
      marks: [for (final p in pages) p.at],
    );
    if (heading != null) {
      result.pack.annotations.add(Annotation('head', first, result.pack.tokenCount));
    }
    for (var i = 0; i < pages.length; i++) {
      result.pack.annotations.add(Annotation('page', pageStart, pageStart, {'n': pages[i].n}));
      pageStart = at[i];
    }
  }
  return result;
}

/// Imports one book of a poem from ganjoor-data. [sections] are the poem files
/// in the order of the book's `_cat.json`. Couplets are counted through the
/// whole book, as readers cite them: [book]`.1`, [book]`.2`.
ImportResult importGanjoor(Iterable<Map<String, Object?>> sections, PackInfo info, {String? book}) {
  final result = ImportResult(PackBuilder(info));
  var couplet = 0;
  for (final section in sections) {
    final first = result.pack.tokenCount;
    final lines = <int, List<String>>{};
    for (final v in (section['Verses'] as List<Object?>).cast<Map<String, Object?>>()) {
      final position = v['Position'] as String;
      if (position != 'Right' && position != 'Left') result.warn('verse position $position');
      lines.putIfAbsent(v['CoupletIndex'] as int, () => []).add((v['Text'] as String).trim());
    }
    for (final i in lines.keys.toList()..sort()) {
      addPassage(result.pack, [?book, ++couplet].join('.'), lines[i]!.join(' / '));
    }
    result.pack.annotations.add(
      Annotation('head', first, first, {'text': section['Title'] as String}),
    );
  }
  return result;
}
