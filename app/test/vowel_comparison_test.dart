import 'package:crispfolio/data/arabic_letters.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/vowel_comparison.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

class _Vowels extends FakeModels {
  final inputs = <String>[];

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) async {
    inputs.add(texts.single);
    return [
      [Reading(model.experimental ? 'كُتُب' : 'كَتَبَ', 0.6)],
    ];
  }
}

void main() {
  test('a preview preserves spacing and punctuation and rejects shifted words', () {
    expect(
      vowelPreview('كتب،  كتب!', 'ar', [Reading('كُتُب', 0.5), Reading('', 0)]),
      'كُتُب،  كتب!',
    );
    expect(vowelPreview('كتب كتب', 'ar', [Reading('كَتَبَ', 0.5)]), isNull);
    expect(vowelPreview('كتب', 'ar', [Reading('كاتب', 0.9)]), isNull);
  });

  testWidgets('compare only on request with the same input and leave the edition intact', (
    tester,
  ) async {
    final models = _Vowels();
    final shelf = await shelfWith([
      importVerseLines('كُتِبَ', 'JHN 1:1', info('arabic', 'ar', 'bible')),
    ], models: models);
    addTearDown(shelf.dispose);
    shelf.arabicLetters = ArabicLetters.prose;
    final book = await shelf.open('arabic');
    final before = book.passageText(0);
    for (final m in markModelsFor('ar')) {
      await shelf.getModel(m);
    }
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: Scaffold(body: CompareVowels(book, 0))),
      ),
    );
    await tapVisible(tester, find.text('Compare vowel marks'));
    expect(models.inputs, isEmpty);
    await tapVisible(tester, find.byKey(const ValueKey('marks-arabic')));
    expect(models.inputs, ['كتب']);
    await tapVisible(tester, find.byKey(const ValueKey('marks-tashkeel')));
    expect(models.inputs, ['كتب', 'كتب']);
    final prediction = tester.widget<SelectableText>(find.byKey(const ValueKey('marks-arabic')));
    expect(prediction.textDirection, TextDirection.rtl);
    expect(prediction.style?.fontFamily, 'Scheherazade New');
    expect(find.text('كَتَبَ'), findsOneWidget);
    expect(find.text('كُتُب'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));
    expect((await shelf.open('arabic')).passageText(0), before);
    expect(shelf.choices.containsKey('arabic'), isFalse);
  });
}
