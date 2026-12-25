import 'dart:typed_data';

import 'package:crispfolio/data/build.dart';
import 'package:crispfolio/data/mark.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a model reads what the texts leave in doubt', () async {
    final shelf = await shelfWith([
      importVerseLines('وَلَدٌ', 'JHN 1:1', info('source', 'ar', 'bible')),
      importVerseLines('ولد كتب', 'JHN 1:1', info('bare', 'ar', 'bible')),
    ]);
    await shelf.addPoints('bare');
    var pack = await shelf.open('bare');
    expect(markedText(pack, 0, 2), 'وَلَدٌ كتب');
    expect(isMarkedWithout(pack.info, markModels.first), isTrue);

    await shelf.getModel(markModels.firstWhere((m) => m.language == 'ar'));
    await shelf.addPoints('bare');
    pack = await shelf.open('bare');
    expect(markedText(pack, 0, 2), endsWith('كَتَبَ'));
    expect(AddedMarks.of(pack, 1)!.share, 0.95);
    expect(isMarkedWithout(pack.info, markModels.first), isFalse);
    expect(shelf.adding, isEmpty);
  });

  test('a chosen reading is there again after the text was downloaded anew', () async {
    final storage = MemoryStorage();
    ImportResult source() => importVerseLines(
      'كِتَابٌ جَدِيدٌ كُتَّابٌ كَثِيرٌ كِتَابٌ قَدِيمٌ',
      'JHN 1:1',
      info('source', 'ar', 'bible'),
    );
    Uint8List bare() =>
        importVerseLines('هنا كتاب', 'JHN 1:1', info('bare', 'ar', 'bible')).pack.build();
    var shelf = await shelfWith([source()], storage: storage);
    await shelf.add(bare());
    await shelf.addPoints('bare');
    var pack = await shelf.open('bare');
    final other = AddedMarks.of(pack, 1)!.others.first.$1;
    expect(shownWord(pack, 1), isNot(other));
    pack = await shelf.chooseReading('bare', [1], other);
    expect(shownWord(pack, 1), other);

    // Another start of the app, and the file as it is on the server.
    shelf = Shelf(storage, addTo: (job, {cancel}) async => addNow(job));
    addTearDown(shelf.dispose);
    await shelf.load();
    await shelf.remove('bare');
    await shelf.add(bare());
    expect((await shelf.open('bare')).layer(marksLayer), isNull);
    await shelf.addPoints('bare');
    pack = await shelf.open('bare');
    expect(shownWord(pack, 1), other);
    expect(AddedMarks.of(pack, 1)!.chosen, isTrue);

    // On another device, by the backup, where the text is marked already.
    final backup = marksFromJson(marksAsJson(const [], choices: shelf.choices));
    final there = await shelfWith([source()]);
    await there.add(bare());
    await there.addPoints('bare');
    expect(shownWord(await there.open('bare'), 1), isNot(other));
    expect((await there.importMarksBackup(backup)).readings, 1);
    expect(shownWord(await there.open('bare'), 1), other);
    expect((await there.importMarksBackup(backup)).readings, 0);
  });
}
