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

      // Interactive standalone Web Edition HTML contains embedded JSON, toggles, and stemma.
      final html = exportWebEdition(edition);
      expect(html, contains('<!DOCTYPE html>'));
      expect(html, contains('Genesis 1:1 Critical Edition'));
      expect(html, contains('value="criticus"'));
      expect(html, contains('value="fontium"'));
      expect(html, contains('Stemma (Neighbor-Joining)'));
    },
  );
}
