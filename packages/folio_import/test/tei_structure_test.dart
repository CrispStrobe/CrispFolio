import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final info = PackInfo(
    id: 'test.tei.struct',
    title: 'TEI Structure Fixture',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Fixture',
    source: 'none',
  );

  test('importTei preserves inline and cross-passage semantic TEI spans', () {
    const xml = '''
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <text>
    <body>
      <div n="1">
        <p n="1">Ut ait <persName ref="#aug">Augustinus</persName>:
          <cit type="biblical">
            <quote xml:lang="la">In principio erat Verbum</quote>
            (<bibl corresp="JHN.1.1">Ioan. 1,1</bibl>)
          </cit>.
          Sed Verbum hic extra <foreign xml:lang="grc">λόγος</foreign> dicitur.
        </p>
        <p n="2">Idem apud <placeName key="tgn,7000874">Roma</placeName>
          <ref target="#note1"/>:
          <cit type="biblical">
            <quote>Verbum caro factum est</quote>
            (<bibl corresp="JHN.1.14">Ioan. 1,14</bibl>)
          </cit>.
        </p>
      </div>
      <div n="2">
        <cit type="verse">
          <quote>
            <l n="1">Arma virumque cano</l>
            <l n="2">Troiae qui primus ab oris</l>
          </quote>
          <p n="3"><bibl corresp="VERG.AEN.1.1">Aen. 1,1</bibl></p>
        </cit>
      </div>
    </body>
  </text>
</TEI>''';

    final pack = Pack.open(importTei(xml, info, paragraphs: true).pack.build());
    final idx = StructureIndex.of(pack);

    // Notes/apparatus view stays clean of raw structural tags.
    for (var p = 0; p < pack.passageCount; p++) {
      expect(pack.annotationsOf(p).where((a) => a.type == teiStructureType), isEmpty);
    }

    // Inline elements preserved with attributes.
    final names = idx.byTag('persName');
    expect(names, hasLength(1));
    expect(names.single['ref'], '#aug');
    expect(names.single.textIn(pack), 'Augustinus');

    final foreign = idx.byTag('foreign');
    expect(foreign, hasLength(1));
    expect(foreign.single['lang'], 'grc');
    expect(foreign.single.textIn(pack), 'λόγος');

    final emptyRef = idx.byTag('ref');
    expect(emptyRef, hasLength(1));
    expect(emptyRef.single['target'], '#note1');
    expect(emptyRef.single.isPoint, isTrue);

    // Cross-passage verse <quote> and enclosing <cit>.
    final verseCits = idx.match(StructureSelector.parse('cit[type=verse]'));
    expect(verseCits, hasLength(1));
    expect(verseCits.single.textIn(pack), contains('Arma virumque cano'));
    expect(verseCits.single.textIn(pack), contains('Troiae qui primus ab oris'));
    expect(verseCits.single.textIn(pack), contains('Aen. 1,1'));

    final verseQuotes = idx.match(StructureSelector.parse('cit[type=verse]/quote'));
    expect(verseQuotes, hasLength(1));
    expect(verseQuotes.single.textIn(pack), 'Arma virumque cano Troiae qui primus ab oris');

    // Structural query: "Verbum" inside <quote> vs outside <quote>.
    final inQuote = Query.parse('in:quote verbum').run(pack);
    expect(inQuote, hasLength(2));
    expect(inQuote[0].spans, hasLength(1));
    expect(inQuote[1].spans, hasLength(1));

    final outsideQuote = Query.parse('-in:quote verbum').run(pack);
    expect(outsideQuote, hasLength(1));
    expect(outsideQuote.single.passage, 0);
    expect(outsideQuote.single.spans, hasLength(1));

    // Structured citation aggregation across inline and cross-passage <cit>.
    final citations = aggregateStructure(pack, tag: 'cit', groupBy: 'bibl/@corresp');
    expect(citations.totalMatches, 3);
    expect(
      {for (final b in citations.buckets) b.key: b.count},
      {'JHN.1.1': 1, 'JHN.1.14': 1, 'VERG.AEN.1.1': 1},
    );
  });
}
