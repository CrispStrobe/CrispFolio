import 'dart:convert';
import 'dart:typed_data';

import 'package:crispfolio/data/arabic_letters.dart';
import 'package:crispfolio/data/diacritics_fonts.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/phrases_page.dart';
import 'package:crispfolio/pages/search_all_page.dart';
import 'package:crispfolio/pages/settings_page.dart';
import 'package:crispfolio/parts/edit_reading.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _hebrew() => importMacula([
  head,
  'GEN 1:1!1\tבראשית\t \tבראשית\t\t\tin the beginning',
  'GEN 1:1!2\tברא\t \tברא\t\t\tcreated',
  'GEN 1:1!3\tאלהים\t\tאלהים\t\t\tGod',
], info('wlc-bare', 'hbo', 'bible'));

ImportResult _greek() => importMacula([
  head,
  'JHN 1:1!1\tεν\t \tεν\t\t\tin',
  'JHN 1:1!2\tαρχη\t \tαρχη\t\t\tbeginning',
  'JHN 1:1!3\tην\t \tειμι\t\t\twas',
  'JHN 1:1!4\tλογος\t\tλογος\t\t\tword',
], info('gnt-bare', 'grc', 'bible'));

ImportResult _arabic() => importMacula([
  head,
  'QUR 1:1!1\tبسم\t \tاسم\t\t\tin the name',
  'QUR 1:1!2\tالله\t\tالله\t\t\tGod',
], info('ar-bare', 'ar', 'plain'));

ImportResult _judaeoArabic() => importMacula([
  head,
  'JRB 1:1!1\tאלכתאב\t\tאלכתאב\t\t\tthe book',
], info('jrb-sample', 'jrb', 'plain'));

void main() {
  setUp(DiacriticsFontLoader.resetForTest);

  test('language detection and OpenType stylistic sets', () {
    expect(isHebrew('hbo'), isTrue);
    expect(isHebrew('he-IL'), isTrue);
    expect(isHebrew('arc'), isTrue);
    expect(isHebrew('yi'), isFalse);
    expect(isHebrew('grc'), isFalse);

    expect(isAncientGreek('grc'), isTrue);
    expect(isAncientGreek('grc-Grek'), isTrue);
    expect(isAncientGreek('el'), isFalse);

    expect(
      hebrewFontFeatures(letters: HebrewLetters.plain, noDagesh: true, bareYhwh: true),
      isEmpty,
    );
    expect(
      hebrewFontFeatures(
        letters: HebrewLetters.niqqud,
        noDagesh: true,
        knownOnly: true,
        bareYhwh: true,
        dotsOnly: true,
        mishnah: true,
      ),
      [
        for (final set in [1, 3, 4, 5, 6]) FontFeature.stylisticSet(set),
      ],
    );

    expect(
      greekFontFeatures(letters: GreekLetters.plain, breathingsOnly: true, acuteOnly: true),
      isEmpty,
    );
    expect(
      greekFontFeatures(
        letters: GreekLetters.polytonic,
        breathingsOnly: true,
        acuteOnly: true,
        bareOnly: true,
      ),
      [
        for (final set in [2, 6, 8]) FontFeature.stylisticSet(set),
      ],
    );

    expect(ArabicLetters.vowels.addsVowels, isTrue);
    expect(ArabicLetters.prose.addsVowels, isTrue);
    expect(ArabicLetters.metre.scansMetre, isTrue);
    expect(ArabicLetters.arud.scansMetre, isTrue);
    expect(ArabicLetters.plain.addsVowels, isFalse);
    expect(ArabicLetters.plain.scansMetre, isFalse);
  });

  test(
    'DiacriticsFontLoader verifies SHA-256, caches in storage, and recovers on corruption',
    () async {
      final storage = MemoryStorage();
      var fetches = 0;
      var registrations = 0;
      final fakeFont = Uint8List.fromList([0, 1, 0, 0, 1, 2, 3, 4]);
      final fakeDigest = crypto.sha256.convert(fakeFont).toString();

      // First attempt fails -> cache stays empty and retry succeeds.
      await expectLater(
        DiacriticsFontLoader.ensureLoaded(
          family: HebrewLetters.niqqud.family,
          version: HebrewLetters.niqqud.version!,
          fileName: HebrewLetters.niqqud.fileName!,
          downloadUrl: HebrewLetters.niqqud.downloadUrl!,
          storage: storage,
          expectedSha256: fakeDigest,
          fetch: (_) async => throw Exception('offline'),
          register: (_, _) async => registrations++,
        ),
        throwsException,
      );
      expect(storage.files.containsKey('fonts/NiqqudNoto.ttf'), isFalse);

      // Digest mismatch is rejected fail-closed without writing to storage.
      await expectLater(
        DiacriticsFontLoader.ensureLoaded(
          family: HebrewLetters.niqqud.family,
          version: HebrewLetters.niqqud.version!,
          fileName: HebrewLetters.niqqud.fileName!,
          downloadUrl: HebrewLetters.niqqud.downloadUrl!,
          storage: storage,
          expectedSha256: fakeDigest,
          fetch: (_) async => Uint8List.fromList([9, 9, 9]),
          register: (_, _) async => registrations++,
        ),
        throwsFormatException,
      );
      expect(storage.files.containsKey('fonts/NiqqudNoto.ttf'), isFalse);
      expect(registrations, 0);

      await DiacriticsFontLoader.ensureLoaded(
        family: HebrewLetters.niqqud.family,
        version: HebrewLetters.niqqud.version!,
        fileName: HebrewLetters.niqqud.fileName!,
        downloadUrl: HebrewLetters.niqqud.downloadUrl!,
        storage: storage,
        expectedSha256: fakeDigest,
        fetch: (_) async {
          fetches++;
          return fakeFont;
        },
        register: (_, _) async => registrations++,
      );
      expect(fetches, 1);
      expect(registrations, 1);
      expect(storage.files['fonts/NiqqudNoto.ttf'], fakeFont);

      // Subsequent session (cold in-memory map) reads straight from storage cache.
      DiacriticsFontLoader.resetForTest();
      await DiacriticsFontLoader.ensureLoaded(
        family: HebrewLetters.niqqud.family,
        version: HebrewLetters.niqqud.version!,
        fileName: HebrewLetters.niqqud.fileName!,
        downloadUrl: HebrewLetters.niqqud.downloadUrl!,
        storage: storage,
        expectedSha256: fakeDigest,
        fetch: (_) async {
          fetches++;
          return fakeFont;
        },
        register: (_, _) async => registrations++,
      );
      expect(fetches, 1);
      expect(registrations, 2);

      // Corrupted cached bytes for the current version trigger a clean re-fetch.
      storage.files['fonts/NiqqudNoto.ttf'] = Uint8List.fromList([0, 0, 0]);
      storage.files['fonts/NiqqudNoto.ttf.version'] = utf8.encode(HebrewLetters.niqqud.version!);
      DiacriticsFontLoader.resetForTest();
      await DiacriticsFontLoader.ensureLoaded(
        family: HebrewLetters.niqqud.family,
        version: HebrewLetters.niqqud.version!,
        fileName: HebrewLetters.niqqud.fileName!,
        downloadUrl: HebrewLetters.niqqud.downloadUrl!,
        storage: storage,
        expectedSha256: fakeDigest,
        fetch: (_) async {
          fetches++;
          return fakeFont;
        },
        register: (_, _) async => registrations++,
      );
      expect(fetches, 2);
      expect(storage.files['fonts/NiqqudNoto.ttf'], fakeFont);
    },
  );

  test('a font of another version is shown once more while the new one is loaded', () async {
    final old = Uint8List.fromList([0, 1, 0, 0, 1]), renewed = Uint8List.fromList([0, 1, 0, 0, 2]);
    // As apps left it that did not know about versions.
    final storage = MemoryStorage()..files['fonts/NiqqudNoto.ttf'] = old;
    final shown = <Uint8List>[];
    var fetches = 0;
    Future<void> session({bool online = true}) async {
      DiacriticsFontLoader.resetForTest();
      await DiacriticsFontLoader.ensureLoaded(
        family: HebrewLetters.niqqud.family,
        version: HebrewLetters.niqqud.version!,
        fileName: HebrewLetters.niqqud.fileName!,
        downloadUrl: HebrewLetters.niqqud.downloadUrl!,
        storage: storage,
        fetch: (_) async {
          fetches++;
          return online ? renewed : throw Exception('offline');
        },
        register: (_, bytes) async => shown.add(bytes),
      );
      await pumpEventQueue();
    }

    await session(online: false);
    await session();
    await session();
    await session();
    expect(shown, [old, old, renewed, renewed]);
    expect(fetches, 2);
  });

  test(
    'Shelf persists Arabic, Hebrew, and Greek Crisp Diacritics choices and rolls back on error',
    () async {
      final storage = MemoryStorage();
      final shelf = await shelfWith([_hebrew(), _greek(), _arabic()], storage: storage);
      final fakeFont = Uint8List.fromList([0, 1, 0, 0]);

      // Failed download rolls back to plain for Hebrew and on-demand Arabic Prose.
      await shelf.showHebrewIn(
        HebrewLetters.niqqud,
        fetch: (_) async => throw Exception('network down'),
        register: (_, _) async {},
      );
      expect(shelf.hebrewLetters, HebrewLetters.plain);

      await shelf.showArabicIn(
        ArabicLetters.prose,
        fetch: (_) async => throw Exception('network down'),
        register: (_, _) async {},
      );
      expect(shelf.arabicLetters, ArabicLetters.plain);

      // Successful load persists settings + stylistic sets.
      await shelf.showArabicIn(
        ArabicLetters.prose,
        fetch: (_) async => fakeFont,
        register: (_, _) async {},
      );
      await shelf.showHebrewIn(
        HebrewLetters.niqqud,
        fetch: (_) async => fakeFont,
        register: (_, _) async {},
      );
      await shelf.showGreekIn(
        GreekLetters.polytonic,
        fetch: (_) async => fakeFont,
        register: (_, _) async {},
      );
      shelf
        ..hebrewNoDagesh = true
        ..hebrewBareYhwh = true
        ..hebrewDotsOnly = true
        ..hebrewMishnah = true
        ..greekBreathingsOnly = true
        ..greekAcuteOnly = true
        ..greekBareOnly = true;
      await shelf.saveSettings();

      final reloaded = await shelfWith(const [], storage: storage);
      expect(reloaded.arabicLetters, ArabicLetters.prose);
      expect(reloaded.hebrewLetters, HebrewLetters.niqqud);
      expect(reloaded.hebrewNoDagesh, isTrue);
      expect(reloaded.hebrewKnownOnly, isFalse);
      expect(reloaded.hebrewBareYhwh, isTrue);
      expect(reloaded.hebrewDotsOnly, isTrue);
      expect(reloaded.hebrewMishnah, isTrue);
      expect(reloaded.greekLetters, GreekLetters.polytonic);
      expect(reloaded.greekBreathingsOnly, isTrue);
      expect(reloaded.greekAcuteOnly, isTrue);
      expect(reloaded.greekBareOnly, isTrue);
    },
  );

  testWidgets('Hebrew reader Options exposes Niqqud Noto and stylistic sets including ss05', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final s = await shelfWith([_hebrew()], storage: storage);
    await show(tester, s, desktop);
    await tester.tap(find.text('Title of wlc-bare'));
    await tester.pumpAndSettle();

    TextStyle? styleOf(String word) {
      for (final rt in tester.widgetList<RichText>(find.byType(RichText))) {
        if (rt.text.toPlainText().contains(word)) return rt.text.style;
      }
      return null;
    }

    expect(styleOf('בראשית')?.fontFamily, 'Noto Serif Hebrew');

    // Open Display / Options menu and verify the font option.
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Niqqud by the font'), findsOneWidget);
    expect(find.text('Niqqud Noto'), findsOneWidget);
    // Stylistic sets only appear once Niqqud Noto is active.
    expect(find.text('Vowels only (hide dagesh)'), findsNothing);

    // Dismiss menu and activate Niqqud Noto with mocked font load.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await s.showHebrewIn(
      HebrewLetters.niqqud,
      fetch: (_) async => Uint8List.fromList([0, 1, 0, 0]),
      register: (_, _) async {},
    );
    await tester.pumpAndSettle();
    expect(styleOf('בראשית')?.fontFamily, 'Niqqud Noto');

    // Now stylistic-set toggles appear in Options and apply ss01/ss05/ss06 features.
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Vowels only (hide dagesh)'), findsOneWidget);
    expect(find.text('Known lexicon words only'), findsOneWidget);
    expect(find.text('Leave YHWH bare'), findsOneWidget);
    expect(find.text('Dagesh and shin dots only'), findsOneWidget);
    await tester.tap(find.text('Vowels only (hide dagesh)').last);
    await tester.pumpAndSettle();
    expect(styleOf('בראשית')?.fontFeatures, [FontFeature.stylisticSet(1)]);
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dagesh and shin dots only').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mishnah as in the Kaufmann manuscript'));
    await tester.pumpAndSettle();
    expect(styleOf('בראשית')?.fontFeatures, [
      FontFeature.stylisticSet(1),
      FontFeature.stylisticSet(5),
      FontFeature.stylisticSet(6),
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Greek reader Options exposes Polytonic Gentium and stylistic sets', (tester) async {
    final storage = MemoryStorage();
    final s = await shelfWith([_greek()], storage: storage);
    await show(tester, s, desktop);
    await tester.tap(find.text('Title of gnt-bare'));
    await tester.pumpAndSettle();

    TextStyle? styleOf(String word) {
      for (final rt in tester.widgetList<RichText>(find.byType(RichText))) {
        if (rt.text.toPlainText().contains(word)) return rt.text.style;
      }
      return null;
    }

    expect(styleOf('λογος')?.fontFamily, 'Gentium Plus');

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Polytonic accents by the font'), findsOneWidget);
    expect(find.text('Polytonic Gentium'), findsOneWidget);
    expect(find.text('Breathings and iota only'), findsNothing);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await s.showGreekIn(
      GreekLetters.polytonic,
      fetch: (_) async => Uint8List.fromList([0, 1, 0, 0]),
      register: (_, _) async {},
    );
    await tester.pumpAndSettle();
    expect(styleOf('λογος')?.fontFamily, 'Polytonic Gentium');

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Breathings and iota only').last);
    await tester.pumpAndSettle();
    expect(styleOf('λογος')?.fontFeatures, [FontFeature.stylisticSet(2)]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Arabic reader Options shows Tashkeel Kitab, Crisp Tashkeel Prose, Poetry Kitab, and Crisp Arud',
    (tester) async {
      final storage = MemoryStorage();
      final s = await shelfWith([_arabic()], storage: storage);
      await show(tester, s, desktop);
      await tester.tap(find.text('Title of ar-bare'));
      await tester.pumpAndSettle();

      TextStyle? styleOf(String word) {
        for (final rt in tester.widgetList<RichText>(find.byType(RichText))) {
          if (rt.text.toPlainText().contains(word)) return rt.text.style;
        }
        return null;
      }

      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      expect(find.text('Vowel signs by the font'), findsOneWidget);
      expect(find.text('Tashkeel Kitab'), findsOneWidget);
      expect(find.text('Classical prose vowels by the font'), findsOneWidget);
      expect(find.text('Crisp Tashkeel Prose'), findsOneWidget);
      expect(find.text('Metre'), findsOneWidget);
      expect(find.text('Poetry Kitab'), findsOneWidget);
      expect(find.text('Metre (# separator)'), findsOneWidget);
      expect(find.text('Crisp Arud'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await s.showArabicIn(
        ArabicLetters.prose,
        fetch: (_) async => Uint8List.fromList([0, 1, 0, 0]),
        register: (_, _) async {},
      );
      await tester.pumpAndSettle();
      expect(styleOf('بسم')?.fontFamily, 'Crisp Tashkeel Prose');
      expect(styleOf('بسم')?.fontFeatures, isNull);

      // Turning Case endings off applies ss01 to Crisp Tashkeel Prose as well.
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Case endings').last);
      await tester.pumpAndSettle();
      expect(styleOf('بسم')?.fontFeatures, [FontFeature.stylisticSet(1)]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Judaeo-Arabic in Arabic script view exposes Arabic font options', (tester) async {
    final s = await shelfWith([_judaeoArabic()]);
    await show(tester, s, desktop);
    await tester.tap(find.text('Title of jrb-sample'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Crisp Tashkeel Prose'), findsNothing);
    await tester.tap(find.text('Arabic script view').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Vowel signs by the font'), findsOneWidget);
    expect(find.text('Crisp Tashkeel Prose'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage exposes Crisp Diacritics toggles, live previews, and stylistic chips', (
    tester,
  ) async {
    final s = await shelfWith([_arabic()]);
    await show(tester, s, const Size(1000, 1800));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())).ignore();
    await tester.pumpAndSettle();
    expect(find.text('Crisp Diacritics fonts'), findsOneWidget);
    expect(find.textContaining('Tashkeel Kitab'), findsOneWidget);
    expect(find.textContaining('Crisp Tashkeel Prose'), findsOneWidget);
    expect(find.textContaining('Niqqud Noto'), findsOneWidget);
    expect(find.textContaining('Polytonic Gentium'), findsOneWidget);
    expect(find.text('عن أبان بن عثمان'), findsNothing);

    await s.showArabicIn(
      ArabicLetters.prose,
      fetch: (_) async => Uint8List.fromList([0, 1, 0, 0]),
      register: (_, _) async {},
    );
    await s.showHebrewIn(
      HebrewLetters.niqqud,
      fetch: (_) async => Uint8List.fromList([0, 1, 0, 0]),
      register: (_, _) async {},
    );
    await s.showGreekIn(
      GreekLetters.polytonic,
      fetch: (_) async => Uint8List.fromList([0, 1, 0, 0]),
      register: (_, _) async {},
    );
    await tester.pumpAndSettle();

    expect(find.text('عن أبان بن عثمان'), findsOneWidget);
    expect(find.text('בראשית ברא אלהים את השמים ואת הארץ'), findsOneWidget);
    expect(find.text('εν αρχη ην ο λογος'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Case endings'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Dagesh and shin dots only'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Breathings and iota only'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Dagesh and shin dots only'));
    await tester.pumpAndSettle();
    expect(s.hebrewDotsOnly, isTrue);
    final hebPreview = tester.widget<Text>(find.text('בראשית ברא אלהים את השמים ואת הארץ'));
    expect(hebPreview.style?.fontFamily, 'Niqqud Noto');
    expect(hebPreview.style?.fontFeatures, [FontFeature.stylisticSet(5)]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'search inputs and witness reading editor stay plain when Crisp Diacritics fonts are active',
    (tester) async {
      final s = await shelfWith([_hebrew(), _greek()]);
      s
        ..hebrewLetters = HebrewLetters.niqqud
        ..greekLetters = GreekLetters.polytonic;
      await show(tester, s, desktop);
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);

      // SearchAllPage TextField uses Gentium Plus, not Polytonic Gentium.
      nav.push(MaterialPageRoute<void>(builder: (_) => const SearchAllPage())).ignore();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              find.descendant(of: find.byType(SearchAllPage), matching: find.byType(TextField)),
            )
            .style
            ?.fontFamily,
        'Gentium Plus',
      );
      nav.pop();
      await tester.pumpAndSettle();

      // PhrasesPage filter TextField uses Noto Serif Hebrew, not Niqqud Noto.
      final hebPack = await s.open('wlc-bare');
      nav.push(MaterialPageRoute<void>(builder: (_) => PhrasesPage(pack: hebPack))).ignore();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              find.byWidgetPredicate(
                (w) => w is TextField && w.decoration?.labelText == 'Find a phrase',
              ),
            )
            .style
            ?.fontFamily,
        'Noto Serif Hebrew',
      );
      nav.pop();
      await tester.pumpAndSettle();

      // EditReadingDialog base span and "What they have" TextField stay in Noto Serif Hebrew.
      final ctx = tester.element(find.byType(Scaffold).first);
      editReading(ctx, hebPack, words: (0, 1)).ignore();
      await tester.pumpAndSettle();
      final whatTheyHave = tester.widget<TextField>(
        find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == 'What they have',
        ),
      );
      expect(whatTheyHave.style?.fontFamily, 'Noto Serif Hebrew');
      expect(tester.takeException(), isNull);
    },
  );
}
