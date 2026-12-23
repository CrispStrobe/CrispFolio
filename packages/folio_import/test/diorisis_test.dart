import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info() => PackInfo(
  id: 't',
  title: 'Test',
  language: 'grc',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
);

List<String> refsOf(Pack p) => [for (var i = 0; i < p.passageCount; i++) p.refs[i]];

const xml = '''
<TEI.2>
  <teiHeader><fileDesc><titleStmt><title>Persians</title></titleStmt></fileDesc></teiHeader>
  <text><body>
    <sentence id="1" location="1.1">
      <word form="*ta/de" id="1"><lemma entry="ὅδε" POS="pronoun">
        <analysis morph="neut acc pl"/><analysis morph="neut nom pl"/>
      </lemma></word>
      <word form="e)sti/" id="2"><lemma entry="εἰμί" POS="verb">
        <analysis morph="pres ind act 3rd sg"/>
      </lemma></word>
      <punct mark="."/>
    </sentence>
    <sentence id="2" location="1.1">
      <word form="kai\\" id="1"><lemma entry="καί" POS="particle">
        <analysis morph="indeclform"/>
      </lemma></word>
      <punct mark=","/>
      <word form="" id="2"/>
    </sentence>
    <sentence id="3" location="1.2">
      <word form="a)/nqrwpos" id="1"><lemma entry="ἄνθρωπος" POS="noun">
        <analysis morph="nom sg"/>
      </lemma></word>
      <punct mark="."/>
    </sentence>
  </body></text>
</TEI.2>
''';

void main() {
  test('sentences of one section are one passage, cited like the edition', () {
    final r = importDiorisis(xml, info());
    final p = Pack.open(r.pack.build());
    expect(refsOf(p), ['1.1', '1.2']);
    expect(p.passageText(0), 'Τάδε ἐστί. καὶ,');
    expect(p.passageText(1), 'ἄνθρωπος.');
    expect(r.warnings, {'word without a form': 1});
  });

  test('words keep their lemma and every analysis that is possible', () {
    final p = Pack.open(importDiorisis(xml, info()).pack.build());
    expect(p.token(0), containsPair('lemma', 'ὅδε'));
    expect(p.token(0), containsPair('pos', 'pron'));
    expect(p.token(0), containsPair('morph', 'neut acc pl; neut nom pl'));
    expect(p.layer('form')!.value(0), 'ταδε');
  });
}
