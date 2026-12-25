import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

Pack _import(String language, String entries) {
  final lexicon = PerseusLexicon(
    PackInfo(
      id: 'x',
      language: language,
      title: 'X',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution: 'none',
      source: 'none',
      references: 'lexicon',
    ),
  )..add('<TEI.2><text>$entries</text></TEI.2>');
  return Pack.open(lexicon.finish().pack.build());
}

String _article(Pack p, String ref) {
  final at = p.find(ref).single;
  return p.text(p.start(at) + 1, p.end(at));
}

void main() {
  test('Greek is read from Beta Code, and each meaning has its line', () {
    final p = _import(
      'grc',
      '''
<entryFree id="n1" key="ba/rbaros1" type="main">
  <orth extent="full" lang="greek">ba/rba^ros</orth>, <itype lang="greek">on</itype>,
  <sense n="A" level="1"> <tr>barbarous,</tr> i.e. <tr>non-Greek</tr>, not in
    <bibl><author>Hom.</author>
    </bibl> ,al.
    (but cf. <foreign lang="greek">barbaro/fwnos</foreign>) ;
    <cit><quote lang="greek">b. po/lemon</quote> <tr>war with them</tr>
      <bibl n="urn">
        <author>Th.</author>
        <biblScope>2.36</biblScope>
      </bibl>
    </cit>.</sense>
  <sense n="2" level="3"> of <tr>language</tr>, <foreign lang="greek">ba/rbaroi, <gen lang="greek">oi(</gen>, s' <abbr>v.</abbr> tou\\s [*(/ellhnas]</foreign></sense>
  <sense n="II" level="2"> </sense>
  <sense n="1" level="3"> <tr>brutal</tr>, </sense>
  <sense n="2" level="3"> <tr>rude</tr></sense>
</entryFree>
<entryFree id="n2" key="ba/rbaros2" type="main"><orth lang="greek">ba/rbaros</orth> (B), <tr>x</tr></entryFree>''',
    );
    expect(p.refs, hasLength(2));
    // The first of each main meaning, then others.
    expect(p.layer('lemma')!.value(0), 'βάρβαρος');
    expect(p.layer('gloss')!.value(0), 'barbarous; brutal; non-Greek; language; rude');
    expect(
      _article(p, 'βάρβαρος').trim(),
      'βάρβᾰρος, ον, barbarous, i.e. non-Greek, not in Hom., al. (but cf. βαρβαρόφωνος); '
      'β. πόλεμον war with them Th. 2.36.\n'
      '2. of language, βάρβαροι, οἱ, σ’ v. τοὺς [Ἕλληνας]\n'
      'II. 1. brutal,\n'
      '2. rude',
    );
  });

  test('Latin articles have their numbers, and other spellings lead to them', () {
    final p = _import('la', '''
<entryFree key="acclamo" type="main"><orth lang="la">ac-clāmo</orth> (<orth lang="la" type="alt">adc.</orth> or <orth lang="la" type="alt">-mito</orth>), <itype>āvi, 1</itype>, <etym>ad-clamo</etym>, <sense level="1" n="I"><hi rend="ital">to raise a cry at</hi>, with the <hi rend="ital">dat.</hi>: <cit><quote lang="la">populus</quote> <trans><tr>they cry</tr></trans></cit></sense><sense level="1" n="I"> <usg>Lit.</usg></sense><sense level="1" n="II"> <foreign lang="greek">βοάω</foreign> <note>of the file</note></sense></entryFree>
<entryFree n="1" key="cum1"><orth lang="la">cum</orth> (<orth lang="la">quom</orth>), with</entryFree>
<entryFree n="2" key="cum2"><orth lang="la">cum</orth> (<orth lang="la">quom</orth>), when</entryFree>
<entryFree key="adveho"><orth>ad-vĕho</orth> (<bibl>Plaut.</bibl>), <sense n="I"><cit/><bibl>x</bibl> <hi>to bring</hi></sense></entryFree>
<entryFree key="broken"><orth>broken</entryFree>
<entryFree key="quom"><orth lang="la">quom</orth>, v. 2. cum</entryFree>''');
    expect(
      _article(p, 'acclamo').trim(),
      'ac-clāmo (adc. or -mito), āvi, 1, [ad-clamo], to raise a cry at, with the dat.: '
      'populus they cry\nI. Lit.\nII. βοάω',
    );
    expect(p.layer('gloss')!.value(p.start(p.find('acclamo').single)), 'to raise a cry at');
    expect(_article(p, 'adclamo').trim(), '→ acclamo');
    expect(_article(p, 'cum~2').trim(), '2. cum (quom), when');
    expect(p.layer('gloss')!.value(p.start(p.find('adveho').single)), 'to bring');
    // It has an article of its own.
    expect(_article(p, 'quom').trim(), 'quom, v. 2. cum');
  });
}
