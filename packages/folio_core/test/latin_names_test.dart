import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('generated names inflect beyond the Vulgate name inventory', () {
    for (final (form, lemma, features) in [
      ('Ciceronem', 'Cicero', 'Case=Acc|Number=Sing|Gender=Masc'),
      ('Cæsare', 'Caesar', 'Case=Abl|Number=Sing|Gender=Masc'),
      ('Virgilio', 'Vergilius', 'Case=Dat|Number=Sing|Gender=Masc'),
      ('Virgili', 'Vergilius', 'Case=Voc|Number=Sing|Gender=Masc'),
      ('Romae', 'Roma', 'Case=Loc|Number=Sing|Gender=Fem'),
    ]) {
      final names = latinNames(fold(form, 'la'));
      expect(
        names.any((reading) => reading.lemma == lemma && reading.features == features),
        isTrue,
      );
    }
    final readings = latinReadings('Ciceronem');
    expect(latinNameHints(readings, 'de', pos: 'name').single.gloss, contains('Beiname'));
    expect(latinNameHints(readings, 'fr', pos: 'name').single.gloss, startsWith('Cicéron'));
    expect(latinNames(fold('Vergilie', 'la')), isEmpty);
    expect(latinNames(fold('Vergiliii', 'la')), isEmpty);
  });

  test('name gloss and article metadata share spelling and lexical records', () {
    final entry = latinNameEntries('Antiochea').single;
    expect(entry.lemma, 'Antiochia');
    expect(entry.entityClass, 'city');
    expect(entry.genders, ['Fem']);
    expect(entry.articles['georges'], '003468');
    expect(latinNameSources[entry.source]?.licence, 'AGPL-3.0-only');
    expect(latinNameDictionaryLemmas('Virgilius'), ['Vergilius']);
    final joseph = latinNames(fold('Joseph', 'la')).single;
    expect(joseph.features, isEmpty);
    final philippi = latinNames(fold('Philippi', 'la'));
    expect(philippi.map((r) => r.lemma).toSet(), {'Philippus', 'Philippi'});
  });

  test('Herodias has a feminine oblique stem separate from Herod', () {
    for (final (word, c) in [
      ('Herodias', 'Nom'),
      ('Herodiadem', 'Acc'),
      ('Herodiadis', 'Gen'),
      ('Herodiade', 'Abl'),
    ]) {
      final readings = latinReadings(word);
      expect(
        readings.any(
          (r) => r.lemma == 'Herodias' && r.features == 'Case=$c|Number=Sing|Gender=Fem',
        ),
        isTrue,
        reason: word,
      );
      expect(latinNameHints(readings, 'en').single.article, isNull);
    }
    expect(latinNameHints(latinReadings('Herodi'), 'en').single.article, '023078');
  });

  test('place names and personal names link through oblique cases and variant spellings', () {
    for (final (word, lemma, article) in [
      ('Sodomæ', 'Sodoma', '047045'),
      ('Gomorrhæ', 'Gomorrha', '022210'),
      ('Gomorrhæorum', 'Gomorrha', '022210'),
      ('Adamæ', 'Adama', null),
      ('Eleazar', 'Eleazar', null),
      ('Eleazari', 'Eleazarus', null),
      ('Timothee', 'Timotheus', '051114'),
      ('Asher', 'Aser', null),
      ('Ioakim', 'Joakim', null),
      ('Sichem', 'Sichem', null),
      ('Aman', 'Aman', null),
    ]) {
      for (final lang in ['de', 'fr', 'en']) {
        final hint = latinNameHints(latinReadings(word), lang).single;
        expect((hint.lemma, hint.article), (lemma, article), reason: word);
      }
    }
    expect(latinReadings('Timothee').first.features, 'Case=Voc|Number=Sing');
    final verb = latinReadings('adama');
    expect(verb.first.lemma, 'adamo');
    expect(verb.first.features, contains('Mood=Imp'));
    expect(latinWordHints('adama', 'en', verb).map((h) => h.lemma), ['adamo', 'Adama']);
    expect(latinWordHints('Adama', 'en', latinReadings('Adama')).map((h) => h.lemma), [
      'Adama',
      'adamo',
    ]);
    expect(latinWordHints('adamavit', 'de', latinReadings('adamavit')).single.article, '000757');
  });

  test('Philippi distinguishes a plural city name from the genitive of Philip', () {
    final readings = latinReadings('Philippi');
    expect(latinNameHints(readings, 'en').map((h) => h.lemma), ['Philippus', 'Philippi']);
    for (final (word, lemma, article) in [
      ('Philippe', 'Philippus', '038089'),
      ('Philippos', 'Philippi', '038085'),
      ('Philippis', 'Philippi', '038085'),
      ('Iob', 'Job', null),
      ('Zachariæ', 'Zacharias', '054725'),
      ('Bethleem', 'Bethlehem', '006278'),
      ('Naphthali', 'Nephthali', null),
      ('Pilato', 'Pilatus', '039105'),
      ('Noe', 'Noë', '033433'),
    ]) {
      for (final language in ['en', 'de', 'fr']) {
        final hint = latinWordHints(word, language, latinReadings(word)).single;
        expect((hint.lemma, hint.article), (lemma, article), reason: word);
      }
    }
    expect(
      latinReadings('Philippis').where((r) => r.pos == 'name').map((r) => r.features),
      unorderedEquals(['Case=Loc|Number=Plur', 'Case=Abl|Number=Plur', 'Case=Dat|Number=Plur']),
    );
    expect(
      latinWordHints('Philippi', 'en', readings, morphology: 'Case=Gen|Number=Sing').single.lemma,
      'Philippus',
    );
    expect(
      latinWordHints('Philippi', 'en', readings, morphology: 'Case=Nom').single.lemma,
      'Philippi',
    );
    expect(latinWordHints('Philippi', 'en', readings, morphology: 'Case=Acc'), hasLength(2));
    expect(latinNameHints(latinReadings('Judæ'), 'en', morphology: 'Case=Gen'), hasLength(2));
    expect(latinNameHints(latinReadings('Eliam'), 'en', morphology: 'Case=Acc'), hasLength(2));
  });

  test('group names use their inflected forms and plural dictionary entries', () {
    for (final (form, lemma, article) in [
      ('pharisæorum', 'pharisaeus', '038019'),
      ('Sadducaeorum', 'sadducaeus', '044438'),
    ]) {
      final readings = latinReadings(form);
      expect(
        readings.any((r) => r.lemma == lemma && r.features == 'Case=Gen|Number=Plur|Gender=Masc'),
        isTrue,
      );
      for (final lang in ['de', 'fr', 'en']) {
        expect(latinWordHints(form, lang, readings).single.article, article);
      }
    }
    expect(latinReadingHint(['Sadducæi'], 'de')?.gloss, 'Sadduzäer');
    expect(
      latinWordHints('Amorrhæorum', 'de', latinReadings('Amorrhæorum')).single.gloss,
      'Amoriter',
    );
    final baal = latinReadings('Baal');
    expect(latinWordHints('Baal', 'en', baal, pos: 'name').single.article, isNull);
    expect(latinWordHints('Baal', 'en', baal, pos: 'noun').single.article, '005769');
    expect(latinWordHints('Baalim', 'en', latinReadings('Baalim')).single.lemma, 'Baal');
  });

  test('peoples have noun and adjective forms distinct from their regions', () {
    for (final (word, lemma, grammar, noun, adj) in [
      ('ASSYRIORVM', 'assyrius', 'Case=Gen|Number=Plur', 'Assyrer', 'assyrisch'),
      ('Chaldaeis', 'chaldaeus', 'Case=Dat|Number=Plur', 'Chaldäer', 'chaldäisch'),
      ('Chaldæis', 'chaldaeus', 'Case=Abl|Number=Plur', 'Chaldäer', 'chaldäisch'),
      ('Ægyptium', 'aegyptius', 'Case=Acc|Number=Sing', 'Ägypter', 'ägyptisch'),
    ]) {
      final readings = latinReadings(word);
      expect(
        readings
            .where((r) => r.lemma == lemma && r.features.contains(grammar))
            .map((r) => r.pos)
            .toSet(),
        unorderedEquals(['noun', 'adj']),
        reason: word,
      );
      expect(readings.where((r) => r.pos == 'name'), isEmpty);
      expect(
        latinWordHints(word, 'de', readings).map((h) => h.gloss),
        unorderedEquals([noun, adj]),
      );
      expect(latinWordHints(word, 'de', readings, pos: 'adj').single.gloss, adj);
    }
    expect(
      latinWordHints('Chaldæam', 'en', latinReadings('Chaldæam')).first.gloss,
      'Chaldea, a region',
    );
    expect(
      latinWordHints('Assyria', 'fr', latinReadings('Assyria'), pos: 'name').single.gloss,
      'Assyrie, région',
    );
    expect(latinWordHints('Ægypti', 'en', latinReadings('Ægypti')).single.gloss, 'Egypt');
  });

  test('Levi and the two adjective senses survive spelling and quantity variants', () {
    expect(latinReadings('Levi').first.pos, 'name');
    for (final form in ['levi', 'leui']) {
      final readings = latinReadings(form);
      expect(readings.first.lemma, 'levis');
      expect(latinWordHints(form, 'en', readings).map((h) => h.article), [
        '029057',
        '029056',
        null,
      ]);
      expect(latinWordHints(form, 'de', readings, pos: 'name').single.lemma, 'Levi');
    }
    for (final (word, article) in [
      ('lēvi', '029056'),
      ('le\u0304vi', '029056'),
      ('lĕvi', '029057'),
    ]) {
      expect(latinWordHints(word, 'en', latinReadings(word), pos: 'adj').single.article, article);
    }
  });

  test('personal names, peoples and regions retain distinct lemmas and meanings', () {
    for (final (word, lemma, gloss) in [
      ('Philisthiim', 'Philisthiim', 'Philistines'),
      ('Philisthinorum', 'Philisthini', 'Philistines'),
      ('Philisthæum', 'Philisthæus', 'Philistine'),
      ('Philisthaea', 'Philisthæa', 'Philistia, a region'),
      ('Manasse', 'Manasses', 'Manasseh, a person or tribe'),
      ('Manassen', 'Manasses', 'Manasseh, a person or tribe'),
      ('Ioab', 'Joab', 'Joab, a personal name'),
      ('Ezechiam', 'Ezechias', 'Hezekiah, a personal name'),
      ('Galaad', 'Galaad', 'Gilead, a person or region'),
      ('Syriæ', 'Syria', 'Syria, a region'),
    ]) {
      final readings = latinReadings(word);
      final hint = latinWordHints(word, 'en', readings).single;
      expect((hint.lemma, hint.gloss), (lemma, gloss), reason: word);
      for (final language in ['fr', 'de']) {
        final localized = latinWordHints(word, language, readings).single;
        expect(localized.lemma, lemma, reason: word);
        expect(localized.gloss, isNot(gloss), reason: word);
      }
    }
    expect(latinNameHints(latinReadings('Ammon'), 'de').single.article, isNull);
    expect(latinNameHints(latinReadings('Jericho'), 'en').single.article, '024028');
    expect(latinNameHints(latinReadings('Dan'), 'fr', pos: 'verb'), isEmpty);
  });

  test('Eliam can be an uninflected name or the accusative of Elias', () {
    final readings = latinReadings('Eliam');
    expect(
      readings.where((r) => r.pos == 'name').map((r) => (r.lemma, r.features)),
      unorderedEquals([('Elias', 'Case=Acc|Number=Sing'), ('Eliam', '')]),
    );
    expect(latinNameHints(readings, 'en').map((h) => h.lemma), unorderedEquals(['Elias', 'Eliam']));
    expect(latinNameHints(readings, 'en', lemma: 'Elias').single.article, '017549');
    expect(latinNameHints(readings, 'en', lemma: 'Eliam').single.article, isNull);
  });

  test('Judæus has noun and adjective readings, distinct from the region', () {
    for (final word in ['Judæus', 'Iudaei', 'Iudaeorum', 'Judæos', 'Iudaeo']) {
      final readings = latinReadings(word);
      expect(readings.map((r) => r.pos).toSet(), unorderedEquals(['noun', 'adj']), reason: word);
      expect(
        latinWordHints(word, 'en', readings).map((h) => h.gloss),
        unorderedEquals(['Jew or Judean', 'Jewish or Judean']),
        reason: word,
      );
      expect(
        latinWordHints(word, 'de', readings, pos: 'adj').single.gloss,
        'jüdisch oder judäisch',
      );
    }
    final region = latinReadings('Judæa');
    expect(latinWordHints('Judæa', 'en', region).first.gloss, 'Judea, a region');
    expect(latinWordHints('Judæa', 'en', region, pos: 'adj').single.gloss, 'Jewish or Judean');
  });

  test('oblique biblical names recover their dictionary entry and case', () {
    for (final (word, lemma, grammar, article) in [
      ('Samuelis', 'Samuel', 'Gen', '044726'),
      ('Samuele', 'Samuel', 'Abl', '044726'),
      ('Danieli', 'Daniel', 'Dat', '014054'),
      ('Daniele', 'Daniel', 'Abl', '014054'),
      ('Racheli', 'Rachel', 'Dat', null),
      ('Liam', 'Lia', 'Acc', null),
    ]) {
      final readings = latinReadings(word);
      expect(
        readings.any((r) => r.lemma == lemma && r.features == 'Case=$grammar|Number=Sing'),
        isTrue,
        reason: word,
      );
      for (final language in ['en', 'de', 'fr']) {
        final hint = latinWordHints(word, language, readings).single;
        expect((hint.lemma, hint.article), (lemma, article), reason: word);
        expect(hint.gloss, isNotEmpty);
      }
    }
    for (final form in ['Samuel', 'Daniel', 'Raphael', 'Gabriel', 'Rachel']) {
      expect(latinReadings(form).first.features, isEmpty, reason: form);
    }
    expect(latinReadings('Michæ').map((r) => r.lemma), containsAll(['Michas', 'Micha']));
    expect(latinReadings('Barachian').first.features, 'Case=Acc|Number=Sing');
  });

  test('name glosses preserve competing names and follow supplied word classes', () {
    final names = latinReadings('Iudae');
    expect(
      latinWordHints('Iudae', 'en', names).map((h) => h.lemma),
      unorderedEquals(['Juda', 'Judas']),
    );
    expect(
      latinWordHints('Iudae', 'de', names, lemma: 'Iudas', pos: 'name').single.gloss,
      'Juda oder Judas',
    );
    expect(latinWordHints('Maria', 'en', latinReadings('Maria'), pos: 'noun').single.gloss, 'seas');
    expect(latinNameHints([], 'fr', pos: 'name', lemma: 'Maria').single.gloss, 'Marie ou Myriam');
    expect(latinWordHints('Moysen', 'de', latinReadings('Moysen')).single.article, '032239');
    expect(latinWordHints('Ismahelis', 'en', latinReadings('Ismahelis')).single.article, '027780');
  });

  test('inflected names preserve citation forms and shared cases', () {
    for (final (word, lemma, cases) in [
      ('Cyro', 'Cyrus', ['Dat', 'Abl']),
      ('Cyri', 'Cyrus', ['Gen']),
      ('Menelaum', 'Menelaus', ['Acc']),
      ('Iasonis', 'Jason', ['Gen']),
      ('Semeiam', 'Semeias', ['Acc']),
      ('Maasiæ', 'Maasias', ['Gen', 'Dat']),
    ]) {
      final names = latinReadings(word).where((r) => r.pos == 'name' && r.lemma == lemma);
      expect(
        names.map((r) => r.features),
        unorderedEquals(cases.map((c) => 'Case=$c|Number=Sing')),
        reason: word,
      );
    }
    expect(latinReadings('Topheth').single.features, isEmpty);
    expect(latinWordHints('Cyro', 'de', latinReadings('Cyro')).single.article, '013975');
  });

  test('Vulgate names are lexical suggestions, with no case invented for Israël', () {
    for (final spelling in ['Israel', 'Israël', 'ISRAEL']) {
      final names = latinReadings(spelling).where((r) => r.pos == 'name');
      expect(names.single.lemma, 'Israël');
      expect(names.single.features, isEmpty);
    }
    expect(
      latinReadings('Iesum').any((r) => r.lemma == 'Jesus' && r.features.contains('Case=Acc')),
      isTrue,
    );
    expect(latinReadings('Moysen').any((r) => r.lemma == 'Moyses'), isTrue);
    expect(latinReadings('babylonis').any((r) => r.lemma == 'Babylon'), isTrue);
    expect(latinReadings('Iesu').where((r) => r.lemma == 'Jesus').length, greaterThanOrEqualTo(4));
    expect(latinReadings('XYZ').where((r) => r.pos == 'name'), isEmpty);
  });

  test('Hebrew names preserve bare forms and ambiguous Latin alternatives', () {
    for (final name in [
      'Ela',
      'Sur',
      'Zara',
      'Jemini',
      'Salmana',
      'Joachin',
      'Mambre',
      'Cenez',
      'Her',
      'Jazer',
      'Dabir',
      'Zebee',
      'Baana',
      'Siba',
      'Cedron',
      'Chusai',
      'Hanani',
      'Rasin',
      'Samma',
      'Zambri',
      'Salmanasar',
      'Galgal',
      'Eleazar',
      'Segor',
      'Melchisedech',
      'Theman',
      'Gessen',
      'Elisabeth',
      'Eliel',
      'Ammiud',
      'Dathan',
      'Abiron',
      'Agag',
      'Cariath',
      'Ennom',
      'Ziph',
      'Jesse',
      'Thabor',
      'Elioënai',
      'Jeroham',
      'Eliu',
      'Naas',
      'Machmas',
      'Sanaballat',
      'Aroër',
      'Cariathiarim',
      'Masphath',
      'Elcana',
      'Phinees',
      'Baruch',
      'Ismahel',
      'Joab',
      'Ammon',
      'Achab',
      'Josaphat',
      'Absalom',
      'Philisthiim',
    ]) {
      expect(latinReadings(name).any((r) => r.lemma == name && r.features.isEmpty), isTrue);
    }
    expect(
      latinReadings('Manasse').any((r) => r.lemma == 'Manasses' && r.features.isEmpty),
      isTrue,
    );
    final judah = latinReadings('Iudae').where((r) => r.pos == 'name');
    expect(judah.map((r) => r.lemma), containsAll(['Juda', 'Judas']));
    expect(
      judah.map((r) => r.features),
      containsAll(['Case=Gen|Number=Sing', 'Case=Dat|Number=Sing']),
    );
    expect(latinReadings('Jonathan').map((r) => r.lemma), containsAll(['Jonathan', 'Jonathas']));
    expect(latinReadings('Joabem').where((r) => r.pos == 'name'), isEmpty);
    expect(latinReadings('Caesarem').any((r) => r.lemma == 'Cæsarea'), isFalse);
    expect(latinReadings('Elioenai').any((r) => r.lemma == 'Elioënai'), isTrue);
  });

  test('attested names and peoples respect case, number and spelling', () {
    for (final (word, lemma, features) in [
      ('Pherezaeum', 'Pherezæus', 'Case=Acc|Number=Sing'),
      ('Pherezæos', 'Pherezæus', 'Case=Acc|Number=Plur'),
      ('Caesaream', 'Cæsarea', 'Case=Acc|Number=Sing'),
      ('Cæsareæ', 'Cæsarea', 'Case=Gen|Number=Sing'),
      ('Sidonem', 'Sidon', 'Case=Acc|Number=Sing'),
      ('Sidoni', 'Sidon', 'Case=Dat|Number=Sing'),
      ('Sidoniorum', 'Sidonius', 'Case=Gen|Number=Plur'),
      ('Martha', 'Martha', 'Case=Voc|Number=Sing'),
      ('Martham', 'Martha', 'Case=Acc|Number=Sing'),
      ('Zebedæi', 'Zebedæus', 'Case=Gen|Number=Sing'),
      ('Oniam', 'Onias', 'Case=Acc|Number=Sing'),
      ('Ptolemaidam', 'Ptolemaida', 'Case=Acc|Number=Sing'),
      ('Ptolemaidis', 'Ptolemaida', 'Case=Gen|Number=Sing'),
      ('Ptolemaide', 'Ptolemaida', 'Case=Abl|Number=Sing'),
      ('Ptolemaidæ', 'Ptolemaida', 'Case=Loc|Number=Sing'),
      ('Bacchides', 'Bacchides', 'Case=Nom|Number=Sing'),
      ('Bacchidem', 'Bacchides', 'Case=Acc|Number=Sing'),
      ('Bacchidi', 'Bacchides', 'Case=Dat|Number=Sing'),
      ('Alcimus', 'Alcimus', 'Case=Nom|Number=Sing'),
      ('Alcimum', 'Alcimus', 'Case=Acc|Number=Sing'),
      ('Ziphæi', 'Ziphæus', 'Case=Nom|Number=Plur'),
      ('Themanitem', 'Themanites', 'Case=Acc|Number=Sing'),
      ('Romeliae', 'Romelias', 'Case=Gen|Number=Sing'),
      ('Athalia', 'Athalia', 'Case=Nom|Number=Sing'),
      ('Athaliæ', 'Athalia', 'Case=Gen|Number=Sing'),
      ('Nehemias', 'Nehemias', 'Case=Nom|Number=Sing'),
      ('Nehemiæ', 'Nehemias', 'Case=Gen|Number=Sing'),
      ('Nehemia', 'Nehemias', 'Case=Abl|Number=Sing'),
      ('Cedronem', 'Cedron', 'Case=Acc|Number=Sing'),
      ('Galgalis', 'Galgala', 'Case=Abl|Number=Plur'),
      ('Eleazari', 'Eleazarus', 'Case=Gen|Number=Sing'),
      ('Eleazarum', 'Eleazarus', 'Case=Acc|Number=Sing'),
      ('Nathinæi', 'Nathinæi', 'Case=Nom|Number=Plur'),
      ('Nathinaeis', 'Nathinæi', 'Case=Abl|Number=Plur'),
      ('Nathinæos', 'Nathinæi', 'Case=Acc|Number=Plur'),
      ('Nathinæorum', 'Nathinæi', 'Case=Gen|Number=Plur'),
      ('Philisthaeos', 'Philisthæus', 'Case=Acc|Number=Plur'),
      ('Medorum', 'Medus', 'Case=Gen|Number=Plur'),
      ('Chananæum', 'Chananæus', 'Case=Acc|Number=Sing'),
      ('Euphraten', 'Euphrates', 'Case=Acc|Number=Sing'),
      ('Helciæ', 'Helcias', 'Case=Gen|Number=Sing'),
      ('Godoliam', 'Godolias', 'Case=Acc|Number=Sing'),
      ('Jacobum', 'Jacobus', 'Case=Acc|Number=Sing'),
      ('Joppen', 'Joppe', 'Case=Acc|Number=Sing'),
      ('Nicanoris', 'Nicanor', 'Case=Gen|Number=Sing'),
      ('Sodomorum', 'Sodoma', 'Case=Gen|Number=Plur'),
      ('Moabitarum', 'Moabita', 'Case=Gen|Number=Plur'),
      ('Jeremiam', 'Jeremias', 'Case=Acc|Number=Sing'),
      ('Ioannem', 'Joannes', 'Case=Acc|Number=Sing'),
      ('Israëli', 'Israël', 'Case=Dat|Number=Sing'),
      ('Herodis', 'Herodes', 'Case=Gen|Number=Sing'),
      ('Mardochaeum', 'Mardochæus', 'Case=Acc|Number=Sing'),
      ('Demetrii', 'Demetrius', 'Case=Gen|Number=Sing'),
      ('Eliseus', 'Eliseus', 'Case=Nom|Number=Sing'),
      ('Antiochum', 'Antiochus', 'Case=Acc|Number=Sing'),
      ('Simonis', 'Simon', 'Case=Gen|Number=Sing'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features == features),
        isTrue,
        reason: word,
      );
    }
  });

  test('oblique forms keep all plausible singular cases', () {
    for (final (word, lemma, cases) in [
      ('Zebedaeo', 'Zebedæus', ['Dat', 'Abl']),
      ('Oniæ', 'Onias', ['Gen', 'Dat']),
      ('Magdalene', 'Magdalena', ['Nom', 'Dat']),
      ('Eleazaro', 'Eleazarus', ['Dat', 'Abl']),
      ('Libano', 'Libanus', ['Dat', 'Abl']),
      ('Jojadæ', 'Jojada', ['Gen', 'Dat']),
      ('Sarviae', 'Sarvia', ['Gen', 'Dat']),
    ]) {
      final names = latinReadings(word).where((r) => r.lemma == lemma);
      expect(
        names.map((r) => r.features),
        unorderedEquals(cases.map((c) => 'Case=$c|Number=Sing')),
        reason: word,
      );
    }
  });
}
