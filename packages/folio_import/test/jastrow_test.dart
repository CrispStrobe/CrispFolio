import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info() => PackInfo(
  id: 'jastrow',
  title: 'Jastrow',
  language: 'he',
  licence: Licence.parse('LicenseRef-Public-Domain'),
  attribution: 'test',
  source: 'test',
  references: 'lexicon',
);

int _countLemma(Pack pack, String word) {
  final layer = pack.layer('lemma~');
  if (layer == null) return 0;
  final folded = fold(word, 'he');
  var count = 0;
  for (var p = 0; p < pack.passageCount; p++) {
    if (layer.value(pack.start(p)) == folded) count++;
  }
  return count;
}

String _textOf(Pack pack, String headword) => [
  for (var p = 0; p < pack.passageCount; p++)
    if (pack.layer('lemma')!.value(pack.start(p)) == headword) pack.passageText(p),
].join('\n');

void main() {
  test('TEI dictionary retains headword folding, variants, xr and citations', () {
    const source =
        '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>'
        '<entry xml:id="a" n="אִידְרְעָא = אֶדְרְעָא"><form><orth xml:lang="he">אִידְרְעָא</orth></form>'
        '<xr>= אֶדְרְעָא</xr></entry>'
        '<entry xml:id="h" n="חֲבַי"><form><orth xml:lang="he">חֲבַי</orth><orth type="variant">חֲבֵי</orth>'
        '<gramGrp>pr. n. m.</gramGrp></form><sense><def>Hăbay. Yeb. 115ᵇ.</def></sense>'
        '<note type="collation">p. 418</note></entry>'
        '</body></text></TEI>';
    final result = importTeiDictionary(source, _info());
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 2);
    expect(result.warnings, isEmpty);
    final lex = Lexicon([pack]);
    expect(lex.find('אידרעא', 'he').length, 1);
    expect(lex.find('חבי', 'he').length, 1);
    final text = [for (var p = 0; p < pack.passageCount; p++) pack.passageText(p)].join('\n');
    expect(text, contains('= אֶדְרְעָא'));
    expect(text, contains('(חֲבֵי)'));
    expect(text, contains('Hăbay. Yeb. 115ᵇ.'));
    expect(text, contains('p. 418'));
  });

  final root = Platform.environment['FOLIO_LEXICON_SOURCES'];
  test('full print-collated Jastrow source builds 32,512 articles', () async {
    final entry = catalogue.firstWhere((e) => e.info().id == 'jastrow');
    final bytes = await File('$root/lexicons/a/jastrow/Jastrow-1903-collated.xml').readAsBytes();
    final result = importTeiDictionary(utf8.decode(bytes), entry.info());
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 32512);
    expect(result.warnings, isEmpty);
    expect(_countLemma(pack, 'א'), 9);
    expect(_countLemma(pack, 'ברא'), 3);
    expect(_countLemma(pack, 'אבא'), 4);
    expect(_countLemma(pack, 'תתנא'), 1);
    expect(_textOf(pack, 'חֲבַי'), contains('Hăbay. Yeb. 115ᵇ bot.'));
    expect(_textOf(pack, 'פִּגְמִין'), contains('black pigment, ink'));
    expect(_textOf(pack, 'פִּגְמִין'), contains('Yalk. Num. 766'));
    expect(_textOf(pack, 'עֲצוּרִי'), contains('London 1903 print, p. 1102'));
    expect(_textOf(pack, 'שָׁחוּן'), contains('London 1903 print, p. 1545'));
    expect(_textOf(pack, 'אִידְרְעָא'), contains('= אֶדְרְעָא'));
    expect(_textOf(pack, 'אִימְנוֹן'), contains('= הִמְנוֹן'));
  }, skip: root == null ? 'Set FOLIO_LEXICON_SOURCES to the staged mirror root' : false);
}
