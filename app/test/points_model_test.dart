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
}
