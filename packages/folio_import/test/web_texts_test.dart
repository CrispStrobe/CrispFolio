import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info(String language, [String references = 'plain']) => PackInfo(
  id: 't',
  title: 'Test',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
  references: references,
);

Map<String, String> passages(ImportResult r) {
  final p = Pack.open(r.pack.build());
  return {for (var i = 0; i < p.passageCount; i++) p.refs[i]: p.passageText(i)};
}

void main() {
  group('The Latin Library', () {
    test('numbers in the text name chapters and sections', () {
      final r = importLatinLibrary([
        (
          part: '2',
          text:
              'Cicero: Oratio\n\nORATIO\n\n'
              '[1] 1 Quo usque tandem. 2 Abutere patientia. 3 Quam diu etiam.\n\n'
              '[2] 4 Furor iste tuus. 5 Nos eludet. 6 Quem ad finem.\n\n'
              '[3] 7 Sese effrenata. 8 Iactabit audacia. 9 Nihilne te.\n\n'
              'Cicero\nThe Latin Library\nThe Classics Page',
        ),
      ], info('la'));
      final all = passages(r);
      expect(all.keys, everyElement(startsWith('2.')));
      expect(all['2.2.4'], 'Furor iste tuus.');
      expect(all.values.join(' '), isNot(contains('Classics')));
    });

    test('the lines of poems are counted', () {
      final lines = [
        for (var i = 1; i <= 12; i++) 'arma virumque cano Troiae qui ${'a' * (i % 5)}',
      ];
      final r = importLatinLibrary([
        (part: null, text: 'Vergil: Aeneid\n\n${lines.join('\n')}\n\nThe Latin Library\n'),
      ], info('la'));
      expect(passages(r).keys, [for (var i = 1; i <= 12; i++) '$i']);
    });
  });

  test('LacusCurtius: anchors name the places, and notes stay out', () {
    final r = importLacusCurtius([
      (
        part: '3',
        text:
            '<HTML><BODY><H1>Liber III</H1><P>'
            '<A CLASS="chapter" NAME="1">1</A> <A CLASS="sec" NAME="1.1">1</A> Inter haec Alexander '
            '<A onMouseOver="return Ebox(\'<B>nota</B>\')" CLASS="ref" NAME="ref1" HREF="#note1">1</A> '
            'missus <A NAME="1.2">2</A> reb<SPAN CLASS="pagenum">p12</SPAN>us'
            '<HR CLASS="endnotes"><A ID="endnotes"></A><H2>Notes</H2>'
            '<P><A NAME="1.1a" HREF="#1.1a-ref">1</A> Vogel changed his mind</BODY></HTML>',
      ),
    ], info('la'));
    expect(passages(r), {'3.1.1': 'Inter haec Alexander missus', '3.1.2': 'rebus'});
  });

  test('DFHG: a fragment has its witness, Müller’s note and the same number in Latin', () {
    const source =
        '<DFHG><fragment><fragment_number>1</fragment_number><work>ΦΟΡΩΝΙΣ</work>'
        '<witness>Dionys. I, 28:</witness><text>Ἑλλάνικος ὁ Λέσβιος</text>'
        '<translation>Hellanicus Lesbius</translation><note>Cf. Strabo.</note></fragment>'
        '<fragment><fragment_number>2</fragment_number><fragment_letter>a</fragment_letter>'
        '<text></text><translation>Idem</translation></fragment>'
        '<fragment><fragment_number>2</fragment_number><fragment_letter>a</fragment_letter>'
        '<text>Ὁ αὐτός</text><translation>Item</translation></fragment></DFHG>';
    final greek = importDfhg(source, info('grc'));
    expect(passages(greek), {'1': 'Ἑλλάνικος ὁ Λέσβιος', '2a~2': 'Ὁ αὐτός'});
    expect([
      for (final a in Pack.open(greek.pack.build()).annotationsOf(0))
        '${a.type}: ${a.data['text']}',
    ], unorderedEquals(['head: ΦΟΡΩΝΙΣ · Dionys. I, 28:', 'note: Cf. Strabo.']));
    expect(passages(importDfhg(source, info('la'), translation: true)), {
      '1': 'Hellanicus Lesbius',
      '2a': 'Idem',
      '2a~2': 'Item',
    });
  });

  test('Nestle: words with lemma, form and Strong number at their verses', () {
    final r = importNestle([
      '\uFEFFBCV\ttext\tfunc_morph\tform_morph\tstrongs\tlemma\tnormalized',
      'Matt 1:1\tΒίβλος\tN-NSF\tN-NSF\t976\tβίβλος\tΒίβλος',
      'Matt 1:1\tγενέσεως,\tN-GSF\tN-GSF\t1078\tγένεσις\tγενέσεως',
      '1Cor 3:4\tἀλλ’\tCONJ\tCONJ\t235\tἀλλά\tἀλλ’',
      'broken',
    ], info('grc', 'bible'));
    expect(passages(r), {'MAT.1.1': 'Βίβλος γενέσεως,', '1CO.3.4': 'ἀλλ’'});
    expect(r.warnings, {'row with 1 cells left out': 1});
    final p = Pack.open(r.pack.build());
    expect(p.token(0), allOf(containsPair('strong', 'G0976'), containsPair('morph', 'N-NSF')));
  });

  test('CoNLL-U: files can name their part of the text', () {
    String file(String word) => '# text = $word\n1\t$word\t$word\tNOUN\tN\t_\t0\troot\t_\t_\n';
    final r = importConllu(info('cop'), [file('ⲛⲟⲩⲧⲉ'), file('ⲣⲱⲙⲉ')], names: ['Mark_1', '']);
    expect(passages(r), {'Mark_1.1': 'ⲛⲟⲩⲧⲉ', '1': 'ⲣⲱⲙⲉ'});
  });

  group('inscriptions', () {
    test('the signs of Leiden are resolved, and what is restored is known', () {
      String text(String signs) => readLeiden(signs).text.trim();
      expect(text('D(is) M(anibus)'), 'Dis Manibus');
      expect(text('Imp(eratori) / Cae[sari]'), 'Imperatori / Caesari');
      expect(text('Cae/sari'), 'Caesari');
      expect(text('[3] vixit'), '[…] vixit');
      expect(text('v<i=E>xit'), 'vixit');
      expect(text('[[Domitiano]]'), 'Domitiano');
      expect(text('fecit{fecit}'), 'fecit');
      final (text: whole, :restored) = readLeiden('Dis [Manibus] sacrum');
      expect([for (final (a, b) in restored) whole.substring(a, b)], ['Manibus']);
    });

    test('records of the databases become passages', () {
      final edh = edhInscription({
        'id': 'HD000001',
        'transcription': 'D(is) [M(anibus)]',
        'province_label_clean': 'Latium et Campania (Regio I)',
        'type_of_inscription_clean': 'epitaph',
        'literature': 'AE 1983, 0192.; EDCS',
      })!;
      expect(edh.ref, 'Latium_et_Campania.HD000001');
      expect(edh.heading, 'epitaph · AE 1983, 0192');
      final edcs = edcsInscription({
        'EDCS-ID': 'EDCS-24600769',
        'inscription': 'Marcus',
        'place': 'Roma',
        'dating_from': '-30',
        'dating_to': '14',
        'publication': 'CIL 06, 1 = ILS 2',
      })!;
      expect((edcs.ref, edcs.heading), ('24600769', 'Roma · 30 BC to 14 AD · CIL 06, 1'));
      expect(edcsInscription({'EDCS-ID': 'EDCS-1', 'inscription': 'NULL'}), isNull);

      final r = importInscriptions([edh, edcs, (ref: '3', text: '[---]', heading: '')], info('la'));
      expect(passages(r), {'Latium_et_Campania.HD000001': 'Dis Manibus', '24600769': 'Marcus'});
      expect(r.warnings, {'inscription without legible words left out': 1});
      expect(Pack.open(r.pack.build()).token(1), containsPair('supplied', 'yes'));
    });

    test('objects are read from pieces that end anywhere', () {
      const source = r'[{"a": "{ü\"}", "b": {"c": 1}}, {"a": "2"}]';
      final bytes = utf8.encode(source);
      for (final size in [1, 2, 5, 100]) {
        final reader = ObjectReader(), found = <Map<String, Object?>>[];
        for (var i = 0; i < bytes.length; i += size) {
          final end = i + size < bytes.length ? i + size : bytes.length;
          found.addAll(reader.add(bytes.sublist(i, end)));
        }
        expect(found, jsonDecode(source), reason: 'pieces of $size bytes');
      }
    });
  });
}
