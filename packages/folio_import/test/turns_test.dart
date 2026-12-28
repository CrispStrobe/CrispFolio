import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/report.dart';
import 'package:folio_import/src/tokenise.dart';
import 'package:folio_import/src/turns.dart';
import 'package:test/test.dart';

const _turns = (
  by: 'Macrobius',
  turns: '''
1|Et Disarius:|Disarius
1|^Et si pars|Eusebius
2||Disarius
3|Hic cum … renidens:|Praetextatus
3|Atque ita facta est.|Macrobius
''',
);

Pack? _pack(String first, ImportResult Function(ImportResult) name) {
  final result = ImportResult(
    PackBuilder(
      PackInfo(
        id: 'x',
        language: 'la',
        title: 'X',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'X',
        source: 'x',
      ),
    ),
  );
  addPassage(result.pack, '1', first);
  addPassage(result.pack, '2', 'Oportuna, inquit Disarius, obiectio.');
  addPassage(result.pack, '3', 'Hic cum omnes riderent, renidens: Bene. Atque ita facta est.');
  return Pack.open(name(result).pack.build());
}

void main() {
  test('a speech belongs to its speaker, what introduces it to the narrator', () {
    final pack = _pack('Dixit. Et Disarius: Et hoc prudenter. Et si pars humida est?', (r) {
      nameTurns(r, 'x', turns: {'x': _turns});
      expect(r.warnings, isEmpty);
      return r;
    })!;
    String said(String who) {
      final layer = pack.layer(speakerLayer)!, words = pack.layer('text')!;
      return [
        for (var t = 0; t < pack.tokenCount; t++)
          if (layer.value(t) == who) words.value(t),
      ].join(' ');
    }

    expect(said('Disarius'), 'Et hoc prudenter Oportuna inquit Disarius obiectio');
    expect(said('Eusebius'), 'Et si pars humida est');
    expect(said('Praetextatus'), 'Bene');
    expect(
      said('Macrobius'),
      'Dixit Et Disarius Hic cum omnes riderent renidens Atque ita facta est',
    );
  });

  test('another state of the text gets no speakers', () {
    final pack = _pack('Dixit. Respondit Disarius: Prudenter.', (r) {
      nameTurns(r, 'x', turns: {'x': _turns});
      expect(r.warnings, hasLength(1));
      return r;
    })!;
    expect(pack.layerNames, isNot(contains(speakerLayer)));
  });

  test('other texts stay as they are', () {
    final pack = _pack('Dixit.', (r) {
      nameTurns(r, 'y', turns: {'x': _turns});
      return r;
    })!;
    expect(pack.layerNames, isNot(contains(speakerLayer)));
  });
}
