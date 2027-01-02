import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'csv_row.dart';
import 'report.dart';
import 'tokenise.dart';

/// Sniffs official `tanzil.net` XML (`<quran><sura index="1">...<aya index="1" .../>`).
bool isTanzilXml(String source) {
  final head = source.substring(0, source.length.clamp(0, 4096));
  return head.contains('<quran') && head.contains('<sura') && head.contains('<aya');
}

/// Sniffs official `tanzil.net` pipe-delimited plain text (`1|1|...`).
bool isTanzilText(String source) {
  var matches = 0;
  for (final raw in const LineSplitter().convert(source).take(40)) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    if (RegExp(r'^[1-9]\d{0,2}\|[1-9]\d{0,2}\|.+').hasMatch(line)) {
      matches++;
      if (matches >= 2) return true;
    } else {
      return false;
    }
  }
  return matches > 0;
}

/// Sniffs AlQuran Cloud API JSON (`{"code":200,"data":{"surahs":[...]}}`).
bool isAlQuranCloudJson(String source) {
  final head = source.substring(0, source.length.clamp(0, 4096)).trimLeft();
  return head.startsWith('{') &&
      head.contains('"surahs"') &&
      (head.contains('"numberInSurah"') || head.contains('"ayahs"'));
}

/// Sniffs QUL (`qul.tarteel.ai`) verse-keyed (`"1:1"`) or word-by-word (`"1:1:1"`) JSON.
bool isQulJson(String source) {
  final head = source.substring(0, source.length.clamp(0, 4096)).trimLeft();
  if (!head.startsWith('{')) return false;
  return RegExp(r'"1:1(?::1)?"\s*:').hasMatch(head);
}

/// Sniffs community Quran CSV/TSV (`malekverse/quran-dataset`, `quRan`, `gaitco` exports).
bool isQuranCsv(String source) {
  final first = const LineSplitter()
      .convert(source)
      .firstWhere((l) => l.trim().isNotEmpty && !l.trim().startsWith('#'), orElse: () => '');
  if (first.isEmpty) return false;
  final sep = first.contains('\t') ? '\t' : ',';
  final cols = first.split(sep).map((c) => c.trim().toLowerCase().replaceAll('"', '')).toSet();
  final hasSura = cols.any(const {'sura', 'surah', 'surah_id', 'sura_id', 'chapter'}.contains);
  final hasAyah = cols.any(
    const {'ayah', 'aya', 'ayah_id', 'aya_id', 'verse', 'verse_id', 'ayah_number'}.contains,
  );
  final hasText = cols.any(
    const {
      'text',
      'uthmani',
      'simple',
      'arabic',
      'text_uthmani',
      'text_imlaei',
      'translation',
      'pickthall',
      'yusuf_ali',
      'saheeh',
    }.contains,
  );
  return hasSura && hasAyah && hasText;
}

/// Imports official `tanzil.net` XML (`uthmani`, `simple`, `simple-clean`, etc.).
/// Preserves all XML header comments/notices verbatim in `PackInfo.notes`.
ImportResult importTanzilXml(String source, PackInfo info) {
  final doc = XmlDocument.parse(source);
  final root = doc.rootElement;
  if (root.name.local != 'quran') {
    throw const FormatException('Expected <quran> root element in Tanzil XML');
  }
  final notices = <String>[
    for (final node in doc.nodes.whereType<XmlComment>())
      if (node.value.trim().isNotEmpty) node.value.trim(),
  ];
  final packInfo = PackInfo.fromJson({
    ...info.toJson(),
    'references': 'plain',
    if (notices.isNotEmpty) 'notes': [...info.notes, ...notices],
  });
  final result = ImportResult(PackBuilder(packInfo));

  for (final sura in root.findElements('sura')) {
    final sNum = int.tryParse(sura.getAttribute('index') ?? '');
    if (sNum == null || sNum < 1 || sNum > suras.length) {
      throw FormatException('Invalid sura index in Tanzil XML: ${sura.getAttribute('index')}');
    }
    for (final aya in sura.findElements('aya')) {
      final aNum = int.tryParse(aya.getAttribute('index') ?? '');
      final text = aya.getAttribute('text')?.trim() ?? '';
      if (aNum == null || aNum < 1 || text.isEmpty) {
        throw FormatException('Invalid aya in Tanzil XML at sura $sNum');
      }
      final start = result.pack.tokenCount;
      addPassage(result.pack, '$sNum.$aNum', text);
      final bismillah = aya.getAttribute('bismillah')?.trim();
      if (bismillah != null && bismillah.isNotEmpty) {
        result.pack.annotations.add(Annotation('bismillah', start, start, {'text': bismillah}));
      }
    }
  }
  if (result.pack.passageCount == 0) {
    throw const FormatException('No ayahs found in Tanzil XML');
  }
  return result;
}

/// Imports official `tanzil.net` pipe-delimited plain text (`sura|ayah|text`).
/// Leading `#` comment lines are preserved verbatim in `PackInfo.notes`.
ImportResult importTanzilText(String source, PackInfo info) {
  final notices = <String>[];
  final rows = <(String, String)>[];
  for (final (idx, raw) in const LineSplitter().convert(source).indexed) {
    final line = raw.replaceFirst('\uFEFF', '').trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#')) {
      final note = line.substring(1).trim();
      if (note.isNotEmpty) notices.add(note);
      continue;
    }
    final first = line.indexOf('|');
    final second = first < 0 ? -1 : line.indexOf('|', first + 1);
    if (first <= 0 || second <= first + 1) {
      throw FormatException('Invalid Tanzil text row ${idx + 1}');
    }
    final s = int.tryParse(line.substring(0, first));
    final a = int.tryParse(line.substring(first + 1, second));
    final text = line.substring(second + 1).trim();
    if (s == null || a == null || s < 1 || s > suras.length || a < 1 || text.isEmpty) {
      throw FormatException('Invalid sura/ayah at Tanzil row ${idx + 1}');
    }
    rows.add(('$s.$a', text));
  }
  if (rows.isEmpty) throw const FormatException('No ayahs found in Tanzil text');
  final packInfo = PackInfo.fromJson({
    ...info.toJson(),
    'references': 'plain',
    if (notices.isNotEmpty) 'notes': [...info.notes, notices.join('\n')],
  });
  final result = ImportResult(PackBuilder(packInfo));
  for (final (ref, text) in rows) {
    addPassage(result.pack, ref, text);
  }
  return result;
}

/// Imports QUL (`qul.tarteel.ai`) JSON exports:
/// - Verse-keyed maps (`"1:1": "text"` or `"1:1": {"text": ..., "page": 1, "juz": 1, "hizb": 1, "ruku": 1}`)
/// - Word-by-word maps (`"1:1:1": {"text": ..., "translation": ..., "lemma": ..., "root": ..., "page": 1, "line": 2}`)
ImportResult importQulJson(String source, PackInfo info) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, Object?> || decoded.isEmpty) {
    throw const FormatException('Expected a JSON object for QUL export');
  }

  final wordKey = RegExp(r'^([1-9]\d{0,2}):([1-9]\d{0,2}):([1-9]\d{0,2})$');
  final verseKey = RegExp(r'^([1-9]\d{0,2}):([1-9]\d{0,2})$');
  final hasWordKeys = decoded.keys.any(wordKey.hasMatch);

  final packInfo = PackInfo.fromJson({...info.toJson(), 'references': 'plain'});
  final result = ImportResult(PackBuilder(packInfo));

  if (hasWordKeys) {
    final grouped = <String, List<({int word, Map<String, Object?> data})>>{};
    for (final entry in decoded.entries) {
      final m = wordKey.firstMatch(entry.key);
      if (m == null || entry.value is! Map<String, Object?>) continue;
      final ref = '${int.parse(m[1]!)}.${int.parse(m[2]!)}';
      (grouped[ref] ??= []).add((
        word: int.parse(m[3]!),
        data: entry.value! as Map<String, Object?>,
      ));
    }
    final refs = grouped.keys.toList()..sort(_compareRefs);
    for (final ref in refs) {
      final words = grouped[ref]!..sort((a, b) => a.word.compareTo(b.word));
      final start = result.pack.tokenCount;
      result.pack.passage(ref);
      for (final w in words) {
        final d = w.data;
        final form = '${d['text'] ?? d['text_uthmani'] ?? d['word'] ?? ''}'.trim();
        if (form.isEmpty) continue;
        final layers = <String, String>{
          'location': '${ref.replaceAll('.', ':')}:${w.word}',
          if (d['translation'] case final String g when g.trim().isNotEmpty) 'gloss': g.trim(),
          if (d['gloss'] case final String g when g.trim().isNotEmpty) 'gloss': g.trim(),
          if (d['transliteration'] case final String t when t.trim().isNotEmpty)
            'translit': t.trim(),
          if (d['lemma'] case final String l when l.trim().isNotEmpty) 'lemma': l.trim(),
          if (d['root'] case final String r when r.trim().isNotEmpty) 'root': r.trim(),
        };
        final tokIndex = result.pack.tokenCount;
        result.pack.token(form, layers: layers);
        if (d['page'] != null) {
          result.pack.annotations.add(
            Annotation('page', tokIndex, tokIndex + 1, {
              'n': '${d['page']}',
              if (d['line'] != null) 'line': '${d['line']}',
            }),
          );
        }
      }
      if (result.pack.tokenCount == start) {
        result.warn('empty QUL ayah $ref');
      }
    }
  } else {
    final entries = <({String ref, Object? value})>[];
    for (final e in decoded.entries) {
      final m = verseKey.firstMatch(e.key);
      if (m == null) continue;
      entries.add((ref: '${int.parse(m[1]!)}.${int.parse(m[2]!)}', value: e.value));
    }
    entries.sort((a, b) => _compareRefs(a.ref, b.ref));
    for (final item in entries) {
      final v = item.value;
      final start = result.pack.tokenCount;
      if (v is String) {
        addPassage(result.pack, item.ref, v.trim());
      } else if (v is Map<String, Object?>) {
        final text =
            '${v['text'] ?? v['text_uthmani'] ?? v['text_imlaei'] ?? v['translation'] ?? ''}'
                .trim();
        if (text.isEmpty) continue;
        addPassage(result.pack, item.ref, text);
        _addStructuralAnnotations(result.pack, start, v);
      }
    }
  }

  if (result.pack.passageCount == 0) {
    throw const FormatException('No valid Quran ayahs found in QUL JSON');
  }
  return result;
}

/// Imports an AlQuran Cloud REST API response JSON (`data.surahs[].ayahs[]`),
/// recording edition metadata plus `page`, `juz`, `manzil`, `ruku`, `hizb`,
/// and `sajda` structural annotations.
ImportResult importAlQuranCloudJson(String source, PackInfo info) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Expected JSON object for AlQuran Cloud export');
  }
  final data = (decoded['data'] is Map<String, Object?>
      ? decoded['data']! as Map<String, Object?>
      : decoded);
  final surahs = data['surahs'];
  if (surahs is! List || surahs.isEmpty) {
    throw const FormatException('Missing data.surahs array in AlQuran Cloud JSON');
  }
  final edition = data['edition'] as Map<String, Object?>?;
  final packInfo = PackInfo.fromJson({
    ...info.toJson(),
    'references': 'plain',
    if (info.edition == null && edition?['englishName'] is String)
      'edition': '${edition!['englishName']} (${edition['identifier'] ?? ''})',
  });
  final result = ImportResult(PackBuilder(packInfo));
  for (final s in surahs.cast<Map<String, Object?>>()) {
    final sNum = (s['number'] as num?)?.toInt();
    final ayahs = s['ayahs'] as List?;
    if (sNum == null || ayahs == null) continue;
    for (final a in ayahs.cast<Map<String, Object?>>()) {
      final aNum = (a['numberInSurah'] as num?)?.toInt();
      final text = '${a['text'] ?? ''}'.trim();
      if (aNum == null || text.isEmpty) continue;
      final start = result.pack.tokenCount;
      addPassage(result.pack, '$sNum.$aNum', text);
      _addStructuralAnnotations(result.pack, start, a);
    }
  }
  if (result.pack.passageCount == 0) {
    throw const FormatException('No ayahs found in AlQuran Cloud JSON');
  }
  return result;
}

/// Imports community Quran JSON arrays (`malekverse/quran-dataset` list format:
/// `[{"sura":1,"ayah":1,"text":"...","juz":1,"ruku":1,"sajdah":false}]`).
ImportResult importQuranDatasetJson(String source, PackInfo info) {
  final decoded = jsonDecode(source);
  if (decoded is! List || decoded.isEmpty) {
    throw const FormatException('Expected a non-empty JSON list of Quran ayahs');
  }
  final packInfo = PackInfo.fromJson({...info.toJson(), 'references': 'plain'});
  final result = ImportResult(PackBuilder(packInfo));
  for (final row in decoded.cast<Map<String, Object?>>()) {
    final s = _intField(row, const ['sura', 'surah', 'surah_id', 'sura_id', 'chapter']);
    final a = _intField(row, const ['ayah', 'aya', 'ayah_id', 'aya_id', 'verse', 'verse_id']);
    final text = _stringField(row, const [
      'text',
      'uthmani',
      'simple',
      'arabic',
      'translation',
      'pickthall',
      'yusuf_ali',
      'saheeh',
    ]);
    if (s == null || a == null || text.isEmpty) continue;
    final start = result.pack.tokenCount;
    addPassage(result.pack, '$s.$a', text);
    _addStructuralAnnotations(result.pack, start, row);
  }
  if (result.pack.passageCount == 0) {
    throw const FormatException('No valid ayahs found in Quran JSON list');
  }
  return result;
}

/// Imports community Quran CSV/TSV datasets (`malekverse/quran-dataset`,
/// `quRan` R package, or `gaitco/quran-database` table exports).
ImportResult importQuranCsv(String source, PackInfo info, {String? textColumn}) {
  final lines = const LineSplitter().convert(source).where((l) => l.trim().isNotEmpty).toList();
  if (lines.length < 2) throw const FormatException('Expected header + rows in Quran CSV');
  final sep = lines.first.contains('\t') ? '\t' : ',';
  List<String> parseLine(String l) => sep == '\t' ? l.split('\t') : csvRow(l);

  final header = [
    for (final col in parseLine(lines.first.replaceFirst('\uFEFF', ''))) col.trim().toLowerCase(),
  ];
  int colIndex(List<String> names) {
    for (final n in names) {
      final i = header.indexOf(n);
      if (i >= 0) return i;
    }
    return -1;
  }

  final sCol = colIndex(const ['sura', 'surah', 'surah_id', 'sura_id', 'chapter']);
  final aCol = colIndex(const [
    'ayah',
    'aya',
    'ayah_id',
    'aya_id',
    'verse',
    'verse_id',
    'ayah_number',
  ]);
  final tCol = textColumn != null
      ? header.indexOf(textColumn.toLowerCase())
      : colIndex(const [
          'text',
          'uthmani',
          'text_uthmani',
          'simple',
          'text_imlaei',
          'arabic',
          'translation',
          'pickthall',
          'yusuf_ali',
          'saheeh',
        ]);
  if (sCol < 0 || aCol < 0 || tCol < 0) {
    throw const FormatException('Quran CSV must contain sura, ayah, and text columns');
  }
  final pageCol = colIndex(const ['page', 'mushaf_page']);
  final juzCol = colIndex(const ['juz', 'juz_number']);
  final hizbCol = colIndex(const ['hizb', 'hizb_number', 'hizb_quarter']);
  final rukuCol = colIndex(const ['ruku', 'ruku_number']);
  final sajdahCol = colIndex(const ['sajdah', 'sajda']);

  final packInfo = PackInfo.fromJson({...info.toJson(), 'references': 'plain'});
  final result = ImportResult(PackBuilder(packInfo));
  for (final raw in lines.skip(1)) {
    final cells = parseLine(raw);
    if (cells.length <= sCol || cells.length <= aCol || cells.length <= tCol) continue;
    final s = int.tryParse(cells[sCol].trim());
    final a = int.tryParse(cells[aCol].trim());
    final text = cells[tCol].trim();
    if (s == null || a == null || text.isEmpty) continue;
    final start = result.pack.tokenCount;
    addPassage(result.pack, '$s.$a', text);
    final meta = <String, Object?>{
      if (pageCol >= 0 && pageCol < cells.length && cells[pageCol].trim().isNotEmpty)
        'page': cells[pageCol].trim(),
      if (juzCol >= 0 && juzCol < cells.length && cells[juzCol].trim().isNotEmpty)
        'juz': cells[juzCol].trim(),
      if (hizbCol >= 0 && hizbCol < cells.length && cells[hizbCol].trim().isNotEmpty)
        'hizb': cells[hizbCol].trim(),
      if (rukuCol >= 0 && rukuCol < cells.length && cells[rukuCol].trim().isNotEmpty)
        'ruku': cells[rukuCol].trim(),
      if (sajdahCol >= 0 && sajdahCol < cells.length && cells[sajdahCol].trim().isNotEmpty)
        'sajdah': cells[sajdahCol].trim(),
    };
    _addStructuralAnnotations(result.pack, start, meta);
  }
  if (result.pack.passageCount == 0) {
    throw const FormatException('No valid ayahs found in Quran CSV');
  }
  return result;
}

void _addStructuralAnnotations(PackBuilder pack, int start, Map<String, Object?> data) {
  final end = pack.tokenCount;
  void addNum(String kind, List<String> keys) {
    for (final k in keys) {
      final v = data[k];
      if (v == null) continue;
      final s = '$v'.trim();
      if (s.isNotEmpty && s != 'false' && s != '0') {
        pack.annotations.add(Annotation(kind, start, end, {'n': s}));
        return;
      }
    }
  }

  addNum('page', const ['page', 'page_number']);
  addNum('juz', const ['juz', 'juz_number']);
  addNum('hizb', const ['hizb', 'hizb_number', 'hizbQuarter']);
  addNum('ruku', const ['ruku', 'ruku_number']);
  addNum('manzil', const ['manzil']);
  final sajdah = data['sajda'] ?? data['sajdah'];
  if (sajdah == true || (sajdah is Map) || (sajdah is String && sajdah.toLowerCase() == 'true')) {
    pack.annotations.add(Annotation('sajdah', start, end, const {'n': 'yes'}));
  }
}

int? _intField(Map<String, Object?> m, List<String> keys) {
  for (final k in keys) {
    final v = m[k];
    if (v is num) return v.toInt();
    if (v is String) {
      final parsed = int.tryParse(v.trim());
      if (parsed != null) return parsed;
    }
  }
  return null;
}

String _stringField(Map<String, Object?> m, List<String> keys) {
  for (final k in keys) {
    final v = m[k];
    if (v is String && v.trim().isNotEmpty) return v.trim();
  }
  return '';
}

int _compareRefs(String a, String b) {
  final pa = a.split('.');
  final pb = b.split('.');
  final s = int.parse(pa[0]).compareTo(int.parse(pb[0]));
  return s != 0 ? s : int.parse(pa[1]).compareTo(int.parse(pb[1]));
}
