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
}
