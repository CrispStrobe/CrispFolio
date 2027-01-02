import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('reviewed Biblical entries preserve inflections, spelling and dictionary keys', () {
    for (final (word, lemma, feature, article) in [
      ('superhumeralis', 'superumerale', 'Case=Gen|Number=Sing|Gender=Neut', '049299'),
      ('superhumerali', 'superumerale', 'Case=Abl|Number=Sing|Gender=Neut', '049299'),
      ('rugiet', 'rugio', 'Tense=Fut|Mood=Ind|Voice=Act|Person=3|Number=Sing', '044184'),
      ('pertransit', 'pertranseo', 'Tense=Pres|Mood=Ind|Voice=Act|Person=3|Number=Sing', '037756'),
      (
        'pertransivit',
        'pertranseo',
        'Tense=Perf|Mood=Ind|Voice=Act|Person=3|Number=Sing',
        '037756',
      ),
      ('pertransiit', 'pertranseo', 'Tense=Perf|Mood=Ind|Voice=Act|Person=3|Number=Sing', '037756'),
      ('pertransiet', 'pertranseo', 'Tense=Fut|Mood=Ind|Voice=Act|Person=3|Number=Sing', '037756'),
    ]) {
      final readings = latinReadings(word);
      expect(
        readings.any(
          (r) =>
              r.lemma == lemma && r.features == feature && fold(r.form, 'la') == fold(word, 'la'),
        ),
        isTrue,
        reason: '$word $readings',
      );
      expect(latinWordHints(word, 'de', readings).single.article, article);
    }
    expect(latinReadings('superhumerale').any((r) => r.form == 'superhumerale'), isTrue);
    expect(latinReadings('superumerale').any((r) => r.form == 'superumerale'), isTrue);
    expect(latinReadings('pertransitque').first.lemma, 'pertranseo');
  });

  test('degree-only WORDS articles keep their inflections and dictionary keys', () {
    for (final (word, lemma, grammar) in [
      ('interiora', 'interior', 'Case=Nom|Number=Plur|Gender=Neut|Degree=Cmp'),
      ('anteriorem', 'anterior', 'Case=Acc|Number=Sing|Gender=Com|Degree=Cmp'),
      ('prior', 'prior', 'Case=Nom|Number=Sing|Gender=Com|Degree=Cmp'),
      ('pessimum', 'pessimus', 'Case=Acc|Number=Sing|Gender=Neut|Degree=Sup'),
      ('pessimis', 'pessimus', 'Case=Abl|Number=Plur|Degree=Sup'),
      ('summus', 'summus', 'Case=Nom|Number=Sing|Gender=Masc|Degree=Sup'),
      ('intima', 'intimus', 'Case=Nom|Number=Sing|Gender=Fem|Degree=Sup'),
      ('proximos', 'proximus', 'Case=Acc|Number=Plur|Gender=Masc|Degree=Sup'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features == grammar),
        isTrue,
        reason: '$word ${latinReadings(word)}',
      );
    }
    expect(latinReadings('pessior').where((r) => r.lemma == 'pessimus'), isEmpty);
    final prius = latinReadings('prius');
    expect(prius.first.pos, 'adv');
    expect(latinWordHints('prius', 'en', prius).map((h) => h.lemma), ['prius', 'prior']);
    final readings = latinReadings('interius');
    expect(
      latinWordHints('interius', 'en', readings).map((h) => h.article),
      unorderedEquals(['027018', '027270']),
    );
    expect(latinWordHints('interius', 'de', readings, lemma: 'intra').single.gloss, 'weiter innen');
    expect(latinWordHints('interius', 'en', readings, lemma: 'interior').single.article, '027018');
  });

  test('personal intensives constrain both halves by case and number', () {
    for (final (word, lemma, features) in [
      ('vosmetipsos', 'vos', 'Case=Acc|Number=Plur|Gender=Masc|Person=2'),
      ('nosmetipsas', 'nos', 'Case=Acc|Number=Plur|Gender=Fem|Person=1'),
      ('temetipsum', 'tu', 'Case=Acc|Number=Sing|Gender=Masc|Person=2'),
      ('memetipsa', 'ego', 'Case=Abl|Number=Sing|Gender=Fem|Person=1'),
      ('vobismetipsis', 'vos', 'Case=Dat|Number=Plur|Person=2'),
      ('nobismetipsis', 'nos', 'Case=Abl|Number=Plur|Person=1'),
      ('tibimetipsi', 'tu', 'Case=Dat|Number=Sing|Person=2'),
      ('sibimetipsis', 'se', 'Case=Dat|Number=Plur|Person=3'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features == features),
        isTrue,
        reason: word,
      );
    }
    for (final invalid in ['vosmetipsum', 'temetipsos', 'vobismetipsos']) {
      expect(latinReadings(invalid), isEmpty, reason: invalid);
    }
  });

  test('Vulgate spelling preserves the lemma and its grammatical features', () {
    for (final (word, standard, lemma) in [
      ('thuribula', 'turibula', 'turibulum'),
      ('hæreditabunt', 'hereditabunt', 'heredito'),
      ('hæreditavit', 'hereditavit', 'heredito'),
    ]) {
      final readings = latinReadings(word).where((r) => r.lemma == lemma);
      expect(readings, isNotEmpty, reason: word);
      expect(
        readings.map((r) => r.features),
        unorderedEquals(
          latinReadings(standard).where((r) => r.lemma == lemma).map((r) => r.features),
        ),
      );
    }
  });

  test('biblical and late Latin nouns use inflected dictionary headwords', () {
    for (final (word, lemma, grammar) in [
      ('afflictionem', 'afflictio', 'Case=Acc|Number=Sing|Gender=Fem'),
      ('adflictionis', 'adflictio', 'Case=Gen|Number=Sing|Gender=Fem'),
      ('habitaculum', 'habitaculum', 'Case=Nom|Number=Sing|Gender=Neut'),
      ('habitacula', 'habitaculum', 'Case=Acc|Number=Plur|Gender=Neut'),
      ('contritione', 'contritio', 'Case=Abl|Number=Sing|Gender=Fem'),
      ('dilectionis', 'dilectio', 'Case=Gen|Number=Sing|Gender=Fem'),
      ('hebdomadarum', 'hebdomada', 'Case=Gen|Number=Plur|Gender=Fem'),
      ('holocausta', 'holocaustum', 'Case=Acc|Number=Plur|Gender=Neut'),
      ('peccatores', 'peccator', 'Case=Nom|Number=Plur|Gender=Masc'),
      ('tribulatione', 'tribulatio', 'Case=Abl|Number=Sing|Gender=Fem'),
      ('pretium', 'pretium', 'Case=Acc|Number=Sing|Gender=Neut'),
      ('pharisæi', 'pharisaeus', 'Case=Nom|Number=Plur|Gender=Masc'),
      ('tribubus', 'tribus', 'Case=Dat|Number=Plur|Gender=Fem'),
      ('tribubus', 'tribus', 'Case=Abl|Number=Plur|Gender=Fem'),
      ('bases', 'basis', 'Case=Acc|Number=Plur|Gender=Fem'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features == grammar),
        isTrue,
        reason: '$word ${latinReadings(word)}',
      );
    }
    expect(latinReadings('manubus').where((r) => r.lemma == 'manus'), isEmpty);
  });

  test('assimilated adsumo keeps the spelling and dictionary key in all three stems', () {
    for (final (word, feature) in [
      ('assumpsit', 'Tense=Perf|Mood=Ind|Voice=Act|Person=3|Number=Sing'),
      ('assumens', 'VerbForm=Part|Tense=Pres|Voice=Act'),
      ('assumptis', 'VerbForm=Part|Tense=Perf|Voice=Pass'),
      ('assumetur', 'Tense=Fut|Mood=Ind|Voice=Pass'),
    ]) {
      final original = latinReadings('ad${word.substring(2)}').where((r) => r.lemma == 'adsumo');
      final readings = latinReadings(word).where((r) => r.lemma == 'adsumo');
      expect(readings.map((r) => r.features), unorderedEquals(original.map((r) => r.features)));
      expect(readings.any((r) => r.features.contains(feature)), isTrue, reason: word);
      expect(readings.map((r) => r.form), everyElement(startsWith('assum')));
    }
    expect(latinReadings('assueri').where((r) => r.lemma == 'adsumo'), isEmpty);
  });

  test('ordinal, adverb and pronominal adjective readings retain their own lemmas', () {
    for (final (word, lemma, grammar) in [
      ('tertia', 'tertius', 'Case=Nom|Number=Sing|Gender=Fem|NumType=Ord'),
      ('septimo', 'septimus', 'Case=Abl|Number=Sing|Gender=Masc|NumType=Ord'),
      ('alterius', 'alter', 'Case=Gen|Number=Sing'),
      ('utraque', 'uterque', 'Case=Nom|Number=Sing|Gender=Fem'),
      ('sexcenti', 'sexcenti', 'Case=Nom|Number=Plur|Gender=Masc'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features == grammar),
        isTrue,
        reason: '$word ${latinReadings(word)}',
      );
    }
    expect(latinReadings('semel').any((r) => r.lemma == 'semel' && r.pos == 'adv'), isTrue);
    expect(latinReadings('nequam').any((r) => r.pos == 'adj' && r.features.isEmpty), isTrue);
    expect(latinReadings('tertia').any((r) => r.lemma == 'tres'), isFalse);
  });
}
