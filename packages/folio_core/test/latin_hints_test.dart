import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('unannotated forms lead to localized hints and external article identifiers', () {
    for (final (word, lemma, article) in [
      ('dæmonia', 'daemonium', '014012'),
      ('tribulatione', 'tribulatio', '051808'),
      ('assumpsit', 'adsumo', '004963'),
      ('afflictionem', 'afflictio', '001651'),
      ('contritione', 'contritio', '012508'),
      ('dilectionis', 'dilectio', '015867'),
      ('incredulitatem', 'incredulitas', '025342'),
      ('hebdomadarum', 'hebdomada', '022801'),
      ('odibilis', 'odibilis', '034543'),
      ('hujusmodi', 'huiusmodi', '023578'),
      ('gazophylacia', 'gazophylacium', '021756'),
      ('creavit', 'creo', '013203'),
    ]) {
      final keys = [word, for (final r in latinReadings(word)) r.lemma];
      for (final language in ['en', 'fr', 'de']) {
        final hint = latinReadingHint(keys, language);
        expect(hint?.lemma, lemma, reason: word);
        expect(hint?.article, article, reason: word);
        expect(hint?.gloss, isNotEmpty);
      }
    }
  });

  test('retain supplied order, recognize aliases and leave unknowns alone', () {
    expect(latinReadingHint(['assumo'], 'de')?.gloss, 'aufnehmen, annehmen');
    expect(latinReadingHint(['adflictio'], 'fr')?.gloss, 'souffrance, affliction');
    expect(latinReadingHint(['lūx', 'creo'], 'en')?.gloss, 'light');
    expect(latinReadingHint(['notaword'], 'de'), isNull);
    expect(latinReadingHint(['dico'], 'de')?.article, isNull);
    expect(
      latinReadings(
        'gazophylacia',
      ).any((r) => r.lemma == 'gazophylacium' && r.features == 'Case=Acc|Number=Plur|Gender=Neut'),
      isTrue,
    );
    expect(latinReadings('hujusmodi').single.pos, 'adj');
  });
}
