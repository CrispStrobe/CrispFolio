import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crispfolio/data/build.dart';
import 'package:crispfolio/data/mark.dart';
import 'package:crispfolio/data/secrets.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/storage_io.dart';
import 'package:crispfolio/parts/hits.dart';
import 'package:crispfolio/parts/offers.dart';
import 'package:crispfolio/parts/service_settings.dart';
import 'package:crispfolio/parts/status_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart' show Closeable;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// Hands out what it has read only when it is told to.
class SlowStorage extends MemoryStorage {
  Completer<void>? gate;
  final asked = <String>[];

  @override
  Future<Uint8List?> read(String name) async {
    asked.add(name);
    final bytes = files[name];
    await gate?.future;
    return bytes;
  }
}

class _TrackedModels extends FakeModels implements Closeable {
  int closed = 0;

  @override
  Future<void> close() async {
    closed++;
  }
}

void main() {
  test('disposing an unused shelf never opens native models', () {
    final shelf = Shelf(MemoryStorage(), openModels: (_) => fail('unused model store opened'));
    shelf.dispose();
  });

  // These are plain tests, but the shelf uses the widgets binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('disposing a shelf closes only a model store it has opened', () {
    final models = _TrackedModels();
    var opened = 0;
    Shelf shelf() => Shelf(
      MemoryStorage(),
      openModels: (_) {
        opened++;
        return models;
      },
    );

    shelf().dispose();
    expect(opened, 0);
    expect(models.closed, 0);

    final used = shelf();
    expect(used.linksFast, isFalse);
    expect(used.linksFast, isFalse);
    expect(opened, 1);
    used.dispose();
    expect(opened, 1);
    expect(models.closed, 1);
  });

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
      downloader: (id, onBytes, {cancel}) async {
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

  test('a new version of a text keeps the readings that the reader added', () async {
    final shelf = Shelf(
      MemoryStorage(),
      downloader: (id, onBytes, {cancel}) async =>
          (bytes: greek().pack.build(), warnings: const <String, int>{}),
    );
    addTearDown(shelf.dispose);
    await shelf.install(catalogue.first);
    await shelf.changeReadings(
      await shelf.open('gnt'),
      (text) => withReadings(text, [
        const OwnReading(ReadingPlace.of(0, 1), 'εκ', ['P66']),
      ]),
    );
    await shelf.install(catalogue.first);
    final pack = await shelf.open('gnt');
    expect(markedStateText(TextStates.of(pack).textOf(pack, 0, 'P66')), startsWith('εκ '));

    // Words are counted, so a text that became another one is left as it is.
    await shelf.add(
      importMacula([
        head,
        'JHN 1:1!1\tἘν\t \tἐν\t1722\tPREP\tIn',
      ], info('gnt', 'grc', 'bible')).pack.build(),
    );
    await expectLater(
      shelf.changeReadings(pack, (_) => fail('The places are not the same')),
      throwsA(isA<UserError>()),
    );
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
    expect(withOtherSpellings('gloss:"to kill" θεος'), 'gloss:"to kill" θεος~');
  });
  test('words are linked in an isolate', () async {
    final texts = [
      for (final (id, language, text) in [('a', 'la', 'deus dixit'), ('b', 'de', 'Gott sprach')])
        importVerseLines(text, 'JHN 1:1', info(id, language, 'bible')).pack.build(),
    ];
    final bytes = await linkWords((
      source: texts[0],
      translation: texts[1],
      helpers: [],
      morphology: true,
      directions: null,
    ), (_) {});
    expect(Pack.open(bytes).layerNames, contains('link:a'));
    expect(Pack.open(bytes).info.notes, contains('${linkNote('a')}morphology'));
  });

  test('linkWords isolate honours cancellation token', () async {
    final texts = [
      for (final (id, language, text) in [('a', 'la', 'deus dixit'), ('b', 'de', 'Gott sprach')])
        importVerseLines(text, 'JHN 1:1', info(id, language, 'bible')).pack.build(),
    ];
    final token = CancellationToken()..cancel();
    await expectLater(
      linkWords(
        (source: texts[0], translation: texts[1], helpers: [], morphology: false, directions: null),
        (_) {},
        cancel: token,
      ),
      throwsA(isA<CancelledException>()),
    );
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
        downloader: (ticket, onBytes, {cancel}) async {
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

  test('cancelling an active Shelf download aborts cleanly and clears state', () async {
    final entry = catalogue.first;
    final id = entry.info().id;
    var cancelledInside = false;
    final shelf = Shelf(
      MemoryStorage(),
      downloader: (ticket, onBytes, {cancel}) async {
        onBytes(500000);
        try {
          await cancel!.delay(const Duration(seconds: 30));
        } on CancelledException {
          cancelledInside = true;
          rethrow;
        }
        return (bytes: greek().pack.build(), warnings: const <String, int>{});
      },
    );
    addTearDown(shelf.dispose);

    final future = shelf.install(entry);
    await Future<void>.delayed(Duration.zero);
    expect(shelf.downloads.containsKey(id), isTrue);

    shelf.cancelDownload(id);
    await expectLater(future, throwsA(isA<CancelledException>()));
    expect(cancelledInside, isTrue);
    expect(shelf.downloads.containsKey(id), isFalse);
    expect(shelf.progress.download(id).value, isNull);
    expect(shelf.has(id), isFalse);
  });

  test('cancelling active linking clears linking state without saving partial pack', () async {
    final storage = MemoryStorage();
    final shelf = Shelf(
      storage,
      openModels: (_) => FakeModels(),
      linker: (job, onProgress, {cancel}) async {
        onProgress(0.25);
        await cancel!.delay(const Duration(seconds: 30));
        return job.translation;
      },
    );
    addTearDown(shelf.dispose);
    await shelf.add(greek().pack.build());
    await shelf.add(latin().pack.build());

    final future = shelf.linkWords('gnt', 'vulgate');
    await Future<void>.delayed(Duration.zero);
    expect(shelf.linking.containsKey(('gnt', 'vulgate')), isTrue);

    shelf.cancelLinking('gnt', 'vulgate');
    await expectLater(future, throwsA(isA<CancelledException>()));
    expect(shelf.linking.containsKey(('gnt', 'vulgate')), isFalse);
    expect(shelf.progress.linking('gnt', 'vulgate').value, isNull);
  });

  test('reverse morphology caches only the selected alignment method', () async {
    final calls = <bool>[];
    final shelf = Shelf(
      MemoryStorage(),
      openModels: (_) => FakeModels(),
      linker: (job, progress, {cancel}) async {
        calls.add(job.morphology);
        return (startLinking(job)..run().forEach(progress)).pack;
      },
    );
    addTearDown(shelf.dispose);
    for (final (id, line) in [('la', 'Deus creavit'), ('de', 'Gott schuf')]) {
      await shelf.add(importVerseLines(line, 'JHN 1:1', info(id, id, 'bible')).pack.build());
    }
    await shelf.linkWords('de', 'la', morphology: true);
    await shelf.linkWords('de', 'la', morphology: true);
    await shelf.linkWords('de', 'la');
    expect(calls, [true, false]);
    expect((await shelf.open('la')).info.notes, isNot(contains('${linkNote('de')}morphology')));
    await shelf.add(greek().pack.build());
    await expectLater(shelf.linkWords('gnt', 'la', morphology: true), throwsArgumentError);
  });

  test('reuse unchanged alignment across restart and invalidate changed input', () async {
    final storage = MemoryStorage();
    var calls = 0;
    Shelf make() => Shelf(
      storage,
      openModels: (_) => FakeModels(),
      linker: (job, progress, {cancel}) async {
        calls++;
        return (startLinking(job)..run().forEach(progress)).pack;
      },
    );
    final first = make();
    await first.add(greek().pack.build());
    await first.add(latin().pack.build());
    await first.linkWords('gnt', 'vulgate');
    first.dispose();
    final next = make();
    addTearDown(next.dispose);
    await next.load();
    await next.linkWords('gnt', 'vulgate');
    expect(calls, 1);
    await next.linkWords('gnt', 'vulgate', reuse: false);
    expect(calls, 2);
    await next.add(latin().pack.build());
    await next.linkWords('gnt', 'vulgate');
    expect(calls, 3);
  });

  test('a model for meaning reads the sentences of texts divided differently', () async {
    final jobs = <LinkJob>[];
    final shelf = Shelf(
      MemoryStorage(),
      openModels: (_) => FakeModels(),
      linker: (job, onProgress, {cancel}) async {
        jobs.add(job);
        return (startLinking(job)..run().forEach(onProgress)).pack;
      },
    );
    addTearDown(shelf.dispose);
    const lines = ['In domo lux.', 'Nox in via.', 'De lumine lumen.', 'Mors et somnus.'];
    ImportResult text(String id, String between) =>
        importPlain(lines.join(between), info(id, 'la', 'plain'));
    for (final t in [text('one', '\n\n'), text('two', '\n\n'), text('whole', ' ')]) {
      await shelf.add(t.pack.build());
    }
    await shelf.linkWords('one', 'whole');
    expect(jobs.last.directions, isNull);
    await shelf.getModel(meaningModel('meaning'));
    await shelf.linkWords('one', 'two');
    expect(jobs.last.directions, isNull, reason: 'both are divided alike');
    final told = <double>[], progress = shelf.progress.linking('one', 'whole');
    progress.addListener(() => told.add(progress.value ?? 0));
    expect(await shelf.linkWords('one', 'whole'), 'whole-as-one');
    final close = similarityOf(jobs.last.directions!);
    expect(close(0, 2), greaterThan(0.9));
    expect(close(0, 1), lessThan(-0.9));
    expect(told, contains(readingShare));
    // It goes through a real isolate too.
    expect(PackInfo.peek(await linkWords(jobs.last, (_) {}))!.id, 'whole-as-one');
  });

  test('what is added to a text while its words are linked is not lost', () async {
    late final Shelf shelf;
    Future<void> Function()? meanwhile;
    shelf = Shelf(
      MemoryStorage(),
      openModels: (_) => FakeModels(),
      linker: (job, onProgress, {cancel}) async {
        final links = startLinking(job)..run().forEach(onProgress);
        await meanwhile?.call();
        return links.pack;
      },
    );
    addTearDown(shelf.dispose);
    await shelf.add(greek().pack.build());
    await shelf.add(latin().pack.build());
    meanwhile = () async {
      final now = await shelf.open('vulgate');
      await shelf.add(
        (PackBuilder.from(now)..layer('lemma', List.filled(now.tokenCount, 'x'))).build(),
      );
    };
    await shelf.linkWords('gnt', 'vulgate');
    final both = await shelf.open('vulgate');
    expect(both.layerNames, containsAll(['lemma', linkLayer('gnt')]));
    expect(both.layer('lemma')!.value(0), 'x');

    // Other words have other links, so these are not taken over.
    final other = importVerseLines('Verba alia', 'JHN 1:1', info('vulgate', 'la', 'bible'));
    meanwhile = () => shelf.add(other.pack.build());
    await shelf.linkWords('gnt', 'vulgate');
    expect((await shelf.open('vulgate')).layerNames, isNot(contains(linkLayer('gnt'))));
  });

  group('what is added to one text at the same time', () {
    late Shelf shelf;
    late List<Completer<void>> gates;

    /// Lets everything go on that waits for nothing else.
    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));

    setUp(() async {
      gates = [];
      shelf = Shelf(
        MemoryStorage(),
        openModels: (_) => FakeModels(),
        addTo: (job, {cancel}) async {
          final gate = Completer<void>();
          gates.add(gate);
          await gate.future;
          return addNow(job);
        },
        linker: (job, onProgress, {cancel}) async =>
            (startLinking(job)..run().forEach(onProgress)).pack,
      );
      addTearDown(shelf.dispose);
      await shelf.add(greek().pack.build());
      final accents = importVerseLines('λόγος ἦν', 'JHN 1:1', info('marked', 'grc', 'bible'));
      await shelf.add(accents.pack.build());
      final bare = importVerseLines('λογος ην', 'JHN 1:1', info('bare', 'grc', 'bible'));
      await shelf.add(bare.pack.build());
    });

    test('is all kept', () async {
      final points = shelf.addPoints('bare');
      final analysis = shelf.addAnalysis('bare', analysisModels.first);
      expect(shelf.adding, hasLength(2));
      await settle();
      gates.single.complete();
      await Future.wait([points, analysis]);
      expect((await shelf.open('bare')).layerNames, containsAll(['marked', 'morph']));
      expect(shelf.adding, isEmpty);
    });

    test('is kept beside new links', () async {
      await shelf.add(
        importVerseLines('verbum erat', 'JHN 1:1', info('la', 'la', 'bible')).pack.build(),
      );
      final points = shelf.addPoints('bare');
      await settle();
      final links = shelf.linkWords('la', 'bare');
      await settle();
      gates.single.complete();
      await Future.wait([points, links]);
      expect((await shelf.open('bare')).layerNames, containsAll(['marked', linkLayer('la')]));
    });

    test('is done again if the text was replaced', () async {
      final points = shelf.addPoints('bare');
      await settle();
      final other = importVerseLines('ην λογος ην', 'JHN 1:1', info('bare', 'grc', 'bible'));
      await shelf.add(other.pack.build());
      gates.first.complete();
      await settle();
      gates.last.complete();
      await points;
      expect(markedText(await shelf.open('bare'), 0, 3), 'ἦν λόγος ἦν');
    });

    test('is not missed if the text is removed meanwhile', () async {
      final points = shelf.addPoints('bare');
      final meanings = shelf.addMeanings('bare');
      await settle();
      await shelf.remove('bare');
      gates.single.complete();
      await Future.wait([points, meanings]);
      expect(shelf.has('bare'), isFalse);
      expect(shelf.adding, isEmpty);
    });

    test('can be given up while it waits', () async {
      final points = shelf.addPoints('bare');
      final analysis = shelf.addAnalysis('bare', analysisModels.first);
      await settle();
      shelf.cancelAdding('bare', AidKind.analysis);
      await expectLater(analysis, throwsA(isA<CancelledException>()));
      expect(shelf.adding.keys, [('bare', AidKind.points)]);
      // Whoever comes next still waits for the first.
      final names = shelf.addAnalysis('bare', nameModels.first);
      await settle();
      gates.single.complete();
      await Future.wait([points, names]);
      expect((await shelf.open('bare')).layerNames, containsAll(['marked', nameLayer]));
    });
  });

  test('whoever asks for a download that is under way waits for it, too', () async {
    final gate = Completer<void>();
    var asked = 0;
    final shelf = Shelf(
      MemoryStorage(),
      openModels: (_) => _GatedModels(gate),
      downloader: (ticket, onBytes, {cancel}) async {
        asked++;
        await gate.future;
        return (bytes: greek().pack.build(), warnings: const {'odd': 1});
      },
    );
    addTearDown(shelf.dispose);
    final first = shelf.install(catalogue.first);
    final second = shelf.install(catalogue.first).then((warnings) => (warnings, shelf.has('gnt')));
    final model = shelf.getModel(meaningModels.first);
    final again = shelf.getModel(meaningModels.first).then((_) => shelf.installedModels);
    // To give up waiting does not end the download of the other one.
    final token = CancellationToken();
    final third = shelf.install(catalogue.first, cancel: token);
    token.cancel();
    await expectLater(third, throwsA(isA<CancelledException>()));
    gate.complete();
    expect(await first, {'odd': 1});
    final (warnings, there) = await second;
    expect(
      [warnings, there],
      [
        {'odd': 1},
        true,
      ],
    );
    await model;
    expect(await again, {meaningModels.first.id});
    expect(asked, 1);
  });

  group('what was prepared for the search by meaning', () {
    late MemoryStorage storage;
    Uint8List text(String words) =>
        importVerseLines(words, 'JHN 1:1', info('la', 'la', 'bible')).pack.build();

    setUp(() async {
      storage = MemoryStorage();
      final shelf = await shelfWith([], storage: storage);
      await shelf.add(text('lux et nox'));
      await shelf.getModel(meaningModels.firstWhere((m) => m.id == 'meaning'));
      await shelf.prepare('la');
      expect(storage.files, contains('la.meaning.meaning'));
    });

    test('stays as long as the words do', () async {
      final shelf = await shelfWith([], storage: storage);
      final now = await shelf.open('la');
      await shelf.add((PackBuilder.from(now)..layer('lemma', ['lux', 'et', 'nox'])).build());
      await shelf.loadModels();
      expect(shelf.prepared.keys, ['la']);
      expect(storage.files, contains('la.meaning.meaning'));
    });

    test('goes with other words, also as many', () async {
      final shelf = await shelfWith([], storage: storage);
      await shelf.add(text('pax et vox'));
      expect(storage.files, isNot(contains('la.meaning.meaning')));
      await shelf.loadModels();
      expect(shelf.prepared, isEmpty);
    });

    test('goes with the text, before anybody has looked at the models', () async {
      await (await shelfWith([], storage: storage)).remove('la');
      expect(storage.files, isNot(contains('la.meaning.meaning')));
      expect(utf8.decode(storage.files['meaning.json']!), '{}');
    });

    test('ensureModelsLoaded and unchanged loadModels do not trigger extra rebuilds', () async {
      final shelf = await shelfWith([], storage: storage);
      var notifications = 0;
      shelf.addListener(() => notifications++);
      await shelf.ensureModelsLoaded();
      expect(notifications, 1);
      await shelf.ensureModelsLoaded();
      expect(notifications, 1);
      await shelf.loadModels();
      expect(notifications, 1);
    });
  });

  test('a build for a store installs nothing that stores do not allow', () async {
    final forms = catalogue.firstWhere((e) => e.info().id == 'latin-forms');
    Future<Shelf> shelf({required bool forStore}) async {
      final shelf = Shelf(
        MemoryStorage(),
        forStore: forStore,
        openModels: (_) => FakeModels(),
        addTo: (job, {cancel}) async => addNow(job),
        downloader: (ticket, onBytes, {cancel}) async => (
          bytes: importForms(entryOf(ticket).info(), const [
            '1\tverba\tverbum\tNOUN\t_',
          ]).pack.build(),
          warnings: const <String, int>{},
        ),
      );
      addTearDown(shelf.dispose);
      final bare = importVerseLines('verba', 'JHN 1:1', info('bare', 'la', 'bible'));
      await shelf.add(bare.pack.build());
      return shelf;
    }

    final open = await shelf(forStore: false);
    expect(open.canFindLemmas(open.items.single), isTrue);
    await open.findLemmas('bare');
    expect(open.has('latin-forms') && open.has('inflection-la'), isTrue);

    final store = await shelf(forStore: true);
    await expectLater(store.install(forms), throwsA(isA<UserError>()));
    expect([store.has('latin-forms'), store.downloads], [false, isEmpty]);
    expect(store.canFindLemmas(store.items.single), isFalse);
    // A text that people have analysed is enough, without the tables.
    await store.add(latin().pack.build());
    expect(store.canFindLemmas(store.items.first), isTrue);
    await store.findLemmas('bare');
    expect(store.items.first.lemmas, isTrue);
    expect(store.has('inflection-la'), isFalse);
  });

  test('texts that are only looked into are read once', () async {
    final storage = SlowStorage();
    await shelfWith([greek(), latin()], storage: storage);
    // Room for one text only.
    final shelf = Shelf(storage, cacheBytes: 1);
    addTearDown(shelf.dispose);
    await shelf.load();
    storage.asked.clear();
    final gate = storage.gate = Completer();
    final reads = [for (var i = 0; i < 9; i++) shelf.openTransient('gnt')];
    gate.complete();
    final packs = await Future.wait(reads);
    expect(packs.toSet(), hasLength(1));
    await shelf.open('vulgate');
    expect(await shelf.openTransient('gnt'), same(packs.first));
    expect(storage.asked, ['gnt.folio', 'vulgate.folio']);

    await shelf.add(importVerseLines('ἦν', 'JHN 1:1', info('gnt', 'grc', 'bible')).pack.build());
    expect((await shelf.openTransient('gnt')).passageCount, 1);
    await shelf.remove('gnt');
    await expectLater(shelf.openTransient('gnt'), throwsA(isA<UserError>()));
  });

  test('what a model has read reaches a worker of the browser whole', () {
    final read = (
      readBy: 'By a model',
      surer: true,
      rules: true,
      overrules: true,
      passages: [
        [
          Reading('كَتَبَ', 0.6, others: const ['كُتِبَ', 'كُتُبٌ'], letterScores: [.8, 1, .75]),
          Reading('وَلَدٌ', 1, weakest: 0.9, agreed: true),
        ],
        <Reading>[],
      ],
    );
    final got = readingsFromJson(readingsToJson(read))!;
    expect(
      (got.readBy, got.surer, got.rules, got.overrules),
      (read.readBy, read.surer, read.rules, read.overrules),
    );
    expect(
      [
        for (final p in got.passages)
          [for (final r in p) (r.text, r.share, r.others.join(' '), r.weakest, r.agreed)],
      ],
      [
        [('كَتَبَ', 0.6, 'كُتِبَ كُتُبٌ', null, false), ('وَلَدٌ', 1.0, '', 0.9, true)],
        isEmpty,
      ],
    );
    expect(got.passages.first.first.letterScores, [.8, 1, .75]);
    expect(got.passages.first.last.letterScores, isEmpty);
    expect(readingsFromJson(readingsToJson(null)), isNull);
  });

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

  testWidgets('OfferTile cancel button stops an active download without error notice', (
    tester,
  ) async {
    final entry = catalogue.first;
    final id = entry.info().id;
    final shelf = Shelf(
      MemoryStorage(),
      downloader: (ticket, onBytes, {cancel}) async {
        onBytes(500000);
        await cancel!.delay(const Duration(seconds: 30));
        return (bytes: greek().pack.build(), warnings: const <String, int>{});
      },
    );
    addTearDown(shelf.dispose);

    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(body: OfferTile(entry), bottomNavigationBar: const StatusBar()),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.download));
    await tester.pump();
    expect(shelf.downloads.containsKey(id), isTrue);
    expect(find.byTooltip('Cancel'), findsAtLeastNWidgets(1));

    await tester.tap(find.byTooltip('Cancel').first);
    await tester.pump();
    expect(shelf.downloads.containsKey(id), isFalse);
    expect(shelf.notices.past, isEmpty);
    expect(tester.takeException(), isNull);
  });

  test('service API key is stored in SecretStore and omitted from service.json', () async {
    final storage = MemoryStorage();
    final secrets = MemorySecretStore();
    final shelf = Shelf(storage, secrets: secrets);
    addTearDown(shelf.dispose);

    await shelf.setService(
      TranslationService(ServiceKind.claude, key: 'sk-ant-secret', model: 'claude-sonnet'),
    );

    final raw = jsonDecode(utf8.decode(storage.files['service.json']!)) as Map<String, Object?>;
    expect(raw.containsKey('key'), isFalse);
    expect(raw['kind'], 'claude');
    expect(raw['model'], 'claude-sonnet');
    expect(secrets.values['service.api_key'], 'sk-ant-secret');

    final reloaded = Shelf(storage, secrets: secrets);
    addTearDown(reloaded.dispose);
    await reloaded.load();
    expect(reloaded.service?.kind, ServiceKind.claude);
    expect(reloaded.service?.key, 'sk-ant-secret');
    expect(reloaded.service?.model, 'claude-sonnet');

    // Clearing the service deletes the stored API key too.
    await reloaded.setService(null);
    expect(secrets.values.containsKey('service.api_key'), isFalse);
  });

  test('load migrates a legacy plaintext key out of service.json into SecretStore', () async {
    final storage = MemoryStorage();
    storage.files['service.json'] = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'kind': 'claude',
          'address': 'https://api.anthropic.com/v1',
          'key': 'legacy-plain-key',
          'model': 'claude-3-5',
        }),
      ),
    );
    final secrets = MemorySecretStore();
    final shelf = Shelf(storage, secrets: secrets);
    addTearDown(shelf.dispose);

    await shelf.load();
    expect(shelf.service?.key, 'legacy-plain-key');
    expect(secrets.values['service.api_key'], 'legacy-plain-key');

    final rewritten =
        jsonDecode(utf8.decode(storage.files['service.json']!)) as Map<String, Object?>;
    expect(rewritten.containsKey('key'), isFalse);
  });

  test('a key that the secure storage refuses stays in the file', () async {
    final storage = MemoryStorage();
    final old = utf8.encode(jsonEncode({'kind': 'claude', 'key': 'old', 'model': 'm'}));
    storage.files['service.json'] = old;
    final shelf = Shelf(storage, secrets: _Refusing());
    addTearDown(shelf.dispose);
    Object? kept() => (jsonDecode(utf8.decode(storage.files['service.json']!)) as Map)['key'];

    await shelf.load();
    expect(shelf.service?.key, 'old');
    expect(kept(), 'old');
    expect(shelf.usesSecureKeyStorage, isFalse);

    await shelf.setService(TranslationService(ServiceKind.claude, key: 'new', model: 'm'));
    expect(kept(), 'new');
    await shelf.setService(null);
    expect(kept(), isNull);
  });

  testWidgets('ServiceSettings debounces keystroke writes and flushes on pause or dispose', (
    tester,
  ) async {
    var writes = 0;
    final storage = _CountingStorage(
      onWrite: (name) {
        if (name == 'service.json') writes++;
      },
    );
    final secrets = MemorySecretStore();
    final shelf = await shelfWith([], storage: storage, secrets: secrets);
    addTearDown(shelf.dispose);
    await shelf.setService(TranslationService(ServiceKind.claude, model: 'claude-sonnet'));
    writes = 0;

    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: ServiceSettings())),
        ),
      ),
    );

    final keyField = find.widgetWithText(TextField, 'Key');
    await tester.enterText(keyField, 'a');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(keyField, 'ab');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(keyField, 'abc');
    await tester.pump(const Duration(milliseconds: 100));

    // In-memory service reflects the latest key immediately, with zero disk writes yet.
    expect(shelf.service?.key, 'abc');
    expect(writes, 0);

    // After the debounce interval, one single write persists keylessly to storage + SecretStore.
    await tester.pump(const Duration(milliseconds: 450));
    expect(writes, 1);
    expect(secrets.values['service.api_key'], 'abc');
    final raw = jsonDecode(utf8.decode(storage.files['service.json']!)) as Map<String, Object?>;
    expect(raw.containsKey('key'), isFalse);
  });

  test('store builds refuse non-store-safe models in Shelf.canHold', () {
    final full = Shelf(MemoryStorage(), openModels: (_) => FakeModels(), forStore: false);
    final store = Shelf(MemoryStorage(), openModels: (_) => FakeModels(), forStore: true);
    addTearDown(full.dispose);
    addTearDown(store.dispose);

    final odycy = allModels.singleWhere((m) => m.id == 'words-grc');
    final grecy = allModels.singleWhere((m) => m.id == 'words-grc-classical');
    final french = allModels.singleWhere((m) => m.id == 'words-fr');

    expect(full.canHold(odycy), isTrue);
    expect(full.canHold(grecy), isTrue);
    expect(full.canHold(french), isTrue);

    expect(store.canHold(odycy), isTrue);
    expect(store.canHold(grecy), isFalse);
    expect(store.canHold(french), isFalse);
  });
}

class _GatedModels extends FakeModels {
  _GatedModels(this._gate);

  final Completer<void> _gate;

  @override
  Future<void> get(
    LocalModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  }) async {
    await _gate.future;
    await super.get(model, onProgress, cancel: cancel);
  }
}

/// As on Linux without a keyring.
class _Refusing implements SecretStore {
  Future<Never> _refuse() async => throw PlatformException(code: 'Libsecret error');

  @override
  Future<String?> read(String key) => _refuse();

  @override
  Future<void> write(String key, String value) => _refuse();

  @override
  Future<void> delete(String key) => _refuse();
}

class _CountingStorage extends MemoryStorage {
  _CountingStorage({required this.onWrite});

  final void Function(String name) onWrite;

  @override
  Future<void> write(String name, Uint8List bytes) {
    onWrite(name);
    return super.write(name, bytes);
  }
}
