import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/crisp_nlp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('a passage prediction needs consent and preserves the edition', (tester) async {
    final shelf = await shelfWith([latin()]);
    final book = await shelf.open('vulgate');
    final lemma = book.layer('lemma')!.value(0);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: Scaffold(body: PassageNlp(book, 0))),
      ),
    );
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);
    await tester.tap(find.textContaining('Download CrispNLP v3'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, contains('nlp-la-v3'));
    expect(find.textContaining('NOUN'), findsOneWidget);
    expect((await shelf.open('vulgate')).layer('lemma')!.value(0), lemma);
    await tester.tap(find.textContaining('Remove CrispNLP v3'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);
    expect(find.textContaining('NOUN'), findsNothing);
  });
}
