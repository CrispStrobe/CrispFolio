part of '../commands.dart';

Future<Json> _works(Library library, Json a) async {
  final query = a['query'] as String?, wanted = a['collection'] as String?;
  final language = a['language'] as String?, limit = a['limit'] as int;
  if (wanted != null && !collections.any((c) => c.id == wanted)) {
    throw UserError(
      'No collection "$wanted". There are: ${collections.map((c) => c.id).join(', ')}',
    );
  }
  if (query == null && wanted == null && language == null) {
    return {
      'collections': [
        for (final c in collections)
          {
            'id': c.id,
            'title': c.title,
            'about': c.about,
            'works': (await worksOf(c)).length,
            'licence': c.licence,
          },
      ],
    };
  }
  final found = <Json>[];
  var count = 0;
  for (final c in collections) {
    if (wanted != null && c.id != wanted) continue;
    for (final w in worksWith(await worksOf(c), query ?? '')) {
      if (language != null && w.language != language) continue;
      if (count++ >= limit) continue;
      found.add({
        'id': w.id,
        'author': ?w.author,
        'title': w.title,
        'edition': ?w.edition,
        'translator': ?c.entry(w).info().translator,
        'language': w.language,
        'licence': w.licence ?? c.licence,
        'collection': c.id,
        'size': c.entry(w).size,
        'installed': library.packs.any((p) => p.id == w.id),
      });
    }
  }
  return {'works': found, if (count > limit) 'more': count - limit};
}

Future<Json> _define(Library library, Json a) async {
  final fallbacks = a['fallbacks'] as String?;
  final field = ((a['field'] as String?) ?? 'auto').trim().toLowerCase();
  if (!const {'auto', 'headword', 'lemma', 'form', 'strong'}.contains(field)) {
    throw UserError('Unknown field "$field": use auto, headword, lemma, form or strong');
  }
  final words = {
    (a['word'] as String).trim(),
    if (fallbacks != null)
      for (final other in fallbacks.split('\n'))
        if (other.trim().isNotEmpty) other.trim(),
  };
  final wanted = a['dictionary'] as String?, language = a['language'] as String?;
  final dictionaries = [
    for (final p in library.packs)
      if (p.references == 'lexicon' &&
          (wanted == null || p.id == wanted) &&
          (language == null || servesLanguage(p.language, language)))
        p,
  ];
  if (dictionaries.isEmpty) {
    throw UserError('No such dictionary installed. See: folio aids <text>');
  }
  // Scope inflection evidence to its language. A Greek form table must
  // never turn a matching spelling in another dictionary into a Greek lemma.
  final candidatesByLanguage = <String, Map<String, List<LexicalFormRecord>>>{};
  if (field == 'form') {
    for (final lang in dictionaries.map((d) => d.language.split('-').first).toSet()) {
      final candidates = candidatesByLanguage[lang] = {};
      for (final candidate in await lexicalFormLemmas(library, lang, words.first)) {
        final lemma = candidate.lemma;
        if (lemma == null || lemma.isEmpty) continue;
        (candidates[lemma] ??= []).add(candidate);
      }
    }
  }
  final entries = {for (final word in words) word: <Json>[]};
  final wordnetRows = <String, List<Json>>{};
  // A text with its own lemmatization supplies an explicit fallback order.
  // For a standalone Latin lookup, preserve homographs and mark inferred keys.
  late final readings = latinStudyReadings(words.first);
  late final latin = {
    for (final reading in readings)
      if (fold(reading.lemma, 'la') != fold(words.first, 'la'))
        fold(reading.lemma, 'la'): reading.lemma,
  }.values;
  for (final info in dictionaries) {
    final pack = await library.open(info.id);
    final formCandidates =
        candidatesByLanguage[info.language.split('-').first] ??
        const <String, List<LexicalFormRecord>>{};
    final infer = field == 'auto' && fallbacks == null && familyOf(info.language) == 'latin';
    final keys = {...words, if (infer) ...latin, if (field == 'form') ...formCandidates.keys};
    if (infer) {
      // Prefer the spelling used by each dictionary. An inflected
      // assum- form has adsumo as its WORDS key.
      final folded = keys.map((key) => fold(key, 'la')).toSet();
      void suggest(String key) {
        if (folded.add(fold(key, 'la'))) keys.add(key);
      }

      final nameLemmas = {
        words.first,
        for (final r in readings)
          if (r.pos == 'name') r.lemma,
      };
      for (final lemma in nameLemmas) {
        for (final variant in latinNameDictionaryLemmas(lemma)) {
          suggest(variant);
        }
      }
      if (folded.contains('adsumo') &&
          !folded.contains('assumo') &&
          _definitionPassages(pack, 'adsumo').isEmpty) {
        suggest('assumo');
      }
      if (info.id == 'whitaker-la') {
        // WORDS cites some joined ordinals with a fixed first component.
        for (final (lemma, article) in const [
          ('gazophylacium', 'gazophylachium'),
          ('quintusdecimus', 'quintadecimus'),
          ('octavusdecimus', 'octavodecimus'),
        ]) {
          if (folded.contains(fold(lemma, 'la')) && _definitionPassages(pack, lemma).isEmpty) {
            suggest(article);
          }
        }
      }
      if (info.id == 'wikt-la-de') {
        for (final lemma in readings.where((r) => r.pos == 'verb').map((r) => r.lemma).toSet()) {
          for (final form in latinInfinitives(lemma, word: words.first)) {
            suggest(form);
          }
        }
      }
    }
    for (final word in keys) {
      if (field == 'strong' && !_strongDefRe.hasMatch(word)) continue;
      final found = _definitionPassages(pack, word).toList();
      if (found.isEmpty) continue;
      final rows = <Json>[];
      for (final p in found) {
        final start = pack.start(p);
        var text = pack.text(start + 1, pack.end(p));
        // WORDS breaks longer articles across lines, encoded as separate
        // passages even on old shelves. Keep the original passage IDs intact.
        if (info.id == 'whitaker-la' && text.startsWith('|')) {
          text = text.replaceFirst(RegExp(r'^\|+'), '');
          if (rows.isNotEmpty &&
              (rows.last['ref'] as String).split('~').first == pack.refs[p].split('~').first) {
            final joined = '${rows.last['text']} $text';
            rows.last['gloss'] = rows.last['text'] = joined;
            final lastSenses = rows.last['senses'];
            if (lastSenses is List && lastSenses.isNotEmpty && lastSenses.last is Map) {
              final s = (lastSenses.last as Map).cast<String, Object?>();
              s['definition'] = '${s['definition'] ?? ''} $text'.trim();
              s['gloss'] = '${s['gloss'] ?? ''} $text'.trim();
            }
            final lastLexical = rows.last['lexical'];
            if (lastLexical is Map) {
              final lexSenses = lastLexical['senses'];
              if (lexSenses is List && lexSenses.isNotEmpty && lexSenses.last is Map) {
                final s = (lexSenses.last as Map).cast<String, Object?>();
                s['definition'] = '${s['definition'] ?? ''} $text'.trim();
              }
            }
            continue;
          }
        }
        final headAnn = pack.annotationsOf(p).where((a) => a.type == 'head').firstOrNull;
        final articleLabel = (headAnn?.data['articleLabel'] ?? '').trim();
        final reviewStatus = entryReviewStatusOf(pack, p, headAnn: headAnn);
        final wnSenses = [
          for (final ann in pack.annotationsOf(p))
            if (ann.type == 'wordnet') ann.data,
        ];
        final articleSenses = wnSenses.isEmpty
            ? extractArticleSenses(
                pack,
                p,
                edition: info.edition ?? info.title,
                defaultCandidate: reviewStatus.toLowerCase() == 'needs_review',
              )
            : const <HistoricalDictionarySense>[];
        final unreviewed = wnSenses.any((s) => s['definition_status'] == 'unreviewed');
        final sensesJson = wnSenses.isNotEmpty
            ? wnSenses
            : [for (final s in articleSenses) s.toJson()];
        final viaForm = field == 'form' && word != words.first && formCandidates.containsKey(word);
        var lexical = lexicalEntryRecord(pack, p);
        if (lexical.forms.isEmpty) {
          final forms = await lexicalFormsForLemma(library, info.language, lexical.headword);
          if (forms.isNotEmpty) {
            lexical = LexicalEntryRecord(
              id: lexical.id,
              headword: lexical.headword,
              language: lexical.language,
              partOfSpeech: lexical.partOfSpeech,
              senses: lexical.senses,
              forms: forms,
              structure: lexical.structure,
              provisional: lexical.provisional,
              notes: lexical.notes,
            );
          }
        }
        final evidence = _lexicalEvidence(pack, start, text);
        if (!evidence.containsKey('pos') && (lexical.partOfSpeech ?? '').isNotEmpty) {
          evidence['pos'] = lexical.partOfSpeech!;
        }
        rows.add({
          'dictionary': info.id,
          'ref': pack.refs[p],
          'headword': pack.layer('lemma')!.value(start),
          if (articleLabel.isNotEmpty) 'articleLabel': articleLabel,
          'gloss': ?_firstMeanings(pack, p),
          'text': text,
          ...evidence,
          if (sensesJson.isNotEmpty) 'senses': sensesJson,
          if (sensesJson.isNotEmpty) 'senseCount': sensesJson.length,
          if (unreviewed) 'unreviewed': true,
          if (reviewStatus.isNotEmpty) 'reviewStatus': reviewStatus,
          if (viaForm) ...{
            'matchedForm': words.first,
            'formCandidates': [for (final c in formCandidates[word]!) c.toJson()],
          } else if (fallbacks != null || !words.contains(word))
            'matched': word,
          if (!viaForm && !words.contains(word)) 'possibleMatch': true,
          if (lexical.senses.isNotEmpty || lexical.forms.isNotEmpty) 'lexical': lexical.toJson(),
          if (info.id == 'whitaker-la')
            'frequency': pack.layer('words-frequency')?.value(start) ?? '',
          if (a['places'] == 'yes') 'places': _placesOf(pack, p),
          'licence': info.licence.id,
          'attribution': info.attribution,
        });
        if (info.id == 'arabic-wordnet' || info.id == 'hebrew-wordnet') {
          final synset = _omwSynset(pack, start, text);
          if (synset != null) {
            await _ensureWordnetIli();
            final ili = _pwn30Ili(synset);
            if (ili != null) {
              rows.last.addAll({
                'pwn30': synset,
                'ili': ili,
                'ciliCredit': _ciliCredit,
                'ciliSource': _ciliSource,
              });
              (wordnetRows[ili] ??= []).add(rows.last);
            }
          }
        } else if (wnSenses.isNotEmpty) {
          final ilis = <String>{
            for (final sense in wnSenses)
              if ((sense['ili'] ?? '').trim() case final ili when ili.isNotEmpty && ili != 'in')
                ili,
          };
          for (final ili in ilis) {
            (wordnetRows[ili] ??= []).add(rows.last);
          }
        }
      }
      if (info.id == 'whitaker-la') {
        // Keep homographs, preferring the conjugation supported by the form.
        final citations = infer && latinAmbiguousVerbs.contains(word)
            ? latinVerbAlternatives(words.first, word)
            : const <String>{};
        final preferred = citations.length == 1
            ? switch (citations.single) {
                'velle' => '#V6',
                final infinitive when infinitive.endsWith('are') => '#V1',
                _ => '#V3',
              }
            : null;
        bool fits(Json row) => (row['ref'] as String).split('~').first.endsWith(preferred!);
        rows.sort((a, b) {
          if (preferred != null && fits(a) != fits(b)) return fits(a) ? -1 : 1;
          return (a['frequency'] as String).compareTo(b['frequency'] as String);
        });
      }
      (entries[word] ??= []).addAll(rows);
      if (!infer && field != 'form') break;
    }
  }
  await _linkWordnetEntries(library, wordnetRows);
  final found = entries.values.expand((e) => e).toList();
  // Keep direct headword lookup first. Only when nothing was found, try
  // installed form/inflection tables with the same query.
  if (found.isEmpty && field == 'auto') {
    final fallback = await _define(library, {...a, 'field': 'form'});
    if ((fallback['entries'] as List).isNotEmpty) return fallback;
  }
  return {'entries': found};
}

typedef LatinGloss = ({String lemma, String text, bool words});

/// A capitalized form may be a name missing from the installed dictionary.
/// Leave competing noun meanings for the reader until the edition or the
/// reader identifies the form. A model's proper-name tag is a second cue.
bool latinNeedsMeaningChoice(
  String word,
  List<LatinReading> readings,
  List<LatinGloss> meanings, {
  bool identified = false,
  bool possibleName = false,
}) =>
    !identified &&
    meanings.length > 1 &&
    meanings.first.words &&
    readings.firstOrNull?.pos == 'noun' &&
    (possibleName || RegExp(r'^\p{Lu}', unicode: true).hasMatch(word));

/// A short, local gloss for the first reading in sentence study.
/// A supplied lemma constrains the lookup. Never search another lemma just
/// because its definition is available. The full article stays in word study.
LatinGloss? latinSentenceGloss(
  String word,
  String language,
  List<LatinReading> readings, {
  Pack? dictionary,
  String? lemma,
  String? pos,
  String? morphology,
}) {
  final options = latinSentenceGlosses(
    word,
    language,
    readings,
    dictionary: dictionary,
    lemma: lemma,
    pos: pos,
    morphology: morphology,
  );
  if (latinNeedsMeaningChoice(
    word,
    readings,
    options,
    identified: lemma != null || pos != null || morphology != null,
  )) {
    return null;
  }
  return options.firstOrNull;
}

/// Local hints take precedence. For WORDS return distinct short article
/// meanings, keeping all homographs available for per-occurrence review.
List<LatinGloss> latinSentenceGlosses(
  String word,
  String language,
  List<LatinReading> readings, {
  Pack? dictionary,
  String? lemma,
  String? pos,
  String? morphology,
  bool useGender = true,
}) {
  final first = pos == null
      ? readings.firstOrNull
      : readings.where((r) => r.pos == pos).firstOrNull;
  final key = lemma ?? first?.lemma ?? word;
  final hint = _localSentenceGloss(
    word,
    language,
    readings,
    lemma: lemma,
    pos: pos,
    morphology: morphology,
  );
  if (hint != null) return [hint];
  if (dictionary == null ||
      dictionary.info.id != 'whitaker-la' ||
      dictionary.layer('lemma~')?.indexed != true) {
    return const [];
  }
  final gloss = dictionary.layer('gloss');
  if (gloss == null) return const [];
  final expected = pos ?? (lemma == null ? first?.pos : null);
  // Avoid turning a proper name into a similarly spelled common noun.
  if (expected == 'name') return const [];
  // The reader inflects ordinals as adjectives. WORDS indexes the
  // corresponding headwords as numerals, separate from the cardinals.
  final features = morphology ?? (lemma == null || lemma == first?.lemma ? first?.features : null);
  final code = switch (expected) {
    'adj' when features?.split('|').contains('NumType=Ord') == true => 'NUM',
    'noun' => 'N',
    'verb' => 'V',
    'intj' => 'INTERJ',
    _ => expected?.toUpperCase(),
  };
  final frequency = dictionary.layer('words-frequency');
  final classes = dictionary.layer('pos');
  final entries = <({int passage, String brief, String frequency})>[];
  for (final passage in _definitionPassages(dictionary, key)) {
    final t = dictionary.start(passage);
    if (code != null && classes?.value(t) != code) continue;
    final value = gloss.value(t).trim();
    if (value.isEmpty || value.startsWith('|')) continue;
    final brief = value.split(';').first.trim();
    if (brief.isEmpty) continue;
    entries.add((passage: passage, brief: brief, frequency: frequency?.value(t) ?? ''));
  }
  if (entries.isEmpty) return const [];
  final gender = useGender && code == 'N' && entries.length > 1
      ? _glossGender(key, readings, morphology)
      : null;
  final conflicts = <int>{};
  if (gender != null) {
    for (final entry in entries) {
      final head = dictionary
          .annotationsOf(entry.passage)
          .where((a) => a.type == 'head')
          .firstOrNull;
      final label = head?.data['morph']?.split(' ').last;
      if ((const {'M', 'F', 'N'}.contains(label) && label != gender) ||
          (label == 'C' && gender == 'N')) {
        conflicts.add(entry.passage);
      }
    }
  }
  entries.sort((a, b) {
    if (conflicts.contains(a.passage) != conflicts.contains(b.passage)) {
      return conflicts.contains(a.passage) ? 1 : -1;
    }
    if (a.frequency.isEmpty != b.frequency.isEmpty) return a.frequency.isEmpty ? 1 : -1;
    final byFrequency = a.frequency.compareTo(b.frequency);
    return byFrequency != 0 ? byFrequency : a.passage.compareTo(b.passage);
  });
  return [
    for (final text in entries.map((e) => e.brief).toSet()) (lemma: key, text: text, words: true),
  ];
}

String? _glossGender(String key, List<LatinReading> readings, String? morphology) {
  String? tag(String features) =>
      switch (features.split('|').where((t) => t.startsWith('Gender=')).firstOrNull) {
        'Gender=Fem' => 'F',
        'Gender=Masc' => 'M',
        'Gender=Neut' => 'N',
        _ => null,
      };
  if (morphology != null) return tag(morphology);
  final values = {
    for (final r in readings)
      if (r.pos == 'noun' && fold(r.lemma, 'la') == fold(key, 'la')) tag(r.features),
  };
  return values.length == 1 ? values.single : null;
}

LatinGloss? _localSentenceGloss(
  String word,
  String language,
  List<LatinReading> readings, {
  String? lemma,
  String? pos,
  String? morphology,
}) {
  final first = pos == null
      ? readings.firstOrNull
      : readings.where((r) => r.pos == pos).firstOrNull;
  final key = lemma ?? first?.lemma ?? word;
  if (lemma != null) {
    final specific = latinClassHints(word, lemma, pos, language);
    if (specific.isNotEmpty) {
      return (lemma: lemma, text: specific.map((h) => h.gloss).join(' / '), words: false);
    }
  }
  final names = latinNameHints(readings, language, pos: pos, lemma: lemma, morphology: morphology);
  if (names.isNotEmpty) {
    return (
      lemma: lemma ?? (names.length == 1 ? names.single.lemma : key),
      text: names.map((h) => h.gloss).join(' / '),
      words: false,
    );
  }
  if (lemma == null && first != null) {
    final sense = latinSenseForReading(word, first, language);
    if (sense != null) return (lemma: key, text: sense, words: false);
  }
  if (lemma != null &&
      (pos == 'verb' || pos == 'aux' || pos == null) &&
      latinAmbiguousVerbs.contains(lemma.toLowerCase())) {
    final hints = latinWordHints(word, language, readings, lemma: lemma, morphology: morphology);
    if (hints.isNotEmpty) {
      return (
        lemma: lemma,
        text: hints.map((h) => '${h.lemma} · ${h.gloss}').join(' / '),
        words: false,
      );
    }
  }
  final local = latinAmbiguousVerbs.contains(key.toLowerCase()) && (pos ?? first?.pos) != 'verb'
      ? null
      : latinReadingHint([key], language, pos: pos ?? first?.pos);
  if (local != null) return (lemma: local.lemma, text: local.gloss, words: false);
  return null;
}

/// Distinct result shape from dictionary articles: source-scoped records and
/// an explicit query field; no assumption that a root lookup denotes a sense.
Future<Json> _compactDefine(Library library, Json a) async {
  if (library is! CompactLexicalLibrary) {
    throw UserError('This storage host does not support compact lexical assets');
  }
  final asset = reviewedCompactLexicalAssets.where((p) => p.id == a['dictionary']).firstOrNull;
  if (asset == null) {
    throw UserError(
      'Unknown reviewed compact dictionary. Available: '
      '${reviewedCompactLexicalAssets.map((p) => p.id).join(", ")}',
    );
  }
  final word = (a['word'] as String).trim();
  final field = CompactLexicalQuery.values.where((f) => f.name == a['field']).firstOrNull;
  final exact = a['exact'];
  final limit = a['limit'] as int;
  if (word.isEmpty ||
      field == null ||
      !const {'yes', 'no'}.contains(exact) ||
      limit < 1 ||
      limit > 1000) {
    throw UserError('Enter a word, field form/lemma/root, exact yes/no, and limit 1..1000');
  }
  final result = await (library as CompactLexicalLibrary).lookupCompact(
    asset,
    word,
    field: field,
    fold: exact == 'no',
    offset: a['offset'] as int,
    limit: limit,
  );
  return {
    'source': result.source.toJson(),
    'total': result.page.total,
    'offset': result.page.offset,
    'hasMore': result.page.hasMore,
    'entries': result.page.entries,
  };
}

final _strongDefRe = RegExp(r'^([GH])0*(\d{1,4})([a-z]?)$', caseSensitive: false);
final _strongDefIndex = Expando<Map<String, List<int>>>();

Map<String, List<int>> _strongPassagesOf(Pack pack) => _strongDefIndex[pack] ??= () {
  final out = <String, List<int>>{};
  final layer = pack.layer('strong');
  void add(String key, int passage) {
    final list = out[key] ??= <int>[];
    if (list.isEmpty || list.last != passage) list.add(passage);
  }

  for (var p = 0; p < pack.passageCount; p++) {
    final listed = layer?.value(pack.start(p)) ?? '';
    for (final raw in listed.isEmpty ? [pack.refs[p]] : listed.split(' ')) {
      final m = _strongDefRe.firstMatch(raw.trim());
      if (m == null) continue;
      final base = '${m[1]!.toUpperCase()}${m[2]!.padLeft(4, '0')}';
      final suffix = m[3]!.toLowerCase();
      if (suffix.isEmpty) {
        add(base, p);
      } else {
        add('$base$suffix'.toLowerCase(), p);
        // G2424 also finds its divisions G2424G, G2424H and so on.
        add(base, p);
      }
    }
  }
  return out;
}();

Iterable<int> _definitionPassages(Pack pack, String word) sync* {
  if (word.contains('*')) {
    final page = searchLexiconLemmas(pack, word, includeSubstring: false, limit: 50);
    for (final hit in page.hits) {
      yield hit.passage;
    }
    return;
  }

  final strong = _strongDefRe.firstMatch(word);
  if (strong != null) {
    final number =
        '${strong[1]!.toUpperCase()}${strong[2]!.padLeft(4, '0')}${strong[3]!.toLowerCase()}';
    final key = number.length == 5 ? number : number.toLowerCase();
    final hits = _strongPassagesOf(pack)[key];
    if (hits != null) yield* hits;
    return;
  }

  final lemma = pack.layer('lemma~');
  final folded = fold(word, pack.info.language);
  if (folded.isEmpty) return;
  if (lemma == null) {
    final rawLemma = pack.layer('lemma') ?? pack.layer('text');
    if (rawLemma == null) return;
    for (var p = 0; p < pack.passageCount; p++) {
      final start = pack.start(p);
      if (start < pack.end(p) && fold(rawLemma.value(start), pack.info.language) == folded) {
        yield p;
      }
    }
    return;
  }
  final at = lemma.terms.lowerBound(folded);
  if (at == lemma.terms.length || lemma.terms[at] != folded) return;
  if (lemma.indexed) {
    final positions = Uint32List(lemma.count(at));
    lemma.positions(at, positions, 0);
    for (final token in positions) {
      final passage = pack.passageOf(token);
      if (pack.start(passage) == token) yield passage;
    }
  } else {
    for (var p = 0; p < pack.passageCount; p++) {
      if (lemma.id(pack.start(p)) == at) yield p;
    }
  }
}

Future<Json> _lexiconSearch(Library library, Json a) async {
  final query = (a['query'] as String).trim();
  final wanted = a['dictionary'] as String?;
  final language = a['language'] as String?;
  final pos = a['pos'] as String?;
  final rawOffset = (a['offset'] as int?) ?? 0;
  final offset = rawOffset < 0 ? 0 : rawOffset;
  final rawLimit = (a['limit'] as int?) ?? 50;
  final limit = rawLimit.clamp(1, 500);
  final dictionaries = [
    for (final p in library.packs)
      if (p.references == 'lexicon' &&
          (wanted == null || p.id == wanted) &&
          (language == null || servesLanguage(p.language, language)))
        p,
  ];
  if (dictionaries.isEmpty) {
    throw UserError('No such dictionary installed. See: folio aids <text>');
  }
  final allHits = <Json>[];
  var total = 0;
  for (final info in dictionaries) {
    final pack = await library.open(info.id);
    final page = searchLexiconLemmas(pack, query, pos: pos, limit: offset + limit);
    total += page.total;
    for (final hit in page.hits) {
      allHits.add({
        ...hit.toJson(),
        'licence': info.licence.id,
        'attribution': info.attribution,
        '_rank': hit.matchRank,
      });
    }
  }
  allHits.sort((x, y) {
    final rx = x['_rank'] as int, ry = y['_rank'] as int;
    if (rx != ry) return rx.compareTo(ry);
    final lx = (x['lemma'] as String).length, ly = (y['lemma'] as String).length;
    if (lx != ly) return lx.compareTo(ly);
    final byLemma = (x['lemma'] as String).compareTo(y['lemma'] as String);
    if (byLemma != 0) return byLemma;
    final byDict = (x['dictionary'] as String).compareTo(y['dictionary'] as String);
    if (byDict != 0) return byDict;
    return (x['ref'] as String).compareTo(y['ref'] as String);
  });
  final sliced = [
    for (final row in allHits.skip(offset).take(limit))
      Map<String, Object?>.from(row)..remove('_rank'),
  ];
  return {
    'query': query,
    'total': total,
    'offset': offset,
    'hasMore': offset + sliced.length < total,
    'hits': sliced,
  };
}

Future<Json> _lexiconSenses(Library library, Json a) async {
  final query = (a['query'] as String).trim();
  final wanted = a['dictionary'] as String?;
  final language = a['language'] as String?;
  final pos = a['pos'] as String?;
  final rawOffset = (a['offset'] as int?) ?? 0;
  final offset = rawOffset < 0 ? 0 : rawOffset;
  final rawLimit = (a['limit'] as int?) ?? 50;
  final limit = rawLimit.clamp(1, 500);
  final dictionaries = [
    for (final p in library.packs)
      if (p.references == 'lexicon' &&
          (wanted == null || p.id == wanted) &&
          (language == null || servesLanguage(p.language, language)))
        p,
  ];
  if (dictionaries.isEmpty) {
    throw UserError('No such dictionary installed. See: folio aids <text>');
  }
  final allHits = <Json>[];
  var total = 0;
  for (final info in dictionaries) {
    final pack = await library.open(info.id);
    final page = searchLexiconSenses(pack, query, pos: pos, limit: offset + limit);
    total += page.total;
    for (final hit in page.hits) {
      allHits.add({
        ...hit.toJson(),
        'licence': info.licence.id,
        'attribution': info.attribution,
        '_rank': hit.matchRank,
      });
    }
  }
  allHits.sort((x, y) {
    final rx = x['_rank'] as int, ry = y['_rank'] as int;
    if (rx != ry) return rx.compareTo(ry);
    final byLemma = (x['lemma'] as String).compareTo(y['lemma'] as String);
    if (byLemma != 0) return byLemma;
    final byDict = (x['dictionary'] as String).compareTo(y['dictionary'] as String);
    if (byDict != 0) return byDict;
    final byRef = (x['ref'] as String).compareTo(y['ref'] as String);
    if (byRef != 0) return byRef;
    final sx = ((x['sense'] as Map)['id'] as String? ?? '');
    final sy = ((y['sense'] as Map)['id'] as String? ?? '');
    return sx.compareTo(sy);
  });
  final sliced = [
    for (final row in allHits.skip(offset).take(limit))
      Map<String, Object?>.from(row)..remove('_rank'),
  ];
  return {
    'query': query,
    'total': total,
    'offset': offset,
    'hasMore': offset + sliced.length < total,
    'hits': sliced,
  };
}

Json _lexicalEvidence(Pack pack, int start, String text) {
  String? value(String name) {
    final value = pack.layer(name)?.value(start);
    return value == null || value.isEmpty ? null : value;
  }

  var root = value('root');
  var related = value('related')?.split('|');
  var synonyms = value('synonyms')?.split('|');
  // The original downloadable ChainBank and WordNet packs stored these as text.
  switch (pack.info.id) {
    case 'arabic-chainbank':
      final lines = text.split('\n');
      root ??= lines
          .where((line) => line.startsWith('Root: '))
          .firstOrNull
          ?.substring('Root: '.length)
          .replaceAll(' ', '');
      related ??= [
        for (final line in lines)
          if (line.startsWith('Derived from: ') || line.startsWith('Derivative: '))
            line.substring(line.indexOf(': ') + 2),
      ];
    case 'arabic-wordnet':
      synonyms ??= text
          .split('\n')
          .where((line) => line.startsWith('Synonyms: '))
          .firstOrNull
          ?.substring('Synonyms: '.length)
          .split('، ');
  }
  return {
    'root': ?root,
    'pos': ?value('pos'),
    if (related != null && related.isNotEmpty) 'related': related,
    if (synonyms != null && synonyms.isNotEmpty) 'synonyms': synonyms,
  };
}

Future<Json> _attested(Library library, Json a) async {
  final pack = await library.open(a['text'] as String), passages = _find(pack, a['ref'] as String);
  final wanted = a['dictionary'] as String?;
  final dictionaries = [
    for (final p in library.packs)
      if (p.references == 'lexicon' && (wanted == null || p.id == wanted)) p,
  ];
  if (dictionaries.isEmpty) {
    throw UserError('No such dictionary installed. See: folio aids ${pack.info.id}');
  }
  final articles = <Json>[];
  for (final info in isCitedByDictionaries(pack.info) ? dictionaries : const <PackInfo>[]) {
    final dictionary = await library.open(info.id);
    final cited = await dictionaryCitations(dictionary, pack);
    for (final p in passages) {
      for (final c in cited[p] ?? const <DictionaryCitation>[]) {
        articles.add({
          'ref': pack.refs[p],
          'dictionary': info.id,
          'headword': dictionary.layer('lemma')!.value(dictionary.start(c.article)),
          'said': beforeCitation(dictionary, c),
          'licence': info.licence.id,
          'attribution': info.attribution,
        });
      }
    }
  }
  return {
    'total': articles.length,
    'articles': articles.take(a['limit'] as int).toList(),
    'source': _source(pack.info),
  };
}

/// The first translations of an article, if its dictionary tells them apart.
String? _firstMeanings(Pack pack, int article) {
  final gloss = pack.layer('gloss')?.value(pack.start(article)) ?? '';
  return gloss.isEmpty ? null : gloss;
}

/// The places that an article cites, with where they stand in its text. Its
/// headword is not part of that.
List<Json> _placesOf(Pack pack, int article) {
  final layer = pack.layer(placesLayer), out = <Json>[];
  if (layer == null) return out;
  final text = pack.layer('text')!, after = pack.layer('after')!;
  var at = 0;
  for (var t = pack.start(article) + 1; t < pack.end(article); t++) {
    for (final p in readPlaces(layer.value(t))) {
      out.add({'start': at + p.start, 'end': at + p.end, 'work': p.work, 'ref': p.ref});
    }
    at += text.value(t).length + after.value(t).length;
  }
  return out;
}

/// How the reference in the arguments [a] counts its verses.
String _numbering(Json a) {
  final numbering = a['numbering'] as String;
  try {
    Numbering.named(numbering);
  } on FormatException catch (e) {
    throw UserError('${e.message}: use original, eng, lxx or vul');
  }
  return numbering;
}

/// Normalised `(start, end)` biblical verse refs for a single verse or range,
/// or null if [raw] is not a verse or verse range.
(String, String)? _bibleRangeEnds(String raw) {
  final single = normaliseRef(raw, 'bible');
  if (verseCode(single) != null) return (single, single);
  final parts = raw.split(RegExp('[-–]'));
  if (parts.length != 2) return null;
  final from = normaliseRef(parts[0], 'bible');
  if (verseCode(from) == null) return null;
  final toParts = normaliseRef(parts[1], 'bible').split('.');
  final levels = from.split('.');
  for (var kept = levels.length - toParts.length; kept >= 0; kept--) {
    final end = [...levels.take(kept), ...toParts].join('.');
    if (verseCode(end) != null) return (from, end);
  }
  return null;
}

/// Inclusive `(minCode, maxCode)` verse codes in [to]'s numbering for the
/// single verse or range `(start, end)` counted in [numbering], or null.
(int, int)? _recountedRangeCodes(String start, String end, String? numbering, PackInfo to) {
  final startCodes = [for (final r in _recount(start, numbering, to)) ?verseCode(r)];
  final endCodes = [for (final r in _recount(end, numbering, to)) ?verseCode(r)];
  if (startCodes.isEmpty || endCodes.isEmpty) return null;
  final minCode = startCodes.reduce(math.min);
  final maxCode = endCodes.reduce(math.max);
  return minCode <= maxCode ? (minCode, maxCode) : null;
}

/// The passages of [pack] for a biblical reference counted as in [numbering].
List<int> _corresponding(Pack pack, String ref, String? numbering) {
  if ((pack.info.numbering ?? 'original') == (numbering ?? 'original')) return pack.resolve(ref);
  final ends = _bibleRangeEnds(ref);
  if (ends == null) return pack.resolve(ref);
  final (start, end) = ends;
  if (start == end) {
    return {for (final r in _recount(start, numbering, pack.info)) ...pack.find(r)}.toList();
  }
  final bounds = _recountedRangeCodes(start, end, numbering, pack.info);
  if (bounds == null) return const [];
  final (minCode, maxCode) = bounds;
  return [
    for (var i = 0; i < pack.passageCount; i++)
      if (verseCode(pack.refs[i]) case final code? when code >= minCode && code <= maxCode) i,
  ];
}

List<String> _recount(String ref, String? numbering, PackInfo to) => correspondingRefs(
  ref,
  PackInfo(
    id: '',
    title: '',
    language: '',
    licence: Licence.known.first,
    attribution: '',
    source: '',
    references: 'bible',
    numbering: numbering,
  ),
  to,
);

Future<Json> _compare(Library library, Json a) async {
  final numbering = _numbering(a);
  final editions = <Json>[];
  for (final info in library.packs.where((p) => p.references == 'bible')) {
    final pack = await openOnce(library, info.id);
    final found = _corresponding(pack, a['ref'] as String, numbering);
    if (found.isEmpty) continue;
    editions.add(bibleComparisonRow(pack, found));
  }
  if (editions.isEmpty) throw UserError('No installed edition has "${a['ref']}"');
  return {'editions': editions};
}

/// Text, attribution and apparatus for the verses aligned in the reader or
/// resolved by the command-line comparison.
Json bibleComparisonRow(Pack pack, Iterable<int> found) {
  final apparatus = [
    for (final p in found)
      for (final a in pack.annotationsOf(p))
        if (a.type == 'reading' || a.type == 'note')
          {
            'ref': pack.refs[p],
            'kind': a.type,
            'from': a.start - pack.start(p),
            'to': a.end - pack.start(p),
            'data': a.data,
          },
  ];
  return {
    ..._source(pack.info),
    if (apparatus.isNotEmpty) 'apparatus': apparatus,
    'refs': [for (final p in found) pack.refs[p]],
    'text': [for (final p in found) pack.passageText(p)].join('\n'),
  };
}

Future<Json> _crossReferences(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  if (pack.info.references != 'bible') throw UserError('Only a Bible has cross-references');
  final sources = library.packs.where((p) => p.references == crossReferences);
  if (sources.isEmpty) {
    throw UserError('No cross-references installed. Get them with: folio get cross-references');
  }
  final votes = a['votes'] as int, places = <Json>[];
  for (final info in sources) {
    final index = await library.open(info.id);
    for (final p in _find(pack, a['ref'] as String)) {
      for (final c in crossReferencesFor(index, pack.refs[p], pack.info)) {
        if (c.votes < votes) continue;
        places.add({
          'from': pack.refs[p],
          'ref': c.ref == c.end ? c.ref : '${c.ref}-${c.end}',
          'votes': c.votes,
          'text': [
            for (final q in passagesOfCrossReference(pack, c)) pack.passageText(q),
          ].join(' '),
          'licence': info.licence.id,
          'attribution': info.attribution,
        });
      }
    }
  }
  return {
    'total': places.length,
    'places': places.take(a['limit'] as int).toList(),
    'source': _source(pack.info),
  };
}

// Retain the index only while this particular pack is alive. Reinstalling
// a commentary with the same id must never reuse the previous references.
final _commentaryIndexes = Expando<_CommentaryIndex>();

/// Blocks preserve the printed order, including overlapping notes, without
/// sorting or making a copy for every verse in a long range.
class _CommentaryIndex {
  static const _size = 64;
  final Int32List _bounds;
  final _blocks = <(int, int)>[];

  _CommentaryIndex(Pack pack) : _bounds = Int32List(pack.passageCount * 2) {
    for (var base = 0; base < pack.passageCount; base += _size) {
      var low = 0x7fffffff, high = 0;
      final end = math.min(pack.passageCount, base + _size);
      for (var p = base; p < end; p++) {
        final address = pack.info.references == 'commentary'
            ? pack.refs[p].split('~').first
            : judaicaVerse(pack.info, pack.refs[p]);
        if (address == null) continue;
        final range = address.split('-');
        final from = verseCode(range.first), to = verseCode(range.last);
        if (from == null || to == null || from <= 0 || from > to || to > 0x7fffffff) continue;
        _bounds[2 * p] = from;
        _bounds[2 * p + 1] = to;
        low = math.min(low, from);
        high = math.max(high, to);
      }
      _blocks.add((low, high));
    }
  }

  Iterable<int> overlapping(int start, int end) sync* {
    for (final (block, (low, high)) in _blocks.indexed) {
      if (low > end || high < start) continue;
      final base = block * _size;
      final stop = math.min(base + _size, _bounds.length ~/ 2);
      for (var p = base; p < stop; p++) {
        if (_bounds[2 * p] <= end && _bounds[2 * p + 1] >= start) yield p;
      }
    }
  }
}

/// What the installed commentaries say on passages of a text that is not a Bible.
Future<Json> _comments(Library library, Pack text, String ref, Set<String> sources) async {
  final passages = text.resolve(ref);
  if (passages.isEmpty) throw UserError('${text.info.id} has no passage "$ref"');
  final commentaries = library.packs.where((p) => explains(p, text.info)).toList();
  if (commentaries.isEmpty) throw UserError('No commentary on ${text.info.id} installed');
  return {
    'notes': [
      for (final info in commentaries)
        if (sources.isEmpty || sources.contains(info.id))
          if (await openOnce(library, info.id) case final pack)
            for (final p in passages)
              for (final q in pack.find(text.refs[p]))
                {
                  'id': info.id,
                  'title': info.title,
                  'language': info.language,
                  'ref': pack.refs[q],
                  'text': pack.passageText(q),
                  'licence': info.licence.id,
                  'attribution': info.attribution,
                },
    ],
  };
}

Future<Json> _notes(Library library, Json a) async {
  final sources = {
    for (final s in (a['sources'] as String? ?? '').split(','))
      if (s.trim() case final id when id.isNotEmpty) id,
  };
  if (a['text'] case final String id) {
    final text = await openOnce(library, id);
    if (text.info.references != 'bible') {
      return _comments(library, text, a['ref'] as String, sources);
    }
  }
  final numbering = _numbering(a);
  final ends = _bibleRangeEnds(a['ref'] as String);
  if (ends == null) throw UserError('"${a['ref']}" is not a verse such as "John 1:1"');
  final (start, end) = ends;
  final commentaries = library.packs.where(hasBibleNotes);
  if (commentaries.isEmpty) throw UserError('No commentary installed');
  final notes = <Json>[];
  for (final info in commentaries) {
    if (sources.isNotEmpty && !sources.contains(info.id)) continue;
    final bounds = _recountedRangeCodes(start, end, numbering, info);
    if (bounds == null) continue;
    final (minCode, maxCode) = bounds;
    // Volume labels encode inclusive book bounds. Avoid opening millions
    // of unrelated words when several volumes are installed.
    final span = RegExp(r'^([A-Z0-9]{3})–([A-Z0-9]{3})$').firstMatch(info.edition ?? '');
    if (span != null) {
      final lo = verseCode('${span[1]}.1.1'), hi = verseCode('${span[2]}.1.1');
      if (lo != null &&
          hi != null &&
          (maxCode ~/ 1000000 < lo ~/ 1000000 || minCode ~/ 1000000 > hi ~/ 1000000)) {
        continue;
      }
    }
    final pack = await openOnce(library, info.id);
    final index = _commentaryIndexes[pack] ??= _CommentaryIndex(pack);
    for (final i in index.overlapping(minCode, maxCode)) {
      notes.add({
        'id': info.id,
        'title': info.title,
        'language': info.language,
        'ref': pack.refs[i],
        'text': pack.passageText(i),
        'licence': info.licence.id,
        'attribution': info.attribution,
      });
    }
  }
  return {'notes': notes};
}

Future<Json> _quote(Library library, Json a) async {
  final wanted = a['text'] as String?;
  Pack? where;
  QuoteMatch? best;
  final texts = wanted != null
      ? [wanted]
      : [
          for (final p in library.packs)
            if (p.references == 'bible' || p.references == 'plain') p.id,
        ];
  for (final id in texts) {
    final pack = await library.open(id);
    final match = checkQuote(pack, a['quote'] as String);
    if (match != null && (best == null || match.same > best.same)) {
      best = match;
      where = pack;
    }
  }
  if (best == null || where == null) return {'found': false, 'searched': texts};
  final first = where.passageOf(best.start), last = where.passageOf(best.end - 1);
  return {
    'found': true,
    'source': _source(where.info),
    'ref': first == last ? where.refs[first] : '${where.refs[first]}-${where.refs[last]}',
    'start': where.refs[first],
    'fidelity': best.fidelity.name,
    'same': best.same,
    'words': best.total,
    'passage': where.text(best.start, best.end),
    'differences': [
      for (final d in best.differences)
        {
          'quoted': d.quoted,
          'text': d.text,
          // The same word with other accents, capitals or letters.
          if (fold(d.quoted, where.info.language) == fold(d.text, where.info.language))
            'spelling': true,
        },
    ],
  };
}

Future<String> _fetchMuenster(Uri address) async {
  // The server drops connections now and then.
  for (var left = 4; ; left--) {
    try {
      final response = await http.get(address).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) throw UserError('Münster answered ${response.statusCode}');
      return utf8.decode(response.bodyBytes, allowMalformed: true);
    } on Exception catch (e) {
      if (e is UserError || left == 1) {
        throw e is UserError ? e : UserError('Münster cannot be reached: $e');
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }
}

Future<Json> _manuscripts(Library _, Json a) async {
  final ref = normaliseRef(a['ref'] as String, 'bible');
  final witness = (a['witness'] as String?)?.trim() ?? '';
  if (witness.isNotEmpty) {
    final address = manuscriptTranscriptAddress(witness, ref);
    if (address == null) {
      throw UserError(
        'Name a manuscript such as "01", "03" or "P66", and a verse or chapter of the New Testament',
      );
    }
    final body = await _fetchMuenster(address);
    final verses = manuscriptTranscripts(body);
    return {
      'source': manuscriptCredit,
      'ref': ref,
      'witness': witness,
      'verses': [
        for (final v in verses)
          {
            'ref': v.ref,
            'text': v.text,
            if (v.corrections.isNotEmpty)
              'corrections': [
                for (final c in v.corrections) {'orig': c.orig, 'corr': c.corr, 'hand': ?c.hand},
              ],
          },
      ],
    };
  }
  final address = manuscriptsAddress(ref);
  if (address == null) {
    throw UserError('Name one verse of the New Testament, such as "Mk 1,1"');
  }
  final body = await _fetchMuenster(address);
  final most = a['witnesses'] as int;
  final whole = a['whole'] == 'yes' ? manuscriptVerse(ref, body) : null;
  return {
    'source': manuscriptCredit,
    'ref': ref,
    'covered': manuscriptBooks.values.join(', '),
    'places': [
      for (final place in manuscriptReadings(body))
        {
          'after': ?place.after,
          'readings': [
            for (final r in place.readings)
              {
                'label': r.label,
                'kind': r.kind.name,
                'text': r.text,
                'witnesses': [...r.witnesses.take(most)],
                if (r.witnesses.length > most) 'more': r.witnesses.length - most,
              },
          ],
        },
    ],
    if (whole != null) ...{
      'edition': whole.passageText(0).trim(),
      'versions': versionsJson(TextStates.of(whole), TextStates.of(whole).versionsOf(whole, 0)),
    },
  };
}

/// Builds the Wörterbuchnetz API URL with each path segment encoded individually.
Uri woerterbuchAddress(String dictionary, String word) => Uri(
  scheme: 'https',
  host: 'api.woerterbuchnetz.de',
  pathSegments: ['open-api', 'dictionaries', dictionary, 'lemmata', word],
);

Future<Json> _woerterbuch(Library _, Json a) async {
  final address = woerterbuchAddress(a['dictionary'] as String, a['word'] as String);
  final http.Response response;
  try {
    response = await http.get(address).timeout(const Duration(seconds: 20));
  } on Exception catch (e) {
    throw UserError('Wörterbuchnetz cannot be reached: $e');
  }
  if (response.statusCode != 200) {
    throw UserError('Wörterbuchnetz answered ${response.statusCode}');
  }
  final Object? body;
  try {
    body = jsonDecode(utf8.decode(response.bodyBytes));
  } on FormatException {
    throw UserError('Wörterbuchnetz sent an answer that is not JSON');
  }
  final entries = body is Json ? body['result_set'] : null;
  return {
    'source': 'Wörterbuchnetz, Trier Center for Digital Humanities, https://woerterbuchnetz.de',
    'entries': [
      if (entries is List<Object?>)
        for (final e in entries.whereType<Json>().take(100))
          {
            'headword': decodeWoerterbuchText(e['lemma']),
            'dictionary': e['sigle'],
            'grammar': ?decodeWoerterbuchText(e['gram']),
            'place': ?decodeWoerterbuchText(e['bookref']),
            'link': e['wbnetzlink'],
          },
    ],
  };
}

/// Wörterbuchnetz leaves character references in its JSON and writes unknown
/// parts of a page number as `[?]`.
String? decodeWoerterbuchText(Object? value) {
  if (value is! String) return null;
  final text = value.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]{1,6});'), (m) {
    final code = int.parse(m[1]!, radix: 16);
    if (code > 0x10FFFF || (code >= 0xD800 && code <= 0xDFFF)) return m[0]!;
    return String.fromCharCode(code);
  }).trim();
  return text.isEmpty || text.contains('[?]') ? null : text;
}

Future<Json> _citations(Library library, Json a) async {
  final pack = await library.open(a['text'] as String);
  final ref = a['ref'] as String?;
  final passages = ref == null ? null : _find(pack, ref);
  final direction = a['direction'] as String;
  if (!const {'both', 'out', 'in'}.contains(direction)) {
    throw UserError('Unknown direction "$direction": use both, out or in');
  }
  final limit = a['limit'] as int;
  final ids = switch (a['with']) {
    final String list => [for (final id in list.split(',')) id.trim()],
    _ => [
      for (final p in library.packs)
        if (p.id != pack.info.id &&
            !const {'lexicon', 'forms', crossReferences}.contains(p.references))
          p.id,
    ],
  };
  final infos = {for (final p in library.packs) p.id: p};
  final wanted = passages?.toSet();
  final cited = <Pack>[], incoming = <CitationEdge>[], backwards = canBeCited(pack.info);
  for (final id in ids) {
    if (id.isEmpty || id == pack.info.id) continue;
    // Most texts of a library cannot be cited and need not be read; one that is unknown is an error.
    final info = infos[id];
    final target = direction != 'in' && (info == null || canBeCited(info));
    final source = direction != 'out' && (info == null || backwards && info.references != 'bible');
    if (!target && !source) continue;
    final other = await openOnce(library, id);
    if (target) cited.add(other);
    if (!source) continue;
    for (final r in resolveCitations(other, [pack]).resolved) {
      if (wanted == null || r.targetPassages.any(wanted.contains)) {
        incoming.add(CitationEdge.of(r, other.info));
      }
    }
  }

  final outResult = resolveCitations(
    pack,
    cited,
    passages: direction == 'in' ? const [] : passages,
  );
  final outgoingEdges = [for (final r in outResult.resolved) CitationEdge.of(r, pack.info)];

  Map<String, int> countBy(Iterable<String> keys) {
    final counts = <String, int>{};
    for (final k in keys) {
      counts[k] = (counts[k] ?? 0) + 1;
    }
    return counts;
  }

  return {
    'source': _source(pack.info),
    if (direction != 'in') ...{
      'outgoing_total': outgoingEdges.length,
      'cited_works': countBy(outgoingEdges.map((e) => e.toPack)),
      'outgoing': [
        for (final e in outgoingEdges.take(limit))
          {
            'from_ref': e.fromRef,
            'display': e.display,
            'to': e.toPack,
            'to_ref': e.toRef,
            'kind': e.kind.name,
          },
      ],
      'unresolved': outResult.unresolved.length,
    },
    if (direction != 'out') ...{
      'incoming_total': incoming.length,
      'cited_by': countBy(incoming.map((e) => e.fromPack)),
      'incoming': [
        for (final e in incoming.take(limit))
          {
            'from': e.fromPack,
            'from_ref': e.fromRef,
            'display': e.display,
            'to_ref': e.toRef,
            'kind': e.kind.name,
          },
      ],
    },
  };
}

/// Preserve distinct sigla (TR and Treg), ignoring STEP word-order offsets.
Iterable<String> readingSigla(String? support) => (support ?? '')
    .split(_siglaSplit)
    .where((s) => s.isNotEmpty)
    .map((s) => s.replaceFirst(_displacement, ''));

final _siglaSplit = RegExp(r'[+,;\s]+'), _displacement = RegExp(r'[«»]\d+$');

/// Texts of a passage, each with the signs of those that have it.
List<Json> versionsJson(TextStates all, List<TextVersion> versions) => [
  for (final v in versions)
    {
      'text': markedStateText(v.runs),
      'states': [for (final id in v.states) all.states[id]!.sign],
    },
];

/// The states of a text, or the text of one of them, or all texts of a passage.
Future<Json> _states(Library library, Json a) async {
  final pack = await openOnce(library, a['text'] as String);
  final all = TextStates.of(pack);
  if (all.states.isEmpty) {
    throw UserError('This edition tells of no other state of its text: ${pack.info.id}');
  }
  final wanted = (a['state'] as String?)?.trim(), ref = a['ref'] as String?;
  if (wanted == null && ref != null) {
    final found = _find(pack, ref), limit = a['limit'] as int;
    return {
      'source': _source(pack.info),
      'passages': [
        for (final p in found.take(limit))
          {
            'ref': pack.refs[p],
            'edition': pack.passageText(p).trim(),
            'versions': versionsJson(all, all.versionsOf(pack, p)),
          },
      ],
      if (found.length > limit) 'more_passages': found.length - limit,
    };
  }
  if (wanted == null || ref == null) {
    final mentions = all.mentions;
    return {
      'source': _source(pack.info),
      'states': [
        for (final MapEntry(key: id, value: places) in mentions.entries)
          if (all.states[id]! case final s
              when wanted == null || s.id == wanted || s.sign == wanted)
            {
              'id': id,
              'sign': s.sign,
              'kind': s.kind.name,
              'places': places,
              'base': ?s.base,
              'name': ?s.name,
              if (s.sourceLinks.isNotEmpty) 'sourceLinks': s.sourceLinks,
            },
      ],
    };
  }
  final state = all.states[wanted] ?? all.states.values.where((s) => s.sign == wanted).firstOrNull;
  if (state == null) throw UserError('No state "$wanted" in ${pack.info.id}');
  final found = _find(pack, ref), limit = a['limit'] as int;
  return {
    'source': _source(pack.info),
    'state': state.toJson(),
    'passages': [
      for (final p in found.take(limit))
        if (all.textOf(pack, p, state.id) case final runs)
          {
            'ref': pack.refs[p],
            'text': stateText(runs),
            'marked': markedStateText(runs),
            'differences': [
              for (final r in runs)
                if (r.place case final place?)
                  if (place.readings.where((o) => o.shown).firstOrNull?.text ?? place.wordsOf(pack)
                      case final edition
                      when r.basis != StateBasis.unrecorded && r.text.trim() != edition)
                    {'here': r.text.trim(), 'edition': edition, 'basis': r.basis.name},
            ],
          },
    ],
    if (found.length > limit) 'more_passages': found.length - limit,
  };
}

/// How the witnesses of a text are related: all of them, one of them, or the readings of one passage.
Future<Json> _family(Library library, Json a) async {
  final pack = await openOnce(library, a['text'] as String);
  final all = TextStates.of(pack), within = (a['within'] as String?)?.trim();
  final spans = [
    if (within != null)
      for (final p in _find(pack, within)) (pack.start(p), pack.end(p)),
  ];
  final family = Genealogy.of(
    all,
    priority: a['original'] == 'yes' ? Priority.edition : Priority.stated,
    least: (a['least'] as int) / 100,
    hands: a['hands'] == 'yes',
    where: within == null
        ? null
        : (place) => spans.any((s) => place.start >= s.$1 && place.start < s.$2),
  );
  if (family.witnesses.length < 2 || family.places.isEmpty) {
    throw UserError(
      'This edition does not tell of two witnesses that can be compared: ${pack.info.id}',
    );
  }
  String sign(String id) => id == Genealogy.edition ? 'text' : all.states[id]!.sign;
  Json kin(Kinship k) => {...k.toJson(), 'witness': sign(k.other)};
  Json descent(Descent d) => {
    'from': [for (final k in d.parents) sign(k.other)],
    'changes': d.steps,
    if (d.unexplained > 0) 'unexplained': d.unexplained,
    if (!d.isExact) 'exact': false,
  };
  final head = {
    'source': _source(pack.info),
    'places': family.places.length,
    'order': !family.hasDirection
        ? 'unknown'
        : family.statedPlaces > 0
        ? 'stated'
        : 'supposed',
    'stated_places': family.statedPlaces,
  };

  final wanted = (a['witness'] as String?)?.trim(), ref = (a['ref'] as String?)?.trim();
  if (wanted != null) {
    final id = family.witnesses.where((w) => w == wanted || sign(w) == wanted).firstOrNull;
    if (id == null) {
      final few = family.leftOut.keys.where((w) => w == wanted || sign(w) == wanted).firstOrNull;
      throw UserError(
        few == null
            ? 'No state "$wanted" in ${pack.info.id}'
            : 'Too little is known of "$wanted" to compare it: ${family.leftOut[few]} of '
                  '${family.places.length} places',
      );
    }
    final others = [...family.kinOf(id)]..sort((x, y) => y.agreement.compareTo(x.agreement));
    final limit = a['limit'] as int;
    return {
      ...head,
      'witness': sign(id),
      if (family.hasDirection) ...descent(family.descentOf(id)),
      'kin': [for (final k in others.take(limit)) kin(k)],
      if (others.length > limit) 'more': others.length - limit,
    };
  }
  if (ref != null) {
    if (!family.hasDirection) throw UserError(_noOrder);
    final spans = [for (final p in _find(pack, ref)) (pack.start(p), pack.end(p))];
    return {
      ...head,
      'readings': [
        for (final (i, place) in family.places.indexed)
          if (spans.any((s) => place.start >= s.$1 && place.start < s.$2))
            for (final o in family.originsAt(i))
              {
                'ref':
                    pack.refs[place.passage ??
                        pack.passageOf(math.min(place.start, pack.tokenCount - 1))],
                'edition': place.lemmaOf(pack),
                'text': o.reading.text,
                'witnesses': [for (final w in o.witnesses) sign(w)],
                'first': [for (final w in o.first) sign(w)],
              },
      ],
    };
  }
  return {
    ...head,
    'left_out': [for (final w in family.leftOut.keys) sign(w)],
    if (family.hasDirection)
      'tree': [
        for (final top in Genealogy.treeOf(family.witnesses.map(family.descentOf)))
          for (final (depth, b) in top.walk())
            {'witness': sign(b.witness), 'depth': depth, ...descent(b.descent)},
      ]
    else ...{
      'nearest': [
        for (final w in family.witnesses)
          if (family.kinOf(w).reduce((x, y) => y.agreement > x.agreement ? y : x) case final k)
            {...kin(k), 'witness': sign(w), 'to': sign(k.other)},
      ],
      'note': _noOrder,
    },
  };
}

const _noOrder =
    'The edition does not say which reading arose from which, so only agreements can be counted. '
    'With original=yes, its own text counts as the oldest.';

/// Concordance of explicitly attested readings. An edition's absence from
/// the support list never implies a positive reading or a manuscript vote.
Future<Json> _variants(Library library, Json a) async {
  final pack = await openOnce(library, a['text'] as String);
  final within = a['within'] as String?;
  final support = (a['witness'] as String?)?.trim().toLowerCase();
  final strong = (a['strong'] as String?)?.toUpperCase();
  final kind = a['kind'], morph = a['morph'];
  final offset = a['offset'] as int, limit = a['limit'] as int;
  final places = within == null ? Iterable<int>.generate(pack.passageCount) : _find(pack, within);
  final hits = <Json>[], counts = <String, int>{};
  var total = 0;
  for (final p in places) {
    final notes = pack.annotationsOf(p);
    if (notes.isEmpty) continue;
    // Several insertions can share a token anchor. Only the exact STEP row
    // identifies a counterpart. Never infer a base word from proximity.
    final bases = <String, Map<String, String>>{};
    for (final note in notes) {
      final row = note.data['position'];
      if (note.type == 'reading' && note.data['kind'] == 'base' && row != null) {
        bases[row] = note.data;
      }
    }
    for (final note in notes) {
      if (note.type != 'reading') continue;
      final d = note.data;
      final type = d['kind'] ?? (d.containsKey('shown') ? 'base' : 'alternative');
      if (kind != null && kind != type ||
          strong != null && d['strong'] != strong ||
          morph != null && d['morph'] != morph) {
        continue;
      }
      if (support != null && !readingSigla(d['wit']).any((w) => w.toLowerCase() == support)) {
        continue;
      }
      counts.update(type, (n) => n + 1, ifAbsent: () => 1);
      if (total++ < offset || hits.length >= limit) continue;
      hits.add({
        'ref': pack.refs[p],
        'kind': type,
        'from': note.start - pack.start(p),
        'to': note.end - pack.start(p),
        'data': d,
        if (type != 'base' && bases[d['position']] != null) 'base': bases[d['position']],
      });
    }
  }
  final info = pack.info;
  final source = {..._source(info), 'url': info.source, 'revision': ?info.revision};
  return {'source': source, 'total': total, 'counts': counts, 'readings': hits};
}

/// A Lewis & Short section is specific to its numbered article. Pack reference
/// suffixes are collision counters and do not encode that number.
String? latinSectionHint(Pack dictionary, String lemma, String key, String section) {
  if (dictionary.info.id != 'lewis-short' ||
      dictionary.layer('lemma~') == null ||
      (section != 'I' && section != 'II')) {
    return null;
  }
  final parts = RegExp(r'^([a-z]+)([0-9]*)$').firstMatch(key);
  if (parts == null || fold(parts[1]!, 'la') != fold(lemma, 'la')) return null;
  final text = dictionary.layer('text');
  if (text == null) return null;
  String? found;
  for (final p in _definitionPassages(dictionary, lemma)) {
    final first = dictionary.start(p) + 1, end = dictionary.end(p);
    if (first >= end) continue;
    final header = RegExp(
      r'^(?:(\d+)\.\s+)?(\p{L}+)(?=[\s,.(])',
      unicode: true,
    ).firstMatch(text.value(first).trim());
    if (header == null ||
        (header[1] ?? '') != parts[2] ||
        fold(header[2]!, 'la') != fold(lemma, 'la')) {
      continue;
    }
    final headings = <String, String>{};
    for (var i = first + 1; i < end; i++) {
      final line = text.value(i).trim();
      final m = RegExp(r'^(II?)\.\s+\S').firstMatch(line);
      if (m == null) continue;
      if (headings.containsKey(m[1])) return null;
      headings[m[1]!] = line;
    }
    if (found != null || headings.length != 2) return null;
    final line = headings[section]!;
    found = line.length <= 200 ? line : '${String.fromCharCodes(line.runes.take(196))}…';
  }
  return found;
}

/// Entry lines stay in source order. Only explicit definitions can be chosen
/// as a sentence gloss. Plain-text imports remain readable as whole articles.
typedef LatinArticle = ({String head, int passage, List<({String text, bool definition})> lines});

List<LatinArticle> latinDictionaryArticles(Pack pack, Iterable<String> lemmas) {
  final text = pack.layer('text');
  if (pack.info.references != 'lexicon' ||
      familyOf(pack.info.language) != 'latin' ||
      (pack.layer('lemma~') == null && pack.layer('lemma') == null) ||
      text == null) {
    return [];
  }
  final senses = pack.layer('teiSense');
  final legacySample =
      senses == null &&
      pack.info.id == 'georges-1843-sample' &&
      pack.info.source == 'https://doi.org/10.3931/e-rara-102286';
  final articles = <LatinArticle>[];
  final seen = <int>{};
  for (final lemma in lemmas) {
    if (lemma.isEmpty) continue;
    for (final p in _definitionPassages(pack, lemma)) {
      if (!seen.add(p)) continue;
      final start = pack.start(p);
      final label = pack
          .annotationsOf(p)
          .where((a) => a.type == 'head')
          .firstOrNull
          ?.data['articleLabel'];
      final lines = <({String text, bool definition})>[];
      if (senses == null && !legacySample) {
        final record = lexicalEntryRecord(pack, p);
        if (record.structure == 'explicit' && record.senses.isNotEmpty) {
          for (final note in record.notes) {
            final clean = note.trim();
            if (clean.isNotEmpty) lines.add((text: clean, definition: false));
          }
          for (final s in record.senses) {
            final def = s.definition.trim();
            if (def.isEmpty) continue;
            final shown = hasLeadingSenseMarker(def) || record.senses.length == 1
                ? def
                : '${s.order}. $def';
            lines.add((text: shown, definition: true));
            for (final ex in s.examples) {
              final cleanEx = ex.trim();
              if (cleanEx.isNotEmpty) lines.add((text: '· $cleanEx', definition: false));
            }
          }
        }
      }
      if (lines.isEmpty) {
        for (var i = start + 1; i < pack.end(p); i++) {
          final line = text.value(i);
          lines.add((
            text: line,
            definition:
                senses?.value(i) == '1' || (legacySample && RegExp(r'^\d+\.\s+').hasMatch(line)),
          ));
        }
      }
      if (lines.isNotEmpty) {
        articles.add((head: label ?? text.value(start), passage: p, lines: lines));
      }
    }
  }
  return articles;
}
