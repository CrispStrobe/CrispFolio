import 'dart:typed_data';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/offers.dart';
import 'package:file_selector/file_selector.dart' show XFile;
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show UserError;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  final entry = catalogue.singleWhere((e) => e.info().id == 'jfb');

  testWidgets('cancelling the publisher ZIP picker leaves the shelf untouched', (tester) async {
    final shelf = await shelfWith([]);
    var calls = 0;
    Future<XFile?> cancel() async {
      calls++;
      return null;
    }

    await tester.pumpWidget(
      MaterialApp(
        home: ShelfScope(
          shelf: shelf,
          child: Scaffold(body: OfferTile(entry, pickArchive: cancel)),
        ),
      ),
    );
    await tester.tap(find.widgetWithText(TextButton, 'Verify and install ZIP'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(shelf.has('jfb'), isFalse);
    expect(shelf.downloads, isEmpty);
  });

  test('a mismatched archive leaves no installed copy or in-flight download', () async {
    final shelf = await shelfWith([]);
    await expectLater(shelf.install(entry, archive: Uint8List(3)), throwsFormatException);
    expect(shelf.has('jfb'), isFalse);
    expect(shelf.downloads, isEmpty);
  });

  test('archive installation preserves an existing copy', () async {
    final shelf = await shelfWith([]);
    final local = PackBuilder(entry.info())..passage('JHN.1.1');
    local.token('personal');
    await shelf.add(local.build());
    await shelf.install(entry, archive: Uint8List(3));
    expect((await shelf.open('jfb')).passageText(0), 'personal');
  });

  test('a store shelf checks rights before parsing selected bytes', () async {
    final shelf = await shelfWith([], forStore: true);
    final restricted = CatalogueEntry(
      1,
      () => PackInfo(
        id: 'restricted',
        title: 'Restricted',
        language: 'en',
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: 'Test',
        source: 'test',
      ),
      (info, fetch) async => fail('Tier B builder reached'),
      verifiedArchive: Uri.parse('https://example.org/test.zip'),
    );
    await expectLater(shelf.install(restricted, archive: Uint8List(3)), throwsA(isA<UserError>()));
    expect(shelf.has('restricted'), isFalse);
  });
}
