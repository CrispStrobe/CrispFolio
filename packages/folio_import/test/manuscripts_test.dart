import 'package:folio_core/folio_core.dart';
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

  group('the whole verse', () {
    String answer(List<(String, List<(String, String, String)>)> places) => [
      '<segments baselineReading="εγω|εβαπτισα|υμας,|υδατι">',
      for (final (words, readings) in places) ...[
        '<segment wordsegs="$words">',
        for (final (label, text, witnesses) in readings)
          '<segmentReading label="$label" reading="$text" witnesses="$witnesses"/>',
        '</segment>',
      ],
      '</segments>',
    ].join();
    final verse = manuscriptVerse(
      'MRK.1.8',
      answer([
        ('2-8', [('a', 'εγω εβαπτισα υμας υδατι', '…')]),
        ('2-6', [('a', 'εγω εβαπτισα υμας [Mt 3,11]', '.. 28V Or'), ('b', 'om. (cf. 7/8)', '05')]),
        ('3', [('a', 'om.', '01 01C2 03'), ('b', 'μεν', '032rV 28 Or'), ('zu', '', '05')]),
        (
          '4-6',
          [
            ('a', 'εβαπτισα υμας', '01* [28 L563]r'),
            ('b', 'υμας εβαπτισα', '01C2 13'),
            ('zw', 'a/b', '03'),
          ],
        ),
        ('7', [('a', 'om.', '..'), ('b', 'εν', '032'), ('zz', '', 'P137')]),
      ]),
    )!;
    final all = TextStates.of(verse);
    String of(String id) => markedStateText(all.textOf(verse, 0, id));

    test('each manuscript has a text', () {
      expect(of('01'), 'εγω εβαπτισα υμας, υδατι');
      expect(of('01C2'), 'εγω υμας εβαπτισα, υδατι');
      expect(of('05'), ', υδατι');
      expect(of('28'), 'εγω μεν εβαπτισα υμας, υδατι');
      expect(of('032'), 'εγω μεν ⟨?εβαπτισα υμας⟩, εν υδατι');
      // It could stand for either.
      expect(of('03'), 'εγω ⟨…⟩ , υδατι');
      expect(of('P137'), 'εγω ⟨?εβαπτισα υμας⟩, ⟨…⟩ υδατι');
      expect(all.states['01C2']!.base, '01');
      expect(all.states, isNot(contains('…')));
      expect(of('L563'), startsWith('εγω εβαπτισα'));
    });

    test('those that have the same text stand together', () {
      final same = manuscriptVerse(
        'MRK.1.8',
        answer([
          ('2', [('a', 'εγω', '01 03'), ('b', 'om.', '1 13 33')]),
          ('8', [('a', 'υδατι', '01 1 13'), ('b', 'εν υδατι', '03 33')]),
        ]),
      )!;
      expect(
        [for (final v in TextStates.of(same).versionsOf(same, 0)) (v.text, v.states.join(' '))],
        [
          ('εβαπτισα υμας, υδατι', '1 13'),
          ('εγω εβαπτισα υμας, υδατι', '01'),
          ('εγω εβαπτισα υμας, εν υδατι', '03'),
          ('εβαπτισα υμας, εν υδατι', '33'),
        ],
      );
    });

    test('all others are manuscripts, not Fathers and versions', () {
      expect(of(otherManuscripts), 'εγω ⟨?εβαπτισα υμας⟩, υδατι');
      expect(of('Or'), 'εγω μεν ⟨?εβαπτισα υμας⟩, υδατι');
    });

    test('there is none without readings, or with those of other words', () {
      expect(manuscriptVerse('MRK.1.8', answer([])), isNull);
      expect(
        manuscriptVerse(
          'MRK.1.8',
          answer([
            ('12', [('a', 'x', '01')]),
          ]),
        ),
        isNull,
      );
      expect(() => manuscriptVerse('MRK.1.8', 'Service unavailable'), throwsFormatException);
    });
  });

  test('an answer that is no XML is refused', () {
    expect(() => manuscriptReadings('Service unavailable'), throwsFormatException);
    expect(() => manuscriptTranscripts('Service unavailable'), throwsFormatException);
  });

  test('Gregory-Aland witness sigla map to NTVMR docIDs and transcript URLs', () {
    expect(manuscriptDocId('01'), 20001);
    expect(manuscriptDocId('01*'), 20001);
    expect(manuscriptDocId('03C1'), 20003);
    expect(manuscriptDocId('P45'), 10045);
    expect(manuscriptDocId('p66'), 10066);
    expect(manuscriptDocId('33'), 30033);
    expect(manuscriptDocId('1739'), 31739);
    expect(manuscriptDocId('L844'), 40844);
    expect(manuscriptDocId('..'), isNull);
    expect(manuscriptDocId('L:V>'), isNull);
    expect(
      '${manuscriptTranscriptAddress('01*', 'MRK.1.1')}',
      'https://ntvmr.uni-muenster.de/community/vmr/api/transcript/get/'
          '?docID=20001&indexContent=Mark.1.1&format=teiraw',
    );
    expect(
      '${manuscriptTranscriptAddress('P66', 'JHN.1')}',
      'https://ntvmr.uni-muenster.de/community/vmr/api/transcript/get/'
          '?docID=10066&indexContent=John.1&format=teiraw',
    );
    expect(manuscriptTranscriptAddress('01', 'GEN.1.1'), isNull);
  });

  test('TEI manuscript transcriptions merge split verses, supplied text, and corrections', () {
    const xml = '''
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <text><body>
    <div type="book" n="B02">
      <div type="chapter" n="B02K1">
        <ab n="B02K1V1" part="I">
          <w>αρχη</w>
          <w>του</w>
          <w><unclear>ευ</unclear><lb break="no"/>αγγε<supplied>λιου</supplied></w>
        </ab>
        <ab n="B02K1V1" part="F">
          <w><abbr type="nomSac"><hi rend="overline">ιυ</hi></abbr></w>
          <w><abbr type="nomSac"><hi rend="overline">χυ</hi></abbr></w>
          <app>
            <rdg type="orig"></rdg>
            <rdg type="corr" hand="C1"><w>υυ</w><w>θυ</w></rdg>
          </app>
        </ab>
      </div>
    </div>
  </body></text>
</TEI>
''';
    final verses = manuscriptTranscripts(xml);
    expect(verses, hasLength(1));
    expect(verses.single.ref, 'MRK.1.1');
    expect(verses.single.text, 'αρχη του ευαγγε[λιου] ιυ χυ');
    expect(verses.single.corrections, [(orig: '', corr: 'υυ θυ', hand: 'C1')]);

    final imported = importManuscriptTranscript(
      xml,
      PackInfo(
        id: 'ga-01',
        title: 'Codex Sinaiticus (01)',
        language: 'grc',
        licence: Licence.parse('CC-BY-4.0'),
        attribution: manuscriptCredit,
        source: 'https://ntvmr.uni-muenster.de',
      ),
    );
    final pack = Pack.open(imported.pack.build());
    expect(pack.passageCount, 1);
    expect(pack.refs[0], 'MRK.1.1');
    expect(pack.passageText(0), 'αρχη του ευαγγε[λιου] ιυ χυ');
    final states = TextStates.of(pack);
    String of(String hand) => stateText(states.textOf(pack, 0, hand));
    expect(states.states.keys, ['firsthand', 'C1']);
    expect(of('firsthand'), 'αρχη του ευαγγε[λιου] ιυ χυ');
    expect(of('C1'), 'αρχη του ευαγγε[λιου] ιυ χυ υυ θυ');
  });

  test('verses are found by either name that Münster gives them', () {
    const xml = '''
<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
  <ab n="Mark.1.1" xml:id="_Mark.1.1.P360.I1"><w>αρχη</w> <w>του</w></ab>
  <ab n="1Cor.13.2"><w>καν</w></ab>
  <ab n="Phlm.1.3"><w>χαρις</w></ab>
  <ab n="B04K7V1"><w>μετα</w></ab>
  <ab n="Gen.1.1"><w>εν</w></ab>
</body></text></TEI>''';
    expect(
      [for (final v in manuscriptTranscripts(xml)) '${v.ref} ${v.text}'],
      ['MRK.1.1 αρχη του', '1CO.13.2 καν', 'PHM.1.3 χαρις', 'JHN.7.1 μετα'],
    );
  });

  test('words of a correction in the margin stay apart', () {
    const xml = '''
<TEI><ab n="B02K1V1"><app>
  <rdg type="orig" hand="firsthand"><w>και</w></rdg>
  <rdg type="corr" hand="corrector"><seg type="margin"><w>και</w> <w>ει<lb break="no"/>πεν</w></seg></rdg>
</app></ab></TEI>''';
    expect(manuscriptTranscripts(xml).single.corrections.single.corr, 'και ειπεν');
  });
}
