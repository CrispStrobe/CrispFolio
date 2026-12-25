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
    expect(p.passageText(0), 'ΕΥΘ. Τί νεώτερον, ὦ Σώκρατες;\nΣΩ. Οὔτοι δή.');
    expect(p.passageText(1), 'ΕΥΘ. Τί φῄς;');
  });

  test('each speaker of Plato begins a line', () {
    String lines(String text) {
      final info = PackInfo(
        id: 'x',
        title: 'x',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'x',
        source: 'x',
      );
      return Pack.open(
        importPlato('[{"ref":"6d","text":"$text"}]', info).pack.build(),
      ).passageText(0).replaceAll('\n', ' / ');
    }

    expect(
      lines(
        'Well, what I said was true, Socrates. Socrates. Perhaps. Euthyphro. Yes. So they are.',
      ),
      'Well, what I said was true, Socrates. / Socrates. Perhaps. / Euthyphro. Yes. So they are.',
    );
    expect(
      lines('Is it so? Y. Soc. Certainly. Str. Good.'),
      'Is it so? / Y. Soc. Certainly. / Str. Good.',
    );
    expect(lines('οὐκ ὄντα. ΝΕ. ΣΩ. Τί μήν; ΞΕ. Ταύτῃ'), 'οὐκ ὄντα. / ΝΕ. ΣΩ. Τί μήν; / ΞΕ. Ταύτῃ');
    // Quick exchanges are printed so in some of the dialogues.
    expect(lines('Ἔστι ταῦτα; —Ναί. —Καλῶς.'), 'Ἔστι ταῦτα; —Ναί. —Καλῶς.');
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

  test('Schleiermacher is a finished pack beside the Greek', () async {
    final plato = collections.singleWhere((c) => c.id == 'plato');
    final works = [
      for (final w in await worksOf(plato))
        if (w.place.startsWith('pack:')) w,
    ];
    expect(works, hasLength(31));
    final entry = plato.entry(works.firstWhere((w) => w.title == 'Menon'));
    expect(entry.canBuild, isFalse);
    expect(
      '${entry.made}',
      matches(
        r'^https://huggingface\.co/datasets/cstr/crispfolio-sources/resolve/[0-9a-f]{40}/packs/'
        r'tlg0059\.tlg024\.schleiermacher-deu\.folio\.gz$',
      ),
    );
    final info = entry.info();
    expect(info.source, 'https://archive.org/details/platonswerke21plat');
    expect(info.licence.id, 'LicenseRef-Public-Domain');
    expect(info.notes.single, contains('No person has proofread it'));
    // A worker finds the same entry again.
    expect(entryOf(entry.ticket).made, entry.made);
    expect((await findEntry(info.id))?.made, entry.made);
  });

  test(
    'Plato works populate group and description without colliding with Bible book columns',
    () async {
      final plato = collections.singleWhere((c) => c.id == 'plato');
      final works = await worksOf(plato);
      expect(works, hasLength(115));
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
