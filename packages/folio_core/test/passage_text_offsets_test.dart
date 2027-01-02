import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('printed ranges match passage text UTF-16, punctuation, invisible tokens and RTL', () {
    final b =
        PackBuilder(
            PackInfo(
              id: 'test',
              title: 'Mixed',
              language: 'ar',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'synthetic',
              source: 'fixture',
            ),
          )
          ..passage('1', lead: '«')
          ..token('عِلْم', after: '، ')
          ..token('', after: '')
          ..token('𐍈β', after: ' ')
          ..token('text', after: '»  ')
          ..passage('2', lead: '—')
          ..token('last  ', after: '  ')
          ..passage('3', lead: '—');
    final p = Pack.open(b.build());
    final first = PassageTextOffsets(p, 0);
    expect(first.text, p.passageText(0));
    expect(first.tokens.map((r) => first.text.substring(r.start, r.end)), ['عِلْم', '𐍈β', 'text']);
    expect(first.forToken(1), isNull);
    expect(first.atOffset(0)?.token, 0);
    expect(first.atOffset(first.forToken(0)!.end)?.token, 2);
    expect(first.atOffset(first.text.length)?.token, 3);
    final second = PassageTextOffsets(p, 1);
    expect(second.text, '—last');
    expect(second.tokens.single, (token: 4, start: 1, end: 5));
    expect(PassageTextOffsets(p, 2).tokens, isEmpty);
  });
}
