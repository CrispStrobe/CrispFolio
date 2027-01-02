import 'package:crispfolio/parts/catalogue_facets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

CatalogueFacetClaim _tag(CatalogueFacetDimension dimension, String? path) => CatalogueFacetClaim(
  dimension: dimension,
  scope: CatalogueFacetScope.edition,
  targetId: 'fixture',
  path: path,
  source: 'test evidence',
  licence: Licence.parse('CC0-1.0'),
);

void main() {
  testWidgets('classification details preserve work scope, original evidence and licence', (
    tester,
  ) async {
    PackInfo edition(String id, String title, String language) => PackInfo(
      id: id,
      title: title,
      author: 'Plato',
      language: language,
      licence: Licence.parse('CC-BY-4.0'),
      attribution: '',
      source: 'edition-source',
    );
    final claims = catalogueEvidenceFor([
      edition('republic-a', 'Republic', 'en'),
      edition('republic-b', 'Πολιτεία', 'grc'),
    ], forStore: true);
    expect(claims.length, 4);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CatalogueFacetEvidence(claims))));
    expect(find.text('Classification evidence'), findsOneWidget);
    expect(find.textContaining('Philosophy › Political philosophy'), findsOneWidget);
    expect(find.textContaining('Work-level classification'), findsNWidgets(4));
    expect(find.textContaining('work:plato/republic'), findsNWidgets(4));
    expect(find.textContaining('Republic II–IV'), findsOneWidget);
    expect(find.textContaining('LicenseRef-Public-Domain'), findsNWidgets(4));
    expect(find.textContaining('CC-BY-4.0'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('facets count within other dimensions and distinguish missing from absent', (
    tester,
  ) async {
    const subject = CatalogueFacetDimension.subject;
    const form = CatalogueFacetDimension.form;
    final rows = [
      [_tag(subject, 'philosophy/ethics'), _tag(form, 'dialogue')],
      [_tag(subject, 'philosophy/logic'), _tag(form, 'treatise')],
      [_tag(subject, null)],
      <CatalogueFacetClaim>[],
    ];
    CatalogueSelections? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<CatalogueSelections>(
                  context: context,
                  builder: (_) => CatalogueFacetDialog(rows: rows, selections: const {}),
                );
              },
              child: const Text('Open facets'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open facets'));
    await tester.pumpAndSettle();
    expect(find.text('Philosophy · 2'), findsOneWidget);
    expect(find.text('Unclassified · 1'), findsOneWidget);
    expect(find.text('Verified absence · 1'), findsOneWidget);
    await tester.ensureVisible(find.text('Philosophy › Ethics · 1'));
    await tester.tap(find.text('Philosophy › Ethics · 1'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Literary form'));
    await tester.tap(find.text('Literary form'));
    await tester.pumpAndSettle();
    expect(find.text('Dialogue · 1'), findsOneWidget);
    expect(find.textContaining('Treatise'), findsNothing);
    await tester.ensureVisible(find.text('Dialogue · 1'));
    await tester.tap(find.text('Dialogue · 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply facets'));
    await tester.pumpAndSettle();
    expect(result?[subject]?.paths, {'philosophy/ethics'});
    expect(result?[form]?.paths, {'dialogue'});
    expect(tester.takeException(), isNull);
  });
}
