part of '../commands.dart';

Future<Json> _word(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final order = a['readings'] as String?;
  if (order != null && !const {'classical', 'modern'}.contains(order)) {
    throw UserError('Use --readings=classical or --readings=modern');
  }
  final only = a['word'] == null ? null : fold(a['word'] as String, pack.info.language);
  final words = [
    for (final p in _find(pack, a['ref'] as String).take(20))
      for (var t = pack.start(p); t < pack.end(p); t++)
        if (only == null || pack.layer('form')!.value(t) == only) _analysis(pack, t, order),
  ];
  return {'source': _source(pack.info), 'words': words};
}

/// The model that [id] names, if it is not just yes or no.
MarkModel? _markModel(Library library, String language, String id) {
  if (id == 'no') return null;
  if (id == 'yes') return markModelFor(library, language);
  final models = markModelsFor(language);
  final model = id == 'mishnah' && models.any((m) => m.id == mishnahRules.id)
      ? mishnahRules
      : models.where((m) => m.id == id).firstOrNull;
  if (model == null) {
    throw UserError(
      'Unknown value "$id" for model: use ${['yes', 'no', for (final m in models) m.id].join(', ')}',
    );
  }
  if (library is! MarkingLibrary || !library.installedModels.contains(model.id)) {
    throw UserError('The model "$id" is not installed. Get it with: folio get ${model.id}');
  }
  return model;
}

Future<Json> _marks(Library library, Json a) async {
  final given = a['words'] as String?, id = a['text'] as String?, ref = a['ref'] as String?;
  if ((given == null) == (id == null) || (id == null) != (ref == null)) {
    throw UserError('Give either the words to mark, or a text and a place in it');
  }
  final pack = id == null ? null : await library.open(id);
  final found = pack == null ? const <int>[] : _find(pack, ref!), limit = a['limit'] as int;
  final parts = pack == null
      ? [given!]
      : [for (final p in found.take(limit)) pack.text(pack.start(p), pack.end(p)).trim()];
  final language =
      a['language'] as String? ?? pack?.info.language ?? languageToMark(parts.join(' '));
  if (!hasOptionalMarks(language)) {
    throw UserError('Marks can be added to Hebrew, Arabic and Ancient Greek, not to "$language"');
  }
  final accents = a['accents'] as String;
  if (!const {'yes', 'no'}.contains(accents)) {
    throw UserError('Unknown value "$accents" for accents: use yes or no');
  }
  final caseEndings = _wantsCaseEndings(a);
  final stripCase = !caseEndings && hasCaseEndings(language);
  String formatWord(String text) => stripCase ? withoutArabicCaseEndings(text) : text;
  final model = _markModel(library, language, a['model'] as String);
  // Who names one wants that alone.
  final helper = a['model'] == 'yes' ? helperOf(library, model, language) : null;
  final read = model == null
      ? const <List<Reading>>[]
      : await readMarks(library as MarkingLibrary, model, parts, helper: helper);
  final wanted = markSources(
    library,
    language,
    from: (a['from'] as String?)?.split(',').map((s) => s.trim()).toList(),
    but: id,
  );
  final (marker, sources, left) = await markerFor(
    library,
    language,
    wanted,
    optional: model != null && a['from'] == null,
  );
  final editions = [for (final s in wanted) await library.open(s)];
  final sure = model != null && model.rules ? marker.sureAgainstRules(parts) : sureShare;
  return {
    'language': language,
    if (pack != null) 'source': _source(pack.info),
    'passages': [
      for (final (i, part) in parts.indexed)
        () {
          final quoted = quotedIn(editions, part);
          final words = marker.restore(
            part,
            quoted: quoted,
            accents: accents == 'yes',
            model: model == null ? const [] : read[i],
            sure: sure,
            surer: model?.surer ?? false,
            rules: model?.rules ?? false,
            overrules: model?.overrules ?? false,
          );
          final resolved = [
            for (final w in words)
              if (stripCase && w.readings.isNotEmpty)
                () {
                  final readings = readingsWithoutArabicCaseEndings(
                    w.readings,
                    byModel: w.marking == Marking.modelled,
                  );
                  return (word: w, text: readings.first.text, readings: readings);
                }()
              else
                (word: w, text: formatWord(w.text), readings: w.readings),
          ];
          return {
            'ref': ?(pack == null ? null : pack.refs[found[i]]),
            'text': resolved.map((r) => r.text).join(),
            'words': [
              for (final r in resolved)
                if (r.word.marking case final marking?)
                  {
                    'text': r.text,
                    'marks': marking.name,
                    if (r.word.quoted case final q?) 'edition': quoted.indexOf(q),
                    // There is no doubt about what stands there already.
                    if (marking != Marking.kept && r.readings.isNotEmpty) ...{
                      if (marking == Marking.modelled && model?.uncalibrated == true)
                        'uncalibrated': true
                      else
                        'share': (r.readings.first.share * 1000).round() / 1000,
                      if (r.readings.first.share < sureShare) 'doubtful': true,
                      'other': ?_others(r.readings),
                    },
                  },
            ],
            if (quoted.isNotEmpty)
              'editions': [
                for (final q in quoted)
                  {
                    'source': _source(q.pack.info),
                    'ref': q.ref,
                    'words': q.count,
                    if (q.places.length > 1) 'other_places': q.places.length - 1,
                  },
              ],
          };
        }(),
    ],
    if (found.length > limit) 'more': found.length - limit,
    'learnt_from': [for (final s in sources) _source(s)],
    'learnt_words': marker.words,
    if (left > 0) 'texts_not_used': left,
    if (model != null)
      'model': {'title': model.title, 'credit': model.credit, 'licence': model.licence},
    if (helper != null)
      'second_model': {'title': helper.title, 'credit': helper.credit, 'licence': helper.licence},
    'note': 'Where no edition is named, a program chose the marks.',
  };
}

Future<Json> _correct(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), info = pack.info;
  final as = a['id'] as String? ?? correctedId(info);
  final from =
      (a['from'] as String?)?.split(',').map((s) => s.trim()).toList() ??
      [for (final p in correctionSources(library, info)) p.id];
  final others = [for (final id in from) await library.open(id)];
  final known = others.fold(0, (n, p) => n + p.tokenCount);
  if (known < correctionWords) {
    throw UserError(
      'To correct ${info.id}, texts in the same language with 100,000 words or more are needed; '
      'there are $known. Try: folio works --language=${info.language}',
    );
  }
  final bytes = correctMisreadings(pack, others, id: as), made = Pack.open(bytes);
  currentCancellationToken()?.throwIfCancelled();
  await library.store(bytes);
  final read = made.layer(misreadLayer)!, text = made.layer('text')!;
  final changes = <(String, String), int>{};
  for (var t = 0; t < made.tokenCount; t++) {
    if (read.value(t).isEmpty) continue;
    changes.update((read.value(t), text.value(t)), (n) => n + 1, ifAbsent: () => 1);
  }
  final most = changes.entries.toList()..sort((x, y) => y.value - x.value);
  return {
    'stored': as,
    'words': made.tokenCount,
    'corrected': changes.values.fold<int>(0, (x, y) => x + y),
    'learnt_from': [for (final p in others) p.info.id],
    'most_often': [
      for (final MapEntry(key: (read, printed), value: times) in most.take(20))
        {'read': read, 'printed': printed, 'times': times},
    ],
  };
}

Future<Json> _addMarks(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final pack = await library.open(a['text'] as String), info = pack.info;
  if (!hasOptionalMarks(info.language)) {
    throw UserError(
      'Marks can be added to Hebrew, Arabic and Ancient Greek, not to "${info.language}"',
    );
  }
  if (!lacksMarks(pack)) throw UserError('${info.id} is written with marks already');
  final sources = markSources(
    library,
    info.language,
    from: (a['from'] as String?)?.split(',').map((s) => s.trim()).toList(),
    but: info.id,
  );
  final model = _markModel(library, info.language, a['model'] as String);
  final helper = a['model'] == 'yes' ? helperOf(library, model, info.language) : null;
  final read = model == null
      ? null
      : await readByModel(library as MarkingLibrary, model, pack, helper: helper);
  final bytes = addMarks(pack, [for (final s in sources) await library.open(s)], model: read);
  currentCancellationToken()?.throwIfCancelled();
  await library.store(bytes);
  final marked = Pack.open(bytes);
  final all = [for (var t = 0; t < marked.tokenCount; t++) ?AddedMarks.of(marked, t)];
  int count(bool Function(AddedMarks m) test) => all.where(test).length;
  return {
    'text': info.id,
    'words': pack.tokenCount,
    'quoted': count((m) => m.edition != null),
    'chosen': count((m) => m.share != null),
    'doubtful': count((m) => m.doubtful),
    'unknown': count((m) => m.unknown),
    'by_model': ?(model == null ? null : count((m) => m.byModel)),
    'learnt_from': sources,
  };
}

/// Lists the words of a passage with other readings, or stores one of these.
Future<Json> _chooseReading(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), info = pack.info;
  if (pack.layer(marksLayer) == null) {
    throw UserError('No marks were added to this text. Try: folio add-marks ${info.id}');
  }
  final passages = _find(pack, a['ref'] as String);
  final wanted = a['reading'] as String?;
  if (wanted == null) {
    Json said(int t, AddedMarks m) => {
      'text': shownWholeWord(pack, t),
      if (isUncalibratedMark(info, m)) 'uncalibrated': true else 'share': ?m.share,
      if (m.chosen) 'chosen': true,
      'other': [
        for (final (text, share) in m.others)
          {'text': text, if (share > 0) 'share': share else if (!m.chosen) 'by': 'model'},
      ],
    };
    return {
      'text': info.id,
      'passages': [
        for (final p in passages)
          if ([
                for (final t in wordStarts(pack, p))
                  if (AddedMarks.of(pack, t) case final m? when m.others.isNotEmpty) said(t, m),
              ]
              case final words when words.isNotEmpty)
            {'ref': pack.refs[p], 'words': words},
      ],
    };
  }
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final found = [
    for (final p in passages)
      for (final t in wordStarts(pack, p))
        if (AddedMarks.of(pack, t) case final m?)
          for (final (text, _) in m.others)
            if (compose(text) == compose(wanted)) (t, text),
  ];
  if (found.isEmpty) {
    throw UserError(
      'No word there can be read $wanted. To list the readings: '
      'folio choose-reading ${info.id} "${a['ref']}"',
    );
  }
  final which = a['which'] as int?;
  if (which == null && found.length > 1) {
    throw UserError('${found.length} words there can be read so. Say which one: --which=1');
  }
  if (which != null && (which < 1 || which > found.length)) {
    throw UserError('Only ${found.length} words there can be read so');
  }
  final (token, reading) = found[(which ?? 1) - 1];
  var bytes = withReading(pack, [token], reading);
  final alike = placesLikeChosen(Pack.open(bytes), token).doubtful;
  final all = a['everywhere'] == 'yes';
  if (all && alike.isNotEmpty) bytes = withReading(pack, [token, ...alike], reading);
  currentCancellationToken()?.throwIfCancelled();
  await library.store(bytes);
  forgetMarkers(library);
  return {
    'text': info.id,
    'reading': reading,
    'places': 1 + (all ? alike.length : 0),
    if (!all && alike.isNotEmpty) 'alike': alike.length,
  };
}

String _showChosen(Json r) {
  String said(Json w) => [
    w['text'],
    if (w['share'] case final num s) '(${(s * 100).round()} %)',
    if (w['by'] == 'model') '(by the model)',
    if (w['chosen'] == true) '(chosen)',
    if (w['uncalibrated'] == true) '(uncalibrated)',
  ].join(' ');
  if (r['reading'] == null) {
    final lines = [
      for (final p in _list(r, 'passages'))
        for (final w in _list(p, 'words'))
          '${p['ref']}  ${[w, ..._list(w, 'other')].map(said).join(', or ')}',
    ];
    return lines.isEmpty ? 'No word there has another reading' : lines.join('\n');
  }
  return [
    '${r['reading']} is now shown at ${r['places']} ${r['places'] == 1 ? 'place' : 'places'} '
        'of ${r['text']}.',
    if (r['alike'] case final n?)
      'The word was read the same way at $n more doubtful ${n == 1 ? 'place' : 'places'}; '
          'to change ${n == 1 ? 'it' : 'them'}, too: --everywhere=yes',
  ].join('\n');
}

String showMarks(Json r) {
  final out = <String>[];
  for (final p in _list(r, 'passages')) {
    out.add('${p['ref'] == null ? '' : '${p['ref']}  '}${p['text']}');
    final words = _list(p, 'words');
    for (final e in _list(p, 'editions')) {
      final source = e['source']! as Json;
      out.add(
        '${e['words']} words after ${source['title']}, ${e['ref']}'
        '${e['other_places'] == null ? '' : ' and ${e['other_places']} other places'}'
        ' (${source['licence']})',
      );
    }
    final doubtful = [
      for (final w in words)
        if (w['doubtful'] == true)
          '  ${w['text']} (${w['uncalibrated'] == true ? 'uncalibrated' : _percent(w)})'
              '${w['other'] == null ? '' : ', or ${[for (final o in _list(w, 'other')) '${o['text']} (${o['share'] == null ? 'by the model' : _percent(o)})'].join(', ')}'}',
    ];
    if (doubtful.isNotEmpty) out.addAll(['Doubtful:', ...doubtful]);
    final unknown = {
      for (final w in words)
        if (w['marks'] == Marking.unknown.name) w['text'],
    };
    if (unknown.isNotEmpty) out.add('Never seen: ${unknown.join(', ')}');
    out.add('');
  }
  if (r['more'] != null) out.add('… ${r['more']} more');
  final sources = _list(r, 'learnt_from');
  out.add(
    sources.isEmpty
        ? '${r['note']}'
        : '${r['note']} Learnt from ${r['learnt_words']} words: '
              '${[for (final s in sources.take(8)) '${s['title']} (${s['licence']})'].join(', ')}'
              '${sources.length > 8 ? ' and ${sources.length - 8} more' : ''}.'
              '${r['texts_not_used'] == null ? '' : ' ${r['texts_not_used']} more texts were not needed.'}',
  );
  final byModel = {
    for (final p in _list(r, 'passages'))
      for (final w in _list(p, 'words'))
        if (w['marks'] == Marking.modelled.name) w['text'],
  };
  if (byModel.isNotEmpty) {
    final by = [
      for (final m in ['model', 'second_model']) ?(r[m] as Json?)?['credit'],
    ];
    out.add('By ${by.join(', and ')}: ${byModel.join(', ')}');
  }
  if (r['source'] != null) out.add(_credit(r));
  out.addAll({
    for (final p in _list(r, 'passages'))
      for (final e in _list(p, 'editions')) _credit(e),
  });
  return out.join('\n');
}

String _percent(Json reading) => '${((reading['share']! as num) * 100).round()} %';

/// What else a word may be. Without a share if only a model thinks so.
List<Json>? _others(List<Reading> readings) {
  final out = [
    for (final r in otherReadings(readings))
      if (r.share == 0)
        {'text': r.text, 'by_model': true}
      else
        {'text': r.text, 'share': (r.share * 1000).round() / 1000},
  ];
  return out.isEmpty ? null : out;
}

/// Stored CAMeL readings in the edition's original order.
List<Json> decodeArabicCandidates(String raw) {
  try {
    final value = jsonDecode(raw);
    if (value is List<Object?>) return value.whereType<Json>().toList();
  } on FormatException {
    return const [];
  }
  return const [];
}

/// Use the same default as the word pane, including a reader's explicit choice.
({String? form, ArabicPronounAnalysis? split, String? mood, Json? reading}) arabicReadingPreview(
  Pack pack,
  int token,
  List<Json> forms, {
  String? live,
}) {
  final ranked = arabicCandidates(pack, token, forms, modern: false, live: live);
  final reading = _firstArabicReading(
    pack.layer('text')!.value(token),
    ranked.candidates,
    ranked.chosen,
  );
  return (
    reading: reading,
    form: reading?['diac'] as String?,
    split: reading == null ? null : arabicPronounAnalysis(reading),
    mood: reading == null ? null : arabicVerbMood(reading),
  );
}

/// Only segment an analyzer-selected function word. A spelling such as
/// ولم can also represent a lexical word with a real three-letter root.
typedef ArabicParticle = ({String? prefix, String lemma, String pos, String? mood});

ArabicParticle? arabicParticle(Json? reading) {
  final pos = reading?['pos'];
  final lex = reading?['lex'], form = reading?['diac'];
  if (pos is! String ||
      lex is! String ||
      form is! String ||
      !(pos.startsWith('part_') || const {'part', 'prep', 'conj', 'conj_sub'}.contains(pos))) {
    return null;
  }
  final stem = fold(lex, 'ar');
  if (stem.isEmpty) return null;
  final prefix = form.startsWith('وَ')
      ? 'وَ'
      : form.startsWith('فَ')
      ? 'فَ'
      : null;
  final bare = fold(form, 'ar');
  if (bare != stem && (prefix == null || bare != '${prefix[0]}$stem')) return null;
  return (
    prefix: bare == stem ? null : prefix,
    lemma: lex,
    pos: pos,
    mood: pos != 'part_neg'
        ? null
        : switch (stem) {
            'لم' => 'jussive',
            'لن' => 'subjunctive',
            _ => null,
          },
  );
}

/// CAMeL's i also occurs on perfect forms in existing packs. Only
/// display moods with unambiguous labels in the stored feature subset.
String? arabicVerbMood(Json reading) => reading['pos'] != 'verb'
    ? null
    : switch (reading['mod']) {
        'j' => 'jussive',
        's' => 'subjunctive',
        _ => null,
      };

Json? _firstArabicReading(String source, List<Json> forms, String? chosen) {
  for (final c in forms) {
    final form = c['diac'];
    if (form is String &&
        (chosen == null
            ? compatibleArabicReading(source, form)
            : sameArabicReading(form, chosen))) {
      return c;
    }
  }
  return null;
}

const _locatives = {'في': 'فِي', 'وفي': 'وَفِي', 'ففي': 'فَفِي'};
const _said = {'قلت': 'قُلْتُ', 'وقلت': 'وَقُلْتُ', 'فقلت': 'فَقُلْتُ'};
const _beforeGenitive = {..._locatives, 'عن': 'عَنْ', 'وعن': 'وَعَنْ', 'من': 'مِنْ'};

const _governors = {
  'لم': ('لَمْ', 'part_neg', 'j'),
  'ولم': ('وَلَمْ', 'part_neg', 'j'),
  'فلم': ('فَلَمْ', 'part_neg', 'j'),
  'لن': ('لَنْ', 'part_neg', 's'),
  'ولن': ('وَلَنْ', 'part_neg', 's'),
  'فلن': ('فَلَنْ', 'part_neg', 's'),
  'أن': ('أَنْ', 'conj_sub', 's'),
  'وأن': ('وَأَنْ', 'conj_sub', 's'),
  'فأن': ('فَأَنْ', 'conj_sub', 's'),
};

// Both sides of the pair must support the same analysis. In particular,
// أَنَّ before a noun and interrogative لِمَ do not govern these moods.
int _governedReading(Pack pack, int token, List<Json> forms, int left) {
  final words = pack.layer('text')!;
  final rule = _governors[words.value(left)]!;
  final right = left + 1;
  final other = token == left ? right : left;
  final raw = pack.layer('camelCandidates')?.value(other);
  if (raw == null || raw.isEmpty) return -1;
  final adjacent = decodeArabicCandidates(raw);
  if (!_canRankArabic(adjacent)) return -1;
  final chosen = AddedMarks.of(pack, other)?.chosen == true ? shownWholeWord(pack, other) : null;
  final particles = token == left ? forms : adjacent;
  final verbs = token == right ? forms : adjacent;
  final particle = _firstArabicReading(
    words.value(left),
    particles,
    token == right ? chosen : null,
  );
  // After إلى the ranker sometimes invents a genitive proper name أنٍ.
  // Require the complete construction and a matching subjunctive below.
  final until =
      particle?['pos'] == 'noun_prop' &&
      words.value(left) == 'أن' &&
      left > pack.start(pack.passageOf(left)) &&
      words.value(left - 1) == 'إلى' &&
      pack.layer('after')!.value(left - 1).trim().isEmpty &&
      pack.layer('after')!.value(left - 1).isNotEmpty;
  if ((!until && particle?['pos'] != rule.$2) ||
      (token == right && chosen != null && chosen != rule.$1)) {
    return -1;
  }
  final p = particles.indexWhere((c) => c['diac'] == rule.$1 && c['pos'] == rule.$2);
  if (p < 0) return -1;
  final source = words.value(right);
  final verb = _firstArabicReading(source, verbs, token == left ? chosen : null);
  if (verb == null ||
      verb['pos'] != 'verb' ||
      verb['lex'] is! String ||
      !const {'i', 's', 'j'}.contains(verb['mod'])) {
    return -1;
  }
  bool eligible(Json c) {
    final form = c['diac'];
    return c['mod'] == rule.$3 &&
        form is String &&
        (token != left || chosen == null || sameArabicReading(form, chosen)) &&
        compatibleArabicReading(source, form) &&
        const ['pos', 'root', 'num'].every((key) => c[key] == verb[key]);
  }

  if (_verbConstruction(pack, right, verb) case final frame?) {
    final preferred = verbs.indexWhere(
      (c) =>
          c['lex'] == frame.lemma &&
          c['vox'] == frame.voice &&
          (c['gen'] == verb['gen'] || (source.startsWith('أ') && c['gen'] == 'u')) &&
          eligible(c),
    );
    if (preferred >= 0) return token == left ? p : preferred;
  }
  final v = verbs.indexWhere(
    (c) => const ['lex', 'vox', 'gen'].every((key) => c[key] == verb[key]) && eligible(c),
  );
  if (v < 0) return -1;
  return token == left ? p : v;
}

bool _canRankArabic(List<Json> forms) =>
    forms.isNotEmpty && forms.every((c) => c['modernOrder'] is int && c['nativeRank'] is int);

const _closedReadings = {
  'إلا': ('إِلَّا', 'part_restrict'),
  'إنما': ('إِنَّمَا', 'part_restrict'),
  'هو': ('هُوَ', 'pron'),
  'هي': ('هِيَ', 'pron'),
};

// Require the analysis with shadda. Bare إن can also be conditional.
const _nominalParticles = {
  'أن': ('أَنَّ', 'conj_sub'),
  'وأن': ('وَأَنَّ', 'conj_sub'),
  'فأن': ('فَأَنَّ', 'conj_sub'),
  'إن': ('إِنَّ', 'verb_pseudo'),
  'وإن': ('وَإِنَّ', 'verb_pseudo'),
  'فإن': ('فَإِنَّ', 'verb_pseudo'),
};

int _accusative(String source, List<Json> forms, Json top) {
  if (top['lex'] == null || top['cas'] != 'n') return -1;
  return forms.indexWhere((c) {
    final form = c['diac'];
    return c['cas'] == 'a' &&
        form is String &&
        compatibleArabicReading(source, form) &&
        const ['pos', 'lex', 'root', 'num', 'gen'].every((key) => c[key] == top[key]);
  });
}

final _attachedAnna = RegExp(r'^[وفبل]?أن(?:ه|ها|هما|هم|هن|ي|نا)$');
const _reportingPredicates = {
  'علم',
  'اعلم',
  'يعلم',
  'تعلم',
  'علمت',
  'أعلم',
  'ظن',
  'ظننت',
  'يظن',
  'فيظن',
  'ويظن',
  'يزعم',
  'تزعم',
  'ويزعم',
  'زعم',
  'يزعمون',
  'يدعي',
  'يدعون',
  'اعتقد',
  'يعتقد',
  'عرف',
  'يعرف',
};

const _basmala = ['بسم', 'الله', 'الرحمن', 'الرحيم'];
const _basmalaForms = ['بِسْمِ', 'اللَّٰهِ', 'الرَّحْمَٰنِ', 'الرَّحِيمِ'];

/// A soft preference among attested readings, never a new vocalization.
/// Adjacency rules stay within one passage and never cross punctuation.
int _classicalPreference(Pack pack, int token, List<Json> forms) {
  final words = pack.layer('text')!, after = pack.layer('after')!;
  final source = words.value(token);
  final expected = _beforeGenitive[source];
  final said = _said[source];
  final previous = token == 0 ? '' : words.value(token - 1);
  final closed = _closedReadings[source];
  final counted =
      _countedPeriods.containsKey(source) &&
      _hundredsAndThousands.containsKey(previous) &&
      token >= 2 &&
      _quantifiers.contains(words.value(token - 2));
  final outer =
      forms.first['cas'] == 'g' && token + 1 < pack.tokenCount && words.value(token + 1) == 'كل';
  final modifierOfQuantified =
      forms.first['pos'] == 'adj' && token >= 2 && words.value(token - 2) == 'كل';
  final quantified = _quantifiers.contains(source) || _quantifiers.contains(previous);
  final definite = source.startsWith('ال');
  final phraseStart = _constructPreps.containsKey(source)
      ? token
      : _demonstratives.containsKey(source) && token > 0
      ? token - 1
      : definite && _demonstratives.containsKey(previous) && token >= 2
      ? token - 2
      : null;
  final construct =
      !definite &&
      (forms.first['cas'] == 'g' ||
          _constructPreps.containsKey(previous) ||
          (token >= 2 && _constructPreps.containsKey(words.value(token - 2))));
  final invocation = _basmala.indexOf(source);
  final head = definite && _nominalParticles.containsKey(previous);
  final modifier =
      definite &&
      previous.startsWith('ال') &&
      token >= 2 &&
      _nominalParticles.containsKey(words.value(token - 2));
  final clause =
      source == 'من' ||
      _conditionalIn.containsKey(source) ||
      _relativeObjects.containsKey(source) ||
      _among.containsKey(source);
  final attached = _attachedAnna.hasMatch(source);
  final introductory = source == 'أما' || (source == 'بعد' && previous == 'أما');
  if (!outer &&
      !modifierOfQuantified &&
      source != 'القبلة' &&
      !counted &&
      !quantified &&
      !clause &&
      phraseStart == null &&
      !attached &&
      !introductory &&
      !_adverbs.containsKey(source) &&
      !_adverbs.containsKey(previous) &&
      !_accompaniment.containsKey(source) &&
      expected == null &&
      said == null &&
      closed == null &&
      invocation < 0 &&
      source != 'العالم' &&
      !head &&
      !modifier &&
      !_governors.containsKey(source) &&
      !_governors.containsKey(previous) &&
      !const {'لا', 'ولا', 'فلا', 'بد', 'ما'}.contains(source) &&
      !construct) {
    return -1;
  }
  final top = _firstArabicReading(source, forms, null);
  if (top == null) return -1;
  final passage = pack.passageOf(token);
  bool joined(int left) =>
      left >= pack.start(passage) &&
      left + 1 < pack.end(passage) &&
      after.value(left).isNotEmpty &&
      after.value(left).trim().isEmpty;
  Json? neighbor(int at) {
    final raw = pack.layer('camelCandidates')?.value(at);
    if (raw == null || raw.isEmpty) return null;
    final chosen = AddedMarks.of(pack, at)?.chosen == true ? shownWholeWord(pack, at) : null;
    return _firstArabicReading(words.value(at), decodeArabicCandidates(raw), chosen);
  }

  if (source == 'القبلة') {
    final rank = _prayerDirection(pack, token, forms, joined);
    if (rank >= 0) return rank;
  }
  if (_constructPreps.containsKey(source) &&
      joined(token) &&
      joined(token + 1) &&
      words.value(token + 2) == 'كل') {
    final rank = _quantifierReading(pack, token, forms, token + 2, joined, neighbor);
    if (rank >= 0) return rank;
  }
  if ((counted ||
          modifierOfQuantified ||
          (source == 'من' && token >= 2 && words.value(token - 2) == 'وكل')) &&
      joined(token - 2) &&
      joined(token - 1)) {
    final rank = _quantifierReading(pack, token, forms, token - 2, joined, neighbor);
    if (rank >= 0) return rank;
  }
  if (quantified ||
      (outer && joined(token)) ||
      (_constructPreps.containsKey(source) &&
          joined(token) &&
          _quantifiers.contains(words.value(token + 1)))) {
    final at = _quantifiers.contains(source)
        ? token
        : _quantifiers.contains(previous)
        ? token - 1
        : token + 1;
    final rank = _quantifierReading(pack, token, forms, at, joined, neighbor);
    if (rank >= 0) return rank;
  }
  if (clause) {
    final rank = _clauseReading(pack, token, forms, top, joined, neighbor);
    if (rank >= 0) return rank;
  }
  if (phraseStart != null && (token == phraseStart || joined(token - 1))) {
    final rank = _demonstrativePhrase(pack, token, forms, phraseStart, joined);
    if (rank >= 0) return rank;
  }

  // CAMeL can rank a guessed proper name or an imperative (أَنْهِ,
  // ‘finish!’) over أَنَّهُ. For verbs require a reporting or cognitive
  // predicate, and always require a following clause in this passage.
  if (attached &&
      !_governors.containsKey(previous) &&
      joined(token) &&
      joined(token - 1) &&
      (top['pos'] == 'noun_prop' ||
          (top['pos'] == 'verb' && _reportingPredicates.contains(previous)))) {
    final index = forms.indexWhere(
      (c) =>
          c['lex'] == 'أَنَّ' &&
          arabicPronounAnalysis(c) != null &&
          compatibleArabicReading(source, c['diac'] as String),
    );
    if (index >= 0) return index;
  }
  if (introductory) {
    final left = source == 'أما' ? token : token - 1;
    if (joined(left) && words.value(left + 1) == 'بعد' && after.value(left + 1).contains(':')) {
      final other = token == left ? left + 1 : left;
      if (AddedMarks.of(pack, other)?.chosen == true &&
          !sameArabicReading(shownWholeWord(pack, other), token == left ? 'بَعْدُ' : 'أَمَّا')) {
        return -1;
      }
      return forms.indexWhere(
        (c) => token == left
            ? sameArabicReading(c['diac'], 'أَمَّا') && c['pos'] == 'part_focus'
            : c['diac'] == 'بَعْدُ' && c['pos'] == 'noun',
      );
    }
  }
  if (_accompaniment.containsKey(source) &&
      top['lex'] == 'مَع' &&
      top['pos'] == 'noun' &&
      !(joined(token - 1) && _constructPreps.containsKey(previous))) {
    return forms.indexWhere(
      (c) =>
          c['diac'] == _accompaniment[source] &&
          c['lex'] == 'مَع' &&
          c['pos'] == 'noun' &&
          c['cas'] == 'a',
    );
  }
  if (_adverbs.containsKey(source) && joined(token)) {
    final rank = _adverbPreference(pack, token, forms, token, joined, neighbor);
    if (rank >= 0) return rank;
  }
  if (_adverbs.containsKey(previous) && joined(token - 1)) {
    final rank = _adverbPreference(pack, token, forms, token - 1, joined, neighbor);
    if (rank >= 0) return rank;
  }

  if (invocation >= 0) {
    final start = token - invocation;
    bool matchesInvocation() {
      if (start < pack.start(passage) || start + _basmala.length > pack.end(passage)) return false;
      for (var i = 0; i < _basmala.length; i++) {
        final at = start + i;
        if ((i > 0 && !joined(at - 1)) || words.value(at) != _basmala[i]) return false;
        if (AddedMarks.of(pack, at)?.chosen == true &&
            !sameArabicReading(shownWholeWord(pack, at), _basmalaForms[i])) {
          return false;
        }
      }
      return true;
    }

    if (matchesInvocation()) {
      return forms.indexWhere(
        (c) => c['cas'] == 'g' && sameArabicReading(c['diac'], _basmalaForms[invocation]),
      );
    }
  }

  // The unvocalized spelling العالم admits both a person and the world.
  // Limit sense changes to strong collocations with explicit case evidence.
  if (source == 'العالم' && joined(token - 1) && const {'noun', 'noun_prop'}.contains(top['pos'])) {
    bool followedBy(List<String> tail) {
      for (var i = 0; i < tail.length; i++) {
        if (!joined(token + i) || words.value(token + i + 1) != tail[i]) return false;
      }
      return true;
    }

    String? sense;
    final governed = _nominalParticles[previous];
    if (governed != null && top['cas'] == 'n') {
      final particle = neighbor(token - 1);
      if (particle?['diac'] == governed.$1 && particle?['pos'] == governed.$2) {
        if (followedBy(const ['لم', 'يزل', 'موجودا'])) sense = 'عَالَم';
        if (followedBy(const ['اتخذ', 'علمه'])) sense = 'عَالِم';
      }
    } else if (top['cas'] == 'g') {
      if (previous == 'هيئة' &&
          joined(token - 2) &&
          const {'علم', 'وعلم'}.contains(words.value(token - 2))) {
        sense = 'عَالَم';
      }
      if (previous == 'على' && followedBy(const ['الراسخ'])) sense = 'عَالِم';
    }
    if (sense != null) {
      final index = forms.indexWhere(
        (c) =>
            c['pos'] == 'noun' &&
            c['lex'] == sense &&
            c['cas'] == (governed == null ? 'g' : 'a') &&
            c['diac'] is String &&
            compatibleArabicReading(source, c['diac'] as String),
      );
      if (index >= 0) return index;
    }
  }

  if ((head || modifier) && joined(token - 1)) {
    final left = token - (head ? 1 : 2);
    if (!joined(left)) return -1;
    final rule = _nominalParticles[words.value(left)]!;
    final particle = neighbor(left);
    if (particle?['diac'] != rule.$1 || particle?['pos'] != rule.$2) return -1;
    const nouns = {'noun', 'noun_num', 'noun_prop'};
    if (head) return nouns.contains(top['pos']) ? _accusative(source, forms, top) : -1;

    // A definite adjective can itself be the predicate. Require a following
    // separator pronoun, as in أن العلم اليقيني هو, and an accusative head.
    if (top['pos'] != 'adj' ||
        !joined(token) ||
        top['num'] != 's' ||
        !const {'m', 'f'}.contains(top['gen']) ||
        words.value(token + 1) != (top['gen'] == 'm' ? 'هو' : 'هي')) {
      return -1;
    }
    final raw = pack.layer('camelCandidates')?.value(token - 1);
    if (raw == null || raw.isEmpty) return -1;
    final list = decodeArabicCandidates(raw);
    if (!_canRankArabic(list)) return -1;
    final fixed = AddedMarks.of(pack, token - 1)?.chosen == true;
    final noun = _firstArabicReading(
      previous,
      list,
      fixed ? shownWholeWord(pack, token - 1) : null,
    );
    if (noun == null ||
        !nouns.contains(noun['pos']) ||
        noun['num'] != top['num'] ||
        noun['gen'] != top['gen']) {
      return -1;
    }
    if (noun['cas'] != 'a' && (fixed || _accusative(previous, list, noun) < 0)) return -1;
    return _accusative(source, forms, top);
  }

  // The unpointed spellings are sometimes tagged as unknown proper names.
  if (closed != null && const {'noun_prop', 'verb_pseudo', 'prep'}.contains(top['pos'])) {
    return forms.indexWhere((c) => c['diac'] == closed.$1 && c['pos'] == closed.$2);
  }
  if (_governors.containsKey(source) && joined(token)) {
    return _governedReading(pack, token, forms, token);
  }
  if (top['pos'] == 'verb' && _governors.containsKey(previous) && joined(token - 1)) {
    return _governedReading(pack, token, forms, token - 1);
  }
  if (source == 'ما' &&
      top['pos'] == 'noun_prop' &&
      joined(token) &&
      const {'هي', 'هو'}.contains(words.value(token + 1)) &&
      after.value(token + 1).contains('؟')) {
    return forms.indexWhere((c) => c['diac'] == 'مَا' && c['pos'] == 'part_interrog');
  }
  const negation = {'لا', 'ولا', 'فلا'};
  if (source == 'بد' && negation.contains(previous) && joined(token - 1)) {
    if (AddedMarks.of(pack, token - 1)?.chosen == true &&
        !shownWholeWord(pack, token - 1).endsWith('لَا')) {
      return -1;
    }
    return forms.indexWhere(
      (c) => sameArabicReading(c['diac'], 'بُدَّ') && c['pos'] == 'noun' && c['cas'] == 'a',
    );
  }
  if (negation.contains(source) && joined(token) && words.value(token + 1) == 'بد') {
    if (AddedMarks.of(pack, token + 1)?.chosen == true &&
        !sameArabicReading(shownWholeWord(pack, token + 1), 'بُدَّ')) {
      return -1;
    }
    return forms.indexWhere(
      (c) =>
          c['pos'] == 'part_neg' &&
          c['diac'] is String &&
          compatibleArabicReading(source, c['diac'] as String),
    );
  }

  // First-person direct thought, not the homograph قَلَّتْ 'she decreased'.
  if (said != null &&
      joined(token) &&
      joined(token + 1) &&
      words.value(token + 1) == 'في' &&
      words.value(token + 2) == 'نفسي' &&
      neighbor(token + 2)?['diac'] == 'نَفْسِي' &&
      (AddedMarks.of(pack, token + 1)?.chosen != true ||
          shownWholeWord(pack, token + 1) == 'فِي')) {
    return forms.indexWhere((c) => c['pos'] == 'verb' && c['lex'] == 'قَال' && c['diac'] == said);
  }

  if (expected != null && joined(token)) {
    // Relative مَنْ is frequent before verbs mislabeled as genitive nouns.
    if (source == 'من' &&
        !words.value(token + 1).startsWith('ال') &&
        !(joined(token - 1) && words.value(token - 1) == 'بد')) {
      return -1;
    }
    final next = neighbor(token + 1);
    if (next == null || next['pos'] != 'noun') return -1;
    // فيّ 'in me' and في 'in' can have identical consonants. For the
    // more ambiguous من and عن require independent genitive evidence.
    final locative = _locatives.containsKey(source) && top['pos'] == 'prep';
    if (!locative && next['cas'] != 'g') return -1;
    if (next['cas'] != 'g' &&
        !(joined(token + 1) &&
            words.value(token + 2).startsWith('ال') &&
            neighbor(token + 2)?['cas'] == 'g')) {
      return -1;
    }
    return forms.indexWhere((c) => c['pos'] == 'prep' && c['diac'] == expected);
  }

  // A definite genitive closes the construct. A preceding noun already
  // tagged genitive may still have tanwin or the diptote ending -a.
  if (!construct || top['pos'] != 'noun' || !joined(token)) return -1;
  bool closes(int at) {
    if (!words.value(at).startsWith('ال')) return false;
    final c = neighbor(at);
    return c?['cas'] == 'g' && const {'noun', 'noun_prop'}.contains(c?['pos']);
  }

  bool governed(int at, Json noun) {
    if (noun['cas'] != 'g') return false;
    final prep = joined(at - 1) ? words.value(at - 1) : '';
    final reading = _constructPreps[prep];
    if (reading == null) {
      // Exclude stems like لِجَام and وَكَلَام where the apparent
      // preposition is actually the first letter of the lemma.
      final prefix = _attachedPrep.firstMatch(noun['diac'] as String);
      final lex = noun['lex'];
      return prefix != null && lex is String && !lex.startsWith(prefix[1]![0]);
    }
    if (AddedMarks.of(pack, at - 1)?.chosen == true) {
      return shownWholeWord(pack, at - 1) == reading;
    }
    // مَنْ can be relative before a finite verb. Require independent
    // evidence for مِنْ or the preceding idiom لا بد من.
    if (prep == 'من' && neighbor(at - 1)?['diac'] != reading) {
      return joined(at - 2) &&
          words.value(at - 2) == 'بد' &&
          joined(at - 3) &&
          negation.contains(words.value(at - 3));
    }
    return true;
  }

  final index = _constructIndex(source, forms, top);
  if (index < 0) return -1;
  final terminal = closes(token + 1);
  if (terminal && governed(token, top)) {
    // Prefer the abstract nouns for remembrance and judgment here.
    final sense = switch ((source, words.value(token + 1))) {
      ('ذكر' || 'بذكر', 'الله' || 'الشرع') => 'ذِكْر',
      ('بحكم', 'الحال' || 'النطق') => 'حُكْم',
      _ => null,
    };
    if (sense != null) {
      final prefix = source == 'ذكر' ? '' : 'بِ';
      final form = '$prefix$sense\u0650';
      final preferred = forms.indexWhere(
        (c) => c['pos'] == 'noun' && c['lex'] == sense && c['diac'] == form && c['cas'] == 'g',
      );
      if (preferred >= 0) return preferred;
    }
    return index;
  }
  if (terminal && joined(token - 1) && _locatives.containsKey(previous)) {
    // في can also correct a nominative head, as in وفي تمييز الحق.
    if (AddedMarks.of(pack, token - 1)?.chosen == true &&
        shownWholeWord(pack, token - 1) != _locatives[previous]) {
      return -1;
    }
    final prev = neighbor(token - 1);
    return prev?['pos'] == 'prep' && prev?['lex'] == 'فِي' ? index : -1;
  }

  // Three nouns, e.g. من طلبِ حقيقةِ العلمِ. Both internal nouns
  // must support the construction, including any manual choice.
  final first = terminal ? token - 1 : token;
  if (!joined(first - 1) ||
      !_constructPreps.containsKey(words.value(first - 1)) ||
      !joined(first) ||
      !joined(first + 1) ||
      (!terminal && !closes(first + 2))) {
    return -1;
  }
  final other = terminal ? first : first + 1;
  final surface = words.value(other);
  if (surface.startsWith('ال')) return -1;
  final raw = pack.layer('camelCandidates')?.value(other);
  if (raw == null || raw.isEmpty) return -1;
  final list = decodeArabicCandidates(raw);
  if (!_canRankArabic(list)) return -1;
  final fixed = AddedMarks.of(pack, other)?.chosen == true;
  final selected = fixed ? shownWholeWord(pack, other) : null;
  final noun = _firstArabicReading(surface, list, selected);
  if (noun == null || noun['pos'] != 'noun' || !governed(first, terminal ? noun : top)) return -1;
  final match = _constructIndex(surface, list, noun);
  if (match < 0 || (fixed && !sameArabicReading(list[match]['diac'], selected))) return -1;
  return index;
}

const _constructPreps = {
  ..._beforeGenitive,
  'إلى': 'إِلَى',
  'وإلى': 'وَإِلَى',
  'على': 'عَلَى',
  'وعلى': 'وَعَلَى',
};
final _attachedPrep = RegExp(r'^(?:وَ|فَ)?(بِ|لِ|كَ)');

int _constructIndex(String source, List<Json> forms, Json top) {
  final reading = top['diac'];
  if (reading is! String ||
      top['lex'] == null ||
      !const {'g', 'n'}.contains(top['cas']) ||
      reading.isEmpty ||
      !'ٌٍَُِ'.contains(reading[reading.length - 1])) {
    return -1;
  }
  final expected = '${reading.substring(0, reading.length - 1)}ِ';
  if (!compatibleArabicReading(source, expected)) return -1;
  return forms.indexWhere(
    (c) =>
        c['cas'] == 'g' &&
        c['diac'] == expected &&
        const ['pos', 'lex', 'root', 'num', 'gen'].every((key) => c[key] == top[key]),
  );
}

/// The selected reading stays first in both views. Old packs may lack scores.
({bool canRank, List<Json> candidates, String? chosen}) arabicCandidates(
  Pack pack,
  int token,
  List<Json> stored, {
  required bool modern,
  String? live,
}) {
  final candidates = stored.toList();
  final canRank = _canRankArabic(candidates);
  if (canRank && modern) {
    candidates.sort((a, b) {
      final rank = (a['nativeRank']! as int).compareTo(b['nativeRank']! as int);
      return rank == 0 ? (a['modernOrder']! as int).compareTo(b['modernOrder']! as int) : rank;
    });
  }
  final chosen = AddedMarks.of(pack, token)?.chosen == true ? shownWholeWord(pack, token) : null;
  final reviewed = !modern && chosen == null ? _reviewedReading(pack, token, candidates) : -1;
  final suggestion = !modern && chosen == null && live != null
      ? _cachedClassical(pack, token, candidates, live)
      : -1;
  final cached = canRank && !modern && chosen == null && suggestion < 0
      ? _cachedClassical(pack, token, candidates, pack.layer(classicalLayer)?.value(token))
      : -1;
  final selected = chosen != null
      ? candidates.indexWhere((c) => sameArabicReading(c['diac'], chosen))
      : reviewed >= 0
      ? reviewed
      : suggestion >= 0
      ? suggestion
      : cached >= 0
      ? cached
      : canRank && !modern
      ? _classicalPreference(pack, token, candidates)
      : -1;
  if (selected > 0) candidates.insert(0, candidates.removeAt(selected));
  return (canRank: canRank, candidates: candidates, chosen: chosen);
}

final _trailingWordPunct = RegExp(r'[\s,.;·:]+$');

Json _analysis(Pack pack, int token, String? order) {
  final values = pack.token(token);
  final morph = values['morph'];
  final raw = values['camelCandidates'];
  final ranked = raw == null || order == null
      ? null
      : arabicCandidates(pack, token, decodeArabicCandidates(raw), modern: order == 'modern');
  final named = namedBy(pack, token);
  return {
    if (ranked != null) ...{
      if (arabicParticle(_firstArabicReading(values['text']!, ranked.candidates, ranked.chosen))
          case final particle?)
        'segments': [
          if (particle.prefix case final prefix?)
            {'form': prefix, 'pos': 'conj', 'gloss': prefix == 'وَ' ? 'and' : 'so'},
          {'form': particle.lemma, 'pos': particle.pos, 'governs': ?particle.mood},
        ],
      'readingOrder': ranked.canRank ? order : 'stored',
      'chosenReading': ?ranked.chosen,
      'camelCandidates': ranked.candidates,
    },
    for (final e in values.entries)
      if (!wordLayers.contains(e.key) && (e.key != 'camelCandidates' || ranked == null))
        e.key: e.value,
    'meaning': ?(morph == null
        ? null
        : explainMorphology(morph, values['lang'] ?? pack.info.language)),
    for (final how in {for (final w in named) w.how})
      _hows[how] ?? 'also involved ($how)': [
        for (final w in named)
          if (w.how == how)
            '${pack.text(w.from, w.to).replaceAll(_trailingWordPunct, '')} (${pack.refs[pack.passageOf(w.from)]})',
      ].join(', '),
  };
}

const _hows = {
  'refers': 'refers to',
  'subject': 'subject',
  'head': 'depends on',
  'A0': 'who does it',
  'A1': 'to whom or what',
};

Future<Json> _syntax(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  if (pack.layer('head') == null) {
    throw UserError(
      '"${pack.info.id}" has no syntax. For Latin, Greek and Hebrew it can be found with: '
      'folio analyse ${pack.info.id}',
    );
  }
  final trees = <int, SyntaxWord>{}, seen = <int>{};
  for (final p in _find(pack, a['ref'] as String)) {
    for (var t = pack.start(p); t < pack.end(p); t++) {
      if (seen.contains(t)) continue;
      final tree = sentenceTree(pack, t);
      if (tree == null) continue;
      trees.putIfAbsent(tree.from, () => tree);
      for (final (_, w) in tree.lines) {
        seen.addAll([for (var i = w.from; i < w.to; i++) i]);
      }
    }
  }
  final limit = a['limit'] as int;
  return {
    'source': _source(pack.info),
    'sentences': [
      for (final tree in trees.values.take(limit))
        {
          'ref': pack.refs[pack.passageOf(tree.from)],
          'words': [
            for (final (depth, w) in tree.lines)
              {
                'depth': depth,
                'text': w.text(pack),
                'relation': ?relationName(w),
                'gloss': ?pack.token(w.from)['gloss'],
              },
          ],
        },
    ],
    if (trees.length > limit) 'more': trees.length - limit,
  };
}

Future<Json> _interlinear(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final found = _find(pack, a['ref'] as String), limit = a['limit'] as int;
  final marks = _wantsMarks(pack, a);
  final caseEndings = _wantsCaseEndings(a);
  final translation = await _linkedTo(library, pack, a['with'] as String?);
  return {
    ..._wordByWord(pack, found.take(limit), translation, marks: marks, caseEndings: caseEndings),
    if (found.length > limit) 'more': found.length - limit,
  };
}

/// The text with [id], whose words are linked to those of [pack], or the first one that is.
Future<Pack?> _linkedTo(Library library, Pack pack, String? id) async {
  if (id != null) {
    final other = await library.open(id);
    await hydrateStandoffAlignment(library, pack, other);
    if (linked(pack, other)) return other;
    throw UserError(
      'The words of "$id" are not linked to "${pack.info.id}" yet. '
      'Try: folio align ${pack.info.id} $id',
    );
  }
  final volume = sameVolume(pack.info.id);
  for (final p in library.packs) {
    if (p.references != pack.info.references || p.id == pack.info.id) continue;
    if (volume.isNotEmpty && !volume.contains(p.id)) continue;
    final other = await library.open(p.id);
    if (linkLayerBetween(pack, other) != null || volume.contains(p.id) && linked(pack, other)) {
      return other;
    }
  }
  if (library is StandoffAlignmentLibrary) {
    final installed = {for (final p in library.packs) p.id};
    final stored = await library.standoffAlignmentStore.listAlignments(editionId: pack.info.id);
    for (final doc in stored) {
      final partnerId = doc.provenance.sourceEditionId == pack.info.id
          ? doc.provenance.targetEditionId
          : doc.provenance.sourceEditionId;
      if (!installed.contains(partnerId)) continue;
      final other = await library.open(partnerId);
      await hydrateStandoffAlignment(library, pack, other);
      if (linked(pack, other)) return other;
    }
  }
  return null;
}

/// How often a rendering is quoted by place.
const _quoted = 5;

Future<Json> _renderings(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), word = a['word'] as String;
  final other = await _linkedTo(library, pack, a['with'] as String?);
  if (other == null) {
    throw UserError(
      'No installed text has words that are linked to "${pack.info.id}". Try: folio align ${pack.info.id} <translation>',
    );
  }
  final wanted = fold(word, pack.info.language);
  int? token;
  if (wanted.isNotEmpty) {
    for (final name in const ['form', 'lemma~']) {
      final layer = pack.layer(name);
      if (layer == null) continue;
      final at = layer.terms.lowerBound(wanted);
      if (at == layer.terms.length || layer.terms[at] != wanted) continue;
      if (layer.indexed) {
        final first = layer.firstPositions(at, 1);
        if (first.isNotEmpty) {
          token = first.first;
          break;
        }
      } else {
        for (var t = 0; t < pack.tokenCount; t++) {
          if (layer.id(t) == at) {
            token = t;
            break;
          }
        }
        if (token != null) break;
      }
    }
  }
  if (token == null) throw UserError('"$word" does not stand in "${pack.info.id}"');
  final found = Renderings.count(pack, token, other, most: a['places'] as int).last;
  final limit = a['limit'] as int;
  return {
    'source': _source(pack.info),
    'translation': _source(other.info),
    'word': word,
    'places': found.occurrences,
    if (!found.all)
      'note': 'The word is more frequent: only places spread over the text were counted',
    'linked': found.found,
    'renderings': [
      for (final r in found.list.take(limit))
        {
          'text': r.text,
          'count': r.places.length,
          'refs': [for (final t in r.places.take(_quoted)) pack.refs[pack.passageOf(t)]],
        },
    ],
    if (found.list.length > limit) 'more': found.list.length - limit,
  };
}

Json _wordByWord(
  Pack pack,
  Iterable<int> passages,
  Pack? translation, {
  bool marks = false,
  bool caseEndings = true,
}) => {
  'source': _source(pack.info),
  'direction': pack.info.rightToLeft ? 'rtl' : 'ltr',
  if (translation != null) 'translation': _source(translation.info),
  'passages': [
    for (final p in passages)
      {
        'ref': pack.refs[p],
        'words': [
          for (final u in interlinear(pack, p, translation))
            {
              'text': !caseEndings && hasCaseEndings(pack.info.language)
                  ? markedText(pack, u.from, u.to, marks: false, caseEndings: false).trimRight()
                  : u.text(pack),
              if (marks)
                'marked': markedText(pack, u.from, u.to, caseEndings: caseEndings).trimRight(),
              'transliteration': ?u.transliteration(pack, marks: marks, caseEndings: caseEndings),
              'lemma': ?u.lemma(pack),
              'gloss': ?u.gloss(pack),
              if (translation != null) ...{
                'translation': u.translationText(translation, caseEndings: caseEndings),
                if (!u.sure) 'doubtful': true,
              },
            },
        ],
        if (translation != null)
          'translation': [
            for (final s in partBeside(pack, p, translation))
              stretchText(translation, s, caseEndings: caseEndings),
          ].join(' '),
      },
  ],
};

String showInterlinear(Json r) {
  final out = <String>[];
  for (final p in _list(r, 'passages')) {
    out.add('${p['ref']}');
    final words = [
      for (final w in _list(p, 'words'))
        [
          for (final k in const ['text', 'transliteration', 'gloss', 'translation'])
            '${(k == 'text' ? w['marked'] : null) ?? w[k] ?? ''}${k == 'translation' && w['doubtful'] == true ? '?' : ''}',
        ],
    ];
    for (final line in wordColumns(words, rightToLeft: r['direction'] == 'rtl')) {
      out.add('  $line'.trimRight());
    }
    if (p['translation'] != null) out.add('  = ${p['translation']}');
    out.add('');
  }
  if (r['more'] != null) out.add('… ${r['more']} more');
  out.add(_credit(r));
  if (r['translation'] case final Json t) out.add('[${t['licence']}] ${t['attribution']}');
  return out.join('\n');
}

Future<Json> _translate(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), target = a['to'] as String;
  final found = _find(pack, a['ref'] as String), limit = a['limit'] as int;
  final machine = (await machinesFor(library, pack.info, target, a['model'] as String?)).first;
  final done = await machine.translate(pack, found.take(limit).toList(), target).toList();
  final save = a['save'] as String?;
  final bytes = machinePack(pack, machine.credit, target, done, id: save);
  final translation = Pack.open(bytes);
  if (save != null) {
    if (library is! WritableLibrary) throw UserError('This library cannot be changed');
    if (library.packs.any((p) => p.id == save)) throw UserError('There is a text "$save" already');
    await library.store(bytes);
  }
  return {
    'machine': true,
    'credit': machine.credit,
    'saved': ?save,
    ..._wordByWord(pack, [for (final p in done) p.passage], translation),
    if (found.length > limit) 'more': found.length - limit,
  };
}

/// The model called [id], or else the best that is installed, unless the texts
/// are so long that it takes many minutes. Null for none.
WordLinkModel? _linkModel(Library library, String? id, Pack source, Pack target) {
  final fast = library is LinkingLibrary && library.judgesFast;
  if (id == 'none' || id == null && !isSoonLinked(source, target, judged: true, fast: fast)) {
    return null;
  }
  final installed = library is LinkingLibrary ? library.installedModels : const <String>{};
  final fitting = linkModelsFor(source, target);
  if (id == null) return fitting.where((m) => installed.contains(m.id)).firstOrNull;
  final model =
      fitting.where((m) => m.id == id).firstOrNull ??
      (throw UserError(
        'No model called "$id" links ${target.info.language} to ${source.info.language} here. '
        'There ${fitting.isEmpty ? 'is none' : 'is: ${fitting.map((m) => m.id).join(', ')}'}',
      ));
  if (!installed.contains(id)) {
    throw UserError('The model "$id" is not installed. Get it with: folio get $id');
  }
  return model;
}

/// The model called [id] to tell which sentences mean the same, or else the best
/// that is installed, unless that takes many minutes. Null for none.
MeaningSearchModel? _semanticModel(Library library, String? id, Pack source, Pack target) {
  final fast = library is LinkingLibrary && library.judgesFast;
  if (id == 'none') return null;
  final installed = library is MeaningLibrary ? library.installedModels : const <String>{};
  bool fits(MeaningSearchModel m) => m.fits(source.info.language) && m.fits(target.info.language);
  if (id == null) return alignmentModel(installed, source, target, fast: fast);
  final model = meaningModel(id);
  if (!fits(model)) throw UserError('"$id" does not know the languages of both texts');
  if (!installed.contains(id)) {
    throw UserError('The model "$id" is not installed. Get it with: folio get $id');
  }
  return model;
}

/// Reads pairs of places such as `227a=12, 230b=15`: the passage 12 of the
/// translation has the beginning of 227a.
List<Anchor> _anchors(Pack source, Pack translation, String pairs) {
  int start(Pack pack, String ref) => switch (pack.resolve(ref.trim())) {
    [final p, ...] => pack.start(p),
    _ => throw UserError('There is no "${ref.trim()}" in ${pack.info.id}'),
  };
  final out = <Anchor>[];
  for (final pair in pairs.split(',')) {
    final parts = pair.split('=');
    if (parts.length != 2) {
      throw UserError(
        'Give anchors as auto, none or pairs of places, first that of the source: 227a=12,230b=15',
      );
    }
    final next = (
      source: start(source, parts.first),
      translation: start(translation, parts.last),
      weight: 0.0,
    );
    if (out.isNotEmpty &&
        (next.source <= out.last.source || next.translation <= out.last.translation)) {
      throw UserError('Anchors must have the order of both texts: "${pair.trim()}" goes back');
    }
    out.add(next);
  }
  return out;
}

Future<Json> _align(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final source = await library.open(a['text'] as String);
  final translation = await library.open(a['translation'] as String);
  final morphology = a['morphology'];
  if (morphology != null) {
    if (morphology != 'latin-german' ||
        !supportsMorphology(source.info.language, translation.info.language)) {
      throw UserError('Use morphology latin-german with a Latin and a German text');
    }
    for (final option in ['model', 'semantic']) {
      if (a[option] != null && a[option] != 'none') {
        throw UserError('Offline morphology cannot be combined with a $option model');
      }
    }
  }
  final helpers = await alignmentHelpers(library, source, translation);
  final alignment = TranslationLinks(source, translation, helpers: helpers)
    ..morphology = morphology != null;
  MeaningSearchModel? reader;
  if (alignment.matcher case final matcher?) {
    final anchors = a['anchors'] as String?;
    if (anchors == 'auto' || anchors == 'none') {
      alignment.tryNumbers = anchors == 'auto';
    } else if (anchors != null) {
      matcher.anchors = _anchors(source, translation, anchors);
    }
    if (morphology == null) {
      reader = _semanticModel(library, a['semantic'] as String?, source, translation);
    }
    if (reader != null) {
      final encoder = await (library as MeaningLibrary).encoder(reader);
      matcher.similarity = await alignmentSemantics(encoder, reader, matcher);
      currentCancellationToken()?.throwIfCancelled();
    }
  } else if (a['anchors'] != null || (a['semantic'] != null && a['semantic'] != 'none')) {
    throw UserError(
      '"${source.info.id}" and "${translation.info.id}" are divided alike: there are no sentences '
      'to match, so "anchors" and "semantic" have nothing to do',
    );
  }
  alignment.learn().forEach((_) {});
  final model = morphology == null
      ? _linkModel(library, a['model'] as String?, source, translation)
      : null;
  final pairs = model == null ? const <SentencePair>[] : alignment.sentences;
  alignment.finish(
    model,
    pairs.isEmpty ? const [] : await (library as LinkingLibrary).judge(model!, pairs).toList(),
  );
  final bytes = alignment.pack;
  currentCancellationToken()?.throwIfCancelled();
  await library.store(bytes);
  final stored = Pack.open(bytes), layer = stored.layer(linkLayer(source.info.id))!;
  var linkedWords = 0, doubtful = 0;
  for (var t = 0; t < stored.tokenCount; t++) {
    final value = layer.value(t);
    if (value.isEmpty) continue;
    linkedWords++;
    if (value.split(' ').every((v) => v.endsWith('?'))) doubtful++;
  }
  return {
    'text': source.info.id,
    'translation': stored.info.id,
    'morphology': ?morphology,
    'matched_sentences': ?alignment.matcher?.trust.name,
    if (alignment.matcher case final m?) ...{
      'source_found': (m.covered * 100).round(),
      if (m.doubtful.isNotEmpty)
        'doubtful_places': [
          for (final d in m.doubtful)
            '${source.refs[source.passageOf(d.from)]}–${source.refs[source.passageOf(d.to - 1)]}',
        ],
      if (translation.tokenCount - (m.part.to - m.part.from) case final n when n > 0)
        'words_left_out': n,
      if (m.anchors.isNotEmpty) 'anchors': m.anchors.length,
    },
    if (reader != null) 'semantic': reader.credit,
    if (pairs.isNotEmpty) 'model': model!.credit,
    'words': stored.tokenCount,
    'linked': linkedWords,
    'doubtful': doubtful,
    if (helpers.isNotEmpty)
      'learnt_from': [for (final h in helpers) '${h.source.info.id}, ${h.translation.info.id}'],
  };
}

Future<Json> _phrases(Library library, Json a) async {
  final ids = [
    for (final s in (a['text'] as String).split(','))
      if (s.trim().isNotEmpty) s.trim(),
  ];
  if (ids.isEmpty) throw UserError('Give at least one text id');
  final length = a['length'] as int?;
  if (length != null && (length < 2 || length > PhraseStatistics.longest)) {
    throw UserError('Length must be between 2 and ${PhraseStatistics.longest}');
  }
  final minCount = a['min_count'] as int;
  if (minCount < 1) throw UserError('min_count must be at least 1');
  final sortName = a['sort'] as String;
  final order = switch (sortName) {
    'score' => PhraseOrder.score,
    'frequency' => PhraseOrder.frequency,
    'length' => PhraseOrder.length,
    'alphabet' || 'alphabetical' => PhraseOrder.alphabet,
    _ => throw UserError(
      'Unknown value "$sortName" for sort: use score, frequency, length, or alphabet',
    ),
  };
  final limit = a['limit'] as int;
  final find = (a['find'] as String?) ?? '';
  final againstId = a['against'] as String?;
  if (againstId != null && ids.length > 1) {
    throw UserError('against can only be used with a single text');
  }
  final packs = <Pack>[for (final id in ids) await library.open(id)];
  final List<PhraseCount> found;
  if (packs.length == 1) {
    final other = againstId == null ? null : await library.open(againstId);
    found = PhraseStatistics(
      packs.single,
      other: other,
    ).phrases(length: length, minCount: minCount, find: find, order: order, limit: limit);
  } else {
    found = PhraseStatistics.of(
      packs,
    ).phrases(length: length, minCount: minCount, find: find, order: order, limit: limit);
  }
  double round2(double v) => (v * 100).round() / 100;
  return {
    'texts': [for (final p in packs) p.info.id],
    'against': ?againstId,
    if (packs.length == 1) 'source': _source(packs.single.info),
    'sources': [for (final p in packs) _source(p.info)],
    'phrases': [
      for (final p in found)
        {
          'phrase': p.phrase,
          'key': p.key,
          'count': p.count,
          if (againstId != null) 'there': p.there,
          'length': p.length,
          'expected': round2(p.expected),
          'score': round2(p.score),
        },
    ],
  };
}

Future<Json> _lexicon(Library library, Json a) async {
  final rawText = a['text'] as String?;
  final language = (a['language'] as String?)?.trim().split('-').first;
  final posFilter = (a['pos'] as String?)?.trim();
  final minCount = a['min_count'] as int;
  final limit = a['limit'] as int;

  final List<String> ids;
  if (rawText != null && rawText.trim().isNotEmpty) {
    ids = [
      for (final s in rawText.split(','))
        if (s.trim().isNotEmpty) s.trim(),
    ];
  } else {
    ids = [
      for (final p in library.packs)
        if (const {'bible', 'plain'}.contains(p.references) &&
            (language == null || language.isEmpty || p.language.split('-').first == language))
          p.id,
    ];
  }

  final lexicon = Lexicon(const [], pos: posFilter == '' ? null : posFilter);
  String? spoken;
  for (final id in ids) {
    final pack = await library.open(id);
    if (language == null || language.isEmpty || pack.info.language.split('-').first == language) {
      lexicon.add(pack);
      spoken ??= pack.info.language;
    }
  }
  final items = [
    for (final e in lexicon.find(a['query'] as String? ?? '', spoken ?? 'en'))
      if (e.count >= minCount) e,
  ];

  return {
    'texts': lexicon.texts,
    'skipped': lexicon.without,
    'total_lemmas': items.length,
    'lemmas': [
      for (final e in items.take(limit))
        {'lemma': e.lemma, 'gloss': e.gloss, 'pos': e.pos, 'count': e.count, 'works': e.texts},
    ],
  };
}

Future<Json> _study(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final query = a['word'] as String;
  final maxSamples = a['samples'] as int;
  final offset = a['offset'] as int;
  final anchor = a['anchor'] as int?;
  final filtered =
      anchor != null || a['section'] != null || a['form'] != null || a['morph'] != null;
  final study = studyWord(
    pack,
    query,
    maxSamples: filtered ? pack.tokenCount : offset + maxSamples,
  );
  final selected = anchor == null
      ? null
      : study.samples.where((s) => s.token == anchor).firstOrNull;
  if (anchor != null && selected == null) throw UserError('Token $anchor does not match "$query"');
  final hits = filtered
      ? concordance(
          study.samples,
          section: a['section'] as String?,
          form: a['form'] as String?,
          morph: a['morph'] as String?,
          anchor: selected,
        )
      : study.samples;
  return {
    'source': _source(pack.info),
    'target': study.target,
    'by_strong': study.byStrong,
    'matching': filtered ? hits.length : study.total,
    'total': study.total,
    'forms': study.forms,
    'pos': study.pos,
    'features': study.features,
    'sections': study.sections,
    'samples': [for (final s in hits.skip(offset).take(maxSamples)) studyContext(pack, s)],
  };
}

Future<Json> _paradigm(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final word = a['word'] as String;
  return {
    'source': _source(pack.info),
    'word': word,
    'tables': [
      for (final t in paradigmOf(pack, word))
        {
          'title': t.title,
          'count': t.count,
          'rows': [
            for (final r in t.rows)
              {
                'name': r.name,
                'cells': [
                  for (final (i, forms) in r.cells.indexed)
                    if (forms.isNotEmpty)
                      {
                        'number': t.columns[i],
                        'forms': [
                          for (final f in forms)
                            {'form': f.form, 'count': f.count, 'first': pack.refs[f.first]},
                        ],
                      },
                ],
              },
          ],
        },
    ],
  };
}
