import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

/// Words with letters are tokens, the rest stands after them.
Pack _pack(Map<String, String> passages, {void Function(PackBuilder pack)? also}) {
  final builder = PackBuilder(
    PackInfo(
      id: 'test',
      title: 'Test',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'nobody',
      source: 'test',
    ),
  );
  passages.forEach((ref, text) {
    builder.passage(ref);
    for (final m in RegExp(r'(\p{L}+)(\P{L}*)', unicode: true).allMatches(text)) {
      builder.token(m[1]!, after: m[2]!.isEmpty ? ' ' : m[2]!);
    }
  });
  also?.call(builder);
  return Pack.open(builder.build());
}

String _of(Pack pack, String state, [int passage = 0]) =>
    markedStateText(TextStates.of(pack).textOf(pack, passage, state));

void main() {
  final edition = _pack({'1': 'Arma virumque cano, Troiae', '2': 'qui primus ab oris'});

  test('readings instead of words, between them and before them', () {
    final pack = Pack.open(
      withReadings(edition, [
        const OwnReading(ReadingPlace.of(1, 2), 'virum', ['M', 'P'], note: 'fol. 1r', by: 'me'),
        OwnReading(ReadingPlace.behind(edition, 2), 'bene', const ['M']),
        const OwnReading(ReadingPlace.before(4), 'olim', ['P']),
        const OwnReading(ReadingPlace.of(6, 7), '', ['P']),
        const OwnReading(ReadingPlace.of(7, 8), '', ['M'], kind: NoReading.missing),
      ]),
    );
    expect(pack.passageText(0), edition.passageText(0));
    expect(_of(pack, 'M'), 'Arma virum cano bene, Troiae');
    expect(_of(pack, 'P'), 'Arma virum cano, Troiae');
    expect(_of(pack, 'M', 1), 'qui primus ⟨?ab⟩ ⟨…⟩');
    expect(_of(pack, 'P', 1), 'olim qui primus oris');
    final reading = TextStates.of(pack).places.first.readings.last;
    expect(reading.data, containsPair('note', 'fol. 1r'));
    expect(reading.isOwn, isTrue);
  });

  test('a witness has one reading at a place, and can lose it again', () {
    var pack = Pack.open(
      withReadings(edition, [
        const OwnReading(ReadingPlace.of(0, 1), 'Armo', ['M', 'P']),
      ]),
    );
    pack = Pack.open(
      withReadings(pack, [
        const OwnReading(ReadingPlace.of(0, 1), 'Armis', ['M']),
      ]),
    );
    expect(_of(pack, 'M'), startsWith('Armis'));
    expect(_of(pack, 'P'), startsWith('Armo'));
    expect(TextStates.of(pack).places, hasLength(1));
    // Later ones may stand further ahead in the text.
    final both = Pack.open(
      withReadings(
        Pack.open(
          withReadings(pack, [
            const OwnReading(ReadingPlace.of(4, 5), 'quis', ['M']),
          ]),
        ),
        [
          const OwnReading(ReadingPlace.of(1, 2), 'virum', ['M']),
        ],
      ),
    );
    expect([for (final a in both.annotations) a.start], [0, 0, 0, 1, 1, 4, 4]);
    pack = Pack.open(withoutReadings(pack, ['M'], place: const ReadingPlace.of(0, 1)));
    expect(_of(pack, 'M'), startsWith('⟨?Arma⟩'));
    pack = Pack.open(withoutReadings(pack, ['P']));
    expect(pack.annotations, isEmpty);
    expect(pack.states, isEmpty);
  });

  test('what a reader found stands above the edition, which keeps its own', () {
    final printed = _pack(
      {'1': 'Arma virumque cano'},
      also: (b) {
        b.states.add(const TextState('M', name: 'Mediceus'));
        b.annotations
          ..add(
            Annotation('reading', 0, 1, {'app': '1', 'text': 'Arma', 'shown': 'yes', 'wit': 'P'}),
          )
          ..add(Annotation('reading', 0, 1, {'app': '1', 'text': 'Armo', 'wit': 'M R'}));
      },
    );
    var pack = Pack.open(
      withReadings(printed, [
        const OwnReading(ReadingPlace.of(0, 1), 'Arma', ['M']),
      ]),
    );
    expect(TextStates.of(pack).places, hasLength(1));
    expect(_of(pack, 'M'), 'Arma virumque cano');
    expect(_of(pack, 'R'), 'Armo virumque cano');
    pack = Pack.open(withoutReadings(pack, ['M', 'R']));
    expect(_of(pack, 'M'), 'Armo virumque cano');
    expect(pack.annotations, hasLength(2));
    expect(pack.states.single.name, 'Mediceus');
  });

  test('a gap of one witness says nothing about the others', () {
    final pack = Pack.open(
      withReadings(edition, [
        const OwnReading(ReadingPlace.of(0, 8), '', ['M'], kind: NoReading.missing),
        const OwnReading(ReadingPlace.of(1, 2), 'virum', ['P']),
      ]),
    );
    expect(_of(pack, 'P'), 'Arma virum cano, Troiae');
    expect(_of(pack, 'M'), '⟨…⟩');
  });

  test('of a long gap only the first and last words are written down', () {
    final long = _pack({
      '1': [for (var i = 0; i < 40; i++) 'unus duo'].join(' '),
    });
    final pack = Pack.open(
      withReadings(long, [
        const OwnReading(ReadingPlace.of(0, 80), '', ['M'], kind: NoReading.missing),
      ]),
    );
    expect(pack.annotations.first.data['text'], 'unus duo unus … duo unus duo');
    expect(_of(pack, 'M'), '⟨…⟩');
  });

  test('a transcript becomes a witness with the same text', () {
    final transcript = _pack({'1': 'cano, Troie semper', '2': 'olim qui ab horis'});
    final readings = readingsOf(edition, transcript, 'T');
    final pack = Pack.open(
      withReadings(edition, readings, states: const [TextState('T', collated: true)]),
    );
    // The beginning is lost, a word in the middle is left out.
    expect(_of(pack, 'T'), '⟨…⟩ cano, Troie semper');
    expect(_of(pack, 'T', 1), 'olim qui ab horis');
    expect(
      [for (final r in readings) r.kind].nonNulls.toSet(),
      containsAll([NoReading.missing, 'spelling']),
    );
    // It has the words of the edition where others differ.
    final more = Pack.open(
      withReadings(pack, [
        const OwnReading(ReadingPlace.of(2, 3), 'canto', ['M']),
      ]),
    );
    expect(_of(more, 'T'), '⟨…⟩ cano, Troie semper');
  });

  test('a verse that only a transcript has stands at its number', () {
    final base = _pack({'1': 'unus duo', '2': '', '3': 'quinque sex'});
    final pack = Pack.open(
      withReadings(
        base,
        readingsOf(base, _pack({'1': 'unus duo', '2': 'tres quattuor', '3': 'quinque sex'}), 'T'),
      ),
    );
    expect(
      [for (var p = 0; p < 3; p++) _of(pack, 'T', p)],
      ['unus duo', 'tres quattuor', 'quinque sex'],
    );
  });

  test('a new version of the text keeps the readings whose words are still there', () {
    final own = Pack.open(
      withReadings(
        edition,
        [
          const OwnReading(ReadingPlace.of(1, 2), 'virum', ['M']),
          OwnReading(ReadingPlace.behind(edition, 7), 'venit', const ['M']),
        ],
        states: const [TextState('M', name: 'Mediceus')],
      ),
    );
    final next = _pack({
      '0': 'Prooemium',
      '1': 'Arma virumque cano, Troiae',
      '2': 'qui primum ab oris',
    });
    final (:bytes, :kept, :lost) = keepOwnReadings(own, next)!;
    expect((kept, lost), (1, 1));
    expect(_of(Pack.open(bytes), 'M', 1), 'Arma virum cano, Troiae');
    expect(keepOwnReadings(edition, next), isNull);
    expect(keepOwnReadings(own, own), isNull);
  });

  test(
    'a witness that was compared has the words of the edition only where nothing differs near',
    () {
      final pack = Pack.open(
        withReadings(
          edition,
          [
            const OwnReading(ReadingPlace.of(1, 3), 'viros canto', ['M']),
            const OwnReading(ReadingPlace.of(2, 3), 'cana', ['T']),
            const OwnReading(ReadingPlace.of(4, 6), '', ['T'], kind: NoReading.missing),
            const OwnReading(ReadingPlace.of(5, 6), 'primum', ['M']),
            const OwnReading(ReadingPlace.of(6, 7), 'ex', ['M']),
            OwnReading(ReadingPlace.behind(edition, 7), 'venit', const ['T']),
            const OwnReading(ReadingPlace.of(7, 8), 'horis', ['M']),
          ],
          states: const [TextState('T', collated: true)],
        ),
      );
      final all = TextStates.of(pack);
      expect(
        [
          for (final p in all.places)
            if (all.silentAt(p).contains('T')) p.wordsOf(pack),
        ],
        ['ab', 'oris'],
      );
    },
  );

  test('a reader says which reading arose from which, and the edition stays as it is', () {
    Pack text(List<String> words) => _pack(
      {'1': words.join(' '), '2': 'qui primus ab oris'},
      also: (b) => b.annotations.addAll([
        Annotation('reading', 1, 2, {
          'app': '7',
          'text': 'virumque',
          'wit': 'A',
          'shown': 'yes',
          'key': 'a',
        }),
        Annotation('reading', 1, 2, {
          'app': '7',
          'text': 'virum',
          'wit': 'B',
          'key': 'b',
          'parent': 'a',
        }),
        Annotation('reading', 1, 2, {'app': '7', 'text': 'viros', 'wit': 'C'}),
      ]),
    );
    final pack = text(['Arma', 'virumque', 'cano']);
    VariationPlace first(Pack p) => TextStates.of(p).places.first;
    expect(first(pack).order, [('virum', 'virumque')]);
    final own = Pack.open(
      withDescent(pack, first(pack), const [('virumque', 'virum'), ('viros', 'virum')]),
    );
    expect(first(own).order, [('virumque', 'virum'), ('viros', 'virum')]);
    expect(ownDescent(own, first(own)), first(own).order);
    expect(hasOwnReadings(own), isTrue);
    expect(Genealogy.of(TextStates.of(own), least: 0).ancestorsOf('A').map((k) => k.other), ['B']);

    // It is kept in a new version, if the passage is the same there.
    final (:bytes, :kept, :lost) = keepOwnReadings(own, text(['Arma', 'virumque', 'cano']))!;
    expect((kept, lost), (1, 0));
    expect(first(Pack.open(bytes)).order, first(own).order);
    expect(keepOwnReadings(own, text(['Arma', 'virumque', 'canto']))!.lost, 1);

    // Open is something else than nothing said.
    final open = Pack.open(withDescent(own, first(own), const []));
    expect(first(open).order, isEmpty);
    final supposed = Genealogy.of(TextStates.of(open), least: 0, priority: Priority.edition);
    expect(supposed.hasDirection, isFalse);
    expect(first(Pack.open(withDescent(open, first(open), null))).order, first(pack).order);

    expect(
      () => withDescent(pack, first(pack), const [('viros', 'virum'), ('virum', 'viros')]),
      throwsFormatException,
    );
    expect(() => withDescent(pack, first(pack), const [('viros', 'vir')]), throwsFormatException);
  });

  test('the order of readings goes with the last of them', () {
    const place = ReadingPlace.of(1, 2);
    var pack = Pack.open(
      withReadings(edition, [
        const OwnReading(place, 'virum', ['M']),
      ]),
    );
    pack = Pack.open(
      withDescent(pack, TextStates.of(pack).places.single, const [('virum', 'virumque')]),
    );
    expect(TextStates.of(pack).places.single.order, [('virum', 'virumque')]);
    final left = Pack.open(withoutReadings(pack, const ['M'], place: place));
    expect(hasOwnReadings(left), isFalse);
  });

  test('signs with spaces are refused', () {
    expect(problemOfSign('P 66'), isNotNull);
    expect(problemOfSign('P66'), isNull);
    expect(
      () => withReadings(edition, [
        const OwnReading(ReadingPlace.of(0, 1), 'Armo', ['P 66']),
      ]),
      throwsFormatException,
    );
  });
}
