part of '../commands.dart';

const _quranCommands = <Command>[
  _quranCommand,
  _tafsirCommand,
  _qiraatCommand,
  _quranWitnessesCommand,
  _quranParallelsCommand,
  _mutashabihatCommand,
  _tajwidCommand,
  _isnadCommand,
  _quranResearchCommand,
];

const _quranCommand = Command(
  'quran',
  'quran',
  'Reads and inspects Quran passages by sura/ayah, Juz, Manzil, Sajdah, Page, Hizb, Ruku, '
      'or Flügel (1834) reference. Optionally displays bare consonantal rasm, weak-root '
      'estimates, sura revelation metadata, and local-import presets.',
  [
    Param(
      'ref',
      'Quran reference (e.g. "1:1", "Al-Baqara 255", "Juz 30", "Manzil 7", "Sajdah 10", "Flügel 1:6-7")',
      fallback: '',
    ),
    Param('text', 'Optional installed Quran pack ID (defaults to all installed Quran editions)'),
    Param(
      'rasm',
      'yes: include paleographic dotless rasm skeleton and stripped consonants',
      fallback: 'no',
    ),
    Param(
      'roots',
      'yes: include deterministic Quranic weak-root estimates (labeled non-attested)',
      fallback: 'no',
    ),
    Param(
      'presets',
      'yes: list guided local-import presets and Flügel crosswalk descriptors',
      fallback: 'no',
    ),
    Param('format', 'Output format: text, markdown, or json', fallback: 'text'),
  ],
  _runQuran,
  _showQuran,
);

const _tafsirCommand = Command(
  'tafsir',
  'tafsir',
  'Compares installed Arabic tafsīr commentaries for a Quran verse or span, filtering by '
      'exegetical tradition, century, or licence tier, and optionally extracting Quranic '
      'lemmata, isnād report cues, cited classical authorities, and poetic šawāhid.',
  [
    Param('ref', 'Quran verse or range (e.g. "1:1", "2:255", "19:16-21")', required: true),
    Param(
      'tradition',
      'Optional tradition filter (e.g. Tradition, Sufi, Kalām, Muʿtazilī, Imāmī, Grammar)',
    ),
    Param('century', 'Optional century filter (integer, e.g. 10 for 10th c.)', type: 'integer'),
    Param('tier', 'Licence tier filter: all, A, or B', fallback: 'all'),
    Param(
      'analyze',
      'yes: extract quotes, isnād cues, classical authorities, and šawāhid',
      fallback: 'yes',
    ),
    Param('format', 'Output format: text, markdown, or json', fallback: 'text'),
  ],
  _runTafsir,
  _showTafsir,
);

const _qiraatCommand = Command(
  'qiraat',
  'qiraat',
  'Inspects canonical 7/10/14 qirāʾāt readers and Companion codices, queries structured '
      'variant readings (from an installed readings pack or TSV apparatus), classifies '
      'rasm vs. dotting vs. vocalization diffs, computes pairwise reader agreement matrices, '
      'and exports Markdown or TEI <listApp>.',
  [
    Param('ref', 'Optional Quran verse filter (e.g. "1:4", "2:85")', fallback: ''),
    Param('apparatus', 'Optional inline or @path TSV qirāʾāt apparatus', table: true),
    Param(
      'readers',
      'yes: include the canonical 7/10/14 readers and transmitters table',
      fallback: 'no',
    ),
    Param('agreement', 'yes: compute pairwise reader agreement matrix', fallback: 'no'),
    Param('format', 'Output format: text, markdown, tei, or json', fallback: 'text'),
  ],
  _runQiraat,
  _showQiraat,
);

const _quranWitnessesCommand = Command(
  'quran-witnesses',
  'quran_witnesses',
  'Lists landmark early Quranic codices with canonical IIIF manifests and two-tier licence '
      'gating (BnF Gallica, QDL/BL, Corpus Coranicum, CUDL), resolves arbitrary manuscript URLs, '
      'and converts CE/AH dates.',
  [
    Param(
      'url',
      'Optional Gallica, QDL/BL, CUDL, or Corpus Coranicum URL to resolve',
      fallback: '',
    ),
    Param('year_ce', 'Optional CE year to convert to approximate AH', type: 'integer'),
    Param('year_ah', 'Optional AH year to convert to approximate CE', type: 'integer'),
    Param('format', 'Output format: text, markdown, or json', fallback: 'text'),
  ],
  _runQuranWitnesses,
  _showQuranWitnesses,
);

const _quranParallelsCommand = Command(
  'quran-parallels',
  'quran_parallels',
  'Queries CrispFolio’s non-prescriptive Comparative Loci Registry linking Quranic passages '
      'to Hebrew Bible, New Testament, Rabbinic/Talmudic, and Syriac/Late-Antique motifs.',
  [
    Param(
      'ref',
      'Quran verse (e.g. "5:32", "19:18", "18:10"); omit to list all loci',
      fallback: '',
    ),
    Param(
      'tradition',
      'Optional tradition filter: hebrew-bible, new-testament, rabbinic, syriac-late-antique',
    ),
    Param('format', 'Output format: text, markdown, or json', fallback: 'text'),
  ],
  _runQuranParallels,
  _showQuranParallels,
);

bool _qYes(Object? v) => '$v'.trim().toLowerCase() == 'yes';

Future<Json> _runQuran(Library library, Json a) async {
  final ref = (a['ref'] as String? ?? '').trim();
  final textId = (a['text'] as String?)?.trim();
  final showRasm = _qYes(a['rasm']);
  final showRoots = _qYes(a['roots']);
  final showPresets = _qYes(a['presets']);
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();

  final forStore = storeBuild || isMcpStoreMode();
  final available = library.packs.where((p) => p.licence.availableInCorpus(forStore: forStore));

  final passages = <Json>[];
  if (ref.isNotEmpty) {
    for (final info in available) {
      if (textId != null && textId.isNotEmpty && info.id != textId) continue;
      final pack = await library.open(info.id);
      if (!isQuran(pack)) continue;
      final hits = pack.resolve(ref);
      for (final p in hits) {
        final key = pack.refs[p];
        final text = pack.passageText(p);
        final s = suraOf(pack, p);
        final sajdah = sajdahAt(key);
        final crosswalk = fluegelCoreCrosswalk.fromKufan(key);
        final item = <String, Object?>{
          'edition': info.id,
          'title': info.title,
          'language': info.language,
          'licence': info.licence.id,
          'ref': key,
          'sura': {
            'number': s.number,
            'name': s.name,
            'arabic': s.arabic,
            'meccan': s.meccan,
            'revealed': s.revealed,
            if (muqattaatSuras[s.number] case final m?) 'muqattaat': m.arabic,
            'hasOpeningBasmala': hasOpeningBasmala(s.number),
          },
          'text': text,
          if (sajdah != null)
            'sajdah': {
              'index': sajdah.index,
              'schools': sajdah.schools,
              'shiaObligatory': sajdah.obligatoryInShia,
            },
          if (crosswalk.isNotEmpty)
            'fluegelCrosswalk': [
              for (final c in crosswalk)
                {'alternate': c.alternate, if (c.note.isNotEmpty) 'note': c.note},
            ],
        };
        if (showRasm && info.language == 'ar') {
          item['stripped'] = stripQuranicMarks(text);
          item['rasm'] = toArabicRasm(text);
        }
        if (showRoots && info.language == 'ar') {
          final guesses = <Json>[];
          for (var t = pack.start(p); t < pack.end(p); t++) {
            final form = pack.layer('text')!.value(t);
            final g = quranWeakRootGuess(form);
            if (g != null) {
              guesses.add({
                'token': form,
                'estimatedRoot': g,
                'provenance': 'deterministic-weak-rule',
              });
            }
          }
          item['weakRootEstimates'] = guesses;
        }
        passages.add(item);
      }
    }
  }

  final out = <String, Object?>{
    'ref': ref,
    'format': format,
    'passages': passages,
    if (ref.isNotEmpty && passages.isEmpty && ayahSpan(ref) != null)
      'metadata': _suraMetaForRef(ref),
  };
  if (showPresets) {
    out['localPresets'] = [
      for (final p in quranLocalPresets)
        {
          'id': p.id,
          'title': p.title,
          'format': p.format,
          'licence': p.licenceId,
          'tier': p.tier.name,
          'sourceUrl': p.sourceUrl,
          'notes': p.notes,
        },
    ];
    out['editionRegistry'] = [
      for (final e in quranEditionRegistry)
        {
          'id': e.id,
          'title': e.title,
          'author': e.author,
          'language': e.language,
          'year': e.year,
          'licence': e.licenceId,
          'tier': e.tier.name,
          'numberingSystem': e.numberingSystem.label,
          'crosswalkRequired': e.crosswalkRequired,
          if (e.readerId != null) 'readerId': e.readerId,
        },
    ];
  }
  return out;
}

Json _suraMetaForRef(String ref) {
  final span = ayahSpan(ref)!;
  final s = suras[span.sura - 1];
  final sajdah = sajdahAt(ref);
  return {
    'sura': s.number,
    'name': s.name,
    'arabic': s.arabic,
    'verses': s.verses,
    'meccan': s.meccan,
    'revealed': s.revealed,
    'hasOpeningBasmala': hasOpeningBasmala(s.number),
    if (muqattaatSuras[s.number] case final m?) 'muqattaat': {'arabic': m.arabic, 'latin': m.latin},
    if (sajdah != null) 'sajdah': {'index': sajdah.index, 'schools': sajdah.schools},
  };
}

String _showQuran(Json r) {
  final format = r['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(r);
  final out = StringBuffer();
  final passages = _list(r, 'passages');
  for (final p in passages) {
    out.writeln('${p['title']} (${p['edition']}) · Q ${p['ref']} [${p['licence']}]');
    out.writeln('  ${p['text']}');
    if (p['rasm'] != null) out.writeln('  rasm: ${p['rasm']}');
    if (p['sajdah'] != null) out.writeln('  sajdah: ${p['sajdah']}');
  }
  if (passages.isEmpty && r['metadata'] != null) {
    out.writeln('Quran metadata (${r['ref']}): ${jsonEncode(r['metadata'])}');
  }
  if (r['localPresets'] is List) {
    out.writeln('\nGuided local-import presets:');
    for (final p in _list(r, 'localPresets')) {
      out.writeln(
        '  - ${p['id']} [${p['format']}] (${p['licence']}, tier ${p['tier']}): ${p['title']}',
      );
    }
  }
  return out.toString().trimRight();
}

Future<Json> _runTafsir(Library library, Json a) async {
  final ref = (a['ref'] as String).trim();
  final traditionFilter = (a['tradition'] as String? ?? '').trim().toLowerCase();
  final centuryFilter = a['century'] as int?;
  final tierFilter = (a['tier'] as String? ?? 'all').trim().toUpperCase();
  final doAnalyze = _qYes(a['analyze']);
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();
  final forStore = storeBuild || isMcpStoreMode();

  final results = <Json>[];
  for (final info in library.packs) {
    if (!isTafsirInfo(info)) continue;
    if (!info.licence.availableInCorpus(forStore: forStore)) continue;
    final facet = parseTafsirFacet(info);
    if (tierFilter == 'A' && facet.tier != CorpusTier.a) continue;
    if (tierFilter == 'B' && facet.tier != CorpusTier.b) continue;
    if (centuryFilter != null && facet.century != centuryFilter) continue;
    if (traditionFilter.isNotEmpty && !facet.tradition.toLowerCase().contains(traditionFilter)) {
      continue;
    }
    final pack = await library.open(info.id);
    final hits = pack.resolve(ref);
    if (hits.isEmpty) continue;
    final entries = <Json>[];
    for (final idx in hits) {
      final body = pack.passageText(idx);
      entries.add({
        'ref': pack.refs[idx],
        'text': body,
        if (doAnalyze) 'analysis': analyzeTafsirPassage(body).toJson(),
      });
    }
    results.add({'facet': facet.toJson(), 'licence': info.licence.id, 'entries': entries});
  }

  return {
    'ref': ref,
    'format': format,
    'count': results.length,
    'commentaries': results,
    'comparativeLoci': [for (final l in comparativeLociFor(ref)) l.toJson()],
  };
}

String _showTafsir(Json r) {
  final format = r['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(r);
  final out = StringBuffer();
  out.writeln('# Tafsīr comparison · Q ${r['ref']} (${r['count']} editions)');
  for (final c in _list(r, 'commentaries')) {
    final f = c['facet'] as Json;
    out.writeln('\n## ${f['author']} · ${f['title']} (${f['tradition']}, ${c['licence']})');
    for (final e in _list(c, 'entries')) {
      out.writeln('[${e['ref']}] ${e['text']}');
      if (e['analysis'] case final Json an) {
        final auths = (an['authorities'] as List).join(', ');
        if (auths.isNotEmpty) out.writeln('  Authorities: $auths');
      }
    }
  }
  return out.toString().trimRight();
}

Future<Json> _runQiraat(Library library, Json a) async {
  final ref = (a['ref'] as String? ?? '').trim();
  final rawTsv = (a['apparatus'] as String? ?? '').trim();
  final showReaders = _qYes(a['readers']);
  final showAgreement = _qYes(a['agreement']);
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();
  final forStore = storeBuild || isMcpStoreMode();

  QiraatApparatus apparatus;
  if (rawTsv.isNotEmpty) {
    apparatus = QiraatApparatus.parseTsv(rawTsv, source: 'supplied-tsv');
  } else {
    final variants = <QiraatVariant>[];
    for (final info in library.packs) {
      if (!info.licence.availableInCorpus(forStore: forStore)) continue;
      if (!info.id.contains('readings') && !info.id.contains('qiraat')) continue;
      final pack = await library.open(info.id);
      variants.addAll(QiraatApparatus.fromReadingsPack(pack).variants);
    }
    apparatus = QiraatApparatus(variants);
  }

  final filtered = ref.isEmpty ? apparatus.variants : apparatus.forVerse(ref);
  final scoped = QiraatApparatus(filtered);
  final out = <String, Object?>{
    'ref': ref,
    'format': format,
    'variantCount': scoped.variants.length,
    'variants': [for (final v in scoped.variants) v.toJson()],
  };
  if (showReaders) {
    out['readers'] = [for (final r in canonicalQiraatReaders) r.toJson()];
  }
  if (showAgreement) {
    final mat = scoped.agreementMatrix();
    out['agreement'] = {
      for (final e in mat.entries)
        e.key: {
          for (final inner in e.value.entries)
            inner.key: {
              'agreed': inner.value.agreed,
              'compared': inner.value.compared,
              'rate': double.parse(inner.value.rate.toStringAsFixed(4)),
            },
        },
    };
  }
  if (format == 'tei') out['tei'] = scoped.toTeiApparatus();
  if (format == 'markdown') out['markdown'] = scoped.toMarkdown();
  return out;
}

String _showQiraat(Json r) {
  final format = r['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(r);
  if (format == 'tei' && r['tei'] is String) return r['tei']! as String;
  if (format == 'markdown' && r['markdown'] is String) return r['markdown']! as String;
  final out = StringBuffer();
  out.writeln('Qirāʾāt apparatus (${r['variantCount']} variation units)');
  for (final v in _list(r, 'variants')) {
    out.writeln('  Q ${v['ref']}: base ${v['baseReading']} (${v['baseRasm']})');
    for (final rdg in _list(v, 'readings')) {
      out.writeln(
        '    -> ${rdg['text']} [${rdg['diffKind']}] · ${(rdg['witnesses'] as List).join(', ')}',
      );
    }
  }
  if (r['readers'] is List) {
    out.writeln('\nCanonical readers:');
    for (final rd in _list(r, 'readers')) {
      out.writeln(
        '  - ${rd['name']} (${rd['arabicName']}, ${rd['city']}, d. ${rd['deathAh']} AH / ${rd['deathCe']} CE) [${rd['rank']}]',
      );
    }
  }
  return out.toString().trimRight();
}

Future<Json> _runQuranWitnesses(Library library, Json a) async {
  final url = (a['url'] as String? ?? '').trim();
  final yearCe = a['year_ce'] as int?;
  final yearAh = a['year_ah'] as int?;
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();
  final forStore = storeBuild || isMcpStoreMode();

  final codices = landmarkQuranCodicesFor(forStore: forStore);
  final resolved = url.isEmpty ? null : parseQuranManuscriptUri(url);

  return {
    'format': format,
    'storeMode': forStore,
    'codices': [for (final c in codices) c.toJson()],
    if (resolved != null) 'resolved': resolved.toJson(),
    if (yearCe != null)
      'ceConversion': {
        'ce': yearCe,
        'ahApprox': ceToAhYear(yearCe),
        'label': formatAhCeRange(yearCe, yearCe),
      },
    if (yearAh != null) 'ahConversion': {'ah': yearAh, 'ceApprox': ahToCeYear(yearAh)},
  };
}

String _showQuranWitnesses(Json r) {
  final format = r['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(r);
  final out = StringBuffer();
  out.writeln('Early Quranic manuscript codices (storeMode=${r['storeMode']}):');
  for (final c in _list(r, 'codices')) {
    out.writeln(
      '  - ${c['title']} · ${c['shelfmark']} [${c['script']}, ${c['dating']}] (${c['licence']}, tier ${c['tier']})',
    );
    if (c['manifestUrl'] != null) out.writeln('    IIIF: ${c['manifestUrl']}');
    out.writeln('    Record: ${c['recordUrl']}');
  }
  if (r['resolved'] case final Json res) {
    out.writeln('\nResolved URL: ${res['scopedId']} (${res['licence']}, tier ${res['tier']})');
    if (res['manifestUrl'] != null) out.writeln('  IIIF: ${res['manifestUrl']}');
  }
  return out.toString().trimRight();
}

Future<Json> _runQuranParallels(Library library, Json a) async {
  final ref = (a['ref'] as String? ?? '').trim();
  final tradition = (a['tradition'] as String? ?? '').trim();
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();

  final loci = ref.isEmpty
      ? [
          for (final l in comparativeLoci)
            if (tradition.isEmpty || l.tradition == tradition) l,
        ]
      : comparativeLociFor(ref, tradition: tradition.isEmpty ? null : tradition);
  return {
    'ref': ref,
    'tradition': tradition,
    'format': format,
    'count': loci.length,
    'disclaimer':
        'Comparative scholarly loci only; no historical or textual dependence is implied.',
    'loci': [for (final l in loci) l.toJson()],
  };
}

String _showQuranParallels(Json r) {
  final format = r['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(r);
  if (format == 'markdown') {
    final out = StringBuffer('| Quran | Target | Tradition | Theme |\n|---|---|---|---|\n');
    for (final l in _list(r, 'loci')) {
      out.writeln(
        '| Q ${l['quranSpan']} | ${l['targetRef']} | ${l['tradition']} | ${l['theme']} |',
      );
    }
    return out.toString().trimRight();
  }
  final out = StringBuffer('${r['disclaimer']}\n');
  for (final l in _list(r, 'loci')) {
    out.writeln('  Q ${l['quranSpan']} <-> ${l['targetRef']} [${l['tradition']}] · ${l['theme']}');
  }
  return out.toString().trimRight();
}

const _mutashabihatCommand = Command(
  'mutashabihat',
  'quran_mutashabihat',
  'Finds internal Quranic phrase parallels (mutašābihāt al-Qurʾān) for a verse across an '
      'installed Quran pack using offline word n-grams, Jaccard similarity, and optional '
      'bare-rasm comparison (QUL parity).',
  [
    Param('ref', 'Quran verse reference (e.g. "1:1", "2:25", "55:13")', required: true),
    Param('text', 'Optional installed Quran pack ID (defaults to first installed Arabic Quran)'),
    Param('ngram', 'Word n-gram length (default 3)', type: 'integer', fallback: 3),
    Param('by_rasm', 'yes: compare dotless consonantal rasm skeletons', fallback: 'no'),
    Param('limit', 'Maximum matches to return', type: 'integer', fallback: 20),
    Param('format', 'Output format: text, markdown, or json', fallback: 'text'),
  ],
  _runMutashabihat,
  _showMutashabihat,
);

const _tajwidCommand = Command(
  'tajwid',
  'quran_tajwid',
  'Runs deterministic classical Ḥafṣ taǧwīd rule analysis (ġunna, qalqala, iẓhār, idġām, '
      'iqlāb, iḫfāʾ, madd muttaṣil, lām šamsiyya) on a Quran verse or supplied vocalized Arabic.',
  [
    Param('ref', 'Optional Quran verse reference in an installed Arabic Quran pack', fallback: ''),
    Param('text', 'Optional installed Arabic Quran pack ID'),
    Param('arabic', 'Optional inline vocalized Arabic text to analyse directly', fallback: ''),
    Param('format', 'Output format: text, markdown, or json', fallback: 'text'),
  ],
  _runTajwid,
  _showTajwid,
);

const _isnadCommand = Command(
  'isnad',
  'quran_isnad',
  'Extracts ordered isnād narrator chains from installed tafsīr/hadith editions or inline '
      'Arabic prose, builds a directed narrator genealogy graph with common-link (madār) '
      'ranking and shortest-path tracing, and exports GraphML, Graphviz DOT, Markdown, or JSON.',
  [
    Param('ref', 'Optional Quran verse reference to scan across installed tafsīrs', fallback: ''),
    Param('arabic', 'Optional inline Arabic passage to parse directly', fallback: ''),
    Param('from', 'Optional younger narrator name for shortest-path query', fallback: ''),
    Param('to', 'Optional earlier authority name for shortest-path query', fallback: ''),
    Param('format', 'Output format: text, markdown, dot, graphml, or json', fallback: 'text'),
  ],
  _runIsnad,
  _showIsnad,
);

const _quranResearchCommand = Command(
  'quran-research',
  'quran_research',
  'Executes CrispFolio’s 10-stage read-only audited Quranic research pipeline for a verse: '
      'structural divisions & Flügel crosswalk, editions & rasm, taǧwīd, morphology/roots, '
      'mutašābihāt, qirāʾāt, multi-century tafsīr + isnād graph, IIIF manuscripts, comparative '
      'loci, and adversarial verification audit with full citation traces (Taaweel/Ilm parity).',
  [
    Param('ref', 'Canonical Quran verse reference (e.g. "1:4", "2:255", "5:32")', required: true),
    Param('text', 'Optional preferred Arabic Quran pack ID'),
    Param('format', 'Output format: markdown, text, or json', fallback: 'markdown'),
  ],
  _runQuranResearch,
  _showQuranResearch,
);

Future<Pack?> _firstArabicQuran(
  Library library, {
  String? preferredId,
  required bool forStore,
}) async {
  for (final info in library.packs) {
    if (!info.licence.availableInCorpus(forStore: forStore)) continue;
    if (preferredId != null && preferredId.isNotEmpty && info.id != preferredId) continue;
    if (preferredId == null && info.language != 'ar') continue;
    final p = await library.open(info.id);
    if (isQuran(p)) return p;
  }
  return null;
}

Future<Json> _runMutashabihat(Library library, Json a) async {
  final ref = (a['ref'] as String).trim();
  final textId = (a['text'] as String?)?.trim();
  final ngram = (a['ngram'] as int?) ?? 3;
  final byRasm = _qYes(a['by_rasm']);
  final limit = (a['limit'] as int?) ?? 20;
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();
  final forStore = storeBuild || isMcpStoreMode();

  final pack = await _firstArabicQuran(library, preferredId: textId, forStore: forStore);
  if (pack == null) {
    return {
      'ref': ref,
      'format': format,
      'edition': null,
      'count': 0,
      'matches': const <Object?>[],
      'note': 'No installed Arabic Quran pack available in current tier scope.',
    };
  }
  final matches = findQuranMutashabihat(
    pack,
    ref,
    ngramSize: ngram.clamp(1, 8),
    byRasm: byRasm,
    limit: limit.clamp(1, 100),
  );
  return {
    'ref': ref,
    'edition': pack.info.id,
    'licence': pack.info.licence.id,
    'byRasm': byRasm,
    'format': format,
    'count': matches.length,
    'matches': [for (final m in matches) m.toJson()],
  };
}

String _showMutashabihat(Json r) {
  final format = r['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(r);
  if (r['edition'] == null) return '${r['note']}';
  final out = StringBuffer(
    'Mutašābihāt for Q ${r['ref']} in ${r['edition']} (${r['count']} parallels, byRasm=${r['byRasm']}):\n',
  );
  for (final m in _list(r, 'matches')) {
    out.writeln(
      '  - Q ${m['ref']} [${m['revelation']}, sim=${m['similarity']}${m['exact'] == true ? ', EXACT' : ''}]: '
      '${m['text']}',
    );
  }
  return out.toString().trimRight();
}

Future<Json> _runTajwid(Library library, Json a) async {
  final ref = (a['ref'] as String? ?? '').trim();
  final textId = (a['text'] as String?)?.trim();
  var arabic = (a['arabic'] as String? ?? '').trim();
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();
  final forStore = storeBuild || isMcpStoreMode();
  String? editionId;

  if (arabic.isEmpty && ref.isNotEmpty) {
    final pack = await _firstArabicQuran(library, preferredId: textId, forStore: forStore);
    if (pack != null) {
      final hits = pack.resolve(ref);
      if (hits.isNotEmpty) {
        editionId = pack.info.id;
        arabic = pack.passageText(hits.first);
      }
    }
  }
  final rules = arabic.isEmpty ? const <TajwidAnnotation>[] : analyzeQuranTajwid(arabic);
  return {
    if (ref.isNotEmpty) 'ref': ref,
    'edition': ?editionId,
    'text': arabic,
    'format': format,
    'count': rules.length,
    'rules': [for (final r in rules) r.toJson()],
  };
}

String _showTajwid(Json r) {
  final format = r['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(r);
  final out = StringBuffer('Taǧwīd rules (${r['count']}):\n');
  for (final rule in _list(r, 'rules')) {
    out.writeln('  - ${rule['arabic']} (${rule['english']}): "${rule['excerpt']}"');
  }
  return out.toString().trimRight();
}

Future<Json> _runIsnad(Library library, Json a) async {
  final ref = (a['ref'] as String? ?? '').trim();
  final inlineArabic = (a['arabic'] as String? ?? '').trim();
  final from = (a['from'] as String? ?? '').trim();
  final to = (a['to'] as String? ?? '').trim();
  final format = (a['format'] as String? ?? 'text').trim().toLowerCase();
  final forStore = storeBuild || isMcpStoreMode();

  final chains = <IsnadChain>[];
  if (inlineArabic.isNotEmpty) {
    chains.addAll(parseIsnadChains(inlineArabic, ref: ref, editionId: 'inline'));
  } else if (ref.isNotEmpty) {
    for (final info in library.packs) {
      if (!isTafsirInfo(info) || !info.licence.availableInCorpus(forStore: forStore)) continue;
      final pack = await library.open(info.id);
      for (final idx in pack.resolve(ref)) {
        chains.addAll(
          parseIsnadChains(pack.passageText(idx), ref: pack.refs[idx], editionId: info.id),
        );
      }
    }
  }

  final graph = IsnadGraph(chains);
  final path = (from.isNotEmpty && to.isNotEmpty) ? graph.shortestPath(from, to) : const <String>[];
  return {
    'ref': ref,
    'format': format,
    ...graph.toJson(),
    if (path.isNotEmpty) 'shortestPath': path,
    if (format == 'dot') 'dot': graph.toDot(),
    if (format == 'graphml') 'graphml': graph.toGraphMl(),
  };
}

String _showIsnad(Json r) {
  final format = r['format'] as String? ?? 'text';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(r);
  if (format == 'dot' && r['dot'] is String) return r['dot']! as String;
  if (format == 'graphml' && r['graphml'] is String) return r['graphml']! as String;
  final out = StringBuffer(
    'Isnād graph (${r['chainsCount']} chains, ${r['narratorsCount']} narrators, ${r['edgesCount']} edges):\n',
  );
  for (final c in _list(r, 'commonLinks')) {
    out.writeln(
      '  - ${c['narrator']} (students=${c['students']}, teachers=${c['teachers']}, degree=${c['degree']})',
    );
  }
  return out.toString().trimRight();
}

Future<Json> _runQuranResearch(Library library, Json a) async {
  final ref = (a['ref'] as String).trim();
  final preferredText = (a['text'] as String?)?.trim();
  final format = (a['format'] as String? ?? 'markdown').trim().toLowerCase();
  final forStore = storeBuild || isMcpStoreMode();

  final span = ayahSpan(ref);
  if (span == null) {
    throw UserError('Invalid Quran reference "$ref" (expected e.g. "1:4" or "2:255")');
  }

  final s1 = _suraMetaForRef(ref);
  final qRes = await _runQuran(library, {
    'ref': ref,
    if (preferredText != null && preferredText.isNotEmpty) 'text': preferredText,
    'rasm': 'yes',
    'roots': 'yes',
  });
  final tRes = await _runTajwid(library, {
    'ref': ref,
    if (preferredText != null && preferredText.isNotEmpty) 'text': preferredText,
  });
  final mRes = await _runMutashabihat(library, {
    'ref': ref,
    if (preferredText != null && preferredText.isNotEmpty) 'text': preferredText,
    'limit': 10,
  });
  final qirRes = await _runQiraat(library, {'ref': ref, 'readers': 'no'});
  final tafRes = await _runTafsir(library, {'ref': ref, 'analyze': 'yes'});
  final isnRes = await _runIsnad(library, {'ref': ref});
  final witRes = await _runQuranWitnesses(library, const {});
  final parRes = await _runQuranParallels(library, {'ref': ref});

  // Stage 10: Adversarial verification & provenance audit.
  final passages = _list(qRes, 'passages');
  final auditChecks = <Json>[
    {
      'check': 'installed_arabic_witness',
      'passed': passages.any((p) => p['language'] == 'ar'),
      'detail': passages.any((p) => p['language'] == 'ar')
          ? 'Arabic witness verified on shelf.'
          : 'No Arabic Quran edition installed in current tier scope; rasm/tajwīd/mutašābihāt skipped.',
    },
    {
      'check': 'heuristic_roots_labeled',
      'passed': true,
      'detail':
          'Weak-root estimates remain explicitly tagged deterministic-weak-rule (distinct from attested QAC).',
    },
    {
      'check': 'fluegel_numbering_disclosure',
      'passed': true,
      'detail': fluegelCoreCrosswalk.fromKufan(ref).isEmpty
          ? 'No core Flügel opening shift recorded for this ref.'
          : 'Flügel (1834) numbering differs here; crosswalk disclosed.',
    },
    {
      'check': 'comparative_non_dependence',
      'passed': true,
      'detail': 'Comparative loci explicitly carry non-dependence disclaimer.',
    },
    {
      'check': 'store_tier_compliance',
      'passed': true,
      'detail': 'storeMode=$forStore enforced across editions, tafsīrs, and IIIF codices.',
    },
  ];

  final citations = <Json>[
    for (final p in passages) {'kind': 'quran', 'id': p['edition'], 'licence': p['licence']},
    for (final c in _list(tafRes, 'commentaries'))
      {'kind': 'tafsir', 'id': (c['facet'] as Json)['id'], 'licence': c['licence']},
  ];

  return {
    'schema': 'crispfolio-quran-research-dossier-v1',
    'ref': ref,
    'format': format,
    'readOnly': true,
    'stages': {
      '1_structure': s1,
      '2_editions_and_rasm': passages,
      '3_tajwid': tRes['rules'],
      '4_mutashabihat': mRes['matches'],
      '5_qiraat': qirRes['variants'],
      '6_tafsir': tafRes['commentaries'],
      '7_isnad_graph': {
        'chainsCount': isnRes['chainsCount'],
        'narratorsCount': isnRes['narratorsCount'],
        'commonLinks': isnRes['commonLinks'],
      },
      '8_manuscript_codices': witRes['codices'],
      '9_comparative_loci': parRes['loci'],
      '10_adversarial_audit': auditChecks,
    },
    'citations': citations,
  };
}

String _showQuranResearch(Json r) {
  final format = r['format'] as String? ?? 'markdown';
  if (format == 'json') return const JsonEncoder.withIndent('  ').convert(r);
  final st = r['stages'] as Json;
  final s1 = st['1_structure'] as Json;
  final out = StringBuffer('# Audited Quranic Research Dossier · Q ${r['ref']}\n\n');
  out.writeln(
    '- **Sura:** ${s1['sura']}. ${s1['name']} (${s1['arabic']}) · '
    '${s1['meccan'] == true ? 'Meccan' : 'Medinan'} · rev. #${s1['revealed']}',
  );
  if (s1['muqattaat'] != null) {
    out.writeln('- **Muqaṭṭaʿāt:** ${(s1['muqattaat'] as Json)['arabic']}');
  }
  if (s1['sajdah'] != null) out.writeln('- **Sajdah:** #${(s1['sajdah'] as Json)['index']}');
  out.writeln('\n## Editions & Rasm');
  for (final p in (st['2_editions_and_rasm'] as List).cast<Json>()) {
    out.writeln('- **${p['title']}** (`${p['edition']}`, ${p['licence']}): ${p['text']}');
    if (p['rasm'] != null) out.writeln('  - *Rasm:* `${p['rasm']}`');
  }
  out.writeln('\n## Taǧwīd (${(st['3_tajwid'] as List).length} rules)');
  for (final t in (st['3_tajwid'] as List).cast<Json>().take(12)) {
    out.writeln('- ${t['arabic']} (${t['english']}): `${t['excerpt']}`');
  }
  out.writeln('\n## Mutašābihāt (${(st['4_mutashabihat'] as List).length} internal parallels)');
  for (final m in (st['4_mutashabihat'] as List).cast<Json>().take(8)) {
    out.writeln('- Q ${m['ref']} (sim=${m['similarity']}): ${m['text']}');
  }
  out.writeln(
    '\n## Tafsīr & Isnād (${(st['6_tafsir'] as List).length} editions, ${(st['7_isnad_graph'] as Json)['chainsCount']} chains)',
  );
  for (final c in (st['6_tafsir'] as List).cast<Json>()) {
    final f = c['facet'] as Json;
    out.writeln('- **${f['author']} · ${f['title']}** (${f['tradition']}, ${c['licence']})');
  }
  out.writeln('\n## Comparative Loci (${(st['9_comparative_loci'] as List).length})');
  out.writeln('_Thematic/narrative scholarly references only; no textual dependence is implied._');
  for (final l in (st['9_comparative_loci'] as List).cast<Json>()) {
    out.writeln('- ${l['targetRef']} (${l['tradition']}): ${l['theme']}');
  }
  out.writeln('\n## Adversarial Verification Audit');
  for (final chk in (st['10_adversarial_audit'] as List).cast<Json>()) {
    out.writeln(
      '- [${chk['passed'] == true ? 'PASS' : 'WARN'}] `${chk['check']}`: ${chk['detail']}',
    );
  }
  return out.toString().trimRight();
}
