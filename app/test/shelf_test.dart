import 'package:crispfolio/data/build.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/parts/hits.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';

import 'support.dart';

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
}
