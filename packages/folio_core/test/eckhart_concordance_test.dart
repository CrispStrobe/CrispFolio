import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  group('EckhartConcordance', () {
    test('contains complete DW 1-4,2 sermons, Pfeiffer witnesses, and DW 5 treatises', () {
      expect(eckhartConcordance.entries.length, greaterThanOrEqualTo(150));
      final dwSermons = eckhartConcordance.entries
          .where((e) => e.kind == 'sermon' && e.dw != null)
          .length;
      final treatises = eckhartConcordance.entries
          .where((e) => e.kind == 'treatise')
          .length;
      final paradisus = eckhartConcordance.entries
          .where((e) => e.paradisus != null)
          .length;
      expect(dwSermons, greaterThanOrEqualTo(120));
      expect(treatises, equals(4));
      expect(paradisus, equals(32));
    });

    test('maps canonical DW, Pfeiffer, Paradisus, and Field 1909 identifiers bidirectionally', () {
      // DW 52 = Pfeiffer 87 (Beati pauperes spiritu)
      final dw52 = eckhartConcordance.byDw('DW 52');
      expect(dw52, isNotNull);
      expect(dw52!.pfeiffer, equals('87'));
      expect(dw52.latinLemma.toLowerCase(), contains('beati pauperes'));
      expect(eckhartConcordance.byPfeiffer('Pf. 87')?.id, equals(dw52.id));

      // DW 101 = Pfeiffer 1 (Dum medium silentium)
      final dw101 = eckhartConcordance.byDw('S 101');
      expect(dw101, isNotNull);
      expect(dw101!.pfeiffer, equals('1'));
      expect(dw101.dwEditor, equals('Steer'));

      // DW 2 = Pfeiffer 8 (Intravit Iesus in quoddam castellum)
      final dw2 = eckhartConcordance.byDw('Q 2');
      expect(dw2, isNotNull);
      expect(dw2!.pfeiffer, equals('8'));

      // DW 87 = Paradisus 1
      final par1 = eckhartConcordance.byParadisus(1);
      expect(par1, isNotNull);
      expect(par1!.dw, equals('87'));

      // Claud Field 1909 verified mappings
      expect(eckhartConcordance.byField1909('I')?.pfeiffer, equals('68'));
      expect(eckhartConcordance.byField1909('II')?.dw, equals('68'));
      expect(eckhartConcordance.byField1909('III')?.dw, equals('22'));
      expect(eckhartConcordance.byField1909('IV')?.dw, equals('12'));
      expect(eckhartConcordance.byField1909('VI')?.id, equals('eckhart.tr.dw5.vab'));
    });

    test('searches by Latin lemma, biblical reference, and treatise title', () {
      final castellum = eckhartConcordance.search('quoddam castellum');
      expect(castellum.map((e) => e.dw), containsAll(<String>['2', '86']));

      final abgeschiedenheit = eckhartConcordance.search('abegescheidenheit');
      expect(abgeschiedenheit.single.id, equals('eckhart.tr.dw5.vab'));
      expect(abgeschiedenheit.single.toJson()['field_1909'], equals('VI'));
    });

    test('has unique canonical IDs across all entries', () {
      final ids = eckhartConcordance.entries.map((e) => e.id).toSet();
      expect(ids.length, equals(eckhartConcordance.entries.length));
    });
  });
}
