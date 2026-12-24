import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('one verse of the New Testament has an address', () {
    expect(
      '${manuscriptsAddress('MRK.1.1')}',
      'https://ntvmr.uni-muenster.de/community/vmr/api/variant/apparatus/get/'
          '?indexContent=Mark.1.1&includeBaseline=ECM',
    );
    expect(manuscriptsAddress('GEN.1.1'), isNull);
    expect(manuscriptsAddress('MRK.1'), isNull);
  });

  test('places where the manuscripts differ, with the word before them', () {
    String reading(String label, String text, String witnesses) =>
        '<segmentReading label="$label" reading="$text" witnesses="$witnesses"/>';
    String place(String words, List<String> readings) =>
        '<segment wordsegs="$words"><segmentReadings>${readings.join()}</segmentReadings></segment>';
    final places = manuscriptReadings(
      '<segments baselineReading="αρχη|του|ευαγγελιου">'
      '${place('2', [reading('a', 'αρχη', '01 03'), reading('ao1', 'αρχι', '04')])}'
      '${place('4', [reading('a', 'του', '..'), reading('zz', '', 'P1')])}'
      '${place('5', [reading('a', 'om.', '..'), reading('b', 'x  y', '28* L:V&amp;gt;'), reading('bn1', 'xy', '33'), reading('zw', 'a/b', '1'), reading('zz', '', 'P1')])}'
      '</segments>',
    );
    // Where all that is preserved agrees, there is nothing to show.
    expect([for (final p in places) p.after], [null, 'του']);
    expect([for (final r in places.first.readings) r.kind.name], ['reading', 'spelling']);
    final last = places.last.readings;
    expect(
      [for (final r in last) (r.kind.name, r.text)],
      [('reading', ''), ('reading', 'x y'), ('slip', 'xy'), ('unclear', 'a/b'), ('missing', '')],
    );
    expect(last[1].witnesses, ['28*', 'L:V>']);
  });

  test('an answer that is no XML is refused', () {
    expect(() => manuscriptReadings('Service unavailable'), throwsFormatException);
  });
}
