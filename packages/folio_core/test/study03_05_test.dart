import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String text, {
  String? edition,
  String licence = 'CC0-1.0',
  String? teiBiblTarget,
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id.toUpperCase(),
      language: 'la',
      edition: edition,
      licence: Licence.parse(licence),
      attribution: 'Test',
      source: 'test',
    ),
  );
  b.passage('1.1');
  final ws = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  for (var i = 0; i < ws.length; i++) {
    b.token(ws[i], after: i == ws.length - 1 ? '' : ' ');
  }
  if (teiBiblTarget != null && ws.isNotEmpty) {
    b.annotations.add(
      Annotation(teiStructureType, 0, ws.length, {'tag': 'bibl', 'corresp': teiBiblTarget}),
    );
  }
  return Pack.open(b.build());
}

void main() {
  group('STUDY-03: Interactive Research Notebooks', () {
    test(
      'ordered cells, command history, subcorpus counts, .folio round-trip & public redaction',
      () {
        final openPack = _pack('aug', 'deus gratia fides spiritus caritas pax', edition: '410');
        final restrictedPack = _pack(
          'nc_ms',
          'secret noncommercial wording never leaked',
          edition: '1250',
          licence: 'CC-BY-NC-4.0',
        );

        var nb = const ResearchNotebook(
          id: 'nb-grace',
          title: 'Grace & Charity Study',
          author: 'Scholar',
          createdAt: '2027-01-01',
        ).withPackReceipts([openPack, restrictedPack]);

        nb = nb
            .addCell(
              const NotebookCell(
                id: 'c1',
                kind: NotebookCellKind.narrative,
                title: 'Research Question',
                content: 'Trace gratia across patristic and scholastic witnesses.',
                privateNote: 'PRIVATE_DRAFT_NOTE_DO_NOT_PUBLISH',
              ),
            )
            .recordCommand('texts', origin: 'gui', appendCell: true, cellTitle: 'List texts')
            .addCell(
              const NotebookCell(
                id: 'c3',
                kind: NotebookCellKind.passage,
                title: 'Restricted Witness Passage',
                content: 'secret noncommercial wording never leaked',
                packId: 'nc_ms',
                ref: '1.1',
                citation: 'NC_MS 1.1',
              ),
            )
            .addCell(
              const NotebookCell(
                id: 'c4',
                kind: NotebookCellKind.note,
                title: 'Private Memo',
                content: 'PRIVATE_CELL_ONLY',
                isPrivate: true,
              ),
            )
            .saveSubcorpus(
              const NotebookSubcorpusSelection(
                name: 'gratia_patristic',
                query: 'gratia',
                includedIds: ['aug'],
                excludedIds: ['nc_ms'],
                includedHits: 12,
                excludedHits: 4,
                exclusionReasons: {'nc_ms': 'noncommercial licence'},
              ),
            );

        // JSON round-trip preserves everything internally
        final jsonFull = nb.toJson(includePrivate: true);
        final restored = ResearchNotebook.fromJson(jsonFull);
        expect(restored.cells.length, nb.cells.length);
        expect(restored.commandHistory.single.origin, 'gui');
        expect(restored.subcorpora.single.totalCandidates, 16);

        // Public export strips private notes, private cells, AND redacts restricted passage text
        final publicMd = nb.toMarkdown(includePrivate: false, packs: [openPack, restrictedPack]);
        expect(publicMd, isNot(contains('PRIVATE_DRAFT_NOTE_DO_NOT_PUBLISH')));
        expect(publicMd, isNot(contains('PRIVATE_CELL_ONLY')));
        expect(publicMd, isNot(contains('secret noncommercial wording never leaked')));
        expect(publicMd, contains('Restricted text omitted from public export'));
        expect(publicMd, contains('NC_MS 1.1'));
        expect(publicMd, contains('Methods Appendix'));
        expect(publicMd, contains('gratia_patristic'));

        final bundle = nb.toPublicBundle(includePrivate: false, packs: [openPack, restrictedPack]);
        final privacy = (bundle['privacy_summary'] as Map).cast<String, Object?>();
        expect(privacy['stripped_private_cells'], 1);
        expect(privacy['stripped_private_notes'], 1);
        expect(privacy['redacted_restricted_passages'], 1);
        expect(bundle['r_client'] as String, contains('http://127.0.0.1:7420'));
        expect(bundle['python_client'] as String, contains('urllib'));
        expect(jsonEncode(bundle), isNot(contains('PRIVATE_')));

        // .folio script round-trip
        final script = nb.toFolioScript(includePrivate: false);
        expect(script, isNot(contains('PRIVATE_CELL_ONLY')));
        expect(script, contains('texts'));
        final fromScript = ResearchNotebook.fromFolioScript(script);
        expect(fromScript.title, 'Grace & Charity Study');
        expect(fromScript.cells.where((c) => c.kind == NotebookCellKind.command), hasLength(1));
        expect(
          fromScript.cells.where((c) => c.kind == NotebookCellKind.command).first.command,
          'texts',
        );
      },
    );
  });

  group('STUDY-05: Intertextuality Network', () {
    test(
      'separates explicit, lexical, allusive, semantic & reviewed links with chronology, common sources & unmatched bridges',
      () {
        final bible = _pack('vul', 'in principio creavit deus caelum et terram', edition: '405');
        final aug = _pack(
          'aug',
          'in principio creavit deus caelum et terram',
          edition: '415',
          teiBiblTarget: 'lost_commentary:2.4',
        );
        final aquinas = _pack(
          'thom',
          'in principio creavit deus caelum et terram',
          edition: '1270',
        );
        final undated = _pack('anon', 'creavit deus mundum');

        final matches = <ReuseMatch>[
          const ReuseMatch(
            sourceId: 'vul',
            sourceRef: '1.1',
            sourceStart: 0,
            sourceEnd: 7,
            sourceText: 'in principio creavit deus caelum et terram',
            targetId: 'aug',
            targetRef: '1.1',
            targetStart: 0,
            targetEnd: 7,
            targetText: 'in principio creavit deus caelum et terram',
            score: 7.0,
            alignedTokens: 7,
            identity: 1.0,
            tier: 'verbatim',
          ),
          const ReuseMatch(
            sourceId: 'aug',
            sourceRef: '1.1',
            sourceStart: 0,
            sourceEnd: 7,
            sourceText: 'in principio creavit deus caelum et terram',
            targetId: 'thom',
            targetRef: '1.1',
            targetStart: 0,
            targetEnd: 7,
            targetText: 'in principio creavit deus caelum et terram',
            score: 5.5,
            alignedTokens: 5,
            identity: 0.72,
            tier: 'allusion',
            commonSource: 'vul',
          ),
          const ReuseMatch(
            sourceId: 'thom',
            sourceRef: '1.1',
            sourceStart: 0,
            sourceEnd: 4,
            sourceText: 'creavit deus caelum',
            targetId: 'anon',
            targetRef: '1.1',
            targetStart: 0,
            targetEnd: 3,
            targetText: 'creavit deus mundum',
            score: 0.85,
            alignedTokens: 3,
            identity: 0.67,
            tier: 'paraphrase',
          ),
        ];

        final adjudicated = mergeReviewerDecisions(const [
          ReviewerDecision(
            spanId: 's1',
            reviewer: 'alice',
            verdict: 'confirmed',
            sourceId: 'aug',
            sourceRef: '1.1',
            targetId: 'thom',
            targetRef: '1.1',
          ),
          ReviewerDecision(
            spanId: 's1',
            reviewer: 'bob',
            verdict: 'confirmed',
            sourceId: 'aug',
            sourceRef: '1.1',
            targetId: 'thom',
            targetRef: '1.1',
          ),
        ]);

        final net = buildIntertextualityNetwork(
          [bible, aug, aquinas, undated],
          reuseMatches: matches,
          adjudicated: adjudicated,
          commonSourceIds: const {'vul'},
        );

        // All 5 evidence channels remain strictly distinct!
        expect(net.evidenceCounts[IntertextEvidenceKind.explicitCitation], 1);
        expect(net.evidenceCounts[IntertextEvidenceKind.lexical], 1);
        expect(net.evidenceCounts[IntertextEvidenceKind.allusive], 1);
        expect(net.evidenceCounts[IntertextEvidenceKind.semantic], 1);
        expect(net.evidenceCounts[IntertextEvidenceKind.reviewed], 1);

        // Unmatched bridge surfaced honestly
        expect(net.unmatchedBridges, hasLength(1));
        expect(net.unmatchedBridges.single.citedTarget, 'lost_commentary:2.4');

        // Chronology & uncertain direction
        final lexEdge = net.edges.firstWhere(
          (e) => e.evidenceKind == IntertextEvidenceKind.lexical,
        );
        expect(lexEdge.directionStatus, IntertextDirectionStatus.chronological);
        expect(lexEdge.yearDelta, 10);

        final semEdge = net.edges.firstWhere(
          (e) => e.evidenceKind == IntertextEvidenceKind.semantic,
        );
        expect(semEdge.directionStatus, IntertextDirectionStatus.uncertainUndated);
        expect(semEdge.isUncertainDirection, isTrue);

        // Competing common sources
        final allEdge = net.edges.firstWhere(
          (e) => e.evidenceKind == IntertextEvidenceKind.allusive,
        );
        expect(allEdge.competingCommonSources, contains('vul'));

        // Filtering & CSV/GraphML/DOT round-trip
        final filtered = net.filtered(
          const IntertextFilter(
            evidenceKinds: {IntertextEvidenceKind.allusive, IntertextEvidenceKind.reviewed},
            commonSourceOnly: false,
          ),
        );
        expect(filtered.edges, hasLength(2));
        final csv = filtered.toCsv();
        expect(csv, contains('# filter='));
        expect(csv, contains('allusive'));
        expect(csv, contains('reviewed'));
        expect(csv, isNot(contains(',lexical,')));

        final graphMl = filtered.toGraphMl();
        expect(graphMl, contains('<graphml'));
        expect(graphMl, contains('g_filter'));
        expect(graphMl, contains('competing_common_sources'));

        final dot = net.toDot();
        expect(dot, contains('digraph IntertextualityNetwork'));
        expect(dot, contains('style=dashed'));
      },
    );
  });
}
