import 'dart:convert';

/// One aligned text-reuse alignment record from KITAB Project / `passim`
/// (Zenodo `CC-BY-NC-SA-4.0`, MIT `passim` algorithm), tracing quotations and
/// rearrangements across OpenITI and Quranic corpora.
class PassimReuseRecord {
  const PassimReuseRecord({
    required this.id1,
    required this.id2,
    required this.begin1,
    required this.end1,
    required this.begin2,
    required this.end2,
    required this.text1,
    required this.text2,
    this.matches = 0,
    this.series1 = '',
    this.series2 = '',
    this.quranRef,
  });

  final String id1;
  final String id2;
  final int begin1;
  final int end1;
  final int begin2;
  final int end2;
  final String text1;
  final String text2;
  final int matches;
  final String series1;
  final String series2;

  /// Optional canonical `sura.ayah` when either side is a Quranic milestone.
  final String? quranRef;

  /// Extracts the OpenITI author death year AH (e.g. `0310Tabari` → `310`), if present.
  int? get authorYearAh1 => _openItiYear(id1);
  int? get authorYearAh2 => _openItiYear(id2);

  static int? _openItiYear(String uri) {
    final m = RegExp(r'^0?(\d{3,4})[A-Z]').firstMatch(uri);
    return m == null ? null : int.tryParse(m[1]!);
  }

  Map<String, Object?> toJson() => {
    'id1': id1,
    'id2': id2,
    'begin1': begin1,
    'end1': end1,
    'begin2': begin2,
    'end2': end2,
    'text1': text1,
    'text2': text2,
    'matches': matches,
    if (series1.isNotEmpty) 'series1': series1,
    if (series2.isNotEmpty) 'series2': series2,
    if (quranRef != null) 'quranRef': quranRef,
    if (authorYearAh1 != null) 'authorYearAh1': authorYearAh1,
    if (authorYearAh2 != null) 'authorYearAh2': authorYearAh2,
  };
}

/// Parses KITAB Project / `passim` JSONL or TSV pairwise alignment exports.
List<PassimReuseRecord> parsePassimReuse(String source) {
  final out = <PassimReuseRecord>[];
  final lines = const LineSplitter().convert(source).where((l) => l.trim().isNotEmpty).toList();
  if (lines.isEmpty) return const [];

  if (lines.first.trimLeft().startsWith('{')) {
    for (final line in lines) {
      final m = jsonDecode(line) as Map<String, Object?>;
      final id1 = '${m['id1'] ?? m['doc1'] ?? ''}'.trim();
      final id2 = '${m['id2'] ?? m['doc2'] ?? ''}'.trim();
      if (id1.isEmpty || id2.isEmpty) continue;
      out.add(
        PassimReuseRecord(
          id1: id1,
          id2: id2,
          begin1: (m['begin1'] as num?)?.toInt() ?? 0,
          end1: (m['end1'] as num?)?.toInt() ?? 0,
          begin2: (m['begin2'] as num?)?.toInt() ?? 0,
          end2: (m['end2'] as num?)?.toInt() ?? 0,
          text1: '${m['s1'] ?? m['text1'] ?? ''}'.trim(),
          text2: '${m['s2'] ?? m['text2'] ?? ''}'.trim(),
          matches: (m['matches'] as num?)?.toInt() ?? 0,
          series1: '${m['series1'] ?? ''}'.trim(),
          series2: '${m['series2'] ?? ''}'.trim(),
          quranRef: _extractQuranRef(id1, id2, m['quran_ref'] as String?),
        ),
      );
    }
    return List.unmodifiable(out);
  }

  // TSV: header-driven (`id1\tid2\tbegin1\tend1\tbegin2\tend2\ts1\ts2[\tmatches]`).
  final header = lines.first.split('\t').map((h) => h.trim().toLowerCase()).toList();
  int col(List<String> names) {
    for (final n in names) {
      final i = header.indexOf(n);
      if (i >= 0) return i;
    }
    return -1;
  }

  final cId1 = col(const ['id1', 'doc1', 'book1']);
  final cId2 = col(const ['id2', 'doc2', 'book2']);
  final cS1 = col(const ['s1', 'text1']);
  final cS2 = col(const ['s2', 'text2']);
  if (cId1 < 0 || cId2 < 0 || cS1 < 0 || cS2 < 0) {
    throw const FormatException('Expected passim JSONL or TSV with id1, id2, s1/text1, s2/text2');
  }
  final cB1 = col(const ['begin1', 'b1']);
  final cE1 = col(const ['end1', 'e1']);
  final cB2 = col(const ['begin2', 'b2']);
  final cE2 = col(const ['end2', 'e2']);
  final cMatches = col(const ['matches', 'ch_match']);

  for (final line in lines.skip(1)) {
    final cells = line.split('\t');
    if (cells.length <= cS2 || cells.length <= cId2) continue;
    final id1 = cells[cId1].trim();
    final id2 = cells[cId2].trim();
    out.add(
      PassimReuseRecord(
        id1: id1,
        id2: id2,
        begin1: cB1 >= 0 && cB1 < cells.length ? int.tryParse(cells[cB1].trim()) ?? 0 : 0,
        end1: cE1 >= 0 && cE1 < cells.length ? int.tryParse(cells[cE1].trim()) ?? 0 : 0,
        begin2: cB2 >= 0 && cB2 < cells.length ? int.tryParse(cells[cB2].trim()) ?? 0 : 0,
        end2: cE2 >= 0 && cE2 < cells.length ? int.tryParse(cells[cE2].trim()) ?? 0 : 0,
        text1: cells[cS1].trim(),
        text2: cells[cS2].trim(),
        matches: cMatches >= 0 && cMatches < cells.length
            ? int.tryParse(cells[cMatches].trim()) ?? 0
            : 0,
        quranRef: _extractQuranRef(id1, id2, null),
      ),
    );
  }
  return List.unmodifiable(out);
}

String? _extractQuranRef(String id1, String id2, String? explicit) {
  if (explicit != null && explicit.trim().isNotEmpty) return explicit.trim().replaceAll(':', '.');
  for (final id in [id1, id2]) {
    final m = RegExp(
      r'(?:quran|q)[._:-]([1-9]\d{0,2})[:._]([1-9]\d{0,2})',
      caseSensitive: false,
    ).firstMatch(id);
    if (m != null) return '${int.parse(m[1]!)}.${int.parse(m[2]!)}';
  }
  return null;
}
