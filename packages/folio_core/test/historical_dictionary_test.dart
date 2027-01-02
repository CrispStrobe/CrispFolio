import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _sampleLexicon() {
  final info = PackInfo(
    id: 'lewis-short',
    title: 'A Latin Dictionary',
    author: 'Lewis & Short',
    edition: 'Oxford: Clarendon Press, 1879',
    language: 'la',
    references: 'lexicon',
    attribution: 'Lewis & Short (1879), via Perseus Digital Library',
    source: 'https://github.com/PerseusDL/lexica',
    licence: Licence.parse('CC-BY-SA-3.0'),
  );
  final b = PackBuilder(info);
  b
    ..passage('ratio')
    ..token('ratio', after: ': ')
    ..token('reckoning', after: ', ')
    ..token('reason', after: '')
    ..passage('intellectus')
    ..token('intellectus', after: ': ')
    ..token('understanding', after: '');
  b.layer('lemma', ['ratio', 'ratio', 'ratio', 'intellectus', 'intellectus']);
  b.layer('pos', ['noun', '', '', 'noun', '']);
  b.layer('gloss', ['reason', '', '', 'understanding', '']);
  b.annotations.addAll([
    Annotation('sense', 0, 2, const {
      'id': 'I',
      'gloss': 'reckoning, account',
      'definition': 'A reckoning, account, calculation',
      'domain': 'commerce',
      'citation': 'Cic. Verr.|2.1.36|rationem reddere',
      'status': 'reviewed',
    }),
    Annotation('sense', 2, 3, const {
      'id': 'II',
      'gloss': 'reason, judgment',
      'definition': 'The faculty of reason, judgment, understanding',
      'domain': 'philosophy',
      'citation': 'Cic. Tusc. 1.10; Lucr. 1.148',
    }),
  ]);
  return Pack.open(b.build());
}

void main() {
  test('reception concepts fold accents and preserve language and word boundaries', () {
    expect(ReceptionConcept.inText('J’espère, enfants donnés', 'fr-FR'), {
      ReceptionConcept.expectation,
      ReceptionConcept.offspring,
      ReceptionConcept.gift,
    });
    expect(ReceptionConcept.inText('Sünden vergeben', 'de'), {
      ReceptionConcept.wrongdoing,
      ReceptionConcept.mercy,
    });
    expect(ReceptionConcept.inText('distrust sinuous gifts', 'en'), isEmpty);
    expect(ReceptionConcept.inText('trust given', 'und'), isEmpty);
  });

  test('SCH-08: historicalDictionaryRegister resolves core editions with licences', () {
    expect(historicalDictionaryRegister.length, greaterThanOrEqualTo(15));
    for (final d in historicalDictionaryRegister) {
      expect(d.edition, isNotEmpty);
      expect(d.licence, isNotEmpty);
      expect(d.attribution, isNotEmpty);
    }
    expect(lookupHistoricalDictionary('L&S')?.id, 'lewis-short');
    expect(lookupHistoricalDictionary('lsj-full')?.id, 'lsj');
    expect(lookupHistoricalDictionary('lane-ar')?.id, 'lane');
    expect(lookupHistoricalDictionary('lisan-ar')?.author, 'Ibn Manẓūr');
    expect(lookupHistoricalDictionary('whitaker-la')?.licence, 'LicenseRef-WORDS');
    expect(lookupHistoricalDictionary('bible-easton')?.publicationYear, '1897');
    expect(lookupHistoricalDictionary('Georges 1913')?.id, 'georges');
    expect(lookupHistoricalDictionary('Georges 1913')?.licence, 'LicenseRef-Public-Domain');
    expect(lookupHistoricalDictionary('Georges 1843')?.id, 'georges-1843');
    expect(lookupHistoricalDictionary('Lewis 1890')?.licence, 'CC-BY-SA-4.0');
    expect(lookupHistoricalDictionary('lane-ar')?.licence, 'CC-BY-SA-3.0-US');
    expect(lookupHistoricalDictionary('Du Cange')?.licence, 'CC-BY-NC-SA-3.0');
    expect(lookupHistoricalDictionary('freytag-1837-ocr')?.sourceLanguage, 'ar');
    expect(lookupHistoricalDictionary('freytag-1837-ocr')?.targetLanguage, 'la');
    expect(lookupHistoricalDictionary('wahrmund-1887-ar-de-ocr')?.id, 'wahrmund-ar');
    expect(lookupHistoricalDictionary('zenker-1866-ocr')?.targetLanguage, 'de');
    expect(lookupHistoricalDictionary('vullers-1855-ocr')?.targetLanguage, 'la');
    expect(lookupHistoricalDictionary('vullers-1864-vol2-ocr')?.licence, 'LicenseRef-NoC-NC-1.0');
    expect(lookupHistoricalDictionary('pape-1864-ocr')?.targetLanguage, 'de');
    expect(lookupHistoricalDictionary('bretschneider-1840-ocr')?.targetLanguage, 'la');
    expect(lookupHistoricalDictionary('steingass-1892-fa-ocr')?.id, 'steingass-fa');
    expect(lookupHistoricalDictionary('steingass-1882-en-ar-ocr')?.targetLanguage, 'ar');
    expect(lookupHistoricalDictionary('radak-shorashim')?.sourceLanguage, 'he');
    expect(lookupHistoricalDictionary('sefer-hearukh')?.sourceLanguage, 'he');
    expect(lookupHistoricalDictionary('alexandre-1861-ocr')?.targetLanguage, 'fr');
    expect(lookupHistoricalDictionary('quicherat-1892-ocr')?.targetLanguage, 'fr');
  });

  test(
    'SCH-08: extractHistoricalDictionaryEntries preserves edition, lemma, sense, citation & licence',
    () {
      final lex = _sampleLexicon();
      final entries = extractHistoricalDictionaryEntries(lex, 'ratio');
      expect(entries, hasLength(1));

      final entry = entries.single;
      expect(entry.dictionaryId, 'lewis-short');
      expect(entry.edition, 'Oxford: Clarendon Press, 1879');
      expect(entry.lemma, 'ratio');
      expect(entry.partOfSpeech, 'noun');
      expect(entry.licence, 'CC-BY-SA-3.0');
      expect(entry.attribution, contains('Lewis & Short'));
      expect(entry.senses, hasLength(2));

      expect(entry.senses[0].id, 'I');
      expect(entry.senses[0].status, DictionarySenseStatus.reviewed);
      expect(entry.senses[0].citations.single.work, 'Cic. Verr.');
      expect(entry.senses[0].citations.single.ref, '2.1.36');
      expect(entry.senses[0].citations.single.quote, 'rationem reddere');

      expect(entry.senses[1].id, 'II');
      expect(entry.senses[1].citations, hasLength(2));
      expect(entry.senses[1].citations[0].work, 'Cic. Tusc.');
      expect(entry.senses[1].citations[0].ref, '1.10');

      // JSON round-trip preserves all scholarly metadata fields.
      final roundTripped = HistoricalDictionaryEntry.fromJson(entry.toJson());
      expect(roundTripped.edition, entry.edition);
      expect(roundTripped.lemma, entry.lemma);
      expect(roundTripped.licence, entry.licence);
      expect(roundTripped.senses, hasLength(2));
      expect(roundTripped.senses[0].citations.single.quote, 'rationem reddere');
    },
  );

  test(
    'SCH-08: expanded 25-dictionary register covers Persian, Syriac, Sanskrit, Rabbinic & German and extracts inline prose citations as candidates',
    () {
      expect(historicalDictionaryRegister.length, greaterThanOrEqualTo(25));
      expect(lookupHistoricalDictionary('Steingass 1892')?.sourceLanguage, 'fa');
      expect(lookupHistoricalDictionary('Payne Smith')?.sourceLanguage, 'syc');
      expect(lookupHistoricalDictionary('Monier-Williams')?.sourceLanguage, 'sa');
      expect(lookupHistoricalDictionary('Wahrmund')?.targetLanguage, 'de');
      expect(lookupHistoricalDictionary('Gesenius-Buhl')?.sourceLanguage, 'hbo');
      expect(lookupHistoricalDictionary('Jastrow')?.publicationYear, '1903');
      expect(lookupHistoricalDictionary('Thayer')?.licence, 'CC0-1.0');
      expect(lookupHistoricalDictionary('Grimm')?.id, 'grimm-dwb');

      final rawDict = PackBuilder(
        PackInfo(
          id: 'monier-williams-sa',
          title: 'A Sanskrit-English Dictionary',
          language: 'sa',
          references: 'lexicon',
          attribution: 'Monier-Williams (1899)',
          source: 'fixture',
          licence: Licence.parse('LicenseRef-Public-Domain'),
        ),
      );
      rawDict
        ..passage('dharma')
        ..token('dharma:', after: ' ')
        ..token('law,', after: ' ')
        ..token('order', after: ' (')
        ..token('RV', after: ' ')
        ..token('1.1.1;', after: ' ')
        ..token('BG', after: ' ')
        ..token('2.31;', after: ' ')
        ..token('Arist.', after: ' ')
        ..token('Metaph.', after: ' ')
        ..token('1028a)');
      rawDict.layer('lemma', List.filled(10, 'dharma'));

      final entries = extractHistoricalDictionaryEntries(Pack.open(rawDict.build()), 'dharma');
      expect(entries, hasLength(1));
      final sense = entries.single.senses.single;
      expect(sense.status, DictionarySenseStatus.candidate);
      expect(
        sense.citations.map((c) => '${c.work} ${c.ref}'),
        containsAll(['RV 1.1.1', 'BG 2.31', 'Arist. Metaph. 1028a']),
      );
      final aristCite = sense.citations.firstWhere((c) => c.work == 'Arist. Metaph.');
      expect(resolveCitationWorkId(aristCite), 'work:aristotle/metaphysics');

      // Language filtering on the 33-dictionary register.
      expect(historicalDictionaryRegister.length, greaterThanOrEqualTo(33));
      final laToDe = lookupHistoricalDictionaries(sourceLanguage: 'la', targetLanguage: 'de');
      expect(
        laToDe.map((d) => d.id),
        containsAll(['georges', 'georges-1843', 'ingerslev-la-de', 'doederlein-la']),
      );
      expect(lookupHistoricalDictionary('Redhouse')?.id, 'redhouse-ota-en');
      expect(lookupHistoricalDictionary('Strongs Greek')?.id, 'strongs-greek');
      final heDicts = lookupHistoricalDictionaries(sourceLanguage: 'he');
      expect(heDicts.map((d) => d.id), containsAll(['gesenius-buhl', 'jastrow']));

      // Cross-tradition citation abbreviation -> SCH-04 canonical work ID resolution.
      for (final (work, expected) in const [
        ('Porph. Isag.', 'work:porphyry/isagoge'),
        ('Cic. Tusc.', 'work:cicero/tusculanae-disputationes'),
        ('Thom. ST', 'work:thomas-aquinas/summa-theologiae'),
        ('Avic. Shifa', 'work:ibn-sina/kitab-al-shifa'),
        ('Maim. Guide', 'work:maimonides/guide-for-the-perplexed'),
        ('BSB', 'work:shankara/brahmasutrabhashya'),
        ('MMK', 'work:nagarjuna/mulamadhyamakakarika'),
        ('KrV', 'work:kant/kritik-der-reinen-vernunft'),
        ('KpV', 'work:kant/kritik-der-praktischen-vernunft'),
        ('KU', 'work:kant/kritik-der-urteilskraft'),
        ('WdL', 'work:hegel/wissenschaft-der-logik'),
        ('Arist. Poet.', 'work:aristotle/poetics'),
        ('Arist. Cael.', 'work:aristotle/de-caelo'),
        ('Pl. Soph.', 'work:plato/sophist'),
        ('Maim. Millot', 'work:maimonides/millot-ha-higgayon'),
        ('Leibniz, Théodicée', 'work:leibniz/theodicee'),
        ('Gal. Nat. Fac.', 'work:galen/on-the-natural-faculties'),
        ('Biruni Ind.', 'work:al-biruni/india'),
        ('Suhr. Ishraq', 'work:suhrawardi/hikmat-al-ishraq'),
        ('Sadra Asfar', 'work:mulla-sadra/al-asfar-al-arbaa'),
        ('Spinoza Eth.', 'work:spinoza/ethica'),
        ('Hume Tr.', 'work:david-hume/treatise-of-human-nature'),
      ]) {
        expect(
          resolveCitationWorkId(HistoricalDictionaryCitation(work: work, ref: '1')),
          expected,
          reason: work,
        );
      }

      // TSV exports for registered dictionaries and resolved primary citations.
      final dictsTsv = exportHistoricalDictionariesTsv(laToDe);
      expect(dictsTsv, startsWith('id\ttitle\tauthor\tyear\tsource_language\t'));
      expect(dictsTsv, contains('ingerslev-la-de\t'));
      final citesTsv = exportResolvedCitationsTsv([
        const HistoricalDictionaryCitation(work: 'Gal. Nat. Fac.', ref: 'I.2'),
      ]);
      expect(citesTsv, startsWith('work\tref\tresolved_work_id\tquote\tedition\n'));
      expect(citesTsv, contains('Gal. Nat. Fac.\tI.2\twork:galen/on-the-natural-faculties\t'));
    },
  );

  test(
    'searchLexiconLemmas supports exact, folded, wildcard, POS filter, and distinct senses without tripping listsPlaces',
    () {
      final lex = _sampleLexicon();
      expect(listsPlaces(lex), isFalse);

      final exact = searchLexiconLemmas(lex, 'ratio');
      expect(exact.total, 1);
      expect(exact.hits.single.lemma, 'ratio');
      expect(exact.hits.single.senseCount, 2);
      expect(exact.hits.single.senses.map((s) => s.id), ['I', 'II']);

      final wildcard = searchLexiconLemmas(lex, 'rat*');
      expect(wildcard.total, 1);
      expect(wildcard.hits.single.lemma, 'ratio');

      final posFiltered = searchLexiconLemmas(lex, 'rat*', pos: 'verb');
      expect(posFiltered.total, 0);

      final posMatched = searchLexiconLemmas(lex, 'int*', pos: 'noun');
      expect(posMatched.total, 1);
      expect(posMatched.hits.single.lemma, 'intellectus');
    },
  );

  test('searchLexiconSenses finds individual senses by gloss/definition and filters by POS', () {
    final lex = _sampleLexicon();
    final byMeaning = searchLexiconSenses(lex, 'understanding');
    expect(byMeaning.total, greaterThanOrEqualTo(1));
    expect(byMeaning.hits.first.lemma, 'intellectus');
    expect(byMeaning.hits.first.sense.id, '1');

    final bySense2 = searchLexiconSenses(lex, 'judgment');
    expect(bySense2.total, 1);
    expect(bySense2.hits.single.lemma, 'ratio');
    expect(bySense2.hits.single.sense.id, 'II');

    final wrongPos = searchLexiconSenses(lex, 'judgment', pos: 'verb');
    expect(wrongPos.total, 0);
  });

  test('SCH-08 resolves expanded abbreviations and exports register and citations as Markdown', () {
    expect(historicalDictionaryRegister.length, greaterThanOrEqualTo(51));
    expect(lookupHistoricalDictionaries(query: 'freytag'), isNotEmpty);
    expect(lookupHistoricalDictionaries(query: 'sen 1841'), isNotEmpty);
    expect(lookupHistoricalDictionaries(query: 'barb 1886'), isNotEmpty);
    expect(lookupHistoricalDictionaries(query: 'zenker'), isNotEmpty);
    expect(lookupHistoricalDictionaries(query: 'vullers'), hasLength(greaterThanOrEqualTo(2)));
    expect(lookupHistoricalDictionary('pape-1864-ocr')?.targetLanguage, 'de');
    expect(lookupHistoricalDictionary('bretschneider-1840-ocr')?.targetLanguage, 'la');
    expect(lookupHistoricalDictionary('alexandre-1861-ocr')?.targetLanguage, 'fr');
    expect(lookupHistoricalDictionary('quicherat-1892-ocr')?.targetLanguage, 'fr');
    expect(lookupHistoricalDictionary('radak-shorashim')?.sourceLanguage, 'he');
    expect(lookupHistoricalDictionary('sefer-hearukh')?.sourceLanguage, 'he');
    expect(lookupHistoricalDictionary('steingass-1882-en-ar-ocr')?.targetLanguage, 'ar');
    final prose =
        'Cf. Alex. DA 82; Eriug. Periph. I.441; Lucr. DRN II.216; Dign. PS V; Bhartr. VP II; '
        'Ghaz. Mustasfa I; TIE 12; Sen. Ep. 95; Alcin. Did. 10; Grosset. Luce 1; '
        'Max. Amb. 7; Pal. Triads III.2; Eckh. BgT 1; Cusa Coni. I.11; Cusa VD 6; Cusa NA 1; '
        'Bruno Causa V; Luth. SA 18; Berk. Princ. 3; Montesq. EL XI.6; Nietz. Z II; '
        'Wittg. PU 66; Heid. SZ 32; Gad. WM 2; Haberm. TKH I; Derr. Gram. I; Lev. TI I; Rawls TJ 40; '
        'Arist. SE 166a6; Plat. Euthyphr. 10a; Cic. Top. 2; Burid. Phys. VIII; Grot. IBP I.1; '
        'Desc. Disc. IV; Locke TT II.8; Mill Lib. I; Peirce CP 5.171; Kripke NN I.';
    final cites = extractInlineDictionaryCitations(prose);
    final resolvedIds = [for (final c in cites) resolveCitationWorkId(c)];
    expect(
      resolvedIds,
      containsAll([
        'work:alexander-of-aphrodisias/de-anima',
        'work:john-scottus-eriugena/periphyseon',
        'work:lucretius/de-rerum-natura',
        'work:dignaga/pramanasamuccaya',
        'work:bhartrhari/vakyapadiya',
        'work:al-ghazali/al-mustasfa',
        'work:spinoza/tractatus-de-intellectus-emendatione',
        'work:seneca/epistulae-morales',
        'work:alcinous/didaskalikos',
        'work:robert-grosseteste/de-luce',
        'work:maximus-confessor/ambigua',
        'work:gregory-palamas/triads',
        'work:meister-eckhart/buch-der-goettlichen-troestung',
        'work:nicholas-of-cusa/de-coniecturis',
        'work:nicholas-of-cusa/de-visione-dei',
        'work:nicholas-of-cusa/de-li-non-aliud',
        'work:giordano-bruno/de-la-causa',
        'work:martin-luther/de-servo-arbitrio',
        'work:george-berkeley/principles-of-human-knowledge',
        'work:montesquieu/esprit-des-lois',
        'work:nietzsche/zarathustra',
        'work:ludwig-wittgenstein/philosophical-investigations',
        'work:martin-heidegger/sein-und-zeit',
        'work:hans-georg-gadamer/wahrheit-und-methode',
        'work:habermas/theorie-des-kommunikativen-handelns',
        'work:derrida/de-la-grammatologie',
        'work:emmanuel-levinas/totalite-et-infini',
        'work:john-rawls/a-theory-of-justice',
        'work:aristotle/sophistici-elenchi',
        'work:plato/euthyphro',
        'work:cicero/topica',
        'work:jean-buridan/quaestiones-in-physicam',
        'work:hugo-grotius/de-iure-belli-ac-pacis',
        'work:descartes/discours-de-la-methode',
        'work:john-locke/two-treatises-of-government',
        'work:john-stuart-mill/on-liberty',
        'work:charles-sanders-peirce/collected-papers',
        'work:saul-kripke/naming-and-necessity',
      ]),
    );

    final dictMd = exportHistoricalDictionariesMarkdown(
      lookupHistoricalDictionaries(sourceLanguage: 'la', targetLanguage: 'de'),
    );
    expect(dictMd, contains('# Historical Dictionary Register'));
    expect(dictMd, contains('`georges`'));

    final citeMd = exportResolvedCitationsMarkdown(cites);
    expect(citeMd, contains('# Resolved Historical Dictionary Citations'));
    expect(citeMd, contains('`work:john-scottus-eriugena/periphyseon`'));
    expect(citeMd, contains('`work:martin-heidegger/sein-und-zeit`'));
  });
}
