import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/lta.dart';
import 'package:test/test.dart';

void main() {
  test('LTA keeps single-lemma links and rejects ambiguity and malformed analyses', () {
    final info = PackInfo(
      id: 'lta.test',
      title: 'Test',
      language: 'la',
      licence: Licence.parse('CC-BY-NC-4.0'),
      attribution: 'LTA',
      source: 'https://lta.bbaw.de/',
    );
    final source = '''
<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body><div1 n="1"><p><s>
<w status="lta-unique-wf" info="fides@NN">fides</w><c> </c>
<w status="lta-multiple-wfs-unique-lemma" info="deus@NN">deo</w><c> </c>
<w status="lta-multiple-super-lemmata" info="ago@V">agit</w><c> </c>
<w status="lta-multiple-lemmata-unique-superlemma" info="dico@V">dicit</w><c> </c>
<w status="lta-not-yet-linked" info="x@NN">x</w><c> </c>
<w status="lta-unique-wf" info="bad@@NN">y</w><c> </c>
<w status="lta-unique-wf" info="wrong@V" lemma="sum" pos="VERB">est</w><pc>.</pc>
</s></p><cb n="12"/><p>Alia.</p></div1></body></text></TEI>
''';
    final pack = Pack.open(importLta(source, info).pack.build());
    expect(pack.passageText(0), 'fides deo agit dicit x y est.');
    final lemma = pack.layer('lemma')!;
    final pos = pack.layer('pos')!;
    expect([for (var i = 0; i < 7; i++) lemma.value(i)], ['fides', 'deus', '', '', '', '', 'sum']);
    expect([for (var i = 0; i < 7; i++) pos.value(i)], ['NN', 'NN', '', '', '', '', 'VERB']);
    expect(pack.annotations.any((a) => a.type == 'column' && a.data['n'] == '12'), isTrue);
    expect(pack.info.licence.storeSafe, isFalse);
  });

  test('long LTA paragraphs keep word boundaries and outer analyses', () {
    final info = PackInfo(
      id: 'lta.long',
      title: 'Test',
      language: 'la',
      licence: Licence.parse('CC-BY-NC-4.0'),
      attribution: 'LTA',
      source: 'https://lta.bbaw.de/',
    );
    final words = '<w lemma="fides">fide</w><c> </c>' * 5000;
    final source =
        '<TEI><text><body><p>$words'
        '<w lemma="deus"> deo</w><c> </c>'
        '<w lemma="verbum"><w>ver</w><w part="F">bum</w></w>'
        '</p></body></text></TEI>';
    final pack = Pack.open(importLta(source, info).pack.build());
    expect(pack.tokenCount, 5002);
    expect(pack.passageText(0), '${'fide ' * 5000}deo verbum');
    final lemma = pack.layer('lemma')!;
    expect(lemma.value(4999), 'fides');
    expect(lemma.value(5000), 'deus');
    expect(lemma.value(5001), 'verbum');
  });
}
