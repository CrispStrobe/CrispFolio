import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import 'translation_test.dart' show info;

/// Words are divided at spaces, and marks at their ends become punctuation.
Pack text(
  String id,
  String language,
  Map<String, String> passages, {
  String references = 'plain',
  List<String>? links,
}) {
  final builder = PackBuilder(info(id, language, references: references));
  var n = 0;
  for (final MapEntry(key: ref, value: words) in passages.entries) {
    final found = RegExp(r'([\p{L}\p{M}\d]+)([^\p{L}\d]*)', unicode: true).allMatches(words);
    builder.passage(ref, lead: words.substring(0, found.firstOrNull?.start ?? 0));
    for (final m in found) {
      builder.token(m[1]!, after: m[2]!, layers: {'link:la': ?links?[n++]});
    }
  }
  return Pack.open(builder.build());
}

List<(String, String)> read(Pack a, int passage, Pack? b) => [
  for (final l in alignedLines(a, passage, b))
    (
      l.source == null ? '' : stretchText(a, l.source!),
      [for (final s in l.other) stretchText(b!, s)].join(' '),
    ),
];

void main() {
  test('short dialogue turns keep Greek and German speaker labels with their speech', () {
    final a = PackBuilder(info('a', 'grc', references: 'plain'))..passage('4a');
    for (final (word, gap, speaker) in [
      ('ΣΩ', '. ', 'A'),
      ('Τίς', ' ', 'A'),
      ('οὗτος', ';\n', 'A'),
      ('ΕΥΘ', '. ', 'B'),
      ('Διώκω', '.\n', 'B'),
      ('ΣΩ', '. ', 'A'),
      ('Τίνα', ';', 'A'),
    ]) {
      a.token(word, after: gap, layers: {speakerLayer: speaker});
    }
    final greek = Pack.open(a.build());
    final german = text('b', 'de', {'4a': 'Sok. Wer ist es? Euth. Ich verfolge, Sok. Und wen?'});
    final pairs = read(greek, 0, german);
    expect(pairs, [
      ('ΣΩ. Τίς οὗτος;', 'Sok. Wer ist es?'),
      ('ΕΥΘ. Διώκω.', 'Euth. Ich verfolge,'),
      ('ΣΩ. Τίνα;', 'Sok. Und wen?'),
    ]);
    expect(read(german, 0, greek), [for (final pair in pairs) (pair.$2, pair.$1)]);
    final damaged = text('c', 'de', {'4a': 'Sok. Wer ist es? Ich verfolge. Sok. Und wen?'});
    expect(read(greek, 0, damaged).any((pair) => pair.$1.endsWith('ΕΥΘ.')), isFalse);
  });

  test('unmarked parallel dialogues require the same recurring speaker pattern', () {
    final a = text('a', 'grc', {'4a': 'ΣΩ. Τίς οὗτος; ΕΥΘ. Διώκω, ΣΩ. Τίνα;'});
    final b = text('b', 'de', {'4a': 'Sok. Wer ist es? Euth. Ich verfolge, Sok. Und wen?'});
    expect(read(a, 0, b), [
      ('ΣΩ. Τίς οὗτος;', 'Sok. Wer ist es?'),
      ('ΕΥΘ. Διώκω,', 'Euth. Ich verfolge,'),
      ('ΣΩ. Τίνα;', 'Sok. Und wen?'),
    ]);
    final c = text('c', 'de', {'4a': 'Sok. Wer ist es? Euth. Ich verfolge, Tim. Und wen?'});
    // Ordinary punctuation can still give three lines. It must not force a
    // change of speaker after the comma when the labels disagree.
    expect(read(a, 0, c), isNot(contains(('ΕΥΘ. Διώκω,', 'Euth. Ich verfolge,'))));
  });

  test('Greek punctuation separates sentences in ordinary prose', () {
    final greek = text('a', 'grc', {'1': 'ἓν δύο τρία; τέσσαρα πέντε ἕξ· ἑπτά.'});
    expect(read(greek, 0, null).length, 3);
  });

  final latin = text('la', 'la', {
    '1':
        'Omnis homo naturaliter scire desiderat. Signum est sensuum dilectio! '
        'Et dixit: «Veni mecum ad montem altum, amice». Finis est.',
  });

  test('sentences stand beside those that render them', () {
    final english = text('en', 'en', {
      '1':
          'Every man by nature desires to know. A sign is the love of the senses! '
          'And he said: “Come with me to the high mountain, my friend.” The end has come.',
    });
    expect(read(latin, 0, english), [
      ('Omnis homo naturaliter scire desiderat.', 'Every man by nature desires to know.'),
      ('Signum est sensuum dilectio!', 'A sign is the love of the senses!'),
      (
        'Et dixit: «Veni mecum ad montem altum, amice».',
        'And he said: “Come with me to the high mountain, my friend.”',
      ),
      ('Finis est.', 'The end has come.'),
    ]);
  });

  test('two sentences of the translation can render one', () {
    final english = text('en', 'en', {
      '1':
          'Every man desires. By nature he wants to know. A sign is the love of the senses! And he '
          'said, “Come with me to the high mountain, my friend.” The end has come.',
    });
    expect(read(latin, 0, english).first, (
      'Omnis homo naturaliter scire desiderat.',
      'Every man desires. By nature he wants to know.',
    ));
  });

  test('shortened names and ordinal numbers do not end a sentence', () {
    List<String> sentences(String language, String words) => [
      for (final (line, _) in read(text('x', language, {'1': words}), 0, null)) line,
    ];
    expect(
      sentences(
        'la',
        'Senatus ob res feliciter a P. Scipione gestas supplicationem decrevit. Is venit.',
      ),
      ['Senatus ob res feliciter a P. Scipione gestas supplicationem decrevit.', 'Is venit.'],
    );
    expect(sentences('la', 'Eo anno consul Cn. Domitius fuit. Bellum gerebat.'), [
      'Eo anno consul Cn. Domitius fuit.',
      'Bellum gerebat.',
    ]);
    expect(sentences('de', 'Er kam erst am 2. April z. B. nach Rom. Dann ging er.'), [
      'Er kam erst am 2. April z. B. nach Rom.',
      'Dann ging er.',
    ]);
    expect(sentences('en', 'He is older than I. But she is not.'), [
      'He is older than I.',
      'But she is not.',
    ]);
  });

  test('without another text, sentences stand alone', () {
    expect(read(latin, 0, null).map((r) => r.$1), [
      'Omnis homo naturaliter scire desiderat.',
      'Signum est sensuum dilectio!',
      'Et dixit: «Veni mecum ad montem altum, amice».',
      'Finis est.',
    ]);
  });

  test('linked words count more than lengths, and show what is left out', () {
    final source = text('la', 'la', {
      '1': 'Unus duo tres. Quattuor quinque sex. Septem octo novem.',
    });
    final english = text(
      'en',
      'en',
      {'1': 'One two three. Seven eight nine.'},
      links: ['1', '2', '3', '7', '8', '9'],
    );
    expect(read(source, 0, english), [
      ('Unus duo tres.', 'One two three.'),
      ('Quattuor quinque sex.', ''),
      ('Septem octo novem.', 'Seven eight nine.'),
    ]);
  });

  test('every word is shown once, however the texts differ', () {
    final long = text('la', 'la', {
      '1': [for (var i = 0; i < 30; i++) 'una bona sententia$i est.'].join(' '),
    });
    for (final count in [1, 2, 7, 31, 90]) {
      final other = text('en', 'en', {
        '1': [for (var i = 0; i < count; i++) 'this one is sentence $i.'].join(' '),
      });
      var a = 0, b = 0;
      for (final l in alignedLines(long, 0, other)) {
        expect(l.source == null || l.other.isEmpty, isFalse);
        expect(l.source!.from, a);
        a = l.source!.to;
        for (final s in l.other) {
          expect(s.from, b);
          b = s.to;
        }
      }
      expect((a, b), (long.tokenCount, other.tokenCount));
    }
  });

  test('sections stand beside their part of a larger one', () {
    final caesar = text('caesar', 'la', {
      '5.46': 'Caesar litteras accepit.',
      '5.47.1': 'Hora circiter tertia ab antecursoribus de Crassi adventu certior factus est.',
      '5.47.2': 'Eo die milia passuum viginti procedit. Crassum Samarobrivae praeficit',
      '5.47.3': 'legionemque ibi totam attribuit. Fabius cum legione in itinere occurrit.',
      '5.48': 'Finis est.',
    });
    final english = text('caesar-en', 'en', {
      '5.46': 'Caesar received the letter.',
      '5.47':
          'About the third hour he learned from the scouts of the arrival of Crassus. '
          'That day he advances twenty miles. He appoints Crassus over Samarobriva and '
          'assigns him a legion. Fabius meets him on the march with his legion.',
      '5.49': 'Something else.',
    });
    expect(dividedAlike(caesar, english), isTrue);
    expect(
      [for (var p = 0; p < 5; p++) alongside(caesar, p, english)],
      [
        [0],
        [1],
        [1],
        [1],
        isEmpty,
      ],
    );
    expect(read(caesar, 1, english), [
      (
        'Hora circiter tertia ab antecursoribus de Crassi adventu certior factus est.',
        'About the third hour he learned from the scouts of the arrival of Crassus.',
      ),
    ]);
    expect(read(caesar, 2, english), [
      ('Eo die milia passuum viginti procedit.', 'That day he advances twenty miles.'),
      (
        'Crassum Samarobrivae praeficit',
        'He appoints Crassus over Samarobriva and assigns him a legion.',
      ),
    ]);
    expect(read(caesar, 3, english), [
      ('legionemque ibi totam attribuit.', ''),
      ('Fabius cum legione in itinere occurrit.', 'Fabius meets him on the march with his legion.'),
    ]);
    expect(
      [for (var p = 1; p < 4; p++) ...partBeside(caesar, p, english)].map((s) => s.to - s.from),
      [14, 16, 9],
    );
    expect(beginningBeside(caesar, 1, english), [1]);
    expect(beginningBeside(caesar, 2, english), isEmpty);
  });

  test('passages that only the other text has find a place', () {
    Pack bible(String id, List<String> refs) =>
        text(id, 'en', {for (final r in refs) r: 'word of $r'}, references: 'bible');
    final a = bible('a', ['MRK.9.43', 'MRK.9.45', 'MRK.10.1']);
    final b = bible('b', ['MRK.9.42', 'MRK.9.43', 'MRK.9.44', 'MRK.9.45', 'MRK.9.46', 'MRK.11.1']);
    List<String> refs(List<int> found) => [for (final q in found) b.refs[q]];
    final first = onlyBeside(a, 0, b);
    expect(refs(first.before), ['MRK.9.42']);
    expect(refs(first.after), ['MRK.9.44']);
    final second = onlyBeside(a, 1, b);
    expect(refs(second.before), isEmpty);
    expect(refs(second.after), ['MRK.9.46']);
    expect(onlyBeside(a, 2, b).after, isEmpty, reason: 'chapter 11 is not in the text at all');
  });

  test('fast paths match full semantics for text, leadBefore, refs, and interlinear', () {
    final p = text('s', 'en', {'1.1': '“First word.” Second word! “Third word.”'});
    expect(p.text(0, 0), '');
    expect(p.text(2, 1), '');
    expect(p.text(0, 1), 'First');
    expect(p.text(1, 2), 'word.”');
    expect(p.annotationsOf(0), isEmpty);
    for (var t = p.start(0); t < p.end(0); t++) {
      expect(leadBefore(p, t, passage: 0), leadBefore(p, t));
    }
    expect(leadBefore(p, 0, passage: 0), '“');
    expect(leadBefore(p, 1, passage: 0), '');
    expect(leadBefore(p, 4, passage: 0), '“');

    expect(displayRef('5.47.2', 'section'), '5.47.2');
    expect(displayRef('5.47.head1', 'section'), '5.47, heading');
    expect(displayRef('head', 'section', language: 'de'), 'Überschrift');

    // Exercise >8 sentences (binary search in stretch lookup) with word links.
    final longSrc = PackBuilder(
      PackInfo(
        id: 'long-src',
        title: 'Long Src',
        edition: 'e',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'a',
        source: 's',
      ),
    );
    final longDst = PackBuilder(
      PackInfo(
        id: 'long-dst',
        title: 'Long Dst',
        edition: 'e',
        language: 'de',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'a',
        source: 's',
      ),
    );
    longSrc.passage('1.1');
    longDst.passage('1.1');
    var srcWord = 0;
    for (var s = 0; s < 10; s++) {
      for (var w = 0; w < 3; w++) {
        srcWord++;
        final end = w == 2;
        longSrc.token('s${s}_$w', after: end ? '. ' : ' ');
        longDst.token(
          'd${s}_$w',
          after: end ? '. ' : ' ',
          layers: {'link:long-src': w == 1 ? '$srcWord?' : '$srcWord'},
        );
      }
    }
    final srcPack = Pack.open(longSrc.build());
    final dstPack = Pack.open(longDst.build());
    final lines = alignedLines(srcPack, 0, dstPack);
    expect(lines, hasLength(10));
    final units = interlinear(srcPack, 0, dstPack);
    expect(units, hasLength(30));
    expect(units[0].words, [0]);
    expect(units[0].sure, isTrue);
    expect(units[1].words, [1]);
    expect(units[1].sure, isFalse);

    // sentenceTree returns null for an all-empty head layer and builds the
    // dependency tree without redundant binary searches when populated.
    final emptyHeads = PackBuilder(
      PackInfo(
        id: 'empty-heads',
        title: 'Empty',
        edition: 'e',
        language: 'grc',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'a',
        source: 's',
      ),
    )..passage('1.1');
    emptyHeads
      ..token('a', after: ' ', layers: {'head': ''})
      ..token('b', after: '.', layers: {'head': ''});
    expect(sentenceTree(Pack.open(emptyHeads.build()), 0), isNull);

    final withHeads = PackBuilder(
      PackInfo(
        id: 'with-heads',
        title: 'Heads',
        edition: 'e',
        language: 'grc',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'a',
        source: 's',
      ),
    )..passage('1.1');
    withHeads
      ..token('The', after: ' ', layers: {'head': '1', 'relation': 'det'})
      ..token('word', after: ' ', layers: {'head': '2', 'relation': 'nsubj'})
      ..token('was', after: '.', layers: {'head': '', 'relation': ''});
    final tree = sentenceTree(Pack.open(withHeads.build()), 0)!;
    expect(tree.from, 2);
    expect(tree.children.map((c) => c.from), [1]);
    expect(tree.children.single.children.map((c) => c.from), [0]);
  });
}
