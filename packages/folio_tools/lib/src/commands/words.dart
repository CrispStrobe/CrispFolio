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
    ..._wordByWord(pack, found.take(limit), translation),
    if (found.length > limit) 'more': found.length - limit,
  };
}

Json _wordByWord(Pack pack, Iterable<int> passages, Pack? translation) => {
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
              'text': u.text(pack),
              'transliteration': ?u.transliteration(pack),
              'lemma': ?u.lemma(pack),
              'gloss': ?u.gloss(pack),
              if (translation != null) ...{
                'translation': u.translationText(translation),
                if (!u.sure) 'doubtful': true,
              },
            },
        ],
        if (translation != null)
          'translation': [
            for (final s in partBeside(pack, p, translation)) stretchText(translation, s),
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
            '${w[k] ?? ''}${k == 'translation' && w['doubtful'] == true ? '?' : ''}',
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
  if (id == 'none' || id == null && source.tokenCount + target.tokenCount > 50000) return null;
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
  final alignment = TranslationLinks(source, translation, helpers: helpers)
    ..learn().forEach((_) {});
  final model = _linkModel(library, a['model'] as String?, source, translation);
  final pairs = model == null ? const <SentencePair>[] : alignment.sentences;
  alignment.finish(
    model,
    pairs.isEmpty ? const [] : await (library as LinkingLibrary).judge(model!, pairs).toList(),
  );
  final bytes = alignment.pack;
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
    'words': translation.tokenCount,
    'linked': linkedWords,
    'doubtful': doubtful,
    if (helpers.isNotEmpty)
      'learnt_from': [for (final h in helpers) '${h.source.info.id}, ${h.translation.info.id}'],
  };
}
