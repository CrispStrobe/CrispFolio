import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  test('biblical names share hints across inflections and supplied citation spellings', () {
    for (final (word, lemma) in [
      ('Ochoziæ', 'Ochozias'),
      ('Satanam', 'Satanas'),
      ('Gabaon', 'Gabaon'),
      ('Geth', 'Geth'),
      ('Semeiam', 'Semeias'),
      ('Hiram', 'Hiram'),
      ('Silo', 'Silo'),
      ('Sinai', 'Sinai'),
      ('Lot', 'Lot'),
      ('Antiochiam', 'Antiochia'),
      ('Johanan', 'Johanan'),
      ('Machabæo', 'Machabæus'),
    ]) {
      final readings = latinReadings(word);
      for (final language in ['en', 'de', 'fr']) {
        final hint = latinWordHints(word, language, readings).first;
        expect(hint.lemma, lemma, reason: word);
        expect(latinSentenceGloss(word, language, readings)?.text, hint.gloss, reason: word);
      }
    }
    final readings = latinReadings('Antiochiae');
    final hint = latinWordHints(
      'Antiochiae',
      'en',
      readings,
      lemma: 'Antiochea',
      pos: 'name',
    ).single;
    expect((hint.lemma, hint.article), ('Antiochia', '003468'));
    expect(
      latinSentenceGloss('Antiochiae', 'en', readings, lemma: 'Antiochea', pos: 'name')?.lemma,
      'Antiochea',
    );
    expect(latinNameHints(latinReadings('Semei'), 'en').single.lemma, 'Semei');
    expect(latinNameHints(latinReadings('Antiochi'), 'en').single.lemma, 'Antiochus');
  });

  test('bare Satan and the common noun satan retain both options', () {
    for (final (word, pos, text) in [
      ('Satan', 'name', 'Satan'),
      ('satan', 'noun', 'adversary, opponent'),
    ]) {
      final readings = latinReadings(word);
      expect(readings.first.pos, pos);
      expect(latinSentenceGloss(word, 'en', readings)?.text, text);
      final hints = latinWordHints(word, 'en', readings);
      expect(hints.first.gloss, text);
      expect(hints.map((h) => h.gloss), unorderedEquals(['Satan', 'adversary, opponent']));
    }
  });

  test('a supplied Iacob lemma does not identify a declined name as the patriarch', () {
    for (final word in ['Iacobi', 'Iacobum']) {
      final readings = latinReadings(word);
      final gloss = latinSentenceGloss(word, 'en', readings, lemma: 'Iacob', pos: 'name');
      expect(gloss?.lemma, 'Iacob');
      expect(gloss?.text, 'James or Jacob');
      final hint = latinWordHints(word, 'fr', readings, lemma: 'Iacob', pos: 'name').single;
      expect((hint.lemma, hint.gloss), ('Iacob', 'Jacques ou Jacob'));
    }
    expect(
      latinSentenceGloss('Iacob', 'en', latinReadings('Iacob'), lemma: 'Iacob', pos: 'name')?.text,
      'Jacob, also called Israel',
    );
  });

  test('Isaiah citations retain the supplied Isaia lemma with either treebank class', () {
    final readings = latinReadings('isaiae');
    for (final pos in ['noun', 'name']) {
      final gloss = latinSentenceGloss('isaiae', 'de', readings, lemma: 'isaia', pos: pos);
      expect(gloss?.lemma, 'isaia');
      expect(gloss?.text, startsWith('Jesaja'));
      expect(
        latinWordHints('isaiae', 'de', readings, lemma: 'isaia', pos: pos).single.article,
        '027754',
      );
    }
    expect(latinWordHints('isaiae', 'de', readings, lemma: 'isaia', pos: 'verb'), isEmpty);
  });

  test('edition morphology narrows name glosses unless a lemma is supplied', () {
    final readings = latinReadings('Philippi');
    final city = latinSentenceGloss(
      'Philippi',
      'en',
      readings,
      pos: 'name',
      morphology: 'Number=Plur',
    );
    expect(city?.lemma, 'Philippi');
    expect(city?.text, 'Philippi, a city in Macedonia');
    final person = latinSentenceGloss(
      'Philippi',
      'en',
      readings,
      pos: 'name',
      lemma: 'Philippus',
      morphology: 'Number=Plur',
    );
    expect(person?.lemma, 'Philippus');
    expect(person?.text, 'Philip, a personal name');
    expect(
      latinSentenceGloss('hujuscemodi', 'fr', latinReadings('hujuscemodi'))?.text,
      'de ce genre',
    );
  });

  String line(String stem, String codes, String frequency, String gloss) =>
      '${stem.padRight(76)}${codes.padRight(24)}X X X $frequency O $gloss';
  final data = [
    line('silva', 'ADV POS', 'A', 'wrong class'),
    line('silv', 'N 1 1 F T', 'D', 'woodland;'),
    line('silv', 'N 1 1 F T', 'A', 'forest; woods;'),
    line('silv', 'N 1 1 F T', 'A', '|additional material;'),
    line('cre', 'V 1 1 TRANS', 'B', 'create;'),
    line('cre', 'V 1 1 TRANS', 'B', '|produce;'),
    line('cre', 'V 1 1 TRANS', 'B', '||elect;'),
    line('De', 'N 2 1 M N', 'A', 'God'),
    line('cael', 'N 2 2 N T', 'C', 'chisel'),
    line('cael', 'N 2 2 N T', 'A', 'sky'),
    line('gazophylachi', 'N 2 2 N T', 'E', 'treasury'),
    line('dic', 'V 1 1 TRANS', 'B', 'dedicate'),
    line('dic', 'V 3 1 X', 'A', 'say'),
    line('vol', 'V 1 1 X', 'A', 'fly'),
    line('vol', 'V 6 2 X', 'A', 'want'),
    line('vicesim', 'NUM 2 0 ORD 20', 'B', 'twentieth'),
    line('vicesim', 'ADJ 1 1 POS', 'A', 'wrong class'),
    line('quintadecim', 'NUM 2 0 ORD 15', 'E', 'fifteenth'),
    line('octavodecim', 'NUM 2 0 ORD 18', 'E', 'eighteenth'),
    line('terr', 'N 1 1 F T', 'A', 'earth'),
    line('Virgili', 'N 2 1 M P', 'D', 'Virgil'),
  ].join('\n');
  final dictionary = entryOf('whitaker-la').info();
  final lib = MemoryLibrary([Pack.open(importWordsLexicon(data, dictionary).pack.build())]);
  Future<List<Json>> define(String word, {String? fallbacks}) async {
    final result = await commands.singleWhere((c) => c.name == 'define')(lib, {
      'word': word,
      'language': 'lat',
      'fallbacks': ?fallbacks,
    });
    return (result['entries'] as List).cast<Json>();
  }

  test('sentence glosses recognize compounds offline and WORDS ordinals by feature', () async {
    final pack = await lib.open('whitaker-la');
    expect(latinSentenceGloss('unicuique', 'fr', latinReadings('unicuique'))?.text, 'chacun');
    expect(latinSentenceGloss('septimo', 'en', latinReadings('septimo'))?.text, 'seventh');
    expect(latinSentenceGloss('Quintus', 'en', [], pos: 'name', lemma: 'Quintus'), isNull);
    final readings = latinReadings('vicesimo');
    expect(latinSentenceGloss('vicesimo', 'en', readings, dictionary: pack)?.text, 'twentieth');
    expect(
      latinSentenceGloss(
        'vicesimo',
        'en',
        readings,
        dictionary: pack,
        lemma: 'vicesimus',
        pos: 'adj',
        morphology: 'Degree=Pos',
      )?.text,
      'wrong class',
    );
  });

  test('sentence name glosses preserve ambiguous names and edition evidence', () {
    final readings = latinReadings('Judæ');
    final names = latinSentenceGloss('Judæ', 'en', readings)!;
    expect(names.words, isFalse);
    expect(names.text, contains('Judah or Judas'));
    expect(names.text, contains('tribe'));
    expect(
      latinSentenceGloss('Judæ', 'en', readings, lemma: 'Judas', pos: 'name')?.text,
      'Judah or Judas',
    );
    expect(latinSentenceGloss('Judæ', 'en', readings, lemma: 'unknown', pos: 'name'), isNull);
    expect(latinSentenceGloss('maria', 'en', latinReadings('maria'), pos: 'noun')?.text, 'seas');
    expect(
      latinSentenceGloss('maria', 'en', latinReadings('maria'), pos: 'name')?.text,
      'Mary or Miriam',
    );
    expect(
      latinSentenceGloss('Iudaeorum', 'fr', [], lemma: 'Iudaei', pos: 'noun')?.text,
      'Juif ou Judéen',
    );
    expect(
      latinSentenceGloss('Iudaeorum', 'fr', [], lemma: 'Iudaeus', pos: 'adj')?.text,
      'juif ou judéen',
    );
    expect(
      latinSentenceGloss('Danieli', 'fr', latinReadings('Danieli'))?.text,
      'Daniel, nom de personne',
    );
  });

  test('noun agreement moves conflicting articles behind matching ones without dropping them', () {
    final pack = Pack.open(
      importWordsLexicon(
        [
          line('mal', 'N 2 1 M T', 'A', 'mast; beam;'),
          line('mal', 'N 2 1 F T', 'C', 'apple tree;'),
          line('mal', 'N 2 1 F T', 'D', 'apple tree; other text;'),
          line('mal', 'N 2 1 F T', 'C', '|continuation'),
        ].join('\n'),
        dictionary,
      ).pack.build(),
    );
    LatinReading form(String gender) => (
      lemma: 'malus',
      pos: 'noun',
      form: 'malo',
      features: 'Case=Abl|Number=Sing|Gender=$gender',
    );
    List<String> options(List<LatinReading> readings, {String? morphology}) => latinSentenceGlosses(
      'malo',
      'en',
      readings,
      dictionary: pack,
      pos: 'noun',
      morphology: morphology,
    ).map((g) => g.text).toList();
    expect(options([form('Fem')]), ['apple tree', 'mast']);
    expect(options([form('Masc')]), ['mast', 'apple tree']);
    expect(options([form('Fem'), form('Masc')]), ['mast', 'apple tree']);
    expect(options([form('Masc')], morphology: 'Gender=Fem'), ['apple tree', 'mast']);
    expect(options([form('Fem')], morphology: 'Gender=Com'), ['mast', 'apple tree']);
  });

  test('sentence glosses match ranked lemmas, word class and frequency', () async {
    final pack = await lib.open('whitaker-la');
    final readings = latinReadings('silvam');
    expect(latinSentenceGloss('silvam', 'en', readings), isNull);
    final options = latinSentenceGlosses('Silvam', 'en', readings, dictionary: pack);
    expect(options.map((g) => g.text), ['forest', 'woodland']);
    expect(latinSentenceGloss('Silvam', 'en', readings, dictionary: pack), isNull);
    expect(
      latinSentenceGloss('Silvam', 'en', readings, dictionary: pack, pos: 'noun')?.text,
      'forest',
    );
    expect(latinNeedsMeaningChoice('silvam', readings, options, possibleName: true), isTrue);
    final hit = latinSentenceGloss('silvam', 'en', readings, dictionary: pack);
    expect(hit, (lemma: 'silva', text: 'forest', words: true));
    expect(
      latinSentenceGloss('silvam', 'en', readings, dictionary: pack, lemma: 'unknown'),
      isNull,
    );
    expect(latinSentenceGloss('silvam', 'en', readings, dictionary: pack, pos: 'name'), isNull);
    expect(
      latinSentenceGloss('creavit', 'de', latinReadings('creavit'), dictionary: pack)?.words,
      isFalse,
    );
  });

  test('Latin form lookup keeps exact hits separate from inferred lemmas', () async {
    final verb = (await define('creāvit')).single;
    expect(verb['headword'], 'creo');
    expect(verb['possibleMatch'], true);
    expect(verb['text'], 'create; produce; elect;');
    expect(verb['gloss'], verb['text']);
    final treasury = (await define('gazophylacia')).single;
    expect(treasury['headword'], 'gazophylachium');
    expect(treasury['possibleMatch'], true);
    expect((await define('Deus')).single['possibleMatch'], isNull);
    expect((await define('creavit', fallbacks: 'Deus')).single['text'], 'God');
  });

  test('Latin dictionaries can find an article indexed under a name variant', () async {
    final entry = (await define('Vergilium')).single;
    expect(entry['headword'], 'Virgilius');
    expect(entry['matched'], 'Virgilius');
    expect(entry['possibleMatch'], isTrue);
    expect(await define('Vergilium', fallbacks: 'Vergilius'), isEmpty);
  });

  test('joined ordinals find the WORDS entry in either order', () async {
    for (final (form, headword) in [
      ('decimoquinto', 'quintadecimus'),
      ('quintamdecimam', 'quintadecimus'),
      ('octavadecima', 'octavodecimus'),
      ('decimooctavo', 'octavodecimus'),
    ]) {
      final result = (await define(form)).single;
      expect(result['headword'], headword, reason: form);
      expect(result['possibleMatch'], isTrue);
    }
  });

  test('edition grammar overrides a conflicting first sentence reading', () {
    final readings = latinReadings('volent');
    for (final (mood, meaning) in [('Sub', 'volāre · fly'), ('Ind', 'velle · want, be willing')]) {
      final gloss = latinSentenceGloss(
        'volent',
        'en',
        readings,
        lemma: 'volo',
        pos: 'verb',
        morphology: 'Mood=$mood',
      );
      expect(gloss?.text, meaning);
    }
    expect(
      latinSentenceGloss(
        'dicavit',
        'en',
        latinReadings('dicavit'),
        lemma: 'dico',
        pos: 'verb',
      )?.text,
      'dicāre · dedicate, consecrate',
    );
  });

  test('a compatible conjugation comes first without hiding other articles', () async {
    for (final (word, order) in [
      ('voluit', ['want', 'fly']),
      ('volavit', ['fly', 'want']),
      ('vult', ['want', 'fly']),
      ('dixit', ['say', 'dedicate']),
      ('dicavit', ['dedicate', 'say']),
      ('dico', ['say', 'dedicate']),
    ]) {
      expect((await define(word)).map((r) => r['text']), order);
    }
  });

  test('each Latin dictionary can use its own citation spelling', () async {
    Pack articles(String id, List<String> heads) {
      final pack = PackBuilder(entryOf(id).info());
      for (final head in heads) {
        pack.passage(head);
        pack.token(head, layers: {'lemma': head});
        pack.token('definition');
      }
      return Pack.open(pack.build());
    }

    final shelf = MemoryLibrary([
      articles('wikt-la-de', ['creare', 'dicere', 'dicare', 'ferre', 'facere', 'loqui']),
      articles('wikt-la', ['assumo', 'creo']),
      articles('whitaker-la', ['adsumo', 'creo']),
    ]);
    Future<List<Json>> lookup(String word, {String? fallbacks}) async {
      final result = await commands.singleWhere((c) => c.name == 'define')(shelf, {
        'word': word,
        'language': 'la',
        'fallbacks': ?fallbacks,
      });
      return (result['entries'] as List).cast<Json>();
    }

    for (final (word, head) in [
      ('creavit', 'creare'),
      ('dixitque', 'dicere'),
      ('dicavit', 'dicare'),
      ('ferebatur', 'ferre'),
      ('fecerunt', 'facere'),
      ('loquitur', 'loqui'),
    ]) {
      final german = (await lookup(word)).singleWhere((r) => r['dictionary'] == 'wikt-la-de');
      expect(german['headword'], head);
      expect(german['possibleMatch'], true);
    }
    final hits = await lookup('assumpsit');
    expect(hits.map((e) => e['headword']), unorderedEquals(['adsumo', 'assumo']));
    expect(hits.every((e) => e['possibleMatch'] == true), isTrue);
    expect((await lookup('assumo')).where((e) => e['headword'] == 'assumo'), hasLength(1));
    expect((await lookup('creavit', fallbacks: 'creo')).map((e) => e['headword']), [
      'creo',
      'creo',
    ]);
  });

  test('folded homographs preserve all senses, most frequent first', () async {
    for (final word in ['cælum', 'caelum', 'CAELVM']) {
      expect((await define(word)).map((row) => row['text']), ['sky', 'chisel']);
    }
  });
}
