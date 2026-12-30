/// Targeted regressions for a pinned edition. These are development examples,
/// selected after inspecting the ranker, not an estimate of held-out accuracy.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

const _digest = 'd10027a601590ce4da92e6f24e93384d4d324c1475ee99092100c0bd0ce9f2e9';

// Absolute edition token, expected reading, CAMeL class and (when verbal) mood.
// The same stem يحصل occurs with both governing particles in this edition.
const _checks = [
  (33, 'أَنْ', 'conj_sub', null),
  (34, 'أَبُثَّ', 'verb', 's'),
  (178, 'إِلَّا', 'part_restrict', null),
  (457, 'إِنَّمَا', 'part_restrict', null),
  (463, 'بُدَّ', 'noun', null),
  (468, 'مَا', 'part_interrog', null),
  (469, 'هِيَ', 'pron', null),
  (472, 'أَنَّ', 'conj_sub', null), // before العلم
  (553, 'يَحْصُلْ', 'verb', 'j'),
  (735, 'يَتَحَرَّكْ', 'verb', 'j'),
  (745, 'يَكُنْ', 'verb', 'j'), // already correct
  (1052, 'يَتَيَسَّرْ', 'verb', 'j'),
  (1658, 'يَحْصُلْ', 'verb', 'j'),
  (1827, 'أَنْ', 'conj_sub', null),
  (1828, 'يَكُونَ', 'verb', 's'),
  (3785, 'تَسْتَحْكِمْ', 'verb', 'j'),
  (4365, 'أَبْحَثَ', 'verb', 's'),
  (6071, 'يَحْصُلَ', 'verb', 's'),
  (10060, 'تَقُولَ', 'verb', 's'),
  (10852, 'يُقَالَ', 'verb', 's'),
  (11041, 'يَجْعَلَنَا', 'verb', 's'),
];

// Follow-up sample from later passages. Keep all readings in
// the denominator. The requested mood is checked even for identical spellings.
const _sample = [
  (5825, 'يَسْتَعْمِلْهُ', 'j'),
  (6429, 'يَبْقَ', 'j'),
  (7270, 'يُرْزَقْ', 'j'),
  (7656, 'يَعْلَمْ', 'j'),
  (7666, 'يَفْهَمْهَا', 'j'),
  (7702, 'يُجَرِّبْهُ', 'j'),
  (9503, 'يَكُنْ', 'j'),
  (9974, 'يَأْلَفُوهُ', 'j'),
  (10126, 'يُصِبْهُمَا', 'j'),
  (10385, 'يُعْرَفْ', 'j'),
  (10551, 'أُجَرِّبْهُ', 'j'),
  (6096, 'تَعْلَمَ', 's'),
  (6161, 'تَعْرِفَ', 's'),
  (6670, 'يَطَّلِعَ', 's'),
  (7532, 'يُجَاوِزَ', 's'),
  (9094, 'يُعَظِّمَ', 's'),
  (9321, 'يَكُونَ', 's'),
  (9802, 'يُقِرَّ', 's'),
  (10003, 'يَكُونَ', 's'),
  (10075, 'يَكُونَ', 's'),
  (10540, 'يُكَذِّبَ', 's'),
];

// Other occurrences reviewed while developing the construction rules.
const _related = [
  (282, 'أَطَّلِعَ', 's', 'a'),
  (1817, 'يَطَّلِعْ', 'j', 'a'),
  (4587, 'يَفْهَمُواْ', 'j', 'a'),
  (4721, 'يَفْهَمُواْ', 'j', 'a'),
  (5487, 'يَعْرِفْ', 'j', 'a'),
  (6110, 'تَعْرِفَ', 's', 'a'),
  (7215, 'يُرْزَقْ', 'j', 'p'),
  (7297, 'يُرْزَقْ', 'j', 'p'),
];

void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Supply the Munqidh .folio.gz file');
  final bytes = Uint8List.fromList(gzip.decode(File(args.single).readAsBytesSync()));
  if (sha256.convert(bytes).toString() != _digest) {
    throw const FormatException('Different edition or candidates. Review token offsets first.');
  }
  final book = Pack.open(bytes);
  final layer = book.layer('camelCandidates')!;
  var stored = 0, ranked = 0;
  for (final (token, form, pos, mood) in _checks) {
    final list = decodeArabicCandidates(layer.value(token));
    bool matches(Json c) =>
        c['diac'] == form && c['pos'] == pos && (mood == null || c['mod'] == mood);
    if (matches(list.first)) stored++;
    final candidate = arabicCandidates(book, token, list, modern: false).candidates.first;
    if (matches(candidate)) {
      ranked++;
    } else {
      stderr.writeln(
        '${book.refs[book.passageOf(token)]} #$token expected $form $pos $mood, got $candidate',
      );
    }
  }
  stdout.writeln('Selected cases ${_checks.length}, stored first $stored, classical first $ranked');
  if (ranked != _checks.length) exitCode = 1;

  var available = 0, correct = 0, original = 0;
  for (final (token, form, mood) in _sample) {
    final list = decodeArabicCandidates(layer.value(token));
    bool matches(Json c) => c['diac'] == form && c['pos'] == 'verb' && c['mod'] == mood;
    if (list.any(matches)) available++;
    if (matches(list.first)) original++;
    final reading = arabicCandidates(book, token, list, modern: false).candidates.first;
    if (matches(reading)) {
      correct++;
    } else {
      stdout.writeln(
        '${book.refs[book.passageOf(token)]} #$token expected $form ($mood), got ${reading["diac"]} (${reading["mod"]})',
      );
    }
  }
  stdout.writeln(
    'Follow-up verbs ${_sample.length}, available $available, stored first $original, classical first $correct',
  );
  if (correct != _sample.length) exitCode = 1;

  var related = 0;
  for (final (token, form, mood, voice) in _related) {
    final list = decodeArabicCandidates(layer.value(token));
    final reading = arabicCandidates(book, token, list, modern: false).candidates.first;
    if (reading['diac'] == form && reading['mod'] == mood && reading['vox'] == voice) {
      related++;
    } else {
      stderr.writeln(
        '${book.refs[book.passageOf(token)]} #$token expected $form ($mood, $voice), got $reading',
      );
    }
  }
  stdout.writeln('Related occurrences ${_related.length}, classical first $related');
  if (related != _related.length) exitCode = 1;
}
