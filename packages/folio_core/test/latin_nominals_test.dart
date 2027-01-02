import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('joined ordinals inflect both halves and preserve ambiguous cases', () {
    for (final (word, lemma, meaning) in [
      ('tertiadecima', 'tertiusdecimus', 'thirteenth'),
      ('decimaquarta', 'quartusdecimus', 'fourteenth'),
      ('quintadecima', 'quintusdecimus', 'fifteenth'),
      ('sextadecima', 'sextusdecimus', 'sixteenth'),
      ('decimaseptima', 'septimusdecimus', 'seventeenth'),
      ('octavadecima', 'octavusdecimus', 'eighteenth'),
      ('nonadecima', 'nonusdecimus', 'nineteenth'),
    ]) {
      final readings = latinReadings(word);
      final tags = readings.where((r) => r.lemma == lemma).map((r) => r.features);
      expect(
        tags,
        containsAll([
          'Case=Nom|Number=Sing|Gender=Fem|NumType=Ord',
          'Case=Abl|Number=Sing|Gender=Fem|NumType=Ord',
        ]),
        reason: word,
      );
      expect(latinWordHints(word, 'en', readings).single.gloss, meaning);
    }
    expect(latinReadings('tertiodecimoque').first.lemma, 'tertiusdecimus');
    expect(latinReadings('tertiamdecimo'), isEmpty);
    expect(latinReadings('decimotertiam'), isEmpty);
    expect(latinReadings('tredecim').any((r) => r.features.contains('NumType=Ord')), isFalse);
  });

  test('Clementine spellings keep the verb and noun readings distinct', () {
    expect(
      latinReadings(
        'hæredes',
      ).any((r) => r.lemma == 'heres' && r.features.contains('Case=Nom|Number=Plur')),
      isTrue,
    );
    expect(latinReadings('hæredem').first.lemma, 'heres');
    expect(
      latinWordHints('hæres', 'en', latinReadings('hæres')).map((h) => h.lemma),
      unorderedEquals(['heres', 'haereo']),
    );
    expect(
      latinWordHints('zelo', 'en', latinReadings('zelo')).map((h) => h.lemma),
      unorderedEquals(['zelus', 'zelo']),
    );
    expect(
      latinWordHints('zelatus', 'en', latinReadings('zelatus')).map((h) => h.lemma),
      unorderedEquals(['zelo', 'zelor']),
    );
    expect(latinReadings('zelaverunt').map((r) => r.lemma), ['zelo']);
    expect(latinInfinitives('zelor').map((word) => fold(word, 'la')), contains('zelari'));
    for (final word in ['repererunt', 'reppererunt']) {
      expect(
        latinReadings(word).any(
          (r) =>
              r.lemma == 'reperio' &&
              r.features == 'Tense=Perf|Mood=Ind|Voice=Act|Person=3|Number=Plur',
        ),
        isTrue,
      );
    }
    expect(
      latinReadings(
        'reperit',
      ).where((r) => r.lemma == 'reperio').map((r) => r.features.split('|').first),
      containsAll(['Tense=Pres', 'Tense=Perf']),
    );
  });

  test('Vulgate noun and numeral variants follow specific paradigms', () {
    for (final (word, lemma, features) in [
      ('vigesimo', 'vicesimus', 'Case=Abl|Number=Sing|Gender=Masc|NumType=Ord'),
      ('vigesima', 'vicesimus', 'Case=Nom|Number=Sing|Gender=Fem|NumType=Ord'),
      ('boum', 'bos', 'Case=Gen|Number=Plur|Gender=Com'),
      ('bubus', 'bos', 'Case=Dat|Number=Plur|Gender=Com'),
      ('dæmonia', 'daemonium', 'Case=Acc|Number=Plur|Gender=Neut'),
      ('daemoniorum', 'daemonium', 'Case=Gen|Number=Plur|Gender=Neut'),
      ('bysso', 'byssus', 'Case=Abl|Number=Sing|Gender=Fem'),
      ('bysso', 'byssum', 'Case=Abl|Number=Sing|Gender=Neut'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features == features),
        isTrue,
        reason: '$word: ${latinReadings(word)}',
      );
    }
  });

  test('compound pronouns preserve gender, number and ambiguous cases', () {
    for (final (word, lemma, features) in [
      ('unicuique', 'unusquisque', 'Case=Dat|Number=Sing'),
      ('uniuscujusque', 'unusquisque', 'Case=Gen|Number=Sing'),
      ('teipsum', 'tu', 'Case=Acc|Number=Sing|Gender=Masc|Person=2'),
      ('ejusdem', 'idem', 'Case=Gen|Number=Sing'),
      ('eandem', 'idem', 'Case=Acc|Number=Sing|Gender=Fem'),
      ('eadem', 'idem', 'Case=Nom|Number=Plur|Gender=Neut'),
      ('eadem', 'idem', 'Case=Abl|Number=Sing|Gender=Fem'),
    ]) {
      expect(
        latinReadings(
          word,
        ).any((r) => r.pos == 'pron' && r.lemma == lemma && r.features == features),
        isTrue,
        reason: word,
      );
    }
    expect(latinReadings('quidem').any((r) => r.lemma == 'idem'), isFalse);
    expect(latinReadings('xyzdem'), isEmpty);
  });
}
