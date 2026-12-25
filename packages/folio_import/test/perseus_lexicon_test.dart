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

  test('a line has the places that it cites', () {
    List<(String, String, String)> cited(Pack p) {
      final text = p.layer('text')!, places = p.layer(placesLayer)!;
      return [
        for (var t = 0; t < p.tokenCount; t++)
          for (final c in readPlaces(places.value(t)))
            (text.value(t).substring(c.start, c.end), c.work, c.ref),
      ];
    }

    String bibl(String address, String printed) => '<bibl n="urn:cts:$address">$printed</bibl>';
    final greek = _import(
      'grc',
      '<entryFree key="a"><orth lang="greek">a</orth>, <sense n="A" level="1"><tr>x</tr>, '
          '${bibl('greekLit:tlg0012.tlg001.perseus-grc1:24:80', '\n<author>Il.</author> 24.80 ')} , '
          '${bibl('greekLit:tlg0012.tlg001:83', '83')}; ${bibl('greekLit:tlg0527.tlg035:18:15', 'LXX Wi. 18.15')}, '
          '${bibl('greekLit:tlg0527.tlg027:39(40).2', 'Ps. 39(40).2')}, '
          '<bibl>Eust.</bibl> ${bibl('latinLit:phi0978.phi001:10:133', 'Plin. HN 10.133')}</sense></entryFree>',
    );
    expect(
      greek.text(1, greek.tokenCount),
      'α, x, Il. 24.80, 83; LXX Wi. 18.15, Ps. 39(40).2, Eust. Plin. HN 10.133',
    );
    expect(cited(greek), [
      ('Il. 24.80', 'tlg0012.tlg001', '24.80'),
      ('83', 'tlg0012.tlg001', '24.83'),
      ('LXX Wi. 18.15', 'tlg0527.tlg033', '18.15'),
      ('Ps. 39(40).2', 'tlg0527.tlg027', '39.2'),
      ('Plin. HN 10.133', 'phi0978.phi001', '10.§133'),
    ]);
    final latin = _import(
      'la',
      '<entryFree n="2" key="b"><orth>b</orth>, <sense n="I" level="1">x '
          '${bibl('latinLit:phi0474.phi049:4:14:33', 'Cic. Tusc. 4, 14, 33')}; '
          '${bibl('latinLit:phi0474.phi049:4:14', 'id. Tusc. 4, 14')}; '
          '${bibl('latinLit:phi0474.phi049:4:15', 'id. Tusc. 4, 15')}; '
          '${bibl('latinLit:phi0474.phi002:Rosc:29:80', 'id. Rosc. Am. 29, 80')}; '
          '${bibl('latinLit:phi0474.phi056:2:18:3', 'id. Fam. 2, 18, 3')}; '
          '${bibl('latinLit:phi0119.phi003:2:2:43', 'Plaut. Aul. 2, 2, 43')}; '
          '${bibl('latinLit:phi0119.phi003:prol', 'id. ib. prol. 7')}; '
          '${bibl('greekLit:tlg0031.tlg026:9:16', 'Vulg. Jud. 9, 16')}; '
          '${bibl('greekLit:tlg0527.tlg030:20:11', 'id. Eccl. 20, 11')}; '
          '${bibl('latinLit:phi0978.phi001:5:9', 'Plin. 5, 9')}</sense></entryFree>',
    );
    expect(cited(latin), [
      ('Cic. Tusc. 4, 14, 33', 'phi0474.phi049', '4.(14).33'),
      ('id. Tusc. 4, 14', 'phi0474.phi049', '4.(14).33'),
      ('id. Rosc. Am. 29, 80', 'phi0474.phi002', '(29).80'),
      ('id. Fam. 2, 18, 3', 'phi0474.phi056', '2.18.3'),
      ('Plaut. Aul. 2, 2, 43', 'phi0119.phi003', '2.2.#43'),
      ('id. ib. prol. 7', 'phi0119.phi003', '7'),
      ('Vulg. Jud. 9, 16', 'tlg0527.tlg009', '9.16'),
      ('id. Eccl. 20, 11', 'tlg0527.tlg034', '20.11'),
    ]);
  });
}
