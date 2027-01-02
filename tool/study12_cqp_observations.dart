/// Evaluate the pinned query cases with the production CoNLL-U importer and query engine.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 1) {
    throw ArgumentError('Usage: dart run tool/study12_cqp_observations.dart OUTPUT_DIR');
  }
  final dir = args.single;
  final inputs = jsonDecode(File('$dir/inputs.json').readAsStringSync()) as Map;
  final cases = <Map<String, Object?>>[];
  for (final corpus in inputs['corpora'] as List) {
    final language = corpus['language'] as String;
    final pack = Pack.open(
      parseConllu(
        File('$dir/$language.conllu').readAsStringSync(),
        PackInfo(
          id: 'study12.$language.cqp',
          title: corpus['treebank'] as String,
          language: language,
          licence: Licence.parse(corpus['licence'] as String),
          attribution: corpus['treebank'] as String,
          source: corpus['source'] as String,
          revision: corpus['revision'] as String,
        ),
      ).build(),
    );
    final forms = corpus['forms'] as List;
    final refs = corpus['refs'] as List;
    final sentences = corpus['sentence_index'] as List;
    if (pack.tokenCount != forms.length || pack.passageCount != refs.length) {
      throw StateError('Token or passage count differs for $language');
    }
    for (var p = 0; p < pack.passageCount; p++) {
      if (pack.refs[p] != refs[p]) {
        throw StateError('Passage identifier differs at $language/$p');
      }
    }
    final text = pack.layer('text')!;
    final pos = pack.layer('pos')!;
    final morph = pack.layer('morph')!;
    for (var t = 0; t < pack.tokenCount; t++) {
      final expectedMorph = corpus['morph'][t];
      if (text.value(t) != forms[t] ||
          pos.value(t) != corpus['pos'][t] ||
          morph.value(t) != (expectedMorph == '_' ? '' : expectedMorph) ||
          pack.passageOf(t) != sentences[t]) {
        throw StateError('Imported token differs at $language/$t');
      }
    }
    for (final q in inputs['queries'] as List) {
      final query = Query.parse(q['folio'] as String);
      query.checkLayers(pack);
      final hits = query.run(pack);
      cases.add({
        'language': language,
        'id': q['id'],
        'spans': [
          for (final hit in hits)
            for (final span in hit.spans)
              {'ref': pack.refs[hit.passage], 'start': span.start, 'end': span.end},
        ],
      });
    }
  }
  File('$dir/folio.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert({'cases': cases}),
  );
}
