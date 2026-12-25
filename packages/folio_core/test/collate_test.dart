import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String language,
  List<(String ref, String lead, List<(String text, String after)>)> ps,
) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.known.first,
      attribution: 'Test',
      source: 'test',
    ),
  );
  for (final (ref, lead, tokens) in ps) {
    b.passage(ref, lead: lead);
    for (final (text, after) in tokens) {
      b.token(text, after: after);
    }
  }
  return Pack.open(b.build());
}

List<(String, String)> _words(String text) {
  final parts = text.split(' ').where((s) => s.isNotEmpty).toList();
  return [for (var i = 0; i < parts.length; i++) (parts[i], i + 1 < parts.length ? ' ' : '')];
}

void main() {
  test('identical witnesses yield 100% agreement and zero flags', () {
    final a = _pack('a', 'la', [('1', '', _words('In principio erat Verbum et Verbum erat'))]);
    final b = _pack('b', 'la', [('1', '', _words('in principio erat verbum et verbum erat'))]);
    final report = collateWitnesses(a, b);
    expect(report.agreementRate, 1.0);
    expect(report.flags, isEmpty);
    expect(report.matchedBaseWords, 7);
  });

  test('flags omissions, insertions, substantive substitutions, and spelling variants', () {
    final base = _pack('base', 'la', [
      ('1', '', _words('Quod autem iustitia Dei manifestata est in omnibus gentibus')),
    ]);
    final witness = _pack('wit', 'la', [
      ('1', '', _words('Quod iusticia Domini vere manifestata est in omnibus gentibus')),
    ]);

    final report = collateWitnesses(base, witness);
    expect(report.counts[CollationKind.omission], 1); // autem
    expect(report.counts[CollationKind.spelling], 1); // iustitia -> iusticia
    expect(report.counts[CollationKind.substitution], 1); // Dei -> Domini vere
    final omission = report.flags.singleWhere((f) => f.kind == CollationKind.omission);
    expect(omission.baseText, 'autem');
    expect(omission.witnessText, '');
    final spelling = report.flags.singleWhere((f) => f.kind == CollationKind.spelling);
    expect(spelling.baseText, 'iustitia');
    expect(spelling.witnessText, 'iusticia');
    final sub = report.flags.singleWhere((f) => f.kind == CollationKind.substitution);
    expect(sub.baseText, 'Dei');
    expect(sub.witnessText, 'Domini vere');

    // Pure insertion in witness.
    final base2 = _pack('b2', 'la', [('1', '', _words('Deus est bonus'))]);
    final wit2 = _pack('w2', 'la', [('1', '', _words('Deus semper est bonus'))]);
    final r2 = collateWitnesses(base2, wit2);
    expect(r2.flags, hasLength(1));
    expect(r2.flags.single.kind, CollationKind.insertion);
    expect(r2.flags.single.witnessText, 'semper');
  });

  test('flags opening quotation-mark and square-bracket vs parenthesis mismatches', () {
    final base = _pack('base', 'la', [
      ('1', '«', [('Ego', ' '), ('sum', ' ['), ('via', '] '), ('et', ' '), ('veritas', '»')]),
    ]);
    final witness = _pack('wit', 'la', [
      ('1', '', [('Ego', ' '), ('sum', ' ('), ('via', ') '), ('et', ' '), ('veritas', '')]),
    ]);

    final report = collateWitnesses(base, witness);
    expect(report.matchedBaseWords, 5);
    expect(report.counts[CollationKind.punctuation], 2);
    expect(report.flags[0].detail, 'opening quote only in base');
    expect(report.flags[1].detail, 'square bracket [ ] in base vs parenthesis ( ) in witness');

    // Can disable punctuation checks.
    final noPunct = collateWitnesses(base, witness, checkPunctuation: false);
    expect(noPunct.flags, isEmpty);
  });

  test('handles 1-to-2 and 2-to-1 word splits cleanly', () {
    final a = _pack('a', 'grc', [('1', '', _words('οὔτε λόγος ἐστὶν'))]);
    final b = _pack('b', 'grc', [('1', '', _words('οὐ τε λόγος ἐστὶν'))]);
    final report = collateWitnesses(a, b);
    expect(report.agreementRate, 1.0);
    expect(report.flags, isEmpty);
    expect(report.matchedBaseWords, 3);
    expect(report.matchedWitnessWords, 4);
  });

  test('supports passage subsets and separate edition layer', () {
    final base = _pack('base', 'la', [
      ('1', '', _words('ſcientia vera')),
      ('2', '', _words('altera pars')),
    ]);
    final expanded = expandDiplomatic(base).pack;
    final witness = _pack('wit', 'la', [
      ('1', '', _words('scientia vera')),
      ('2', '', _words('diversa pars')),
    ]);

    // Comparing passage 1 on edition layer matches 100%.
    final r1 = collateWitnesses(
      expanded,
      witness,
      baseLayer: editionLayer,
      witnessLayer: 'text',
      basePassages: const [0],
      witnessPassages: const [0],
    );
    expect(r1.agreementRate, 1.0);
    expect(r1.flags, isEmpty);

    // Comparing passage 2 surfaces the substitution altera -> diversa.
    final r2 = collateWitnesses(
      expanded,
      witness,
      baseLayer: editionLayer,
      witnessLayer: 'text',
      basePassages: const [1],
      witnessPassages: const [1],
    );
    expect(r2.flags, hasLength(1));
    expect(r2.flags.single.kind, CollationKind.substitution);
    expect(r2.flags.single.baseText, 'altera');
    expect(r2.flags.single.witnessText, 'diversa');
  });
}
