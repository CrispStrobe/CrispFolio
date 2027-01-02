import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _analysedGreek() {
  final b = PackBuilder(
    PackInfo(
      id: 'gnt-study',
      title: 'GNT Study',
      language: 'grc',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
      references: 'bible',
    ),
  );
  b.passage('JHN.1.1');
  b.token(
    'λόγος',
    after: ' ',
    layers: {'lemma': 'λόγος', 'strong': 'G3056', 'pos': 'NOUN', 'morph': 'Case=Nom|Number=Sing'},
  );
  b.token(
    'ἦν',
    after: ' ',
    layers: {
      'lemma': 'εἰμί',
      'strong': 'G1510',
      'pos': 'VERB',
      'morph': 'Tense=Imp|Mood=Ind|Voice=Act|Person=3|Number=Sing',
    },
  );
  b.passage('JHN.1.14');
  b.token(
    'λόγος',
    after: ' ',
    layers: {'lemma': 'λόγος', 'strong': 'G3056', 'pos': 'NOUN', 'morph': 'Case=Nom|Number=Sing'},
  );
  b.passage('ROM.9.6');
  b.token(
    'λόγον',
    after: ' ',
    layers: {'lemma': 'λόγος', 'strong': 'G3056', 'pos': 'NOUN', 'morph': 'Case=Acc|Number=Sing'},
  );
  b.token(
    'λόγων',
    after: '.',
    layers: {'lemma': 'λόγος', 'strong': 'G3056', 'pos': 'NOUN', 'morph': 'Case=Gen|Number=Plur'},
  );
  return Pack.open(b.build());
}

void main() {
  test('same morphology keeps language and word class separate across lemmas', () async {
    final builder = PackBuilder(_analysedGreek().info)..passage('1');
    for (final (word, pos, lang) in [
      ('λόγος', 'NOUN', 'grc'),
      ('θεός', 'NOUN', 'grc'),
      ('θεός', 'PROPN', 'grc'),
      ('Deus', 'NOUN', 'la'),
    ]) {
      builder.token(
        word,
        after: ' ',
        layers: {'pos': pos, 'lang': lang, 'morph': 'Case=Nom|Number=Sing'},
      );
    }
    final hits = await sameParseOccurrences(Pack.open(builder.build()), 0);
    expect(hits.map((h) => h.form), ['λόγος', 'θεός']);
    expect((await sameParseOccurrences(_analysedGreek(), 0)).map((h) => h.token), [0, 2]);
  });

  test('Latin form candidates preserve spelling and count each token once', () async {
    final b =
        PackBuilder(
            PackInfo(
              id: 'gen',
              title: 'Genesis',
              language: 'la',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'test',
              source: 'test',
              references: 'bible',
            ),
          )
          ..passage('GEN.1.1')
          ..token('creavit', after: ' ')
          ..token('creata', after: ' ')
          ..token('terra', after: ' ')
          ..token('creavit', layers: {'lemma': 'another'}, after: ' ')
          ..passage('GEN.1.2')
          ..token('Creavitque');
    final pack = Pack.open(b.build());
    final study = await studyLatinForms(pack, 'creo');
    expect(study.target, 'creo');
    expect(study.forms, {'creavit': 1, 'creata': 1, 'Creavitque': 1});
    expect(study.samples.map((s) => s.token), [0, 1, 4]);
    expect((await studyLatinForms(pack, 'creo', maxSamples: 1)).samples, hasLength(1));
    expect(studyWord(pack, 'creo').total, 0);
  });

  test('Latin homographs resolve per token and ignore guessed lemmas', () async {
    final b =
        PackBuilder(
            PackInfo(
              id: 'la',
              title: 'Latin',
              language: 'la',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'test',
              source: 'test',
            ),
          )
          ..passage('REV.3.14')
          ..token('creaturae', layers: {'lemma': 'creatura'})
          ..passage('2')
          ..token('creaturæ')
          ..token('creatura', layers: {'lemma': 'creo'})
          ..token('creatura', layers: {'lemma': 'creatura'})
          ..token('creatura', layers: {'lemma': 'creatura', 'guess': '1'})
          ..token('creavit')
          ..token('legimus');
    final pack = Pack.open(b.build());
    Future<List<int>> hits(String lemma, LatinFormGroup group, {bool guessed = false}) async =>
        (await studyLatinForms(
          pack,
          lemma,
          group: group,
          guessedEdition: guessed,
        )).samples.map((s) => s.token).toList();
    const single = LatinFormGroup.singleLemma, shared = LatinFormGroup.multipleLemmas;
    expect(await hits('creo', single), [2, 5]);
    expect(await hits('creatura', single), [0, 3]);
    expect(await hits('creo', shared), [1, 4]);
    expect(await hits('creatura', shared), [1, 4]);
    expect(await hits('creo', shared, guessed: true), [0, 1, 2, 3, 4]);
    expect(await hits('lego', single), [6]);
    expect(await hits('lego', shared), isEmpty);
  });

  test('Arabic concordance separates supplied roots, vocalized lemmas and estimates', () async {
    final builder =
        PackBuilder(
            PackInfo(
              id: 'ar',
              title: 'Arabic',
              language: 'ar',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'test',
              source: 'test',
            ),
          )
          ..passage('1.1')
          ..token('كتب', layers: {'lemma': 'كَتَبَ', 'root': 'كتب'})
          ..token('كتب', layers: {'lemma': 'كُتُب', 'root': 'كتب'})
          ..token('كتب')
          ..passage('2.1')
          ..token('وكتب', layers: {'lemma': 'كَتَبَ', 'root': 'كتب'})
          ..token('هذا')
          ..token('النبي')
          ..token('الأنبياء')
          ..token('كَتَبَ')
          ..token('كُتُب')
          ..token('النُّبُوَّةِ', layers: {'lemma': 'النب', 'guess': 'yes', 'root': 'نبو'})
          ..token('وَبِالنُّبُوءَةِ')
          ..token('النب', layers: {'root': 'نبأ'});
    final pack = Pack.open(builder.build());
    Future<List<int>> positions(ArabicKey key, int token) async => [
      for (final hit in await key.occurrences(pack, token)) hit.token,
    ];
    expect(await positions(ArabicKey.spelling, 0), [0, 1, 2]);
    expect(await positions(ArabicKey.spelling, 7), [7]);
    expect(await positions(ArabicKey.root, 0), [0, 1, 3]);
    expect(await positions(ArabicKey.lemma, 0), [0, 3]);
    expect(await positions(ArabicKey.lemma, 1), [1]);
    expect(await positions(ArabicKey.root, 2), isEmpty);
    expect(ArabicKey.possibleRoot.at(pack, 2), 'كتب');
    expect(ArabicKey.possibleRoot.at(pack, 4), isNull);
    expect(await positions(ArabicKey.headword, 5), [5, 6]);
    expect(await positions(ArabicKey.headword, 9), [9, 10]);
    expect(await positions(ArabicKey.lexiconRoot, 9), [5, 6, 9, 10]);
    expect(await positions(ArabicKey.root, 9), [9]);
    expect(await positions(ArabicKey.lexiconRoot, 11), isEmpty);
  });

  test('ranked concordance preserves repeated words, scopes and context boundaries', () {
    final pack = _analysedGreek();
    final hits = studyWord(pack, 'G03056').samples;
    expect(concordance(hits, anchor: hits.last).map((s) => s.token), [4, 0, 2, 3]);
    expect(concordance(hits, section: 'ROM').map((s) => s.token), [3, 4]);
    expect(concordance(hits, form: 'λόγος', morph: 'Case=Nom|Number=Sing').length, 2);
    expect(concordance(hits, form: 'λογος'), isEmpty);
    final context = studyContext(pack, hits.last);
    expect(context['left'], 'λόγον');
    expect(context['right'], '');
    expect(context['position'], 2);
    expect(context['strong'], 'G3056');
  });
  test('studyWord aggregates forms, POS, grammatical features, and sections by lemma', () {
    final pack = _analysedGreek();
    // Accent-insensitive lookup matches λόγος.
    final study = studyWord(pack, 'λογος');
    expect(study.byStrong, isFalse);
    expect(study.target, 'λόγος');
    expect(study.total, 4);
    expect(study.forms, {'λόγος': 2, 'λόγον': 1, 'λόγων': 1});
    expect(study.pos, {'NOUN': 4});
    final complete = studyWord(pack, 'λογος', maxSamples: 0);
    expect(complete.samples, isEmpty);
    expect(complete.readings['λόγος'], {
      (language: 'grc', pos: 'NOUN', morph: 'Case=Nom|Number=Sing'): 2,
    });
    expect(complete.readings['λόγον']!.keys.single.morph, 'Case=Acc|Number=Sing');
    expect(study.features['Case'], {'Nom': 2, 'Acc': 1, 'Gen': 1});
    expect(study.features['Number'], {'Sing': 3, 'Plur': 1});
    expect(study.sections, {'JHN': 2, 'ROM': 2});
    expect(study.samples, hasLength(4));
  });

  test('studyWord auto-detects Strongs numbers (G/H prefix)', () {
    final pack = _analysedGreek();
    final study = studyWord(pack, 'g3056');
    expect(study.byStrong, isTrue);
    expect(study.target, 'G3056');
    expect(study.total, 4);
    expect(study.features['Case'], {'Nom': 2, 'Acc': 1, 'Gen': 1});
  });

  test('concordance can sample distinct passages while counting all forms', () {
    final study = studyWord(_analysedGreek(), 'λόγος', distinctPassages: true);
    expect(study.total, 4);
    expect(study.samples.map((s) => s.ref), ['JHN.1.1', 'JHN.1.14', 'ROM.9.6']);
  });

  test('studyWord handles missing layer or absent lemma cleanly', () {
    final pack = _analysedGreek();
    final none = studyWord(pack, 'θεός');
    expect(none.total, 0);
    expect(none.forms, isEmpty);
    expect(none.features, isEmpty);
  });
}
