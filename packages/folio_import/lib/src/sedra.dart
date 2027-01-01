import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';

final _spaces = RegExp(r'\s+');
final _words = RegExp(r'(\S+)(\s*)');

String _clean(Object? value) => value is String ? value.replaceAll(_spaces, ' ').trim() : '';

int? _asInt(Object? value) => value is int ? value : null;

List<Map<String, Object?>> _readJsonl(String source) {
  final rows = <Map<String, Object?>>[];
  for (final line in const LineSplitter().convert(source)) {
    if (line.trim().isEmpty) continue;
    final Object? decoded = jsonDecode(line);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Invalid Sedra table');
    }
    rows.add(decoded);
  }
  return rows;
}

/// Imports the Sedra V Syriac lexicon tables (`CC BY-NC 4.0`, Beth Mardutho)
/// into a CrispFolio dictionary pack.
///
/// Keeps permanent Sedra lexeme IDs (`sedra:<id>`), vocalized display headwords,
/// consonantal lemmas, Semitic roots, parts of speech, multilingual glosses
/// (English, Arabic, French, Latin, Greek, etc.), etymologies, and source
/// citations (Payne Smith, Margoliouth, Brock & Kiraz, Brockelmann, Bar Bahlul,
/// etc.). Merged redirect records (`is_merged == true`) are skipped.
ImportResult importSedraV({
  required String lexemesJsonl,
  required String glossesJsonl,
  required String rootsJsonl,
  required String sourcesJsonl,
  required String categoryTypesJsonl,
  required String languagesJsonl,
  required String etymologiesJsonl,
  required PackInfo info,
}) {
  final sources = <int, String>{};
  for (final row in _readJsonl(sourcesJsonl)) {
    final id = _asInt(row['id']);
    if (id == null) continue;
    final label = _clean(row['abbreviation']);
    final fallback = _clean(row['full_name']);
    if (label.isNotEmpty || fallback.isNotEmpty) {
      sources[id] = label.isNotEmpty ? label : fallback;
    }
  }

  final categories = <int, String>{};
  for (final row in _readJsonl(categoryTypesJsonl)) {
    final id = _asInt(row['id']);
    final name = _clean(row['name']);
    if (id != null && name.isNotEmpty) categories[id] = name;
  }

  final langCodes = <int, String>{};
  final langNames = <int, String>{};
  for (final row in _readJsonl(languagesJsonl)) {
    final id = _asInt(row['id']);
    if (id == null) continue;
    final iso = _clean(row['iso_code']);
    final name = _clean(row['name']);
    if (iso.isNotEmpty) langCodes[id] = iso;
    if (name.isNotEmpty) langNames[id] = name;
  }

  final roots = <int, ({String syriac, String verbClass})>{};
  for (final row in _readJsonl(rootsJsonl)) {
    final id = _asInt(row['id']);
    final syr = _clean(row['syriac']);
    if (id != null && syr.isNotEmpty) {
      roots[id] = (syriac: syr, verbClass: _clean(row['verb_class']));
    }
  }

  final glossesByLexeme = <int, List<Map<String, Object?>>>{};
  for (final row in _readJsonl(glossesJsonl)) {
    final lexemeId = _asInt(row['lexeme_id']);
    if (lexemeId == null) continue;
    if (_clean(row['meaning']).isEmpty) continue;
    (glossesByLexeme[lexemeId] ??= []).add(row);
  }

  final etymologiesByLexeme = <int, List<Map<String, Object?>>>{};
  for (final row in _readJsonl(etymologiesJsonl)) {
    final lexemeId = _asInt(row['lexeme_id']);
    if (lexemeId == null) continue;
    if (_clean(row['source_word']).isEmpty && _clean(row['meaning']).isEmpty) {
      continue;
    }
    (etymologiesByLexeme[lexemeId] ??= []).add(row);
  }

  final pack = PackBuilder(info);
  var count = 0;

  for (final row in _readJsonl(lexemesJsonl)) {
    if (row['is_merged'] == true) continue;
    final id = _asInt(row['id']);
    final consonantal = _clean(row['syriac']);
    if (id == null || consonantal.isEmpty) continue;

    final vocalized = _clean(row['syriac_vocalized']);
    final headword = vocalized.isNotEmpty ? vocalized : consonantal;
    final pos = categories[_asInt(row['category_type_id'])];
    final rootInfo = roots[_asInt(row['root_id'])];
    final srcName = sources[_asInt(row['source_id'])];
    final srcRef = _clean(row['source_reference']);
    final sourceLabel = srcName == null ? null : (srcRef.isEmpty ? srcName : '$srcName $srcRef');

    final lexGlosses = glossesByLexeme[id];
    if (lexGlosses != null && lexGlosses.length > 1) {
      lexGlosses.sort((a, b) {
        final aIso = langCodes[_asInt(a['language_id'])] ?? '';
        final bIso = langCodes[_asInt(b['language_id'])] ?? '';
        final aEng = aIso == 'eng' ? 0 : 1;
        final bEng = bIso == 'eng' ? 0 : 1;
        if (aEng != bEng) return aEng.compareTo(bEng);
        final ao = _asInt(a['sort_order']) ?? 0;
        final bo = _asInt(b['sort_order']) ?? 0;
        if (ao != bo) return ao.compareTo(bo);
        return (_asInt(a['id']) ?? 0).compareTo(_asInt(b['id']) ?? 0);
      });
    }

    String? primaryGloss;
    final body = <String>[];
    if (lexGlosses != null && lexGlosses.isNotEmpty) {
      for (final (i, g) in lexGlosses.indexed) {
        final prefix = _clean(g['prefix']);
        final meaning = _clean(g['meaning']);
        final postfix = _clean(g['postfix']);
        final notes = _clean(g['notes']);
        final iso = langCodes[_asInt(g['language_id'])] ?? '';
        final parts = <String>[
          if (prefix.isNotEmpty) prefix,
          meaning,
          if (postfix.isNotEmpty) postfix,
        ];
        final formatted = parts.join(' ').trim();
        if (formatted.isEmpty) continue;
        primaryGloss ??= formatted;
        final gSrc = sources[_asInt(g['source_id'])];
        final langTag = iso.isNotEmpty && iso != 'eng' ? '[$iso] ' : '';
        final notePart = notes.isEmpty ? '' : ' ($notes)';
        final srcPart = (gSrc != null && gSrc != srcName) ? ' [$gSrc]' : '';
        body.add('${i + 1}. $langTag$formatted$notePart$srcPart');
      }
    }

    final metaParts = <String>[
      ?pos,
      if (rootInfo != null)
        rootInfo.verbClass.isEmpty
            ? 'Root: ${rootInfo.syriac}'
            : 'Root: ${rootInfo.syriac} (${rootInfo.verbClass})',
    ];
    if (metaParts.isNotEmpty) {
      body.insert(0, metaParts.join(' · '));
    }

    final lexEtyms = etymologiesByLexeme[id];
    if (lexEtyms != null && lexEtyms.isNotEmpty) {
      lexEtyms.sort((a, b) {
        final ao = _asInt(a['sort_order']) ?? 0;
        final bo = _asInt(b['sort_order']) ?? 0;
        return ao != bo ? ao.compareTo(bo) : (_asInt(a['id']) ?? 0).compareTo(_asInt(b['id']) ?? 0);
      });
      final eParts = <String>[];
      for (final e in lexEtyms) {
        final lName = langNames[_asInt(e['language_id'])] ?? '';
        final word = _clean(e['source_word']);
        final meaning = _clean(e['meaning']);
        final piece = [
          if (lName.isNotEmpty) lName,
          if (word.isNotEmpty) word,
          if (meaning.isNotEmpty) '‘$meaning’',
        ].join(' ');
        if (piece.isNotEmpty) eParts.add(piece);
      }
      if (eParts.isNotEmpty) body.add('Etym.: ${eParts.join('; ')}');
    }

    final translit = _clean(row['translit_hugoye']);
    if (translit.isNotEmpty) body.add('Translit.: $translit');
    if (sourceLabel != null) body.add('Source: $sourceLabel');
    if (body.isEmpty) body.add(consonantal);

    final entryId = 'sedra:$id';
    pack.passage(entryId);
    pack.annotations.add(
      Annotation('head', pack.tokenCount, pack.tokenCount, {
        'text': headword,
        'gloss': ?primaryGloss,
      }),
    );
    pack.token(
      headword,
      after: '\n',
      layers: {
        'lemma': consonantal,
        'entry-id': entryId,
        'pos': ?pos,
        'root': ?rootInfo?.syriac,
        'gloss': ?primaryGloss,
        'source': ?sourceLabel,
      },
    );
    for (final line in body) {
      for (final m in _words.allMatches(line)) {
        pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
      }
      pack.append('\n');
    }
    count++;
  }

  if (count == 0) throw const FormatException('Invalid Sedra file');
  return ImportResult(pack);
}
