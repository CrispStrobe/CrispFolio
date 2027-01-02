import 'dart:convert';
import 'dart:typed_data';

import 'package:crispfolio/data/quran_recording.dart';
import 'package:crispfolio/pages/reader/controller.dart';
import 'package:crispfolio/parts/quran_audio.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import 'quran_test.dart' show quran;
import 'support.dart';

void main() {
  test('recitation loops an inclusive selection or sura without crossing a boundary', () {
    final pack = Pack.open(quran().pack.build());
    const range = (start: 2, end: 4);
    expect(nextRecitation(pack, 2, repeat: false, loop: range), 3);
    expect(nextRecitation(pack, 4, repeat: false, loop: range), 2);
    expect(nextRecitation(pack, 1, repeat: false, loop: range), isNull);
    expect(nextRecitation(pack, 6, repeat: false, loop: (start: 0, end: 6)), 0);
    expect(nextRecitation(pack, 6, repeat: false, loop: (start: 6, end: 7)), isNull);
    expect(canLoop(pack, (start: -1, end: 0)), isFalse);
    expect(canLoop(pack, (start: 6, end: 3)), isFalse);
    expect(canLoop(pack, (start: 6, end: pack.passageCount)), isFalse);
  });

  test('automatic repeat keeps the human jump history intact', () async {
    final shelf = await shelfWith([quran()]);
    final controller = ReaderController(pack: await shelf.open('quran'), shelf: shelf, ref: '1.1');
    addTearDown(controller.dispose);
    controller.jump(3);
    for (final p in [4, 5, 3, 4, 5, 3]) {
      controller.jump(p, remember: false);
    }
    expect(controller.goBack(), isTrue);
    expect(controller.current.value, 0);
    expect(controller.canGoBack, isFalse);
  });

  test('a local timing file must bind both byte streams and every token of the ayah', () {
    final b = PackBuilder(info('quran', 'ar', 'plain'));
    for (final s in suras) {
      for (var n = 1; n <= s.verses; n++) {
        b
          ..passage('${s.number}.$n')
          ..token('عَلِمَ');
        if (s.number == 2 && n == 1) b.token('الله');
      }
    }
    final pack = Pack.open(b.build());
    final audio = Uint8List.fromList([0x49, 0x44, 0x33]);
    final source = {
      'edition': 'quran',
      'editionSha256': sha256.convert(pack.bytes).toString(),
      'recordingSha256': sha256.convert(audio).toString(),
      'narrator': 'Fixture',
      'credit': 'Synthetic timing fixture',
      'source': 'fixture',
      'recordingLicence': 'CC0-1.0',
    };
    Uint8List timing({
      String ref = '2:1',
      List<List<num>> segments = const [
        [1, 10, 20],
        [2, 25, 40],
      ],
    }) => utf8.encode(
      jsonEncode({
        ...source,
        'verses': [
          {'verse_key': ref, 'segments': segments},
        ],
      }),
    );
    final clip = QuranRecording.verify(pack, audio, timing());
    expect(clip.passage, pack.find('2.1').single);
    final first = pack.start(clip.passage);
    expect(
      [
        for (final ms in [0, 10, 19, 20, 25, 39, 40]) clip.tokenAt(Duration(milliseconds: ms)),
      ],
      [null, first, first, null, first + 1, first + 1, null],
    );
    for (final invalid in [
      timing(ref: '2:287'),
      timing(ref: '1:1'),
      timing(
        segments: [
          [1, 10, 20],
        ],
      ),
      timing(
        segments: [
          [1, 10, 20],
          [2, 19, 40],
        ],
      ),
      timing(
        segments: [
          [1, 10, 20],
          [1, 20, 40],
        ],
      ),
      timing(
        segments: [
          [1, 10, 20],
          [2.5, 20, 40],
        ],
      ),
    ]) {
      expect(() => QuranRecording.verify(pack, audio, invalid), throwsFormatException);
    }
    expect(
      () => QuranRecording.verify(pack, Uint8List.fromList([1]), timing()),
      throwsFormatException,
    );
    source['editionSha256'] = '0' * 64;
    expect(() => QuranRecording.verify(pack, audio, timing()), throwsFormatException);
  });

  testWidgets('a cited range can repeat and offline mode only offers a local file', (tester) async {
    final pack = Pack.open(quran().pack.build());
    final current = ValueNotifier(1);
    addTearDown(current.dispose);
    Widget bar({bool offline = false}) => MaterialApp(
      home: Scaffold(
        bottomNavigationBar: QuranAudio(
          pack: pack,
          current: current,
          selection: (start: 1, end: 3),
          onVerse: (at) => current.value = at,
          close: () {},
          offlineOnly: offline,
        ),
      ),
    );
    await tester.pumpWidget(bar());
    await tapVisible(tester, find.byTooltip('Repeat'));
    expect(find.text('Repeat sura'), findsOneWidget);
    await tapVisible(tester, find.text('Repeat selection'));
    expect(find.text('Repeat · 1.2–1.4'), findsOneWidget);
    current.value = 4;
    await tester.pumpAndSettle();
    expect(find.text('Repeat · 1.2–1.4'), findsNothing);
    await tester.pumpWidget(bar(offline: true));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Play ayah'), findsNothing);
    expect(find.text('Open ayah MP3 and timings JSON'), findsOneWidget);
  });
}
