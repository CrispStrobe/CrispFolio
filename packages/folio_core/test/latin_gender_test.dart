import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _phrase(String phrase, {bool split = false, String gap = ' '}) {
  final b = PackBuilder(
    PackInfo(
      id: 'sample',
      title: 'Agreement',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
    ),
  );
  b.passage('1');
  for (final (i, word) in phrase.split(' ').indexed) {
    if (i == 1 && split) b.passage('2');
    b.token(word, after: gap);
  }
  return Pack.open(b.build());
}

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('extra dictionary entries are independent of ranked and grouped readings', () {
    List<LatinReading> extra(String word) {
      final current = latinStudyReadings(word);
      final snapshot = current.toList();
      final result = latinStudyAlternatives(word, current, latinStudyGenders(word, current));
      expect(current, snapshot);
      return result;
    }

    expect(extra('aliquod').map((r) => r.lemma), contains('aliqui'));
    expect(extra('creavit'), isEmpty);
    expect(extra('eius').where((r) => r.lemma == 'is'), isEmpty);
    expect(latinStudyAlternatives('creavit', const [], const {}), isEmpty);
  });

  test('study alternatives preserve the current reading and its case', () {
    final prior = latinStudyReadings('omnis');
    final snapshot = prior.toList();
    final options = latinStudyGenders('omnis', prior);
    expect(prior, snapshot);
    expect(options[prior.first], unorderedEquals(['Masc', 'Fem']));
    final gen = prior.firstWhere((r) => r.features.contains('Case=Gen'));
    expect(options[gen], unorderedEquals(['Masc', 'Fem', 'Neut']));
    expect(latinWithGender(prior.first, 'Fem'), 'Case=Nom|Number=Sing|Gender=Fem');
    expect(latinStudyGenders('creavit', latinStudyReadings('creavit')), isEmpty);
    expect(latinStudyGenders('omnis', const []), isEmpty);
  });

  test('a common adjective supports masculine and feminine independently', () {
    final reading = latinReadings('omnis').first;
    expect(latinGenderHint(_phrase('omnis terra'), 0, reading), (noun: 1, gender: 'Gender=Fem'));
    expect(latinGenderHint(_phrase('vir omnis'), 1, reading), (noun: 0, gender: 'Gender=Masc'));
    expect(latinGenderHint(_phrase('omnis corpus'), 0, reading), isNull);
    expect(reading.features, contains('Gender=Com'));
  });
  test('one noun reading must supply case, number and gender', () {
    final reading = latinReadings('omnis').first;
    for (final phrase in ['omnis terris', 'omnis populus', 'omnis patri']) {
      expect(latinGenderHint(_phrase(phrase), 0, reading), isNull, reason: phrase);
    }
    final open = latinReadings('forti').first;
    expect(latinGenderHint(_phrase('forti patri'), 0, open), isNull);
    final dative = latinReadings(
      'forti',
    ).firstWhere((r) => r.pos == 'adj' && r.features.contains('Case=Dat'));
    expect(latinGenderHint(_phrase('forti patri'), 0, dative)?.gender, 'Gender=Masc');
    expect(latinGenderHint(_phrase('forti mari'), 0, open), isNull);
  });
  test('never overwrite specific gender, cross boundaries or choose between heads', () {
    final reading = latinReadings('omnis').first;
    final both = _phrase('vir omnis terra');
    expect(latinGenderHint(both, 1, reading), isNull);
    expect(latinGenderHint(both, 1, reading, head: 2)?.gender, 'Gender=Fem');
    expect(latinGenderHint(both, 1, reading, head: -1), isNull);
    expect(latinGenderHint(_phrase('omnis terra', gap: ', '), 0, reading), isNull);
    expect(latinGenderHint(_phrase('omnis terra', split: true), 0, reading), isNull);
    final feminine = latinReadings('magna').firstWhere((r) => r.features.contains('Gender=Fem'));
    expect(latinGenderHint(_phrase('magna vir'), 0, feminine), isNull);
    expect(latinGenderHint(_phrase('magna terra'), 0, feminine), isNull);
  });
}
