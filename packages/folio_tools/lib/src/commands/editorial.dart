part of '../commands.dart';

const _screenKindNames = {
  'abbrev_mark': ScreenKind.abbrevMark,
  'long_s': ScreenKind.longS,
  'ligature': ScreenKind.ligature,
  'stray_script': ScreenKind.strayScript,
  'hyphen_seam': ScreenKind.hyphenSeam,
  'capital_v': ScreenKind.capitalV,
};

String _screenKindKey(ScreenKind kind) => switch (kind) {
  ScreenKind.abbrevMark => 'abbrev_mark',
  ScreenKind.longS => 'long_s',
  ScreenKind.ligature => 'ligature',
  ScreenKind.strayScript => 'stray_script',
  ScreenKind.hyphenSeam => 'hyphen_seam',
  ScreenKind.capitalV => 'capital_v',
};

bool _yesNo(String value, String name) => switch (value.toLowerCase()) {
  'yes' => true,
  'no' => false,
  _ => throw UserError('Unknown value "$value" for $name: use yes or no'),
};

Future<Json> _screen(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final layer = a['layer'] as String;
  if (pack.layer(layer) == null) {
    throw UserError('Text "${pack.info.id}" has no "$layer" layer');
  }
  Set<ScreenKind>? kinds;
  if (a['kind'] case final raw?) {
    kinds = <ScreenKind>{};
    for (final part in (raw as String).split(',')) {
      final key = part.trim().toLowerCase();
      if (key.isEmpty) continue;
      final kind = _screenKindNames[key];
      if (kind == null) {
        throw UserError('Unknown kind "$key": use ${_screenKindNames.keys.join(', ')}');
      }
      kinds.add(kind);
    }
  }
  final allow = a['allow'] == null ? const <String>{} : parseAllowList(a['allow'] as String);
  final limit = a['limit'] as int;
  final variantFloor = a['variants'] as int;

  final report = screenPack(pack, layer: layer, allow: allow, kinds: kinds);
  final candidates = variantFloor > 0
      ? spellingCandidates(pack, layer: layer, floor: variantFloor, allow: allow)
      : const <SpellingCandidate>[];

  return {
    'source': _source(pack.info),
    'layer': layer,
    'words': report.tokenCount,
    'total_findings': report.findings.length,
    'counts': {for (final e in report.counts.entries) _screenKindKey(e.key): e.value},
    'findings': [
      for (final f in report.findings.take(limit))
        {
          'ref': f.ref,
          'word': f.word,
          'kind': _screenKindKey(f.kind),
          'match': f.match,
          'detail': f.detail,
        },
    ],
    if (report.findings.length > limit) 'more_findings': report.findings.length - limit,
    'variants_total': candidates.length,
    'variants': [
      for (final c in candidates.take(limit))
        {
          'key': c.key,
          'forms': [
            for (final (form, count) in c.forms) {'form': form, 'count': count},
          ],
        },
    ],
    if (candidates.length > limit) 'more_variants': candidates.length - limit,
  };
}

Future<Json> _expand(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String);
  final List<AbbreviationRule> abbreviations;
  final List<SpellingRule> spelling;
  try {
    abbreviations = a['abbreviations'] == null
        ? const []
        : parseAbbreviationTable(a['abbreviations'] as String);
    spelling = a['spelling'] == null ? const [] : parseSpellingMap(a['spelling'] as String);
  } on FormatException catch (e) {
    throw UserError('Bad rule table: ${e.message}');
  }
  final allow = a['allow'] == null ? const <String>{} : parseAllowList(a['allow'] as String);
  final normaliseLongS = _yesNo(a['long_s'] as String, 'long_s');
  final expandLigatures = _yesNo(a['ligatures'] as String, 'ligatures');
  final normaliseCapitalV = _yesNo(a['capital_v'] as String, 'capital_v');
  final limit = a['limit'] as int;

  final result = expandDiplomatic(
    pack,
    abbreviations: abbreviations,
    spelling: spelling,
    allowNames: allow,
    normaliseLongS: normaliseLongS,
    expandLigatures: expandLigatures,
    normaliseCapitalV: normaliseCapitalV,
  );
  await library.store(result.bytes);

  return {
    'source': _source(result.pack.info),
    'text': pack.info.id,
    'layer': editionLayer,
    'words': pack.tokenCount,
    'changed': result.changes.length,
    'counts': result.countsByReason,
    'changes': [
      for (final c in result.changes.take(limit))
        {'ref': c.ref, 'before': c.before, 'after': c.after, 'reason': c.reason},
    ],
    if (result.changes.length > limit) 'more': result.changes.length - limit,
  };
}
