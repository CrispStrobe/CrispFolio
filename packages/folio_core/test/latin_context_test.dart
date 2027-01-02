import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  setUpAll(ensureLatinMorphologyLoaded);

  test('unannotated Latin syntax uses passage-local estimates and absolute heads', () {
    final b =
        PackBuilder(
            PackInfo(
              id: 'sample',
              title: 'Sample',
              language: 'la',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'test',
              source: 'test',
            ),
          )
          ..passage('1')
          ..token('Deus', after: '. ')
          ..passage('2')
          ..token('Deus', after: ' ')
          ..token('creavit', after: '.');
    final pack = Pack.open(b.build());
    expect(inlineSyntax(pack, 0), '');
    expect(inlineSyntax(pack, 2), '~root');
    expect(inlineSyntax(pack, 1), '~nsubj → creavit');
    expect(inlineHead(pack, 1), 2);
    expect(pack.hasLayer('relation'), isFalse);
  });

  test('coordination distinguishes an object from a competing subject within one passage', () {
    final b = PackBuilder(
      PackInfo(
        id: 'test',
        title: 'test',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'test',
      ),
    )..passage('1');
    for (final word in ['Deus', 'creavit', 'caelum', 'et', 'terram']) {
      b.token(word, after: ' ');
    }
    b
      ..passage('2')
      ..token('caelum', after: '. ')
      ..token('et', after: ' ')
      ..token('terram', after: '.');
    final pack = Pack.open(b.build());
    expect(inlineForm(pack, 2), contains('acc.n.sg'));
    expect(inlineSyntax(pack, 0), '~nsubj → creavit');
    expect(inlineSyntax(pack, 2), '~obj → creavit');
    expect(inlineSyntax(pack, 4), '~conj → caelum');
    expect(inlineForm(pack, 5), contains('nom.n.sg'));
  });

  test('address, prepositions and place cues preserve other name readings', () {
    for (final (text, word, expected) in [
      ('Vade, Satana', 'Satana', 'Voc'),
      ('vade retro me Satana', 'Satana', 'Voc'),
      ('Vade post me Satana', 'Satana', 'Voc'),
      ('Satana scandalum es mihi', 'Satana', 'Voc'),
      ('tentabatur a Satana', 'Satana', 'Abl'),
      ('Vade. Satana', 'Satana', 'Abl'),
      ('ab Antiochia', 'Antiochia', 'Abl'),
      ('in oppido Antiochia', 'Antiochia', 'Abl'),
      ('erat Antiochiæ', 'Antiochiæ', 'Loc'),
      ('demorabantur Antiochiae', 'Antiochiae', 'Loc'),
      ('incolae Antiochiae', 'Antiochiae', 'Gen'),
      ('Antiochia', 'Antiochia', 'Nom'),
    ]) {
      final b = PackBuilder(
        PackInfo(
          id: 'sample',
          title: 'Sample',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'test',
          source: 'test',
        ),
      )..passage('1');
      final tokens = text.split(' ');
      for (final token in tokens) {
        final bare = token.replaceAll(RegExp('[.,]'), '');
        b.token(bare, after: '${token.substring(bare.length)} ');
      }
      final readings = latinReadingsAt(Pack.open(b.build()), tokens.indexOf(word));
      expect(readings, unorderedEquals(latinReadings(word)), reason: text);
      expect(
        readings.first.features,
        'Case=$expected|Number=Sing|Gender=${word == 'Satana' ? 'Masc' : 'Fem'}',
        reason: text,
      );
    }
  });

  test('Hebrew letters require matching stanza, spelling and position', () {
    List<LatinReading> lookup(String ref, String phrase) {
      final b = PackBuilder(
        PackInfo(
          id: 'sample',
          title: 'Sample',
          language: 'la',
          references: 'bible',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'test',
          source: 'test',
        ),
      )..passage(ref);
      final words = phrase.split(' ');
      for (final word in words) {
        b.token(word, after: ' ');
      }
      return latinReadingsAt(Pack.open(b.build()), words.length - 1);
    }

    for (final (ref, phrase, glyph) in [
      ('PSA.118.1', 'Alleluja Aleph', 'א'),
      ('LAM.1.1', 'dixit Aleph', 'א'),
      ('PSA.118.41', 'Vau', 'ו'),
      ('PSA.118.73', 'Jod', 'י'),
      ('LAM.1.16', 'Ain', 'ע'),
      ('LAM.2.16', 'Phe', 'פ'),
      ('LAM.3.51', 'Ain', 'ע'),
      ('LAM.4.22', 'Thau', 'ת'),
      ('PSA.118.153', 'Res', 'ר'),
      ('LAM.3.40', 'Nun', 'נ'),
    ]) {
      final readings = lookup(ref, phrase);
      final word = phrase.split(' ').last;
      expect(readings.single.pos, 'letter', reason: ref);
      expect(latinWordHints(word, 'de', readings).single.gloss, 'hebräischer Buchstabe $glyph');
      expect(latinSenseForReading(word, readings.single, 'fr'), 'lettre hébraïque $glyph');
    }
    for (final (ref, phrase) in [
      ('LAM.3.43', 'Nun'),
      ('PSA.118.105', 'filius Nun'),
      ('JOS.1.1', 'filius Nun'),
    ]) {
      expect(latinWordHints('Nun', 'en', lookup(ref, phrase)).single.gloss, 'Nun, a personal name');
    }
    expect(lookup('PSA.118.152', 'Res'), latinReadings('Res'));
    for (final word in ['Emath', 'Esther', 'Merari', 'Helciæ']) {
      expect(latinNameHints(latinReadings(word), 'en'), isNotEmpty, reason: word);
    }
  });

  test('neuter plural case follows local government and agreement without dropping forms', () {
    List<LatinReading> lookup(String phrase, {int? pause, int? split}) {
      final b = PackBuilder(
        PackInfo(
          id: 'sample',
          title: 'Sample',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'test',
          source: 'test',
        ),
      )..passage('1');
      final words = phrase.split(' ');
      for (final (i, word) in words.indexed) {
        if (i == split) b.passage('2');
        b.token(word, after: i == pause ? '. ' : ' ');
      }
      final result = latinReadingsAt(Pack.open(b.build()), words.indexOf('verba'));
      expect(result, unorderedEquals(latinReadings('verba')));
      return result;
    }

    for (final phrase in [
      'per verba',
      'ultra verba',
      'per verba longa et clara fabricentur',
      'praecepi verba nunc iam ibi fabricentur',
      'per magna verba',
      'verba dedit',
      'video verba',
      'verba dicimus',
      'verba dicere',
      'verba dixisse',
      'regentem verba',
    ]) {
      expect(lookup(phrase).first.features, 'Case=Acc|Number=Plur|Gender=Neut', reason: phrase);
    }
    for (final phrase in [
      'verba sunt',
      'non essent ultra verba',
      'praecepi verba ternis alta pedibus fabricentur',
      'effluere verba altiora ipis areis esse debebunt',
      'verba videntur',
      'verba manent',
      'verba vident',
      'verba videre',
      'in verba',
      'dedit verba manent',
      'dedit verba quid possint',
      'verba subire volunt',
      'possint superare verba',
      'verba resurgentis imperii',
      'exeant emissa nunc verba librabo',
    ]) {
      expect(lookup(phrase).first.features, startsWith('Case=Nom'), reason: phrase);
    }
    for (final i in [0, 1]) {
      expect(lookup('per magna verba', pause: i), latinReadings('verba'));
      expect(lookup('per magna verba', split: i + 1), latinReadings('verba'));
    }
    expect(lookup('verba dedit', pause: 0), latinReadings('verba'));
    expect(lookup('verba dedit', split: 1), latinReadings('verba'));
    expect(lookup('dedit verba quid possint', pause: 1).first.features, startsWith('Case=Acc'));
    expect(lookup('dedit verba quid possint', split: 2).first.features, startsWith('Case=Acc'));
    const delayed = 'praecepi verba ternis alta pedibus fabricentur';
    for (final i in [1, 2, 3, 4]) {
      expect(lookup(delayed, pause: i).first.features, startsWith('Case=Acc'));
      expect(lookup(delayed, split: i + 1).first.features, startsWith('Case=Acc'));
    }
    final corrected = rankLatinReadings(lookup('video verba'), [
      {'text': 'verba', 'pos': 'NOUN', 'dep': 'nsubj'},
    ], 0);
    expect(corrected.first.features, startsWith('Case=Nom'));
  });

  test('creatura keeps the participle while ranking noun case within a phrase', () {
    List<LatinReading> lookup(
      String previous,
      String word, {
      String gap = ' ',
      bool split = false,
    }) {
      final b =
          PackBuilder(
              PackInfo(
                id: 'sample',
                title: 'Sample',
                language: 'la',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'test',
                source: 'test',
              ),
            )
            ..passage('1')
            ..token(previous, after: gap);
      if (split) b.passage('2');
      b.token(word);
      return latinReadingsAt(Pack.open(b.build()), 1);
    }

    for (final (before, word, features) in [
      ('omnes', 'creaturæ', 'Case=Nom|Number=Plur'),
      ('omni', 'creaturae', 'Case=Dat|Number=Sing'),
      ('principium', 'creaturæ', 'Case=Gen|Number=Sing'),
      ('a', 'creatura', 'Case=Abl|Number=Sing'),
      ('omnis', 'creatura', 'Case=Nom|Number=Sing'),
      ('omnem', 'creaturam', 'Case=Acc|Number=Sing'),
    ]) {
      final readings = lookup(before, word);
      expect(readings, unorderedEquals(latinReadings(word)));
      expect(readings.first.lemma, 'creatura');
      expect(readings.first.features, startsWith(features));
      expect(latinWordHints(word, 'fr', readings).map((h) => h.article), ['013163', '013203']);
      expect(latinWordHints(word, 'de', readings, lemma: 'creo').single.lemma, 'creo');
      final model = rankLatinReadings(readings, [
        {'text': word, 'pos': 'VERB'},
      ], 0);
      expect(model.first.lemma, 'creo');
      expect(model.first.features, contains('Tense=Fut'));
    }
    expect(lookup('omni', 'creaturae', split: true).first.features, startsWith('Case=Gen'));
    expect(lookup('omni', 'creaturae', gap: ', ').first.features, startsWith('Case=Gen'));
    expect(lookup('et', 'creatur').first.lemma, 'creo');
    expect(latinWordHints('Creator', 'de', latinReadings('Creator')).first.article, '013161');
  });

  test('Sirach distinguishes incense from Lebanon within the same passage', () {
    List<LatinReading> lookup(String phrase, {int? split, String gap = ' '}) {
      final builder = PackBuilder(
        PackInfo(
          id: 'sample',
          title: 'Sample',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'none',
          source: 'none',
          references: 'bible',
        ),
      )..passage('SIR.24.21');
      for (final (i, word) in phrase.split(' ').indexed) {
        if (i == split) builder.passage('SIR.24.22');
        builder.token(word, after: i == 1 ? gap : ' ');
      }
      return latinReadingsAt(Pack.open(builder.build()), 1);
    }

    const example = 'quasi Libanus non incisus';
    final original = latinReadings('Libanus');
    expect(original.first.pos, 'name');
    for (final phrase in [example, 'Quasi Libanus odorem suavitatis']) {
      final readings = lookup(phrase);
      expect(readings, unorderedEquals(original));
      expect(readings.first.pos, 'noun');
      expect(latinWordHints('Libanus', 'de', readings).map((h) => h.article), ['029085', '029084']);
      expect(
        rankLatinReadings(readings, [
          {'text': 'Libanus', 'pos': 'ADJ', 'dep': 'amod'},
        ], 0),
        same(readings),
      );
    }
    for (final split in [1, 2, 3]) {
      expect(lookup(example, split: split), original);
    }
    expect(lookup(example, gap: ', '), original);
    expect(lookup('quasi Libanus non'), original);
    expect(lookup('et Libanus odorem suavitatis'), original);
    final afterDe = rankLatinReadings(latinReadings('Libano'), [
      {'text': 'de', 'pos': 'ADP', 'dep': 'case', 'head': 1},
      {'text': 'Libano', 'pos': 'NOUN', 'dep': 'obl', 'head': 1},
    ], 1);
    expect(afterDe.first.lemma, 'Libanus');
    expect(afterDe.first.features, contains('Case=Abl'));
    expect(latinWordHints('Libano', 'fr', afterDe, pos: 'noun').single.gloss, 'encens');
    expect(latinWordHints('Libano', 'en', afterDe, pos: 'name').single.article, '029084');
  });

  test('agreement and family cues rank the phrase without removing candidates', () {
    List<LatinReading> pair(String a, String b, int token, {String gap = ' '}) {
      final builder =
          PackBuilder(
              PackInfo(
                id: 'sample',
                title: 'Sample',
                language: 'la',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'none',
                source: 'none',
                references: 'bible',
              ),
            )
            ..passage('EXO.2.11')
            ..token(a, after: gap)
            ..token(b);
      final result = latinReadingsAt(Pack.open(builder.build()), token);
      expect(result, unorderedEquals(latinReadings(token == 0 ? a : b)));
      return result;
    }

    expect(pair('virum', 'ægyptium', 1).first.pos, 'adj');
    expect(pair('virum', 'ægyptium', 1, gap: '. ').first.pos, 'noun');
    expect(pair('virum', 'Ægyptiorum', 1).first.pos, 'noun');
    expect(pair('tribu', 'levi', 1).first.pos, 'name');
    expect(pair('Levi', 'motu', 0).first.features, contains('Case=Abl'));
    expect(pair('Levi', 'motu', 0, gap: ', ').first.pos, 'name');
  });

  test('sailing and direct address distinguish maria within a passage', () {
    List<LatinReading> lookup(String phrase, {int? split, int? pause, String gap = '. '}) {
      final b = PackBuilder(
        PackInfo(
          id: 'sample',
          title: 'Sample',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'test',
          source: 'test',
        ),
      )..passage('1');
      final words = phrase.split(' ');
      for (final (i, word) in words.indexed) {
        if (i == split) b.passage('2');
        b.token(word, after: i == pause ? gap : ' ');
      }
      final i = words.indexWhere((w) => w.toLowerCase() == 'maria');
      final readings = latinReadingsAt(Pack.open(b.build()), i);
      expect(readings, unorderedEquals(latinReadings(words[i])));
      return readings;
    }

    for (final phrase in [
      'eius maria navigatis',
      'Maria nauigamus',
      'nautæ et qui maria operantur',
    ]) {
      final first = lookup(phrase).first;
      expect(first.lemma, 'mare', reason: phrase);
      expect(first.features, 'Case=Acc|Number=Plur|Gender=Neut');
    }
    expect(lookup('vasta maria').first.lemma, 'mare');
    for (final phrase in [
      'Maria navigat',
      'Maria navigans',
      'qui maria operantur',
      'Maria et nautae navigant',
      'Martha et Maria navigant',
    ]) {
      expect(lookup(phrase).first.lemma, 'Maria', reason: phrase);
    }
    const sailors = 'nautae et qui maria operantur';
    for (var i = 1; i < 5; i++) {
      expect(lookup(sailors, split: i).first.lemma, 'Maria');
      expect(lookup(sailors, pause: i - 1).first.lemma, 'Maria');
    }
    expect(lookup('Maria navigatis', pause: 0, gap: ', ').first.lemma, 'Maria');
    for (final phrase in ['cum Maria', 'ex maria virgine', 'de virgine Maria', 'et Maria matre']) {
      expect(lookup(phrase).first.features, 'Case=Abl|Number=Sing|Gender=Fem');
    }
    expect(
      lookup('ne timeas Maria', pause: 1, gap: ', ').first.features,
      'Case=Voc|Number=Sing|Gender=Fem',
    );
    expect(lookup('ne timeas Maria', pause: 1).first.features, 'Case=Nom|Number=Sing|Gender=Fem');
    expect(lookup('cum Maria', split: 1).first.features, 'Case=Nom|Number=Sing|Gender=Fem');
    for (final word in ['Mariæ', 'Mariam']) {
      expect(latinReadings(word).first.features, contains('Gender=Fem'));
    }
  });

  test('edition vocabulary can support seas while local name cues take priority', () {
    const marine = 'mare maris pelagus fretum';
    List<LatinReading> lookup(String phrase, {String vocabulary = marine, bool comma = false}) {
      final b = PackBuilder(
        PackInfo(
          id: 'sample',
          title: 'Sample',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'test',
          source: 'test',
        ),
      )..passage('1');
      final tokens = phrase.split(' ');
      for (final token in tokens) {
        b.token(token, after: comma && token == 'maria' ? ', ' : ' ');
      }
      b.passage('2');
      for (final token in vocabulary.split(' ')) {
        b.token(token, after: ' ');
      }
      final i = tokens.indexWhere((s) => s.toLowerCase() == 'maria');
      final pack = Pack.open(b.build());
      final readings = latinReadingsAt(pack, i);
      expect(readings, unorderedEquals(latinReadings(tokens[i])));
      expect(latinReadingsAt(pack, i), readings);
      return readings;
    }

    for (final phrase in [
      'rates et maria malunt',
      'puppe fixa maria superavit',
      'maria texerunt',
    ]) {
      final sea = lookup(phrase);
      expect(sea.first.lemma, 'mare', reason: phrase);
      expect(
        rankLatinReadings(sea, [
          {'text': 'maria', 'pos': 'PROPN', 'dep': 'nsubj'},
        ], 0),
        same(sea),
      );
    }
    for (final other in [
      'mare maris pelagus',
      'mare pelagus fretum',
      '$marine Mariæ',
      '$marine mariam',
    ]) {
      expect(lookup('maria', vocabulary: other).first.lemma, 'Maria');
    }
    for (final phrase in [
      'Maria',
      'maria navigat',
      'maria dixit',
      'maria magdalene',
      'sancta maria',
      'martha et maria',
      'maria et martha',
      'maria et fratres eius',
      'cum maria',
      'ave maria',
    ]) {
      expect(lookup(phrase).first.lemma, 'Maria', reason: phrase);
    }
    expect(
      lookup('per maria', vocabulary: 'terra').first.features,
      startsWith('Case=Acc|Number=Plur'),
    );
    expect(lookup('tot maria', vocabulary: 'terra').first.lemma, 'mare');
    expect(lookup('maria et martha', comma: true).first.lemma, 'Maria');
    expect(lookup('maria et flumina', comma: true).first.lemma, 'mare');
  });

  test('a coordinated plural can identify seas across one comma', () {
    List<LatinReading> ranked(String continuation, {String after = ', ', int? split}) {
      final builder =
          PackBuilder(
              PackInfo(
                id: 'sample',
                title: 'Sample',
                language: 'la',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'none',
                source: 'none',
                references: 'bible',
              ),
            )
            ..passage('NEH.9.6')
            ..token('maria', after: after);
      for (final (i, word) in continuation.split(' ').indexed) {
        if (split == i) builder.passage('NEH.9.7');
        builder.token(word, after: ' ');
      }
      final result = latinReadingsAt(Pack.open(builder.build()), 0);
      expect(result, unorderedEquals(latinReadings('maria')));
      return result;
    }

    const list = 'et omnia quæ in eis sunt';
    for (final continuation in [list, 'atque universa quae in illis erant', 'et flumina']) {
      final seas = ranked(continuation);
      expect(seas.first.lemma, 'mare');
      expect(
        rankLatinReadings(seas, [
          {'text': 'maria', 'pos': 'PROPN', 'dep': 'nsubj', 'head': 0},
        ], 0),
        same(seas),
      );
      expect(
        seas.where((r) => r.lemma == 'mare').map((r) => r.features),
        containsAll(['Case=Acc|Number=Plur|Gender=Neut', 'Case=Nom|Number=Plur|Gender=Neut']),
      );
    }
    for (final continuation in [
      'et Aaron',
      'et fratres ejus',
      'et sepulta',
      'et omnia quae in ea sunt',
      'et omnia quae in',
    ]) {
      expect(ranked(continuation), latinReadings('maria'), reason: continuation);
    }
    for (var split = 0; split < 5; split++) {
      expect(ranked(list, split: split), latinReadings('maria'));
    }
    expect(ranked(list, after: '. '), latinReadings('maria'));
  });

  test('Maria can mean seas even when capitalized, and evidence stays in the phrase', () {
    final builder =
        PackBuilder(
            PackInfo(
              id: 'sample',
              title: 'Sample',
              language: 'la',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'none',
              source: 'none',
              references: 'bible',
            ),
          )
          ..passage('GEN.1.10')
          ..token('aquarum', after: ' ')
          ..token('appellavit', after: ' ')
          ..token('Maria', after: '. ')
          ..token('inter', after: '. ')
          ..token('Maria', after: ' ')
          ..token('Magdalene', after: '. ')
          ..token('super', after: ' ')
          ..passage('GEN.1.11')
          ..token('maria', after: '. ')
          ..token('maria', after: ' ')
          ..token('et', after: ' ')
          ..token('flumina');
    final pack = Pack.open(builder.build());
    final sea = latinReadingsAt(pack, 2);
    expect(sea, unorderedEquals(latinReadings('Maria')));
    expect(sea.first.lemma, 'mare');
    expect(sea.first.features, 'Case=Acc|Number=Plur|Gender=Neut');
    expect(latinWordHints('Maria', 'en', sea).map((h) => h.gloss), ['seas', 'Mary or Miriam']);
    expect(latinReadingsAt(pack, 4), latinReadings('Maria'));
    expect(latinReadingsAt(pack, 7), latinReadings('maria'));
    expect(latinReadingsAt(pack, 8).first.lemma, 'mare');
  });

  test('an attached conjunction ranks a competing mood without dropping readings', () {
    List<LatinReading> ranked(
      String word,
      List<String> markers, {
      String pos = 'SCONJ',
      bool attached = true,
    }) {
      final tokens = [
        for (final (i, m) in markers.indexed)
          {
            'text': m,
            'pos': i == 0 ? pos : 'PART',
            'dep': 'other',
            'head': attached ? markers.length : 0,
          },
        {'text': word, 'pos': 'VERB', 'dep': 'root', 'head': markers.length},
      ];
      final original = latinReadings(word);
      final result = rankLatinReadings(original, tokens, markers.length);
      expect(result, unorderedEquals(original));
      return result;
    }

    for (final conjunction in ['si', 'nisi', 'Cum']) {
      final candidate = ranked('vellet', [conjunction]).first;
      expect(candidate.lemma, 'volo');
      expect(candidate.features, contains('Tense=Imp|Mood=Sub'));
    }
    final flight = ranked('volent', ['ne']).first;
    expect(latinSenseForReading('volent', flight, 'en'), 'volāre · fly');
    for (final suffix in ['c', 'que']) {
      expect(ranked('volent', ['ne', suffix]), latinReadings('volent'));
    }
    expect(ranked('vellet', ['cum'], pos: 'ADP'), latinReadings('vellet'));
    expect(ranked('volent', ['ne'], attached: false), latinReadings('volent'));
    expect(ranked('volent', ['si']), latinReadings('volent'));
  });

  test('vis needs an infinitive governor to override a predicted subject noun', () {
    LatinReading first(String governor) => rankLatinReadings(latinReadings('vis'), [
      {'text': 'vis', 'pos': 'NOUN', 'dep': 'nsubj', 'head': 1},
      {'text': governor, 'pos': 'VERB', 'dep': 'root', 'head': 1},
    ], 0).first;
    expect(first('progredi').lemma, 'volo');
    expect(first('accessit').lemma, 'vis');
    expect(first('ignotumxyz').lemma, 'vis');
  });

  test('a second-person passive cannot take the noun vis as its subject', () {
    for (final word in ['procurare', 'conflare']) {
      final tokens = [
        {'text': word, 'pos': 'VERB', 'dep': 'root', 'head': 0},
        {'text': 'vis', 'pos': 'NOUN', 'dep': 'nsubj', 'head': 0},
      ];
      List<LatinReading> ranked(int i) {
        final readings = latinReadings(tokens[i]['text'] as String);
        final result = rankLatinReadings(readings, tokens, i);
        expect(result, unorderedEquals(readings));
        return result;
      }

      expect(ranked(0).first.features, contains('VerbForm=Inf'));
      expect(ranked(1).first.lemma, 'volo');
      tokens.add({'text': 'magna', 'pos': 'ADJ', 'dep': 'amod', 'head': 1});
      expect(ranked(1).first.lemma, 'vis');
      expect(ranked(0).first, latinReadings(word).first);
    }
  });

  test('question enclitic supports a second-person predicate only with question evidence', () {
    LatinReading first(String word, String punctuation, {bool modified = false}) {
      final original = latinReadings(word);
      final ranked = rankLatinReadings(original, [
        {'text': word, 'pos': 'NOUN', 'dep': 'root', 'head': 0},
        if (modified) {'text': 'novae', 'pos': 'ADJ', 'dep': 'amod', 'head': 0},
        {'text': punctuation, 'pos': 'PUNCT', 'dep': 'punct', 'head': 0},
      ], 0);
      expect(ranked, unorderedEquals(original));
      return ranked.first;
    }

    expect(first('Legesne', '?').lemma, 'lego');
    expect(first('Legesne', '.').lemma, 'lex');
    expect(first('Leges', '?').lemma, 'lex');
    expect(first('Legesne', '?', modified: true).lemma, 'lex');
  });

  test('Magdalene agrees with Maria or Mariæ without discarding other readings', () {
    final builder =
        PackBuilder(
            PackInfo(
              id: 'sample',
              title: 'Sample',
              language: 'la',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'none',
              source: 'none',
              references: 'bible',
            ),
          )
          ..passage('MRK.16.9')
          ..token('Mariæ', after: ' ')
          ..token('Magdalene', after: '. ')
          ..token('Maria', after: ' ')
          ..token('Magdalene', after: '. ')
          ..token('Mariæ', after: '. ')
          ..token('Magdalene');
    final pack = Pack.open(builder.build());
    expect(latinReadingsAt(pack, 1).map((r) => r.features), [
      'Case=Dat|Number=Sing',
      'Case=Nom|Number=Sing',
    ]);
    expect(latinReadingsAt(pack, 3).first.features, 'Case=Nom|Number=Sing');
    expect(latinReadingsAt(pack, 5), latinReadings('Magdalene'));
  });

  test('Setim uses the local phrase and never crosses punctuation or a verse break', () {
    final builder =
        PackBuilder(
            PackInfo(
              id: 'sample',
              title: 'Sample',
              language: 'la',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'none',
              source: 'none',
              references: 'bible',
            ),
          )
          ..passage('EXO.25.5')
          ..token('ligna', after: ' ')
          ..token('Setim', after: ', ')
          ..token('de', after: ' ')
          ..token('Setim', after: ', ')
          ..token('lignis', after: '. ')
          ..token('Setim', after: ' ')
          ..token('de', after: ' ')
          ..passage('EXO.25.6')
          ..token('Setim');
    final pack = Pack.open(builder.build());
    expect(latinReadingsAt(pack, 1).single.pos, 'noun');
    expect(latinReadingsAt(pack, 3).single.pos, 'name');
    for (final t in [5, 7]) {
      expect(latinReadingsAt(pack, t).map((r) => r.pos), unorderedEquals(['noun', 'name']));
    }
    expect(latinWordHints('Setim', 'de', latinReadingsAt(pack, 1)).single.gloss, 'Akazienholz');
    expect(
      latinWordHints('Setim', 'en', latinReadingsAt(pack, 3)).single.gloss,
      'Shittim, a place',
    );
    expect(latinWordHints('setim', 'fr', latinReadings('setim')), hasLength(2));
  });

  test('measures keep a bare case when spelling gives no distinction', () {
    for (final word in ['ephi', 'hin', 'gomor']) {
      final reading = latinReadings(word).single;
      expect(reading.pos, 'noun');
      expect(reading.features, isEmpty);
      expect(latinWordHints(word, 'en', [reading]).single.gloss, isNotEmpty);
    }
    final readings = latinReadings('batos');
    expect(
      latinWordHints('batos', 'en', readings).map((h) => h.gloss),
      unorderedEquals(['bath, a liquid measure', 'bramble']),
    );
    expect(
      latinWordHints('batos', 'en', readings, morphology: 'Gender=Fem').single.gloss,
      'bramble',
    );
    final genders = latinReadings('batos').where((r) => r.lemma == 'batus').map((r) => r.features);
    expect(genders, contains('Case=Acc|Number=Plur|Gender=Masc'));
    expect(genders, contains('Case=Acc|Number=Plur|Gender=Fem'));
  });

  test('dependent adjective agrees in one case, gender and number bundle', () {
    final readings = latinReadings('populus');
    List<LatinReading> ranked(List<String> modifiers) => rankLatinReadings(readings, [
      {'text': 'populus', 'pos': 'NOUN', 'dep': 'nsubj', 'head': 0},
      for (final text in modifiers) {'text': text, 'pos': 'ADJ', 'dep': 'amod', 'head': 0},
    ], 0);
    expect(ranked(['alta']).first.features, contains('Gender=Fem'));
    expect(ranked(['altus']).first.features, contains('Gender=Masc'));
    expect(ranked(['alta', 'altus']), readings);
    expect(ranked(['alta']), unorderedEquals(readings));
    expect(latinSenseForReading('populus', ranked(['alta']).first, 'en'), 'poplar tree');
  });

  test('an object prefers accusative without changing the lexical candidates', () {
    final words = [
      {'text': 'creavit', 'pos': 'VERB', 'dep': 'root', 'head': 0},
      {'text': 'cælum', 'pos': 'NOUN', 'dep': 'obj', 'head': 0},
    ];
    final original = latinReadings('cælum');
    final ranked = rankLatinReadings(original, words, 1);
    expect(original.first.features, contains('Case=Nom'));
    expect(ranked.first.features, contains('Case=Acc'));
    expect(ranked.first.lemma, 'caelum');
    expect(ranked, unorderedEquals(original));
  });

  test('a modifier agrees with its head and a preposition supplies case', () {
    final words = [
      {'text': 'ex', 'pos': 'ADP', 'dep': 'case', 'head': 2},
      {'text': 'bona', 'pos': 'ADJ', 'dep': 'amod', 'head': 2},
      {'text': 'terra', 'pos': 'NOUN', 'dep': 'obl', 'head': 2},
    ];
    for (final i in [1, 2]) {
      final ranked = rankLatinReadings(latinReadings(words[i]['text'] as String), words, i);
      expect(ranked.first.features, contains('Case=Abl'));
      expect(ranked.first.features, contains('Gender=Fem'));
    }
  });

  test('missing context and tied scores leave lexical order intact', () {
    final original = latinReadings('terra');
    expect(rankLatinReadings(original, [], 0), original);
    expect(
      rankLatinReadings(original, [
        {'text': 'terra', 'pos': 'X', 'dep': 'dep', 'head': 0},
      ], 0),
      original,
    );
  });

  test('tentative roles require contextual evidence and never overwrite model labels', () {
    for (final (word, pos, governor, expected) in [
      ('haec', 'DET', 'NOUN', 'det'),
      ('duo', 'NUM', 'NOUN', 'nummod'),
      ('est', 'AUX', 'ADJ', 'cop'),
      ('enim', 'PART', 'VERB', 'discourse'),
      ('cum', 'SCONJ', 'VERB', 'mark'),
      ('cum', 'ADP', 'NOUN', null),
      ('est', 'AUX', 'VERB', null),
      ('ne', 'SCONJ', 'VERB', null),
      ('quod', 'SCONJ', 'VERB', null),
      ('haec', 'DET', 'VERB', null),
    ]) {
      final tokens = [
        {'text': word, 'pos': pos, 'dep': 'other', 'head': 1},
        {'text': 'x', 'pos': governor, 'dep': 'root', 'head': 1},
      ];
      expect(latinRelationHint(tokens, 0), expected, reason: word);
      expect(tokens[0]['dep'], 'other');
      tokens[0]['dep'] = 'nmod';
      expect(latinRelationHint(tokens, 0), isNull);
      tokens[0]['dep'] = 'other';
      tokens[0]['head'] = 2;
      expect(latinRelationHint(tokens, 0), isNull);
    }
  });
}
