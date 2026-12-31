import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/carried_speakers.dart';
import 'package:folio_import/src/report.dart';
import 'package:folio_import/src/tei.dart';
import 'package:folio_import/src/tokenise.dart';
import 'package:test/test.dart';

ImportResult _text(String text) {
  final info = PackInfo(
    id: 'x',
    title: 'X',
    language: 'grc',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'X',
    source: 'X',
  );
  final result = ImportResult(PackBuilder(info));
  addPassage(result.pack, '1', text);
  return result;
}

/// `name: words | name: words`, where the name itself is a word that nobody says.
Pack _spoken(String turns) {
  final text = _text(turns), layer = <String>[];
  for (final turn in turns.split(' | ')) {
    final [name, said] = turn.split(': ');
    layer.addAll(['', for (final _ in wordPattern.allMatches(said)) name]);
  }
  text.pack.layer(speakerLayer, layer);
  return Pack.open(text.pack.build());
}

List<String> _names(ImportResult result) {
  final pack = Pack.open(result.pack.build()), names = pack.layer(speakerLayer);
  return [for (var t = 0; names != null && t < pack.tokenCount; t++) names.value(t)];
}

void main() {
  final other = _spoken(
    'Μήδεια: τρίβων τὰ τοιάδε ἐστίν | Αἰγεύς: κἀμοί γε πάντων φίλτατος δορυξένων | '
    'Μήδεια: ἀλλ’ εὐτυχοίης καὶ τύχοις ὅσων ἐρᾷς',
  );

  test('words get their speaker from another edition', () {
    final here = _text(
      'τρίβων τὰ τοιάδε ἐστίν. κα κἀμοί γε πάντων φίλτατος δορυξένων. '
      'ἀλλ’ εὐτυχοίης καὶ τύχοις ὅσων ἐρᾷς',
    );
    carrySpeakers(here, other);
    expect(here.warnings, isEmpty);
    // `κα` is not in the other edition, only the name of who says it.
    expect(_names(here), [
      ...List.filled(4, 'Μήδεια'),
      ...List.filled(6, 'Αἰγεύς'),
      ...List.filled(6, 'Μήδεια'),
    ]);
  });

  test('a word that the other edition writes differently belongs to its neighbours', () {
    final here = _text(
      'τρίβων τὰ τοιάδε ἐστίν κἀμοί γε πάντων δορυξένων ἀλλ’ εὐτυχοίης καὶ ΤΥΧΗΣ ὅσων ἐρᾷς ναί',
    );
    carrySpeakers(here, other);
    expect(_names(here), [
      ...List.filled(4, 'Μήδεια'),
      ...List.filled(4, 'Αἰγεύς'),
      ...List.filled(7, 'Μήδεια'),
    ]);
  });

  test('Thucydides has whole names in the Melian dialogue', () {
    final text = importTei(
      '<TEI><text><body><div type="edition">'
      '<sp><speaker>ΑΘ.</speaker><p>ἐπειδὴ οὐ πρὸς τὸ πλῆθος</p></sp>'
      '<sp><speaker>ΜΗΛ.</speaker><p>ἡ μὲν ἐπιείκεια</p></sp>'
      '</div></body></text></TEI>',
      _text('').pack.info,
    );
    expect(_names(text).toSet(), {'Ἀθηναῖοι', 'Μήλιοι', ''});
  });

  test('another text gets no speakers', () {
    final here = _text('μῆνιν ἄειδε θεὰ Πηληϊάδεω Ἀχιλῆος');
    carrySpeakers(here, other);
    expect(_names(here), isEmpty);
    expect(here.warnings, hasLength(1));
  });
}
