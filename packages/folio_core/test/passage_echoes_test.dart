import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String lang, List<(String ref, String text)> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: lang,
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Ed. $id',
      source: 'test',
      references: 'numbers',
    ),
  );
  for (final (ref, text) in passages) {
    b.passage(ref);
    final words = text.split(' ');
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  return Pack.open(b.build());
}

void main() {
  setUpAll(ensureTerminologyLoaded);

  test('long Greek wording survives sparse six-word windows', () {
    const verse = 'Ὁ οὐρανὸς καὶ ἡ γῆ παρελεύσονται, οἱ δὲ λόγοι μου οὐ μὴ παρέλθωσι.';
    final query = PassageEchoQuery(_pack('mt', 'grc', [('24.35', verse)]), 0);
    final hit = query.match(_pack('lk', 'grc', [('21.33', verse)]), 0);
    expect(hit?.kind, EchoKind.wording);
    expect(hit?.strength, 10);
  });

  test('Latin daily bread with a changed adjective is a candidate', () {
    final query = PassageEchoQuery(
      _pack('mt', 'la', [('6.11', 'Panem nostrum supersubstantialem da nobis hodie,')]),
      0,
    );
    final hit = query.match(
      _pack('lk', 'la', [('11.3', 'Panem nostrum quotidianum da nobis hodie.')]),
      0,
    );
    expect(hit?.kind, EchoKind.paraphrase);
  });

  test('frequent function words do not trigger the multilingual fallback', () {
    for (final (lang, words) in [
      ('de', 'aber nicht ihnen werden'),
      ('fr', 'vous leur dans pour'),
      ('la', 'autem dixit quia vobis'),
      ('grc', 'αὐτοῦ αὐτῷ πρὸς εἶπε'),
    ]) {
      final query = PassageEchoQuery(
        _pack('a', lang, [('1', words)]),
        0,
        registry: TerminologyConcordance(concepts: []),
      );
      expect(query.match(_pack('b', lang, [('2', words)]), 0), isNull, reason: lang);
    }
  });

  test('short English parallels require ordered content words', () {
    final query = PassageEchoQuery(
      _pack('Matthew', 'en', [('6.11', 'Give us this day our daily bread.')]),
      0,
      registry: TerminologyConcordance(concepts: []),
    );
    final candidates = _pack('Luke', 'en', [
      ('11.3', 'Give us day by day our daily bread.'),
      ('reversed', 'Bread daily give.'),
      ('two', 'Give us our bread.'),
      ('partial', 'Give us daily bread.'),
    ]);
    final match = query.match(candidates, 0);
    expect(match?.kind, EchoKind.paraphrase);
    expect(match?.evidence, 'give · daily · bread');
    expect(query.match(candidates, 1), isNull);
    expect(query.match(candidates, 2), isNull);
    expect(query.match(candidates, 3)?.kind, EchoKind.paraphrase);
    expect(query.match(_pack('other', 'de', [('1', 'Give us daily bread.')]), 0), isNull);
  });

  const words = 'wisdom guides reason toward truth through patient study';
  final a = _pack('a', 'en', [('1', words)]);
  final b = _pack('b', 'en', [
    ('1', 'Wisdom guides reason, toward truth through patient study.'),
    ('2', 'Patient study guides wisdom and reason toward justice'),
    ('3', 'A sailor watches silver waves crossing the harbor'),
  ]);
  late final q = PassageEchoQuery(a, 0);
  test('folded wording outranks overlap', () => expect(q.match(b, 0)?.kind, EchoKind.wording));
  test(
    'reordered terms are only a candidate',
    () => expect(q.match(b, 1)?.kind, EchoKind.paraphrase),
  );
  test('reversed words share concepts but do not establish paraphrase', () {
    final reversed = _pack('reverse', 'en', [('1', words.split(' ').reversed.join(' '))]);
    expect(q.match(reversed, 0)?.kind, EchoKind.theme);
  });
  test('unrelated and same passage excluded', () {
    expect(q.match(a, 0), isNull);
    expect(q.match(b, 2), isNull);
  });
  test('repeated function words do not suffice', () {
    const phrase = 'that they will have this with them';
    final pack = _pack('c', 'en', [('1', phrase), ('2', phrase)]);
    expect(PassageEchoQuery(pack, 0).match(pack, 1), isNull);
  });
  test('two concepts across languages, one is insufficient', () {
    final terms = TerminologyConcordance(
      concepts: [
        for (final (en, la) in [('wisdom', 'sapientia'), ('truth', 'veritas')])
          TermConcept(
            id: en,
            label: en,
            domain: 'test',
            expressions: [
              TermExpression(language: 'en', form: en),
              TermExpression(language: 'la', form: la),
            ],
          ),
      ],
    );
    final latin = _pack('la', 'la', [('1', 'sapientia et veritas'), ('2', 'veritas')]);
    final query = PassageEchoQuery(a, 0, registry: terms);
    expect(query.match(latin, 0)?.kind, EchoKind.theme);
    expect(query.match(latin, 1), isNull);
  });
  test('lexicon uses structured quotations, not incidental prose', () {
    final builder = PackBuilder(
      PackInfo(
        id: 'dict',
        title: 'dict',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'test',
        references: 'lexicon',
      ),
    );
    builder.passage('entry');
    builder.token('entry');
    builder.annotations.add(Annotation('sense', 0, 1, {'citation': 'Work|2.4|$words'}));
    builder.passage('prose');
    builder.token(words);
    final lex = Pack.open(builder.build());
    expect(q.match(lex, 0)?.evidence, contains('Work 2.4'));
    expect(q.match(lex, 1), isNull);
  });
}
