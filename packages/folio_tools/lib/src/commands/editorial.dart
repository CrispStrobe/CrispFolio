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
  final witnessRef = (a['witness_ref'] as String?) ?? ref;
  if (ref == null && witnessRef != null) {
    throw UserError('Set a base reference when comparing a selected witness passage');
  }
  final basePassages = ref == null ? null : _find(base, ref);
  final witnessPassages = witnessRef == null ? null : _find(witness, witnessRef);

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

/// The place of [words] in [passage], which must be clear.
({int start, int end}) _wordsAt(Pack pack, int passage, String words, int? nth) {
  final language = pack.info.language, text = pack.layer('text')!;
  final wanted = [for (final m in wordPattern.allMatches(words)) fold(m[0]!, language)];
  if (wanted.isEmpty) throw UserError('No words in "$words"');
  final found = [
    for (var t = pack.start(passage); t + wanted.length <= pack.end(passage); t++)
      if ([
        for (final (i, w) in wanted.indexed) fold(text.value(t + i), language) == w,
      ].every((same) => same))
        t,
  ];
  final ref = pack.refs[passage];
  if (found.isEmpty) {
    throw UserError('"$words" is not in $ref: ${pack.passageText(passage).trim()}');
  }
  if (nth == null && found.length > 1) {
    throw UserError('"$words" is ${found.length} times in $ref. Say which with nth, from 1 on.');
  }
  if (nth != null && (nth < 1 || nth > found.length)) {
    throw UserError('"$words" is ${found.length} times in $ref');
  }
  final start = found[(nth ?? 1) - 1];
  return (start: start, end: start + wanted.length);
}

/// Writes what the reader has found in witnesses into a text.
Future<Json> _reading(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), ref = a['ref'] as String;
  final passage = _find(pack, ref).first, nth = a['nth'] as int?;
  final witnesses = signsIn(a['witnesses'] as String);
  if (witnesses.isEmpty) throw UserError('Which witnesses? Give their signs, such as "M P66"');
  final where = {
    for (final key in const ['words', 'after', 'before'])
      if ((a[key] as String? ?? '').trim() case final words when words.isNotEmpty) key: words,
  };
  if (where.length != 1) {
    throw UserError(
      'Say where: words that the reading replaces, or the words after or before which it stands',
    );
  }
  final MapEntry(key: how, value: words) = where.entries.single;
  final (:start, :end) = _wordsAt(pack, passage, words, nth);
  final place = switch (how) {
    'words' => ReadingPlace.of(start, end),
    'after' => ReadingPlace.behind(pack, end - 1),
    _ when start == pack.start(passage) => ReadingPlace.before(start),
    _ => ReadingPlace.behind(pack, start - 1),
  };
  final reading = a['reading'] as String?, lost = _yesNo(a['lost'] as String, 'lost');
  final Uint8List bytes;
  if (_yesNo(a['remove'] as String, 'remove')) {
    bytes = withoutReadings(pack, witnesses, place: place);
  } else {
    if (reading == null && !lost) {
      throw UserError(
        'What do they have there? Give the reading; an empty one if they leave it out',
      );
    }
    bytes = _checked(
      () => withReadings(pack, [
        OwnReading(
          place,
          lost ? '' : reading!,
          witnesses,
          kind: lost ? NoReading.missing : a['kind'] as String?,
          note: a['note'] as String? ?? '',
          by: a['by'] as String? ?? '',
        ),
      ]),
    );
  }
  await library.store(bytes);
  final made = Pack.open(bytes), all = TextStates.of(made);
  return {
    'stored': pack.info.id,
    'ref': pack.refs[passage],
    'edition': pack.passageText(passage).trim(),
    'versions': versionsJson(all, all.versionsOf(made, passage)),
  };
}

Uint8List _checked(Uint8List Function() make) {
  try {
    return make();
  } on FormatException catch (e) {
    throw UserError(e.message);
  }
}

/// Writes down which reading of a place arose from which.
Future<Json> _arose(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), ref = a['ref'] as String;
  final passages = _find(pack, ref).toSet();
  final reading = (a['reading'] as String).trim(), from = (a['from'] as String?)?.trim();
  final words = (a['words'] as String?)?.trim();
  final remove = _yesNo(a['remove'] as String, 'remove');
  final open = _yesNo(a['open'] as String, 'open');
  if ([from != null, remove, open].where((x) => x).length != 1) {
    throw UserError('Say from which reading it arose, or open=yes or remove=yes');
  }
  String plain(String s) => fold(s, pack.info.language);
  String? shape(VariationPlace p, String text) {
    final all = [
      for (final r in p.readings)
        if (r.isText) r.text,
    ];
    return all.where((t) => t == text).firstOrNull ??
        all.where((t) => plain(t) == plain(text)).firstOrNull;
  }

  int passageOf(VariationPlace p) =>
      p.passage ?? pack.passageOf(math.min(p.start, pack.tokenCount - 1));
  final here = [
    for (final p in TextStates.of(pack).places)
      if (p.group != null && !p.loose && passages.contains(passageOf(p))) p,
  ];
  final found = [
    for (final p in here)
      if (shape(p, reading) != null &&
          (from == null || shape(p, from) != null) &&
          (words == null || plain(p.wordsOf(pack)) == plain(words)))
        p,
  ];
  if (found.isEmpty) {
    throw UserError(
      'No place in $ref has ${from == null ? 'the reading' : 'both readings'}. There are: '
      '${[
        for (final p in here) [for (final r in p.readings)
            if (r.isText) r.text.isEmpty ? '–' : r.text].join(' / '),
      ].join('; ')}',
    );
  }
  if (found.length > 1) {
    throw UserError(
      'Several places in $ref have it. Say with words what the edition has there: '
      '${[for (final p in found) p.lemmaOf(pack)].join('; ')}',
    );
  }
  final place = found.single, young = shape(place, reading)!;
  final bytes = _checked(
    () => withDescent(
      pack,
      place,
      remove
          ? null
          : [
              for (final pair in place.order)
                if (pair.$1 != young) pair,
              if (from != null) (young, shape(place, from)!),
            ],
    ),
  );
  await library.store(bytes);
  final now = TextStates.of(Pack.open(bytes)).places.firstWhere((p) => p.group == place.group);
  return {
    'stored': pack.info.id,
    'ref': pack.refs[passageOf(place)],
    'edition': place.lemmaOf(pack),
    'order': [
      for (final (young, old) in now.order) {'reading': young, 'from': old},
    ],
  };
}

/// Compares a transcript with an edition, and writes all that it has otherwise into it.
Future<Json> _witness(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), sign = (a['sign'] as String).trim();
  if (problemOfSign(sign) case final problem?) throw UserError(problem);
  final from = a['transcript'] as String?;
  if (_yesNo(a['remove'] as String, 'remove')) {
    final bytes = withoutReadings(pack, [sign]);
    await library.store(bytes);
    return {'stored': pack.info.id, 'sign': sign, 'removed': true};
  }
  if (from == null) throw UserError('Which text is the transcript? Give its id');
  final transcript = await library.open(from);
  // Two different long works would take very long. In a short text, a few variants leave no four words
  // in a row that are the same.
  if (pack.tokenCount + transcript.tokenCount > 50000 && !sharesText(pack, transcript)) {
    throw UserError('${pack.info.id} and $from do not seem to be the same work');
  }
  final readings = readingsOf(
    pack,
    transcript,
    sign,
    spelling: _yesNo(a['spelling'] as String, 'spelling'),
  );
  currentCancellationToken()?.throwIfCancelled();
  final known = pack.states.where((s) => s.id == sign).firstOrNull;
  final bytes = withReadings(
    // What was compared before does not count any more.
    Pack.open(withoutReadings(pack, [sign])),
    readings,
    states: [
      TextState(
        sign,
        kind: known?.kind ?? StateKind.witness,
        name: a['name'] as String? ?? known?.name ?? transcript.info.title,
        siglum: known?.siglum,
        base: known?.base,
        collated: true,
        sourceLinks: known?.sourceLinks ?? const [],
      ),
    ],
  );
  await library.store(bytes);
  int count(bool Function(OwnReading r) which) => readings.where(which).length;
  return {
    'stored': pack.info.id,
    'sign': sign,
    'transcript': _source(transcript.info),
    'readings': count((r) => r.kind != NoReading.missing),
    'spelling': count((r) => r.kind == 'spelling'),
    'left_out': count((r) => r.text.isEmpty && r.kind != NoReading.missing),
    'gaps': count((r) => r.kind == NoReading.missing),
  };
}
