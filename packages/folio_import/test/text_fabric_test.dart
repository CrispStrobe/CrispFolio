import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String id, {String language = 'hbo'}) => PackInfo(
  id: id,
  title: 'TF Fixture',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test',
  source: 'https://example.org/tf',
);

final _bhsaFixture = <String, String>{
  'otext.tf': '''@config
@sectionTypes=book,chapter,verse
@sectionFeatures=book,chapter,verse
@fmt:text-orig-full={g_word_utf8}{trailer_utf8}
''',
  'otype.tf': '''@node
@valueType=str

1-7\tword
8\tbook
9\tchapter
10-11\tverse
12-13\tclause
''',
  'oslots.tf': '''@edge
@valueType=str

8\t1-7
9\t1-7
10\t1-4
11\t5-7
12\t2-6
13\t1,4-5,7
''',
  'g_word_utf8.tf': '''@node
@valueType=str
@description=pointed Hebrew surface form

בְּ
רֵאשִׁית
בָּרָא
אֱלֹהִים
אֵת
הַ
שָּׁמַיִם
''',
  'trailer_utf8.tf': '''@node
@valueType=str

1\t
2-5\t\x20
6\t
7\t\x20
''',
  'lex_utf8.tf': '''@node
@valueType=str

ב
ראשית
ברא
אלהים
את
ה
שמים
''',
  'sp.tf': '''@node
@valueType=str
@description=part of speech

prep
subs
verb
subs
prep
art
subs
''',
  'book.tf': '''@node
@valueType=str

8\tGenesis
''',
  'chapter.tf': '''@node
@valueType=int

9\t1
''',
  'verse.tf': '''@node
@valueType=int

10\t1
11\t2
''',
  'typ.tf': '''@node
@valueType=str
@description=clause type

12\tWayX
13\tNmCl
''',
  'mother.tf': '''@edge
@valueType=str
@description=syntactic mother clause

12\t13
''',
  'dep.tf': '''@edge
@valueType=str
@edgeValues
@description=dependency edge

4\t3=subj
7\t3=obj
''',
};

void main() {
  group('Text-Fabric I/O & Graph-Preserving Import (GRAPH-02)', () {
    test('imports .tf corpus with discontinuous oslots, int/str features, and valued edges', () {
      final result = importTextFabric(_bhsaFixture, _info('bhsa-mini'));
      final pack = Pack.open(result.pack.build());
      expect(pack.hasGraph, isTrue);
      expect(pack.tokenCount, 7);
      expect(pack.passageCount, 2);
      expect(pack.refs[0], 'Genesis.1.1');
      expect(pack.refs[1], 'Genesis.1.2');

      final g = CorpusGraph.of(pack);
      expect(g.slotType, 'word');
      expect(g.nodeTypes, containsAll(['word', 'book', 'chapter', 'verse', 'clause']));

      // Clause 12 (WayX) crosses verse 1 (0..3) and verse 2 (4..6).
      final wayx = g.nodesWithFeature('typ', 'WayX', type: 'clause').single;
      final nmcl = g.nodesWithFeature('typ', 'NmCl', type: 'clause').single;
      final v1 = g.nodesWithFeature('verse', '1', type: 'verse').single;
      expect(g.crossesBoundary(wayx, v1), isTrue);
      expect(g.isDiscontinuous(nmcl), isTrue);
      expect(g.slotsOf(nmcl), [0, 3, 4, 6]);

      // Valued & unvalued edges preserved.
      expect(g.edgesOut('mother', wayx).single.to, nmcl);
      expect(
        g.edgesIn('dep', 2).map((e) => (e.from, e.value)),
        unorderedEquals([(3, 'subj'), (6, 'obj')]),
      );
      expect(g.intFeatureValue('chapter', g.nodesOfType('chapter').single), 1);
    });

    test('round-trips Pack -> exportTextFabric -> importTextFabric cleanly', () {
      final pack1 = Pack.open(importTextFabric(_bhsaFixture, _info('bhsa-rt')).pack.build());
      final exported = exportTextFabric(pack1);

      expect(
        exported.keys,
        containsAll([
          'otype.tf',
          'oslots.tf',
          'otext.tf',
          'text.tf',
          'after.tf',
          'typ.tf',
          'mother.tf',
          'dep.tf',
        ]),
      );
      expect(exported['otext.tf'], contains('@licence=CC0-1.0'));
      expect(exported['dep.tf'], contains('@edgeValues'));

      final pack2 = Pack.open(importTextFabric(exported, _info('bhsa-rt2')).pack.build());
      final g1 = CorpusGraph.of(pack1);
      final g2 = CorpusGraph.of(pack2);

      expect(g2.slotCount, g1.slotCount);
      expect(g2.nodeTypes, g1.nodeTypes);
      final nmcl2 = g2.nodesWithFeature('typ', 'NmCl', type: 'clause').single;
      expect(g2.isDiscontinuous(nmcl2), isTrue);
      expect(g2.slotsOf(nmcl2), [0, 3, 4, 6]);
      final wayx2 = g2.nodesWithFeature('typ', 'WayX', type: 'clause').single;
      expect(g2.edgesOut('mother', wayx2).single.to, nmcl2);
      expect(
        g2.edgesIn('dep', 2).map((e) => (e.from, e.value)),
        unorderedEquals([(3, 'subj'), (6, 'obj')]),
      );
    });

    test('importTeiWithGraph materializes overlapping logical passages and physical pages', () {
      const tei = '''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <teiHeader><fileDesc><titleStmt><title>Demo</title></titleStmt></fileDesc></teiHeader>
  <text><body>
    <div type="book" n="1">
      <p n="1"><pb n="1r"/>In principio erat <pb n="1v"/>verbum et verbum</p>
      <p n="2">erat apud Deum</p>
    </div>
  </body></text>
</TEI>''';
      final result = importTeiWithGraph(tei, _info('tei-graph', language: 'la'));
      final pack = Pack.open(result.pack.build());
      expect(pack.hasGraph, isTrue);

      final g = CorpusGraph.of(pack);
      expect(g.nodeTypes, containsAll(['word', 'passage', 'section', 'page']));
      final p1 = g.nodesWithFeature('ref', '1.1', type: 'passage').single;
      final page1r = g.nodesWithFeature('n', '1r', type: 'page').single;
      final page1v = g.nodesWithFeature('n', '1v', type: 'page').single;
      // Page 1v starts mid-paragraph 1.1 and continues across paragraph 1.2 -> crosses boundary!
      expect(g.containsNode(p1, page1r), isTrue);
      expect(g.crossesBoundary(p1, page1v), isTrue);
    });

    test('importPagesWithGraph materializes folio/page, region, and line nodes from PAGE XML', () {
      const pageXml = '''<?xml version="1.0" encoding="UTF-8"?>
<PcGts xmlns="http://schema.primaresearch.org/PAGE/gts/pagecontent/2019-07-15">
  <Page imageFilename="ms_001r.png" imageWidth="1000" imageHeight="1500">
    <TextRegion id="r1" type="paragraph">
      <Coords points="50,50 900,50 900,400 50,400"/>
      <TextLine id="l1">
        <Coords points="60,60 850,60 850,120 60,120"/>
        <TextEquiv><Unicode>Omnia vincit amor</Unicode></TextEquiv>
      </TextLine>
      <TextLine id="l2">
        <Coords points="60,150 850,150 850,210 60,210"/>
        <TextEquiv><Unicode>et nos cedamus amori</Unicode></TextEquiv>
      </TextLine>
    </TextRegion>
  </Page>
</PcGts>''';
      final page = parsePageXml(pageXml);
      final pack = Pack.open(
        importPagesWithGraph([page], _info('page-graph', language: 'la')).pack.build(),
      );
      expect(pack.hasGraph, isTrue);

      final g = CorpusGraph.of(pack);
      expect(g.nodeTypes, containsAll(['word', 'passage', 'page', 'region', 'line']));
      expect(g.nodeCountOfType('page'), 1);
      expect(g.nodeCountOfType('region'), 1);
      expect(g.nodeCountOfType('line'), 2);
      final region = g.nodesOfType('region').single;
      expect(g.featureValue('region_type', region), 'paragraph');
      expect(g.levDown(region, type: 'line'), hasLength(2));
    });

    test('preserves sequential cursor across blank lines and handles {before}{text}{after}', () {
      final n1904Like = <String, String>{
        'otext.tf': '@config\n@fmt:text-orig-full={before}{text}{after}\n',
        'otype.tf': '@node\n@valueType=str\n\n1-4\tword\n',
        'oslots.tf': '@edge\n@valueType=str\n\n',
        'before.tf': '@node\n@valueType=str\n\n2\t(\n',
        'text.tf': '@node\n@valueType=str\n\nἘν\nἀρχῇ\nἦν\nΛόγος\n',
        'after.tf': '@node\n@valueType=str\n\n \n \n \n.\n',
        'trans.tf': '@node\n@valueType=str\n\nin\n\nwas\nWord\n',
      };
      final pack = Pack.open(
        importTextFabric(n1904Like, _info('n1904-mini', language: 'grc')).pack.build(),
      );
      final g = CorpusGraph.of(pack);
      expect(pack.passageText(0), 'Ἐν ἀρχῇ ἦν Λόγος.');
      expect(g.featureValue('before', 1), '(');
      expect(g.featureValue('trans', 0), 'in');
      expect(g.featureValue('trans', 1), isNull);
      expect(g.featureValue('trans', 2), 'was');
      expect(g.featureValue('trans', 3), 'Word');
    });

    test('importTextFabricOverlay layers external .tf modules with separate licences', () {
      final base = Pack.open(importTextFabric(_bhsaFixture, _info('bhsa-base')).pack.build());
      final moduleFiles = <String, String>{
        'otext.tf': '@config\n@fmt:sem-gloss={semantic_domain:word} \n',
        'otype.tf': '@node\n@valueType=str\n\n1-7\tword\n8\tpericope\n',
        'oslots.tf': '@edge\n@valueType=str\n\n8\t1-7\n',
        'semantic_domain.tf':
            '@node\n@valueType=str\n@description=External semantic domain\n\n3\tcreation\n4\tdeity\n',
        'pericope_title.tf': '@node\n@valueType=str\n\n8\tCreation Prologue\n',
        'thematic_link.tf': '@edge\n@valueType=str\n@edgeValues\n\n4\t3=agent\n',
      };
      final overlayInfo = PackInfo(
        id: 'bhsa-sem-mod',
        title: 'Semantic Domain Module',
        language: 'hbo',
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: 'External Annotator',
        source: 'https://example.org/bhsa-sem-mod',
      );
      final res = importTextFabricOverlay(moduleFiles, basePack: base, overlayInfo: overlayInfo);
      expect(res.warnings, isEmpty);
      expect(res.overlay.baseId, 'bhsa-base');
      expect(res.overlay.info.licence.id, 'CC-BY-SA-4.0');

      final merged = CorpusGraph.of(base, overlays: [res.overlay]);
      expect(merged.overlays.single.licence.id, 'CC-BY-SA-4.0');
      expect(merged.nodeTypes, contains('pericope'));
      expect(merged.featureValue('semantic_domain', 2), 'creation');
      expect(merged.featureValue('semantic_domain', 3), 'deity');
      expect(merged.textFormats['sem-gloss'], '{semantic_domain:word} ');
      expect(merged.formatText(2, fmt: 'sem-gloss'), 'creation');
      expect(merged.formatText(0, fmt: 'sem-gloss'), 'word');
      final peri = merged.nodesOfType('pericope').single;
      expect(merged.featureValue('pericope_title', peri), 'Creation Prologue');
      expect(merged.edgesOut('thematic_link', 3).single.value, 'agent');
    });
  });
}
