import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crispfolio/data/build.dart';
import 'package:crispfolio/data/mark.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/storage_io.dart';
import 'package:crispfolio/parts/hits.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';

import 'support.dart';

/// Hands out what it has read only when it is told to.
class SlowStorage extends MemoryStorage {
  Completer<void>? gate;

  @override
  Future<Uint8List?> read(String name) async {
    final bytes = files[name];
    await gate?.future;
    return bytes;
  }
}

void main() {
  // These are plain tests, but the shelf uses the widgets binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the shelf keeps texts, places and settings', () async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([greek()], storage: storage);
    shelf
      ..textSize = 25
      ..places['gnt'] = 'JHN.2.1';
    await shelf.saveSettings();

    final again = Shelf(storage);
    await again.load();
    expect(again.items.single.incipit, 'Ἐν ἀρχῇ');
    expect([again.textSize, again.places['gnt']], [25, 'JHN.2.1']);
    expect((await again.open('gnt')).passageCount, 80);

    await again.remove('gnt');
    expect(storage.files.keys, isNot(contains('gnt.folio')));
    await expectLater(again.open('gnt'), throwsA(isA<UserError>()));
  });

  test('a failed download leaves nothing behind and can be repeated', () async {
    var tries = 0;
    final shelf = Shelf(
      MemoryStorage(),
      downloader: (id, onBytes) async {
        onBytes(10);
        if (tries++ == 0) throw UserError('offline');
        return (bytes: greek().pack.build(), warnings: const <String, int>{});
      },
    );
    await expectLater(shelf.install(catalogue.first), throwsA(isA<UserError>()));
    expect([shelf.items.length, shelf.downloads.length], [0, 0]);
    await shelf.install(catalogue.first);
    expect(shelf.items, hasLength(1));
  });

  test('a text that is replaced while the old one is read stays replaced', () async {
    final storage = SlowStorage();
    await shelfWith([greek()], storage: storage);
    final shelf = Shelf(storage);
    await shelf.load();
    final gate = storage.gate = Completer();
    final old = shelf.open('gnt');
    final again = importMacula([
      head,
      'JHN 1:1!1\tἘν\t \tἐν\t1722\tPREP\tIn',
    ], info('gnt', 'grc', 'bible'));
    await shelf.add(again.pack.build());
    gate.complete();
    expect((await old).passageCount, 80);
    expect((await shelf.open('gnt')).passageCount, 1);
  });

  test('other spellings are asked for word by word', () {
    expect(
      withOtherSpellings('"in principio" -caelum NEAR/5 λόγος'),
      '"in~ principio~" -caelum~ NEAR/5 λόγος~',
    );
    expect(withOtherSpellings('lemma:λόγος caelum~ a* ..2'), isNull);
  });
  test('words are linked in an isolate', () async {
    final texts = [
      for (final (id, language, text) in [('a', 'la', 'deus dixit'), ('b', 'de', 'Gott sprach')])
        importVerseLines(text, 'JHN 1:1', info(id, language, 'bible')).pack.build(),
    ];
    final bytes = await linkWords((source: texts[0], translation: texts[1], helpers: []), (_) {});
    expect(Pack.open(bytes).layerNames, contains('link:a'));
  });

  test('folder storage serialises concurrent writes to the same file', () async {
    final dir = await Directory.systemTemp.createTemp('folio-storage-');
    addTearDown(() => dir.delete(recursive: true));
    final storage = openFolderStorage(dir);

    await Future.wait([
      for (var i = 0; i < 30; i++)
        storage.write('settings.json', Uint8List.fromList(utf8.encode('{"n":$i}'))),
    ]);

    final saved = await storage.read('settings.json');
    expect(utf8.decode(saved!), '{"n":29}');
    final leftover = dir.listSync().where((e) => e.path.endsWith('.part')).toList();
    expect(leftover, isEmpty);
  });

  test('previewTextSize notifies listeners without writing to storage', () {
    final storage = MemoryStorage();
    final shelf = Shelf(storage);
    var notifications = 0;
    shelf.addListener(() => notifications++);

    shelf.previewTextSize(26);
    expect(shelf.textSize, 26);
    expect(notifications, 1);
    expect(storage.files.containsKey('settings.json'), isFalse);
  });

  test(
    'download progress ticks notify progress listeners without rebuilding Shelf or appearance',
    () async {
      final gate = Completer<void>();
      final entry = catalogue.first;
      final id = entry.info().id;
      final shelf = Shelf(
        MemoryStorage(),
        downloader: (ticket, onBytes) async {
          onBytes(500000);
          onBytes(1000000);
          onBytes(1500000);
          await gate.future;
          return (bytes: greek().pack.build(), warnings: const <String, int>{});
        },
      );
      addTearDown(shelf.dispose);

      var shelfTicks = 0;
      var appearanceTicks = 0;
      var libraryTicks = 0;
      final seenBytes = <int?>[];
      shelf.addListener(() => shelfTicks++);
      shelf.appearance.addListener(() => appearanceTicks++);
      shelf.library.addListener(() => libraryTicks++);
      final downloadNotifier = shelf.progress.download(id);
      downloadNotifier.addListener(() => seenBytes.add(downloadNotifier.value));

      final future = shelf.install(entry);
      await Future<void>.delayed(Duration.zero);

      // Exactly one Shelf notification on start; intermediate ticks stay on progress.
      expect(shelfTicks, 1);
      expect(appearanceTicks, 0);
      expect(seenBytes, [0, 500000, 1000000, 1500000]);

      gate.complete();
      await future;
      expect(appearanceTicks, 0);
      expect(libraryTicks, 1);
      expect(downloadNotifier.value, isNull);
    },
  );

  test('appearance, library, and marks notifiers fire only for their own domains', () async {
    final shelf = await shelfWith([greek()]);
    addTearDown(shelf.dispose);

    var appearanceTicks = 0;
    var libraryTicks = 0;
    var marksTicks = 0;
    shelf.appearance.addListener(() => appearanceTicks++);
    shelf.library.addListener(() => libraryTicks++);
    shelf.marksNotifier.addListener(() => marksTicks++);

    // Text size does not change ThemeMode or locale.
    shelf.textSize = 24;
    await shelf.saveSettings();
    expect([appearanceTicks, libraryTicks, marksTicks], [0, 0, 0]);

    // Bookmarks/notes notify marksNotifier only.
    await shelf.setMark(
      Mark(
        text: 'gnt',
        title: 'Greek',
        references: 'bible',
        ref: 'JHN.1.1',
        words: 'Ἐν ἀρχῇ',
        note: '',
      ),
    );
    expect([appearanceTicks, libraryTicks, marksTicks], [0, 0, 1]);

    // Language change notifies appearance only.
    shelf.language = 'de';
    await shelf.saveSettings();
    expect([appearanceTicks, libraryTicks, marksTicks], [1, 0, 1]);

    // Removing a text notifies library only.
    await shelf.remove('gnt');
    expect([appearanceTicks, libraryTicks, marksTicks], [1, 1, 1]);
  });
}
