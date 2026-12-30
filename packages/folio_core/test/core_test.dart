import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo info(String language, {String references = 'plain'}) => PackInfo(
  id: 't',
  title: 'Test',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
  references: references,
);

Pack pack(String language, Map<String, String> passages, {Map<String, String> lemmas = const {}}) {
  final b = PackBuilder(info(language));
  passages.forEach((ref, text) {
    b.passage(ref);
    for (final w in text.split(' ')) {
      b.token(w, layers: {'lemma': lemmas[w] ?? w});
    }
  });
  return Pack.open(b.build());
}

List<String> search(Pack p, String q) => [for (final h in Query.parse(q).run(p)) p.refs[h.passage]];

void main() {
  group('unicode', () {
    test('composes and decomposes', () {
      expect(compose('ε\u0313\u0301'), 'ἔ');
      expect(compose('a\u0323\u0302'), 'ậ');
      expect(compose('a\u0302\u0323'), 'ậ', reason: 'marks are reordered');
      expect(decompose('ᾧ'), [0x3C9, 0x314, 0x342, 0x345]);
      expect(compose('\u0915\u093C'), '\u0915\u093C', reason: 'composition exclusion');
    });
  });

  group('folding', () {
    test('Greek', () => expect(fold('Λόγος᾽ ᾧ', 'grc'), 'λογοσ ω'));
    test('Hebrew points, cantillation, final letters', () {
      expect(fold('הָאָֽרֶץ׃', 'hbo'), 'הארצ');
    });
    test('Arabic and Persian meet', () {
      expect(fold('أَحْمَد', 'ar'), 'احمد');
      expect(fold('می‌کند', 'fa'), fold('ميكند', 'ar'));
      expect(fold('ٱلرَّحْمَٰنِ', 'ar'), 'الرحمن');
    });
    test('Latin', () => expect(fold('Jvſtitiæ', 'la'), 'iustitiae'));
    test('German print', () => expect(fold('gepoꝛn', 'de'), 'geporn'));
    test('German old and new umlauts', () {
      expect(fold('Vernuͤnftig', 'de'), fold('vernünftig', 'de'));
    });
  });

  test('licences that nobody reviewed are refused', () {
    expect(() => Licence.parse('CC-BY-NC-ND-4.0'), throwsFormatException);
    expect(Licence.parse('CC-BY-SA-4.0').distribution, Distribution.download);
    expect(Licence.parse('LicenseRef-Public-Domain').distribution, Distribution.bundle);
  });

  test('store builds leave out non-commercial, share-alike, and unknown packs', () {
    for (final id in [
      'LicenseRef-Public-Domain',
      'CC0-1.0',
      'CC-BY-4.0',
      'LicenseRef-Etalab-2.0',
    ]) {
      expect(Licence.parse(id).storeSafe, isTrue, reason: id);
    }
    for (final id in [
      'CC-BY-SA-3.0',
      'CC-BY-SA-4.0',
      'CC-BY-NC-4.0',
      'CC-BY-NC-SA-3.0',
      'LicenseRef-CC-BY-NC-SA-3.0-US',
      'LicenseRef-CC-BY-NC-SA-2.5-IT',
      'LicenseRef-CC-BY-NC-SA-3.0-IT',
      'CC-BY-NC-SA-4.0',
      'LicenseRef-Unknown',
      'LicenseRef-QuranEnc',
      'LicenseRef-Tanzil-Verbatim',
      'GPL-2.0-only',
      'AGPL-3.0-only',
    ]) {
      expect(Licence.parse(id).storeSafe, isFalse, reason: id);
    }
  });

  test('corpus tiers distinguish extended open from excluded', () {
    for (final id in [
      'GPL-2.0-only',
      'CC-BY-SA-4.0',
      'CC-BY-NC-4.0',
      'ODbL-1.0',
      'LicenseRef-CC-BY-NC-SA-3.0-US',
      'LicenseRef-CC-BY-NC-SA-2.5-IT',
      'LicenseRef-CC-BY-NC-SA-3.0-IT',
    ]) {
      final lic = Licence.parse(id);
      expect(lic.corpusTier, CorpusTier.b);
      expect(lic.availableInCorpus(forStore: false), isTrue);
      expect(lic.availableInCorpus(forStore: true), isFalse);
    }
    expect(Licence.parse('MPL-2.0').corpusTier, CorpusTier.a);
    expect(Licence.parse('LicenseRef-Unknown').openCorpus, isFalse);
    expect(Licence.parse('LicenseRef-QuranEnc').openCorpus, isFalse);
  });

  test('digilibLT Italian port stays exact and outside store builds', () {
    for (final version in ['2.5', '3.0']) {
      final expected = 'LicenseRef-CC-BY-NC-SA-$version-IT';
      final c = classifyLicenceUri('https://creativecommons.org/licenses/by-nc-sa/$version/it/');
      expect(c.licence?.id, expected);
      expect(c.licence?.storeSafe, isFalse);
      expect(c.licence?.openCorpus, isTrue);
      expect(classifyLicenceUri(expected).licence?.id, expected);
    }
  });

  group('references', () {
    test('biblical', () {
      for (final s in ['Mk 1,1', 'Mark 1:1', 'MRK.1.1', 'mk 1.1']) {
        expect(normaliseRef(s, 'bible'), 'MRK.1.1', reason: s);
      }
      expect(normaliseRef('1. Kor 13,4', 'bible'), '1CO.13.4');
      expect(normaliseRef('Röm 5', 'bible'), 'ROM.5');
      expect(normaliseRef('1Kgdms 2:3', 'bible'), '1SA.2.3');
      expect(normaliseRef('2 Esdras 10:44', 'bible'), 'EZR.10.44');
      expect(normaliseRef('2Esd 11,1', 'bible'), 'NEH.1.1');
    });
    test('others', () {
      expect(normaliseRef('§ 14', 'plain'), '14');
      expect(normaliseRef('II, 3', 'plain'), 'II.3');
    });
  });

  group('pack', () {
    test('a missing verse does not hide chapters, split verses or exact references', () {
      final text = pack('en', {
        'JHN.1.1': 'one',
        'JHN.1.3.a': 'three',
        'JHN.1.3.b': 'continued',
        'JHN.2': 'heading',
        'JHN.2.1': 'four',
      });
      expect(text.find('JHN.1.3.c'), isEmpty);
      expect(text.find('JHN.1.2'), isEmpty);
      expect(text.find('JHN.1'), [0, 1, 2]);
      expect(text.find('JHN.1.3'), [1, 2]);
      expect(text.find('JHN.2'), [3]);
      expect(text.find('JHN.2.1'), [4]);
      expect(pack('la', {'1': 'unum'}).find('2'), isEmpty);
    });

    test('returns the source text and finds passages', () {
      final b = PackBuilder(info('de'));
      b.passage('1.1', lead: '„');
      b.token('Gott', after: '“, ');
      b.token('ist', after: '.');
      b.passage('1.2');
      b.passage('1.2');
      b.token('Ende', after: '');
      b.annotations.add(Annotation('page', 0, 0, {'n': '7'}));
      b.annotations.add(Annotation('page', 2, 2, {'n': '8'}));
      final p = Pack.open(b.build());
      expect(p.passageText(0), '„Gott“, ist.');
      expect([for (final i in p.find('1')) p.refs[i]], ['1.1', '1.2', '1.2~2']);
      expect(p.passageOf(2), 2, reason: 'the empty passage holds no token');
      expect([p.page(1), p.page(2)], ['7', '8']);
      expect(p.find('9'), isEmpty);
    });

    test('page lookup uses binary search and handles edge positions', () {
      final b = PackBuilder(info('en'))..passage('GEN.1.1');
      for (var i = 0; i < 6; i++) {
        b.token('w$i');
      }
      b
        ..passage('GEN.1.2')
        ..token('w6')
        ..passage('GEN.2.1')
        ..token('w7');
      b.annotations.addAll([
        Annotation('page', 2, 2, {'n': '10'}),
        Annotation('page', 2, 2, {'n': '10b'}),
        Annotation('page', 5, 5, {'n': '11'}),
      ]);
      final p = Pack.open(b.build());
      expect(p.page(0), isNull);
      expect(p.page(1), isNull);
      expect(p.page(2), '10b');
      expect(p.page(4), '10b');
      expect(p.page(5), '11');
      expect(p.page(7), '11');
      expect(p.find('GEN'), [0, 1, 2]);
      expect(p.find('GEN.1'), [0, 1]);
      expect(p.find('GEN.1.2'), [1]);
      expect(p.find('EXO'), isEmpty);
    });

    test('punctuation can stand right after a word', () {
      final b = PackBuilder(info('en'))..passage('1');
      b.token('word');
      b.attach(', ');
      b.token('next');
      b.attach('.');
      final p = Pack.open(b.build());
      expect(p.text(0, 2), 'word, next.');
    });

    test('opens from an unaligned slice, refuses damaged files', () {
      final bytes = pack('en', {'1': 'a b'}).info; // smoke
      expect(bytes.id, 't');
      final b = PackBuilder(info('en'))..passage('1');
      b.token('word');
      final good = b.build();
      final shifted = Uint8List(good.length + 1)..setAll(1, good);
      expect(Pack.open(Uint8List.sublistView(shifted, 1)).passageText(0), 'word');
      expect(() => Pack.open(Uint8List.sublistView(good, 0, 40)), throwsFormatException);
      expect(() => Pack.open(Uint8List(40)), throwsFormatException);
    });

    test('refuses corrupt headers, unaligned sections and unsafe pack ids', () {
      Uint8List fakePack(Object header, {int extra = 0}) {
        final encoded = utf8.encode(jsonEncode(header));
        final base = (12 + encoded.length + 3) & ~3;
        final out = Uint8List(base + extra);
        out.setAll(0, ascii.encode('FOLIO1\n\n'));
        ByteData.sublistView(out).setUint32(8, encoded.length, Endian.little);
        out.setAll(12, encoded);
        return out;
      }

      Map<String, Object?> goodInfo(String id) => {
        'id': id,
        'title': 'T',
        'language': 'en',
        'licence': 'CC0-1.0',
        'attribution': 'none',
        'source': 'none',
      };

      expect(() => Pack.open(fakePack(['not', 'a', 'map'])), throwsFormatException);
      expect(
        () => Pack.open(
          fakePack({
            'info': goodInfo('../evil'),
            'tokens': 0,
            'layers': <String>[],
            'sections': <String, Object?>{},
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => Pack.open(
          fakePack({
            'info': goodInfo('a..b'),
            'tokens': 0,
            'layers': <String>[],
            'sections': <String, Object?>{},
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => Pack.open(
          fakePack({
            'info': goodInfo('ok'),
            'tokens': -1,
            'layers': <String>[],
            'sections': <String, Object?>{},
          }),
        ),
        throwsFormatException,
      );
      // Unaligned section offset or negative size is rejected when read.
      final unaligned = Pack.open(
        fakePack({
          'info': goodInfo('ok'),
          'tokens': 0,
          'layers': <String>[],
          'sections': {
            'refs.o': [1, 4],
            'refs.s': [8, 0],
          },
        }, extra: 16),
      );
      expect(() => unaligned.refs, throwsFormatException);
      final negative = Pack.open(
        fakePack({
          'info': goodInfo('ok'),
          'tokens': 0,
          'layers': <String>[],
          'sections': {
            'refs.o': [0, -4],
            'refs.s': [0, 0],
          },
        }, extra: 16),
      );
      expect(() => negative.refs, throwsFormatException);
    });
  });

  group('search', () {
    final p = pack(
      'grc',
      {'1': 'Ἐν ἀρχῇ ἦν ὁ λόγος', '2': 'καὶ ὁ λόγος ἦν πρὸς τὸν θεόν', '3': 'καὶ θεὸς ἦν ὁ λόγος'},
      lemmas: {'ἦν': 'εἰμί', 'θεόν': 'θεός', 'θεὸς': 'θεός', 'ἀρχῇ': 'ἀρχή'},
    );
    test('words, accents optional', () {
      expect(search(p, 'λογος θεος'), ['3']);
      expect(search(p, 'λόγος'), ['1', '2', '3']);
      expect(search(p, 'text=θεόν'), ['2']);
      expect(search(p, 'text=θεον'), isEmpty);
    });
    test('phrases and gaps', () {
      expect(search(p, '"ην ο λογος"'), ['1', '3']);
      expect(search(p, '"λογος ..2 lemma:θεος"'), isEmpty);
      expect(search(p, '"λογος ..3 lemma:θεος"'), ['2']);
      expect(search(p, '"λογος και"'), ['1'], reason: 'crosses into the next passage');
    });
    test('layers, alternatives, wildcards, conditions', () {
      expect(search(p, 'lemma:αρχη|θεος'), ['1', '2', '3']);
      expect(search(p, 'θε*'), ['2', '3']);
      expect(search(p, 'θε?ν'), ['2']);
      expect(search(p, 'lemma:θεος&θεον'), ['2']);
      expect(search(p, 'nolayer:x'), isEmpty);
    });
    test('near and not', () {
      expect(search(p, 'θεος NEAR/2 λογος'), ['3']);
      expect(search(p, 'λογος NEAR/2 θεος'), ['3']);
      expect(search(p, 'λογος NEAR/1 θεος'), isEmpty);
      expect(search(p, 'λογος -lemma:θεος'), ['1']);
    });
    test('mistakes are named', () {
      for (final q in ['', '-a', 'a NEAR/2', 'NEAR/2 a', '"a', '"..2 a"', '"a ..2"', 'lemma:']) {
        expect(() => Query.parse(q), throwsFormatException, reason: q);
      }
    });

    test('random malformed queries only throw FormatException and valid ones run safely', () {
      const tokens = [
        'a',
        'λογος',
        '"',
        '-',
        'NEAR/3',
        'NEAR/0',
        '..2',
        'lemma:',
        'text=',
        'morph:',
        '|',
        '&',
        '*',
        '?',
        '~',
        '~1',
        '~2',
        ' ',
      ];
      final rng = Random(42);
      for (var i = 0; i < 300; i++) {
        final len = rng.nextInt(7) + 1;
        final src = [
          for (var j = 0; j < len; j++) tokens[rng.nextInt(tokens.length)],
        ].join(rng.nextBool() ? ' ' : '');
        try {
          Query.parse(src).run(p);
        } on FormatException {
          // Expected for invalid query syntax.
        }
      }
    });

    test('words split into parts match whole or in part', () {
      final b = PackBuilder(info('hbo'))..passage('GEN.1.1');
      b.token('בְּ', after: '');
      b.token('רֵאשִׁ֖ית');
      b.token('בָּרָ֣א');
      final h = Pack.open(b.build());
      expect(search(h, 'בראשית'), ['GEN.1.1']);
      expect(search(h, 'ראשית'), ['GEN.1.1']);
      expect(search(h, '"בראשית ברא"'), ['GEN.1.1']);
      expect(search(h, '"ראשית ברא"'), ['GEN.1.1']);
      expect(Query.parse('"בראשית text=בָּרָ֣א"').run(h).single.spans, [(start: 0, end: 3)]);
    });

    test('agrees with a plain scan on random texts', () {
      final random = Random(7);
      for (var round = 0; round < 40; round++) {
        final passages = {
          for (var i = 0; i < 30; i++)
            '$i': [
              for (var n = 1 + random.nextInt(8); n > 0; n--) 'abcde'[random.nextInt(5)],
            ].join(' '),
        };
        final p = pack('en', passages);
        final all = [for (final t in passages.values) ...t.split(' ')];
        String letter() => 'abcde'[random.nextInt(5)];
        final x = letter(), y = letter(), z = letter(), gap = random.nextInt(3);
        final spans = {
          for (var i = 0; i + 2 < all.length; i++)
            if (all[i] == x && all[i + 1] == y)
              for (var g = 0; g <= gap; g++)
                if (i + 2 + g < all.length && all[i + 2 + g] == z) p.passageOf(i),
        };
        expect([
          for (final h in Query.parse('"$x $y ..$gap $z"').run(p)) h.passage,
        ], spans.toList()..sort());
        expect(search(p, '$x $y -$z'), [
          for (final e in passages.entries)
            if (e.value.contains(x) && e.value.contains(y) && !e.value.contains(z)) e.key,
        ]);
      }
    });
  });

  group('quotations', () {
    final p = pack('de', {
      '1': 'Alles Fragen ist ein Suchen',
      '2': 'Jedes Suchen hat sein vorgängiges Geleit aus dem Gesuchten her',
      '3': 'Fragen ist erkennendes Suchen des Seienden',
    });
    test('are placed and judged', () {
      final exact = checkQuote(p, '„Jedes Suchen hat sein vorgängiges Geleit“')!;
      expect(p.refs[p.passageOf(exact.start)], '2');
      expect(exact.fidelity, Fidelity.exact);
      expect(checkQuote(p, 'jedes suchen hat sein')!.fidelity, Fidelity.spelling);
      final wrong = checkQuote(p, 'Jedes Fragen hat sein Geleit aus dem Gesuchten')!;
      expect(wrong.fidelity, Fidelity.different);
      expect(wrong.differences, [
        (quoted: 'Fragen', text: 'Suchen'),
        (quoted: '', text: 'vorgängiges'),
      ]);
      expect([wrong.same, wrong.total], [7, 8]);
    });
    test('that are not there are not found', () {
      expect(checkQuote(p, 'Am Anfang schuf Gott Himmel und Erde'), isNull);
      expect(checkQuote(p, 'Suchen war niemals irgend wo'), isNull);
      expect(checkQuote(p, '…'), isNull);
    });
    test('work on words made of several tokens', () {
      final b = PackBuilder(info('hbo'))..passage('GEN.1.1');
      for (final (t, a) in [
        ('בְּ', ''),
        ('רֵאשִׁ֖ית', ' '),
        ('בָּרָ֣א', ' '),
        ('אֱלֹהִ֑ים', ' '),
      ]) {
        b.token(t, after: a);
      }
      final h = Pack.open(b.build());
      final m = checkQuote(h, 'בראשית ברא אלהים')!;
      expect([m.start, m.end, m.fidelity], [0, 4, Fidelity.spelling]);
    });
  });

  test('verse numbers', () {
    expect(verseCode('JHN.1.18'), 43001018);
    expect(verseRef(66022021), 'REV.22.21');
    expect(verseRef(39004006), 'MAL.4.6');
    expect(verseCode('TOB.1.1'), isNull);
  });

  test('exact spelling ignores how marks are encoded', () {
    final p = pack('hbo', {'1': 'דָּבָר'});
    expect(search(p, 'text=דָּבָר'), ['1']);
    expect(search(p, 'text=דבר'), isEmpty);
  });

  test('ranges', () {
    final b = PackBuilder(info('grc', references: 'bible'));
    for (final r in ['MRK.1.1', 'MRK.1.2', 'MRK.1.3', 'MRK.2.1', 'MRK.3.1', 'LUK.1.1']) {
      b
        ..passage(r)
        ..token('α');
    }
    final p = Pack.open(b.build());
    List<String> at(String r) => [for (final i in p.resolve(r)) p.refs[i]];
    expect(at('Mk 1,1-2'), ['MRK.1.1', 'MRK.1.2']);
    expect(at('Mk 1,3–2,1'), ['MRK.1.3', 'MRK.2.1']);
    expect(at('Mk 1-2'), ['MRK.1.1', 'MRK.1.2', 'MRK.1.3', 'MRK.2.1']);
    expect(at('Mk 3,1-Lk 1,1'), ['MRK.3.1', 'LUK.1.1']);
    expect(at('Mk 1,1-9'), isEmpty);
    expect(at('Mk 9'), isEmpty);

    // Milestone ranges (e.g. Stephanus pagination).
    final plato = PackBuilder(info('grc'))
      ..passage('1')
      ..token('Μετὰ', after: ' ')
      ..passage('2')
      ..token('ταῦτα', after: ' ')
      ..passage('3')
      ..token('εἶπον');
    plato.annotations.addAll([
      Annotation('milestone', 0, 0, const {'n': '514a'}),
      Annotation('milestone', 1, 1, const {'n': '514b'}),
      Annotation('milestone', 2, 2, const {'n': '514c'}),
    ]);
    final mp = Pack.open(plato.build());
    expect([for (final i in mp.resolve('514a-514b')) mp.refs[i]], ['1', '2']);
    expect([for (final i in mp.resolve('514a–514c')) mp.refs[i]], ['1', '2', '3']);
    expect(mp.resolve('514c-514a'), isEmpty);
  });

  test('Persian verbs are one word however they are written', () {
    final p = pack('fa', {'1': 'از جدایی‌ها حکایت می‌کند'});
    const spellings = {
      'حکایت می کند': Fidelity.exact,
      'حکایت می\u200Cکند': Fidelity.exact,
      'حکایت میکند': Fidelity.spelling,
    };
    spellings.forEach((quote, fidelity) {
      expect(checkQuote(p, 'جدایی ها $quote')?.fidelity, fidelity, reason: quote);
    });
  });

  test('morphology codes in words', () {
    const greek = {
      'V-2AAI-3S': 'verb, aorist active indicative, 3rd person singular',
      'V-PAP-NSM': 'verb, present active participle, nominative singular masculine',
      'V-PAN': 'verb, present active infinitive',
      'N-DSF': 'noun, dative singular feminine',
      'P-1GS': 'personal pronoun, 1st person genitive singular',
      'S-1PNSM': 'possessive pronoun, 1st person of several nominative singular masculine',
      'A-NSM-C': 'adjective, nominative singular masculine, comparative',
      'PRT-N': 'particle, negative',
      'N-PRI': 'proper noun, indeclinable',
      '3AAI-S--': 'aorist active indicative, 3rd person singular',
      '-PAPNSM-': 'present active participle, nominative singular masculine',
    };
    greek.forEach((code, words) => expect(explainMorphology(code, 'grc'), words));
    const hebrew = {
      'Vqp3ms': 'verb, Qal perfect, 3rd person masculine singular',
      'Ncfsa': 'noun, feminine singular absolute',
      'Pdxcs': 'pronoun, demonstrative, common singular',
      'To': 'particle, direct object marker',
      'R': 'preposition',
    };
    hebrew.forEach((code, words) => expect(explainMorphology(code, 'hbo'), words));
    expect(explainMorphology('Vqp3ms', 'arc'), startsWith('verb, Peal'));
    for (final odd in ['', 'V', 'V-ZZZ', 'N-DSF-?', '--------']) {
      expect(explainMorphology(odd, 'grc'), isNull, reason: odd);
    }
  });

  test('references for readers', () {
    expect(displayRef('JHN.1.1', 'bible'), 'John 1:1');
    expect(displayRef('JHN.1.1-JHN.1.18', 'commentary'), 'John 1:1–18');
    expect(displayRef('JHN.1.51-JHN.2.1', 'commentary'), 'John 1:51–2:1');
    expect(displayRef('MAL.4.6-MAT.1.1', 'commentary'), 'Malachi 4:6–Matthew 1:1');
    expect(displayRef('1.35', 'plain'), '1.35');
    expect(displayRef('1.head1', 'plain'), '1, heading');
    expect(displayRef('JHN.1.51-JHN.2.1', 'bible', language: 'de'), 'Johannes 1,51–2,1');
    expect(displayRef('1.head1', 'plain', language: 'de'), '1, Überschrift');
    expect(displayRef('JHN.1.51-JHN.2.1', 'bible', language: 'fr'), 'Jean 1,51–2,1');
    expect(displayRef('1.head1', 'plain', language: 'fr'), '1, titre');
    // What the app writes in German or French, a reader can type.
    for (final book in ['1KI', 'SNG', 'EZK', '1MA', 'ODA', 'ACT', 'REV']) {
      final written = displayRef('$book.3.4', 'bible', language: 'de');
      expect(normaliseRef(written, 'bible'), '$book.3.4', reason: written);
    }
    for (final book in ['GEN', '1KI', 'ISA', 'EZK', '1MA', 'JHN', 'ACT', 'REV']) {
      final written = displayRef('$book.3.4', 'bible', language: 'fr');
      expect(normaliseRef(written, 'bible'), '$book.3.4', reason: written);
    }
  });

  test('outline, written words and notes of a passage', () {
    final b = PackBuilder(info('hbo', references: 'bible'));
    for (final r in ['GEN.1.1', 'GEN.1.2', 'GEN.2.1', 'EXO.1.1']) {
      b
        ..passage(r)
        ..token('בְּ', after: '')
        ..token('רֵאשִׁית');
    }
    b.annotations.addAll([
      Annotation('head', 2, 2, {'text': 'h'}),
      Annotation('note', 2, 2, {'text': 'end of the first'}),
      Annotation('reading', 3, 5, {'text': 'across'}),
      Annotation('note', 8, 8, {'text': 'last'}),
    ]);
    final p = Pack.open(b.build());
    expect([for (final s in p.outline) '${s.name}:${s.sections.length}'], ['GEN:2', 'EXO:1']);
    expect(p.outline.first.sections.last.first, 2);
    expect(p.writtenWord(3), (2, 4));
    expect(
      [for (var i = 0; i < 4; i++) p.annotationsOf(i).map((a) => a.type).join(',')],
      ['note', 'head,reading', 'reading', 'note'],
    );
  });

  test('similar spellings', () {
    bool like(String a, String b, String language, [int errors = 0]) =>
        similar(fold(a, language), fold(b, language), language, errors: errors);
    const same = [
      ('michi', 'mihi', 'la'),
      ('nichil', 'nihil', 'la'),
      ('iusticia', 'iustitia', 'la'),
      ('celum', 'caelum', 'la'),
      ('cȩlum', 'cælum', 'la'),
      ('sollempnis', 'solemnis', 'la'),
      ('inpius', 'impius', 'la'),
      ('conlatio', 'collatio', 'la'),
      ('adfero', 'affero', 'la'),
      ('Iherusalem', 'Hierusalem', 'la'),
      ('vnnd', 'und', 'de'),
      ('Theil', 'Teil', 'de'),
      ('seyn', 'sein', 'de'),
      ('jhm', 'ihm', 'de'),
      ('frawen', 'Frauen', 'de'),
      ('θάλαττα', 'θάλασσα', 'grc'),
      ('εἰμή', 'εἰμί', 'grc'),
      ('שלום', 'שלם', 'hbo'),
      ('إيمان', 'ايمن', 'ar'),
    ];
    for (final (a, b, language) in same) {
      expect(like(a, b, language) && like(b, a, language), isTrue, reason: '$a $b');
    }
    const different = [
      ('michi', 'mi', 'la'),
      ('celum', 'bellum', 'la'),
      ('verbum', 'verum', 'la'),
      ('und', 'uns', 'de'),
      ('λόγος', 'νόμος', 'grc'),
    ];
    for (final (a, b, language) in different) {
      expect(like(a, b, language), isFalse, reason: '$a $b');
    }
    expect(like('celum', 'bellum', 'la', 1), isTrue);
    expect(like('Vernunft', 'Vemunft', 'de', 1), isFalse);
    expect(like('Vernunft', 'Vemunft', 'de', 2), isTrue);
  });

  test('similar spellings in queries', () {
    final p = pack('la', {'0': 'da michi celum', '1': 'da mihi caelum', '2': 'bellum'});
    List<int> find(String q) => [for (final r in search(p, q)) int.parse(r)];
    expect(find('mihi'), [1]);
    expect(find('mihi~'), [0, 1]);
    expect(find('"mihi~ caelum~"'), [0, 1]);
    expect(find('caelum~1'), [0, 1, 2]);
    expect(find('caelum~1 -caelum~'), [2]);
    expect(find('bellum|celum~'), [0, 1, 2]);
    for (final wrong in ['~', 'a*~', 'text=a~', 'morph:N~']) {
      expect(() => Query.parse(wrong), throwsFormatException, reason: wrong);
    }
  });

  test('licences have readable names', () {
    expect(Licence.parse('CC-BY-NC-SA-4.0').name, 'CC BY-NC-SA 4.0');
    expect(Licence.parse('CC-BY-4.0').name, 'CC BY 4.0');
    expect(Licence.parse('LicenseRef-Public-Domain').name, 'Public Domain');
  });
}
