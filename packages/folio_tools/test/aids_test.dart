import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

import '../../folio_analysis/test/tiny.dart';
import '../../folio_translate/test/tiny_bert.dart';
import '../../folio_translate/test/tiny_roberta.dart';

PackInfo _info(String language, [String references = 'plain']) => PackInfo(
  id: 'x',
  title: 'X',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'A',
  source: 's',
  references: references,
);

void main() {
  test('dropped vowels belong to the word, closing marks do not', () {
    expect(droppedVowel('grc', 'δ', '’ '), '’');
    expect(droppedVowel('grc', 'ἀλλ', '᾽ '), '᾽');
    expect(droppedVowel('grc', 'λόγος', '’ '), '');
    expect(droppedVowel('grc', 'ἦν', '’. '), '');
    expect(droppedVowel('fr', 'L', '’'), '’');
    expect(droppedVowel('de', 'ist', '’ '), '');
    expect(droppedVowel('grc', 'δ', ' '), '');
  });

  test('each language is offered what fits it', () async {
    List<String> ids(PackInfo text, AidKind kind, [List<String> readers = const ['de', 'en']]) => [
      for (final a in aidsFor(text, readers: readers))
        if (a.kind == kind) a.id,
    ];
    final latin = _info('la-x-medieval');
    const encyclopedias = [
      'camena-pena-lobel-1571',
      'camena-giovio-1596',
      'camena-lycosthenes-parabolae-1602',
      'camena-rossi-1645',
      'camena-lonitzer-1551',
      'camena-cartari-1581',
      'camena-dupuy-1634',
      'camena-pexenfelder-juridica-1704',
      'camena-lauterbach-compendium',
      'camena-lotichius-1625',
      'camena-beze-1580',
      'camena-reusner-1719',
      'camena-junius-appendix-1606',
      'camena-kahl-appendix-1612',
      'camena-jonston-1650',
      'camena-sj-privilegia-1615',
      'camena-bartholin-1660',
      'camena-pexenfelder-apparatus-1670',
      'camena-zwinger-1724',
    ];
    expect(ids(latin, AidKind.dictionary), [
      'wikt-la-de',
      'whitaker-la',
      'lewis-short',
      'elementary-lewis',
      'elyot-1538',
      'ramminger-nlw',
      'wikt-la',
      'freedict-lat-deu',
      'freedict-lat-eng',
      'ingerslev-de',
      'georges-1843',
      'doederlein-synonymes',
      'doederlein-synonymes-fr',
      'quicherat-1892-ocr',
      'latin-wordnet',
      'camena-gesner-1749',
      'camena-nolte-1744',
      'camena-junius-1606',
      'camena-dausque-1677',
      'camena-hackspan-1664',
      'camena-kahl-1612',
      'camena-hofmann-nomenclator-1698',
      'camena-ducange-1710',
      'camena-tixier-1607',
      'camena-weinrich-1677',
      'camena-koenig-1678',
      'camena-manutius-adagia-1603',
      'camena-teissier-1686',
      'camena-alegambe-1643',
      'camena-lycosthenes-1602',
      ...encyclopedias,
      'ducange-1736-ocr',
      'forcellini-devit-ocr',
      'forcellini-1828',
    ]);
    expect(ids(latin, AidKind.dictionary, ['en']), [
      'whitaker-la',
      'lewis-short',
      'elementary-lewis',
      'elyot-1538',
      'ramminger-nlw',
      'wikt-la',
      'wikt-la-de',
      'freedict-lat-deu',
      'freedict-lat-eng',
      'ingerslev-de',
      'georges-1843',
      'doederlein-synonymes',
      'doederlein-synonymes-fr',
      'quicherat-1892-ocr',
      'latin-wordnet',
      'camena-gesner-1749',
      'camena-nolte-1744',
      'camena-junius-1606',
      'camena-dausque-1677',
      'camena-hackspan-1664',
      'camena-kahl-1612',
      'camena-hofmann-nomenclator-1698',
      'camena-ducange-1710',
      'camena-tixier-1607',
      'camena-weinrich-1677',
      'camena-koenig-1678',
      'camena-manutius-adagia-1603',
      'camena-teissier-1686',
      'camena-alegambe-1643',
      'camena-lycosthenes-1602',
      ...encyclopedias,
      'ducange-1736-ocr',
      'forcellini-devit-ocr',
      'forcellini-1828',
    ]);
    expect(ids(latin, AidKind.words), isNotEmpty);
    expect(ids(latin, AidKind.meanings), isEmpty);
    expect(ids(latin, AidKind.translation), isEmpty);
    PackInfo tractate(String name) => PackInfo(
      id: 'sefaria.bavli.$name',
      title: name,
      language: 'arc',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution: 'A',
      source: 's',
    );
    await commentariesFor(tractate('berakhot'));
    expect(ids(tractate('berakhot'), AidKind.commentary), [
      'talmud-commentaries.rashi.berakhot',
      'talmud-commentaries.tosafot.berakhot',
      for (final who in ['ramban', 'ritva', 'agadot']) 'talmud-novellae.$who.berakhot',
      for (final who in [
        'shita',
        'chokhmat-shlomo',
        'halachot',
        'penei-yehoshua',
        'gilyon-hashas',
        'eiger',
        'rashash',
      ])
        'talmud-acharonim.$who.berakhot',
    ]);
    final hebrew = _info('hbo', 'bible');
    expect(
      ids(hebrew, AidKind.dictionary),
      containsAll([
        'hebrew-strong',
        'bdb',
        'bdb-unabridged',
        'fuerst-1867-en',
        'gesenius-hebrew-en',
        'gesenius-tregelles-en',
        'gesenius-buhl-de',
        'gesenius-buhl-en',
        'wikt-he',
        'wikt-arc',
      ]),
    );
    expect(ids(hebrew, AidKind.dictionary), isNot(contains('ubs-hebrew')));
    expect(ids(hebrew, AidKind.meanings), ['ubs-hebrew']);
    expect(ids(hebrew, AidKind.meanings, ['fr', 'en']), ['ubs-hebrew-fr']);
    expect(
      ids(hebrew, AidKind.dictionary, ['fr', 'en']),
      isNot(contains(startsWith('ubs-hebrew'))),
    );
    expect(ids(_info('grc'), AidKind.dictionary, ['fr', 'en']).first, 'ubs-greek-fr');
    expect(
      ids(_info('grc'), AidKind.dictionary),
      containsAll([
        'strongs-greek',
        'pape-1864-ocr',
        'bretschneider-1840-ocr',
        'alexandre-1861-ocr',
      ]),
    );
    expect(ids(_info('grc'), AidKind.dictionary), isNot(contains('ubs-greek-fr')));
    // The Bible needs fewer words than Homer.
    expect(ids(_info('grc'), AidKind.dictionary).take(3), [
      'wikt-grc-de',
      'wikt-el-de',
      'thayer-grc',
    ]);
    expect(
      ids(_info('grc'), AidKind.dictionary, ['en']),
      containsAllInOrder(['lsj-full', 'wikt-grc', 'dodson-greek-lexicon']),
    );
    expect(ids(_info('grc', 'bible'), AidKind.dictionary, ['en']).take(4), [
      'abbott-smith',
      'tbesg',
      'lsj',
      'thayer-grc',
    ]);
    expect(ids(_info('grc', 'bible'), AidKind.dictionary, ['en']).last, 'lsj-full');
    expect(
      ids(_info('de'), AidKind.dictionary),
      containsAll([
        'wikt-de',
        'odenet',
        'gesenius-buhl-index-de',
        'freedict-deu-lat',
        'wahrmund-1870-ocr',
      ]),
    );
    expect(
      ids(_info('en'), AidKind.dictionary),
      containsAll([
        'horae-latinae',
        'freedict-eng-lat',
        'smith-hall-1871-ocr',
        'smith-hall-en-la',
        'steingass-1882-en-ar-ocr',
      ]),
    );
    expect(ids(_info('de'), AidKind.machine), contains('german-english'));
    expect(ids(_info('fa'), AidKind.dictionary), [
      'wikt-fa',
      'dehkhoda-fa-en',
      'steingass-1892-fa-ocr',
      'steingass-1892-ocr',
      'sen-1841-ocr',
      'barb-1886-ocr',
      'sen-fa-en',
      'zenker-1866-ocr',
      'vullers-1855-ocr',
      'vullers-1864-vol2-ocr',
    ]);
    expect(ids(_info('sa'), AidKind.dictionary), ['wikt-sa']);
    expect(ids(_info('enm'), AidKind.dictionary), ['wikt-enm']);
    expect(ids(_info('dum'), AidKind.dictionary), ['wikt-dum']);
    expect(
      ids(_info('el'), AidKind.dictionary),
      containsAll([
        'wikt-el',
        'wikt-el-de',
        'freedict-ell-lat',
        'freedict-ell-deu',
        'freedict-ell-eng',
      ]),
    );
    expect(
      ids(_info('tr'), AidKind.dictionary),
      containsAll(['wikt-tr', 'wikt-tr-de', 'freedict-tur-deu', 'freedict-tur-eng']),
    );
    expect(ids(_info('ota'), AidKind.dictionary), containsAll(['wikt-ota', 'redhouse-ota-en']));
    expect(ids(_info('pi'), AidKind.dictionary), ['wikt-pi']);
    expect(ids(_info('got'), AidKind.dictionary), ['wikt-got']);
    expect(ids(_info('non'), AidKind.dictionary), ['wikt-non']);
    expect(ids(_info('fro'), AidKind.dictionary), ['wikt-fro']);
    expect(ids(_info('frm'), AidKind.dictionary), ['wikt-frm']);
    expect(ids(_info('akk'), AidKind.dictionary), ['wikt-akk']);
    expect(ids(_info('sux'), AidKind.dictionary), ['wikt-sux']);
    expect(ids(_info('uga'), AidKind.dictionary), ['wikt-uga']);
    expect(ids(_info('ang'), AidKind.dictionary), ['wikt-ang']);
    expect(ids(_info('egy'), AidKind.dictionary), ['wikt-egy']);
    expect(ids(_info('peo'), AidKind.dictionary), ['wikt-peo']);
    expect(ids(_info('hit'), AidKind.dictionary), ['wikt-hit']);
    expect(ids(_info('sga'), AidKind.dictionary), ['wikt-sga']);
    expect(ids(_info('osx'), AidKind.dictionary), ['wikt-osx']);
    expect(ids(_info('cu'), AidKind.dictionary), ['wikt-cu']);
    expect(ids(_info('orv'), AidKind.dictionary), ['wikt-orv']);
    expect(ids(_info('pro'), AidKind.dictionary), ['wikt-pro']);
    expect(ids(_info('mga'), AidKind.dictionary), ['wikt-mga']);
    expect(ids(_info('wlm'), AidKind.dictionary), ['wikt-wlm']);
    expect(ids(_info('nci'), AidKind.dictionary), ['wikt-nci']);
    if (!storeBuild) {
      expect(ids(_info('ar'), AidKind.dictionary, ['en']).take(4), [
        'lane-ar',
        'qamus-ar',
        'lisan-ar',
        'arabic-chainbank',
      ]);
      expect(ids(_info('ar'), AidKind.dictionary), contains('qamus-ilc-pilot'));
      expect(ids(_info('ar'), AidKind.dictionary), contains('wahrmund-ar-de'));
      expect(ids(_info('ar'), AidKind.dictionary), contains('freedict-ara-eng'));
    }
    expect(
      ids(_info('ar'), AidKind.dictionary),
      containsAll([
        'steingass-1884-ocr',
        'kazimirski-1860-ocr',
        'freytag-1837-ocr',
        'wahrmund-1887-ar-de-ocr',
      ]),
    );
    expect(ids(_info('ar'), AidKind.points), ['vandyck', 'marks-arabic', 'marks-tashkeel']);
    // The model for modern Hebrew makes the Bible worse.
    expect(ids(_info('hbo'), AidKind.points), [
      'wlc',
      'marks-older-hebrew-rules',
      'marks-rabbinic-hebrew',
    ]);
    // The older model is no longer offered, but used where it is here alone.
    expect(markModelsFor('hbo').map((m) => m.id), [
      'marks-older-hebrew-rules',
      'marks-rabbinic-hebrew',
      'marks-older-hebrew',
    ]);
    expect(ids(_info('he'), AidKind.points), [
      'mishnah',
      'sefaria-vocalized.sefer-hachinukh',
      'marks-older-hebrew-rules',
      'marks-rabbinic-hebrew',
      'bible-commentaries.or-hachaim',
      'marks-hebrew',
    ]);
    // For Aramaic it is better without the rules.
    expect(ids(_info('arc'), AidKind.points), [
      'sefaria.yerushalmi.shabbat',
      'marks-rabbinic-hebrew',
      'marks-older-hebrew-rules',
    ]);
    expect(ids(_info('grc'), AidKind.points), ['sblgnt', 'marks-greek']);
    expect(ids(_info('la'), AidKind.points), isEmpty);
    expect(servesLanguage('grc', 'la'), isFalse);
  });

  test('the further texts for rabbinic Hebrew are those of the collections', () async {
    final [entry, second] = moreMarksFor(_info('he'));
    final source = entry.info();
    expect(entry.ticket, (await findEntry('sefaria-vocalized.sefer-hachinukh'))!.ticket);
    expect(second.ticket, (await findEntry('bible-commentaries.or-hachaim'))!.ticket);
    expect(source.licence.id, 'CC0-1.0');
    expect(second.info().licence.id, 'CC0-1.0');
    expect(entry.closedToBrowsers, isFalse);
    for (final other in ['hbo', 'arc', 'ar', 'grc', 'la']) {
      expect(moreMarksFor(_info(other)), isEmpty);
    }
    expect(moreMarksFor(source).single.ticket, second.ticket);
    PackInfo marked(String by) => PackInfo.fromJson({
      ..._info('he').toJson(),
      'notes': ['A program added the vowel points or accents: learnt from $by. Expect errors.'],
    });
    expect(isMarkedBefore(_info('he'), source), isFalse, reason: 'it has no marks');
    expect(isMarkedBefore(marked('Mishnah'), source), isTrue);
    expect(isMarkedBefore(marked('Mishnah; ${source.title}, an edition'), source), isFalse);
    expect(isMarkedBefore(marked('Mishnah and 3 more'), source), isFalse, reason: 'who knows');
  });

  test('what a model or text gains is told by what is there already', () {
    const rules = 'marks-older-hebrew-rules', model = 'marks-rabbinic-hebrew';
    final [prose, commentary] = [for (final e in moreMarksFor(_info('he'))) e.info().id];
    (int, int)? gain(String language, String id, [Set<String> here = const {}]) {
      final g = marksGain(_info(language), id, here.contains);
      return g == null ? null : (g.without, g.withIt);
    }

    expect(gain('he', rules), (69, 80));
    expect(gain('he', model, {rules}), (80, 83));
    expect(gain('he', model, {rules, prose}), (81, 83));
    expect(gain('he', rules, {model, commentary}), isNull, reason: 'no difference');
    expect(gain('he', prose, {rules, 'wlc', 'mishnah'}), (80, 81));
    expect(gain('hbo', model), (73, 78));
    expect(gain('he', commentary, {rules, model, prose}), (83, 84));
    expect(gain('arc', model, {rules, prose}), (76, 82));
    expect(gain('arc', prose), isNull);
    // What is installed does not count for itself.
    expect(gain('grc', 'marks-greek', {'marks-greek'}), (88, 98));
    expect(gain('he', 'marks-hebrew'), isNull, reason: 'not measured');
    expect(gain('la', rules), isNull);
    // Each language that has a model has a figure for one that is offered.
    for (final language in ['he', 'arc', 'hbo', 'ar', 'grc']) {
      expect(markModelsFor(language).map((m) => gain(language, m.id)).nonNulls, isNotEmpty);
    }
  });

  test('the text offered for Aramaic is that of the collection', () async {
    final entry = marksFor(_info('arc'))!;
    expect(entry.ticket, (await findEntry('sefaria.yerushalmi.shabbat'))!.ticket);
    expect(entry.info().licence.id, 'CC-BY-4.0');
    // It is learnt from for Hebrew, too, and Hebrew texts for Aramaic.
    final library = MemoryLibrary([
      for (final language in ['arc', 'hbo', 'he', 'grc'])
        Pack.open(
          (PackBuilder(
            PackInfo.fromJson({..._info(language).toJson(), 'id': language}),
          )..passage('1')).build(),
        ),
    ]);
    expect(markSources(library, 'he'), hasLength(3));
    expect(markSources(library, 'arc'), hasLength(3));
  });

  test('the analysis of another edition goes to the same words', () async {
    PackInfo info(String id, String licence, [List<String> notes = const []]) => PackInfo(
      id: id,
      title: id,
      language: 'grc',
      licence: Licence.parse(licence),
      attribution: 'By $id',
      source: 's',
      notes: notes,
    );
    final text = PackBuilder(info('tlg0059.tlg001.perseus-grc1', 'CC-BY-SA-4.0'))..passage('1');
    for (final w in ['ΣΩ', 'οὔτε', 'λέγω', 'τόνδε', 'λόγον']) {
      text.token(w);
    }
    final other = PackBuilder(info('glaux', 'CC-BY-NC-SA-4.0', ['By a program']))..passage('1');
    for (final (w, lemma, morph, head) in [
      ('οὔ', 'οὐ', '', '1'),
      ('τε', 'τε', '', '2'),
      ('λέγω', 'λέγω', 'Person=1', ''),
      ('τὸν', 'ὁ', 'Case=Acc', '4'),
      ('λόγον', 'λόγος', 'Case=Acc', '3'),
    ]) {
      other.token(w, layers: {'lemma': lemma, 'morph': morph, 'head': head});
    }
    final (:bytes, :same) = withAnalysisOf(text.build(), other.build());
    final pack = Pack.open(bytes);
    List<String> layer(String name) => [
      for (var t = 0; t < pack.tokenCount; t++) pack.layer(name)!.value(t),
    ];
    expect(same, 3);
    expect(layer('lemma'), ['', 'οὔτε', 'λέγω', '', 'λόγος']);
    // The article is another word here, so its noun hangs on what is above it.
    expect(layer('head'), ['', '2', '', '', '']);
    expect(pack.info.licence.id, 'CC-BY-NC-SA-4.0');
    expect(pack.info.attribution, contains('analysis: By glaux'));
    expect(pack.info.notes, contains('By a program'));
    expect((isAnalysisTakenOver(pack.info), isGuessed(pack.info)), (true, false));

    final edition = await analysedEdition(pack.info);
    expect(edition?.info().id, 'glaux.0059-001');
    expect(await analysedEdition(_info('grc')), isNull);
    expect(() => withAnalysisOf(other.build(), text.build()), throwsFormatException);
  });

  test('Latin with v', () {
    const words = {
      'uir': 'vir', 'uoluo': 'volvo', 'iuuenis': 'iuvenis', 'silua': 'silva', 'seruus': 'servus', //
      'nouus': 'novus', 'fluuius': 'fluvius', 'suauis': 'suavis', 'aqua': 'aqua', 'suus': 'suus',
      'februarius': 'februarius', 'diluo': 'diluo', 'mortuus': 'mortuus', 'Venus': 'Venus',
      'Uenus': 'Venus', 'deus': 'deus', 'lauinia': 'lavinia',
    };
    words.forEach((u, v) => expect(latinWithV(u), v));
  });

  test('a long text is divided where sentences begin', () {
    final text = importPlain(
      [for (var i = 0; i < 40; i++) i.isEven ? 'Arma virumque' : 'cano multa.'].join('\n\n'),
      _info('la'),
    ).pack.build();
    final parts = TextAnalysis(text, '').parts(3);
    expect(parts, [(0, 28), (28, 56), (56, 80)]);
  });

  test('edition model aliases preserve language boundaries', () {
    for (final (tag, code) in [
      ('deu-DE', 'de'),
      ('FRa', 'fr'),
      ('eng_GB', 'en'),
      ('lat', 'la'),
      ('heb', 'he'),
    ]) {
      expect(analysisFor(_info(tag)).map((m) => m.id), analysisFor(_info(code)).map((m) => m.id));
      expect(analysisFor(_info(tag)), isNotEmpty);
    }
    expect(analysisFor(_info('el')), isEmpty);
    expect(analysisFor(_info('arc')), isEmpty);
  });

  test('Hebrew is analysed by a model of another kind', () async {
    for (final language in ['he', 'hbo']) {
      expect(analysisFor(_info(language)).first.id, 'words-he');
      expect(analysisFor(_info(language)).map((m) => m.id), ['words-he', 'words-he-large']);
    }
    final text = importPlain(
      'בראשית ברא אלהים. את הארץ, ואת השמים.\n\nברא אלהים',
      _info('he'),
    ).pack.build();
    final model = await tinyBert({...tinyEncoder, ...tinyParser}, own: true);
    final work = TextAnalysis(text, 'A program');
    final last = work.run(model, 0, work.text.tokenCount).last;
    expect(last.$1, 1);
    final pack = Pack.open(work.build([last.$2!]));
    expect(isGuessed(pack.info), isTrue);
    String layer(String name, int token) => pack.layer(name)!.value(token);
    expect(layer('pos', 0), isNotEmpty);
    expect(layer('morph', 0), contains('Number=Sing'));
    expect(layer('lemma', 2), 'אלהים');
    expect(Query.parse('morph:number=sing').run(pack), isNotEmpty);
    // Words depend on words of the same sentence.
    for (final (from, to) in [(0, 3), (3, 7), (7, 9)]) {
      for (var t = from; t < to; t++) {
        final head = layer('head', t);
        if (head.isNotEmpty) expect(int.parse(head), inInclusiveRange(from, to - 1));
        final relation = layer('relation', t);
        if (relation.isNotEmpty) expect(relation == 'root', head.isEmpty);
      }
    }
  });

  group('names', () {
    late Uint8List model;
    // This model takes every word for a place.
    setUpAll(
      () async => model = await convertRoberta(
        robertaAsTorch(
          more: {
            'classifier.weight': [3, tinySize],
            'classifier.bias': [3],
          },
        ),
        labels: ['B-LOC', 'I-LOC', 'I-LOC'],
      ),
    );
    List<String> found(Uint8List text) {
      final work = TextAnalysis(text, 'A program');
      final last = work.run(model, 0, work.text.tokenCount).last;
      expect(last.$1, 1);
      final pack = Pack.open(work.build([last.$2!]));
      return [
        for (var t = 0; t < pack.tokenCount; t++)
          if (pack.layer(nameLayer)!.value(t) == 'place') pack.layer('text')!.value(t),
      ];
    }

    Uint8List plain(String text) => importPlain(text, _info('grc')).pack.build();

    test('are looked for where words have capitals', () {
      expect(nameModelFor(_info('grc'))!.id, 'names-grc');
      expect(nameModelFor(_info('la'))!.id, 'words-la');
      expect(nameModelFor(_info('he')), isNull);
      expect(found(plain('ὁ δὲ Σωκράτης ἦλθεν εἰς Ἀθήνας. ὁ δὲ λόγος ἦν.')), [
        'Σωκράτης',
        'Ἀθήνας',
      ]);
      // Without any, or with nothing else, capitals say nothing.
      expect(found(plain('ὁ λόγος ἦν.')), ['ὁ', 'λόγος', 'ἦν']);
      expect(found(plain('Ο ΛΟΓΟΣ ΗΝ.')), ['Ο', 'ΛΟΓΟΣ', 'ΗΝ']);
    });

    test('are not words that people have given a small dictionary form', () {
      final text = PackBuilder(_info('grc'))..passage('1');
      final lemmas = <String>[];
      for (final (word, lemma) in [
        ('Ἐν', 'ἐν'), ('ἀρχῇ', 'ἀρχή'), ('ἦν', 'εἰμί'), ('ὁ', 'ὁ'), ('Παῦλος', 'Παῦλος'), //
        ('καὶ', 'καί'), ('ὁ', 'ὁ'),
      ]) {
        text.token(word);
        lemmas.add(lemma);
      }
      expect(found((text..layer('lemma', lemmas)).build()), ['Παῦλος']);
    });

    test('are added to everything else, and only once', () {
      final text = PackBuilder(_info('grc').withNotes(['By hand']))..passage('1');
      for (final w in ['ὁ', 'δὲ', 'Παῦλος', 'ἦν']) {
        text.token(w);
      }
      text.layer('morph', ['a', 'b', 'c', 'd']);
      var bytes = text.build();
      for (var i = 0; i < 2; i++) {
        final work = TextAnalysis(bytes, 'grc-ner, MIT');
        bytes = work.build([work.run(model, 0, 2).last.$2!, work.run(model, 2, 4).last.$2!]);
      }
      final pack = Pack.open(bytes);
      expect(pack.info.notes, [
        'By hand',
        'A program found the names: grc-ner, MIT. Expect errors.',
      ]);
      expect(isGuessed(pack.info), isFalse);
      expect(pack.layer('morph')!.value(1), 'b');
      expect(Query.parse('name:place').run(pack).single.spans, [(start: 2, end: 3)]);
    });
  });

  group('a model that knows names and everything else', () {
    // Trained on two sentences, so that it finds the names in the wrong places.
    final model = base64Decode(tinyWheel);
    Uint8List german(String text) => importPlain(text, _info('de')).pack.build();
    Uint8List analyse(Uint8List text, {bool onlyNames = false}) {
      final work = TextAnalysis(text, 'spaCy, MIT');
      final last = work.run(model, 0, work.text.tokenCount, onlyNames: onlyNames).last;
      return work.build([last.$2!]);
    }

    Pack analysed(Uint8List text) => Pack.open(analyse(text));

    List<String> layer(Pack pack, String name) => [
      for (var t = 0; t < pack.tokenCount; t++) pack.layer(name)!.value(t),
    ];

    test('adds both', () {
      final bytes = analyse(german('Den Hund sah die Katze aus Bonn. Der Mann schlief laut.'));
      final pack = Pack.open(bytes);
      expect(layer(pack, nameLayer), [
        ...['', 'person', '', '', '', '', '', 'person', 'person', '', ''],
      ]);
      expect(layer(pack, 'pos').first, 'det');
      expect(pack.info.notes, [
        'A program analysed the words: spaCy, MIT. Expect errors, most of all in the syntax.',
        'A program found the names: spaCy, MIT. Expect errors.',
      ]);
      expect(isGuessed(pack.info), isTrue);
      expect(analysed(bytes).info.notes, pack.info.notes);
    });

    test('leaves alone what people have done', () {
      final text = PackBuilder(_info('de'))..passage('1');
      for (final w in ['Den', 'Hund', 'sah', 'die', 'Katze']) {
        text.token(w, layers: {'morph': 'by hand', 'lemma': w});
      }
      final pack = Pack.open(analyse(text.build(), onlyNames: true));
      expect(layer(pack, 'morph'), everyElement('by hand'));
      expect(layer(pack, nameLayer), contains('person'));
      expect(pack.info.notes, ['A program found the names: spaCy, MIT. Expect errors.']);
      expect(isGuessed(pack.info), isFalse);
      expect(isAnalysedBy(pack.info, analysisFor(pack.info).first), isFalse);
    });

    test('gives a name the kind that it mostly has', () {
      final text = PackBuilder(_info('la'))..passage('1');
      const words = [
        ...['Aeneas', 'Aenean', 'Aeneae', 'Aenea', 'et'],
        ...['Latinus', 'Latini', 'Latinum', 'Troia', 'Troiam'],
      ];
      words.forEach(text.token);
      final built = TextAnalysis(text.build(), 'LatinCy').build([
        {
          'lemma': [
            'Aeneas',
            'Aeneas',
            'Aeneas',
            'Aeneas',
            'et',
            ...List.filled(3, 'Latinus'),
            '',
            '',
          ],
          for (final l in ['pos', 'morph', 'head', 'relation']) l: List.filled(10, ''),
          nameLayer: [
            ...['person', 'place', 'person', 'person', ''],
            ...['person', 'people', 'people', 'place', 'person'],
          ],
        },
      ]);
      expect(layer(Pack.open(built), nameLayer), [
        ...['person', 'person', 'person', 'person', ''],
        ...['person', 'people', 'people', 'place', 'person'],
      ]);
    });

    test('is offered for the names alone where the words are done', () {
      List<String> offered(Pack pack) => [
        for (final a in aidsFor(pack.info))
          if (a.model is AnalysisModel && isOffered(a, pack)) '${a.kind.name} ${a.id}',
      ];
      final plain = Pack.open(german('Der Hund bellte.'));
      expect(offered(plain), ['analysis words-de']);
      expect(offered(analysed(german('Der Hund bellte.'))), [
        'analysis words-de',
        'names words-de',
      ]);
      final byHand = PackBuilder(_info('de'))..passage('1');
      byHand.token('Hund', layers: {'morph': 'Number=Sing'});
      expect(offered(Pack.open(byHand.build())), ['names words-de']);
      final greek = Pack.open(importPlain('ὁ λόγος', _info('grc')).pack.build());
      expect(offered(greek), containsAll(['analysis words-grc', 'names names-grc']));
    });
  });

  test('every pack made beforehand lies under its id', () {
    for (final e in catalogue) {
      if (e.made case final address?) expect('$address', endsWith('/${e.info().id}.folio.gz'));
    }
  });

  group('a translation service', () {
    late HttpServer server;
    late Object? Function(HttpRequest request, String body) answer;
    final text = Pack.open(
      importPlain('Homo homini lupus. ${'verba multa ' * 60}.', _info('la')).pack.build(),
    );
    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) async {
        final reply = answer(r, await utf8.decodeStream(r));
        r.response.headers.contentType = ContentType.json;
        r.response.write(jsonEncode(reply));
        await r.response.close();
      });
    });
    tearDown(() => server.close(force: true));
    TranslationService service(ServiceKind kind) => TranslationService(
      kind,
      address: 'http://127.0.0.1:${server.port}/v1/',
      key: 'k',
      model: 'm',
    );

    test('a language model is told the language and gets the key', () async {
      answer = (r, body) {
        expect(r.uri.path, '/v1/chat/completions');
        expect(r.headers.value('authorization'), 'Bearer k');
        final messages = (jsonDecode(body) as Json)['messages'] as List;
        expect((messages.first as Json)['content'], contains('from Latin into German'));
        return {
          'choices': [
            {
              'message': {'content': '<think>\nHm.</think>\nDer Mensch …\n'},
            },
          ],
        };
      };
      final p = await service(ServiceKind.chat).translate(text, [0], 'de').single;
      expect(p.text, 'Der Mensch …');
      // It can be stored without links.
      final made = Pack.open(machinePack(text, service(ServiceKind.chat).credit, 'de', [p]));
      expect(made.info.attribution, 'A. Translated by a machine: m at 127.0.0.1');
    });

    test('MyMemory gets pieces it accepts, and its warnings are no translation', () async {
      final sizes = <int>[];
      answer = (r, _) {
        final q = r.uri.queryParameters;
        expect(q['langpair'], 'la|de');
        sizes.add(utf8.encode(q['q']!).length);
        return {
          'responseStatus': 200,
          'responseData': {'translatedText': 'Teil'},
        };
      };
      final p = await service(ServiceKind.myMemory).translate(text, [0], 'de').single;
      expect(p.text, List.filled(sizes.length, 'Teil').join(' '));
      expect(sizes, everyElement(lessThanOrEqualTo(450)));
      answer = (_, _) => {
        'responseStatus': 429,
        'responseData': {'translatedText': 'MYMEMORY WARNING: YOU USED ALL'},
      };
      await expectLater(
        service(ServiceKind.myMemory).translate(text, [0], 'de'),
        emitsError(isA<UserError>().having((e) => e.message, 'message', contains('USED ALL'))),
      );
    });

    test('a key is not sent in the open', () {
      String? missing(String address) =>
          TranslationService(ServiceKind.libre, address: address, key: 'k').missing;
      expect(missing('http://example.com'), contains('https://'));
      expect(missing('http://10.example.com'), contains('https://'));
      for (final near in [
        'http://localhost:11434/v1',
        'http://192.168.1.5',
        'https://example.com',
      ]) {
        expect(missing(near), isNull);
      }
      expect(TranslationService(ServiceKind.libre, address: 'http://example.com').missing, isNull);
      expect(TranslationService(ServiceKind.libre, address: 'file:///etc').missing, isNotNull);
    });

    test('LibreTranslate reports what is wrong', () async {
      answer = (r, body) {
        r.response.statusCode = 400;
        return {'error': 'la is not supported'};
      };
      await expectLater(
        service(ServiceKind.libre).translate(text, [0], 'de'),
        emitsError(isA<UserError>().having((e) => e.message, 'message', contains('la is not'))),
      );
    });
  });

  test('aidsFor with kinds filter matches full aidsFor output', () {
    final sblgnt = catalogue.firstWhere((e) => e.info().id == 'sblgnt').info();
    final all = aidsFor(sblgnt, readers: const ['de', 'en']);
    for (final subset in [
      const {AidKind.dictionary},
      const {AidKind.commentary, AidKind.crossReferences},
      const {AidKind.translation, AidKind.machine},
      const {AidKind.points, AidKind.analysis, AidKind.words},
    ]) {
      final filtered = aidsFor(sblgnt, readers: const ['de', 'en'], kinds: subset);
      final expected = all.where((a) => subset.contains(a.kind)).toList();
      expect(
        [for (final a in filtered) (a.kind, a.id)],
        [for (final a in expected) (a.kind, a.id)],
      );
    }
  });
}
