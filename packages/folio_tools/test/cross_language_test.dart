import 'dart:convert';
import 'dart:typed_data';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show catalogue;
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

MeaningIndex fixture(
  String lang, {
  String model = finishedModel,
  bool partial = false,
  bool swap = false,
  int width = 2,
}) {
  final b = PackBuilder(
    PackInfo(
      id: lang,
      title: lang,
      language: lang,
      licence: Licence.parse('CC0-1.0'),
      source: 'test',
      attribution: 'test',
    ),
  );
  for (final ref in ['a', 'b', 'c']) {
    b.passage(ref);
    for (final word in ['one', 'two', 'three', 'four', 'five']) {
      b.token(word);
    }
  }
  final index = MeaningIndex(Pack.open(b.build()), model);
  for (final n in (swap ? [1, 0, 2] : [0, 1, 2]).take(partial ? 2 : 3)) {
    final v = Float32List(width);
    v[0] = [1.0, 0.0, -1.0][n];
    v[1] = n == 1 ? 1 : 0;
    index.add(v);
  }
  return index;
}

MeaningIndex quotationTarget(
  String first,
  String second, {
  String language = 'en',
  String anchor = 'scarlet thread binds the gate',
  String continuation = 'orchards blossom under blue skies',
  bool sectionBreak = false,
}) {
  final b = PackBuilder(
    PackInfo(
      id: 'target',
      title: 'Target',
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
    ),
  );
  for (final (i, text) in [
    anchor,
    first,
    second,
    continuation,
    'winter winds and summer rain',
    'build a shelter from stones',
  ].indexed) {
    b.passage(sectionBreak && i >= 3 ? 'other.$i' : 'p$i');
    for (final word in text.split(' ')) {
      b.token(word);
    }
  }
  final index = MeaningIndex(Pack.open(b.build()), finishedModel);
  for (final v in <List<double>>[
    [1, 0],
    [1, 1],
    [1, 1],
    [-1, 0],
    [-1, -1],
    [-1, -1],
  ]) {
    index.add(Float32List.fromList(v));
  }
  return index;
}

void main() {
  test('merged quotations need both the neighbour and a distinct anchor concept', () {
    final q = fixture('fr');
    for (final (second, winner) in [
      ('trust the children given shelter', 2),
      ('watch the children given shelter', 1),
      ('trust the children at shelter', 1),
    ]) {
      final target = quotationTarget(
        'children given shelter today',
        second,
        anchor: 'wait beside the scarlet gate',
      );
      final hits = q.crossLanguageRankings(0, target);
      expect(hits.counterpart, 0);
      expect(hits.related.first.passage, winner, reason: second);
      expect(hits.related.first.score, hits.related[1].score);
    }
  });

  test('a reporting cue breaks a tie only with independent quotation evidence', () {
    final q = fixture('fr');
    for (final (phrase, expected) in [('scarlet thread binds', 2), ('scarlet alone appears', 1)]) {
      final target = quotationTarget('today they repeat $phrase', 'written they repeat $phrase');
      final hits = q.crossLanguageRankings(0, target);
      expect(hits.counterpart, 0);
      expect(hits.related.first.passage, expected, reason: phrase);
      expect(hits.related.first.score, hits.related[1].score);
    }
  });

  test('a phrase across a break needs ordered words in the same section', () {
    final q = fixture('fr');
    for (final (continuation, sectionBreak, expected) in [
      ('binds the gate', false, 2),
      ('gate before binds', false, 1),
      ('binds the gate', true, 1),
    ]) {
      final target = quotationTarget(
        'today scarlet thread',
        'today scarlet thread',
        continuation: continuation,
        sectionBreak: sectionBreak,
      );
      final ranks = q.crossLanguageRankings(0, target);
      expect(ranks.counterpart, 0);
      expect(ranks.related.first.passage, expected, reason: '$continuation / $sectionBreak');
      expect(ranks.related.first.score, ranks.related[1].score);
    }
  });

  test('outer context keeps a sustained quotation available as a related hit', () {
    MeaningIndex make(String lang, List<int> axes) {
      final b = PackBuilder(
        PackInfo(
          id: lang,
          title: lang,
          language: lang,
          licence: Licence.parse('CC0-1.0'),
          attribution: 'test',
          source: 'test',
        ),
      );
      for (final (i, axis) in axes.indexed) {
        b.passage('p$i');
        for (final word in ['long', 'shared', 'phrase', 'number$axis']) {
          b.token(word);
        }
      }
      final index = MeaningIndex(Pack.open(b.build()), finishedModel);
      for (final axis in axes) {
        index.add(Float32List(7)..[axis] = 1);
      }
      return index;
    }

    // Both centres and immediate neighbours are identical. Only the second
    // occurrence preserves the wider surroundings of the source.
    final src = make('en', [0, 1, 2, 3, 4, 5, 6]);
    final tgt = make('fr', [6, 1, 2, 3, 4, 5, 0, 0, 1, 2, 3, 4, 5, 6]);
    final ranks = src.crossLanguageRankings(3, tgt);
    expect(ranks.counterpart, 10);
    expect(ranks.related.map((h) => h.passage), contains(3));
    expect(ranks.related.map((h) => h.passage), isNot(contains(10)));
  });

  test('Spanish reporting language needs corroborating wording', () {
    final q = fixture('fr');
    for (final (phrase, expected) in [('scarlet thread binds', 2), ('scarlet alone appears', 1)]) {
      final target = quotationTarget(
        'hoy repiten $phrase',
        'escrito repiten $phrase',
        language: 'es',
      );
      final hits = q.crossLanguageRankings(0, target);
      expect(hits.related.first.passage, expected, reason: phrase);
      expect(hits.related.first.score, hits.related[1].score);
    }
  });

  final source = fixture('en');
  test('context can reorder neighbours without changing their raw scores', () {
    MeaningIndex make(String lang, List<List<double>> vectors) {
      final b = PackBuilder(
        PackInfo(
          id: lang,
          title: lang,
          language: lang,
          licence: Licence.parse('CC0-1.0'),
          source: 'test',
          attribution: 'test',
        ),
      );
      for (final (i, word) in [
        'forest',
        'harbour',
        'desert',
        'river',
        'winter',
        'summer',
      ].indexed) {
        b.passage('p$i');
        for (var n = 0; n < 5; n++) {
          b.token(word);
        }
      }
      final index = MeaningIndex(Pack.open(b.build()), finishedModel);
      for (final v in vectors) {
        index.add(Float32List.fromList(v));
      }
      return index;
    }

    final a = make('en', [
      [1, 0],
      [0, 1],
      [-1, 0],
      [0, -1],
      [1, 1],
      [-1, -1],
    ]);
    final b = make('de', [
      [1, 0],
      [0, -1],
      [1, 0.1],
      [0, 1],
      [-1, 0],
      [-1, -0.1],
    ]);
    final ranks = a.crossLanguageRankings(0, b, limit: 2);
    expect(ranks.semantic.first.passage, 0);
    expect(ranks.contextual.first.passage, 2);
    expect(ranks.counterpart, 2);
    expect(ranks.related, isNotEmpty);
    expect(ranks.related.map((h) => h.passage), isNot(contains(2)));
    expect(ranks.related.length, lessThanOrEqualTo(2));
    expect(ranks.related.map((h) => h.passage).toSet().length, ranks.related.length);
    expect(a.crossLanguageRankings(0, b, minimum: 1.1).related, isEmpty);
    expect(ranks.contextual.first.score, ranks.semantic.last.score);
    expect(a.crossLanguageRankings(0, b, minimum: 1.1).contextual, isEmpty);
    expect(a.crossLanguageRankings(0, b, limit: 0).semantic, isEmpty);
    expect(a.crossLanguageRankings(0, fixture('fr', partial: true)).contextual, isEmpty);
  });
  test('scores the passage vector even when reference labels disagree', () {
    final target = fixture('fr', swap: true);
    expect(source.crossLanguageHits(0, target).single.passage, 1);
    expect(source.crossLanguageHits(0, target, minimum: 1.1), isEmpty);
  });
  test('skips partial, incompatible or same-language indexes', () {
    for (final target in [
      fixture('en'),
      fixture('de', model: 'meaning-large'),
      fixture('fr', partial: true),
      fixture('la', width: 3),
    ]) {
      expect(source.crossLanguageHits(0, target), isEmpty);
    }
  });

  test('gates counterpart removal when neighbours do not align (non-parallel corpora)', () {
    MeaningIndex build(String lang, List<(String, List<double>)> items) {
      final b = PackBuilder(
        PackInfo(
          id: lang,
          title: lang,
          language: lang,
          licence: Licence.parse('CC0-1.0'),
          source: 'test',
          attribution: 'test',
        ),
      );
      for (final (i, (text, _)) in items.indexed) {
        b.passage('p$i');
        for (final w in text.split(' ')) {
          b.token(w);
        }
      }
      final idx = MeaningIndex(Pack.open(b.build()), finishedModel);
      for (final (_, v) in items) {
        idx.add(Float32List.fromList(v));
      }
      return idx;
    }

    // Balanced 4D vectors (zero mean on both sides) so ot[0], ot[2] are truly
    // orthogonal to nt's neighbours around nt[2].
    final ot = build('he', [
      ('shabbat qodesh yom shevii', [0, 1, 0, 0]),
      ('kabed avicha veet imecha', [1, 0, 0, 0]),
      ('lo tirtzach lo tinaf', [0, 0, 1, 0]),
      ('lo tignov lo taaneh', [0, -1, 0, 0]),
      ('lo tachmod beit reecha', [-1, 0, 0, 0]),
      ('shema yisrael adonai', [0, 0, -1, 0]),
    ]);
    // Target NT-only corpus: passage 2 matches passage 1 ([1,0,0,0]),
    // while its neighbours point along orthogonal / opposite axes so alignment
    // support is zero.
    final nt = build('grc', [
      ('logos theou kai zoe', [0, -1, 0, 0]),
      ('pistis elpis agape meizon', [0, 0, 0, 1]),
      ('tima ton patera sou kai ten metera', [1, 0, 0, 0]),
      ('eirene kai charis umin', [0, 0, 0, -1]),
      ('doxa en upsistois theo', [0, 0, -1, 0]),
      ('charis kai aletheia', [-1, 1, 1, 0]),
    ]);

    final ranks = ot.crossLanguageRankings(1, nt, limit: 3);
    expect(ranks.counterpart, isNull);
    expect(ranks.related.first.passage, 2);
  });

  test('IDF asymmetric containment and light stemming rescue embedded inflected quotes', () {
    Pack makePack(String lang, List<String> passages) {
      final b = PackBuilder(
        PackInfo(
          id: lang,
          title: lang,
          language: lang,
          licence: Licence.parse('CC0-1.0'),
          source: 'test',
          attribution: 'test',
        ),
      );
      for (final (i, text) in passages.indexed) {
        b.passage('p$i');
        for (final w in text.split(' ')) {
          b.token(w);
        }
      }
      return Pack.open(b.build());
    }

    // 620 filler passages so the embedded quote falls outside top-300 semantic
    // candidates and must be rescued by target-language lexical recall + stemming.
    final enPassages = <String>[
      'Context before the law of the ox.',
      'Thou shalt not muzzle the ox that treadeth the corn.',
      'Context after the law of the ox.',
      for (var i = 0; i < 6; i++) 'General praise and judgment verse number $i.',
    ];
    final dePassages = <String>[
      'Kontext vor dem Gesetz vom Ochsen.',
      'Du sollst dem Ochsen nicht das Maul verbinden wenn er drischt.',
      'Kontext nach dem Gesetz vom Ochsen.',
      // Boilerplate decoy sharing many stopwords / common words with high semantic similarity
      'Aber der Herr sprach nicht euch wird ihnen denn auch werden wenn sein soll.',
      for (var i = 0; i < 620; i++)
        'Allgemeines Wort ueber Himmel Erde Koenig Volk und Gesetz Vers $i.',
      // Passage 624: long NT-style verse with inflected German forms (Ochse, Maul, verbindet, drischt)
      'Denn im Gesetz Moses steht geschrieben und wir fragen ernstlich ob Gott sich um den Ochse kuemmert oder das Maul verbindet waehrend er drischt fuer unsere Belehrung.',
    ];

    final src = MeaningIndex(makePack('en', enPassages), finishedModel);
    final tgt = MeaningIndex(makePack('de', dePassages), finishedModel);

    // 4-dim vectors: dim 0 = query/anchor axis, dim 1 = prev context, dim 2 = next context, dim 3 = filler
    src.add(Float32List.fromList([0, 1, 0, 0]));
    src.add(Float32List.fromList([1, 0, 0, 0]));
    src.add(Float32List.fromList([0, 0, 1, 0]));
    for (var i = 0; i < 6; i++) {
      src.add(Float32List.fromList([i.isEven ? -0.5 : 0.0, 0, 0, i.isEven ? 0.86 : -1.0]));
    }

    tgt.add(Float32List.fromList([0, 1, 0, 0])); // 0: prev context
    tgt.add(Float32List.fromList([1, 0, 0, 0])); // 1: confirmed counterpart
    tgt.add(Float32List.fromList([0, 0, 1, 0])); // 2: next context
    tgt.add(Float32List.fromList([0.85, 0, 0, 0.52])); // 3: boilerplate decoy
    for (var i = 0; i < 620; i++) {
      // 310 fillers above 624 + 310 opposite fillers keep corpus mean near zero!
      final x = i < 310 ? 0.55 - i * 0.0005 : -(0.55 - (i - 310) * 0.0005);
      final w = i.isEven ? 0.83 : -0.83;
      tgt.add(Float32List.fromList([x, 0, 0, w]));
    }
    // Passage 624: diluted vector (rank ~312 semantically, still positive cosine)
    tgt.add(Float32List.fromList([0.32, 0, 0, 0.94]));

    final ranks = src.crossLanguageRankings(1, tgt, limit: 5);
    expect(src.crossLanguageHits(1, tgt, limit: 300).map((h) => h.passage), isNot(contains(624)));
    final deep = src.crossLanguageRankings(1, tgt, limit: 300);
    expect(ranks.related.map((h) => h.passage), deep.related.take(5).map((h) => h.passage));
    expect(ranks.counterpart, 1);
    expect(ranks.related.map((h) => h.passage), contains(624));
    expect(ranks.related.map((h) => h.passage), isNot(contains(1)));
  });

  test('suppresses contiguous split-verse spillover in aligned editions', () {
    final bSrc = PackBuilder(
      PackInfo(
        id: 'en-split',
        title: 'en-split',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        source: 'test',
        attribution: 'test',
      ),
    );
    final bTgt = PackBuilder(
      PackInfo(
        id: 'de-split',
        title: 'de-split',
        language: 'de',
        licence: Licence.parse('CC0-1.0'),
        source: 'test',
        attribution: 'test',
      ),
    );
    for (var i = 0; i < 25; i++) {
      bSrc.passage('s$i');
      bTgt.passage('t$i');
      for (final w in ['alpha', 'beta', 'gamma', 'delta', 'item$i']) {
        bSrc.token(w);
        bTgt.token(w);
      }
    }
    final src = MeaningIndex(Pack.open(bSrc.build()), finishedModel);
    final tgt = MeaningIndex(Pack.open(bTgt.build()), finishedModel);

    for (var i = 0; i < 25; i++) {
      final v = switch (i) {
        9 => [0.0, 1.0, 0.0, 0.0],
        10 => [1.0, 0.0, 0.0, 0.0],
        11 => [0.0, 0.0, 1.0, 0.0],
        _ => [0.0, 0.0, 0.0, 1.0],
      };
      src.add(Float32List.fromList(v));
    }
    for (var i = 0; i < 25; i++) {
      final v = switch (i) {
        9 => [0.0, 1.0, 0.0, 0.0],
        10 => [1.0, 0.0, 0.0, 0.0], // anchor
        11 => [0.96, 0.0, 0.1, 0.0], // contiguous split-verse spillover
        12 => [0.0, 0.0, 1.0, 0.0], // next context shifted by +1
        20 => [0.90, 0.0, 0.0, 0.43], // true distant parallel
        _ => [0.0, 0.0, 0.0, 1.0],
      };
      tgt.add(Float32List.fromList(v));
    }

    final ranks = src.crossLanguageRankings(10, tgt, limit: 3);
    expect(ranks.counterpart, 10);
    expect(ranks.related.map((h) => h.passage), isNot(contains(10)));
    expect(ranks.related.map((h) => h.passage), isNot(contains(11)));
    expect(ranks.related.first.passage, 20);
  });

  test('fuses rare Semitic cognates on non-parallel Arabic <-> Syriac corpora', () {
    MeaningIndex build(String lang, List<(String, List<double>)> items) {
      final b = PackBuilder(
        PackInfo(
          id: lang,
          title: lang,
          language: lang,
          licence: Licence.parse('CC0-1.0'),
          source: 'test',
          attribution: 'test',
        ),
      );
      for (final (i, (text, _)) in items.indexed) {
        b.passage('p$i');
        for (final w in text.split(' ')) {
          b.token(w);
        }
      }
      final idx = MeaningIndex(Pack.open(b.build()), finishedModel);
      for (final (_, v) in items) {
        idx.add(Float32List.fromList(v));
      }
      return idx;
    }

    // Balanced zero-mean 4D vectors so neighbours do not align (counterpart == null).
    final ar = build('ar', [
      ('كلام عادي قبل النص الاول', [0, 1, 0, 0]),
      ('القرآن والفرقان والصلاة والزكاة والملكوت', [1, 0, 0, 0]),
      ('كلام عادي بعد النص الثاني', [0, 0, 1, 0]),
      ('سياق اخر مختلف تماما هنا', [0, -1, 0, 0]),
      ('موضوع بعيد جدا عن القصة', [-1, 0, 0, 0]),
      ('نص ختامي محايد جدا الان', [0, 0, -1, 0]),
    ]);
    final syr = build('syr', [
      ('ܡܠܬܐ ܩܕܡܝܬܐ ܕܟܬܒܐ ܗܢܐ ܛܒܐ', [0, -1, 0, 0]),
      // Generic monotheistic boilerplate decoy with slightly higher raw cosine
      ('ܐܠܗܐ ܡܪܝܐ ܕܫܡܝܐ ܘܕܐܪܥܐ ܒܟܠ', [0.95, 0, 0, 0.31]),
      // True rare liturgical cognate parallel with slightly lower raw cosine
      ('ܩܪܝܢܐ ܘܦܘܪܩܢܐ ܘܨܠܘܬܐ ܘܙܟܘܬܐ ܘܡܠܟܘܬܐ', [0.85, 0, 0, -0.52]),
      ('ܡܠܬܐ ܐܚܪܬܐ ܕܠܐ ܕܡܝܐ ܠܗܕܐ', [0, 0, -1, 0]),
      ('ܢܘܗܪܐ ܘܚܫܘܟܐ ܒܟܠܗ ܥܠܡܐ ܗܢܐ', [-1, 0, 0, 0]),
      ('ܫܘܠܡܐ ܕܡܐܡܪܐ ܗܢܐ ܩܕܡܝܐ ܟܠܗ', [-0.80, 1, 1, 0.21]),
    ]);

    final ranks = ar.crossLanguageRankings(1, syr, limit: 3);
    expect(ranks.counterpart, isNull);
    expect(ranks.semantic.first.passage, 1);
    expect(ranks.related.first.passage, 2);
  });

  test('meaning-semitic model is registered, store-safe, pinned, and multilingual', () {
    final model = meaningModel('meaning-semitic');
    expect(model.licence, 'MIT');
    expect(model.storeSafe, isTrue);
    expect(model.languages, isEmpty);
    expect(model.sha256, 'bfa197a0020aad4284ce3492df0e9783672e2aa1be9f764d0e2961390a840f94');
    expect(model.address, contains('f9e7e423e1ca0d334b0a0d8a18fc4cab081417c5'));
    final src = fixture('en', model: 'meaning-semitic');
    final tgt = fixture('fr', model: 'meaning-semitic', swap: true);
    expect(src.crossLanguageHits(0, tgt).single.passage, 1);
  });

  test(
    'CLI and MCP related-passages command supports modes, gating, and JSON/text output',
    () async {
      final enPack = _makePack('en-src', 'en', const [
        'True light shines in darkness always.',
        'A long road leads through the forest.',
        'Living water flows from the spring.',
        'A high mountain stands above the valley.',
        'Sacred fire burns upon the altar.',
        'Quiet evening falls over the sea.',
      ]);
      final deAligned = _makePack('de-aligned', 'de', const [
        'Wahres Licht leuchtet in der Finsternis hell.',
        'Schatten fallen ueber das tiefe Meer.',
        'Wahres Licht leuchtet in der Finsternis immer.',
        'Ein langer Weg fuehrt durch den Wald.',
        'Lebendiges Wasser fliesst aus der Quelle.',
        'Stiller Abend kommt ueber das Meer.',
      ]);
      final frUnaligned = _makePack('fr-unaligned', 'fr', const [
        'Eau froide dans une vallee sombre.',
        'La vraie lumiere brille dans les tenebres.',
        'Une haute montagne domine le nord.',
        'Un feu ardent brule sur le vieil autel.',
        'Le vent d hiver souffle sur la mer.',
        'Les nuages passent au dessus des collines.',
      ]);

      Uint8List buildDir(Pack p, List<List<double>> vecs) {
        final idx = MeaningIndex(p, finishedModel);
        for (final v in vecs) {
          idx.add(Float32List.fromList(v));
        }
        return idx.bytes;
      }

      final lib = _MemoryMeaningLibrary(
        [enPack, deAligned, frUnaligned],
        {
          ('en-src', finishedModel): buildDir(enPack, const [
            [1, 0, 0, 0],
            [0, 1, 0, 0],
            [0, 0, 1, 0],
            [0, 0, 0, 1],
            [-1, 0, 0, 0],
            [0, -1, 0, 0],
          ]),
          ('de-aligned', finishedModel): buildDir(deAligned, const [
            [1, 0, 0, 0],
            [0, 0, 0, -1],
            [1, 0.05, 0, 0],
            [0, 1, 0, 0],
            [0, 0, 1, 0],
            [-1, -1, 0, 0],
          ]),
          ('fr-unaligned', finishedModel): buildDir(frUnaligned, const [
            [0, 0, 0, -1],
            [1, 0, 0, 0],
            [0, 0, -1, 0],
            [-1, 0, 0, 0],
            [0, -1, 0, 0],
            [0, 1, 1, 1],
          ]),
        },
      );

      final cmd = commands.firstWhere((c) => c.name == 'related-passages');
      final res = await cmd(lib, {'text': 'en-src', 'ref': 'p0', 'mode': 'all', 'limit': 3});
      final results = (res['results']! as List).cast<Json>();
      expect(results.length, 2);

      final deRes = results.firstWhere((r) => (r['target']! as Json)['id'] == 'de-aligned');
      expect(deRes['counterpartConfirmed'], isTrue);
      expect(deRes['counterpart'], 'p2');
      final deRelatedRefs = [for (final h in (deRes['related']! as List).cast<Json>()) h['ref']];
      expect(deRelatedRefs, isNot(contains('p2')));
      expect(deRelatedRefs, contains('p0'));

      final frRes = results.firstWhere((r) => (r['target']! as Json)['id'] == 'fr-unaligned');
      expect(frRes['counterpartConfirmed'], isFalse);
      expect(frRes['counterpart'], isNull);
      final frRelatedRefs = [for (final h in (frRes['related']! as List).cast<Json>()) h['ref']];
      expect(frRelatedRefs.first, 'p1');

      // Text formatting and MCP tool invocation
      final formatted = cmd.show(res);
      expect(formatted, contains('via p2'));
      expect(formatted, contains('no aligned counterpart'));

      final mcp = McpServer(lib);
      final raw = await mcp.handle(
        jsonEncode({
          'jsonrpc': '2.0',
          'id': 1,
          'method': 'tools/call',
          'params': {
            'name': 'related_passages',
            'arguments': {'text': 'en-src', 'ref': 'p0', 'mode': 'related'},
          },
        }),
      );
      final decoded = jsonDecode(raw!) as Map<String, Object?>;
      final structured = (decoded['result']! as Map)['structuredContent']! as Map;
      expect((structured['results']! as List).length, 2);
    },
  );

  test('finishedMeaning and beginMeaning support precomputed meaning-semitic indexes', () async {
    expect(finishedSemiticMeanings, hasLength(27));
    expect(finishedMeaning('lxx-swete', finishedSemiticModel), isNull);
    final licences = {for (final entry in catalogue) entry.info().id: entry.info().licence};
    for (final id in finishedSemiticMeanings.keys) {
      expect(licences[id]?.storeSafe, isTrue, reason: id);
    }
    expect(
      finishedMeaning('pickthall', finishedSemiticModel).toString(),
      contains('meaning-semitic/pickthall.meaning-semitic'),
    );
    expect(finishedMeaning('syriac-narsai-jonah', finishedSemiticModel), isNotNull);
    expect(finishedMeaning('kjv', finishedSemiticModel), isNotNull);
    expect(finishedMeaning('pickthall'), isNull);
    expect(finishedMeaningMegabytes('pickthall', finishedSemiticModel), 5);
    expect(finishedMeaningMegabytes('kjv', finishedModel), 14);
    expect(finishedMeaningMegabytes('kjv', finishedSemiticModel), 28);

    final pack = _makePack('pickthall', 'en', [
      'And lo Jonah verily was of those sent to warn',
      'And the fish swallowed him while he was blameworthy',
    ]);
    final built = MeaningIndex(pack, finishedSemiticModel)
      ..add(Float32List.fromList([1, 0, 0, 0]))
      ..add(Float32List.fromList([0, 1, 0, 0]));
    final hosted = await built.finished();
    final lib = _MemoryMeaningLibrary(
      [pack],
      {},
      hosted: {finishedMeaning('pickthall', finishedSemiticModel)!: hosted},
    );
    final fetched = await beginMeaning(lib, pack, model: finishedSemiticModel);
    expect(fetched, isNotNull);
    expect(fetched!.complete, isTrue);
    expect(fetched.model, finishedSemiticModel);
    expect(fetched.stated, await fetched.digest());
    expect(await lib.readDirections('pickthall', finishedSemiticModel), isNotNull);
  });

  test('crossLanguageRankings supports cross-work same-language and contextWindow', () {
    // Same-language different works (e.g. English Quran <-> KJV) with enough
    // orthogonal topics that mean-centering preserves topic similarity.
    final quran = _makePack('pickthall', 'en', [
      'And lo Jonah verily was of those sent to warn',
      'When he fled unto the laden ship and cast lots',
      'And the great fish swallowed him while he was blameworthy',
      'Blessed be the mountains and valleys of the eastern desert',
      'The merchant weighed silver coins in the evening market',
    ]);
    final bible = _makePack('kjv', 'en', [
      'In the beginning God created the heaven and the earth',
      'Now the Lord had prepared a great fish to swallow up Jonah',
      'And the people sang hymns of praise and mercy forever',
      'The cedar trees of Lebanon stood tall beside the river',
      'Keep the lamps burning brightly inside the courtyard gate',
    ]);
    final src = MeaningIndex(quran, finishedSemiticModel)
      ..add(Float32List.fromList([0.2, 0.9, 0.2, 0.0, 0.0, 0.0]))
      ..add(Float32List.fromList([0.1, 0.4, 0.9, 0.0, 0.0, 0.0]))
      ..add(Float32List.fromList([0.0, 0.1, 0.99, 0.0, 0.0, 0.0]))
      ..add(Float32List.fromList([0.0, 0.0, 0.0, 1.0, 0.0, 0.0]))
      ..add(Float32List.fromList([0.0, 0.0, 0.0, 0.0, 1.0, 0.0]));
    final tgt = MeaningIndex(bible, finishedSemiticModel)
      ..add(Float32List.fromList([1.0, 0.0, 0.0, 0.0, 0.0, 0.0]))
      ..add(Float32List.fromList([0.0, 0.4, 0.92, 0.0, 0.0, 0.0]))
      ..add(Float32List.fromList([0.0, 0.0, 0.0, 1.0, 0.0, 0.0]))
      ..add(Float32List.fromList([0.0, 0.0, 0.0, 0.0, 1.0, 0.0]))
      ..add(Float32List.fromList([0.0, 0.0, 0.0, 0.0, 0.0, 1.0]));

    // Default strict cross-language rejects same language.
    expect(src.crossLanguageRankings(0, tgt).related, isEmpty);
    // Explicit allowSameLanguage + contextWindow=2 blends pericope context and
    // fuses lexical containment without dropping #1 on non-parallel corpora.
    final ranked = src.crossLanguageRankings(0, tgt, allowSameLanguage: true, contextWindow: 2);
    expect(ranked.counterpart, isNull);
    expect(ranked.related, isNotEmpty);
    expect(ranked.related.first.passage, 1);
  });
}

Pack _makePack(String id, String lang, List<String> texts) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: lang,
      licence: Licence.parse('CC0-1.0'),
      source: 'test',
      attribution: 'test',
    ),
  );
  for (final (i, t) in texts.indexed) {
    b.passage('p$i');
    for (final w in t.split(' ')) {
      b.token(w);
    }
  }
  return Pack.open(b.build());
}

class _MemoryMeaningLibrary implements MeaningLibrary {
  _MemoryMeaningLibrary(List<Pack> list, this._directions, {Map<Uri, Uint8List>? hosted})
    : _packs = {for (final p in list) p.info.id: p},
      _hosted = hosted ?? const {};

  final Map<String, Pack> _packs;
  final Map<(String, String), Uint8List> _directions;
  final Map<Uri, Uint8List> _hosted;

  @override
  List<PackInfo> get packs => [for (final p in _packs.values) p.info];

  @override
  Future<Pack> open(String id) async => _packs[id] ?? (throw UserError('No pack named "$id"'));

  @override
  Set<String> get installedModels => const {finishedModel};

  @override
  Future<Encoder> encoder(MeaningSearchModel model) =>
      throw UnimplementedError('Not needed when directions are prebuilt');

  @override
  Future<Uint8List?> readDirections(String text, String model) async => _directions[(text, model)];

  @override
  Future<void> writeDirections(String text, String model, Uint8List bytes) async {
    _directions[(text, model)] = bytes;
  }

  @override
  Future<Uint8List?> finishedDirections(Uri address) async => _hosted[address];
}
