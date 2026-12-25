import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('Plato rows keep Stephanus refs and speaker labels', () {
    final info = PackInfo(
      id: 'tlg0059.tlg001.plato-grc',
      title: 'Euthyphro',
      language: 'grc',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
    );
    final r = importPlato(
      '[{"ref":"2a","text":"ΕΥΘ. Τί νεώτερον, ὦ Σώκρατες; ΣΩ. Οὔτοι δή."},'
      '{"ref":"2b","text":"ΕΥΘ. Τί φῄς;"}]',
      info,
    );
    final p = Pack.open(r.pack.build());
    expect([for (var i = 0; i < p.passageCount; i++) p.refs[i]], ['2a', '2b']);
    expect(p.passageText(0), 'ΕΥΘ. Τί νεώτερον, ὦ Σώκρατες; ΣΩ. Οὔτοι δή.');
    expect(p.passageText(1), 'ΕΥΘ. Τί φῄς;');
  });

  test('bad Plato rows are refused', () {
    final info = PackInfo(
      id: 'x',
      title: 'x',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'x',
      source: 'x',
    );
    expect(() => importPlato('{}', info), throwsFormatException);
    expect(() => importPlato('[{"ref":"1a"}]', info), throwsFormatException);
  });
}
