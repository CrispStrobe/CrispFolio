import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('compound pronouns lead to localized dictionary hints through their lemma', () {
    for (final (word, lemma, article) in [
      ('quæcunque', 'quicumque', '042157'),
      ('quibuscumque', 'quicumque', '042157'),
      ('quendam', 'quidam', '042159'),
      ('unicuique', 'unusquisque', null),
      ('quicquam', 'quisquam', '042308'),
      ('quidquid', 'quisquis', '042311'),
      ('quidlibet', 'quilibet', '042178'),
      ('quispiam', 'quispiam', '042307'),
      ('utraque', 'uterque', '053006'),
    ]) {
      final readings = latinReadings(word);
      for (final lang in ['de', 'fr', 'en']) {
        final hint = latinWordHints(word, lang, readings).single;
        expect((hint.lemma, hint.article), (lemma, article), reason: word);
        expect(hint.gloss, isNotEmpty);
      }
    }
    expect(latinReadingHint(['quicunque'], 'en')?.lemma, 'quicumque');
    expect(
      latinWordHints('quamquam', 'en', latinReadings('quamquam')).map((h) => h.lemma),
      isNot(contains('quisquam')),
    );
  });

  test('ordinals use numerical entries and respect a supplied personal name', () {
    expect(latinWordHints('septimo', 'de', latinReadings('septimo')).single.gloss, 'siebter');
    expect(latinWordHints('decima', 'fr', latinReadings('decima')).single.article, '014259');
    expect(
      latinWordHints('Quinto', 'en', latinReadings('Quinto'), lemma: 'Quintus', pos: 'name'),
      isEmpty,
    );
  });

  test('volo separates wanting from flying and preserves unresolved forms', () {
    for (final (word, infinitive, article) in [
      ('vult', 'velle', '054510'),
      ('vultisque', 'velle', '054510'),
      ('voluit', 'velle', '054510'),
      ('vellet', 'velle', '054510'),
      ('volavit', 'volāre', '054509'),
      ('volabant', 'volāre', '054509'),
    ]) {
      final hint = latinWordHints(word, 'en', latinReadings(word)).single;
      expect((hint.lemma, hint.article), (infinitive, article), reason: word);
    }
    for (final word in ['volo', 'volent']) {
      expect(
        latinWordHints(word, 'en', latinReadings(word)).map((h) => h.lemma),
        unorderedEquals(['velle', 'volāre']),
      );
    }
    expect(latinWordHints('volones', 'en', latinReadings('volones')), isEmpty);
    for (final (mood, gloss) in [('Sub', 'fliegen'), ('Ind', 'wollen, bereit sein')]) {
      final hint = latinWordHints(
        'volent',
        'de',
        latinReadings('volent'),
        lemma: 'volo',
        morphology: 'Mood=$mood|VerbForm=Fin',
      ).single;
      expect(hint.gloss, gloss);
    }
  });

  test('principal parts narrow dictionary senses without guessing from a folded lemma', () {
    for (final (word, infinitive, article) in [
      ('dixitque', 'dicere', '015693'),
      ('dīcō', 'dicere', '015693'),
      ('dicavit', 'dicare', '015692'),
      ('dicārunt', 'dicare', '015692'),
      ('dictum', 'dicere', '015693'),
      ('legimus', 'legere', '028822'),
      ('lēgimus', 'legere', '028822'),
      ('legaverunt', 'legare', '028821'),
      ('lēgō', 'legare', '028821'),
      ('appellavit', 'appellare', '003799'),
      ('appulit', 'appellere', '003800'),
    ]) {
      final readings = latinReadings(word);
      final hints = latinWordHints(word, 'en', readings);
      expect(hints.map((h) => h.article), [article], reason: word);
      expect(fold(hints.single.lemma, 'la'), infinitive, reason: word);
    }
    for (final word in ['dico', 'dicat', 'lego', 'legat', 'appello', 'populus']) {
      final readings = latinReadings(word);
      final hints = latinWordHints(word, 'de', readings);
      expect(hints.map((h) => h.article).toSet(), hasLength(2), reason: word);
      expect(latinWordHints(word, 'fr', readings).map((h) => h.gloss).toSet(), hasLength(2));
    }
    expect(latinInfinitives('volo', word: 'volavit'), ['volare']);
    expect(latinInfinitives('volo', word: 'voluit'), ['velle']);
  });

  test('edition morphology can disambiguate dicat without reordering feature tags', () {
    final readings = latinReadings('dicat');
    for (final (mood, expected) in [('Sub', 'dīcere'), ('Ind', 'dicāre')]) {
      final result = latinWordHints(
        'dicat',
        'en',
        readings,
        lemma: 'dico',
        morphology: 'Person=3|Mood=$mood|VerbForm=Fin',
      );
      expect(result.single.lemma, expected);
    }
    expect(latinWordHints('dicat', 'de', readings, lemma: 'dicāre').single.article, '015692');
  });

  test('noun hints respect editorial quantity, gender and spelling', () {
    final readings = latinReadings('populus');
    expect(latinWordHints('pōpulus', 'de', readings).single.gloss, 'Pappel');
    expect(latinWordHints('pŏpulus', 'en', readings).single.gloss, 'people, nation');
    expect(
      latinWordHints('populus', 'fr', readings, morphology: 'Case=Nom|Gender=Fem').single.gloss,
      'peuplier',
    );
    expect(latinWordHints('populus', 'en', readings, lemma: 'unknown'), isEmpty);
  });

  test('unannotated forms lead to localized hints and external article identifiers', () {
    for (final (word, lemma, article) in [
      ('dæmonia', 'daemonium', '014012'),
      ('tribulatione', 'tribulatio', '051808'),
      ('assumpsit', 'adsumo', '004963'),
      ('afflictionem', 'afflictio', '001651'),
      ('contritione', 'contritio', '012508'),
      ('dilectionis', 'dilectio', '015867'),
      ('incredulitatem', 'incredulitas', '025342'),
      ('hebdomadarum', 'hebdomada', '022801'),
      ('odibilis', 'odibilis', '034543'),
      ('hujusmodi', 'huiusmodi', '023578'),
      ('gazophylacia', 'gazophylacium', '021756'),
      ('creavit', 'creo', '013203'),
    ]) {
      final keys = [word, for (final r in latinReadings(word)) r.lemma];
      for (final language in ['en', 'fr', 'de']) {
        final hint = latinReadingHint(keys, language);
        expect(hint?.lemma, lemma, reason: word);
        expect(hint?.article, article, reason: word);
        expect(hint?.gloss, isNotEmpty);
      }
    }
  });

  test('retain supplied order, recognize aliases and leave unknowns alone', () {
    expect(latinReadingHint(['assumo'], 'de')?.gloss, 'aufnehmen, annehmen');
    expect(latinReadingHint(['adflictio'], 'fr')?.gloss, 'souffrance, affliction');
    expect(latinReadingHint(['lūx', 'creo'], 'en')?.gloss, 'light');
    expect(latinReadingHint(['notaword'], 'de'), isNull);
    expect(latinWordHints('unknown', 'en', [], predictedLemma: 'lux').single.gloss, 'light');
    expect(
      latinWordHints('creavit', 'en', latinReadings('creavit'), predictedLemma: 'lux').single.lemma,
      'creo',
    );
    expect(latinReadingHint(['dico'], 'de')?.article, isNull);
    expect(
      latinReadings(
        'gazophylacia',
      ).any((r) => r.lemma == 'gazophylacium' && r.features == 'Case=Acc|Number=Plur|Gender=Neut'),
      isTrue,
    );
    expect(latinReadings('hujusmodi').single.pos, 'adj');
  });
}
