import 'package:crispfolio/parts/passage_text.dart';
import 'package:crispfolio/parts/token_reveal.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('reveals the actual rendered word in a long passage only once', (tester) async {
    final b = PackBuilder(
      PackInfo(
        id: 'test',
        title: 'Test',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        source: 'fixture',
        attribution: 'fixture',
      ),
    );
    b.passage('a');
    for (var i = 0; i < 250; i++) {
      b.token('word$i');
    }
    final pack = Pack.open(b.build());
    final reveal = TokenReveal(180), scroll = ScrollController();
    final list = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 250,
              height: 150,
              child: SingleChildScrollView(
                key: list,
                controller: scroll,
                child: PassageText(
                  pack: pack,
                  from: 0,
                  to: pack.tokenCount,
                  style: const TextStyle(fontSize: 18),
                  reveal: reveal,
                  marked: const [(start: 180, end: 181)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(reveal.pending, isFalse);
    expect(scroll.offset, greaterThan(150));
    final rich = find.descendant(of: find.byType(PassageText), matching: find.byType(RichText));
    final paragraph = tester.renderObject<RenderParagraph>(rich);
    final text = tester.widget<RichText>(rich).text.toPlainText();
    final i = text.indexOf('word180');
    final bounds = paragraph
        .getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + 'word180'.length))
        .first
        .toRect();
    final top = paragraph.localToGlobal(bounds.topLeft).dy;
    final viewport = tester.getRect(find.byKey(list));
    expect(top, inInclusiveRange(viewport.top, viewport.bottom));
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(scroll.offset, 0); // no repeated forced scroll on rebuild.
    await tester.pumpWidget(const SizedBox.shrink());
    scroll.dispose();
  });
}
