import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info(String language) => PackInfo(
  id: 't',
  title: 'Test',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
);

String word(int id, String form, String place, String lemma, String tag, int head, String more) =>
    '<word id="$id" form="$form" $place lemma="$lemma" postag="$tag" head="$head" $more/>';

List<String> refsOf(Pack p) => [for (var i = 0; i < p.passageCount; i++) p.refs[i]];

void main() {
  test('GLAUx: words have form, class and head, and stand in their sections', () {
    const first = 'div_book="1" div_chapter="1.1" div_section="1.1.1"';
    const second = 'div_book="1" div_chapter="1.1" div_section="1.1.2"';
    final r = importGlaux(
      [
        '<treebank><sentence id="1">',
        word(1, 'Θουκυδίδης', first, 'Θουκυδίδης', 'n-s---mn-', 2, 'relation="SBJ"'),
        word(2, 'ξυνέγραψε', first, 'συγγράφω', 'v3saia---', 0, 'relation="PRED"'),
        word(3, ',', first, ',', 'u--------', 2, 'relation="AuxX"'),
        word(
          4,
          'πόλεμον',
          second,
          'πόλεμος1',
          'n-s---ma-',
          5,
          'relation="OBJ_CO" sense="war.n.01"',
        ),
        '<word id="5" artificial="elliptic" form="[0]" $second lemma="" postag="" head="2" relation="X"/>',
        word(6, '·', second, '·', 'u--------', 2, 'relation="AuxK"'),
        '</sentence></treebank>',
      ].join('\n'),
      info('grc'),
    );
    final p = Pack.open(r.pack.build());
    expect(refsOf(p), ['1.1.1', '1.1.2']);
    expect(p.passageText(0), 'Θουκυδίδης ξυνέγραψε,');
    expect(p.passageText(1), 'πόλεμον·');
    expect(p.token(0), containsPair('morph', 'Case=Nom|Gender=Masc|Number=Sing'));
    expect(p.token(0), containsPair('head', '1'));
    // What the annotator supplied in thought is not in the text: πόλεμον
    // depends on the word above it.
    expect(p.token(2), allOf(containsPair('head', '1'), containsPair('lemma', 'πόλεμος')));
    expect(p.token(2), allOf(containsPair('relation', 'obj'), containsPair('sense', 'war')));
  });

  test('codes of the treebanks become features', () {
    expect(
      featuresOfPostag('v-sapamn-'),
      'Case=Nom|Gender=Masc|Number=Sing|Tense=Aor|VerbForm=Part|Voice=Act',
    );
    expect(featuresOfPostag('x'), isEmpty);
  });

  test('Calfa: pages and lines of the scan, and only known words have a lemma', () {
    final r = importCalfa([
      '<w Page 12, Line 3>',
      'Λόγος\tλογος\tλόγος\t\tN+Com',
      'τν9\tτν\tτν9\t\tZ',
      ',\t,\t,\t\tPUNCT',
      'broken line',
    ], info('grc'));
    final p = Pack.open(r.pack.build());
    expect(p.refs[0], '12.3');
    expect(p.token(0), containsPair('lemma', 'λόγος'));
    expect(p.token(1), isNot(contains('lemma')));
    expect(r.warnings, {'line without an analysis left out': 1});
  });
}
