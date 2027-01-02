part of '../commands.dart';

const _mixed = Param('mixed', 'Use the stricter prose filter (yes or no)', fallback: 'no');

bool _mixedText(Json args) => switch (args['mixed']) {
  'yes' => true,
  'no' => false,
  _ => throw UserError('Use --mixed=yes or --mixed=no'),
};

/// The reader and command line accept the same lines and prefer checked metre.
HexameterLineScan? scanPassageMetre(Pack pack, int passage, {bool mixedText = false}) {
  final line = pack.passageText(passage).trim(), ref = pack.refs[passage];
  try {
    final stored = scansionOf(pack, passage);
    if (stored != null) {
      return stored.sourceText.trim() == line && stored.ref == ref ? stored : null;
    }
    return _scanLine(line, pack.info.language, ref, mixedText);
  } on FormatException {
    return null;
  } on TypeError {
    return null;
  }
}

HexameterLineScan? _scanLine(String line, String language, String ref, bool mixed) {
  if (line.isEmpty || line.length > 300 || line.contains(RegExp(r'[\r\n]'))) {
    return null;
  }
  return switch (language.toLowerCase().split('-').first) {
    'grc' => scanGreekHexameter(line, ref: ref, mixedText: mixed),
    'la' || 'lat' => scanLatinHexameter(line, ref: ref, language: language, mixedText: mixed),
    _ => null,
  };
}

Json _scanData(HexameterLineScan? scan) => {
  'resolved': false,
  if (scan != null) ...scan.toJson(),
  if (scan != null && scan.resolved) ...{
    'patternWithCaesura': scan.patternWithCaesura,
    'breaks': [for (final cut in scan.caesuraCandidates) scan.showCaesura(cut)],
  },
};

/// Local rules only. No library lookup, download or changes to a book.
Json inspectWords(String language, String text, {bool mixedText = false}) {
  final code = crispNlpFor(language)?.language;
  if (code == null) throw UserError('Choose ar, grc, he, fa or la.');
  final words = wordsOf(text, code);
  if (words.isEmpty) throw UserError('Enter one or more words.');
  return {
    'language': code,
    if (code == 'la') 'analysis': analyzeLatinJson(text),
    'text': text,
    'transliteration': ?transliterate(text, code),
    'words': [
      for (final word in words)
        {
          'text': word,
          'folded': fold(word, code),
          if (code == 'ar')
            if (analyzeArabicWord(word) case final m?)
              'suggestion': {
                'segmentation': m.segmentation,
                'stem': m.stem,
                'prefixes': m.proclitics,
                'suffixes': m.enclitics,
                if (m.root.length >= 3) 'root': m.root,
                'pos': ?m.pos,
                'features': m.features,
              },
        },
    ],
    if (code == 'la' || code == 'grc')
      'metre': _scanData(_scanLine(text.trim(), code, '', mixedText)),
  };
}

String _showMetre(Json r) => [
  r['patternWithCaesura'] ?? 'No reliable scansion for this line',
  if (r['provenance'] case final String source) source,
  if (r['breaks'] case final List<String> cuts) ...cuts,
].join('\n');

final _inspectionCommands = [
  Command(
    'inspect',
    'inspect_words',
    'Inspect words offline, including search forms, transliteration, possible Arabic roots '
        'and suggested Greek or Latin hexameter. No installed text or model required.',
    const [
      Param('language', 'ar, grc, he, fa or la', required: true),
      Param('words', 'One word, phrase or verse', required: true),
      _mixed,
    ],
    (_, a) async {
      final language = a['language'] as String;
      if (language == 'la' || language == 'lat') await ensureLatinMorphologyLoaded();
      return inspectWords(language, a['words'] as String, mixedText: _mixedText(a));
    },
    (r) => [
      ?r['transliteration'],
      for (final w in _list(r, 'words'))
        [
          w['text'],
          w['folded'],
          if (w['suggestion'] case final Json m) ...[
            m['segmentation'],
            ?m['pos'],
            ...(m['features']! as List<String>),
            if (m['root'] != null) 'possible root ${m['root']}',
          ],
        ].join('   '),
      if (r['analysis'] case final Json analysis)
        for (final token in _list(analysis, 'tokens'))
          for (final reading in _list(token, 'readings'))
            [
              token['text'],
              reading['lemma'],
              reading['pos'],
              reading['features'],
              reading['form'],
            ].join('   '),
      if (r['metre'] case final Json scan) _showMetre(scan),
    ].join('\n'),
  ),
  Command(
    'metre',
    'scan_metre',
    'Read checked scansion or suggest hexameter for a reference in a Greek or Latin text.',
    const [_text, _ref, _mixed, Param('limit', 'Maximum lines', type: 'integer', fallback: 20)],
    (library, a) async {
      final mixed = _mixedText(a);
      final pack = await library.open(a['text'] as String);
      if (!{'la', 'grc'}.contains(crispNlpFor(pack.info.language)?.language)) {
        throw UserError('Choose an Ancient Greek or Latin text.');
      }
      final refs = _find(pack, a['ref'] as String), limit = a['limit'] as int;
      return {
        'source': _source(pack.info),
        'lines': [
          for (final p in refs.take(limit))
            {'ref': pack.refs[p], 'scan': _scanData(scanPassageMetre(pack, p, mixedText: mixed))},
        ],
        if (refs.length > limit) 'more': refs.length - limit,
      };
    },
    (r) => [
      for (final line in _list(r, 'lines')) "${line['ref']}  ${_showMetre(line['scan']! as Json)}",
      if (r['more'] != null) "… ${r['more']} more",
      _credit(r),
    ].join('\n'),
  ),
];
