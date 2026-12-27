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

/// With [seen], keep only the first occurrence across successive books.
/// Folding affects duplicate detection only. The scanner still sees accents.
Iterable<Map<String, Object>> screen(
  Pack pack,
  String book, {
  Set<String>? seen,
  Map<String, String>? quantityHints,
}) sync* {
  final language = pack.info.language;
  if (language != 'la' && language != 'grc') throw ArgumentError.value(language);
  if (quantityHints != null && language != 'la') throw ArgumentError('Evidence requires Latin');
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
    var total = 0, ordinary = 0, mixed = 0, duplicates = 0;
    var ordinaryAdded = 0, ordinaryRemoved = 0, mixedAdded = 0, mixedRemoved = 0;
    for (final line in windows(chapters.values, width)) {
      if (seen != null && !seen.add('$language:$width:${fold(line, language)}')) {
        duplicates++;
        continue;
      }
      total++;
      if (language == 'grc') {
        if (scanGreekHexameter(line).resolved) ordinary++;
        if (scanGreekHexameter(line, mixedText: true).resolved) mixed++;
      } else {
        final normal = scanLatinHexameter(line, quantityHints: quantityHints).resolved;
        final strict = scanLatinHexameter(
          line,
          quantityHints: quantityHints,
          mixedText: true,
        ).resolved;
        if (normal) ordinary++;
        if (strict) mixed++;
        if (quantityHints != null) {
          final before = scanLatinHexameter(line).resolved;
          final beforeMixed = scanLatinHexameter(line, mixedText: true).resolved;
          if (normal && !before) ordinaryAdded++;
          if (!normal && before) ordinaryRemoved++;
          if (strict && !beforeMixed) mixedAdded++;
          if (!strict && beforeMixed) mixedRemoved++;
        }
      }
    }
    yield {
      'pack': pack.info.id,
      'revision': ?pack.info.revision,
      'book': book,
      'chapters': chapters.length,
      'width': width,
      'windows': total,
      if (seen != null) 'duplicates': duplicates,
      'ordinary': ordinary,
      'mixed': mixed,
      if (quantityHints != null) ...{
        'ordinaryAdded': ordinaryAdded,
        'ordinaryRemoved': ordinaryRemoved,
        'mixedAdded': mixedAdded,
        'mixedRemoved': mixedRemoved,
      },
    };
  }
}

/// Pool counts across widths and books before computing percentages.
/// A corpus with no complete windows has no measured acceptance rate.
Map<String, Object?> proseSummary(Iterable<Map<String, Object>> rows) {
  var total = 0, ordinary = 0, mixed = 0;
  final paired = <String, int>{};
  bool? comparing;
  for (final row in rows) {
    final hasPairs = row.containsKey('ordinaryAdded');
    comparing ??= hasPairs;
    if (comparing != hasPairs) throw ArgumentError('Cannot pool paired and unpaired windows');
    if (hasPairs) {
      for (final key in ['ordinaryAdded', 'ordinaryRemoved', 'mixedAdded', 'mixedRemoved']) {
        paired[key] = (paired[key] ?? 0) + (row[key] as int);
      }
    }
    total += row['windows'] as int;
    ordinary += row['ordinary'] as int;
    mixed += row['mixed'] as int;
  }
  Map<String, Object?> mode(int accepted) => {
    'accepted': accepted,
    'acceptancePercent': total == 0 ? null : 100 * accepted / total,
  };
  return {
    ...paired,
    'metric': 'proseAcceptance',
    'lowerIsBetter': true,
    'windows': total,
    'ordinary': mode(ordinary),
    'mixed': mode(mixed),
  };
}

Future<void> main(List<String> arguments) async {
  final evidence = arguments.isNotEmpty && arguments.first == '--evidence';
  if (evidence) arguments = arguments.sublist(1);
  final summary = arguments.isNotEmpty && arguments.first == '--summary';
  final args = summary ? arguments.sublist(1) : arguments;
  final rows = <Map<String, Object>>[];
  final unique = args.length >= 3 && args[1] == '--unique';
  if (!unique && args.length != 3) {
    stderr.writeln(
      'Usage: dart run tool/evaluate_prose.dart [--evidence] [--summary] PACK_FOLDER (PACK_ID BOOK | --unique PACK_ID:BOOK ...)',
    );
    exitCode = 2;
    return;
  }
  final hints = evidence
      ? (jsonDecode(File('${args.first}/hints.json').readAsStringSync())['hints'] as Map)
            .cast<String, String>()
      : null;
  final library = FolderLibrary(Directory(args.first));
  final seen = unique ? <String>{} : null;
  final specs = unique ? args.skip(2) : ['${args[1]}:${args[2]}'];
  for (final spec in specs) {
    final split = spec.lastIndexOf(':');
    if (split <= 0 || split == spec.length - 1) throw ArgumentError.value(spec, 'PACK_ID:BOOK');
    final pack = await library.open(spec.substring(0, split));
    for (final row in screen(pack, spec.substring(split + 1), seen: seen, quantityHints: hints)) {
      if (summary) {
        rows.add(row);
      } else {
        stdout.writeln(jsonEncode(row));
      }
    }
  }
  if (summary) stdout.writeln(jsonEncode(proseSummary(rows)));
}
