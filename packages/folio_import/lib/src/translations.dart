import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

part 'quran_english_collation.dart';

/// Reads the translation tables of the Berean Standard Bible: one row for each
/// Hebrew, Aramaic and Greek word, with the English phrase that renders it.
///
/// Every English word is linked to its source word by [wordLinkLayer], and the
/// layer `supplied` marks words the translators added for clarity.
ImportResult importBerean(Iterable<String> lines, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final rows = lines.iterator;
  if (!rows.moveNext()) throw const FormatException('Empty table');
  final header = rows.current.replaceAll('\uFEFF', '').split('\t').map((h) => h.trim()).toList();
  int column(String name) => header.contains(name)
      ? header.indexOf(name)
      : throw FormatException('The table has no column "$name"');
  final hebrewOrder = column('Heb Sort'), greekOrder = column('Greek Sort');
  final language = column('Language'), place = column('VerseId'), heading = column('Hdg');
  final word = language + 1;
  final english = [
    for (final n in ['begQ', 'BSB version', 'pnc', 'endQ']) column(n),
  ];
  final footnote = column('footnotes'), end = column('End text');

  var ref = '';
  var verse = <List<String>>[];
  void finish() {
    if (verse.isEmpty) return;
    final greek = verse.first[language] == 'Greek';
    final order = greek ? greekOrder : hebrewOrder;
    final numbers = [
      for (final r in verse)
        if (r[word].isNotEmpty) num.parse(r[order]),
    ]..sort();
    // The title of a psalm stands in the same verse, before a printed 1.
    final first = verse.indexWhere((r) => r[english[0]].contains('reftext'));
    final parts = first > 0
        ? [
            ('${ref.substring(0, ref.lastIndexOf('.'))}.0', verse.sublist(0, first)),
            (ref, verse.sublist(first)),
          ]
        : [(ref, verse)];
    for (final (ref, rows) in parts) {
      _bereanVerse(
        result,
        ref,
        rows,
        [...english, end],
        (r) {
          final n = numbers.indexOf(num.tryParse(r[order]) ?? -1) + 1;
          return n == 0 || r[word].isEmpty
              ? const {}
              : {
                  wordLinkLayer(greek ? 'grc' : 'hbo'): wordLink(
                    n,
                    _letters(r[word]),
                    greek ? 'grc' : 'hbo',
                  ),
                };
        },
        note: footnote,
        headings: heading,
      );
    }
    verse = [];
  }

  while (rows.moveNext()) {
    if (rows.current.isEmpty) continue;
    final cells = rows.current.split('\t');
    if (cells.length != header.length) {
      result.warn('row with ${cells.length} instead of ${header.length} cells');
      continue;
    }
    if (cells[place].isNotEmpty) {
      finish();
      ref = normaliseRef(cells[place].replaceFirst('Song of Solomon', 'Song'), 'bible');
    }
    if (cells[word].isNotEmpty || cells[english[1]].trim().isNotEmpty) verse.add(cells);
  }
  finish();
  return result;
}

/// The Berean tables join a paragraph letter to the last word of a verse.
String _letters(String word) => word.replaceFirst(RegExp('(?<=׃.*)[פס]\$'), '');

String _untagged(String s) =>
    s.replaceAll(RegExp('<span class=.reftext.>.*?</span>'), '').replaceAll(RegExp('<[^>]*>'), ' ');

void _bereanVerse(
  ImportResult result,
  String ref,
  List<List<String>> rows,
  List<int> columns,
  Map<String, String> Function(List<String> row) link, {
  required int note,
  required int headings,
}) {
  final text = StringBuffer();
  final fixed = <FixedToken>[];
  final notes = <(int, String)>[];
  var glued = true;
  for (final row in rows) {
    var added = false;
    final values = link(row);
    final pieces = [
      for (final c in columns) _untagged(row[c]).replaceAll(RegExp(r'\s+'), ' ').trim(),
    ];
    for (final (i, piece) in pieces.indexed) {
      // `-` stands for a word left untranslated, `. . .` for one that is
      // rendered together with others.
      if (piece.isEmpty || i == 1 && RegExp(r'^[-.\s]+$').hasMatch(piece)) continue;
      final opens = RegExp(r'^[“‘([]+$').hasMatch(piece);
      final closes = i > 1 && !piece.startsWith('—') && !opens;
      if (!glued && !closes) text.write(' ');
      for (final m in RegExp(r'[\[\]{}]|[^\[\]{}]+').allMatches(piece)) {
        final part = m[0]!;
        if (part == '[' || part == '{') {
          added = true;
        } else if (part == ']' || part == '}') {
          added = false;
        } else {
          final at = text.length;
          text.write(part);
          if (i != 1) continue;
          for (final w in wordPattern.allMatches(part)) {
            fixed.add((
              start: at + w.start,
              end: at + w.end,
              layers: {...values, if (added) 'supplied': 'yes'},
            ));
          }
        }
      }
      glued = opens;
    }
    if (_untagged(row[note]).trim() case final n when n.isNotEmpty) {
      notes.add((fixed.length, n.replaceAll(RegExp(r'\s+'), ' ')));
    }
  }
  final printed = text.toString().trimRight();
  if (fixed.isEmpty) return;
  final pack = result.pack, first = pack.tokenCount;
  addPassage(pack, ref, printed, fixed: fixed);
  for (final row in rows) {
    final title = _untagged(row[headings]).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (title.isNotEmpty) pack.annotations.add(Annotation('head', first, first, {'text': title}));
  }
  for (final (n, note) in notes) {
    final at = first + (n == 0 ? 0 : n - 1);
    pack.annotations.add(Annotation('note', at, at + 1, {'text': note}));
  }
}

/// Reads a Bible with one verse on each line, as BibleNLP's eBible corpus gives
/// them. [places] lists the verse of each line. The verses are counted as in
/// the Hebrew and Greek texts, whatever the printed edition does.
ImportResult importVerseLines(String text, String places, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final lines = const LineSplitter().convert(text), refs = const LineSplitter().convert(places);
  if (lines.length > refs.length) throw const FormatException('More lines than verses');
  for (final (i, line) in lines.indexed) {
    if (line.trim().isEmpty) continue;
    if (line.trim() == '<range>') {
      result.warn('verse printed together with the one before it');
      continue;
    }
    addPassage(result.pack, refs[i].replaceAll(RegExp('[ :]'), '.'), line.trim());
  }
  return result;
}

/// Reads a Qur'an from risan/quran-json: the text or a translation.
/// Passages are chapter and verse, `2.255`.
/// Catalogue editions must supply the entire Hafs grid in order. Other
/// callers may import an excerpt without advertising full verse coverage.
ImportResult importQuran(String json, PackInfo info, {bool requireComplete = false}) {
  final result = ImportResult(PackBuilder(info));
  final data = jsonDecode(json);
  final chapters = data is List ? data : (data as Map<String, Object?>)['chapters'] as List;
  if (requireComplete && chapters.length != suras.length) {
    throw const FormatException('Incomplete Quran chapter list');
  }
  for (final (i, chapter) in chapters.cast<Map<String, Object?>>().indexed) {
    final verses = (chapter['verses'] as List).cast<Map<String, Object?>>();
    if (requireComplete && (chapter['id'] != i + 1 || verses.length != suras[i].verses)) {
      throw FormatException('Unexpected Quran numbering at sura ${i + 1}');
    }
    for (final (j, verse) in verses.indexed) {
      final text = (verse['text'] ?? verse['translation']) as String;
      if (requireComplete && (verse['id'] != j + 1 || text.trim().isEmpty)) {
        throw FormatException('Missing or misplaced ayah ${i + 1}.${j + 1}');
      }
      final ref = '${chapter['id']}.${verse['id']}';
      // Preserve source gap notices without indexing them as translated words.
      final gap =
          info.language == 'en' &&
          const {'missing', 'not identifiable'}.contains(text.trim().toLowerCase());
      final collation = requireComplete && info.language == 'en' && (gap || j < 2)
          ? _collateOpening(info, ref, text, gap)
          : null;
      final start = result.pack.tokenCount;
      if (gap) {
        result.pack.passage(ref, lead: '[${text.trim()}]');
        result.warn('Missing ayah text');
      } else {
        addPassage(result.pack, ref, collation?.replacement ?? text.trim());
      }
      if (collation != null) {
        result.pack.annotations.add(
          Annotation('note', start, result.pack.tokenCount, collation.note),
        );
      }
      if (verse['footnotes'] case final String n when n.trim().isNotEmpty) {
        final pack = result.pack;
        pack.annotations.add(
          Annotation('note', pack.tokenCount, pack.tokenCount, {'text': n.trim()}),
        );
      }
    }
  }
  return result;
}

/// A local commentary is independent of the Quran edition and its token offsets.
ImportResult importTafsir(String source, PackInfo info) {
  final Object? rows;
  try {
    rows = jsonDecode(source);
  } on FormatException {
    throw const FormatException('Expected a JSON list of tafsir entries');
  }
  if (rows is! List || rows.isEmpty) {
    throw const FormatException('Expected a JSON list of tafsir entries');
  }
  final entries = <AyahSpan, String>{};
  for (final (i, row) in rows.indexed) {
    if (row case {'ref': final String ref, 'text': final String text}) {
      final span = ayahSpan(ref);
      if (span != null && text.trim().isNotEmpty && !entries.containsKey(span)) {
        entries[span] = text.trim();
        continue;
      }
    }
    throw FormatException('Invalid or duplicate tafsir entry at row ${i + 1}');
  }
  final result = ImportResult(
    PackBuilder(PackInfo.fromJson({...info.toJson(), 'references': 'tafsir'})),
  );
  final spans = entries.keys.toList()
    ..sort((a, b) {
      if (a.sura != b.sura) return a.sura.compareTo(b.sura);
      if (a.first != b.first) return a.first.compareTo(b.first);
      return a.last.compareTo(b.last);
    });
  for (final span in spans) {
    final end = span.first == span.last ? '' : '-${span.last}';
    addPassage(result.pack, '${span.sura}.${span.first}$end', entries[span]!);
  }
  return result;
}
