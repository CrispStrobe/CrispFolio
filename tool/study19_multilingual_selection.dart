/// Observe production feature selection on four pinned multilingual FORM panels.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 2) throw ArgumentError('Expected input and observation JSON paths');
  final input = jsonDecode(File(args[0]).readAsStringSync()) as Map;
  final corpora = <Map<String, Object?>>[];
  for (final corpus in input['corpora'] as List) {
    final language = corpus['language'] as String;
    final docs = <Pack>[];
    final flags = <String>[];
    for (final (p, doc) in (corpus['documents'] as List).indexed) {
      final forms = (doc['forms'] as List).cast<String>();
      final eligible = (doc['eligible'] as List).cast<bool>();
      if (forms.length != eligible.length) throw StateError('Input eligibility is misaligned');
      final id = 'sentence-$p';
      final words = [for (var i = 0; i < forms.length; i++) if (eligible[i]) forms[i]];
      if (words.isEmpty) continue;
      final builder = PackBuilder(
        PackInfo(
          id: id,
          title: id,
          language: language,
          licence: Licence.parse(corpus['licence'] as String),
          attribution: corpus['treebank'] as String,
          source: corpus['source'] as String,
          revision: corpus['revision'] as String,
        ),
      )..passage(doc['ref'] as String);
      for (final word in words) {
        builder.token(word);
      }
      docs.add(Pack.open(builder.build()));
      flags.add(id);
    }
    if (docs.length < 4) throw StateError('Insufficient eligible documents: $language');
    final base = buildDocumentFeatureMatrix(docs, unit: FeatureUnit.word, maxFeatures: 0);
    final maxDocs = docs.length ~/ 2;
    final adaptive = [
      for (var j = 0; j < base.features.length; j++)
        if (base.docFreq[j] < 2 || base.docFreq[j] > maxDocs) base.features[j],
    ]..sort();
    final preset = commonFunctionWordsV1(language);
    final target = Subcorpus.ofPacks('target', docs.sublist(0, docs.length ~/ 2));
    final reference = Subcorpus.ofPacks('reference', docs.sublist(docs.length ~/ 2));
    final policies = <Map<String, Object?>>[];
    for (final mode in ['none', 'preset', 'adaptive', 'combined']) {
      final usePreset = mode == 'preset' || mode == 'combined';
      final useAdaptive = mode == 'adaptive' || mode == 'combined';
      final matrixTerms = usePreset ? preset : const <String>[];
      final keynessTerms = [...matrixTerms, if (useAdaptive) ...adaptive];
      final matrices = [
        for (final weighting in DfmWeighting.values)
          buildDocumentFeatureMatrix(
            docs,
            unit: FeatureUnit.word,
            maxFeatures: 0,
            weighting: weighting,
            excludeTerms: matrixTerms,
            minDocs: useAdaptive ? 2 : 1,
            maxDocs: useAdaptive ? maxDocs : null,
          ),
      ];
      final dfm = matrices.first;
      final keyness = corpusKeyness(
        target,
        reference,
        unit: FeatureUnit.word,
        minTargetCount: 1,
        minTotalCount: 1,
        limit: base.features.length,
        excludeTerms: keynessTerms,
      );
      policies.add({
        'policy': mode,
        'matrix_exclusions': matrixTerms,
        'resolved_keyness_exclusions': keynessTerms,
        'min_docs': useAdaptive ? 2 : 1,
        'max_docs': useAdaptive ? maxDocs : null,
        'features': dfm.features,
        'doc_freq': dfm.docFreq,
        'documents': [
          for (final d in dfm.documents) {'id': d.id, 'tokens': d.tokens},
        ],
        'matrices': {
          for (final m in matrices)
            m.weighting.name: [
              for (var i = 0; i < m.documents.length; i++)
                [for (var j = 0; j < m.features.length; j++) m.valueAt(i, j)],
            ],
        },
        'keyness': {
          'target_tokens': keyness.targetTokens,
          'reference_tokens': keyness.referenceTokens,
          'items': [
            for (final row in keyness.items)
              {
                'term': row.term,
                'target_count': row.targetCount,
                'reference_count': row.referenceCount,
                'g2': row.logLikelihood,
                'log_ratio': row.logRatio,
              },
          ],
        },
      });
    }
    corpora.add({
      'language': language,
      'sample_sha256': corpus['sample_sha256'],
      'documents': flags,
      'eligible_tokens': base.documents.fold<int>(0, (n, d) => n + d.tokens),
      'policies': policies,
    });
  }
  File(args[1]).writeAsStringSync(jsonEncode({'protocol': input['protocol'], 'corpora': corpora}));
}
