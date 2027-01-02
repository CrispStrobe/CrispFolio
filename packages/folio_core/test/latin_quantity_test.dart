import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

String preview(String source) => latinQuantityConsensus(source, latinReadings(source));

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('joined modi compounds retain i and j and link to distinct articles', () {
    for (final (word, marked, article) in [
      ('Hujuscemodi', 'Hūjuscemodī', '023577'),
      ('huiuscemodi', 'hūiuscemodī', '023577'),
      ('hujusmodi', 'hūjusmodī', '023578'),
      ('ejusmodi', 'ējusmodī', '017430'),
      ('istiusmodi', 'istīusmodī', '027814'),
      ('cuiusmodi', 'cūiusmodī', '013519'),
      ('cujuscemodi', 'cūjuscemodī', '013517'),
    ]) {
      expect(preview(word), marked, reason: word);
      expect(latinWordHints(word, 'de', latinReadings(word)).single.article, article);
    }
    expect(preview('hŭjusmodi'), 'hŭjusmodī');
  });

  test('dictionary prefixes require the right part of speech and tense', () {
    String display(String word, String lemma, String pos, String features) =>
        latinQuantityForm(word, (form: word, lemma: lemma, pos: pos, features: features));
    expect(preview('Insulam'), 'Īnsulam');
    expect(display('insulam', 'insula', 'adv', ''), 'insulam');
    expect(display('insulam', 'insula', 'noun', ''), 'īnsulam');
    expect(display('ponit', 'pono', 'verb', 'Tense=Pres'), 'pōnit');
    expect(display('ponit', 'pono', 'verb', ''), 'ponit');
    expect(display('positus', 'pono', 'verb', 'VerbForm=Part|Tense=Perf'), 'positus');
    expect(display('accepit', 'accipio', 'verb', 'Tense=Perf|Voice=Act'), 'accēpit');
    expect(display('Vobis', 'vos', 'pron', ''), 'Vōbīs');
    expect(display('Uobis', 'vos', 'pron', ''), 'Uōbīs');
    expect(display('teipsum', 'tu', 'pron', ''), 'teipsum');
  });

  test('short a in do and the homographs of dico do not inherit regular marks', () {
    for (final word in ['dabat', 'dabis', 'dabit', 'damus', 'circumdabat']) {
      expect(preview(word), word);
    }
    expect(preview('dicavit'), 'dicāvit');
    expect(preview('dicabo'), 'dicābō');
    expect(preview('dixit'), 'dīxit');
    expect(preview('amabat'), 'amābat');
  });

  test('tense and case control marks, ranking does not resolve ambiguity', () {
    for (final (word, lemma, distinction, long, short) in [
      ('legimus', 'lego', 'Tense=Perf', 'lēgimus', 'legimus'),
      ('venit', 'venio', 'Tense=Perf', 'vēnit', 'venit'),
      ('terra', 'terra', 'Case=Abl', 'terrā', 'terra'),
    ]) {
      final readings = latinReadings(word).where((r) => r.lemma == lemma).toList();
      expect(
        readings
            .where((r) => r.features.contains(distinction))
            .map((r) => latinQuantityForm(word, r)),
        contains(long),
      );
      expect(readings.map((r) => latinQuantityForm(word, r)), contains(short));
      expect(latinQuantityConsensus(word, readings), short);
      expect(latinQuantityConsensus(word, readings.reversed.toList()), short);
    }
  });

  test('genitive plurals distinguish the stem from the ending', () {
    expect(preview('nemorum'), 'nemorum');
    expect(preview('arborum'), 'arborum');
    expect(preview('terrarum'), 'terrārum');
    expect(preview('servorum'), 'servōrum');
  });

  test('retain spelling, case, punctuation, ligatures and editorial marks', () {
    expect(preview('CREAVIT'), 'CREĀVIT');
    expect(preview('creauit'), 'creāuit');
    expect(preview('creăvit'), 'creăvit');
    expect(preview('crea\u0304vit'), 'crea\u0304vit');
    expect(preview('Lēgimus'), 'Lēgimus');
    expect(preview('cælum'), 'cælum');
    expect(preview('Dixitque'), 'Dīxitque');
    expect(preview('principio'), 'principiō');
    expect(preview('fecerunt'), 'fēcērunt');
    expect(preview('unknown!'), 'unknown!');
    expect(latinQuantityForm('terram', latinReadings('venit').first), 'terram');
    for (final word in [
      'DIXIT',
      'legimus',
      'lucem',
      'cælum',
      'audiunt',
      'terrarum',
      'māter',
      'principio',
      'fecerunt',
      'fēcit',
      'rex',
      'terra',
      'lux',
    ]) {
      final display = preview(word);
      expect(display.length, word.length);
      expect(fold(display, 'la'), fold(word, 'la'));
    }
  });
}
