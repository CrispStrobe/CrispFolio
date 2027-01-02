part of '../details.dart';

// Only the ayah is shared. Scripts, word boundaries and even the
// presence of the opening formula may differ between editions.
Iterable<Widget> _quranStudyActions(
  BuildContext context,
  Shelf shelf,
  Pack pack,
  int passage, {
  Future<void> Function(PackInfo, List<String>)? inspect,
}) sync* {
  final ref = pack.refs[passage];
  final keys = verseKeys(ref);
  if (keys.length == 1 && isQuran(pack)) {
    yield TextButton.icon(
      icon: const Icon(Icons.account_tree_outlined, size: 18),
      label: Text(tr('Roots, themes and parallel ayahs')),
      onPressed: () => openQuranStudy(context, pack, keys.first),
    );
  }
  if (inspect != null && !shelf.offlineOnly && keys.length == 1) {
    final parts = keys.single.split('.');
    final address = Uri.https('corpus.quran.com', '/treebank.jsp', {
      'chapter': parts.first,
      'verse': parts.last,
    });
    yield TextButton.icon(
      icon: const Icon(Icons.open_in_new, size: 18),
      label: Text(tr('Quranic Arabic Corpus · Syntax of {0}', [ref])),
      onPressed: () async {
        if (!await launchUrl(address, mode: LaunchMode.externalApplication) && context.mounted) {
          shelf.notices.say(address.toString(), kind: NoticeKind.error);
        }
      },
    );
  }
  if (pack.info.edition == quranMorphologyEdition) return;
  final installed = shelf.packs.where((p) => p.edition == quranMorphologyEdition);
  if (installed.isEmpty) {
    yield TextButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ImportPage(format: 'qac', ayah: ref, parallel: pack.info.id),
        ),
      ),
      icon: const Icon(Icons.file_open_outlined),
      label: Text(tr('Import Quran morphology')),
    );
  }
  for (final other in installed) {
    yield TextButton.icon(
      onPressed: () => inspect == null
          ? openReader(context, other.id, ref: ref, compared: [pack.info.id])
          : inspect(other, [ref]),
      icon: const Icon(Icons.view_column_outlined),
      label: Text(tr('Study this ayah · {0}', [other.shownTitle])),
    );
  }
}

class _WordDetails extends StatefulWidget {
  const _WordDetails(
    this.detail, {
    required this.beside,
    required this.onLinked,
    required this.onSearch,
    required this.onWord,
    required this.onVisit,
    required this.onChanged,
  });

  final Detail detail;
  final Pack? Function(Pack pack)? beside;
  final VoidCallback? onLinked;
  final void Function(String query) onSearch;
  final void Function(int token) onWord;

  /// Explains another word and shows its place in the text.
  final void Function(int token) onVisit;

  /// Called with the text after a reading was chosen.
  final void Function(Pack pack) onChanged;

  @override
  State<_WordDetails> createState() => _WordDetailsState();
}

class _WordDetailsState extends State<_WordDetails> {
  /// Layers rendered or queried by [_WordDetailsState]; reading only these
  /// avoids eagerly initializing unrelated large layers (such as `form` or
  /// `head`) on the first word tap.
  static const _wordLayers = [
    'lemma',
    'strong',
    'morph',
    'pos',
    'gloss',
    'sense',
    'domain',
    'lang',
    'segment',
    'location',
    'tag',
    'analysis',
    'guess',
    'supplied',
    misreadLayer,
    nameLayer,
    'root',
    'camelCandidates',
  ];

  static Map<String, String> _readWordToken(Pack pack, int t) {
    final out = <String, String>{'text': pack.layer('text')!.value(t)};
    for (final name in _wordLayers) {
      final layer = pack.layer(name);
      if (layer == null) continue;
      final value = layer.value(t);
      if (value.isNotEmpty) out[name] = value;
    }
    return out;
  }

  static const _dictKinds = {AidKind.dictionary};
  static const _wordsKinds = {AidKind.words};
  static const _dictAndWordsKinds = {AidKind.dictionary, AidKind.words};

  late final Shelf _shelf = ShelfScope.of(context);
  late Pack _pack = widget.detail.pack;
  late List<Map<String, String>> _parts;
  late List<ArabicLexeme?> _lexemes;
  late List<ArabicPronounAnalysis?> _splits;
  late List<({String? lemma, String? root})?> _evidence;
  late List<ArabicMorph?> _morphs;
  List<LatinReading> _latin = const [];
  late Future<List<Json>> _entries;
  List<PackInfo>? _dictionaries;
  Widget? _cachedReadingAids;
  Set<AidKind>? _cachedReadingAidsKinds;
  Widget? _cachedMoreDictAids;

  bool get _served => _dictionaries!.isNotEmpty;

  Widget _readingAids(Set<AidKind> kinds) {
    if (_cachedReadingAids != null && identical(_cachedReadingAidsKinds, kinds)) {
      return _cachedReadingAids!;
    }
    _cachedReadingAidsKinds = kinds;
    return _cachedReadingAids = RepaintBoundary(child: ReadingAids(_pack, kinds: kinds));
  }

  Widget _moreDictAids() =>
      _cachedMoreDictAids ??= RepaintBoundary(child: ReadingAids(_pack, kinds: _dictKinds));

  List<PackInfo> _findDictionaries(Shelf shelf) => [
    for (final p in shelf.packs)
      if (p.references == 'lexicon' && servesLanguage(p.language, _pack.info.language)) p,
  ];

  void _loadWord() {
    _decoded.clear();
    final (_, from, to) = widget.detail.word!;
    _parts = [for (var t = from; t < to; t++) _readWordToken(_pack, t)];
    _latin = const [];
    if (familyOf(_pack.info.language) == 'latin' && _parts.length == 1) {
      final part = _parts.single;
      final lemma = part['lemma'];
      final pos = part['pos'];
      if (part['morph'] == null) {
        _latin = [
          for (final reading in latinStudyReadingsAt(_pack, from))
            if (_guessed(part) ||
                ((pos == null || reading.pos == wordClassOf(pos)) &&
                    (lemma == null || fold(reading.lemma, 'la') == fold(lemma, 'la'))))
              reading,
        ];
      }
    }
    _lexemes = [for (final part in _parts) _arabic ? arabicLexeme(part['text']!) : null];
    _evidence = [
      for (final part in _parts)
        if (part['camelCandidates'] case final String raw when _arabic)
          arabicCandidateEvidence(
            part['text']!,
            _decoded.putIfAbsent(raw, () => decodeArabicCandidates(raw)),
          )
        else
          null,
    ];
    _splits = [
      for (final (i, part) in _parts.indexed)
        if (part['camelCandidates'] case final String raw when _arabic)
          arabicReadingPreview(_pack, from + i, _decoded[raw]!).split
        else
          null,
    ];
    _morphs = [
      for (final (i, part) in _parts.indexed)
        _arabic &&
                _splits[i] == null &&
                part['segment'] == null &&
                (_guessed(part) || part['lemma'] == null)
            ? analyzeArabicWord(part['text']!)
            : null,
    ];
  }

  Future<void> _openTreebankEditor(BuildContext context, int tokenIndex) async {
    final snap = udTokenAt(_pack, tokenIndex);
    final edited =
        await showDialog<
          ({String lemma, String pos, String morph, String head, String relation, String ner})
        >(
          context: context,
          builder: (_) => _UdTreebankEditorDialog(snap: snap, tokenIndex: tokenIndex),
        );
    if (edited == null || !mounted) return;
    final headRaw = edited.head.trim();
    final parsedHead = headRaw.isEmpty ? -1 : int.tryParse(headRaw);
    if (headRaw.isNotEmpty &&
        (parsedHead == null || parsedHead < 0 || parsedHead >= _pack.tokenCount)) {
      _shelf.notices.say(
        'Head token must be between 0 and ${_pack.tokenCount - 1}',
        kind: NoticeKind.error,
      );
      return;
    }
    final bytes = correctTokenAnnotation(
      _pack,
      tokenIndex,
      lemma: edited.lemma.trim(),
      pos: edited.pos.trim(),
      morph: edited.morph.trim(),
      head: parsedHead,
      relation: edited.relation.trim(),
      ner: edited.ner.trim(),
    ).build();
    await _shelf.add(bytes);
    final updated = Pack.open(bytes);
    if (!mounted) return;
    setState(() {
      _pack = updated;
      _loadWord();
    });
    widget.onChanged(updated);
    _shelf.notices.say('Saved UD annotation for "${snap.text}"');
  }

  Future<void> _openApparatusEditor(BuildContext context, int start, int end) async {
    final lemma = _pack.text(start, end).trim();
    final edited =
        await showDialog<
          ({
            ApparatusStream stream,
            String body,
            String witnesses,
            String sourceRef,
            String category,
          })
        >(
          context: context,
          builder: (_) => _CriticalApparatusEditorDialog(lemma: lemma, start: start, end: end),
        );
    if (edited == null || !mounted) return;
    if (edited.stream != ApparatusStream.criticus && edited.body.trim().isEmpty) {
      _shelf.notices.say('Apparatus entry text cannot be empty', kind: NoticeKind.error);
      return;
    }
    final bytes = updatePackWithApparatus(
      _pack,
      stream: edited.stream,
      start: start,
      end: end,
      text: edited.body.trim(),
      witnesses: edited.witnesses.trim(),
      sourceRef: edited.sourceRef.trim(),
      category: edited.category.trim(),
    ).build();
    await _shelf.add(bytes);
    final updated = Pack.open(bytes);
    if (!mounted) return;
    setState(() {
      _pack = updated;
      _loadWord();
    });
    widget.onChanged(updated);
    _shelf.notices.say('Saved ${edited.stream.name} apparatus entry for "$lemma"');
  }

  @override
  void initState() {
    super.initState();
    _loadWord();
  }

  @override
  void didUpdateWidget(_WordDetails old) {
    super.didUpdateWidget(old);
    final packChanged = !identical(old.detail.pack, widget.detail.pack);
    if (packChanged) {
      _pack = widget.detail.pack;
      _dictionaries = _findDictionaries(ShelfScope.read(context));
      _cachedReadingAids = null;
      _cachedReadingAidsKinds = null;
      _cachedMoreDictAids = null;
    }
    if (packChanged ||
        old.detail.token != widget.detail.token ||
        old.detail.word != widget.detail.word) {
      _loadWord();
      _choosing = false;
      _cachedAlike = null;
      _doubts.clear();
      _classical = true;
      _contextual = false;
      _particle = _selectedParticle();
      if (_dictionaries != null) _entries = _lookUp();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final now = _findDictionaries(ShelfScope.of(context));
    // Replacing a dictionary must refresh an open word even if its ID stays
    // the same. Saving a translation should leave the rest of the pane alone.
    final particle = _selectedParticle();
    if (!listEquals(_dictionaries, now) || _particle != particle) {
      _particle = particle;
      _dictionaries = now;
      _entries = _lookUp();
    }
  }

  bool get _arabic => isArabic(_pack.info.language);
  bool _guessed(Map<String, String> part) => part['guess'] != null || isGuessed(_pack.info);

  Future<List<Json>> _lookUp() async {
    if (!_served) return [];
    final particle = _particle;
    final found = <Json>[];
    for (final (i, part) in _parts.indexed) {
      final strong = part['strong'], lemma = part['lemma'], surface = part['text']!;
      if (surface.isEmpty) continue;
      final morph = _morphs[i];
      final language = _pack.info.language;
      final seen = <String>{};
      final candidates = particle != null
          ? [(particle.lemma, false)]
          : [
              if (strong != null && _strongPattern.hasMatch(strong)) (strong, false),
              if (_lexemes[i] case final entry?) (entry.headword, false),
              if (_lexemes[i] case final entry?) (entry.laneHeadword, false),
              if (lemma != null && (!_arabic || !_guessed(part))) (lemma, false),
              (surface, false),
              for (final reading in _latin) (reading.lemma, true),
              if (familyOf(language) == 'latin') ...[
                if (lemma != null && part['pos'] != null && wordClassOf(part['pos']!) == 'name')
                  for (final variant in latinNameDictionaryLemmas(lemma)) (variant, true),
                for (final reading in _latin)
                  if (reading.pos == 'name')
                    for (final variant in latinNameDictionaryLemmas(reading.lemma)) (variant, true),
              ],
              if (_evidence[i]?.lemma case final lemma?) (lemma, true),
              if (morph != null && morph.proclitics.isNotEmpty)
                (
                  morph.normalized.substring(
                    morph.proclitics.join().length.clamp(0, morph.normalized.length),
                  ),
                  true,
                ),
              if (morph != null) (morph.stem, true),
            ];
      final ordered = {
        for (final (candidate, possibleMatch) in candidates)
          if (candidate.trim().isNotEmpty && seen.add(fold(candidate.trim(), language)))
            candidate.trim(): possibleMatch,
      };
      final first = ordered.keys.firstOrNull;
      if (first != null) {
        final result = await runCommand(_shelf, 'define', {
          'word': first,
          if (particle != null) 'field': 'headword',
          // A bare Latin form can have multiple readings even if its
          // spelling also occurs as a headword in its own right.
          if (familyOf(language) != 'latin' || first != surface || lemma != null)
            'fallbacks': ordered.keys.skip(1).join('\n'),
          'language': language,
          'places': 'yes',
        });
        if (!mounted) return found;
        found.addAll([
          for (final entry in (result['entries'] as List).cast<Json>())
            {
              ...entry,
              'tokenPart': i,
              if (ordered[entry['matched']] == true) 'possibleMatch': true,
            },
        ]);
      }
      if (_arabic &&
          particle == null &&
          _shelf.has('lisan-ar') &&
          !found.any(
            (e) =>
                e['tokenPart'] == i && e['dictionary'] == 'lisan-ar' && e['possibleMatch'] != true,
          )) {
        final roots = {
          if (!_guessed(part)) ?part['root'],
          ?_lexemes[i]?.root,
          for (final entry in found)
            if (entry['tokenPart'] == i && entry['possibleMatch'] != true)
              if (entry['root'] case final String root) root,
        };
        final tentative = roots.isEmpty;
        if (tentative) {
          if (_evidence[i]?.root ?? part['root'] case final root?) roots.add(root);
        }
        for (final root in roots) {
          final result = await runCommand(_shelf, 'define', {
            'word': root,
            'dictionary': 'lisan-ar',
            'language': language,
          });
          if (!mounted) return found;
          found.addAll([
            for (final entry in (result['entries'] as List).cast<Json>())
              if (entry['headword'] == root)
                {
                  ...entry,
                  'tokenPart': i,
                  'rootArticle': true,
                  if (tentative) 'possibleMatch': true,
                },
          ]);
        }
      }
    }
    return found;
  }

  // The lookup is shared with the word study dialog. Register a separate
  // section only when the lookup actually found tentative Arabic articles.
  Widget _wordSections(
    List<StudySection> sections, {
    required String? first,
    required Widget header,
    required List<Widget> introduction,
  }) {
    if (!_served) {
      return StudySections(
        'word',
        sections,
        first: first,
        sourceLanguage: _pack.info.language.split('-').first,
        header: header,
        introduction: introduction,
      );
    }
    return FutureBuilder<List<Json>>(
      key: ObjectKey(_entries),
      future: _entries,
      builder: (context, result) {
        final direct = <Json>[], tentative = <Json>[];
        final sources = _shelf.orderedDictionaries(_pack.info, _dictionaries!);
        final groups = <String, List<Json>>{};
        for (final entry in result.data ?? const <Json>[]) {
          if (_arabic && entry['possibleMatch'] == true) {
            tentative.add(entry);
          } else {
            (groups[entry['dictionary'] as String] ??= []).add(entry);
          }
        }
        for (final p in sources) {
          direct.addAll(groups.remove(p.id) ?? const []);
        }
        direct.addAll(groups.values.expand((e) => e));
        return StudySections(
          'word',
          [
            if (direct.isNotEmpty || result.hasError || (_particle == null && tentative.isEmpty))
              StudySection('articles', tr('Dictionary articles'), [
                if (result.hasError)
                  Message(explain(result.error!), icon: Icons.error_outline)
                else if (!result.hasData)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (result.data!.isEmpty)
                  Message(tr('No dictionary article found for this form.'))
                else
                  Entries(direct, foldSources: true),
              ], disclosure: true),
            ...sections,
            if (tentative.isNotEmpty)
              StudySection('possible-articles', tr('Possible dictionary matches'), [
                Entries(tentative, foldSources: true),
              ], collapsed: true),
          ],
          first: first,
          sourceLanguage: _pack.info.language.split('-').first,
          dictionaries: sources,
          header: header,
          introduction: introduction,
        );
      },
    );
  }

  List<Widget> _arabicDictionaries() {
    final stem = _parts.indexWhere((p) => p['root'] != null);
    final index = stem >= 0 ? stem : 0;
    final entry = _lexemes[index];
    final morph = _morphs[index];
    final part = _parts[index];
    final word =
        _particle?.lemma ??
        entry?.laneHeadword ??
        (morph == null && _splits[index] == null ? part['lemma'] : null) ??
        _evidence[index]?.lemma ??
        morph?.stem ??
        part['text']!;
    final root =
        (_guessed(part) ? null : part['root']) ??
        entry?.root ??
        _evidence[index]?.root ??
        (_splits[index] == null ? part['root'] : null) ??
        morph?.root;
    return [
      _dictionaryLink(
        "Lane’s Arabic–English Lexicon",
        Uri.https('www.laneslexicon.com', '/word/$word'),
      ),
      if (_particle == null && root != null && root.length >= 3)
        _dictionaryLink(
          'Lisān al-ʿArab and other Arabic lexicons',
          Uri.https('arabiclexicon.hawramani.com', '/$root/'),
        ),
    ];
  }

  Widget _dictionaryLink(String label, Uri address) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      icon: const Icon(Icons.open_in_new, size: 18),
      label: Text(label),
      onPressed: () async {
        if (!await launchUrl(address, mode: LaunchMode.externalApplication) && mounted) {
          _shelf.notices.say(address.toString(), kind: NoticeKind.error);
        }
      },
    ),
  );

  List<Widget> _latinSuggestions(BuildContext context) {
    final groups = <(String, String, String), Set<String>>{};
    final part = _parts.single;
    final word = part['text']!;
    final genders = latinStudyGenders(word, _latin);
    final unrestricted = _guessed(part) || (part['lemma'] == null && part['pos'] == null);
    final extra = unrestricted
        ? latinStudyAlternatives(word, _latin, genders)
        : const <LatinReading>[];
    for (final r in _latin.followedBy(extra)) {
      // A shared spelling can hide a change of stem quantity between tenses.
      final display = latinQuantityForm(_parts.single['text']!, r);
      final lines = groups[(display, r.lemma, r.pos)] ??= {};
      lines.add(explainFeatures(r.features));
      if (genders[r] case final options?) {
        lines.add(explainFeatures(latinWithGender(r, options.join(','))));
      }
    }
    final entries = <Widget>[];
    for (final MapEntry(key: (form, lemma, pos), value: readings) in groups.entries) {
      final label = explainWordClass(pos);
      entries.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    form == lemma ? form : '$form · ${tr('from {0}', [lemma])}',
                    style: readingStyle(context, _pack.info.language, 20),
                  ),
                ),
                const SizedBox(width: 6),
                analysisInfo(
                  context,
                  [
                    tr(
                      'Local Latin forms are ranked in context. The edition’s lemma and word class filter these forms when supplied by the editor.',
                    ),
                    '',
                    for (final r in _latin)
                      if (r.lemma == lemma && r.pos == pos)
                        [r.lemma, r.pos, r.features].where((s) => s.isNotEmpty).join(' · '),
                  ].join('\n'),
                  title: tr('Morphology'),
                ),
              ],
            ),
            Semantics(
              container: true,
              child: Text(
                [
                  trGrammar(label),
                  if (readings.first.isNotEmpty) trGrammar(readings.first),
                ].join(', '),
              ),
            ),
          ],
        ),
      );
      for (final alternative in readings.skip(1)) {
        entries.add(Text([form, trGrammar(label), trGrammar(alternative)].join(' · ')));
      }
    }
    return [
      entries.first,
      if (entries.length > 1)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(tr('More readings')),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: entries.skip(1).toList(),
        ),
    ];
  }

  static final _trailingWordPunct = RegExp(r'[,.;·:،؛؟!。]+$');
  static final _trailingNamedPunct = RegExp(r'[\s,.;·:]+$');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _pack.info;
    final word = widget.detail.word!;
    final direction = info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;
    final diplomatic = markedText(
      _pack,
      word.$2,
      word.$3,
      marks: _shelf.showPoints,
      caseEndings: _shelf.showCaseEndings,
    ).trim().replaceAll(_trailingWordPunct, '');
    final edLayer = _pack.layer(editionLayer);
    final editionText = edLayer == null
        ? null
        : [
            for (var t = word.$2; t < word.$3; t++)
              '${edLayer.value(t).isEmpty ? _pack.layer('text')!.value(t) : edLayer.value(t)}'
                  '${_pack.layer('after')!.value(t)}',
          ].join().trim().replaceAll(_trailingWordPunct, '');
    final hasDiff = editionText != null && editionText.isNotEmpty && editionText != diplomatic;
    final shownHeadline = _readingRange(_pack, _shelf, word.$2, word.$3);
    final parallel = widget.beside?.call(_pack);
    final aligned = parallel != null && linked(_pack, parallel);
    final isLatin = familyOf(info.language) == 'latin';
    final hasCounterpart =
        (_arabic || isLatin) && aligned && linkedTo(_pack, word.$2, word.$3, parallel).isNotEmpty;
    final earlyTranslation = _arabic && hasCounterpart;
    final latinCounterpart = isLatin && hasCounterpart;
    final hints = isLatin && _parts.length == 1 && _parts.single['gloss'] == null
        ? latinWordHints(
            _parts.single['text']!,
            appLanguage,
            _latin,
            lemma: _guessed(_parts.single) ? null : _parts.single['lemma'],
            pos: _guessed(_parts.single) || _parts.single['pos'] == null
                ? null
                : wordClassOf(_parts.single['pos']!),
            predictedLemma: _guessed(_parts.single) ? _parts.single['lemma'] : null,
            morphology: _guessed(_parts.single) ? null : _parts.single['morph'],
          )
        : const <LatinHint>[];
    const bavli = 'sefaria.bavli.';
    final daf = info.id.startsWith(bavli)
        ? Daf.parse(
            info.id.substring(bavli.length),
            _pack.refs[widget.detail.passage].split('.').first,
          )
        : null;
    final dafReading = daf == null ? null : knownDafWord(shownHeadline);
    final learningKey = LearningKey.at(_pack, word.$2);
    final status = _shelf.learningProfile?.status(learningKey) ?? LearningStatus.unknown;
    final model = analysisFor(info).where((m) => isAnalysedBy(info, m)).firstOrNull;
    final tree = hasSyntaxAt(_pack, word.$2);
    final analysed =
        (_arabic && _decoded.isNotEmpty) ||
        model != null ||
        tree ||
        _parts.any(
          (p) =>
              p['lemma'] != null || p['pos'] != null || p['morph'] != null || p['segment'] != null,
        );
    final heading = Row(
      children: [
        Flexible(
          child: Text(
            shownHeadline,
            textDirection: direction,
            style: readingStyle(context, info.language, 32).copyWith(height: 1.4),
          ),
        ),
        IconButton(
          tooltip: tr('Copy word'),
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.copy_outlined, size: 18),
          onPressed: () => _copyReading(context, shownHeadline),
        ),
        if (model == null &&
            _decoded.isEmpty &&
            _latin.isEmpty &&
            _parts.any((part) => _guessed(part) || part[nameLayer] != null))
          analysisInfo(
            context,
            [
              _pack.info.shownTitle,
              for (final part in _parts)
                for (final layer in ['text', 'lemma', 'pos', 'morph', 'guess', nameLayer])
                  if (part[layer] case final value?) '$layer · $value',
            ].join('\n'),
            title: tr('Morphology'),
          ),
        if (learningKey != null)
          IconButton(
            tooltip: tr('Learn this word'),
            icon: Icon(
              Icons.school_outlined,
              size: 20,
              semanticLabel: learningStatusLabel(status),
              color: switch (status) {
                LearningStatus.mastered => Colors.green,
                LearningStatus.declared => Colors.blue,
                LearningStatus.learning => Colors.amber.shade800,
                _ => Colors.grey,
              },
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LearnPage(initialPack: _pack, initialKey: learningKey),
              ),
            ),
          ),
      ],
    );
    final introduction = <Widget>[
      if (_latin.isNotEmpty) ..._latinSuggestions(context),
      if (isLatin &&
          _latin.isEmpty &&
          _parts.length == 1 &&
          ['lemma', 'pos', 'morph', 'gloss'].every((k) => _parts.single[k] == null))
        if (latinGuessText(_parts.single['text']!) case final guess?) Text(guess),
      for (final hint in hints) LatinHintLine(hint),
      if (latinCounterpart)
        _Counterparts(_pack, word.$2, word.$3, parallel, onChanged: widget.onLinked),
      if (hasDiff)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            _shelf.showEdition
                ? tr('Diplomatic text: {0}', [diplomatic])
                : tr('Edition text: {0}', [editionText]),
            style: theme.textTheme.bodySmall,
          ),
        ),
      if (isJudaeoArabic(info.language))
        Builder(
          builder: (context) {
            final jrbView = judaeoArabicToArabic(shownHeadline);
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${tr('Arabic script')}: ${jrbView.rendered}',
                    style: readingStyle(context, 'ar', 20),
                  ),
                  if (jrbView.hasAmbiguities)
                    Text(
                      '${tr('Ambiguous letters')}: ${jrbView.ambiguities.map((a) => a.summary).join(' · ')}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      // In the text of a manuscript or a stage.
      for (final a in _pack.annotationsOf(widget.detail.passage))
        if (a.type == stateMark && a.start < word.$3 && a.end > word.$2)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              a.data['basis'] == StateBasis.unrecorded.name
                  ? tr('The edition does not say what stands here')
                  : a.data['edition'] == null
                  ? tr('Not in the edition')
                  : tr('In the edition: {0}', [a.data['edition']]),
              style: theme.textTheme.bodySmall,
            ),
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _wordSections(
          [
            StudySection(
              'word',
              model == null
                  ? tr('Word analysis')
                  : "${tr('Word analysis')} · ${model.title.split(' ').first}",
              [
                if (_parts.length == 1)
                  ?_camelCandidates(context, word.$2, _parts.single['camelCandidates']),
                ?_points(context, word.$2),
                if (dafReading case (final language, final root))
                  Text('${trLanguage(language)} · ${tr("Root · {0}", [root])}'),
                if (isQuran(_pack) && _pack.layer('root') == null)
                  ..._quranStudyActions(context, _shelf, _pack, widget.detail.passage),
                if (info.edition == quranMorphologyEdition && !_shelf.offlineOnly)
                  if (_parts.first['location']?.split(':') case [
                    final chapter,
                    final verse,
                    final wordNumber,
                    _,
                  ])
                    _dictionaryLink(
                      tr('Quranic Arabic Corpus · Word {0}', [wordNumber]),
                      Uri.https('corpus.quran.com', '/wordmorphology.jsp', {
                        'location': '($chapter:$verse:$wordNumber)',
                      }),
                    ),
                if (info.id == 'munqidh' && !_shelf.forStore && !_pack.hasLayer(classicalLayer))
                  OutlinedButton.icon(
                    icon: const Icon(Icons.download),
                    label: Text(
                      _pack.hasLayer('camelCandidates')
                          ? tr('Download classical Arabic rankings')
                          : tr('Download CAMeL Morph readings'),
                    ),
                    onPressed: _shelf.downloads.containsKey(info.id)
                        ? null
                        : () =>
                              getEntry(_shelf, catalogue.firstWhere((e) => e.info().id == info.id)),
                  ),
                if (_pack.hasLayer('segment')) ...[
                  SourceCredit(info),
                  Text(tr('Segments in reading order'), style: theme.textTheme.titleSmall),
                ],
                for (final (i, part) in _parts.indexed)
                  _part(
                    context,
                    part,
                    i,
                    word.$2 + i,
                    alone: _parts.length == 1,
                    modelDetails: model != null,
                  ),
                if (tree && _shelf.showSentence) _Sentence(_pack, word.$2, onWord: widget.onWord),
                if (isLatin) const LatinDictionaryDownloads(),
                ReadingAids.analysis(_pack),
                PassageNlp(
                  _pack,
                  widget.detail.passage,
                  selectedToken: word.$2,
                  onWord: widget.onWord,
                ),
              ],
              disclosure: analysed,
              actions: [
                if (model != null) _modelInfo(model, word.$2, word.$3),
                if (tree)
                  IconButton(
                    tooltip: _shelf.showSentence
                        ? tr('Hide the sentence')
                        : tr('The sentence as a tree'),
                    visualDensity: VisualDensity.compact,
                    isSelected: _shelf.showSentence,
                    icon: const Icon(Icons.account_tree_outlined, size: 20),
                    onPressed: () {
                      _shelf.showSentence = !_shelf.showSentence;
                      _shelf.saveSettings();
                    },
                  ),
              ],
            ),
            if (_arabic)
              StudySection.lazy(
                'arabic-dictionaries',
                tr('Arabic dictionaries and examples'),
                available: true,
                collapsed: true,
                builder: () => [
                  ArabicDictionary(
                    arabicStudyTerm(_particle?.lemma ?? shownHeadline),
                    preferredId: info.id,
                    // Use consensus across spelling-compatible readings only.
                    camelLemma: _particle?.lemma ?? _evidence.singleOrNull?.lemma,
                    lemmas: [
                      for (final part in _parts)
                        if (!_guessed(part) && part['lemma'] != null) part['lemma']!,
                    ],
                  ),
                  ArabicDictionaryDownloads(title: tr('Manage Arabic downloads')),
                ],
              ),
            StudySection('sentence', tr('Translation'), [
              if (aligned) ...[
                if (!latinCounterpart)
                  _Counterparts(_pack, word.$2, word.$3, parallel, onChanged: widget.onLinked),
                if (!earlyTranslation) _Renderings(_pack, word.$2, parallel),
              ],
              if (!_arabic) QuickTranslation(_pack, widget.detail.passage),
              _WordPhilosophicalTerms(
                shownHeadline,
                info.language,
                lemma: _parts.length == 1 ? _parts.single['lemma'] : null,
              ),
            ]),
            if (earlyTranslation)
              StudySection('renderings', tr('Its counterparts throughout the text'), [
                _Renderings(_pack, word.$2, parallel),
              ]),
            StudySection.lazy(
              'word-citations',
              tr('Related passages'),
              available: true,
              collapsed: true,
              builder: () => [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    icon: const Icon(Icons.format_quote_outlined),
                    label: Text(tr('Cite passage')),
                    onPressed: () => _showCitationDialog(
                      context,
                      _pack,
                      widget.detail.passage,
                      widget.detail.passage,
                    ),
                  ),
                ),
                _CrossReferences(_pack, widget.detail.passage),
                _PassageCitations(_pack, widget.detail.passage),
                _CitingArticles(_pack, widget.detail.passage),
              ],
            ),
            StudySection('sources', tr('More dictionaries'), [
              if (!kIsWeb && daf != null && dafReading == null)
                TextButton(
                  onPressed: () => dafWord(context, daf, shownHeadline),
                  child: Text(tr('Send word to talmud.dev · Language and root')),
                ),
              if ((!_served && !_arabic && !isLatin) || !_parts.any((p) => p.containsKey('lemma')))
                _readingAids(
                  !_served && !_arabic && !isLatin
                      ? (!_parts.any((p) => p.containsKey('lemma'))
                            ? _dictAndWordsKinds
                            : _dictKinds)
                      : _wordsKinds,
                ),
              if (_served || _arabic)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(tr('More dictionaries'), style: theme.textTheme.bodyMedium),
                  children: [if (_arabic) ..._arabicDictionaries(), _moreDictAids()],
                ),
              if (info.language.startsWith('de'))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(Icons.travel_explore),
                    label: Text(tr('Look up in Grimm and other dictionaries')),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => LookupPage(word: _parts.first['text'], online: true),
                      ),
                    ),
                  ),
                ),
            ]),
            if (_arabic && _parts.indexed.any((part) => _showHeuristic(part.$1)))
              StudySection('guesses', tr('Suggested analyses'), [
                for (final (i, part) in _parts.indexed)
                  if (_showHeuristic(i))
                    _part(
                      context,
                      part,
                      i,
                      word.$2 + i,
                      alone: _parts.length == 1,
                      suggestions: true,
                    ),
              ], collapsed: true),
          ],
          header: heading,
          introduction: introduction,
          first: _arabic && _decoded.isNotEmpty
              ? 'word'
              : earlyTranslation
              ? 'sentence'
              : model != null ||
                    _latin.isNotEmpty ||
                    _parts.any((p) => !_guessed(p) && (p['lemma'] != null || p['morph'] != null))
              ? 'word'
              : null,
        ),
        const SizedBox(height: 12),
        Text(
          '${shownRef(_pack.refs[widget.detail.passage], info.references)} · ${info.shownTitle}',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _modelInfo(AnalysisModel model, int start, int end) {
    final busy = _shelf.adding.keys.any(
      (key) => key.$2 == AidKind.analysis || key.$2 == AidKind.names,
    );
    const layers = ['text', 'lemma', 'pos', 'morph', 'relation', 'head'];
    return IconButton(
      tooltip: tr('Technical metadata'),
      visualDensity: VisualDensity.compact,
      icon: const Icon(Icons.info_outline, size: 18),
      onPressed: () => showModelAbout(
        context,
        model,
        details: [
          for (var t = start; t < end; t++)
            for (final layer in layers)
              if (_pack.layer(layer)?.value(t) case final value? when value.isNotEmpty)
                '$layer · $value',
        ].join('\n'),
        onRemove: !busy && _shelf.installedModels.contains(model.id)
            ? () => _removeModel(model)
            : null,
      ),
    );
  }

  Future<void> _removeModel(AnalysisModel model) async {
    final shelf = _shelf;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Remove {0}?', [trMessage(model.title)])),
        content: Text(tr('Saved analyses stay in the text.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Remove'))),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await shelf.removeModel(model.id);
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  bool _choosing = false;

  /// Where else the word was read as it was here before a reader chose.
  ({List<int> doubtful, List<int> chosen})? _cachedAlike;
  ({List<int> doubtful, List<int> chosen}) get _alike =>
      _cachedAlike ??= placesLikeChosen(_pack, widget.detail.word!.$2);

  Future<void> _choose(List<int> tokens, String reading) async {
    setState(() => _choosing = true);
    try {
      final pack = await _shelf.chooseReading(_pack.info.id, tokens, reading);
      if (mounted) widget.onChanged(pack);
    } on Exception catch (e) {
      _shelf.notices.say(explain(e), kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  /// Where the next doubtful word is, with and without case endings. In a whole
  /// Bible with few doubts, finding it takes some time.
  final _doubts = <bool, ({int? next, int near})>{};

  PopupMenuItem<String>? _nextDoubt(int token) {
    final endings = _shelf.showCaseEndings;
    final added = AddedMarks.of(_pack, token, caseEndings: endings);
    if (added == null ||
        !(added.doubtful || added.chosen) ||
        isUncalibratedMark(_pack.info, added)) {
      return null;
    }
    final (:next, :near) = _doubts[endings] ??= doubtsAfter(_pack, token, caseEndings: endings);
    if (next == null) return null;
    final title = tr('Review next vocalization');
    final ref = _pack.refs[_pack.passageOf(next)];
    final explanation = [
      tr(
        'Go to the next word with an automatic vowel or accent score below {0}%. After the last match, start at the beginning.',
        [(sureShare * 100).round()],
      ),
      tr(
        'The count covers other matching words in this section. Choosing a reading removes that word from review.',
      ),
      if (!endings && hasCaseEndings(_pack.info.language))
        tr('Scores for readings that differ only in the hidden final vowels are combined.'),
      tr('Next match · {0}', [shownRef(ref, _pack.info.references)]),
    ].join('\n\n');
    return PopupMenuItem<String>(
      value: 'vocalization',
      enabled: !_choosing,
      onTap: () => widget.onVisit(next),
      child: Row(
        children: [
          const Icon(Icons.skip_next, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(near == 0 ? title : '$title (${grouped(near)})')),
          analysisInfo(context, explanation),
        ],
      ),
    );
  }

  /// Where the points or accents come from that this text does not have itself.
  Widget? _points(BuildContext context, int token) {
    final added = AddedMarks.of(_pack, token, caseEndings: _shelf.showCaseEndings);
    if (added == null || added.unknown) return null;
    final theme = Theme.of(context).textTheme, info = _pack.info;
    String percent(double share) => '${(share * 100).round()} %';
    final provenance = VowelProvenance(info, _shelf);
    final automatic = added.edition == null && !added.chosen;
    final told = switch (added) {
      AddedMarks(edition: final id?, :final ref?) => tr('Points and accents as in {0}, {1}', [
        _shelf.packs.where((p) => p.id == id).firstOrNull?.shownTitle ?? id,
        [for (final r in ref.split('-')) shownRef(r, info.references)].join('–'),
      ]),
      AddedMarks(chosen: true) => tr('You chose this reading'),
      AddedMarks() when isUncalibratedMark(info, added) => tr(
        'Experimental vowel signs. No confidence estimate is available.',
      ),
      AddedMarks(:final share!) =>
        added.doubtful
            ? tr('Points and accents added by a program, doubtful ({0})', [percent(share)])
            : tr('Points and accents added by a program ({0})', [percent(share)]),
    };
    if (automatic &&
        _arabic &&
        !added.byModel &&
        _parts.length == 1 &&
        (_decoded[_parts.single['camelCandidates']]?.isNotEmpty ?? false)) {
      // The marks layer ranks spellings independently of CAMeL's analysis.
      // Keep that evidence with the reading details, not as a second attribution.
      return null;
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (automatic)
            Row(
              children: [
                Flexible(child: Text(provenance.label, style: theme.bodySmall)),
                IconButton(
                  tooltip: tr('Technical metadata'),
                  icon: const Icon(Icons.info_outline, size: 18),
                  onPressed: () => provenance.show(
                    context,
                    title: provenance.label,
                    details: told,
                    scores: addedLetterScores(_pack, token, caseEndings: _shelf.showCaseEndings),
                  ),
                ),
              ],
            )
          else
            Text(told, style: theme.bodySmall),
          for (final (places, label) in [
            (
              _alike.doubtful,
              trPlural(
                _alike.doubtful.length,
                'Read it like this at one more doubtful place',
                'Read it like this at {0} more doubtful places',
              ),
            ),
            (
              _alike.chosen,
              trPlural(
                _alike.chosen.length,
                'Read it like this at the other place that you changed',
                'Read it like this at the {0} other places that you changed',
              ),
            ),
          ])
            if (places.isNotEmpty)
              TextButton(
                onPressed: _choosing ? null : () => _choose(places, shownWholeWord(_pack, token)),
                child: Text(label),
              ),
          for (final (text, share) in added.others)
            Tooltip(
              message: tr('Choose this reading'),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _choosing ? null : () => _choose([token], text),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  // Two texts, so that a word from right to left does not turn the number.
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(text, style: readingStyle(context, info.language, 20, typed: true)),
                      // Once a reader has chosen, the figures say nothing any more.
                      if (!added.chosen)
                        Text(
                          share == 0 ? tr('by the model') : percent(share),
                          style: theme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Whom a pronoun means, and who does what to whom.
  List<Widget> _named(BuildContext context, int token) {
    final info = _pack.info, passage = widget.detail.passage;
    final byHow = <String, List<NamedWord>>{};
    for (final w in namedBy(_pack, token)) {
      (byHow[w.how] ??= []).add(w);
    }
    final relation = _pack.layer('relation')?.value(token) ?? '';
    // A single resolved head is already shown beside its relation.
    final head = int.tryParse(_pack.layer('head')?.value(token) ?? '');
    if (relation.isNotEmpty && head != null && head >= 0 && head < _pack.tokenCount) {
      byHow.remove('head');
    }
    // The subject is mostly the one who acts, said twice.
    if (byHow.containsKey('A0')) byHow.remove('subject');
    String text(NamedWord w) {
      final at = _pack.passageOf(w.from);
      final word = _pack.text(w.from, w.to).replaceAll(_trailingNamedPunct, '');
      return at == passage ? word : '$word (${shownRef(_pack.refs[at], info.references)})';
    }

    return [
      for (final MapEntry(key: how, value: words) in byHow.entries)
        Text(
          '${switch (how) {
            'refers' => tr('Means'),
            'subject' => tr('Subject'),
            'head' => tr('Depends on'),
            'A0' => tr('Who'),
            'A1' => tr('Whom or what'),
            _ => tr('Also involved'),
          }}: ${words.take(4).map(text).join(', ')}${words.length > 4 ? ' …' : ''}'
          '${how == 'head' && relation.isNotEmpty ? ' (${trGrammar(explainRelation(relation))})' : ''}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
    ];
  }

  bool _classical = true;
  bool _contextual = false;

  // The pane rebuilds when definitions arrive or a display setting changes.
  // Cache only this selection and keep the original classical ordering intact.
  final _decoded = <String, List<Json>>{};

  ({
    Json? example,
    List<Json> candidates,
    String? chosen,
    bool canRank,
    int contextual,
    bool useContext,
    String? live,
  })
  _selection(int token, List<Json> stored) {
    final live = _classical ? _shelf.liveArabicReading(_pack, widget.detail.passage, token) : null;
    final (:candidates, :canRank, :chosen) = arabicCandidates(
      _pack,
      token,
      stored,
      modern: !_classical,
      live: live,
    );
    final source = _pack.layer('text')!.value(token);
    final contextual = candidates.indexWhere(
      (c) =>
          c['ca'] == true &&
          c['diac'] is String &&
          compatibleArabicReading(source, c['diac'] as String),
    );
    final useContext = _contextual && contextual >= 0 && chosen == null;
    if (useContext) candidates.insert(0, candidates.removeAt(contextual));
    // Display the morphological features of the same spelling as the
    // preview, even if a higher-ranked candidate changed the source letters.
    final example = candidates.where((c) {
      final form = c['diac'];
      return form is String &&
          (chosen != null
              ? sameArabicReading(form, chosen)
              : compatibleArabicReading(source, form));
    }).firstOrNull;
    return (
      example: example,
      candidates: candidates,
      chosen: chosen,
      canRank: canRank,
      contextual: contextual,
      useContext: useContext,
      live: live,
    );
  }

  ArabicParticle? _particle;
  ArabicParticle? _selectedParticle() {
    if (!_arabic || _parts.length != 1) return null;
    final stored = _decoded[_parts.single['camelCandidates']];
    if (stored == null || stored.isEmpty) return null;
    return arabicParticle(_selection(widget.detail.word!.$2, stored).example);
  }

  Widget? _camelCandidates(BuildContext context, int token, String? raw, {bool summary = false}) {
    if (raw == null) return null;
    final stored = _decoded.putIfAbsent(raw, () => decodeArabicCandidates(raw));
    if (stored.isEmpty) return null;
    final style = readingStyle(context, _pack.info.language, 21, typed: true);
    final (:example, :candidates, :chosen, :canRank, :contextual, :useContext, :live) = _selection(
      token,
      stored,
    );
    final particle = arabicParticle(example);
    final source = _pack.layer('text')!.value(token);
    final preview = example?['diac'] as String?;
    String groupedFeatures(List<Json> readings) {
      final rows = <String, Set<String>>{};
      for (final c in readings) {
        final key = camelFeatures({...c, 'cas': null}, alternatives: candidates);
        final cases = rows[key] ??= {};
        const names = {'n': 'nominative', 'a': 'accusative', 'g': 'genitive'};
        if (names[c['cas']] case final name?) cases.add(trGrammar(name));
      }
      return rows.entries
          .map((e) => [e.key, e.value.join(' / ')].where((s) => s.isNotEmpty).join(' · '))
          .where((s) => s.isNotEmpty)
          .join('\n');
    }

    final root = particle == null ? camelRoot(example?['root']) : null;
    final lemma = example?['lex'] as String?;
    final verb = example?['pos'] == 'verb';
    final ranking = useContext
        ? 'CAMeLBERT-CA'
        : _classical
        ? tr('Classical Arabic')
        : tr('Modern Arabic');
    final groups = <(Object?, Object?, Object?), List<Json>>{};
    for (final c in candidates) {
      (groups[(c['diac'], c['lex'], c['root'])] ??= []).add(c);
    }
    final summaryFeatures = example == null
        ? ''
        : groupedFeatures([
            for (final c in groups[(preview, lemma, example['root'])]!)
              if (c['pos'] == example['pos'] &&
                  c['gen'] == example['gen'] &&
                  c['num'] == example['num'] &&
                  c['per'] == example['per'] &&
                  c['asp'] == example['asp'] &&
                  c['vox'] == example['vox'] &&
                  c['mod'] == example['mod'])
                c,
          ]);
    Widget reading(List<Json> group) {
      final candidate = group.first;
      return ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        trailing: switch (candidate['diac']) {
          final String form when sameArabicReading(form, chosen) => Tooltip(
            message: tr('You chose this reading'),
            child: const Icon(Icons.check),
          ),
          final String form
              when widget.detail.word!.$3 - widget.detail.word!.$2 == 1 &&
                  form != source &&
                  sameArabicLetters(source, form) =>
            IconButton(
              tooltip: tr('Choose this reading'),
              icon: const Icon(Icons.check_circle_outline),
              onPressed: _choosing
                  ? null
                  : () {
                      Navigator.of(context, rootNavigator: true).pop();
                      _choose([token], form);
                    },
            ),
          _ => null,
        },
        title: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            [
              candidate['diac'],
              candidate['lex'],
              if (camelRoot(candidate['root']) != null) candidate['root'],
            ].whereType<String>().where((value) => value.isNotEmpty).toSet().join('  ·  '),
            textDirection: TextDirection.rtl,
            style: style,
          ),
        ),
        subtitle: switch (arabicPronounAnalysis(candidate)) {
          final split? => ArabicPronounDetails(split),
          null => Text(groupedFeatures(group)),
        },
      );
    }

    if (summary && example == null) return null;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (particle?.prefix case final prefix?)
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SelectableText(prefix, textDirection: TextDirection.rtl, style: style),
              if (_shelf.showTransliteration) Text(prefix == 'وَ' ? 'wa-' : 'fa-'),
              Text(prefix == 'وَ' ? tr('and · conjunction') : tr('so · conjunction')),
            ],
          )
        else if (preview != null)
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(preview, textDirection: TextDirection.rtl, style: style),
              if (_shelf.showTransliteration)
                if (transliterate(preview, _pack.info.language) case final latin?)
                  Text(latin, textDirection: TextDirection.ltr),
              if (!summary)
                IconButton(
                  tooltip: tr('Copy reading'),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.copy_outlined, size: 17),
                  onPressed: () => _copyReading(context, preview),
                ),
            ],
          ),
        if (example != null) ...[
          if (lemma != null && lemma.isNotEmpty)
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (particle?.prefix == null)
                  Text(tr('Lemma'), style: Theme.of(context).textTheme.labelMedium),
                SelectableText(lemma, textDirection: TextDirection.rtl, style: style),
                if (_shelf.showTransliteration)
                  if (transliterate(lemma, 'ar') case final latin?)
                    Text(latin, textDirection: TextDirection.ltr),
                if (particle?.mood case final mood?)
                  Text(
                    mood == 'jussive'
                        ? tr('did not · negative particle · governs the jussive')
                        : tr('will not · negative particle · governs the subjunctive'),
                  ),
                if (!summary && root != null) ...[
                  _arabicLink(
                    token,
                    ArabicKey.lemma,
                    lemma,
                    true,
                    camelFamily: root,
                    camelPos: example['pos'] as String?,
                    compact: true,
                  ),
                  if (verb || const {'noun', 'adj', 'noun_prop'}.contains(example['pos']))
                    IconButton(
                      tooltip: tr(verb ? 'Conjugation' : 'Declension'),
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.table_chart_outlined, size: 19),
                      onPressed: () => _inflectionDialog(context, _pack, example, root, lemma),
                    ),
                ],
              ],
            ),
          if (arabicPronounAnalysis(example) case final split?)
            ArabicPronounDetails(split)
          else if (particle?.mood == null && summaryFeatures.isNotEmpty)
            Text(summaryFeatures),
          if (root != null && summary)
            _arabicLink(token, ArabicKey.root, root, true, camelFamily: root, studyDialog: context),
          if (root != null)
            ArabicRootSummary(
              root: root,
              lemma: lemma,
              showFamily: _lexemes[token - widget.detail.word!.$2]?.root != root,
              action: summary
                  ? null
                  : _arabicLink(
                      token,
                      ArabicKey.root,
                      root,
                      true,
                      camelFamily: root,
                      compact: true,
                    ),
            ),
        ],
      ],
    );
    if (summary) return details;
    final marks = AddedMarks.of(_pack, token, caseEndings: _shelf.showCaseEndings);
    final explanation = [
      if (marks != null &&
          !marks.byModel &&
          marks.share != null &&
          !marks.chosen &&
          marks.edition == null) ...[
        tr(
          'Vowel selection uses spelling frequencies weighted by the preceding and following words. The score is a relative weight among recorded spellings.',
        ),
        'CrispFolio · marks · ${marks.share}',
        for (final source in VowelProvenance(_pack.info, _shelf).sources)
          '${tr("Reference texts")} · ${source.id} · ${source.licence.name}\n${source.source}',
      ],
      tr(
        'The form, lemma and features belong to one CAMeL reading. For older packs, person and aspect are shown only when the form identifies them.',
      ),
      if (useContext)
        tr('CAMeLBERT-CA suggestion (experimental)')
      else if (live != null && chosen == null)
        'CrispNLP · CAMeL Morph'
      else if (canRank)
        tr(
          _classical
              ? 'Classical spelling and case cues with modern context scores'
              : 'Ranked in context by a model trained on modern Arabic',
        ),
      if (example != null)
        [
          for (final k in ['pos', 'asp', 'per', 'gen', 'num', 'cas', 'vox', 'mod'])
            if (example[k] != null) '$k=${example[k]}',
        ].join(' · '),
    ].join('\n\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        details,
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (chosen == null && (canRank || contextual >= 0))
              PopupMenuButton<String>(
                tooltip: tr('Rank readings'),
                initialValue: useContext
                    ? 'context'
                    : _classical
                    ? 'classical'
                    : 'modern',
                onSelected: (mode) => setState(() {
                  _contextual = mode == 'context';
                  _classical = mode != 'modern';
                  _particle = _selectedParticle();
                  _entries = _lookUp();
                }),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'classical', child: Text(tr('Classical Arabic'))),
                  if (canRank) PopupMenuItem(value: 'modern', child: Text(tr('Modern Arabic'))),
                  if (contextual >= 0)
                    PopupMenuItem(
                      value: 'context',
                      child: Text(tr('CAMeLBERT-CA suggestion (experimental)')),
                    ),
                ],
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        tr('Ranking · {0}', [ranking]),
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ],
                ),
              ),
            analysisInfo(
              context,
              [
                explanation,
                if (canRank)
                  tr(
                    'Classical ranking uses the sentence model or stored context and case rules. Modern ranking sorts by nativeRank, then modernOrder. Neither changes the text.',
                  ),
                if (chosen != null) tr('You chose this reading'),
              ].join('\n\n'),
              title: tr('CAMeL Morph readings'),
            ),
            IconButton(
              tooltip: tr('Other readings'),
              icon: const Icon(Icons.list_alt_outlined, size: 20),
              visualDensity: VisualDensity.compact,
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialog) => AlertDialog(
                  title: Text(tr('CAMeL Morph readings')),
                  content: SizedBox(
                    width: 480,
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: groups.length,
                      itemBuilder: (_, i) => reading(groups.values.elementAt(i)),
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(dialog), child: Text(tr('Close'))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // The selected analyzer reading already includes its own lemma and root.
  // Never add a second, incompatible root from prefix stripping below it.
  bool _showHeuristic(int i) {
    final part = _parts[i];
    final stored = _decoded[part['camelCandidates']];
    if (stored != null &&
        stored.any(
          (c) => c['diac'] is String && compatibleArabicReading(part['text']!, c['diac'] as String),
        )) {
      return false;
    }
    return _morphs[i] != null || (_guessed(part) && part['root'] != null);
  }

  String _editionGrammar(Map<String, String> part) {
    if (_latin.isNotEmpty) return '';
    // A compatible CAMeL reading already supplies a single complete analysis.
    if (_arabic &&
        (_guessed(part) || part['lemma'] == null) &&
        part['segment'] == null &&
        part['camelCandidates'] != null &&
        part['morph'] == null) {
      return '';
    }
    return readingGrammar(
      part['lang'] ?? _pack.info.language,
      part['pos'],
      part['morph'],
      withCode: true,
    );
  }

  Widget _grammarLine(BuildContext context, Map<String, String> part, String label) {
    final code = part['morph'];
    final text = Text(label, style: Theme.of(context).textTheme.bodyMedium);
    if (code == null || label.contains(code) || part['analysis'] != null) return text;
    return Row(
      children: [
        Expanded(child: text),
        analysisInfo(context, [_pack.info.shownTitle, ?part['pos'], code].join(' · ')),
      ],
    );
  }

  Widget _part(
    BuildContext context,
    Map<String, String> part,
    int index,
    int token, {
    required bool alone,
    bool suggestions = false,
    bool modelDetails = false,
  }) {
    final theme = Theme.of(context);
    final info = _pack.info;
    final entry = _lexemes[index], arabicMorph = _morphs[index];
    final guessed = _guessed(part);
    final possibleRoot =
        _evidence[index]?.root ??
        (guessed && _splits[index] == null ? part['root'] : null) ??
        arabicMorph?.root;
    final byForm = (_arabic && guessed) || _formsQuery(part) == null;
    final annotated = part.containsKey('segment');
    final silent = part['text']!.isEmpty;
    final grammar = _editionGrammar(part);
    final raw = part['analysis'];
    final relation = _pack.layer('relation')?.value(token) ?? '';
    final head = inlineHead(_pack, token);
    final query = silent
        ? null
        : byForm
        ? '"${part['text']}"'
        : _formsQuery(part);
    final strong = part['strong'];
    final studyTarget = byForm
        ? part['text']
        : strong != null && isStrongNumber(strong)
        ? strong
        : part['lemma'];
    Widget arabic(String text) => Text(
      text,
      textDirection: TextDirection.rtl,
      style: readingStyle(context, info.language, 24),
    );
    if (suggestions) {
      final description = [
        if (arabicMorph?.pos case final pos?) trGrammar(explainWordClass(wordClassOf(pos))),
        for (final feature in arabicMorph?.features ?? const <String>[])
          if (explainMorphology(feature, info.language) case final meaning? when meaning.isNotEmpty)
            trGrammar(meaning),
      ].join(' · ');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (arabicMorph != null)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (description.isNotEmpty) Text(description),
                      arabic(
                        [
                          ...arabicMorph.proclitics,
                          arabicMorph.stem,
                          ...arabicMorph.enclitics,
                        ].join(' + '),
                      ),
                    ],
                  ),
                ),
                analysisInfo(
                  context,
                  tr('Segmentation uses prefixes, suffixes and patterns in the written form.'),
                ),
              ],
            ),
          if (entry == null &&
              !const {'PART', 'ADP', 'PRON', 'CCONJ', 'SCONJ', 'DET'}.contains(arabicMorph?.pos) &&
              (!isQuran(_pack) || guessed) &&
              possibleRoot != null &&
              possibleRoot.length >= 3)
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [Text(tr('Possible root')), arabic(possibleRoot.split('').join(' '))],
            ),
          if (isQuran(_pack) && guessed)
            for (final key in [ArabicKey.root, ArabicKey.lemma])
              if (part[key.layer] != null)
                if (key.at(_pack, token) case final value?) _arabicLink(token, key, value, true),
          if (isQuran(_pack) && _pack.layer('root') == null)
            if (ArabicKey.possibleRoot.at(_pack, token) case final value?)
              _arabicLink(token, ArabicKey.possibleRoot, value, true),
          if (possibleRoot case final root?
              when (guessed || part['root'] == null) &&
                  entry == null &&
                  root.length >= 3 &&
                  _shelf.has('arabic-verb-tables'))
            TextButton.icon(
              icon: const Icon(Icons.menu_book_outlined, size: 20),
              label: Text(tr('Look up verb patterns for {0}', [root])),
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => LookupPage(word: root))),
            ),
        ],
      );
    }
    return Padding(
      padding: EdgeInsets.only(top: alone ? 0 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!alone ||
              (!_arabic &&
                  part['lemma'] != null &&
                  part['lemma'] != part['text'] &&
                  _latin.isEmpty))
            Text.rich(
              TextSpan(
                children: [
                  if (!alone)
                    TextSpan(
                      text: silent ? tr('Unwritten suffix') : '${part['text']}  ',
                      style: readingStyle(context, info.language, 20),
                    ),
                  if (!_arabic)
                    if (part['lemma'] case final lemma?)
                      TextSpan(
                        text: alone ? tr('from {0}', [lemma]) : lemma,
                        style: readingStyle(
                          context,
                          info.language,
                          20,
                        ).copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                ],
              ),
            ),
          if (annotated)
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      ?part['location'],
                      switch (part['segment']) {
                        'PREFIX' => tr('Prefix'),
                        'SUFFIX' => tr('Suffix'),
                        _ => tr('Stem'),
                      },
                      ?part['tag'],
                    ].join(' · '),
                    textDirection: TextDirection.ltr,
                  ),
                ),
                if (raw != null) analysisInfo(context, raw),
              ],
            ),
          if (grammar.isNotEmpty)
            if (modelDetails)
              Text(grammar, style: theme.textTheme.bodyMedium)
            else
              _grammarLine(context, part, grammar),
          if (relation.isNotEmpty && relation != '_')
            if (head != null)
              TextButton(
                onPressed: () => widget.onWord(head),
                child: Text(
                  '${trGrammar(explainRelation(relation))} → ${_pack.layer('text')!.value(head)}',
                ),
              )
            else
              Text(trGrammar(explainRelation(relation)), style: theme.textTheme.bodySmall),
          if (_arabic && _particle == null) ...[
            if (entry?.headword ?? (byForm ? null : part['lemma']) case final headword?)
              arabic(headword),
            if (entry != null) ...[
              Text(trMessage(entry.gloss), style: theme.textTheme.bodyLarge),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(tr('Root in Lane')),
                  arabic(entry.root.split('').join(' ')),
                  arabic(entry.rootWord),
                ],
              ),
              Text(trMessage(entry.rootGloss), style: theme.textTheme.bodyMedium),
              if (!_shelf.has('lane-ar'))
                _dictionaryLink(
                  "Lane’s Arabic–English Lexicon",
                  Uri.https('www.laneslexicon.com', '/word/${entry.laneHeadword}'),
                ),
            ],
            if (!_decoded.containsKey(part['camelCandidates']))
              FutureBuilder<List<Json>>(
                key: ObjectKey(_entries),
                future: _entries,
                builder: (context, snapshot) {
                  final roots = <String, Set<String>>{};
                  for (final evidence in snapshot.data ?? const <Json>[]) {
                    if (evidence['tokenPart'] != index ||
                        evidence['rootArticle'] == true ||
                        evidence['possibleMatch'] == true) {
                      continue;
                    }
                    if (evidence['root'] case final String root when root != entry?.root) {
                      (roots[root] ??= {}).add(_dictionaryTitle(evidence['dictionary'] as String));
                    }
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final MapEntry(key: root, value: sources) in roots.entries)
                        _studyRoot(context, root, tr('Root · {0}', [sources.join(' · ')])),
                    ],
                  );
                },
              ),
          ],
          if (part[misreadLayer] case final read?)
            Text(
              tr('Corrected by a program; “{0}” had been read', [read]),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          if (entry == null)
            if (part['gloss'] case final gloss?)
              Text(gloss.replaceAll('.', ' '), style: theme.textTheme.bodyLarge),
          if (part['sense'] case final sense?)
            Text(tr('Meaning here: {0}', [sense]), style: theme.textTheme.bodyMedium),
          if (part['domain'] case final domain?)
            for (final d in domain.split('; '))
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                ),
                icon: const Icon(Icons.hub_outlined, size: 20),
                label: Text(tr('Other words for "{0}"', [d.split(' › ').last])),
                onPressed: () => widget.onSearch(
                  'domain:${fold(d.split(' › ').last, 'en').replaceAll(' ', '_')}',
                ),
              ),
          if (_arabic && isQuran(_pack))
            Wrap(
              spacing: 8,
              children: [
                for (final key in [
                  if (!silent && !annotated) ArabicKey.spelling,
                  if (!guessed && _pack.layer('root') != null) ArabicKey.root,
                  if (!guessed && part['lemma'] != null) ArabicKey.lemma else ArabicKey.headword,
                ])
                  if (key.at(_pack, token) case final value?)
                    _arabicLink(token, key, value, guessed),
              ],
            ),
          if ((_arabic && guessed ? null : part['root']) ?? entry?.root case final root?
              when root.length >= 3 && _shelf.has('arabic-verb-tables'))
            TextButton.icon(
              icon: const Icon(Icons.menu_book_outlined, size: 20),
              label: Text(tr('Look up verb patterns for {0}', [root])),
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => LookupPage(word: root))),
            ),
          if (!alone) ?_camelCandidates(context, token, part['camelCandidates']),
          ..._named(context, token),
          if (part[nameLayer] case final kind?) ...[
            Text(nameKind(kind), style: theme.textTheme.bodyMedium),
            TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const Icon(Icons.search, size: 20),
              label: Text(tr('Find all names of this kind')),
              onPressed: () => widget.onSearch('$nameLayer:$kind'),
            ),
          ],
          if (part['supplied'] != null)
            Text(
              tr('Supplied by the editor, in whole or in part'),
              style: theme.textTheme.bodySmall,
            ),
          if (!silent)
            _Usage(
              pack: _pack,
              token: token,
              byForm: byForm,
              actions: [
                if (isQuran(_pack) || info.references == 'bible')
                  IconButton(
                    icon: const Icon(Icons.manage_search),
                    tooltip: tr('Build word search'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => WordSearchPage(pack: _pack, token: token),
                      ),
                    ),
                  ),
                if (part['morph'] case final String code when code.isNotEmpty && code != '_')
                  IconButton(
                    tooltip: tr('Same morphology'),
                    icon: const Icon(Icons.filter_list),
                    onPressed: () async {
                      final book = _pack;
                      final other = widget.beside?.call(book);
                      final hits = sameParseOccurrences(book, token);
                      final label = readingGrammar(
                        part['lang'] ?? book.info.language,
                        part['pos'],
                        code,
                      );
                      final selected = await Navigator.of(context).push<int>(
                        MaterialPageRoute(
                          builder: (_) => FutureBuilder(
                            future: hits,
                            builder: (context, result) {
                              if (!result.hasData) {
                                return Scaffold(
                                  appBar: AppBar(title: Text(label)),
                                  body: Center(
                                    child: result.hasError
                                        ? Message(explain(result.error!))
                                        : const CircularProgressIndicator(),
                                  ),
                                );
                              }
                              return _Concordance(
                                book,
                                label,
                                false,
                                token,
                                (t) => other == null ? null : _studyParallel(t, other),
                                sameParse: result.requireData,
                              );
                            },
                          ),
                        ),
                      );
                      if (mounted && selected != null && book == _pack) widget.onVisit(selected);
                    },
                  ),
                if (query != null) ...[
                  IconButton(
                    icon: const Icon(Icons.search),
                    tooltip: tr(
                      byForm ? 'Find this form in the text' : 'Find all forms in this text',
                    ),
                    onPressed: () => widget.onSearch(query),
                  ),
                  if (studyTarget != null && studyTarget.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.analytics_outlined),
                      tooltip: tr('Word study'),
                      onPressed: () => _showWordStudy(
                        context,
                        studyTarget,
                        byForm: byForm || (guessed && _latin.isNotEmpty),
                        index: index,
                        lemma: part['lemma'],
                      ),
                    ),
                ],
                if (index == _parts.indexWhere((p) => p['text']!.isNotEmpty))
                  IconButton(
                    tooltip: tr('Copy phrase'),
                    icon: const Icon(Icons.content_copy),
                    onPressed: () =>
                        _copyPhrase(context, _pack, widget.detail.word!.$2, widget.detail.word!.$3),
                  ),
                if (_arabic && !isQuran(_pack))
                  _arabicLink(token, ArabicKey.spelling, part['text']!, false, compact: true)
                else if (studyTarget != null && studyTarget.isNotEmpty)
                  IconButton(
                    tooltip: tr('Full concordance'),
                    icon: const Icon(Icons.format_list_numbered),
                    onPressed: () async {
                      final other = widget.beside?.call(_pack);
                      final selected = await Navigator.of(context).push<int>(
                        MaterialPageRoute(
                          builder: (_) => _Concordance(
                            _pack,
                            studyTarget,
                            byForm,
                            token,
                            (t) => other == null ? null : _studyParallel(t, other),
                          ),
                        ),
                      );
                      if (mounted && selected != null) widget.onVisit(selected);
                    },
                  ),
                if (index == _parts.indexWhere((p) => p['text']!.isNotEmpty))
                  PopupMenuButton<String>(
                    tooltip: tr('Editing tools'),
                    icon: const Icon(Icons.edit_outlined),
                    onSelected: (choice) {
                      final word = widget.detail.word!;
                      switch (choice) {
                        case 'treebank':
                          _openTreebankEditor(context, word.$2);
                        case 'apparatus':
                          _openApparatusEditor(context, word.$2, word.$3);
                        case 'witness':
                          editReading(context, _pack, words: (word.$2, word.$3));
                      }
                    },
                    itemBuilder: (_) => [
                      ?_nextDoubt(widget.detail.word!.$2),
                      for (final (id, key, icon, label) in [
                        ('treebank', 'edit-ud-treebank', Icons.edit_note, tr('Edit UD treebank')),
                        (
                          'apparatus',
                          'add-apparatus-entry',
                          Icons.library_add,
                          tr('Add apparatus entry'),
                        ),
                        if (canEditReadings(_shelf, _pack))
                          (
                            'witness',
                            'add-witness',
                            Icons.edit_outlined,
                            tr('Add a reading of a witness…'),
                          ),
                      ])
                        PopupMenuItem(
                          key: ValueKey(key),
                          value: id,
                          child: Row(
                            children: [
                              Icon(icon, size: 20),
                              const SizedBox(width: 8),
                              Flexible(child: Text(label)),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _arabicLink(
    int token,
    ArabicKey key,
    String value,
    bool guessed, {
    BuildContext? studyDialog,
    String? camelFamily,
    String? camelPos,
    bool compact = false,
  }) {
    final label = switch (key) {
      ArabicKey.spelling => tr('Exact spelling · {0}', [value]),
      ArabicKey.lemma => tr('Lemma concordance · {0}', [value]),
      ArabicKey.headword => tr('Headword concordance · {0}', [value]),
      ArabicKey.root when studyDialog != null && camelFamily != null => tr(
        'Related headwords and passages · {0}',
        [value],
      ),
      ArabicKey.root => tr('Root concordance · {0}', [value]),
      ArabicKey.lexiconRoot => tr('Related headwords in Lane · {0}', [value.split('').join(' ')]),
      ArabicKey.possibleRoot => tr('Possible root matches · {0}', [value]),
    };
    Future<void> open() async {
      final other = widget.beside?.call(_pack);
      final readings = <int, List<Json>>{};
      final matches = camelFamily == null
          ? key.occurrences(_pack, token)
          : arabicFormMatches(
              _pack,
              root: camelFamily,
              lemma: key == ArabicKey.lemma ? value : null,
              pos: camelPos,
            ).then((hits) {
              for (final hit in hits) {
                readings[hit.sample.token] = hit.readings;
              }
              return [for (final h in hits) h.sample];
            });
      final selected = await Navigator.of(studyDialog ?? context).push<int>(
        MaterialPageRoute(
          builder: (_) => FutureBuilder(
            future: matches,
            builder: (context, result) {
              if (!result.hasData) {
                return Scaffold(
                  appBar: AppBar(title: Text(label)),
                  body: Center(
                    child: result.hasError
                        ? Message(explain(result.error!))
                        : const CircularProgressIndicator(),
                  ),
                );
              }
              return _Concordance(
                _pack,
                value,
                false,
                token,
                (t) => other == null ? null : _studyParallel(t, other),
                arabicReadings: readings,
                meaning: (t) => _studyMeaning(t, other),
                arabic: (
                  key: key,
                  camel: camelFamily != null,
                  label: label,
                  estimated:
                      key == ArabicKey.lexiconRoot ||
                      key == ArabicKey.possibleRoot ||
                      (guessed && (key == ArabicKey.lemma || key == ArabicKey.root)),
                  hits: result.requireData,
                ),
              );
            },
          ),
        ),
      );
      if (selected == null || !mounted) return;
      if (studyDialog != null) {
        if (!studyDialog.mounted) return;
        Navigator.pop(studyDialog);
      }
      widget.onVisit(selected);
    }

    if (compact) {
      return IconButton(
        visualDensity: VisualDensity.compact,
        tooltip: key == ArabicKey.spelling ? tr('Full concordance') : label,
        icon: const Icon(Icons.manage_search, size: 21),
        onPressed: open,
      );
    }
    return TextButton.icon(
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      icon: const Icon(Icons.manage_search, size: 20),
      label: Text(label),
      onPressed: open,
    );
  }

  // Only surface readings of the selected lemma. Counts are occurrences of
  // the spelling, not a claim that every occurrence has the same parse.
  Widget _studyForm(
    BuildContext context,
    MapEntry<String, int> form,
    String? lemma,
    WordStudy study,
  ) {
    final observed = study.readings[form.key]?.entries.toList() ?? [];
    observed.sort((a, b) => b.value.compareTo(a.value));

    final readings = {
      for (final e in observed)
        if (readingGrammar(e.key.language, e.key.pos, e.key.morph) case final label
            when label.isNotEmpty)
          observed.length > 1 ? '$label (${grouped(e.value)})' : label,
      if (observed.isEmpty && _latin.isNotEmpty)
        for (final r in latinReadings(form.key))
          if (lemma == null || fold(r.lemma, 'la') == fold(lemma, 'la'))
            [
              trGrammar(explainWordClass(r.pos)),
              if (r.features.isNotEmpty) trGrammar(explainFeatures(r.features)),
            ].join(', '),
    };
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        widget.onSearch('"${form.key}"');
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(
                '${form.key} (${grouped(form.value)})',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: readings.length < 2
                  ? Text(readings.join(), style: Theme.of(context).textTheme.bodySmall)
                  : Row(
                      children: [
                        Expanded(
                          child: Text(readings.first, style: Theme.of(context).textTheme.bodySmall),
                        ),
                        analysisInfo(context, readings.join('\n')),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showWordStudy(
    BuildContext context,
    String target, {
    required bool byForm,
    required int index,
    String? lemma,
  }) async {
    final possible = byForm && _latin.isNotEmpty && _latin.first.pos != 'letter';
    final lemmas = {for (final reading in _latin) reading.lemma};
    var subject = possible ? lemmas.first : target;
    final token = widget.detail.word!.$2 + index;
    var multiple = false;
    Future<List<WordStudy>> loadForms() async {
      final results = await Future.wait([
        for (final group in [LatinFormGroup.singleLemma, LatinFormGroup.multipleLemmas])
          studyLatinForms(
            _pack,
            subject,
            group: group,
            guessedEdition: isGuessed(_pack.info),
            maxSamples: _pack.tokenCount,
          ),
      ]);
      multiple =
          results.last.total > 0 &&
          (results.first.total == 0 || results.last.samples.any((s) => s.token == token));
      return results;
    }

    var candidates = possible ? loadForms() : null;
    await showDialog<void>(
      context: context,
      builder: (context) {
        Widget dialog(WordStudy study, {Widget? choices}) => _studyDialog(
          context,
          study,
          subject,
          byForm: byForm,
          index: index,
          lemma: possible ? subject : lemma,
          possible: possible,
          choices: choices,
          multiple: multiple,
        );
        if (candidates == null) {
          return dialog(studyWord(_pack, target, byForm: byForm, distinctPassages: _arabic));
        }
        return StatefulBuilder(
          builder: (context, update) => FutureBuilder<List<WordStudy>>(
            key: ValueKey(subject),
            future: candidates,
            builder: (context, result) {
              if (result.data case final groups?) {
                final single = groups.first, shared = groups.last;
                return dialog(
                  multiple ? shared : single,
                  choices: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (lemmas.length > 1)
                        DropdownButton<String>(
                          value: subject,
                          items: [
                            for (final l in lemmas) DropdownMenuItem(value: l, child: Text(l)),
                          ],
                          onChanged: (value) {
                            if (value == null || value == subject) return;
                            update(() {
                              subject = value;
                              candidates = loadForms();
                            });
                          },
                        ),
                      if (shared.total > 0) ...[
                        if (single.total > 0)
                          ChoiceChip(
                            label: Text('${tr("One lemma")} (${grouped(single.total)})'),
                            selected: !multiple,
                            onSelected: (_) => update(() => multiple = false),
                          ),
                        ChoiceChip(
                          label: Text(
                            '${tr("Several possible lemmas")} (${grouped(shared.total)})',
                          ),
                          selected: multiple,
                          onSelected: single.total == 0
                              ? null
                              : (_) => update(() => multiple = true),
                        ),
                      ],
                    ],
                  ),
                );
              }
              return AlertDialog(
                title: Text(subject),
                content: result.hasError
                    ? Message(explain(result.error!), icon: Icons.error_outline)
                    : const LinearProgressIndicator(),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close'))),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _studyDialog(
    BuildContext context,
    WordStudy study,
    String target, {
    required bool byForm,
    required int index,
    required String? lemma,
    required bool possible,
    required bool multiple,
    Widget? choices,
  }) {
    final tables = byForm ? const <ParadigmTable>[] : paradigmOf(_pack, target);
    final arranged = tables.fold(0, (n, t) => n + t.count) == study.total;
    final language = _pack.info.language;
    final entry = _lexemes[index];
    final other = widget.beside?.call(_pack);

    final theme = Theme.of(context).textTheme;
    final sampleStyle = readingStyle(context, language, 17);
    final otherSampleStyle = other == null ? null : readingStyle(context, other.info.language, 15);
    Widget example(StudySample sample) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(shownRef(sample.ref, _pack.info.references)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _studyContext(sample.token),
            textDirection: _pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
            style: sampleStyle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (_arabic)
            if (_studyMeaning(sample.token, other) case final meaning?) Text(meaning),
          if (other != null)
            if (_studyParallel(sample.token, other) case final parallel?)
              Text(
                parallel,
                textDirection: other.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                style: otherSampleStyle,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
        ],
      ),
      onTap: () {
        Navigator.pop(context);
        widget.onVisit(sample.token);
      },
    );

    return AlertDialog(
      title: Text(
        byForm && !possible
            ? tr('Word study')
            : "${tr('Word study')}: ${study.byStrong && lemma != null ? '$lemma · ${study.target}' : study.target}",
      ),

      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_latin.isNotEmpty)
                ..._latinSuggestions(context)
              else if (byForm || entry != null || study.byStrong)
                Text(
                  entry?.headword ?? study.target,
                  textDirection: _pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                  style: readingStyle(context, language, 24),
                ),
              if (_editionGrammar(_parts[index]) case final parse when parse.isNotEmpty)
                _grammarLine(context, _parts[index], parse),
              if (entry != null) Text(trMessage(entry.gloss)),
              if (_arabic) ...[
                ?_camelCandidates(
                  context,
                  widget.detail.word!.$2 + index,
                  _parts[index]['camelCandidates'],
                  summary: true,
                ),
                if (entry != null) ...[
                  _studyRoot(context, entry.root, tr('Root in Lane'), vocalized: entry.rootWord),
                  Text(trMessage(entry.rootGloss)),
                  for (final key in [ArabicKey.headword, ArabicKey.lexiconRoot])
                    if (key.at(_pack, widget.detail.word!.$2 + index) case final value?)
                      _arabicLink(
                        widget.detail.word!.$2 + index,
                        key,
                        value,
                        false,
                        studyDialog: context,
                      ),
                ],
                Later<List<Json>>(_entries, key: ObjectKey(_entries), explain: explain, (entries) {
                  final words = entries.where((e) => e['tokenPart'] == index).toList();
                  return _studyLexicon(context, words);
                }),
              ],
              if (possible)
                Text(tr('Possible forms'), style: theme.titleSmall)
              else if (byForm)
                Text(tr('This token form'), style: theme.titleSmall),
              Text(
                study.total == 1
                    ? tr('1 occurrence in this text')
                    : tr('{0} occurrences in this text', [grouped(study.total)]),
              ),
              ?choices,
              if (study.total > 0)
                TextButton.icon(
                  icon: const Icon(Icons.manage_search),
                  label: Text(tr('Full concordance')),
                  onPressed: () async {
                    final token = await Navigator.of(context).push<int>(
                      MaterialPageRoute(
                        builder: (_) => _Concordance(
                          _pack,
                          target,
                          byForm,
                          widget.detail.word!.$2 + index,
                          (t) => other == null ? null : _studyParallel(t, other),
                          meaning: _arabic ? (t) => _studyMeaning(t, other) : null,
                          candidates: possible ? study : null,
                          multipleLemmas: multiple,
                        ),
                      ),
                    );
                    if (token != null && context.mounted && mounted) {
                      Navigator.pop(context);
                      widget.onVisit(token);
                    }
                  },
                ),
              if (study.forms.isNotEmpty && !arranged) ...[
                const SizedBox(height: 12),
                if (!possible) Text(tr('Forms'), style: theme.titleSmall),
                const SizedBox(height: 4),
                if (_latin.isNotEmpty || study.readings.isNotEmpty) ...[
                  for (final e in study.forms.entries.take(6)) _studyForm(context, e, lemma, study),
                  if (study.forms.length > 6)
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(tr('{0} more', [grouped(study.forms.length - 6)])),
                      children: [
                        for (final e in study.forms.entries.skip(6))
                          _studyForm(context, e, lemma, study),
                      ],
                    ),
                ] else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final e in study.forms.entries.take(16))
                        ActionChip(
                          label: Text('${e.key} (${grouped(e.value)})'),
                          onPressed: () {
                            Navigator.pop(context);
                            widget.onSearch('"${e.key}"');
                          },
                        ),
                    ],
                  ),
              ],
              if (study.features.isNotEmpty)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(tr('Morphology'), style: theme.titleSmall),
                  children: [
                    for (final f in study.features.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            [
                              for (final v in f.value.entries)
                                '${trGrammar(explainFeatures("${f.key}=${v.key}"))} (${grouped(v.value)})',
                            ].join(' · '),
                            style: theme.bodySmall,
                          ),
                        ),
                      ),
                  ],
                ),
              if (study.samples.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(tr(_arabic ? 'Concordance' : 'Example passages'), style: theme.titleSmall),
                if (other != null)
                  Text(tr('Parallel text · {0}', [other.info.shownTitle]), style: theme.bodySmall),
                for (final sample in study.samples.take(2)) example(sample),
                if (study.samples.length > 2)
                  ExpansionTile(
                    dense: true,
                    tilePadding: EdgeInsets.zero,
                    title: Text(tr('{0} more', [grouped(math.min(10, study.samples.length) - 2)])),
                    children: [for (final sample in study.samples.skip(2).take(8)) example(sample)],
                  ),
              ],
              if (!byForm && study.sections.length > 1) ...[
                const SizedBox(height: 12),
                Text(tr('Distribution'), style: theme.titleSmall),
                const SizedBox(height: 4),
                Text(
                  [
                    for (final s in study.sections.entries.take(20))
                      '${s.key} (${grouped(s.value)})',
                  ].join(', '),
                  style: theme.bodySmall,
                ),
              ],
              if (tables.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(tr('Attested forms'), style: theme.titleMedium),
                Text(
                  tr('Only what occurs in this text, without the accents of the sentence'),
                  style: theme.bodySmall,
                ),
                ParadigmView(
                  tables: tables,
                  language: _pack.info.language,
                  onForm: (form) {
                    Navigator.pop(context);
                    widget.onSearch('"$form"');
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
    );
  }

  Widget _studyRoot(BuildContext context, String root, String source, {String? vocalized}) => Wrap(
    spacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(source),
      for (final text in [root.characters.join(' '), ?vocalized])
        Text(
          text,
          textDirection: TextDirection.rtl,
          style: readingStyle(context, _pack.info.language, 22),
        ),
    ],
  );

  Widget _studyLexicon(BuildContext context, List<Json> entries) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final roots = <(String, String)>{};
    final glosses = <(String, String)>{};
    final groups = <(String source, String field, String ref), Set<String>>{};
    for (final entry in entries) {
      if (entry['possibleMatch'] == true) continue;
      final id = entry['dictionary'] as String;
      final source = _dictionaryTitle(id);
      if (entry['root'] case final String root when entry['rootArticle'] != true) {
        roots.add((source, root));
      }
      if (entry['gloss'] case final String gloss) glosses.add((source, gloss));
      for (final field in ['related', 'synonyms']) {
        if (entry[field] case final List<Object?> words) {
          groups
              .putIfAbsent((source, field, entry['ref'] as String), () => {})
              .addAll(words.cast<String>());
        }
      }
    }
    final relativeStyle = groups.isEmpty ? null : readingStyle(context, _pack.info.language, 17);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (source, root) in roots) _studyRoot(context, root, tr('Root · {0}', [source])),
        for (final (source, gloss) in glosses.take(6)) ...[
          Text(source, style: Theme.of(context).textTheme.bodySmall),
          Text(gloss),
        ],
        for (final MapEntry(key: (source, field, _), value: words) in groups.entries) ...[
          const SizedBox(height: 8),
          Text(
            tr(field == 'related' ? 'Derivational relatives · {0}' : 'Synonyms · {0}', [source]),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final word in words.take(16))
                ActionChip(
                  label: Text(word, textDirection: TextDirection.rtl, style: relativeStyle),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onSearch('"$word"');
                  },
                ),
            ],
          ),
        ],
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(tr('Dictionary articles')),
          children: [Entries(entries)],
        ),
      ],
    );
  }

  String _dictionaryTitle(String id) =>
      _shelf.packs.where((p) => p.id == id).firstOrNull?.dictionaryCredit ?? id;

  // A passage alignment alone is never evidence for a word's meaning.
  String? _studyMeaning(int token, Pack? other) {
    final sense = _pack.layer('sense')?.value(token).trim() ?? '';
    final gloss = _pack.layer('gloss')?.value(token).trim() ?? '';
    final words = <String>[];
    if (other != null) {
      final text = other.layer('text')!;
      var previous = -1;
      for (final link in concordanceLinksOf(_pack, _pack.passageOf(token), other)) {
        if (link.source != token || link.word == previous) continue;
        if (previous != -1 && link.word != previous + 1) words.add('…');
        words.add('${text.value(link.word)}${link.sure ? '' : ' ?'}');
        previous = link.word;
      }
    }
    final parts = [
      if (sense.isNotEmpty) tr('Meaning here: {0}', [sense]),
      if (gloss.isNotEmpty && gloss != sense) '${tr('Edition gloss')} · $gloss',
      if (words.isNotEmpty) tr('Aligned words · {0}', [words.join(' ')]),
    ];
    return parts.isEmpty ? null : parts.join('\n');
  }

  String? _studyParallel(int token, Pack other) {
    for (final line in alignedLines(_pack, _pack.passageOf(token), other)) {
      final source = line.source;
      if (source == null || token < source.from || token >= source.to || line.other.isEmpty) {
        continue;
      }
      return line.other.map((s) => other.text(s.from, s.to).trim()).join(' ');
    }
    return null;
  }

  String _studyContext(int token) {
    final passage = _pack.passageOf(token);
    final from = math.max(_pack.start(passage), token - 5);
    final to = math.min(_pack.end(passage), token + 6);
    final phrase = markedText(
      _pack,
      from,
      to,
      marks: _shelf.showPoints,
      caseEndings: _shelf.showCaseEndings,
    ).trim();
    return '${from > _pack.start(passage) ? '… ' : ''}$phrase'
        '${to < _pack.end(passage) ? ' …' : ''}';
  }
}

const _noteTypes = {
  'note',
  'reading',
  'alternative',
  'deleted',
  'added',
  'supplied',
  'unclear',
  'gap',
  'tatoeba',
  'wordnet',
  Doubt.mark,
};

Map<String, String> get _noteTitles => {
  'note': tr('Note'),
  'reading': tr('Reading'),
  'alternative': tr('Editor'),
  'deleted': tr('Deleted in the source'),
  'added': tr('Added in the source'),
  'supplied': tr('Supplied by the editor'),
  'unclear': tr('Unclear in the source'),
  'gap': tr('Gap in the source'),
  'tatoeba': tr('Tatoeba sentence'),
  'wordnet': tr('WordNet sense'),
  Doubt.mark: tr('Perhaps wrong'),
};

class _Usage extends StatefulWidget {
  final List<Widget> actions;
  const _Usage({
    required this.actions,
    required this.pack,
    required this.token,
    required this.byForm,
  });

  final Pack pack;
  final int token;
  final bool byForm;

  @override
  State<_Usage> createState() => _UsageState();
}

class _UsageState extends State<_Usage> {
  bool _open = false;
  bool _distinctive = false;
  WordUsage? _cachedUsage;
  WordUsage get _usage =>
      _cachedUsage ??= WordUsage(widget.pack, widget.token, generated: isGuessed(widget.pack.info));
  int _run = 0;
  bool _busy = false;
  String? _summary;
  String? _collectionId;
  Map<String, Collection>? _collections;

  @override
  void didUpdateWidget(_Usage old) {
    super.didUpdateWidget(old);
    if (!identical(old.pack, widget.pack) ||
        old.token != widget.token ||
        old.byForm != widget.byForm) {
      _open = false;
      _distinctive = false;
      _cachedUsage = null;
      _stop();
      if (old.pack.info.language.split('-').first != widget.pack.info.language.split('-').first) {
        _collections = null;
        _collectionId = null;
      }
    }
  }

  void _stop() {
    _run++;
    _busy = false;
    _summary = null;
  }

  List<PackInfo> _languageTexts(Shelf shelf) {
    final language = widget.pack.info.language.split('-').first;
    return [
      for (final p in shelf.packs)
        if ((p.references == 'plain' || p.references == 'bible') &&
            p.language.split('-').first == language)
          p,
    ];
  }

  Future<void> _loadCollections() async {
    if (_collections != null) return;
    final shelf = ShelfScope.of(context);
    final found = await collectionsOf(_languageTexts(shelf));
    if (!mounted) return;
    setState(() {
      _collections = found;
      if (_collectionId != null && !found.values.any((c) => c.id == _collectionId)) {
        _collectionId = null;
      }
    });
  }

  Future<void> _countTexts() async {
    final shelf = ShelfScope.of(context);
    final pack = widget.pack;
    final byLemma = !widget.byForm && _usage.lemmaCount != null;
    final value = pack.layer(byLemma ? 'lemma' : 'text')!.value(widget.token);
    final texts = _languageTexts(shelf);
    final run = ++_run;
    setState(() {
      _busy = true;
      _summary = null;
    });
    var total = 0, covered = 0;
    try {
      final map = _collections ?? await collectionsOf(texts);
      if (!mounted || run != _run) return;
      _collections ??= map;
      final filter = _collectionId;
      final ids = [
        for (final p in texts)
          if (filter == null || map[p.id]?.id == filter) p.id,
      ];
      final collection = filter == null
          ? null
          : map.values.where((c) => c.id == filter).firstOrNull;
      for (final id in ids) {
        await Future<void>.delayed(Duration.zero);
        if (!mounted || run != _run) return;
        final book = id == pack.info.id ? pack : await shelf.openTransient(id);
        if (!mounted || run != _run) return;
        final n = WordUsage.occurrences(book, value, byLemma: byLemma);
        if (n == null) continue;
        total += n;
        covered++;
      }
      if (!mounted || run != _run) return;
      final label = byLemma ? tr('Dictionary form') : tr('This token form');
      final scope = collection == null ? tr('Texts counted') : trMessage(collection.title);
      setState(() => _summary = '$label · $value × $total · $scope $covered/${ids.length}');
    } catch (error) {
      if (mounted && run == _run) setState(() => _summary = explain(error));
    } finally {
      if (mounted && run == _run) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack;
    final style = Theme.of(context).textTheme.bodySmall;
    final namedCollections = <String, Collection>{};
    if (_collections case final map?) {
      for (final c in map.values) {
        namedCollections.putIfAbsent(c.id, () => c);
      }
    }
    // Keep the late usage calculation off the initial word-details frame.
    final hasCollocations =
        _open && (_usage.collocationsBefore.isNotEmpty || _usage.collocationsAfter.isNotEmpty);
    final useDistinctive = _distinctive && hasCollocations;

    Widget example(String text, int count, int token) {
      final ref = pack.refs[pack.passageOf(token)];
      return TextButton(
        onPressed: () => openReader(context, pack.info.id, ref: ref),
        child: Text('$text × $count · ${shownRef(ref, pack.info.references)}'),
      );
    }

    Widget neighbours(String title, List<UsageExample<String>> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: style),
        Wrap(
          children: [
            for (final item in items.take(5)) example(item.value, item.count, item.example),
          ],
        ),
      ],
    );

    Widget collocations(String title, List<Collocation> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: style),
        Wrap(
          children: [
            for (final item in items.take(5)) example(item.value, item.count, item.example),
          ],
        ),
      ],
    );

    String analysis(AttestedReading r) => [
      if (r.lemma.isNotEmpty) r.lemma,
      if (readingGrammar(pack.info.language, r.pos, r.morph) case final parse when parse.isNotEmpty)
        parse,
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              IconButton(
                tooltip: tr('Usage in this edition'),
                onPressed: () {
                  setState(() {
                    _open = !_open;
                    if (!_open) _stop();
                  });
                  if (_open) _loadCollections();
                },
                icon: Icon(_open ? Icons.expand_less : Icons.bar_chart),
              ),
              ...widget.actions,
            ],
          ),
        ),
        if (_open) ...[
          Text('${tr('This token form')} × ${_usage.count}'),
          if (!widget.byForm)
            if (_usage.lemmaCount case final count?) Text('${tr('Dictionary form')} × $count'),
          if (namedCollections.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: Text(tr('All')),
                    selected: _collectionId == null,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() {
                            _collectionId = null;
                            _summary = null;
                          }),
                  ),
                  for (final c in namedCollections.values)
                    ChoiceChip(
                      label: Text(trMessage(c.title)),
                      selected: _collectionId == c.id,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() {
                              _collectionId = c.id;
                              _summary = null;
                            }),
                    ),
                ],
              ),
            ),
          TextButton(
            onPressed: _busy ? () => setState(_stop) : _countTexts,
            child: Text(_busy ? tr('Stop counting') : tr('Count in installed texts')),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_summary case final summary?) Text(summary, style: style),
          if (!widget.byForm && _usage.readings.isNotEmpty) ...[
            Text(tr('Analyses recorded for this form'), style: style),
            for (final r in _usage.readings) example(analysis(r.value), r.count, r.example),
          ],
          if (_usage.suggestions.isNotEmpty) ...[
            Text(tr('Suggested analyses for this form'), style: style),
            for (final r in _usage.suggestions) example(analysis(r.value), r.count, r.example),
          ],
          if (hasCollocations)
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: Text(tr('Frequency')),
                    selected: !useDistinctive,
                    onSelected: (_) => setState(() => _distinctive = false),
                  ),
                  ChoiceChip(
                    label: Text(tr('Distinctiveness')),
                    selected: useDistinctive,
                    onSelected: (_) => setState(() => _distinctive = true),
                  ),
                ],
              ),
            ),
          if (useDistinctive) ...[
            if (_usage.collocationsBefore.isNotEmpty)
              collocations(tr('Most distinctive before'), _usage.collocationsBefore),
            if (_usage.collocationsAfter.isNotEmpty)
              collocations(tr('Most distinctive after'), _usage.collocationsAfter),
          ] else ...[
            if (_usage.before.isNotEmpty) neighbours(tr('Most frequent before'), _usage.before),
            if (_usage.after.isNotEmpty) neighbours(tr('Most frequent after'), _usage.after),
          ],
        ],
      ],
    );
  }
}

class _UdTreebankEditorDialog extends StatefulWidget {
  const _UdTreebankEditorDialog({required this.snap, required this.tokenIndex});

  final UdTokenAnnotation snap;
  final int tokenIndex;

  @override
  State<_UdTreebankEditorDialog> createState() => _UdTreebankEditorDialogState();
}

class _UdTreebankEditorDialogState extends State<_UdTreebankEditorDialog> {
  late final _lemmaCtrl = TextEditingController(text: widget.snap.lemma);
  late final _posCtrl = TextEditingController(text: widget.snap.pos);
  late final _morphCtrl = TextEditingController(text: widget.snap.morph);
  late final _headCtrl = TextEditingController(text: widget.snap.head?.toString() ?? '');
  late final _relCtrl = TextEditingController(text: widget.snap.relation);
  late final _nerCtrl = TextEditingController(text: widget.snap.ner);

  @override
  void dispose() {
    _lemmaCtrl.dispose();
    _posCtrl.dispose();
    _morphCtrl.dispose();
    _headCtrl.dispose();
    _relCtrl.dispose();
    _nerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text("${tr('Edit UD treebank')} · ${widget.snap.text} (#${widget.tokenIndex})"),
    content: SizedBox(
      width: 380,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('ud-lemma-field'),
              controller: _lemmaCtrl,
              decoration: const InputDecoration(labelText: 'Lemma', isDense: true),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('ud-pos-field'),
              controller: _posCtrl,
              decoration: const InputDecoration(
                labelText: 'UPOS (e.g. NOUN, VERB, ADJ)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('ud-morph-field'),
              controller: _morphCtrl,
              decoration: const InputDecoration(labelText: 'Morphology (FEATS)', isDense: true),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('ud-head-field'),
              controller: _headCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Head token index (empty = root)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('ud-relation-field'),
              controller: _relCtrl,
              decoration: const InputDecoration(
                labelText: 'Dependency relation (DEPREL)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('ud-ner-field'),
              controller: _nerCtrl,
              decoration: const InputDecoration(labelText: 'NER / Entity', isDense: true),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Cancel'))),
      FilledButton(
        key: const ValueKey('ud-save-button'),
        onPressed: () => Navigator.of(context).pop((
          lemma: _lemmaCtrl.text,
          pos: _posCtrl.text,
          morph: _morphCtrl.text,
          head: _headCtrl.text,
          relation: _relCtrl.text,
          ner: _nerCtrl.text,
        )),
        child: Text(tr('Save')),
      ),
    ],
  );
}

class _CriticalApparatusEditorDialog extends StatefulWidget {
  const _CriticalApparatusEditorDialog({
    required this.lemma,
    required this.start,
    required this.end,
  });

  final String lemma;
  final int start;
  final int end;

  @override
  State<_CriticalApparatusEditorDialog> createState() => _CriticalApparatusEditorDialogState();
}

class _CriticalApparatusEditorDialogState extends State<_CriticalApparatusEditorDialog> {
  ApparatusStream _stream = ApparatusStream.criticus;
  final _bodyCtrl = TextEditingController();
  final _witsCtrl = TextEditingController();
  final _sourceCtrl = TextEditingController();
  final _catCtrl = TextEditingController();

  @override
  void dispose() {
    _bodyCtrl.dispose();
    _witsCtrl.dispose();
    _sourceCtrl.dispose();
    _catCtrl.dispose();
    super.dispose();
  }

  static String _streamLabel(ApparatusStream s) => switch (s) {
    ApparatusStream.criticus => 'Criticus',
    ApparatusStream.fontium => 'Fontium',
    ApparatusStream.testimoniorum => 'Testimoniorum',
    ApparatusStream.commentary => 'Commentary',
  };

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text("${tr('Add apparatus entry')} · ${widget.lemma} (#${widget.start})"),
    content: SizedBox(
      width: 400,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final s in ApparatusStream.values)
                  ChoiceChip(
                    key: ValueKey('apparatus-stream-${s.name}'),
                    label: Text(_streamLabel(s)),
                    selected: _stream == s,
                    onSelected: (_) => setState(() => _stream = s),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('apparatus-body-field'),
              controller: _bodyCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: switch (_stream) {
                  ApparatusStream.criticus => 'Variant reading (empty for omission)',
                  ApparatusStream.fontium => 'Source citation / parallel',
                  ApparatusStream.testimoniorum => 'Testimonium / indirect witness',
                  ApparatusStream.commentary => 'Commentary note',
                },
                isDense: true,
              ),
            ),
            if (_stream != ApparatusStream.commentary) ...[
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('apparatus-witnesses-field'),
                controller: _witsCtrl,
                decoration: InputDecoration(
                  labelText: _stream == ApparatusStream.criticus
                      ? 'Witness sigla (e.g. B C)'
                      : 'Authority / witness (optional)',
                  isDense: true,
                ),
              ),
            ],
            if (_stream != ApparatusStream.criticus) ...[
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('apparatus-source-ref-field'),
                controller: _sourceCtrl,
                decoration: const InputDecoration(
                  labelText: 'Canonical source ref (e.g. GEN.1.1)',
                  isDense: true,
                ),
              ),
            ],
            if (_stream == ApparatusStream.criticus) ...[
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('apparatus-category-field'),
                controller: _catCtrl,
                decoration: const InputDecoration(
                  labelText: 'Category (e.g. lexical, orthographic, omission)',
                  isDense: true,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Cancel'))),
      FilledButton(
        key: const ValueKey('apparatus-save-button'),
        onPressed: () => Navigator.of(context).pop((
          stream: _stream,
          body: _bodyCtrl.text,
          witnesses: _witsCtrl.text,
          sourceRef: _sourceCtrl.text,
          category: _catCtrl.text,
        )),
        child: Text(tr('Save')),
      ),
    ],
  );
}
