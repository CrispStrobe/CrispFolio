import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack build({
  String id = 'edition',
  String revision = 'r1',
  String first = 'alpha',
  String gap = ' ',
  bool insert = false,
  bool remove = false,
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: 'Edition',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      source: 'fixture',
      attribution: 'fixture',
      revision: revision,
    ),
  );
  if (insert) {
    b.passage('0');
    b.token('new');
  }
  b.passage('1');
  b.token('primo');
  if (!remove) {
    b.passage('2');
    b.token(first, after: gap);
    b.token('beta');
  }
  return Pack.open(b.build());
}

void main() {
  test('token position re-resolves after an earlier passage is inserted', () {
    final pack = build();
    final anchor = PassageTokenAnchor.capture(pack, 2)!;
    expect(anchor.reference, '2');
    expect(anchor.offset, 1);
    expect(anchor.resolve(pack), 2);
    expect(anchor.resolve(build(insert: true)), 3);
    expect(PassageTokenAnchor.capture(pack, -1), isNull);
    expect(PassageTokenAnchor.capture(pack, pack.tokenCount), isNull);
  });
  test('changed, removed, differently tokenized or wrong edition does not resolve', () {
    final anchor = PassageTokenAnchor.capture(build(), 2)!;
    expect(anchor.resolve(build(first: 'different')), isNull);
    expect(anchor.resolve(build(gap: ', ')), isNull);
    expect(anchor.resolve(build(revision: 'r2')), isNull);
    expect(anchor.resolve(build(id: 'another')), isNull);
    expect(anchor.resolve(build(remove: true)), isNull);
  });
}
