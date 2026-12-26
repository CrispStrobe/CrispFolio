import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/io.dart';

/// Restart at each chapter so a partial window cannot span a chapter break.
Iterable<String> windows(Iterable<List<String>> chapters, int width) sync* {
  if (width <= 0) throw ArgumentError.value(width, 'width');
  for (final words in chapters) {
    for (var i = 0; i + width <= words.length; i += width) {
      yield words.getRange(i, i + width).join(' ');
    }
  }
}

Iterable<Map<String, Object>> screen(Pack pack, String book) sync* {
  final language = pack.info.language;
  if (language != 'la' && language != 'grc') throw ArgumentError.value(language);
  final chapters = <String, List<String>>{};
  final text = pack.layer('text')!;
  final letter = RegExp(r'\p{L}', unicode: true);
  for (var p = 0; p < pack.passageCount; p++) {
    final parts = pack.refs[p].split('.');
    if (parts.length < 3 || parts.first != book) continue;
    final words = chapters[parts[1]] ??= [];
    for (var t = pack.start(p); t < pack.end(p); t++) {
      final token = text.value(t);
      if (letter.hasMatch(token)) words.add(token);
    }
  }
  if (chapters.isEmpty) throw ArgumentError.value(book, 'book');
  for (var width = 6; width <= 9; width++) {
    var total = 0, ordinary = 0, mixed = 0;
    for (final line in windows(chapters.values, width)) {
      total++;
      if (language == 'grc') {
        if (scanGreekHexameter(line).resolved) ordinary++;
        if (scanGreekHexameter(line, mixedText: true).resolved) mixed++;
      } else {
        if (scanLatinHexameter(line).resolved) ordinary++;
        if (scanLatinHexameter(line, mixedText: true).resolved) mixed++;
      }
    }
    yield {
      'pack': pack.info.id,
      'revision': ?pack.info.revision,
      'book': book,
      'chapters': chapters.length,
      'width': width,
      'windows': total,
      'ordinary': ordinary,
      'mixed': mixed,
    };
  }
}

Future<void> main(List<String> args) async {
  if (args.length != 3) {
    stderr.writeln('Usage: dart run tool/evaluate_prose.dart PACK_FOLDER PACK_ID BOOK');
    exitCode = 2;
    return;
  }
  final pack = await FolderLibrary(Directory(args.first)).open(args[1]);
  for (final row in screen(pack, args.last)) {
    stdout.writeln(jsonEncode(row));
  }
}
