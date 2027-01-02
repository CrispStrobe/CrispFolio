import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

/// A text with the chapters and verses of the Quran, one word for each verse.
Pack quran({String id = 'quran'}) {
  final builder = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'ar',
      licence: Licence.parse('CC0-1.0'),
      attribution: id,
      source: 'test',
      references: 'plain',
    ),
  );
  for (final s in suras) {
    for (var v = 1; v <= s.verses; v++) {
      builder
        ..passage('${s.number}.$v')
        ..token('كلمة');
    }
  }
  return Pack.open(builder.build());
}

void main() {
  test('the Medina divisions partition the Quran without gaps or overlaps', () {
    final pack = quran();
    expect(hizbStarts, hasLength(60));
    expect(medinaPageStarts, hasLength(604));
    expect([for (var i = 0; i < 60; i += 2) hizbStarts[i]], juzStarts);
    for (final division in QuranDivision.values) {
      var cursor = 0;
      for (final (index, start) in division.starts.indexed) {
        final n = index + 1;
        final name = '${division.name} $n';
        expect(quranDestination(name), start);
        expect(division.numberAt(start.$1, start.$2), n);
        final verses = pack.resolve(name);
        expect(verses.first, cursor);
        expect(pack.refs[cursor], '${start.$1}.${start.$2}');
        cursor = verses.last + 1;
      }
      expect(cursor, 6236);
    }
    expect(pack.refs[pack.resolve('حزب ٢').first], '2.75');
    expect(pack.refs[pack.resolve('Page 42').first], '2.253');
    expect(pack.refs[pack.resolve('صفحة ٦٠٤').last], '114.6');
  });

  test('offline destinations accept localized names and reject nonexistent ayahs', () {
    expect(quranDestination('سورة البقرة ٢٥٥'), (2, 255));
    expect(quranDestination('Al-Baqara 255'), (2, 255));
    expect(quranDestination('۲:۲۵۵'), (2, 255));
    expect(quranDestination('Seite 302'), (18, 75));
    expect(quranDestination('الحزب ٦٠'), (87, 1));
    expect(quranDestination('page 604'), (112, 1));
    for (final ref in ['', '2:287', '115', '0', 'juz 0', 'حزب ٦١', 'page 605']) {
      expect(quranDestination(ref), isNull, reason: ref);
    }
  });

  test('parallel ayahs require a full exact match, including across suras', () {
    final edition = quran();
    expect(matchingAyahs(edition, ['1.7', '2.1']), [6, 7]);
    expect(matchingAyahs(edition, ['1.7', '1.8', '2.1']), isNull);
    expect(matchingAyahs(edition, ['2']), isNull);
    expect(matchingAyahs(edition, ['JHN.1.1']), isNull);
  });

  test('annotations retain all Arabic text and distinguish thematic links', () {
    const body = 'حدثنا زيد {كتاب} ¬حاشية¥ ﴿قول﴾';
    final parts = tafsirSegments(body);
    expect(parts.map((x) => x.$2).join(), body);
    expect(parts.map((x) => x.$1), containsAll(['report', 'quote', 'note']));
    expect(bibleParallels('19.18'), 'LUK.1.26-38');
    expect(bibleParallels('19.22'), isNull);
  });

  test('commentaries preserve overlapping groups and gaps', () {
    final complete = quran(id: 'tafsir.example');
    expect(isQuran(complete), isFalse);
    final b = PackBuilder(complete.info);
    for (final ref in ['2.1-4', '2.4-5', '2.7']) {
      b
        ..passage(ref)
        ..token('شرح');
    }
    final p = Pack.open(b.build());
    expect(p.resolve('Al-Baqara 3'), [0]);
    expect(p.resolve('2:4'), [0, 1]);
    expect(p.resolve('البقرة ٤'), [0, 1]);
    expect(p.resolve('۲:۴'), [0, 1]);
    expect(verseKeys('٢.٤-٥'), ['2.4', '2.5']);
    expect(p.resolve('2.2-5'), [0, 1]);
    expect(p.resolve('2.6'), isEmpty);
    expect(p.resolve('2.7'), [2]);
    expect(verseKeys('2.285-287'), isEmpty);
    expect(verseKeys('2.5-2'), isEmpty);
  });

  test('the numbers of chapters and verses are whole', () {
    expect([for (final s in suras) s.number], [for (var i = 1; i <= 114; i++) i]);
    expect(suras.fold(0, (n, s) => n + s.verses), 6236);
    expect([for (final s in surasByRevelation) s.revealed], [for (var i = 1; i <= 114; i++) i]);
    expect(surasByRevelation.first.name, 'Al-Alaq');
    expect(suras.where((s) => s.meccan), hasLength(86));
    expect(juzStarts, hasLength(30));
    for (final (sura, verse) in juzStarts) {
      expect(verse, lessThanOrEqualTo(suras[sura - 1].verses));
    }
  });

  test('chapters are found by any usual spelling', () {
    for (final s in suras) {
      expect(suraNamed(s.name), same(s), reason: s.name);
      expect(suraNamed(s.arabic), same(s), reason: s.arabic);
    }
    for (final (name, number) in const [
      ('Al-Baqarah', 2),
      ('baqara', 2),
      ('سورة البقرة', 2),
      ('Āl ʿImrān', 3),
      ('Al Imran', 3),
      ('an-Nisāʾ', 4),
      ('Al-Ma’idah', 5),
      ('Ṭā-Hā', 20),
      ('Al-Muʾminūn', 23),
      ('an-Nūr', 24),
      ('Ya-Sin', 36),
      ('Ṣād', 38),
      ('Qaf', 50),
      ('ar-Raḥmān', 55),
      ('Al-Jumuʿah', 62),
      ('Nuh', 71),
      ('ad-Duha', 93),
      ('al-Ikhlāṣ', 112),
    ]) {
      expect(suraNamed(name)?.number, number, reason: name);
    }
    expect(suraNamed('Genesis'), isNull);
  });

  test('places in the Quran', () {
    final pack = quran();
    expect(isQuran(pack), isTrue);
    List<String> refs(String ref) => [for (final p in pack.resolve(ref)) pack.refs[p]];
    for (final query in ['٢:٢٥٥', '۲:۲۵۵', 'البقرة ٢٥٥']) {
      expect(refs(query), ['2.255']);
    }
    for (final query in ['٢', '۲:۲۵۵', 'البقرة', 'baqa', 'Al-Baqara 255']) {
      expect(filterSuras(surasByRevelation, query).single.number, 2);
    }
    expect(refs('2:255'), ['2.255']);
    expect(refs('Al-Baqara 255'), ['2.255']);
    expect(refs('Sure 2,255-257'), ['2.255', '2.256', '2.257']);
    expect(refs('Ya-Sin'), hasLength(83));
    expect(refs('Juz 1'), hasLength(148));
    expect((refs('juz 30').first, refs('juz 30').last), ('78.1', '114.6'));
    expect(refs('Juz 31'), isEmpty);
    expect(refs('Al-Baqara 287'), isEmpty);
    expect(refs('Hiob'), isEmpty);
    expect(suraOf(pack, pack.passageCount - 1).name, 'An-Naas');
  });

  test('divisions, sajdah, muqattaat, basmala, crosswalk and rasm normalization', () {
    expect(manzilStarts, hasLength(7));
    expect(sajdahLoci, hasLength(15));
    expect(sajdahAt('32:15')?.obligatoryInShia, isTrue);
    expect(sajdahAt('22:77')?.schools, 'shafii-hanbali');
    expect(sajdahAt('38:24')?.schools, 'hanafi-maliki');
    expect(sajdahAt('1:1'), isNull);
    expect(muqattaatSuras, hasLength(29));
    expect(muqattaatSuras[2]?.arabic, 'الم');
    expect(hasOpeningBasmala(1), isTrue);
    expect(hasOpeningBasmala(9), isFalse);
    expect(isNumberedBasmala(1, system: VerseNumberingSystem.kufan), isTrue);
    expect(isNumberedBasmala(1, system: VerseNumberingSystem.fluegel), isFalse);

    // Flügel crosswalk
    expect(fluegelCoreCrosswalk.fromKufan('1.7').single.alternate, '1.6-7');
    expect(fluegelCoreCrosswalk.toKufan('1.6-7').single.kufan, '1.7');
    final parsed = AyahCrosswalk.parseTsv(
      VerseNumberingSystem.madinan2,
      '# comment\n1:1\t1:0\tBasmala unnumbered\n',
    );
    expect(parsed.fromKufan('1.1').single.alternate, '1.0');

    // Rasm & reading diff classification
    expect(classifyQuranicDiff('مَلِكِ', 'مَلِكِ'), ReadingDiffKind.identical);
    expect(classifyQuranicDiff('مَلِكِ', 'مَلِكُ'), ReadingDiffKind.vocalization);
    expect(classifyQuranicDiff('يَعْلَمُونَ', 'تَعْلَمُونَ'), ReadingDiffKind.dotting);
    expect(sameRasm('يَعْلَمُونَ', 'تَعْلَمُونَ'), isTrue);
    expect(classifyQuranicDiff('مَلِكِ', 'مَالِكِ'), ReadingDiffKind.rasm);
    expect(sameRasm('مَلِكِ', 'مَالِكِ'), isFalse);

    // Extended division navigation
    final pack = quran();
    List<String> refs(String ref) => [for (final p in pack.resolve(ref)) pack.refs[p]];
    expect((refs('Manzil 1').first, refs('Manzil 1').last), ('1.1', '4.176'));
    expect((refs('Manzil 7').first, refs('Manzil 7').last), ('50.1', '114.6'));
    expect(refs('Sajdah'), hasLength(15));
    expect(refs('Sajdah 10'), ['32.15']);
    expect(refs('Flügel 1:6-7'), ['1.7']);
  });
}
