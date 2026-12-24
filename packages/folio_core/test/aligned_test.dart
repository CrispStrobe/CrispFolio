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
}
