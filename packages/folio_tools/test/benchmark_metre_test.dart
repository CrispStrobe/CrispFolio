import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/benchmark_metre.dart' as bench;

void main() {
  group('annotated Latin verse', () {
    for (final (ref, text, gold, elisions) in bench.latin) {
      test('$ref has the annotated five feet and elision positions', () {
        final scan = scanLatinHexameter(text, ref: ref);
        expect(scan.resolved, isTrue, reason: scan.unresolvedReason);
        expect(bench.scheme(scan), gold, reason: scan.formattedPattern);
        expect(scan.elisions.map((e) => e.fromWord), elisions);
        final active = 12 + 'D'.allMatches(gold).length;
        expect(scan.syllables.where((s) => !s.elided), hasLength(active));
        expect(scan.feet.last.syllables.last.quantity, SyllableQuantity.anceps);
        final cut = scan.suggestedCaesura;
        if (cut != null) {
          expect(cut.foot, anyOf(3, 4));
          expect(elisions, isNot(contains(cut.wordIndex)));
          expect(scan.feet[cut.foot - 1].syllables.length, greaterThan(cut.offset));
        }
        final plain = bench.unmarked(text);
        final other = scanLatinHexameter(plain, ref: ref);
        expect(other.sourceText, plain);
        expect(other.elisions.map((e) => e.fromWord), elisions);
      });
    }
  });

  group('annotated Greek verse', () {
    for (final entry in bench.greek.entries) {
      test('${entry.key} manual positions agree with the independent scheme', () {
        final scan = bench.manualGreek(entry.key);
        expect(scan.resolved, isTrue, reason: scan.unresolvedReason);
        expect(scan.language, 'grc');
        expect(scan.provenance, ScanProvenance.manual);
        expect(bench.scheme(scan), entry.value);
        final data = jsonDecode(jsonEncode(scan.toJson())) as Map<String, Object?>;
        final restored = HexameterLineScan.fromJson(data);
        expect(restored.formattedPattern, scan.formattedPattern);
        expect(restored.sourceText, scan.sourceText);
        expect(restored.caesuraFoot, scan.caesuraFoot);
        expect(restored.caesuraOffset, scan.caesuraOffset);
        expect(restored.patternWithCaesura, scan.patternWithCaesura);
        expect(() => scanLatinHexameter(scan.sourceText), throwsFormatException);
      });
    }

    test('extreme rhythms and internal word breaks', () {
      expect(bench.manualGreek('Il.1.1').caesuraFoot, 3);
      expect(bench.manualGreek('Od.1.1').caesuraFoot, 3);
      expect(bench.manualGreek('Il.1.1').caesuraOffset, 1);
      expect(bench.manualGreek('Od.1.1').caesuraOffset, 2);
      expect(bench.manualGreek('Od.1.1').patternWithCaesura, contains('—◡ ‖ ◡'));
      expect(bench.manualGreek('Il.23.221').syllables, hasLength(12));
      expect(bench.manualGreek('Od.1.1').syllables, hasLength(17));
    });
  });

  test('missing Greek predictions have no accuracy and never use Latin', () {
    expect(bench.scoreGreek({})['accuracy_on_submitted'], isNull);
    final partial = bench.scoreGreek({'Il.1.1': 'DDSDD'});
    expect(partial['coverage'], 1 / bench.greek.length);
    expect(partial['accuracy_on_submitted'], 1);
    expect(bench.scoreGreek(bench.greek)['coverage'], 1);
    final wrong = bench.scoreGreek({'Il.1.2': 'DDDDD'});
    expect(wrong['accuracy_on_submitted'], 0);
    expect(wrong['errors_by_foot'], [0, 1, 0, 1, 0]);
    expect(wrong['incorrect'], ['Il.1.2']);
    expect(() => bench.scoreGreek({'Il.1.2': 'X'}), throwsFormatException);
    expect(() => bench.scoreGreek({'unknown': 'DDDDD'}), throwsFormatException);
  });

  test('report distinguishes annotated and unmarked inputs and prose controls', () {
    final report = bench.scoreLatin();
    expect(report['lines'], hasLength(21));
    expect(report['exact_scheme_accuracy'], 1);
    expect(report['exact_elision_accuracy'], 1);
    expect(report['prose_false_positive_rate'], lessThan(1));
    expect(bench.scoreLatin(plain: true)['lines'], hasLength(bench.latin.length));
    expect(bench.unmarked('Mūsa, mihī'), 'Musa, mihi');
  });
}
