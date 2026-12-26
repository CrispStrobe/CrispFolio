import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/evaluate_pauses.dart';

void main() {
  test('all seven marked breaks are available in both modes', () {
    expect(pauses.map((row) => row.ref).toSet(), hasLength(7));
    for (final row in pauses) {
      for (final mixed in [false, true]) {
        expect(checkPause(row, mixed: mixed)['candidate'], isTrue, reason: row.ref);
      }
    }
  });

  test('Monro and Britannica primary breaks rank first in both modes', () {
    expect(additionalPauses, hasLength(4));
    for (final row in additionalPauses) {
      for (final mixed in [false, true]) {
        final score = checkPause(row, mixed: mixed);
        for (final key in ['foot', 'position', 'candidate', 'standard', 'contextual']) {
          expect(score[key], isTrue, reason: '${row.ref} $key mixed=$mixed');
        }
      }
    }
  });

  test('a displayed alternative preserves the original and punctuation', () {
    const line = 'O passi graviora, dabit deus his quoque finem';
    final scan = scanLatinHexameter(line);
    final cut = scan.caesuraCandidates.singleWhere((c) => c.wordIndex == 2);
    expect(scan.showCaesura(cut), 'O passi graviora, ‖ dabit deus his quoque finem');
    expect(scan.sourceText, line);
    expect(
      () => scan.showCaesura((foot: 3, offset: 1, after: 1, wordIndex: 99)),
      throwsArgumentError,
    );
  });
}
