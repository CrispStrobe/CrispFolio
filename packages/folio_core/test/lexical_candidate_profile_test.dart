import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('portable profile is canonical and checks analysis context', () {
    final profile = LexicalCandidateProfile(
      language: 'eng-US',
      operation: 'features',
      layer: 'surface',
      documentUnit: 'pack',
      excludeTerms: ['the', 'and', 'the'],
    );
    expect(profile.language, 'en');
    expect(profile.excludeTerms, ['and', 'the']);
    final decoded = LexicalCandidateProfile.fromJson(profile.toJson());
    expect(decoded.toJson(), profile.toJson());
    decoded.check(
      languages: ['en', 'en-GB'],
      operation: 'features',
      layer: 'surface',
      documentUnit: 'pack',
    );
    expect(
      () => decoded.check(
        languages: ['fr'],
        operation: 'features',
        layer: 'surface',
        documentUnit: 'pack',
      ),
      throwsFormatException,
    );
    expect(
      () => decoded.check(
        languages: ['en'],
        operation: 'features',
        layer: 'lemma',
        documentUnit: 'pack',
      ),
      throwsFormatException,
    );
    for (final wrong in [
      {'version': 2},
      {'selection': 'model-vocabulary-v1'},
      {'normalization': 'future'},
      {
        'exclude_terms': ['the and'],
      },
      {'extra': true},
    ]) {
      expect(
        () => LexicalCandidateProfile.fromJson({...profile.toJson(), ...wrong}),
        throwsFormatException,
      );
    }
  });
}
