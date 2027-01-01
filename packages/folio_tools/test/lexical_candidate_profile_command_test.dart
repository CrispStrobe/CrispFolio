import 'dart:convert';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  final b = PackBuilder(
    PackInfo(
      id: 'target',
      title: 'Target',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
    ),
  )..passage('1');
  for (final word in ['the', 'the', 'light', 'and', 'truth']) {
    b.token(word);
  }
  final library = MemoryLibrary([Pack.open(b.build())]);
  final profile = LexicalCandidateProfile(
    language: 'en',
    operation: 'features',
    layer: 'surface',
    documentUnit: 'pack',
    excludeTerms: ['the', 'and'],
  );
  Future<Json> run(Json step) => researchCommand(library, {
    'recipe': jsonEncode({
      'version': 1,
      'text': 'target',
      'steps': [step],
    }),
  });
  const base = {'op': 'features', 'layer': 'surface', 'unit': 'pack'};
  test(
    'profile-only recipe resolves exact list, survives replay and old recipes remain unfiltered',
    () async {
      final full = await run(base);
      final legacy = await run({
        ...base,
        'exclude_terms': ['the', 'and'],
      });
      final profiled = await run({...base, 'lexical_profile': profile.toJson()});
      expect(profiled['tables'], legacy['tables']);
      expect(full['tables'], isNot(profiled['tables']));
      final resolved = (profiled['recipe'] as Json)['steps'] as List;
      expect((resolved.single as Json)['exclude_terms'], ['and', 'the']);
      expect((resolved.single as Json)['lexical_profile'], profile.toJson());
      final replay = await researchCommand(library, {'recipe': jsonEncode(profiled['recipe'])});
      expect(replay['tables'], profiled['tables']);
      expect(replay['recipe'], profiled['recipe']);
    },
  );
  test('incompatible and contradictory profiles fail closed', () async {
    await expectLater(
      run({
        ...base,
        'lexical_profile': profile.toJson(),
        'exclude_terms': ['light'],
      }),
      throwsA(isA<UserError>()),
    );
    await expectLater(
      run({...base, 'layer': 'lemma', 'lexical_profile': profile.toJson()}),
      throwsA(isA<UserError>()),
    );
    await expectLater(
      run({
        ...base,
        'lexical_profile': {...profile.toJson(), 'language': 'fr'},
      }),
      throwsA(isA<UserError>()),
    );
    await expectLater(
      run({
        ...base,
        'lexical_profile': {...profile.toJson(), 'version': 2},
      }),
      throwsA(isA<UserError>()),
    );
  });
}
