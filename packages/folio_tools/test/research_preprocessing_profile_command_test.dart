import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _pack(String id, List<String> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Constructed fixture',
      source: 'test',
    ),
  );
  for (var i = 0; i < passages.length; i++) {
    b.passage('${i + 1}');
    for (final term in passages[i].split(' ')) {
      b.token(term);
    }
  }
  return Pack.open(b.build());
}

void main() {
  final source = _pack('source', ['et lux veritas', 'et sapientia lumen', 'et fides anima']);
  final target = _pack('target', ['et lux veritas', 'sapientia fides']);
  final library = MemoryLibrary([source, target]);
  final topic = commands.singleWhere((c) => c.name == 'topic-model');
  final reuse = commands.singleWhere((c) => c.name == 'reuse');

  test('shared CLI and MCP topic command exports and replays vocabulary and documents', () async {
    final input = <String, Object?>{
      'text': 'source,target',
      'unit': 'passage',
      'feature': 'word',
      'topics': 2,
      'iterations': 10,
      'min_df': 1,
      'max_df_ratio': '1',
      'format': 'json',
    };
    final result = await topic(library, input);
    final profile = (result['preprocessing'] as Json)['vocabulary_profile'];
    expect(profile, isA<Json>());
    final replay = await topic(library, {
      'text': 'source,target',
      'topics': 2,
      'iterations': 10,
      'vocabulary_profile': jsonEncode(profile),
      'format': 'json',
    });
    expect(replay['topics'], result['topics']);
    expect(replay['documents'], result['documents']);
    expect(
      (replay['preprocessing'] as Json)['input_sha256'],
      (result['preprocessing'] as Json)['input_sha256'],
    );
  });

  test('reuse command and resolved research recipe retain anchor policy', () async {
    final profile = TesseraeAnchorProfile(language: 'la', stopwordCount: 0, excludeTerms: ['et']);
    final args = <String, Object?>{
      'text': 'target',
      'against': 'source',
      'mode': 'tesserae',
      'min_tokens': 2,
      'directed': 'yes',
      'cluster': 'no',
    };
    final profiled = await reuse(library, {
      ...args,
      'anchor_profile': jsonEncode(profile.toJson()),
    });
    final explicit = await reuse(library, {
      ...args,
      'tesserae_stopword_count': 0,
      'tesserae_exclude_terms': 'et',
    });
    expect(profiled['matches'], explicit['matches']);
    expect(profiled['matches'], isNotEmpty);
    expect((profiled['recipe'] as Json)['tesserae_anchor_profile'], profile.toJson());
    expect(profiled['input_sha256'], {
      'source': sha256Hex(source.bytes),
      'target': sha256Hex(target.bytes),
    });

    final run = await researchCommand(library, {
      'recipe': jsonEncode({
        'version': 1,
        'text': 'target',
        'reference': 'source',
        'steps': [
          {'op': 'reuse', 'mode': 'tesserae', 'min_tokens': 2, 'anchor_profile': profile.toJson()},
        ],
      }),
    });
    final replay = await researchCommand(library, {'recipe': jsonEncode(run['recipe'])});
    expect(replay['tables'], run['tables']);
    expect(replay['recipe'], run['recipe']);
  });
}
