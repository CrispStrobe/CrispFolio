/// Structured table reader for Origen's Hexapla (Patrologia Graeca vols. 15,
/// 16.1, 16.2: verse, Hebrew, Secunda, Aquila, Symmachus, LXX, Theodotion)
/// (`GRC-OCR-6`).
///
/// Pure Dart, no `dart:io`.
library;

import 'pack.dart';

/// Canonical columns of Origen's Hexapla (`GRC-OCR-6`).
enum HexaplaColumn {
  /// Column 1: Hebrew text (`Heb.`).
  hebrew('Heb.', 'hbo', 'Hebrew'),

  /// Column 2: Hebrew transliterated into Greek script (`Sec.`).
  secunda('Sec.', 'grc', 'Secunda'),

  /// Column 3: Aquila of Sinope (`αʹ`).
  aquila('αʹ', 'grc', 'Aquila'),

  /// Column 4: Symmachus (`σʹ`).
  symmachus('σʹ', 'grc', 'Symmachus'),

  /// Column 5: Septuagint (`οʹ`).
  lxx('οʹ', 'grc', 'LXX'),

  /// Column 6: Theodotion (`θʹ`).
  theodotion('θʹ', 'grc', 'Theodotion'),

  /// Optional 5th Greek version (`εʹ`).
  quinta('εʹ', 'grc', 'Quinta'),

  /// Optional 6th Greek version (`ςʹ`).
  sexta('ςʹ', 'grc', 'Sexta');

  const HexaplaColumn(this.siglum, this.language, this.label);

  final String siglum;
  final String language;
  final String label;
}

/// One column cell inside a [HexaplaRow].
class HexaplaCell {
  const HexaplaCell({
    required this.column,
    required this.text,
    this.uncertain = false,
    this.note = '',
  });

  final HexaplaColumn column;
  final String text;
  final bool uncertain;
  final String note;

  bool get isEmpty => text.trim().isEmpty;

  Map<String, Object?> toJson() => {
    'column': column.name,
    'siglum': column.siglum,
    'language': column.language,
    'text': text,
    if (uncertain) 'uncertain': true,
    if (note.isNotEmpty) 'note': note,
  };

  factory HexaplaCell.fromJson(Map<String, Object?> json) => HexaplaCell(
    column: HexaplaColumn.values.byName(json['column']! as String),
    text: (json['text'] as String? ?? '').trim(),
    uncertain: json['uncertain'] == true,
    note: (json['note'] as String? ?? '').trim(),
  );
}

/// One aligned verse/clause row of Origen's Hexapla (`GRC-OCR-6`).
class HexaplaRow {
  const HexaplaRow({
    required this.ref,
    required this.cells,
    this.pgVolume = '',
    this.pgColumn = '',
    this.apparatusNote = '',
  });

  /// Canonical biblical or section reference (e.g. `GEN.1.1`, `PSA.22.1`).
  final String ref;
  final Map<HexaplaColumn, HexaplaCell> cells;
  final String pgVolume;
  final String pgColumn;
  final String apparatusNote;

  HexaplaCell? cell(HexaplaColumn column) => cells[column];

  String textOf(HexaplaColumn column) => cells[column]?.text ?? '';

  /// Columns present with non-empty text, in canonical Hexapla order.
  List<HexaplaColumn> get presentColumns => [
    for (final c in HexaplaColumn.values)
      if (cells[c] != null && !cells[c]!.isEmpty) c,
  ];

  Map<String, Object?> toJson() => {
    'ref': ref,
    if (pgVolume.isNotEmpty) 'pgVolume': pgVolume,
    if (pgColumn.isNotEmpty) 'pgColumn': pgColumn,
    'cells': {for (final e in cells.entries) e.key.name: e.value.toJson()},
    if (apparatusNote.isNotEmpty) 'apparatusNote': apparatusNote,
  };

  factory HexaplaRow.fromJson(Map<String, Object?> json) {
    final rawCells = (json['cells'] as Map? ?? const <Object?, Object?>{}).cast<String, Object?>();
    final parsed = <HexaplaColumn, HexaplaCell>{};
    for (final entry in rawCells.entries) {
      if (entry.value is Map<String, Object?>) {
        final cell = HexaplaCell.fromJson(entry.value! as Map<String, Object?>);
        parsed[cell.column] = cell;
      }
    }
    return HexaplaRow(
      ref: (json['ref'] as String? ?? '').trim(),
      pgVolume: (json['pgVolume'] as String? ?? '').trim(),
      pgColumn: (json['pgColumn'] as String? ?? '').trim(),
      apparatusNote: (json['apparatusNote'] as String? ?? '').trim(),
      cells: Map<HexaplaColumn, HexaplaCell>.unmodifiable(parsed),
    );
  }
}

/// Structured Hexapla table carrying Patrologia Graeca provenance (`GRC-OCR-6`).
class HexaplaTable {
  const HexaplaTable({
    required this.volume,
    required this.title,
    required this.rows,
    this.attribution = 'Origen, Hexapla (Migne, Patrologia Graeca)',
    this.licence = 'CC0-1.0',
  });

  final String volume;
  final String title;
  final List<HexaplaRow> rows;
  final String attribution;
  final String licence;

  /// Returns all rows matching [ref] (case-insensitive trimmed).
  List<HexaplaRow> rowsForRef(String ref) {
    final needle = ref.trim().toLowerCase();
    return [
      for (final r in rows)
        if (r.ref.toLowerCase() == needle) r,
    ];
  }

  /// Compares two Hexapla columns side by side for [ref] (for example,
  /// Aquila vs. LXX or Hebrew vs. Theodotion).
  List<({String ref, String left, String right, bool differs})> compareColumns(
    HexaplaColumn left,
    HexaplaColumn right, {
    String? ref,
  }) {
    final target = ref == null ? rows : rowsForRef(ref);
    return [
      for (final r in target)
        (
          ref: r.ref,
          left: r.textOf(left),
          right: r.textOf(right),
          differs: r.textOf(left).trim() != r.textOf(right).trim(),
        ),
    ];
  }

  /// Builds a searchable CrispFolio [Pack] from this Hexapla table using
  /// [primaryColumn] (defaulting to LXX) as the reading text and preserving
  /// all other witness columns as structured `hexapla` annotations.
  Pack toPack(PackInfo info, {HexaplaColumn primaryColumn = HexaplaColumn.lxx}) {
    final builder = PackBuilder(info);
    for (final row in rows) {
      builder.passage(row.ref);
      final primary = row.textOf(primaryColumn).trim();
      final fallback = primary.isNotEmpty
          ? primary
          : row.presentColumns.map(row.textOf).firstWhere((t) => t.isNotEmpty, orElse: () => '—');
      final start = builder.tokenCount;
      final words = fallback.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      for (var i = 0; i < words.length; i++) {
        builder.token(words[i], after: i + 1 < words.length ? ' ' : '');
      }
      final end = builder.tokenCount;
      if (row.pgColumn.isNotEmpty) {
        builder.annotations.add(
          Annotation('milestone', start, start, {
            'unit': 'PG',
            'n': '${row.pgVolume.isNotEmpty ? '${row.pgVolume}.' : ''}${row.pgColumn}',
          }),
        );
      }
      for (final col in row.presentColumns) {
        final cell = row.cell(col)!;
        builder.annotations.add(
          Annotation('hexapla', start, end, {
            'column': col.name,
            'siglum': col.siglum,
            'lang': col.language,
            'text': cell.text,
            if (cell.uncertain) 'uncertain': 'true',
          }),
        );
      }
      if (row.apparatusNote.isNotEmpty) {
        builder.annotations.add(
          Annotation('note', start, end, {'kind': 'hexapla', 'text': row.apparatusNote}),
        );
      }
    }
    return Pack.open(builder.build());
  }

  Map<String, Object?> toJson() => {
    'volume': volume,
    'title': title,
    'attribution': attribution,
    'licence': licence,
    'rows': [for (final r in rows) r.toJson()],
  };

  factory HexaplaTable.fromJson(Map<String, Object?> json) => HexaplaTable(
    volume: (json['volume'] as String? ?? '').trim(),
    title: (json['title'] as String? ?? '').trim(),
    attribution: (json['attribution'] as String? ?? '').trim(),
    licence: (json['licence'] as String? ?? '').trim(),
    rows: List<HexaplaRow>.unmodifiable([
      for (final r in (json['rows'] as List? ?? const <Object?>[]))
        if (r is Map<String, Object?>) HexaplaRow.fromJson(r),
    ]),
  );
}

/// Maps a header label (English, Latin, German, or Greek siglum) to a
/// [HexaplaColumn], or `null` if it is a metadata column (`verse`, `pg`, `note`).
HexaplaColumn? parseHexaplaColumnHeader(String raw) {
  final key = raw.trim().toLowerCase().replaceAll(RegExp(r"[.\s'ʹ′`]+"), '');
  return switch (key) {
    'hebrew' || 'heb' || 'hebraica' || 'hebr' || 'tohebraikon' || 'εβρ' => HexaplaColumn.hebrew,
    'secunda' ||
    'sec' ||
    'translit' ||
    'transliteration' ||
    'greektranslit' => HexaplaColumn.secunda,
    'aquila' || 'aq' || 'α' => HexaplaColumn.aquila,
    'symmachus' || 'sym' || 'symm' || 'σ' => HexaplaColumn.symmachus,
    'lxx' || 'septuagint' || 'septuaginta' || 'ο' => HexaplaColumn.lxx,
    'theodotion' || 'theod' || 'th' || 'θ' => HexaplaColumn.theodotion,
    'quinta' || 'ε' => HexaplaColumn.quinta,
    'sexta' || 'ς' => HexaplaColumn.sexta,
    _ => null,
  };
}

/// Parses a structured Hexapla TSV table (`verse\thebrew\taquila\tsymmachus\tlxx\ttheodotion`)
/// into a [HexaplaTable] (`GRC-OCR-6`).
HexaplaTable parseHexaplaTsv(
  String tsv, {
  String volume = 'PG 15',
  String title = 'Origen, Hexapla',
}) {
  final rawLines = [
    for (final line in tsv.split(RegExp(r'\r?\n')))
      if (line.trim().isNotEmpty && !line.trimLeft().startsWith('#')) line,
  ];
  if (rawLines.isEmpty) return HexaplaTable(volume: volume, title: title, rows: const []);
  final headers = rawLines.first.split('\t').map((c) => c.trim()).toList();
  final rows = _parseRows(headers, [
    for (final line in rawLines.skip(1)) line.split('\t'),
  ], defaultVolume: volume);
  return HexaplaTable(volume: volume, title: title, rows: rows);
}

/// Parses a Markdown pipe table (as produced by Patrologia Graeca OCR
/// pipelines for vols. 15, 16.1, 16.2) into a [HexaplaTable] (`GRC-OCR-6`).
HexaplaTable parseHexaplaMarkdownTable(
  String markdown, {
  String volume = 'PG 15',
  String title = 'Origen, Hexapla',
}) {
  final tableLines = <List<String>>[];
  for (final raw in markdown.split(RegExp(r'\r?\n'))) {
    final trimmed = raw.trim();
    if (!trimmed.contains('|')) continue;
    final stripped = trimmed.replaceFirst(RegExp(r'^\|'), '').replaceFirst(RegExp(r'\|$'), '');
    final cells = stripped.split('|').map((c) => c.trim()).toList();
    // Skip Markdown alignment separator rows (`| --- | :---: |`).
    if (cells.every((c) => RegExp(r'^:?-{2,}:?$').hasMatch(c))) continue;
    tableLines.add(cells);
  }
  if (tableLines.isEmpty) return HexaplaTable(volume: volume, title: title, rows: const []);
  final rows = _parseRows(tableLines.first, tableLines.skip(1), defaultVolume: volume);
  return HexaplaTable(volume: volume, title: title, rows: rows);
}

List<HexaplaRow> _parseRows(
  List<String> headers,
  Iterable<List<String>> body, {
  required String defaultVolume,
}) {
  var refIdx = -1;
  var colIdx = -1;
  var noteIdx = -1;
  final columnMap = <int, HexaplaColumn>{};

  for (var i = 0; i < headers.length; i++) {
    final h = headers[i].trim().toLowerCase();
    if (h == 'verse' || h == 'ref' || h == 'locus') {
      refIdx = i;
    } else if (h == 'pg' || h == 'pg_col' || h == 'column' || h == 'col') {
      colIdx = i;
    } else if (h == 'note' || h == 'apparatus') {
      noteIdx = i;
    } else if (parseHexaplaColumnHeader(headers[i]) case final col?) {
      columnMap[i] = col;
    }
  }
  if (refIdx < 0) refIdx = 0;

  final rows = <HexaplaRow>[];
  var rowNum = 0;
  for (final rawCells in body) {
    rowNum++;
    final ref = refIdx < rawCells.length && rawCells[refIdx].trim().isNotEmpty
        ? rawCells[refIdx].trim()
        : '$rowNum';
    final cells = <HexaplaColumn, HexaplaCell>{};
    for (final MapEntry(key: idx, value: col) in columnMap.entries) {
      if (idx >= rawCells.length) continue;
      final value = rawCells[idx].trim();
      if (value.isEmpty || value == '—' || value == '-') continue;
      final uncertain = value.contains('[?]') || value.contains('(?)');
      cells[col] = HexaplaCell(
        column: col,
        text: value.replaceAll('[?]', '').replaceAll('(?)', '').trim(),
        uncertain: uncertain,
      );
    }
    if (cells.isEmpty) continue;
    rows.add(
      HexaplaRow(
        ref: ref,
        pgVolume: defaultVolume,
        pgColumn: colIdx >= 0 && colIdx < rawCells.length ? rawCells[colIdx].trim() : '',
        apparatusNote: noteIdx >= 0 && noteIdx < rawCells.length ? rawCells[noteIdx].trim() : '',
        cells: Map<HexaplaColumn, HexaplaCell>.unmodifiable(cells),
      ),
    );
  }
  return List<HexaplaRow>.unmodifiable(rows);
}
