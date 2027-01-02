import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pair(String cue, String word, {String after = ' ', bool split = false}) {
  final builder =
      PackBuilder(
          PackInfo(
            id: 'case-ranking',
            title: 'Case ranking',
            language: 'la',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'test',
            source: 'test',
          ),
        )
        ..passage('1')
        ..token(cue, after: after);
  if (split) builder.passage('2');
  builder.token(word);
  return Pack.open(builder.build());
}

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('modifier agreement stays within the phrase and keeps alternatives', () {
    final pair = _pair('magna', 'voce');
    final prior = latinReadingsAt(pair, 0, contextModel: false);
    final result = latinReadingsAt(pair, 0);
    expect(result.first.features, contains('Case=Abl'));
    expect(result, unorderedEquals(prior));
    expect(latinReadingsAt(_pair('voce', 'magna'), 1), result);
    expect(latinReadingsAt(_pair('magna', 'voce', after: ', '), 0), prior);
    expect(latinReadingsAt(_pair('magna', 'voce', split: true), 0), prior);
  });

  test('learned case promotes an existing reading within the first noun lemma', () {
    final pack = _pair('iuxta', 'bellum');
    final prior = latinReadingsAt(pack, 1, contextModel: false);
    expect(latinReadingsAt(pack, 1, learned: false), prior);
    expect(prior.first.features, startsWith('Case=Nom|'));
    final accusative = prior.firstWhere(
      (reading) =>
          reading.lemma == prior.first.lemma &&
          reading.pos == prior.first.pos &&
          reading.features.startsWith('Case=Acc|'),
    );
    expect(latinReadingsAt(pack, 1), [accusative, ...prior.where((r) => r != accusative)]);
  });

  test('learned case abstains across punctuation and passage boundaries', () {
    for (final pack in [
      _pair('iuxta', 'templum', after: '. '),
      _pair('iuxta', 'templum', after: ', '),
      _pair('iuxta', 'templum', split: true),
    ]) {
      expect(latinReadingsAt(pack, 1), latinReadingsAt(pack, 1, contextModel: false));
    }
  });

  test('learned case leaves adjectives to the local grammatical rules', () {
    final learnedOnly = _pair('iuxta', 'magnum');
    expect(latinReadingsAt(learnedOnly, 1), latinReadings('magnum'));
    final governed = _pair('apud', 'magnum');
    final rules = latinReadingsAt(governed, 1, learned: false);
    expect(rules.first.features, startsWith('Case=Acc|'));
    expect(rules, unorderedEquals(latinReadings('magnum')));
    expect(latinReadingsAt(governed, 1), rules);
  });
}
