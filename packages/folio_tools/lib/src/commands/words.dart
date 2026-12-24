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
    ..._sideBySide(pack, found.take(limit), translation),
    if (found.length > limit) 'more': found.length - limit,
  };
}

Json _sideBySide(Pack pack, Iterable<int> passages, Pack? translation) => {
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
            for (final q in alongside(pack, p, translation)) translation.passageText(q),
          ].join(' '),
      },
  ],
};

/// Columns side by side, broken into lines like running text. Terminals differ
/// in how they turn right-to-left scripts, so those get one word on each line.
String showInterlinear(Json r) {
  final out = <String>[];
  const keys = ['text', 'transliteration', 'gloss', 'translation'];
  for (final p in _list(r, 'passages')) {
    out.add('${p['ref']}');
    final columns = [
      for (final w in _list(p, 'words'))
        [
          for (final k in keys)
            '${w[k] ?? ''}${k == 'translation' && w['doubtful'] == true ? '?' : ''}',
        ],
    ];
    final used = [
      for (var k = 0; k < keys.length; k++)
        if (columns.any((c) => c[k].isNotEmpty)) k,
    ];
    final turned = r['direction'] == 'rtl';
    final widths = [
      for (final c in columns)
        [for (final k in used) _width(c[k])].fold(0, (a, b) => a > b ? a : b),
    ];
    if (turned) {
      for (final c in columns) {
        out.add('  ${[for (final k in used) c[k].isEmpty ? '–' : c[k]].join('  |  ')}');
      }
    } else {
      for (var i = 0; i < columns.length;) {
        var j = i, length = 2;
        while (j < columns.length && (j == i || length + widths[j] + 2 <= 100)) {
          length += widths[j++] + 2;
        }
        for (final k in used) {
          out.add(
            '  ${[for (var c = i; c < j; c++) columns[c][k] + ' ' * (widths[c] - _width(columns[c][k]))].join('  ')}'
                .trimRight(),
          );
        }
        if (j < columns.length) out.add('');
        i = j;
      }
    }
    if (p['translation'] != null) out.add('  = ${p['translation']}');
    out.add('');
  }
  if (r['more'] != null) out.add('… ${r['more']} more');
  out.add(_credit(r));
  if (r['translation'] case final Json t) out.add('[${t['licence']}] ${t['attribution']}');
  return out.join('\n');
}

/// Letters that take up space: marks stand above or below others.
int _width(String s) => s.runes.where((r) => !isMark(r)).length;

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
    ..._sideBySide(pack, [for (final p in done) p.passage], translation),
    if (found.length > limit) 'more': found.length - limit,
  };
}

Future<Json> _align(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final source = await library.open(a['text'] as String);
  final translation = await library.open(a['translation'] as String);
  final helpers = await alignmentHelpers(library, source, translation);
  final alignment = TranslationLinks(source, translation, helpers: helpers)..run().forEach((_) {});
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
    'words': translation.tokenCount,
    'linked': linkedWords,
    'doubtful': doubtful,
    if (helpers.isNotEmpty)
      'learnt_from': [for (final h in helpers) '${h.source.info.id}, ${h.translation.info.id}'],
  };
}
