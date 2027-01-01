/// Independent-reference input: production observations on the pinned LLCT
/// sample. Only ASCII alphabetic tokens are eligible in this pilot; R repeats
/// selection and normalization independently from the original frozen input.
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 2) throw ArgumentError('Expected CQP inputs.json and output JSON');
  final inputs = jsonDecode(File(args[0]).readAsStringSync()) as Map;
  final corpus = (inputs['corpora'] as List).singleWhere((c) => c['language'] == 'la') as Map;
  final forms = (corpus['forms'] as List).cast<String>();
  final sentences = (corpus['sentence_index'] as List).cast<int>();
  final refs = (corpus['refs'] as List).cast<String>();
  final docs = <Pack>[];
  final keys = <String>[];
  for (var p = 0; p < refs.length; p++) {
    final words = [
      for (var i = 0; i < forms.length; i++)
        if (sentences[i] == p && RegExp(r'^[A-Za-z]+$').hasMatch(forms[i])) forms[i],
    ];
    if (words.isEmpty) continue;
    final id = 'sentence-$p';
    final b = PackBuilder(PackInfo(
      id: id, title: id, language: 'la', licence: Licence.parse(corpus['licence'] as String),
      attribution: corpus['treebank'] as String, source: corpus['source'] as String,
      revision: corpus['revision'] as String,
    ))..passage(refs[p]);
    for (final word in words) {
      b.token(word);
    }
    docs.add(Pack.open(b.build()));
    keys.add(id);
  }
  if (docs.length < 4) throw StateError('Insufficient eligible sentences');
  final full = buildDocumentFeatureMatrix(docs, unit: FeatureUnit.word, maxFeatures: 0);
  final preset = commonFunctionWordsV1('la');
  final maxDocs = docs.length ~/ 2;
  final adaptiveExcluded = [
    for (var j = 0; j < full.features.length; j++)
      if (full.docFreq[j] < 2 || full.docFreq[j] > maxDocs) full.features[j],
  ]..sort();
  final target = Subcorpus.ofPacks('target', docs.sublist(0, docs.length ~/ 2));
  final ref = Subcorpus.ofPacks('reference', docs.sublist(docs.length ~/ 2));
  final policies = <Map<String,Object?>>[];
  for (final mode in ['none','preset','adaptive','combined']) {
    final usePreset = mode == 'preset' || mode == 'combined';
    final useAdaptive = mode == 'adaptive' || mode == 'combined';
    final matrixTerms = usePreset ? preset : const <String>[];
    final keynessTerms = [...matrixTerms, if (useAdaptive) ...adaptiveExcluded];
    final matrices = [
      for (final weighting in DfmWeighting.values)
        buildDocumentFeatureMatrix(docs, unit: FeatureUnit.word, maxFeatures: 0,
          weighting: weighting, excludeTerms: matrixTerms, minDocs: useAdaptive ? 2 : 1,
          maxDocs: useAdaptive ? maxDocs : null),
    ];
    final dfm = matrices.first;
    final keyness = corpusKeyness(target, ref, unit: FeatureUnit.word, minTargetCount: 1,
      minTotalCount: 1, limit: full.features.length, excludeTerms: keynessTerms);
    policies.add({
      'policy': mode, 'matrix_exclusions': matrixTerms, 'resolved_keyness_exclusions': keynessTerms,
      'min_docs': useAdaptive ? 2 : 1, 'max_docs': useAdaptive ? maxDocs : null,
      'features': dfm.features, 'doc_freq': dfm.docFreq,
      'documents': [for (final d in dfm.documents) {'id':d.id,'tokens':d.tokens}],
      'matrices': {
        for (final m in matrices) m.weighting.name: [
          for (var i=0;i<m.documents.length;i++) [
            for (var j=0;j<m.features.length;j++) m.valueAt(i,j),
          ],
        ],
      },
      'keyness': {
        'target_tokens': keyness.targetTokens, 'reference_tokens': keyness.referenceTokens,
        'items': [
          for (final row in keyness.items) {
            'term':row.term, 'target_count':row.targetCount,'reference_count':row.referenceCount,
            'g2':row.logLikelihood,'log_ratio':row.logRatio,
          },
        ],
      },
    });
  }
  File(args[1]).writeAsStringSync(jsonEncode({
    'protocol':'study17-historical-ascii-latin-feature-selection-v1',
    'sample_sha256':corpus['sample_sha256'],
    'raw_sample_tokens': forms.length,
    'eligible_tokens': full.documents.fold<int>(0,(n,d)=>n+d.tokens),
    'documents':keys,
    'policies':policies,
  }));
}
