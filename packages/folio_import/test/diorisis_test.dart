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

const xml = '''
<TEI.2>
  <teiHeader><fileDesc><titleStmt><title>Persians</title>
    <tlgAuthor>0085</tlgAuthor><tlgId>002</tlgId>
  </titleStmt></fileDesc></teiHeader>
  <text><body>
    <sentence id="1" location="1">
      <word form="*ta/de" id="1"><lemma entry="ὅδε" POS="pronoun">
        <analysis morph="neut acc pl"/><analysis morph="neut nom pl"/>
      </lemma></word>
      <word form="e)sti/" id="2"><lemma entry="εἰμί" POS="verb">
        <analysis morph="pres ind act 3rd sg"/>
      </lemma></word>
      <punct mark="."/>
    </sentence>
    <sentence id="2">
      <word form="kai\\" id="1"><lemma entry="καί" POS="particle">
        <analysis morph="indeclform"/>
      </lemma></word>
      <punct mark=","/>
      <word form="a)/nqrwpos" id="2"><lemma entry="ἄνθρωπος" POS="noun">
        <analysis morph="nom sg"/>
      </lemma></word>
      <punct mark="."/>
    </sentence>
    <sentence id="3"><punct mark="."/></sentence>
  </body></text>
</TEI.2>
''';

void main() {
  test('sentences are passages with converted words and their analysis', () {
    final r = importDiorisis(xml, info());
    final p = Pack.open(r.pack.build());
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.refs[i]],
      ['tlg0085.tlg002.1', 'tlg0085.tlg002.2', 'tlg0085.tlg002.3'],
    );
    expect(p.passageText(0), 'Τάδε ἐστί.');
    expect(p.passageText(1), 'καὶ, ἄνθρωπος.');
    expect(p.token(0), containsPair('lemma', 'ὅδε'));
    expect(p.token(0), containsPair('pos', 'pronoun'));
    expect(p.token(0), containsPair('morph', 'neut acc pl; neut nom pl'));
    expect(p.layer('form')!.value(0), 'ταδε');
    expect(r.warnings, {'sentence without words': 1});
  });

  test('a word without a form is counted, not thrown', () {
    final r = importDiorisis(
      '<TEI.2><text><body><sentence id="1">'
      '<word form="" id="1"><lemma entry="x" POS="noun"/></word>'
      '</sentence></body></text></TEI.2>',
      info(),
    );
    expect(r.warnings, {'word without a form': 1, 'sentence without words': 1});
  });
}
