import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info() => PackInfo(
  id: 't',
  title: 'Test',
  language: 'en',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
);

const source = '1\ten\tHello there\n2\ten\tGoodbye\n3\ten\tUnlinked\n';
const translation = '10\tde\tHallo\n11\tde\tAuf Wiedersehen\n';
const links = '10\t1\n11\t2\n99\t3\n';

ImportResult imported({int limit = 20000}) => importTatoeba(
  info(),
  source: source,
  translation: translation,
  links: links,
  sourceLanguage: 'en',
  translationLanguage: 'de',
  limit: limit,
);

void main() {
  test('linked sentences become two passages each', () {
    final r = imported();
    final p = Pack.open(r.pack.build());
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.refs[i]],
      ['en:1', 'de:10', 'en:2', 'de:11'],
    );
    expect(p.passageText(0), 'Hello there');
    expect(p.passageText(1), 'Hallo');
    expect(r.warnings, {'link to a sentence that is not in the files': 1});
  });

  test('the columns may come in either order', () {
    final r = importTatoeba(
      info(),
      source: source,
      translation: translation,
      links: '1\t10\n',
      sourceLanguage: 'en',
      translationLanguage: 'de',
    );
    expect(Pack.open(r.pack.build()).passageText(0), 'Hello there');
  });

  test('the limit stops the reading', () {
    final r = imported(limit: 1);
    final p = Pack.open(r.pack.build());
    expect(p.passageCount, 2);
    expect([p.refs[0], p.refs[1]], ['en:1', 'de:10']);
  });
}
