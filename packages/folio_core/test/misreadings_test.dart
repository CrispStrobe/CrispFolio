import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack text(String id, List<String> passages) {
  final builder = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'de',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'none',
      references: 'plain',
    ),
  );
  for (final (i, p) in passages.indexed) {
    builder.passage('${i + 1}');
    for (final m in RegExp(r'([\p{L}\d]+)([^\p{L}\d]*)', unicode: true).allMatches(p)) {
      builder.token(m[1]!, after: m[2]!);
    }
  }
  return Pack.open(builder.build());
}

void main() {
  const said =
      'Daß die Tugend lehrbar ist, das sprach er, und daß ich nicht weiß, ob ich sie noch besser '
      'untersuchen muß. Die Wahrheit aber ist schön.';
  final known = text('known', [for (var i = 0; i < 40; i++) said]);
  // The scan has some words right, so that the letters can be learnt.
  Pack scan(String last) => text('scan', [for (var i = 0; i < 60; i++) said, last]);

  String corrected(String last, {Pack? by}) {
    final pack = Pack.open(correctMisreadings(scan(last), [by ?? known]));
    return pack.text(pack.start(60), pack.tokenCount);
  }

  test('words that look like known ones are put right', () {
    expect(
      corrected('Er spracli, dafs ıch nıcht weifs, was ich mufs, dafs'),
      'Er sprach, daß ich nicht weiß, was ich muß, daß',
    );
    expect(corrected('DIE WAIIRHEIT'), 'DIE WAHRHEIT');
  });

  test('old and rare words stay', () {
    const old = 'Jezt sezen wir uns zur Unterredung.';
    expect(corrected(old), old);
    expect(corrected(said), said);
  });

  test('broken words and words run together are made whole', () {
    expect(corrected('nicht unter- suchen und unter= suchen'), 'nicht untersuchen und untersuchen');
    expect(corrected('dieTugend, . ist'), 'die Tugend, ist');
    expect(corrected('Tugend- und'), 'Tugend- und');
    expect(corrected('ich-sie und nicht- das'), 'ich-sie und nicht- das');
    expect(corrected('dieTu- gxnd'), startsWith('dieTu'), reason: 'no word ends there');
  });

  test('a word goes on in the next passage', () {
    final pack = Pack.open(
      correctMisreadings(text('scan', ['Er will unter- ', 'suchen, ob']), [known]),
    );
    expect(pack.passageText(0).trim(), 'Er will untersuchen,');
    expect(pack.passageText(1).trim(), 'ob');
  });

  test('a Latin print with ligatures', () {
    const said = 'Quae sunt aeterna, prae filio nec poenae vestrae.';
    const printed = 'Quæ sunt æterna, præ filio nec pœnæ vestræ.';
    final by = text('latin', [for (var i = 0; i < 40; i++) said]);
    final scan = text('scan', [
      for (var i = 0; i < 60; i++) printed,
      for (var i = 0; i < 9; i++) 'Quz sunt zterna, pre ſilio nec pœnz vestre, vestrz.',
    ]);
    final pack = Pack.open(correctMisreadings(scan, [by]));
    expect(pack.passageText(60), 'Quæ sunt æterna, præ filio nec pœnæ vestræ, vestræ.');
  });

  test('what was read is kept', () {
    final pack = Pack.open(correctMisreadings(scan('Er spracli'), [known], id: 'better'));
    expect(pack.info.id, 'better');
    expect(pack.info.notes.last, contains('corrected'));
    final read = pack.layer(misreadLayer)!;
    expect(read.value(pack.tokenCount - 1), 'spracli');
    expect(read.value(0), isEmpty);
  });
}
