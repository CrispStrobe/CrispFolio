import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

/// What the program shows can be typed again: names of books, headings, and
/// the values of the analysis.
void main() {
  Pack pack() {
    final builder =
        PackBuilder(
            PackInfo(
              id: 'shown',
              title: 'Shown',
              language: 'grc',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'test',
              source: 'test',
              references: 'plain',
            ),
          )
          ..passage('head1')
          ..token('Τίτλος', layers: {'gloss': 'title'})
          ..passage('1.head1')
          ..token('Κεφάλαιον', layers: {'gloss': 'chapter'})
          ..passage('1.1')
          ..token('ἀποκτεῖναι', after: ' ', layers: {'gloss': 'to kill'})
          ..token('ἀπέκτεινα', layers: {'gloss': 'I killed'})
          ..passage('11.head1')
          ..token('Ἄλλο', layers: {'gloss': 'other'});
    return Pack.open(builder.build());
  }

  test('every book by every name that is shown', () {
    const books =
        'GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH EZR NEH EST JOB PSA PRO ECC SNG '
        'ISA JER LAM EZK DAN HOS JOL AMO OBA JON MIC NAM HAB ZEP HAG ZEC MAL TOB JDT WIS SIR BAR '
        'LJE SUS BEL 1MA 2MA 3MA 4MA 1ES ODA PSS SusTh BelTh DanTh MAT MRK LUK JHN ACT ROM 1CO '
        '2CO GAL EPH PHP COL 1TH 2TH 1TI 2TI TIT PHM HEB JAS 1PE 2PE 1JN 2JN 3JN JUD REV';
    for (final book in books.split(' ')) {
      for (final language in ['en', 'de', 'fr']) {
        final shown = displayRef('$book.1.2', 'bible', language: language);
        expect(normaliseRef(shown, 'bible'), '$book.1.2', reason: shown);
      }
    }
    expect(normaliseRef('Levitikus 1,2', 'bible'), 'LEV.1.2');
    expect(normaliseRef('Lettre de Jeremie 1', 'bible'), 'LJE.1');
  });

  test('headings', () {
    final text = pack();
    for (final language in ['en', 'de', 'fr']) {
      for (var i = 0; i < text.passageCount; i++) {
        final shown = displayRef(text.refs[i], 'plain', language: language);
        expect(text.resolve(shown), [i], reason: shown);
      }
    }
    expect(text.resolve('2, heading'), isEmpty);
  });

  test('values of several words', () {
    final text = pack();
    int found(String query) =>
        Query.parse(query).run(text).fold(0, (sum, hit) => sum + hit.spans.length);
    for (final query in ['gloss:"to kill"', 'gloss:to_kill', 'gloss="to kill"']) {
      expect(found(query), 1, reason: query);
    }
    expect(found('gloss:"to  kill"'), 1);
    expect(found('gloss:"i killed" -gloss:"to die"'), 1);
    expect(found('gloss:"i killed" -gloss:"to kill"'), 0);
    expect(found('"gloss:to_kill gloss:i_killed"'), 1, reason: 'a phrase');
    expect(() => Query.parse('gloss:"to kill'), throwsFormatException);
  });

  Pack made(List<String> refs, {String references = 'plain'}) {
    final builder = PackBuilder(
      PackInfo(
        id: 'named',
        title: 'Named',
        language: 'grc',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'test',
        references: references,
      ),
    );
    for (final ref in refs) {
      builder
        ..passage(ref)
        ..token('λόγος');
    }
    return Pack.open(builder.build());
  }

  test('parts that have names', () {
    final text = made([
      'Letter to R Joseph.1',
      'Part 1.1.1',
      'Part 1.1.2',
      'Part 1.2.1',
      'Part 1.2.2',
      'Part 2.1.1',
      'Be-Reshit.1',
      'VOL._VI._XIII—XXX..1.head1',
    ]);
    for (var i = 0; i < text.passageCount; i++) {
      for (final language in ['en', 'de', 'fr']) {
        final shown = displayRef(text.refs[i], 'plain', language: language);
        expect(text.resolve(shown), [i], reason: shown);
      }
    }
    expect(text.resolve('Part 1'), [1, 2, 3, 4]);
    expect(text.resolve('part 1, 2'), [3, 4]);
    expect(text.resolve('Part 1.2.1-2'), [3, 4]);
    expect(text.resolve('Part 1.2–Part 2.1'), [3, 4, 5]);
    expect(text.resolve('be-reshit 1'), [6]);
    expect(text.resolve('Part 3'), isEmpty);
    expect(text.resolve('Part'), isEmpty);
  });

  test('words of an edition, which are stored only where they differ', () {
    final builder =
        PackBuilder(
            PackInfo(
              id: 'edited',
              title: 'Edited',
              language: 'grc',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'test',
              source: 'test',
              references: 'plain',
            ),
          )
          ..passage('1')
          ..token('κἂν', after: ' ', layers: {editionLayer: 'καὶ ἂν'})
          ..token('λόγος', after: ' ', layers: {editionLayer: 'λόγος'})
          ..token('λόγος', after: ' ', layers: {editionLayer: 'λόγον'})
          ..token('περισσός', layers: {editionLayer: ''});
    final text = Pack.open(builder.build());
    List<int> found(String query) => [
      for (final hit in Query.parse(query).run(text))
        for (final span in hit.spans) span.start,
    ];
    expect(found('edition:λογος'), [1]);
    expect(found('edition:λογ*'), [1, 2]);
    expect(found('edition:"καὶ ἂν"'), [0]);
    expect(found('edition:κἂν'), isEmpty);
    expect(found('edition:περισσός'), isEmpty);
    expect(found('edition:λόγος edition:λόγον'), [1, 2]);
    expect(found('"edition:λόγος edition:λόγον"'), [1]);
    expect(found('λόγος'), [1, 2]);
    expect(found('λόγον'), [2]);
  });
}
