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

  test(
    'Plato works populate group and description without colliding with Bible book columns',
    () async {
      final plato = collections.singleWhere((c) => c.id == 'plato');
      final works = await worksOf(plato);
      expect(works, hasLength(84));
      final euthyphro = works.firstWhere((w) => w.id == 'tlg0059.tlg001.plato-grc');
      expect(euthyphro.book, isNull);
      expect(euthyphro.numbering, isNull);
      expect(euthyphro.group, contains('Trial and Death of Socrates'));
      expect(euthyphro.description, contains('piety'));

      // Single-book Bible collections still populate book (col 10) and leave group/description null.
      final byz = collections.singleWhere((c) => c.id == 'byzantine-nt');
      final byzWorks = await worksOf(byz);
      expect(byzWorks.first.book, isNotNull);
      expect(byzWorks.first.group, isNull);
      expect(byzWorks.first.description, isNull);
    },
  );
}
