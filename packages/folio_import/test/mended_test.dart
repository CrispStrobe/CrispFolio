import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  const text = '''
{{OperaMigne|Titulus=De re}}
==CAPUT I.==
105.0001A| Arma virumque cano, Troiae qui primus ab oris Italiam fato profugus. Sed omnia in'omnibus.
==CAPUT II.==
Item, eat ad loca his in terris sancta, 105.0002B| quae multum ille et terris jactatus et alto est. Vi superum.''';
  const changes = '''
word\tbefore\tWikisource\tmended
0\t\tCAPITOLO\tCAPUT
10\tprimus ab oris\tdi\t
16\tprofugus Sed omnia\tnell\tin
18\tin omnibus\tCapo\tCAPUT
20\tCapo II\tVoce mangia\tItem eat
28\tin terris sancta\tquale\tquae multum
35\tjactatus et alto\test\test Vi superum
''';
  final info = PackInfo(
    id: 'm',
    title: 'M',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'x',
    source: 'x',
    references: 'numbers',
  );
  ImportResult read() => importMigne([(part: null, text: text)], info, division: 'CAPUT,¶');

  test('what stood on a damaged page is a state of its text', () {
    final result = read();
    final left = addDamage(result, [
      (version: '17', text: text, changes: changes),
    ], witness: 'Wikisource');
    final p = Pack.open(result.pack.build()), s = TextStates.of(p);
    // Those in the two headings.
    expect(left, 2);
    expect(s.states['Wikisource']!.name, 'Wikisource before it was mended, version 17');
    expect(
      [for (var i = 0; i < 2; i++) stateText(s.textOf(p, i, 'Wikisource'))],
      [
        "Arma virumque cano, Troiae qui primus ab oris di Italiam fato profugus. Sed omnia nell'omnibus.",
        'Voce mangia ad loca his in terris sancta, quale ille et terris jactatus et alto est',
      ].map((t) => t.replaceFirst('alto est', 'alto est.')),
    );
    expect(
      [for (final v in s.places) v.wordsOf(p)],
      ['', 'in', 'Item, eat', 'quae multum', 'est. Vi superum'],
    );
  });

  test('a list of changes that belongs to another version is refused', () {
    expect(
      () => addDamage(read(), [
        (version: '17', text: text, changes: changes.replaceFirst('\tin\n', '\tet\n')),
      ], witness: 'Wikisource'),
      throwsFormatException,
    );
  });
}
