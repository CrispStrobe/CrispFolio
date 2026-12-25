part of '../commands.dart';

Future<Json> _word(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final only = a['word'] == null ? null : fold(a['word'] as String, pack.info.language);
  final words = [
    for (final p in _find(pack, a['ref'] as String).take(20))
      for (var t = pack.start(p); t < pack.end(p); t++)
        if (only == null || pack.layer('form')!.value(t) == only) _analysis(pack, t),
  ];
  return {'source': _source(pack.info), 'words': words};
}

/// The model that [id] names, if it is not just yes or no.
MarkModel? _markModel(Library library, String language, String id) {
  if (id == 'no') return null;
  if (id == 'yes') return markModelFor(library, language);
  final models = markModelsFor(language);
  final model = models.where((m) => m.id == id).firstOrNull;
  if (model == null) {
    throw UserError(
      'Unknown value "$id" for model: use ${['yes', 'no', for (final m in models) m.id].join(', ')}',
    );
  }
  if (library is! MarkingLibrary || !library.installedModels.contains(id)) {
    throw UserError('The model "$id" is not installed. Get it with: folio get $id');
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
  final read = model == null
      ? const <List<Reading>>[]
      : await (library as MarkingLibrary).mark(model, parts);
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
            sure: sureShare,
            surer: model?.surer ?? false,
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
                      'share': (r.readings.first.share * 1000).round() / 1000,
                      if (r.readings.first.share < sureShare) 'doubtful': true,
                      if (r.readings.length > 1 && r.readings[1].share >= 0.005)
                        'other': [
                          for (final alt in r.readings.skip(1).take(4))
                            if (alt.share >= 0.005)
                              {'text': alt.text, 'share': (alt.share * 1000).round() / 1000},
                        ],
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
    'note': 'Where no edition is named, a program chose the marks.',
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
  final bytes = addMarks(pack, [
    for (final s in sources) await library.open(s),
  ], model: model == null ? null : await readByModel(library as MarkingLibrary, model, pack));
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
          '  ${w['text']} (${_percent(w)})'
              '${w['other'] == null ? '' : ', or ${[for (final o in _list(w, 'other')) '${o['text']} (${_percent(o)})'].join(', ')}'}',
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
    out.add('By ${(r['model']! as Json)['credit']}: ${byModel.join(', ')}');
  }
  if (r['source'] != null) out.add(_credit(r));
  out.addAll({
    for (final p in _list(r, 'passages'))
      for (final e in _list(p, 'editions')) _credit(e),
  });
  return out.join('\n');
}

String _percent(Json reading) => '${((reading['share']! as num) * 100).round()} %';

Json _analysis(Pack pack, int token) {
  final values = pack.token(token);
  final morph = values['morph'];
  return {
    for (final e in values.entries)
      if (!wordLayers.contains(e.key)) e.key: e.value,
    'meaning': ?(morph == null
        ? null
        : explainMorphology(morph, values['lang'] ?? pack.info.language)),
    for (final how in {for (final w in namedBy(pack, token)) w.how})
      _hows[how] ?? 'also involved ($how)': [
        for (final w in namedBy(pack, token))
          if (w.how == how)
            '${pack.text(w.from, w.to).replaceAll(RegExp(r'[\s,.;·:]+$'), '')} (${pack.refs[pack.passageOf(w.from)]})',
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
  Pack? translation;
  if (a['with'] case final String id) {
    translation = await library.open(id);
    if (!linked(pack, translation)) {
      throw UserError(
        'The words of "$id" are not linked to "${pack.info.id}" yet. '
        'Try: folio align ${pack.info.id} $id',
      );
    }
  } else {
    for (final p in library.packs) {
      if (p.references != pack.info.references || p.id == pack.info.id) continue;
      final other = await library.open(p.id);
      if (linkLayerBetween(pack, other) == null) continue;
      translation = other;
      break;
    }
  }
  return {
    ..._wordByWord(pack, found.take(limit), translation, marks: marks, caseEndings: caseEndings),
    if (found.length > limit) 'more': found.length - limit,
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

Future<Json> _align(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final source = await library.open(a['text'] as String);
  final translation = await library.open(a['translation'] as String);
  final helpers = await alignmentHelpers(library, source, translation);
  final anchors = (a['anchors'] as String?) == 'auto'
      ? suggestAnchors(source, translation)
      : const <MatchAnchor>[];
  final semantic = a['semantic'] as String?;
  AlignmentSemantics? semantics;
  if (semantic != null && semantic.trim().isNotEmpty) {
    final probe = TextMatcher(source, translation, helpers: helpers);
    semantics = await alignmentSemantics(
      library,
      probe.sourcePieces,
      probe.translationPieces,
      model: semantic.trim(),
      sourceLanguage: source.info.language,
      translationLanguage: translation.info.language,
    );
  }
  final alignment = TranslationLinks(
    source,
    translation,
    helpers: helpers,
    anchors: anchors,
    similarity: semantics?.similarity,
  )..learn().forEach((_) {});
  final model = _linkModel(library, a['model'] as String?, source, translation);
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
  for (var t = 0; t < translation.tokenCount; t++) {
    final value = layer.value(t);
    if (value.isEmpty) continue;
    linkedWords++;
    if (value.split(' ').every((v) => v.endsWith('?'))) doubtful++;
  }
  return {
    'text': source.info.id,
    'translation': stored.info.id,
    'matched_sentences': ?switch (alignment.matchReliable) {
      null => null,
      true => 'reliable',
      false => 'doubtful',
    },
    if (pairs.isNotEmpty) 'model': model!.credit,
    if (semantics != null) 'semantic_model': semantics.model,
    if (anchors.isNotEmpty) 'anchors': anchors.length,
    'words': translation.tokenCount,
    'linked': linkedWords,
    'doubtful': doubtful,
    if (helpers.isNotEmpty)
      'learnt_from': [for (final h in helpers) '${h.source.info.id}, ${h.translation.info.id}'],
  };
}
