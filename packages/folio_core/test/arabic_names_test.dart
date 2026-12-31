import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  group('CAT-08: Arabic personal-name parser & structured matcher', () {
    final directory = ArabicNameDirectory();

    test('parses classical Arabic & transliterated kunya, ism, nasab, laqab, and nisba', () {
      final ar = parseArabicPersonalName('الشيخ الرئيس أبو علي الحسين بن عبد الله بن سينا البخاري');
      expect(ar.laqabs, contains('الشيخ الرئيس'));
      expect(ar.kunyas, contains('أبو علي'));
      expect(ar.isms, contains('الحسين'));
      expect(ar.nasabs, containsAll(['بن عبد الله', 'بن سينا']));
      expect(ar.nisbas, contains('البخاري'));

      final lat = parseArabicPersonalName('Abū al-Walīd Muḥammad ibn Aḥmad ibn Rushd al-Qurṭubī');
      expect(lat.kunyas, contains('Abū al-Walīd'));
      expect(lat.isms, contains('Muḥammad'));
      expect(lat.nasabs, containsAll(['ibn Aḥmad', 'ibn Rushd']));
      expect(lat.nisbas, contains('al-Qurṭubī'));
    });

    test(
      'disambiguates ambiguous Ibn Rushd (Grandfather vs Grandson) and reports contradictions as evidence',
      () {
        // Querying shared kunya + nasab + laqab al-Hafid:
        // In loose mode, BOTH Ibn Rushd al-Hafid and Ibn Rushd al-Jadd appear,
        // with al-Hafid ranked #1 (0 contradictions) and al-Jadd surfaced with explicit
        // incompatible laqab evidence (NOT an identity verdict).
        final loose = directory.search(
          const ArabicNameQuery(
            kunya: 'Abū al-Walīd',
            nasab: 'ibn Rushd',
            laqab: 'al-Ḥafīd',
            mode: ArabicNameMatchMode.loose,
          ),
        );
        expect(loose.length, greaterThanOrEqualTo(2));
        expect(loose.first.profile.id, 'author:ibn-rushd');
        expect(loose.first.hasContradictions, isFalse);

        final grandfather = loose.firstWhere((m) => m.profile.id == 'author:ibn-rushd-al-jadd');
        expect(grandfather.hasContradictions, isTrue);
        expect(grandfather.incompatibleEvidence.single.component, ArabicNameComponentKind.laqab);
        expect(grandfather.incompatibleEvidence.single.matchBasis, 'contradiction');
        expect(
          grandfather.toJson()['evidenceNotice'],
          contains('evidence only, not identity verdicts'),
        );

        // In strict mode, the contradictory Grandfather candidate is excluded cleanly.
        final strict = directory.search(
          const ArabicNameQuery(
            kunya: 'Abū al-Walīd',
            nasab: 'ibn Rushd',
            laqab: 'al-Ḥafīd',
            mode: ArabicNameMatchMode.strict,
          ),
        );
        expect(strict.map((m) => m.profile.id), ['author:ibn-rushd']);
      },
    );

    test('disambiguates Abu Bakr Muhammad al-Andalusi (Ibn Tufayl vs Ibn Bajja) via nasab', () {
      final res = directory.search(
        const ArabicNameQuery(
          kunya: 'Abū Bakr',
          ism: 'Muḥammad',
          nisba: 'al-Andalusī',
          nasab: 'ibn Ṭufayl',
          mode: ArabicNameMatchMode.strict,
        ),
      );
      expect(res.map((m) => m.profile.id), ['author:ibn-tufayl']);
    });

    test(
      'handles transliteration, hamza/alif variants, OCR dot confusions, and rejects false matches',
      () {
        // Hamza/alif variant: أبو علي بن سينا vs إبن سينا / ألسينا / Al-Ghazzali
        final hamza = directory.search(
          const ArabicNameQuery(
            kunya: 'ابو علي',
            nasab: 'إبن سينا',
            mode: ArabicNameMatchMode.loose,
          ),
        );
        expect(hamza.first.profile.id, 'author:ibn-sina');

        // Transliteration double-consonant & q/k variants: al-Ghazzali, al-Kurtubi
        final translit = directory.search(
          const ArabicNameQuery(nisba: 'el-Ghazzali', mode: ArabicNameMatchMode.loose),
        );
        expect(translit.first.profile.id, 'author:al-ghazali');
        expect(translit.first.matchedEvidence.single.matchBasis, 'transliteration');

        // Arabic OCR dot-confusion (rasm match): "ابن رسد" (missing shin dots on رشد)
        final ocrLoose = directory.search(
          const ArabicNameQuery(nasab: 'ابن رسد', mode: ArabicNameMatchMode.loose),
        );
        expect(ocrLoose, isNotEmpty);
        expect(ocrLoose.first.profile.id, anyOf('author:ibn-rushd', 'author:ibn-rushd-al-jadd'));
        expect(ocrLoose.first.matchedEvidence.single.matchBasis, 'ocrTolerance');

        // Strict mode refuses OCR dot-confusion matches.
        final ocrStrict = directory.search(
          const ArabicNameQuery(nasab: 'ابن رسد', mode: ArabicNameMatchMode.strict),
        );
        expect(ocrStrict, isEmpty);

        // Completely unrelated name produces no false matches.
        final falseMatch = directory.search(
          const ArabicNameQuery(
            kunya: 'Abū Ṭālib',
            ism: 'Zayd',
            nasab: 'ibn ʿAmr',
            nisba: 'al-Baṣrī',
            mode: ArabicNameMatchMode.loose,
          ),
        );
        expect(falseMatch, isEmpty);
      },
    );

    test('applies death-date bounds ONLY where reviewed death metadata exists', () {
      // 1100–1150 CE excludes Ibn Rushd al-Hafid (d. 1198 CE) and keeps Ibn Rushd al-Jadd (d. 1126 CE).
      final earlyTwelfth = directory.search(
        ArabicNameQuery(
          nasab: 'ibn Rushd',
          deathBounds: HistoricalDateBounds(earliest: 1100, latest: 1150),
        ),
      );
      expect(earlyTwelfth.map((m) => m.profile.id), ['author:ibn-rushd-al-jadd']);
      expect(earlyTwelfth.single.deathDateStatus, 'within_reviewed_bounds');

      // A profile with NO reviewed death claim is excluded when requireReviewedDeathDate=true,
      // and flagged explicitly as no_reviewed_death_date when requireReviewedDeathDate=false.
      final customDir = ArabicNameDirectory(
        profiles: [
          ...directory.profiles,
          const ArabicNameProfile(
            id: 'external:undated-ibn-rushd',
            displayName: 'Undated Ibn Rushd',
            nasabs: ['ibn Rushd'],
          ),
        ],
      );
      final strictDate = customDir.search(
        ArabicNameQuery(
          nasab: 'ibn Rushd',
          deathBounds: HistoricalDateBounds(earliest: 1100, latest: 1150),
          requireReviewedDeathDate: true,
        ),
      );
      expect(strictDate.map((m) => m.profile.id), ['author:ibn-rushd-al-jadd']);

      final openDate = customDir.search(
        ArabicNameQuery(
          nasab: 'ibn Rushd',
          deathBounds: HistoricalDateBounds(earliest: 1100, latest: 1150),
          requireReviewedDeathDate: false,
        ),
      );
      final undated = openDate.firstWhere((m) => m.profile.id == 'external:undated-ibn-rushd');
      expect(undated.deathDateStatus, 'no_reviewed_death_date');
    });

    test('extracts structured person profiles from installed Pack author and name layers', () {
      final b = PackBuilder(
        PackInfo(
          id: 'ar-names-fixture',
          title: 'Fasl al-Maqal',
          author: 'أبو الوليد محمد بن رشد القرطبي',
          language: 'ar',
          references: 'plain',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
        ),
      );
      b
        ..passage('1')
        ..token('أبو', after: ' ')
        ..token('حامد', after: ' ')
        ..token('الغزالي', after: '');
      b.layer(nameLayer, ['person', 'person', 'person']);
      final pack = Pack.open(b.build());
      final profiles = ArabicNameDirectory.profilesFromPack(pack);
      expect(profiles.first.kunyas, contains('أبو الوليد'));
      expect(profiles.first.nisbas, contains('القرطبي'));
    });
  });
}
