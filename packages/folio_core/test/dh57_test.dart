import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(String id, String title) => PackInfo(
  id: id,
  title: title,
  language: 'la',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test',
  source: 'test',
);

const _scholasticConllu = '''
# sent_id = 1.1
1\tRatio\tratio\tNOUN\t_\tCase=Nom|Gender=Fem|Number=Sing\t2\tnsubj:pass\t_\t_
2\tdicitur\tdico\tVERB\t_\tMood=Ind|Tense=Pres|VerbForm=Fin|Voice=Pass\t0\troot\t_\t_
3\tquod\tquod\tSCONJ\t_\t_\t5\tmark\t_\t_
4\tveritas\tveritas\tNOUN\t_\tCase=Nom|Gender=Fem|Number=Sing\t5\tnsubj:pass\t_\t_
5\tcognoscitur\tcognosco\tVERB\t_\tMood=Ind|Tense=Pres|VerbForm=Fin|Voice=Pass\t2\tccomp\t_\t_
6\t.\t.\tPUNCT\t_\t_\t2\tpunct\t_\t_

# sent_id = 1.2
1\tForma\tforma\tNOUN\t_\tCase=Nom|Gender=Fem|Number=Sing\t2\tnsubj:pass\t_\t_
2\tdicitur\tdico\tVERB\t_\tMood=Ind|Tense=Pres|VerbForm=Fin|Voice=Pass\t0\troot\t_\t_
3\tquod\tquod\tSCONJ\t_\t_\t5\tmark\t_\t_
4\tmateria\tmateria\tNOUN\t_\tCase=Nom|Gender=Fem|Number=Sing\t5\tnsubj:pass\t_\t_
5\tmovetur\tmoveo\tVERB\t_\tMood=Ind|Tense=Pres|VerbForm=Fin|Voice=Pass\t2\tccomp\t_\t_
6\t.\t.\tPUNCT\t_\t_\t2\tpunct\t_\t_
''';

const _classicalConllu = '''
# sent_id = 1.1
1\tRex\trex\tNOUN\t_\tCase=Nom|Gender=Masc|Number=Sing\t3\tnsubj\t_\t_
2\turbem\turbs\tNOUN\t_\tCase=Acc|Gender=Fem|Number=Sing\t3\tobj\t_\t_
3\tvidit\tvideo\tVERB\t_\tMood=Ind|Tense=Past|VerbForm=Fin|Voice=Act\t0\troot\t_\t_
4\t.\t.\tPUNCT\t_\t_\t3\tpunct\t_\t_

# sent_id = 1.2
1\tDux\tdux\tNOUN\t_\tCase=Nom|Gender=Masc|Number=Sing\t3\tnsubj\t_\t_
2\tmilites\tmiles\tNOUN\t_\tCase=Acc|Gender=Masc|Number=Plur\t3\tobj\t_\t_
3\tducit\tduco\tVERB\t_\tMood=Ind|Tense=Pres|VerbForm=Fin|Voice=Act\t0\troot\t_\t_
4\t.\t.\tPUNCT\t_\t_\t3\tpunct\t_\t_
''';

void main() {
  group('DH-57 Morphosyntactic & Dependency Grammar Profiler', () {
    test(
      'computes UPOS/morph entropy, MDD/NDD, tree depth, branching, subordination & valency frames',
      () {
        final schol = Pack.open(
          parseConllu(_scholasticConllu, _info('schol', 'Scholastic')).build(),
        );
        final prof = profileCorpusGrammar([schol]);

        expect(prof.coverage.hasPos, isTrue);
        expect(prof.coverage.hasMorph, isTrue);
        expect(prof.coverage.hasSyntax, isTrue);
        expect(prof.coverage.posCoverage, closeTo(1.0, 1e-6));
        expect(prof.uposEntropyBits, greaterThan(1.0));
        expect(prof.morphBundleEntropyBits, greaterThan(0.5));
        expect(prof.passiveVoiceRatio, closeTo(1.0, 1e-6));
        expect(prof.finiteVerbRatio, closeTo(1.0, 1e-6));

        final syn = prof.syntax!;
        expect(syn.sentenceCount, 2);
        // Non-punct arcs per sentence: Ratio->dicitur(1), cognoscitur->dicitur(3), quod->cognoscitur(2), veritas->cognoscitur(1) => sum=7, 4 arcs => MDD=1.75
        expect(syn.meanDependencyDistance, closeTo(1.75, 1e-6));
        expect(syn.normalizedDependencyDistance, greaterThan(0));
        expect(syn.maxTreeDepth, 2);
        expect(syn.subordinationRatio, closeTo(0.5, 1e-6)); // 2 ccomp / (2 root + 2 ccomp)

        // Valency frames: `ccomp + nsubj:pass` for dico (2) and `nsubj:pass` for cognosco/moveo (2)
        final dicoFrame = prof.valencyFrames.firstWhere((f) => f.frame == 'ccomp + nsubj:pass');
        expect(dicoFrame.count, 2);
        expect(dicoFrame.topVerbs.first.lemma, 'dico');
        expect(dicoFrame.examples.first.packId, 'schol');
        expect(dicoFrame.examples.first.ref, '1.1');

        // Single-verb filter restricts valency frames to dico only
        final filtered = profileCorpusGrammar([schol], verbFilter: 'dico');
        expect(filtered.valencyFrames.length, 1);
        expect(filtered.valencyFrames.first.frame, 'ccomp + nsubj:pass');

        expect(prof.toMarkdown(), contains('Dependency Syntax Complexity'));
        expect(prof.toCsv(), contains('valency,frame,ccomp + nsubj:pass'));
        expect(prof.toRScript(), contains('grammar_profile.csv'));
        expect(prof.toPythonScript(), contains('pd.read_csv'));
      },
    );

    test(
      'contrasts target vs. reference corpora with comparative syntactic & morphological keyness',
      () {
        final schol = Pack.open(
          parseConllu(_scholasticConllu, _info('schol', 'Scholastic')).build(),
        );
        final classLat = Pack.open(
          parseConllu(_classicalConllu, _info('class', 'Classical')).build(),
        );

        final cmp = profileCorpusGrammar([schol], referencePacks: [classLat]);
        expect(cmp.referencePackIds, ['class']);
        expect(cmp.contrasts, isNotEmpty);

        // Voice=Pass should be strongly overrepresented in scholastic vs. Voice=Act in classical
        final passContrast = cmp.contrasts.firstWhere(
          (c) => c.channel == 'morph' && c.feature == 'Voice=Pass',
        );
        expect(passContrast.logLikelihood, greaterThan(0));
        expect(passContrast.logRatio, greaterThan(0));

        final actContrast = cmp.contrasts.firstWhere(
          (c) => c.channel == 'morph' && c.feature == 'Voice=Act',
        );
        expect(actContrast.logLikelihood, lessThan(0));

        // Classical SOV is 100% head-final (verbs at end), whereas Scholastic has head-initial ccomp arcs
        final classProf = profileCorpusGrammar([classLat]);
        expect(classProf.syntax!.headFinalRatio, closeTo(1.0, 1e-6));
        expect(cmp.syntax!.headInitialRatio, greaterThan(0.0));
        expect(cmp.toMarkdown(), contains('Comparative Syntactic Keyness'));
      },
    );

    test(
      'discloses absent annotations honestly rather than fabricating zero syntactic complexity',
      () {
        final b = PackBuilder(_info('plain', 'Unparsed Plain Text'));
        b.passage('1.1');
        final words = ['in', 'principio', 'erat', 'verbum'];
        for (var i = 0; i < words.length; i++) {
          b.token(words[i], after: i == words.length - 1 ? '' : ' ');
        }
        final plain = Pack.open(b.build());

        final prof = profileCorpusGrammar([plain]);
        expect(prof.coverage.hasPos, isFalse);
        expect(prof.coverage.hasMorph, isFalse);
        expect(prof.coverage.hasSyntax, isFalse);
        expect(prof.syntax, isNull);
        expect(prof.uposEntropyBits, isNull);
        expect(prof.passiveVoiceRatio, isNull);
        expect(prof.warnings.length, greaterThanOrEqualTo(3));
        expect(prof.toMarkdown(), contains('withheld'));
      },
    );
  });
}
