import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureTerminologyLoaded);

  test('all pilotReceptionLinks reference valid canonical SCH-04 work IDs and have citations', () {
    final graph = ReceptionGraph();
    expect(graph.links.length, greaterThanOrEqualTo(24));
    expect(graph.links.map((l) => l.id).toSet().length, graph.links.length);

    for (final l in graph.links) {
      expect(
        lookupScholarlyWork(l.sourceWorkId),
        isNotNull,
        reason: 'Unknown sourceWorkId ${l.sourceWorkId} on ${l.id}',
      );
      expect(
        lookupScholarlyWork(l.targetWorkId),
        isNotNull,
        reason: 'Unknown targetWorkId ${l.targetWorkId} on ${l.id}',
      );
      expect(l.evidence, isNotEmpty, reason: 'Missing evidence on ${l.id}');
      expect(l.citation, isNotEmpty, reason: 'Missing citation on ${l.id}');
      expect(l.status, ReceptionReviewStatus.reviewed);
    }
  });

  test(
    'traceFrom follows multi-hop Aristotelian -> Avicenna -> Ghazali -> Averroes chain safely',
    () {
      final graph = ReceptionGraph();
      final chain = graph.traceFrom('work:aristotle/metaphysics', maxDepth: 4, onlyReviewed: true);
      final ids = chain.map((l) => l.id).toSet();
      expect(
        ids,
        containsAll([
          'rec-aristotle-metaphysics-shifa',
          'rec-shifa-de-ente',
          'rec-shifa-tahafut-ghazali',
          'rec-tahafut-ghazali-rushd',
          'rec-aristotle-metaphysics-scg',
          'rec-shifa-isharat',
        ]),
      );
    },
  );

  test('lookup resolves multilingual titles and JSON round-trip preserves review status', () {
    final graph = ReceptionGraph(
      links: [
        ...pilotReceptionLinks,
        const ReceptionLink(
          id: 'rec-candidate-test',
          sourceWorkId: 'work:asvaghosa/buddhacarita',
          targetWorkId: 'work:al-ghazali/ihya-ulum-al-din',
          relation: ReceptionRelationKind.reception,
          status: ReceptionReviewStatus.candidate,
          sourceLanguage: 'sa',
          targetLanguage: 'ar',
          evidence: 'Unreviewed thematic parallel',
        ),
      ],
    );

    final guide = graph.lookup('מורה נבוכים', onlyReviewed: true);
    expect(guide.work?.id, 'work:maimonides/guide-for-the-perplexed');
    expect(graph.lookup('Dux neutrorum').work?.id, 'work:maimonides/guide-for-the-perplexed');
    expect(
      guide.links.map((l) => l.id),
      containsAll([
        'rec-guide-ibn-tibbon',
        'rec-guide-dux-neutrorum',
        'rec-guide-summa-contra-gentiles',
        'rec-guide-summa-theologiae',
      ]),
    );

    // Reviewed filter excludes unreviewed candidate links.
    expect(graph.forWork('work:asvaghosa/buddhacarita', onlyReviewed: false), hasLength(1));
    expect(graph.forWork('work:asvaghosa/buddhacarita', onlyReviewed: true), isEmpty);

    final rt = ReceptionGraph.fromJson(graph.toJson());
    expect(rt.links, hasLength(graph.links.length));
    expect(
      rt.forWork('work:asvaghosa/buddhacarita').single.status,
      ReceptionReviewStatus.candidate,
    );
  });

  test(
    'SCH-10 × SCH-03: 42+ reviewed links and traceTerminology maps concepts across reception hops',
    () {
      final graph = ReceptionGraph();
      expect(graph.links.length, greaterThanOrEqualTo(42));

      // Aristotle De anima → al-Fārābī On the Intellect → Maimonides Guide → Ibn Tibbon Hebrew → Latin → French
      final bridge = graph.traceTerminology(
        'work:aristotle/de-anima',
        TerminologyConcordance(),
        conceptQuery: 'active intellect',
      );
      expect(bridge.languages, containsAll(['grc', 'ar', 'jrb', 'he', 'la', 'fr']));
      expect(bridge.concepts, hasLength(1));
      final forms = bridge.concepts.single.formsByLanguage;
      expect(forms['grc'], contains('νοῦς ποιητικός'));
      expect(forms['ar'], contains('العقل الفعّال'));
      expect(forms['jrb'], contains('אלעקל אלפעאל'));
      expect(forms['he'], contains('השכל הפועל'));
      expect(forms['la'], contains('intellectus agens'));
      expect(forms['fr'], contains('intellect agent'));

      // Expanded 62+ links cover Porphyry Isagoge (grc -> syc -> ar -> he -> la),
      // Maimonides -> Gersonides -> Crescas -> Spinoza, and Anselm -> Descartes -> Kant.
      expect(graph.links.length, greaterThanOrEqualTo(62));
      final isagogeBridge = graph.traceTerminology(
        'work:porphyry/isagoge',
        TerminologyConcordance(),
        conceptQuery: 'genus',
      );
      expect(isagogeBridge.languages, containsAll(['grc', 'syc', 'ar', 'he', 'la']));
      expect(isagogeBridge.concepts.single.formsByLanguage['syc'], contains('ܓܢܣܐ'));
      expect(isagogeBridge.concepts.single.formsByLanguage['ar'], contains('الجنس'));

      final jewishToSpinoza = graph.traceFrom(
        'work:maimonides/guide-for-the-perplexed',
        maxDepth: 4,
      );
      expect(
        jewishToSpinoza.map((l) => l.targetWorkId),
        containsAll([
          'work:gersonides/milhamot-hashem',
          'work:hasdai-crescas/or-hashem',
          'work:spinoza/ethica',
        ]),
      );

      final ontologicalChain = graph.traceFrom('work:anselm-of-canterbury/proslogion', maxDepth: 3);
      expect(
        ontologicalChain.map((l) => l.targetWorkId),
        containsAll(['work:descartes/meditationes', 'work:kant/kritik-der-reinen-vernunft']),
      );

      // SCH-03 × SCH-04 × SCH-10: resolveLocusWorkId & ReceptionGraph.linksForConcept.
      expect(resolveLocusWorkId('Aristotle, De anima III.5'), 'work:aristotle/de-anima');
      expect(resolveLocusWorkId('Porphyry, Isagoge 2.15'), 'work:porphyry/isagoge');
      expect(resolveLocusWorkId('Kant, KrV A248/B305'), 'work:kant/kritik-der-reinen-vernunft');
      expect(resolveLocusWorkId('Śaṅkara, BSB I.1.1'), 'work:shankara/brahmasutrabhashya');

      final genus = TerminologyConcordance().concepts.firstWhere((c) => c.id == 'genus-genos');
      final genusLinks = graph.linksForConcept(genus);
      expect(
        genusLinks.map((l) => l.id),
        containsAll([
          'rec-porphyry-isagoge-boethius-latin',
          'rec-porphyry-isagoge-syriac-athanasius',
          'rec-porphyry-isagoge-arabic-dimashqi',
        ]),
      );
    },
  );

  test(
    'CAT-06: directional base-work/derivative/translation view handles gloss, verseAdaptation, continuation, unresolved external base works, and SearchScope export',
    () {
      final graph = ReceptionGraph(
        links: [
          ...pilotReceptionLinks,
          const ReceptionLink(
            id: 'cat06-ext-gloss',
            sourceWorkId: 'external:qutb-al-din-al-razi/tahrir-al-qawaid',
            targetWorkId: 'work:ibn-sina/al-isharat-wa-l-tanbihat',
            relation: ReceptionRelationKind.gloss,
            status: ReceptionReviewStatus.editorial,
            sourceLanguage: 'ar',
            targetLanguage: 'ar',
            externalSourceTitle: 'Tahrir al-qawaid al-mantiqiyya (external commentary)',
            agent: 'al-Sayyid al-Sharif al-Jurjani',
            date: 'c. 1400',
            evidence: 'Marginal gloss (hashiya) engaging an external logical commentary.',
          ),
          const ReceptionLink(
            id: 'cat06-verse-adapt',
            sourceWorkId: 'work:ibn-sina/al-isharat-wa-l-tanbihat',
            targetWorkId: 'external:didactic/urjuza-isharat',
            relation: ReceptionRelationKind.verseAdaptation,
            status: ReceptionReviewStatus.candidate,
            sourceLanguage: 'ar',
            targetLanguage: 'ar',
            externalTargetTitle: 'Didactic Urjuza on al-Isharat',
            evidence: 'Candidate didactic verse adaptation awaiting scholarly review.',
          ),
          const ReceptionLink(
            id: 'cat06-continuation',
            sourceWorkId: 'work:thomas-aquinas/summa-theologiae',
            targetWorkId: 'external:reginald-of-piperno/supplementum-tertiae-partis',
            relation: ReceptionRelationKind.continuation,
            status: ReceptionReviewStatus.reviewed,
            sourceLanguage: 'la',
            targetLanguage: 'la',
            externalTargetTitle: 'Supplementum Tertiae Partis',
            agent: 'Reginald of Piperno',
            date: 'c. 1274',
            evidence:
                'Continuation compiled from Aquinas’s Sentences commentary to complete Summa III.',
            citation: 'Summa theologiae, Supplementum (Leonine ed.)',
          ),
        ],
      );

      final installed = [
        PackInfo(
          id: 'isharat-ar',
          title: 'al-Isharat wa-l-tanbihat',
          author: 'Ibn Sina',
          language: 'ar',
          references: 'plain',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          revision: 'rev-isharat',
        ),
        PackInfo(
          id: 'shifa-ar',
          title: 'Kitab al-Shifa',
          author: 'Ibn Sina',
          language: 'ar',
          references: 'plain',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          revision: 'rev-shifa',
        ),
      ];

      final view = graph.relationsFor(
        'work:ibn-sina/al-isharat-wa-l-tanbihat',
        installed: installed,
      );
      // Base works include Kitab al-Shifa (canonical) + unresolved external gloss base work.
      expect(view.baseWorks.map((n) => n.relatedWorkId), contains('work:ibn-sina/kitab-al-shifa'));
      expect(view.unresolvedExternalBaseWorks, hasLength(1));
      expect(
        view.unresolvedExternalBaseWorks.single.relatedTitle,
        'Tahrir al-qawaid al-mantiqiyya (external commentary)',
      );
      expect(view.unresolvedExternalBaseWorks.single.link.relation, ReceptionRelationKind.gloss);

      // Derivatives include candidate verse adaptation with explicit review status.
      expect(
        view.derivatives.any((n) => n.link.relation == ReceptionRelationKind.verseAdaptation),
        isTrue,
      );

      // Translations of Maimonides Guide stay strictly in translations (never mixed into derivatives).
      final guideView = graph.relationsFor('work:maimonides/guide-for-the-perplexed');
      expect(guideView.translations, isNotEmpty);
      expect(
        guideView.derivatives.any((n) => n.link.relation == ReceptionRelationKind.translation),
        isFalse,
      );

      // Continuation on Summa Theologiae shows under derivatives.
      final summaView = graph.relationsFor('work:thomas-aquinas/summa-theologiae');
      expect(
        summaView.derivatives.any(
          (n) =>
              n.link.relation == ReceptionRelationKind.continuation &&
              n.relatedTitle == 'Supplementum Tertiae Partis',
        ),
        isTrue,
      );

      // Export related works as a CAT-07 SearchScope with explicit non-assertion disclaimer.
      final scope = view.toSearchScope(installed: installed);
      expect(scope.editionIds, containsAll(['isharat-ar', 'shifa-ar']));
      expect(scope.pinnedRevisions['isharat-ar'], 'rev-isharat');
      expect(scope.description, contains('without asserting paragraph alignment'));

      // Roundtrip preserves externalSourceTitle / externalTargetTitle and new relation kinds.
      final rt = ReceptionGraph.fromJson(graph.toJson());
      final rtView = rt.relationsFor('work:ibn-sina/al-isharat-wa-l-tanbihat');
      expect(rtView.unresolvedExternalBaseWorks, hasLength(1));
      expect(
        rtView.derivatives.any((n) => n.link.relation == ReceptionRelationKind.verseAdaptation),
        isTrue,
      );
    },
  );

  test(
    'SCH-03 × SCH-04 resolveLocusWorkId maps canonical abbreviations across the 200-concept registry',
    () {
      expect(resolveLocusWorkId('Plato, Rep. IV'), 'work:plato/republic');
      expect(
        resolveLocusWorkId('Proclus, Elem. Theol. 25–39'),
        'work:proclus/elements-of-theology',
      );
      expect(resolveLocusWorkId('Aristotle, De an. II.3 414a29'), 'work:aristotle/de-anima');
      expect(resolveLocusWorkId('Ibn ʿArabī, Fuṣūṣ'), 'work:ibn-arabi/fusus-al-hikam');
      expect(resolveLocusWorkId('Ibn Sīnā, Shifāʾ Nafs I.5'), 'work:ibn-sina/kitab-al-shifa');
      expect(
        resolveLocusWorkId('Suhrawardī, Ḥikmat al-ishrāq II'),
        'work:suhrawardi/hikmat-al-ishraq',
      );
      expect(resolveLocusWorkId('Hobbes, Leviathan XIII'), 'work:thomas-hobbes/leviathan');
      expect(
        resolveLocusWorkId('Maimonides, Millot ha-Higgayon 8'),
        'work:maimonides/millot-ha-higgayon',
      );
      expect(resolveLocusWorkId('Aristotle, De caelo I.10 279b4'), 'work:aristotle/de-caelo');
      expect(resolveLocusWorkId('Kant, KpV AA V.29'), 'work:kant/kritik-der-praktischen-vernunft');
      expect(
        resolveLocusWorkId('Hegel, Wissenschaft der Logik'),
        'work:hegel/wissenschaft-der-logik',
      );
      expect(pilotReceptionLinks.length, greaterThanOrEqualTo(150));
      expect(
        pilotReceptionLinks.map((l) => l.id),
        containsAll([
          'rec-patanjali-yogasutra-al-biruni',
          'rec-galen-natural-faculties-hunayn-arabic',
          'rec-hume-treatise-kant-krv',
          'rec-aristotle-da-alexander-da',
          'rec-philoponus-sina-shifa-physics',
          'rec-miskawayh-tusi-akhlaq',
          'rec-dignaga-dharmakirti-pv',
          'rec-ashari-luma-rushd-kashf',
          'rec-parmenides-plato-sophist',
          'rec-epicurus-lucretius-drn',
          'rec-dionysius-eriugena-periphyseon',
          'rec-eriugena-cusa-docta-ignorantia',
          'rec-bhartrhari-dignaga-ps',
          'rec-shankara-ramanuja-sribhashya',
          'rec-descartes-husserl-ideen',
          'rec-maimonides-guide-weiss-german',
          'plato-timaeus->alcinous-didaskalikos-compendium',
          'plotinus-enneads->ficino-theologia-platonica-reception',
          'cusanus-docta-ignorantia->pico-oratio-reception',
          'aristotle-de-int->frege-sinn-und-bedeutung-reception',
          'al-farabi-virtuous-city->ibn-bajja-tadbir-reception',
          'pseudo-dionysius-dn->grosseteste-de-luce-reception',
          'husserl-ideen->heidegger-sein-und-zeit-reception',
          'heidegger-sein-und-zeit->gadamer-wahrheit-und-methode-reception',
          'kant-grundlegung->rawls-theory-of-justice-reception',
          'dionysius-dn->maximus-ambigua-commentary',
          'maximus-ambigua->eriugena-periphyseon-translation',
          'erasmus-libero-arbitrio->luther-servo-arbitrio-refutation',
          'heidegger-sz->sartre-etre-et-neant-reception',
          'heidegger-sz->derrida-grammatologie-reception',
          'eckhart-predigten->cusa-apologia-reception',
          'cusa-docta-ignorantia->bruno-de-la-causa-reception',
          'maximus-ambigua->palamas-triads-reception',
          'husserl-ideen->levinas-totalite-et-infini-reception',
          'philoponus-in-physica->buridan-quaestiones-in-physicam-reception',
          'aquinas-st->grotius-de-iure-belli-reception',
          'hobbes-leviathan->locke-two-treatises-refutation',
          'locke-two-treatises->mill-on-liberty-reception',
          'aristotle-prior-analytics->peirce-collected-papers-reception',
          'leibniz-theodicee->kripke-naming-and-necessity-reception',
        ]),
      );
      expect(
        resolveLocusWorkId('Alexander of Aphrodisias, De anima 82'),
        'work:alexander-of-aphrodisias/de-anima',
      );
      expect(resolveLocusWorkId('Dignāga, Pramāṇasamuccaya I.3'), 'work:dignaga/pramanasamuccaya');
      expect(resolveLocusWorkId('Maimonides, Eight Chapters 4'), 'work:maimonides/eight-chapters');
      expect(
        resolveLocusWorkId('John Scottus Eriugena, Periphyseon I.441A'),
        'work:john-scottus-eriugena/periphyseon',
      );
      expect(resolveLocusWorkId('Bhartṛhari, Vākyapadīya II'), 'work:bhartrhari/vakyapadiya');
      expect(resolveLocusWorkId('Rāmānuja, Śrībhāṣya I.1.1'), 'work:ramanuja/sribhashya');
      expect(resolveLocusWorkId('Husserl, Ideas I §31'), 'work:edmund-husserl/ideen');
      expect(resolveLocusWorkId('Al-Ghazālī, Mustaṣfā I'), 'work:al-ghazali/al-mustasfa');
      expect(
        resolveLocusWorkId('Frege, Über Sinn und Bedeutung'),
        'work:gottlob-frege/uber-sinn-und-bedeutung',
      );
      expect(resolveLocusWorkId('Alcinous, Didaskalikos 10'), 'work:alcinous/didaskalikos');
      expect(resolveLocusWorkId('Seneca, De vita beata 4'), 'work:seneca/de-vita-beata');
      expect(
        resolveLocusWorkId('Hegel, Grundlinien der Philosophie des Rechts §27'),
        'work:hegel/philosophy-of-right',
      );
      expect(
        resolveLocusWorkId('Meister Eckhart, Deutsche Predigten 2'),
        'work:meister-eckhart/deutsche-predigten',
      );
      expect(
        resolveLocusWorkId('Heidegger, Sein und Zeit §32'),
        'work:martin-heidegger/sein-und-zeit',
      );
      expect(
        resolveLocusWorkId('Wittgenstein, Philosophische Untersuchungen §66'),
        'work:ludwig-wittgenstein/philosophical-investigations',
      );
      expect(
        resolveLocusWorkId('John Rawls, A Theory of Justice III'),
        'work:john-rawls/a-theory-of-justice',
      );
      expect(
        resolveLocusWorkId('Karl Popper, Logik der Forschung I'),
        'work:karl-popper/logik-der-forschung',
      );
      expect(
        resolveLocusWorkId('Maximus the Confessor, Ambigua 7'),
        'work:maximus-confessor/ambigua',
      );
      expect(resolveLocusWorkId('Sartre, L’Être et le Néant I.2'), 'work:sartre/etre-et-neant');
      expect(
        resolveLocusWorkId('Habermas, Theorie des kommunikativen Handelns'),
        'work:habermas/theorie-des-kommunikativen-handelns',
      );
      expect(
        resolveLocusWorkId('Derrida, De la grammatologie'),
        'work:derrida/de-la-grammatologie',
      );
      expect(
        resolveLocusWorkId('Nicholas of Cusa, De coniecturis I.11'),
        'work:nicholas-of-cusa/de-coniecturis',
      );
      expect(
        resolveLocusWorkId('Nicholas of Cusa, De visione Dei 9'),
        'work:nicholas-of-cusa/de-visione-dei',
      );
      expect(
        resolveLocusWorkId('Nicholas of Cusa, De li non aliud 1'),
        'work:nicholas-of-cusa/de-li-non-aliud',
      );
      expect(resolveLocusWorkId('Gregory Palamas, Triads III.2'), 'work:gregory-palamas/triads');
      expect(
        resolveLocusWorkId('Levinas, Totalité et Infini'),
        'work:emmanuel-levinas/totalite-et-infini',
      );
      expect(
        resolveLocusWorkId('Aristotle, Sophistici Elenchi 166a6'),
        'work:aristotle/sophistici-elenchi',
      );
      expect(resolveLocusWorkId('Plato, Euthyphro 10a'), 'work:plato/euthyphro');
      expect(resolveLocusWorkId('Cicero, Topica 2.7'), 'work:cicero/topica');
      expect(
        resolveLocusWorkId('Descartes, Discours de la méthode IV'),
        'work:descartes/discours-de-la-methode',
      );
      expect(
        resolveLocusWorkId('Locke, Two Treatises II.8'),
        'work:john-locke/two-treatises-of-government',
      );
      expect(resolveLocusWorkId('Mill, On Liberty I'), 'work:john-stuart-mill/on-liberty');
      expect(
        resolveLocusWorkId('Peirce, Collected Papers 5.171'),
        'work:charles-sanders-peirce/collected-papers',
      );
      expect(
        resolveLocusWorkId('Kripke, Naming and Necessity I'),
        'work:saul-kripke/naming-and-necessity',
      );
      expect(pilotPhilosophicalTerms.every((c) => c.loci.isNotEmpty), isTrue);
      final resolvedConcepts = pilotPhilosophicalTerms
          .where((c) => c.loci.any((l) => resolveLocusWorkId(l) != null))
          .length;
      expect(resolvedConcepts, greaterThanOrEqualTo(485));
    },
  );

  test('SCH-10 exports reception links to TSV, Markdown, GraphML, and Graphviz DOT', () {
    final graph = ReceptionGraph();
    final chain = graph.traceFrom('work:aristotle/de-anima', onlyReviewed: true);
    expect(chain, isNotEmpty);

    final tsv = exportReceptionTsv(chain);
    expect(
      tsv,
      startsWith('id\tsource_work_id\tsource_language\trelation\tstatus\ttarget_work_id\t'),
    );
    expect(tsv, contains('work:aristotle/de-anima'));

    final md = exportReceptionMarkdown(chain, title: 'De anima');
    expect(md, contains('# Translation & Reception: De anima'));
    expect(md, contains('| Source | Relation | Target | Agent / Date | Status | Citation |'));
    expect(md, contains('De anima (`grc`)'));

    final gml = exportReceptionGraphMl(chain);
    expect(gml, startsWith('<?xml version="1.0" encoding="UTF-8"?>'));
    expect(gml, contains('<graphml xmlns="http://graphml.graphdrawing.org/xmlns">'));
    expect(gml, contains('<node id="work:aristotle/de-anima">'));
    expect(gml, contains('</graphml>'));

    final dot = exportReceptionDot(chain);
    expect(dot, startsWith('digraph reception_graph {'));
    expect(dot, contains('"work:aristotle/de-anima" ->'));
    expect(dot.trimRight(), endsWith('}'));
  });
}
