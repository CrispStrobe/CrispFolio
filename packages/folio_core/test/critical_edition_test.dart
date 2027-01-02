import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'CriticalEdition builds all 4 apparatus streams and exports Typst, reledmac, and Web Edition',
    () {
      final collation = collateMultipleWitnesses([
        const WitnessInput('A', ['In', 'principio', 'creavit', 'Deus', 'caelum']),
        const WitnessInput('B', ['In', 'principio', 'fecit', 'Deus', 'caelum']),
        const WitnessInput('C', ['In', 'principio', 'creavit', 'Deus', 'celum']),
      ], language: 'la');

      final info = PackInfo(
        id: 'crit.test',
        title: 'Genesis 1:1 Critical Edition',
        author: 'Moses',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'CrispFolio Test',
        source: 'none',
      );
      final builder = collation.toPackBuilder(info, ref: 'GEN.1.1');

      // Add apparatus fontium from a reuse match, a testimonium, and commentary.
      addFontiumAnnotation(
        builder,
        const ReuseMatch(
          sourceId: 'jhn',
          targetId: 'crit.test',
          sourceStart: 0,
          sourceEnd: 2,
          targetStart: 0,
          targetEnd: 2,
          sourceRef: 'JHN.1.1',
          targetRef: 'GEN.1.1',
          sourceText: 'In principio',
          targetText: 'In principio',
          score: 8.0,
          identity: 1.0,
          tier: 'verbatim',
          alignedTokens: 2,
        ),
      );
      addTestimoniumAnnotation(
        builder,
        start: 0,
        end: 4,
        witness: 'Augustinus Conf. XI',
        text: 'cit. Aug. Conf. 11.3',
      );
      builder.annotations.add(
        Annotation('note', 2, 3, {'text': 'See discussion of creavit vs fecit.'}),
      );

      final pack = Pack.open(builder.build());
      final edition = CriticalEdition.fromPack(pack);

      expect(edition.stream(ApparatusStream.criticus), isNotEmpty);
      expect(edition.stream(ApparatusStream.fontium), hasLength(1));
      expect(edition.stream(ApparatusStream.testimoniorum), hasLength(1));
      expect(edition.stream(ApparatusStream.commentary), hasLength(1));

      // Typst export contains all 4 streams and Conspectus Siglorum.
      final typst = exportTypstCritical(edition);
      expect(typst, contains('= Genesis 1:1 Critical Edition'));
      expect(typst, contains('== Conspectus Siglorum'));
      expect(typst, contains('_Crit._'));
      expect(typst, contains('_Font._'));
      expect(typst, contains('_Test._'));
      expect(typst, contains('_Comm._'));

      // LaTeX reledmac export uses \Afootnote..\Dfootnote.
      final tex = exportReledmacCritical(edition);
      expect(tex, contains(r'\usepackage[series={A,B,C,D}]{reledmac}'));
      expect(tex, contains(r'\Afootnote{'));
      expect(tex, contains(r'\Bfootnote{'));
      expect(tex, contains(r'\Cfootnote{'));
      expect(tex, contains(r'\Dfootnote{'));

      // Interactive standalone Web Edition HTML contains embedded JSON, toggles, witness switcher, and vector SVG stemma (DH-51).
      final html = exportWebEdition(edition);
      expect(html, contains('<!DOCTYPE html>'));
      expect(html, contains('Genesis 1:1 Critical Edition'));
      expect(html, contains('value="criticus"'));
      expect(html, contains('value="fontium"'));
      expect(html, contains('id="wit"'));
      expect(html, contains('<svg '));
      expect(html, contains('CI='));
      expect(html, contains('fecit'));
    },
  );

  test('buildCitationGraph unifies TEI citations, fontes, testimonia, and reuse (DH-27)', () {
    final info = PackInfo(
      id: 'aug.conf',
      title: 'Confessiones',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
    );
    final b = PackBuilder(info)
      ..passage('1.1')
      ..token('In')
      ..token('principio')
      ..token('Gen.')
      ..token('1:1');
    b.annotations.add(
      Annotation(teiStructureType, 2, 4, {'tag': 'bibl', 'corresp': 'vul.gen.1.1'}),
    );
    b.annotations.add(
      Annotation('fontes', 0, 2, {'source': 'vul.jhn', 'source_ref': '1.1', 'text': 'John 1:1'}),
    );
    addTestimoniumAnnotation(
      b,
      start: 0,
      end: 2,
      witness: 'aquinas.st',
      text: 'Summa I.1',
      sourceRef: 'I.1',
    );
    final pack = Pack.open(b.build());

    final graph = buildCitationGraph(
      [pack],
      reuseMatches: const [
        ReuseMatch(
          sourceId: 'cicero.off',
          targetId: 'aug.conf',
          sourceStart: 0,
          sourceEnd: 3,
          targetStart: 0,
          targetEnd: 3,
          sourceRef: '1.1',
          targetRef: '1.1',
          sourceText: 'In principio',
          targetText: 'In principio',
          score: 5.0,
          identity: 1.0,
          tier: 'verbatim',
          alignedTokens: 2,
        ),
      ],
    );
    expect(
      graph.edges.map((e) => e.kind),
      containsAll(['tei-cit', 'fontes', 'testimonium', 'reuse']),
    );
    expect(graph.topCited(), isNotEmpty);
    expect(graph.toGraphMl(), contains('<graphml'));
    expect(graph.toDot(), contains('digraph CitationNetwork'));
    expect(graph.toCsv(), contains('source,target,kind,weight,sample_refs'));
  });

  test('updatePackWithApparatus persists all 4 streams into CriticalEdition (DH-30)', () {
    final info = PackInfo(
      id: 'cte.edit',
      title: 'CTE Interactive Edit',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'none',
    );
    final b = PackBuilder(info)
      ..passage('1.1')
      ..token('In')
      ..token('principio')
      ..token('creavit')
      ..token('Deus');
    var pack = Pack.open(b.build());

    pack = Pack.open(
      updatePackWithApparatus(
        pack,
        stream: ApparatusStream.criticus,
        start: 2,
        end: 3,
        text: 'fecit',
        witnesses: 'B C',
        category: 'lexical',
      ).build(),
    );
    pack = Pack.open(
      updatePackWithApparatus(
        pack,
        stream: ApparatusStream.fontium,
        start: 0,
        end: 2,
        text: 'Gen 1:1',
        sourceRef: 'GEN.1.1',
      ).build(),
    );
    pack = Pack.open(
      updatePackWithApparatus(
        pack,
        stream: ApparatusStream.testimoniorum,
        start: 0,
        end: 4,
        text: 'Aug. Conf. XI.3',
        witnesses: 'Aug.',
      ).build(),
    );
    pack = Pack.open(
      updatePackWithApparatus(
        pack,
        stream: ApparatusStream.commentary,
        start: 3,
        end: 4,
        text: 'Subject in emphatic final position.',
      ).build(),
    );

    final ed = CriticalEdition.fromPack(pack);
    expect(ed.stream(ApparatusStream.criticus).any((e) => e.body.contains('fecit')), isTrue);
    expect(ed.stream(ApparatusStream.fontium).any((e) => e.body.contains('Gen 1:1')), isTrue);
    expect(
      ed.stream(ApparatusStream.testimoniorum).any((e) => e.body.contains('Aug. Conf. XI.3')),
      isTrue,
    );
    expect(
      ed.stream(ApparatusStream.commentary).any((e) => e.body.contains('emphatic final')),
      isTrue,
    );
    expect(exportReledmacCritical(ed), contains(r'\Afootnote'));
    expect(exportReledmacCritical(ed), contains(r'\Dfootnote'));
  });
}
