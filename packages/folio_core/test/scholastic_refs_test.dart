import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _scholasticPack(List<(String ref, String text)> passages) {
  final b = PackBuilder(
    PackInfo(
      id: 'scotus-ord',
      title: 'Ordinatio',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Fixture',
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
  test('parseScholasticRef handles liber, distinctio, quaestio, articulus, argumentum forms', () {
    final sent = parseScholasticRef('Sent. I, d. 3, q. 2, a. 1, ad 2')!;
    expect(sent.work, 'Sent.');
    expect(sent.liber, '1');
    expect(sent.distinctio, '3');
    expect(sent.quaestio, '2');
    expect(sent.articulus, '1');
    expect(sent.argumentKind, ScholasticArgumentKind.reply);
    expect(sent.argumentNumber, '2');
    expect(sent.canonical, 'l1.d3.q2.a1.ad2');
    expect(sent.formatted, 'Sent., lib. 1, d. 3, q. 2, a. 1, ad 2');

    final leadingRoman = parseScholasticRef('II Sent., dist. 17, q. un., art. 2, arg. 3')!;
    expect(leadingRoman.liber, '2');
    expect(leadingRoman.distinctio, '17');
    expect(leadingRoman.quaestio, 'un');
    expect(leadingRoman.articulus, '2');
    expect(leadingRoman.argumentKind, ScholasticArgumentKind.argumentum);
    expect(leadingRoman.argumentNumber, '3');

    final summa = parseScholasticRef('ST I-II, q. 94, a. 2, corp.')!;
    expect(summa.work, 'ST');
    expect(summa.liber, '1-2');
    expect(summa.quaestio, '94');
    expect(summa.articulus, '2');
    expect(summa.argumentKind, ScholasticArgumentKind.corpus);

    final sedContra = parseScholasticRef('lib. 1, d. 8, q. 1, sed contra')!;
    expect(sedContra.liber, '1');
    expect(sedContra.distinctio, '8');
    expect(sedContra.quaestio, '1');
    expect(sedContra.argumentKind, ScholasticArgumentKind.sedContra);

    final adArg = parseScholasticRef('d. 2, q. 1, ad arg. 4')!;
    expect(adArg.argumentKind, ScholasticArgumentKind.reply);
    expect(adArg.argumentNumber, '4');

    // Plain numeric or biblical citations are not misclassified.
    expect(parseScholasticRef('JHN.1.1'), isNull);
    expect(parseScholasticRef('1.2.3'), isNull);
    expect(parseScholasticRef(''), isNull);
  });

  test('resolveScholasticRef and Pack.resolve distinguish exact, ancestor, and missing hits', () {
    final pack = _scholasticPack([
      ('l1.d3.q2.a1', 'Utrum esse et unitas convertantur in Deo.'),
      ('l1.d3.q2.a1.ad2', 'Ad secundum dicendum quod intellectus agens illuminat.'),
      ('1.17.4.2', 'De habitu caritatis in anima.'),
      ('1-2.94.2', 'Utrum lex naturalis contineat plura praecepta.'),
    ]);

    // Exact match on compact SCTA-style ref.
    final exact = resolveScholasticRef(pack, 'Sent. I, d. 3, q. 2, a. 1, ad 2');
    expect(exact.level, ScholasticMatchLevel.exact);
    expect(exact.passages, [1]);
    expect(exact.matchedRefs, ['l1.d3.q2.a1.ad2']);

    // Ancestor fallback when edition does not subdivide a requested argumentum.
    final ancestor = resolveScholasticRef(pack, 'Sent. I, d. 3, q. 2, a. 1, arg. 1');
    expect(ancestor.level, ScholasticMatchLevel.ancestor);
    expect(ancestor.passages, [0]);
    expect(ancestor.matchedRefs, ['l1.d3.q2.a1']);

    // Positional dotted ref matching & Summa I-II part matching via Pack.resolve.
    expect(pack.resolve('I Sent., dist. 17, q. 4, art. 2'), [2]);
    expect(pack.resolve('ST I-II, q. 94, a. 2'), [3]);

    // Missing passage never fabricates a match.
    final missing = resolveScholasticRef(pack, 'Sent. IV, d. 50, q. 9, a. 1');
    expect(missing.level, ScholasticMatchLevel.none);
    expect(missing.passages, isEmpty);
    expect(pack.resolve('Sent. IV, d. 50, q. 9, a. 1'), isEmpty);
  });
}
