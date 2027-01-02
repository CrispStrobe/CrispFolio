import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('syncopated perfect forms retain the grammar of their expanded forms', () {
    for (final (word, expanded, lemma) in [
      ('audierunt', 'audiverunt', 'audio'),
      ('audisset', 'audivisset', 'audio'),
      ('audisti', 'audivisti', 'audio'),
      ('audiit', 'audivit', 'audio'),
      ('amastis', 'amavistis', 'amo'),
      ('amasse', 'amavisse', 'amo'),
      ('amarunt', 'amaverunt', 'amo'),
      ('norunt', 'noverunt', 'nosco'),
    ]) {
      final reading = latinReadings(word).single;
      expect(reading.form, word);
      expect(reading.lemma, lemma);
      expect(reading.features, latinReadings(expanded).single.features);
    }
    expect(
      latinReadings('audiēruntque').single.features,
      'Tense=Perf|Mood=Ind|Voice=Act|Person=3|Number=Plur',
    );
    expect(
      latinReadings('audisset').single.features,
      'Tense=Pqp|Mood=Sub|Voice=Act|Person=3|Number=Sing',
    );
  });

  test('compound pronouns preserve the case alternatives of the inflected base', () {
    for (final (word, lemma, features) in [
      ('quidquam', 'quisquam', 'Case=Nom|Number=Sing|Gender=Neut'),
      ('quicquam', 'quisquam', 'Case=Acc|Number=Sing|Gender=Neut'),
      ('cuiquam', 'quisquam', 'Case=Dat|Number=Sing'),
      ('quemquam', 'quisquam', 'Case=Acc|Number=Sing|Gender=Masc'),
      ('quisquis', 'quisquis', 'Case=Nom|Number=Sing'),
      ('quidquid', 'quisquis', 'Case=Acc|Number=Sing|Gender=Neut'),
      ('quicquid', 'quisquis', 'Case=Nom|Number=Sing|Gender=Neut'),
      ('quicumque', 'quicumque', 'Case=Nom|Number=Sing|Gender=Masc'),
      ('quæcunque', 'quicumque', 'Case=Nom|Number=Sing|Gender=Fem'),
      ('quibuscumque', 'quicumque', 'Case=Abl|Number=Plur'),
      ('quidlibet', 'quilibet', 'Case=Acc|Number=Sing|Gender=Neut'),
      ('quisque', 'quisque', 'Case=Nom|Number=Sing'),
      ('quendam', 'quidam', 'Case=Acc|Number=Sing|Gender=Masc'),
      ('quispiam', 'quispiam', 'Case=Nom|Number=Sing'),
    ]) {
      expect(
        latinReadings(
          word,
        ).any((r) => r.pos == 'pron' && r.lemma == lemma && r.features.contains(features)),
        isTrue,
        reason: word,
      );
    }
    expect(latinReadings('quidquid'), hasLength(2));
    expect(latinReadings('quocumque').map((r) => r.pos), containsAll(['pron', 'adv']));
  });

  test('endings alone cannot produce a stem or an invented pronoun', () {
    for (final word in ['xyzierunt', 'audissxyz', 'xyzasti', 'xyzcumque', 'quxyzquam']) {
      expect(latinReadings(word), isEmpty, reason: word);
    }
    expect(latinReadings('quoque').any((r) => r.lemma == 'quisque'), isFalse);
    expect(latinReadings('quamquam').any((r) => r.lemma == 'quisquam'), isFalse);
    expect(latinReadings('amare').any((r) => r.features.contains('Tense=Perf')), isFalse);
  });
}
