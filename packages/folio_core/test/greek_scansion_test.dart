import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  // Iliad 6.85. Word divisions from David Chamberlain, Hypotactic,
  // https://hypotactic.com/latin/iliad6.html (CC BY 4.0), punctuation removed.
  test('the contextual break can follow περ without replacing the standard reading', () {
    final scan = scanGreekHexameter('καὶ μάλα τειρόμενοί περ ἀναγκαίη γὰρ ἐπείγει');
    expect(scan.suggestedCaesura?.after, 7);
    expect(scan.contextualCaesura?.after, 8);
    expect(scan.caesuraCandidates, hasLength(2));
    expect(scan.suggestedCaesura?.wordIndex, 2);
  });

  const opening = 'μῆνιν ἄειδε θεὰ Πηληϊάδεω Ἀχιλῆος';

  test('mixed mode abstains without changing accepted readings', () {
    const prose = 'ἄνθρωπος τῷ ἀνθρώπῳ πρὸς αὐτοὺς εἶπεν';
    expect(scanGreekHexameter(prose).resolved, isTrue);
    final rejected = scanGreekHexameter(prose, mixedText: true);
    expect(rejected.resolved, isFalse);
    expect(rejected.syllables, isEmpty);
    expect(rejected.suggestedCaesura, isNull);
    final accepted = scanGreekHexameter(opening, mixedText: true);
    expect(accepted.resolved, isTrue);
    expect(accepted.toJson(), scanGreekHexameter(opening).toJson());
  });

  // Hypotactic, David Chamberlain (CC BY 4.0), Iliad 17, row 17.
  // https://hypotactic.com/latin/iliad17.html — markup and punctuation removed.
  test('mixed mode retains a word-final lengthening in a dactylic line', () {
    const line = 'μή σε βάλω ἀπὸ δὲ μελιηδέα θυμὸν ἕλωμαι';
    final scan = scanGreekHexameter(line, mixedText: true);
    expect(scan.firstFourScheme, 'DDDD');
    expect(scan.feet[4].kind, FootKind.dactyl);
    expect(scan.suggestedCaesura?.after, 7);
    expect(scan.toJson(), scanGreekHexameter(line).toJson());
  });

  test('mixed mode screens all-spondee and weak single-dactyl fits', () {
    for (final line in ['ω ' * 12, 'ω ε ε ${'ω ' * 10}', '${'ω ' * 9}ε ε ω ω']) {
      expect(scanGreekHexameter(line).resolved, isTrue);
      expect(scanGreekHexameter(line, mixedText: true).resolved, isFalse);
    }
    const strong = 'ω ω ω ω ω ω ω ω ω ε ε ωω';
    expect(scanGreekHexameter(strong, mixedText: true).resolved, isTrue);
  });

  test('Iliad 1.1 preserves hiatus and reads final epsilon omega together', () {
    for (final line in [opening, String.fromCharCodes(decompose(opening))]) {
      final scan = scanGreekHexameter(line, ref: 'Il.1.1');
      expect(scan.sourceText, line);
      expect(scan.language, 'grc');
      expect(scan.provenance, ScanProvenance.automatic);
      expect(scan.firstFourScheme, 'DDSD');
      expect(scan.feet[4].kind, FootKind.dactyl);
      expect(scan.feet.last.pattern, '—×');
      expect(scan.caesuraFoot, 3);
      expect(scan.syllables[9].text, 'ϊ');
      expect(scan.syllables[11].text, 'εω');
      expect(scan.syllables[11].wordIndex, 3);
      expect(HexameterLineScan.fromJson(scan.toJson()).toJson(), scan.toJson());
    }
  });

  test('Odyssey 1.1 allows correption of moi before a vowel', () {
    final scan = scanGreekHexameter('ἄνδρα μοι ἔννεπε μοῦσα πολύτροπον ὃς μάλα πολλά');
    expect(scan.firstFourScheme, 'DDDD');
    expect(scan.feet[4].kind, FootKind.dactyl);
    expect(scan.syllables.first.byPosition, isTrue);
    expect(scan.syllables[2].quantity, SyllableQuantity.short);
  });

  test('rejects mixed scripts and abstains on fragments and impossible quantities', () {
    expect(() => scanGreekHexameter('$opening arma'), throwsFormatException);
    for (final line in ['', 'λόγος', '$opening\n$opening', 'ε ' * 12, 'ω' * 17]) {
      final scan = scanGreekHexameter(line);
      expect(scan.resolved, isFalse);
      expect(scan.unresolvedReason, isNotEmpty);
      expect(scan.feet, isEmpty);
    }
  });
}
