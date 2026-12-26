import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  group('DID-05 Latin hexameter scansion layer', () {
    test('Greek names and Latin quantities preserve the marked word break', () {
      // Vergil, Aen. 6 and 7. Source marks credited in docs/HEXAMETER.md.
      final theseus = scanLatinHexameter('infelix Theseus Phlegyasque miserrimus omnis');
      expect(theseus.suggestedCaesura, (foot: 3, offset: 1, after: 5, wordIndex: 1));
      final trojan = scanLatinHexameter('sanguine Troiano et Rutulo dotabere virgo');
      expect(trojan.suggestedCaesura, (foot: 3, offset: 1, after: 6, wordIndex: 2));
    });

    test('mixed text screening allows regular verse and respects explicit lengths', () {
      expect(
        scanLatinHexameter(
          'Arma virumque cano Troiae qui primus ab oris',
          mixedText: true,
        ).resolved,
        isTrue,
      );
      expect(scanLatinHexameter(List.filled(12, 'mā').join(' '), mixedText: true).resolved, isTrue);
      const prose = 'Hi omnes lingua institutis legibus inter se';
      expect(scanLatinHexameter(prose).resolved, isTrue);
      expect(scanLatinHexameter(prose, mixedText: true).resolved, isFalse);
    });

    test('Latin glides, hiatus and contracted ui stay distinct', () {
      for (final (word, count) in [
        ('coniunx', 2),
        ('coniunctus', 3),
        ('Troes', 2),
        ('Troezena', 3),
        ('Priameia', 5),
        ('euntis', 3),
        ('cuique', 2),
        ('cuiquam', 2),
        ('cuivis', 2),
        ('Iulus', 3),
        ('Iuppiter', 3),
        ('Proteus', 2),
        ('deus', 2),
      ]) {
        expect(scanLatinHexameter(word).syllables, hasLength(count), reason: word);
      }
      expect(scanLatinHexameter('alta Iulus').elisions, hasLength(1));
      expect(scanLatinHexameter('alta Iuppiter').elisions, isEmpty);
    });

    test('Ovid preserves hiatus in Priameia and the diphthong in Troezena', () {
      // Metamorphoses 13 and 15, after the first recall evaluation.
      for (final (text, scheme) in [
        ('Troia simul Priamusque cadunt Priameia coniunx', 'DDDD'),
        ('clara parens haec est dicet Priameia coniunx', 'DSSD'),
        ('est prope Pittheam tumulus Troezena sine ullis', 'DSDS'),
        ('Pittheam profugo curru Troezena petebam', 'SDSS'),
      ]) {
        final scan = scanLatinHexameter(text);
        expect(scan.firstFourScheme, scheme, reason: text);
        expect(scan.feet[4].kind, FootKind.dactyl, reason: text);
      }
    });

    test('a supported monosyllabic ending survives mixed screening', () {
      final scan = scanLatinHexameter(
        'quod si tantus amor menti si tanta cupido est',
        mixedText: true,
      );
      expect(scan.resolved, isTrue);
      expect(scan.firstFourScheme, 'SDSS');
      expect(scan.suggestedCaesura, (foot: 3, offset: 1, after: 6, wordIndex: 3));
    });

    test('a stop before a liquid across a word boundary closes the syllable', () {
      expect(scanLatinHexameter('dedit rursus').syllables[1].byPosition, isTrue);
      expect(scanLatinHexameter('patris').syllables.first.byPosition, isFalse);
      expect(scanLatinHexameter('alta trahit').syllables[1].byPosition, isFalse);
    });

    test('nine mixed-text regressions retain the annotated feet', () {
      // Hypotactic, CC BY 4.0, sources and transformations in docs/HEXAMETER.md.
      for (final (text, expected) in [
        ('hactenus antiquo signis fulgentibus aere', 'DSSSD'),
        ('scire dedit referam tota notissima Cypro', 'DDSSD'),
        ('aeternis chalybis nodis et carcere Ditis', 'SDSSD'),
        ('Peliacisque dedit rursus geminare cavernis', 'DDSDD'),
        ('nutrimenta dedit rapuitque in fomite flammam', 'SDDSD'),
        ('post tergum nodis fremet horridus ore cruento', 'SSDDD'),
        ('crudelis aras traiectaque pectora ferro', 'SSSDD'),
        ('non licuit finis Italos fataliaque arva', 'DSDSD'),
        ('nexantem nodis seque in sua membra plicantem', 'SSSDD'),
      ]) {
        final scan = scanLatinHexameter(text, mixedText: true);
        expect(scan.resolved, isTrue, reason: text);
        expect(scan.firstFourScheme, expected.substring(0, 4), reason: text);
        expect(scan.feet[4].kind, FootKind.dactyl, reason: text);
      }
    });

    test('a weak double spondee does not establish a verse', () {
      expect(scanLatinHexameter('Eodem die naves in portum venerunt').resolved, isFalse);
      final marked = scanLatinHexameter(List.filled(12, 'mā').join(' '));
      expect(marked.resolved, isTrue);
      expect(marked.feet[4].kind, FootKind.spondee);
    });

    test('competing breaks are read-only and manual choices remain authoritative', () {
      final scan = scanLatinHexameter('Arma virumque canō Trōiae quī prīmus ab ōrīs');
      expect(scan.caesuraCandidates.map((c) => c.foot), [3, 4]);
      expect(scan.caesuraCandidates, contains(scan.contextualCaesura));
      expect(() => scan.caesuraCandidates.clear(), throwsUnsupportedError);
      final manual = parseManualHexameter(
        ref: 'a',
        sourceText: scan.sourceText,
        annotation: '-uu|-uu|--|-//-|-uu|-x',
      );
      expect(manual.caesuraFoot, 4);
      expect(manual.contextualCaesura, isNull);
    });

    test('possessive suas retains two vowels and lexical hints allow third-foot breaks', () {
      expect(scanLatinHexameter('suas').syllables, hasLength(2));
      expect(scanLatinHexameter('suadet').syllables, hasLength(2));
      final line = scanLatinHexameter('At regina gravi iamdudum saucia cura');
      expect(line.firstFourScheme, 'SDSS');
      expect(line.suggestedCaesura?.wordIndex, 2);
      expect(scanLatinHexameter('regĭna').syllables[1].quantity, SyllableQuantity.short);
    });

    test('manual breaks count active syllables and reject ambiguous marks', () {
      HexameterLineScan read(String third) => parseManualHexameter(
        ref: '1',
        sourceText: 'verse',
        annotation: '-uu|-uu|$third|--|-uu|-x',
      );
      for (final bad in ['//-uu', '-uu‖', '-//u‖u', '‿//-uu', '-uu//‿']) {
        expect(read(bad).resolved, isFalse, reason: bad);
      }
      final early = read('-‿//uu'), late = read('-u‖u');
      expect(early.caesuraOffset, 1);
      expect(late.caesuraOffset, 2);
      expect(early.formattedPattern, late.formattedPattern);
      expect(early.patternWithCaesura, contains('— ‖ ◡◡'));
      expect(late.patternWithCaesura, contains('—◡ ‖ ◡'));
      final old = HexameterLineScan.fromJson(late.toJson()..remove('caesuraOffset'));
      expect(old.caesuraFoot, 3);
      expect(old.patternWithCaesura, old.formattedPattern);
      final corrupt = HexameterLineScan.fromJson(late.toJson()..['caesuraOffset'] = 999);
      expect(corrupt.caesuraOffset, isNull);
      expect(corrupt.patternWithCaesura, late.formattedPattern);
    });

    test('manual annotations without a caesura never acquire one', () {
      final line = parseManualHexameter(
        ref: '1',
        sourceText: 'Arma virumque cano Troiae qui primus ab oris',
        annotation: '-uu|-uu|--|--|-uu|-x',
      );
      expect(line.suggestedCaesura, isNull);
      expect(line.caesuraFoot, isNull);
    });

    test('separates hiatus from contracted pairs in unmarked epic', () {
      for (final (word, count) in [
        ('aer', 2),
        ('aere', 3),
        ('aetas', 2),
        ('Danaum', 3),
        ('aurum', 2),
        ('coercuit', 4),
        ('coeptis', 2),
        ('Teucria', 3),
        ('deinde', 2),
        ('cui', 1),
        ('huic', 1),
        ('fuit', 2),
      ]) {
        expect(scanLatinHexameter(word).syllables, hasLength(count), reason: word);
      }
    });

    test('glides do not consume marked short vowels or a following nucleus', () {
      for (final (word, count) in [
        ('sanguine', 3),
        ('lingua', 2),
        ('suadent', 2),
        ('sua', 2),
        ('persuādet', 3),
        ('subiectis', 3),
        ('coniugis', 3),
        ('quia', 2),
        ('abiete', 3),
        ('abĭete', 4),
      ]) {
        expect(scanLatinHexameter(word).syllables, hasLength(count), reason: word);
      }
      expect(scanLatinHexameter('sanguine').syllables.first.byPosition, isTrue);
      expect(scanLatinHexameter('subiectis').syllables.first.byPosition, isTrue);
    });

    test('ambiguous aere allows bronze if the air reading cannot fit', () {
      final scan = scanLatinHexameter('aere cavo clipeum, magni gestamen Abantis');
      expect(scan.resolved, isTrue);
      expect(scan.syllables.first.text, 'ae');
      expect(scan.suggestedCaesura?.foot, 3);
    });
    test(
      'parses manually annotated Vergil Aeneid 1.1–3 with caesurae, elisions, and unresolved lines',
      () {
        final line1 = parseManualHexameter(
          ref: '1.1',
          sourceText: 'Arma virumque canō, Trōiae quī prīmus ab ōrīs',
          annotation: '- u u | - u u | - // - | - - | - u u | - x',
        );
        expect(line1.resolved, isTrue);
        expect(line1.provenance, ScanProvenance.manual);
        expect(line1.feet, hasLength(6));
        expect(line1.firstFourScheme, 'DDSS');
        expect(line1.caesuraFoot, 3);
        expect(line1.formattedPattern, '—◡◡ | —◡◡ | —— | —— | —◡◡ | —×');

        // Aeneid 1.3 has two elisions: multum ille et -> mult' ill' et.
        final line3 = parseManualHexameter(
          ref: '1.3',
          sourceText: 'lītora, multum ille et terrīs iactātus et altō',
          annotation: '- u u | - ‿ - ‿ | - // - | - - | - u u | - x',
          elisions: const [
            ElisionMark(fromWord: 1, toWord: 2, elidedText: 'multum', followingText: 'ille'),
            ElisionMark(fromWord: 2, toWord: 3, elidedText: 'ille', followingText: 'et'),
          ],
        );
        expect(line3.resolved, isTrue);
        expect(line3.elisions, hasLength(2));
        expect(line3.firstFourScheme, 'DSSS');

        // Malformed / incomplete annotation must be marked unresolved explicitly.
        final bad = parseManualHexameter(
          ref: '1.bad',
          sourceText: 'Arma virumque cano',
          annotation: '- u u | - u u',
        );
        expect(bad.resolved, isFalse);
        expect(bad.unresolvedReason, contains('Expected 6 hexameter feet'));

        // JSON round-trip preserves all fields.
        final decoded = HexameterLineScan.fromJson(
          jsonDecode(jsonEncode(line3.toJson())) as Map<String, Object?>,
        );
        expect(decoded.formattedPattern, line3.formattedPattern);
        expect(decoded.elisions, hasLength(2));
      },
    );

    test('vocalic i and pronoun hiatus preserve the marked third-foot cut', () {
      // Vergil, Aen. 1.376 and 5.239. Source marks credited in docs/HEXAMETER.md.
      for (final mixed in [false, true]) {
        for (final line in [
          'Troiae nomen iit diversa per aequora vectos',
          'dixit eumque imis sub fluctibus audiit omnis',
        ]) {
          final scan = scanLatinHexameter(line, mixedText: mixed);
          expect(scan.suggestedCaesura, (foot: 3, offset: 1, after: 6, wordIndex: 2), reason: line);
        }
      }
      expect(scanLatinHexameter('alta iit').elisions, hasLength(1));
      expect(scanLatinHexameter('alta iitque').elisions, hasLength(1));
      expect(scanLatinHexameter('alta Iuppiter').elisions, isEmpty);
      expect(scanLatinHexameter('eumque').syllables, hasLength(3));
      expect(scanLatinHexameter('eundem').syllables, hasLength(3));
      expect(scanLatinHexameter('Eumenides').syllables.first.text, 'Eu');
    });

    test('Troia allows hiatus without forcing it in an ambiguous reading', () {
      for (final mixed in [false, true]) {
        final regular = scanLatinHexameter(
          'praedam adservabant huc undique Troia gaza',
          mixedText: mixed,
        );
        expect(regular.feet[4].kind, FootKind.dactyl);
        expect(regular.syllables.where((s) => s.wordIndex == 4), hasLength(3));
        final glide = scanLatinHexameter('Troia Criniso conceptum flumine mater', mixedText: mixed);
        expect(glide.feet.first.kind, FootKind.spondee);
        final marked = scanLatinHexameter(
          'Trōiă nunc placida compostus pace quiescit',
          mixedText: mixed,
        );
        expect(marked.suggestedCaesura, (foot: 3, offset: 1, after: 7, wordIndex: 2));
      }
    });

    test('Latin ligatures preserve glyphs, elisions and displayed breaks', () {
      for (final word in ['cælum', 'Ætas', 'pœna', 'Œta']) {
        final syllables = scanLatinHexameter(word).syllables;
        expect(syllables, hasLength(2), reason: word);
        expect(syllables.first.quantity, SyllableQuantity.long);
      }
      final cut = scanLatinHexameter('quæ ætate').elisions.single;
      expect(cut.elidedText, 'quæ');
      expect(cut.followingText, 'ætate');
      const text = 'Arma virumque cano, Troiæ qui primus ab oris';
      for (final mixed in [false, true]) {
        final scan = scanLatinHexameter(text, mixedText: mixed);
        expect(scan.sourceText, text);
        expect(
          scan.formattedPattern,
          scanLatinHexameter(text.replaceAll('æ', 'ae')).formattedPattern,
        );
        expect(
          scan.showCaesura(scan.suggestedCaesura!),
          'Arma virumque cano, ‖ Troiæ qui primus ab oris',
        );
      }
    });

    test('short particles still lengthen by position in verse', () {
      final line = scanLatinHexameter('et late diffusus in omnis undique partis', mixedText: true);
      expect(line.firstFourScheme, 'SSDS');
      expect(line.syllables.first.byPosition, isTrue);
      expect(line.syllables.first.quantity, SyllableQuantity.long);
      expect(
        scanLatinHexameter(
          'Tunc accesserunt ad eum ab Jerosolymis scribæ',
          mixedText: true,
        ).resolved,
        isFalse,
      );
    });

    test('quantity hints respect ambiguous endings and improve mixed screening', () {
      for (final (text, feet) in [
        ('at dimissa anima corpus caret undique sensu', 'SDSD'),
        ('aut extrinsecus aut ipsa tellure coorta', 'SDSS'),
        ('sancta ad vos anima atque istius inscia culpae', 'SDSS'),
        ('invitique oculi lacrimis maduere coactis', 'SDDD'),
        ('venturi discrimen habent periere latebrae', 'SSDD'),
      ]) {
        for (final mixed in [false, true]) {
          final scan = scanLatinHexameter(text, mixedText: mixed);
          expect(scan.firstFourScheme, feet, reason: text);
        }
      }
      for (final text in [
        'nomen ejus omnes qui credunt in eum Adhuc',
        'sunt oculi eorum et cognoverunt eum et ipse',
        'At illi manus injecerunt in eum et tenuerunt',
      ]) {
        expect(scanLatinHexameter(text, mixedText: true).resolved, isFalse, reason: text);
      }
    });

    test('eu distinguishes ordinary hiatus from particles and interjections', () {
      for (final word in ['deum', 'meus', 'deus']) {
        expect(scanLatinHexameter(word).syllables, hasLength(2), reason: word);
      }
      for (final word in ['ceu', 'heu', 'neu', 'seu', 'heus']) {
        expect(scanLatinHexameter(word).syllables, hasLength(1), reason: word);
      }
    });

    test('qu is one consonant and initial consonantal i prevents elision', () {
      final aqua = scanLatinHexameter('ăqua');
      expect(aqua.syllables.first.byPosition, isFalse);
      expect(aqua.syllables.first.quantity, SyllableQuantity.short);
      expect(scanLatinHexameter('alta iacent').elisions, isEmpty);
      expect(scanLatinHexameter('alta īre').elisions, hasLength(1));
      expect(scanLatinHexameter('alta hora').elisions, hasLength(1));
      final decomposed = scanLatinHexameter('a\u0304');
      expect(decomposed.syllables.single.quantity, SyllableQuantity.long);
      expect(decomposed.sourceText, 'a\u0304');
    });

    test('automatically scans Latin hexameters with elision and marks prose unresolved', () {
      final aen1 = scanLatinHexameter('Arma virumque canō, Trōiae quī prīmus ab ōrīs', ref: '1.1');
      expect(aen1.resolved, isTrue);
      expect(aen1.suggestedCaesura, (foot: 3, offset: 1, after: 7, wordIndex: 2));
      expect(aen1.provenance, ScanProvenance.automatic);
      expect(aen1.feet, hasLength(6));
      expect(aen1.feet[4].kind, FootKind.dactyl);
      expect(aen1.firstFourScheme, 'DDSS');

      final aen3 = scanLatinHexameter('lītora, multum ille et terrīs iactātus et altō', ref: '1.3');
      expect(aen3.resolved, isTrue);
      expect(aen3.elisions, hasLength(2));
      expect(aen3.elisions.first.elidedText, 'multum');
      expect(aen3.elisions[1].elidedText, 'ille');
      expect(aen3.firstFourScheme, 'DSSS');

      // Short prose fragment must return resolved == false, never fabricate feet.
      final prose = scanLatinHexameter('Gallia est omnis divisa in partes tres', ref: 'prose.1');
      expect(prose.resolved, isFalse);
      expect(prose.unresolvedReason, isNotEmpty);

      expect(
        () => scanLatinHexameter('An English sentence', language: 'en'),
        throwsFormatException,
      );

      // The Latin entry point still rejects Greek.
      expect(
        () =>
            scanLatinHexameter('μῆνιν ἄειδε θεὰ Πηληϊάδεω Ἀχιλῆος', ref: 'Il.1.1', language: 'grc'),
        throwsFormatException,
      );
    });

    test('attaches scansion as a separate Pack annotation layer without mutating source text', () {
      final info = PackInfo(
        id: 'aeneid-sample',
        title: 'Aeneis',
        author: 'Vergilius',
        language: 'la',
        licence: Licence.known.firstWhere((l) => l.id == 'CC0-1.0'),
        attribution: 'Public Domain',
        source: 'https://example.org/aeneid',
      );
      final builder = PackBuilder(info);
      builder
        ..passage('1.1')
        ..token('Arma', after: ' ')
        ..token('virumque', after: ' ')
        ..token('canō,', after: ' ')
        ..token('Trōiae', after: ' ')
        ..token('quī', after: ' ')
        ..token('prīmus', after: ' ')
        ..token('ab', after: ' ')
        ..token('ōrīs')
        ..passage('1.2')
        ..token('Italiam');
      final original = Pack.open(builder.build());

      final scan = parseManualHexameter(
        ref: '1.1',
        sourceText: original.passageText(0),
        annotation: '- u u | - u u | - // - | - - | - u u | - x',
      );
      final withLayer = Pack.open(attachScansionLayer(original, [scan]));

      // Source text is strictly unchanged.
      expect(withLayer.passageText(0), original.passageText(0));
      final loaded = scansionOf(withLayer, 0);
      expect(loaded, isNotNull);
      expect(loaded!.resolved, isTrue);
      expect(loaded.firstFourScheme, 'DDSS');
      expect(loaded.caesuraFoot, 3);
      expect(loaded.caesuraOffset, 1);
      expect(loaded.patternWithCaesura, scan.patternWithCaesura);

      final second = scanLatinHexameter(original.passageText(1), ref: '1.2');
      final edited = Pack.open(attachScansionLayer(withLayer, [second]));
      final again = Pack.open(attachScansionLayer(edited, [second]));
      expect(scansionOf(again, 0)!.provenance, ScanProvenance.manual);
      expect(scansionOf(again, 1)!.resolved, isFalse);
      expect(again.annotations.where((a) => a.type == scansionAnnotationType), hasLength(2));
    });
  });
}
