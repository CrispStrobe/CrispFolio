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
  if (a['from'] case final String from) return _writeOut(library, pack, from, a);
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

/// Writes out abbreviations by what other Latin texts have, without a table.
Future<Json> _writeOut(WritableLibrary library, Pack pack, String from, Json a) async {
  final info = pack.info, limit = a['limit'] as int;
  if (a['abbreviations'] != null || a['spelling'] != null) {
    throw UserError('Use either --from or tables of abbreviations and spellings');
  }
  if (info.language.split('-').first != 'la') {
    throw UserError('--from is for Latin texts, and ${info.id} is in "${info.language}"');
  }
  final ids = from.trim() == 'all'
      ? [for (final p in correctionSources(library, info)) p.id]
      : [for (final id in from.split(',')) id.trim()];
  final others = [for (final id in ids) await library.open(id)];
  final known = others.fold(0, (n, p) => n + p.tokenCount);
  if (known < correctionWords) {
    throw UserError(
      'To write out the abbreviations of ${info.id}, Latin texts with 100,000 words or more are '
      'needed; there are $known. Try: folio works --language=la',
    );
  }
  final bytes = writeOutAbbreviations(pack, others), made = Pack.open(bytes);
  currentCancellationToken()?.throwIfCancelled();
  await library.store(bytes);
  final text = made.layer('text')!, edition = made.layer(editionLayer)!;
  final changes = <Json>[];
  var changed = 0;
  for (var t = 0; t < made.tokenCount; t++) {
    if (text.value(t) == edition.value(t)) continue;
    if (++changed > limit) continue;
    changes.add({
      'ref': made.refs[made.passageOf(t)],
      'before': text.value(t),
      'after': edition.value(t),
      'reason': 'other Latin texts',
    });
  }
  return {
    'source': _source(made.info),
    'text': info.id,
    'layer': editionLayer,
    'words': made.tokenCount,
    'changed': changed,
    'learnt_from': ids,
    'changes': changes,
    if (changed > limit) 'more': changed - limit,
  };
}

Future<Json> _collate(Library library, Json a) async {
  final base = await library.open(a['text'] as String);
  final witness = await library.open(a['witness'] as String);
  final baseLayer = a['layer'] as String;
  final witnessLayer = (a['witness_layer'] as String?) ?? baseLayer;
  if (base.layer(baseLayer) == null) {
    throw UserError('Text "${base.info.id}" has no "$baseLayer" layer');
  }
  if (witness.layer(witnessLayer) == null) {
    throw UserError('Text "${witness.info.id}" has no "$witnessLayer" layer');
  }
  final includeSpelling = _yesNo(a['spelling'] as String, 'spelling');
  final checkPunctuation = _yesNo(a['punctuation'] as String, 'punctuation');
  final limit = a['limit'] as int;

  final ref = a['ref'] as String?;
  final basePassages = ref == null ? null : _find(base, ref);
  final witnessPassages = ref == null ? null : _find(witness, ref);

  final report = collateWitnesses(
    base,
    witness,
    baseLayer: baseLayer,
    witnessLayer: witnessLayer,
    basePassages: basePassages,
    witnessPassages: witnessPassages,
    checkPunctuation: checkPunctuation,
    classifySpelling: true,
  );

  final visible = includeSpelling
      ? report.flags
      : [
          for (final f in report.flags)
            if (f.kind != CollationKind.spelling) f,
        ];
  final counts = <String, int>{};
  for (final f in visible) {
    counts[f.kind.name] = (counts[f.kind.name] ?? 0) + 1;
  }

  return {
    'source': _source(base.info),
    'witness': _source(witness.info),
    'base_layer': baseLayer,
    'witness_layer': witnessLayer,
    'base_words': report.baseWords,
    'witness_words': report.witnessWords,
    'matched_words': report.matchedBaseWords,
    'agreement': (report.agreementRate * 10000).round() / 10000,
    'total_flags': visible.length,
    'counts': counts,
    'flags': [
      for (final f in visible.take(limit))
        {
          'kind': f.kind.name,
          'base_ref': f.baseRef,
          'witness_ref': f.witnessRef,
          'base': f.baseText,
          'witness': f.witnessText,
          'context': f.context,
          if (f.detail != null) 'detail': f.detail,
        },
    ],
    if (visible.length > limit) 'more': visible.length - limit,
  };
}
