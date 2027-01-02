/// Targeted regressions for a pinned edition. These are development examples,
/// selected after inspecting the ranker, not an estimate of held-out accuracy.
library;

import 'dart:convert';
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
  if (args.isEmpty || args.length > 2) {
    throw ArgumentError('Supply the original Munqidh .folio.gz and optionally its ranked copy');
  }
  final bytes = Uint8List.fromList(gzip.decode(File(args.first).readAsBytesSync()));
  final digest = sha256.convert(bytes).toString();
  if (digest == '83ce8b01cdd83ebb660324219c25e204e98ca6bec9d0b0f912eaa49999452192' &&
      args.length == 1) {
    final edition = Pack.open(bytes);
    for (final (token, diac, cas) in const [
      (458, 'مَطْلُوبِي', 'n'),
      (459, 'العِلْمُ', 'n'),
      (467, 'العِلْمِ', 'g'),
      (473, 'العِلْمَ', 'a'),
    ]) {
      final forms = decodeArabicCandidates(edition.layer('camelCandidates')!.value(token));
      final selected = arabicReadingPreview(edition, token, forms).reading;
      if (selected?['diac'] != diac ||
          selected?['cas'] != cas ||
          selected?['pos'] != 'noun' ||
          selected?['num'] != 's') {
        throw FormatException('Unexpected reading for 1.8 token $token: $selected');
      }
    }
    for (final (token, diac) in const [
      (1060, 'يُمْكِنْ'),
      (2077, 'عَالَمِ'),
      (2312, 'يُوَفَّقْ'),
      (6553, 'أُدَرِّسَ'),
      (7149, 'يُعَبِّرَ'),
      (7561, 'عَالَمِ'),
      (10540, 'يَكْذِبَ'),
    ]) {
      final forms = decodeArabicCandidates(edition.layer('camelCandidates')!.value(token));
      final selected = arabicReadingPreview(edition, token, forms).reading;
      if (selected?['diac'] != diac) {
        throw FormatException('Unexpected reading for token $token: $selected');
      }
    }
    stdout.writeln(
      'Published Munqidh nominal clause, repeated nouns and reviewed contrasts verified',
    );
    return;
  }
  if (digest != _digest) {
    throw const FormatException('Different edition or candidates. Review token offsets first.');
  }
  var book = Pack.open(bytes);
  if (args.length == 2) {
    final rankedBytes = Uint8List.fromList(gzip.decode(File(args.last).readAsBytesSync()));
    final rankedBook = Pack.open(rankedBytes);
    final hints = rankedBook.layer(classicalLayer);
    if (hints == null || rankedBook.tokenCount != book.tokenCount) {
      throw const FormatException('Expected an aligned classical ranking layer');
    }
    final values = List.generate(book.tokenCount, hints.value);
    final rebuilt = (PackBuilder.from(book)..layer(classicalLayer, values)).build();
    if (sha256.convert(rebuilt) != sha256.convert(rankedBytes)) {
      throw const FormatException('Ranked copy differs beyond the classical layer');
    }
    var checked = 0, uncovered = 0;
    final text = book.layer('text')!, candidates = book.layer('camelCandidates')!;
    for (var i = 0; i < values.length; i++) {
      final raw = candidates.value(i);
      final forms = raw.isEmpty ? const <Json>[] : decodeArabicCandidates(raw);
      final dart = forms.isEmpty ? null : arabicReadingPreview(book, i, forms).reading;
      if (values[i].isEmpty) {
        if (dart != null &&
            forms.indexOf(dart) !=
                forms.indexWhere(
                  (f) => compatibleArabicReading(text.value(i), f['diac'] as String),
                )) {
          uncovered++;
          if (uncovered <= 20) stderr.writeln('Dart only at $i ${text.value(i)} ${dart["diac"]}');
        }
        continue;
      }
      final record = jsonDecode(values[i]) as List;
      final index = record.first as int;
      final expected = forms[index];
      if (!identical(dart, expected) ||
          values[i] != classicalSuggestion(book, i, index, expected, record.last as String)) {
        throw FormatException('Invalid suggestion or disagreement with Dart at token $i');
      }
      if (!identical(arabicReadingPreview(rankedBook, i, forms).reading, expected)) {
        throw FormatException('Native choice was not reproduced at token $i');
      }
      checked++;
    }
    if (checked == 0) throw const FormatException('No native rankings to verify');
    stdout.writeln('Native choices reproduced: $checked, Dart-only changes: $uncovered');
    book = rankedBook;
  }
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

  // Reviewed nominal clauses. Check the actual vocalization as well as case.
  const subjects = {
    473: 'العِلْمَ',
    474: 'اليَقِينِيَّ',
    525: 'العَشَرَةَ',
    1137: 'الكَشْفَ',
    1199: 'اللَّٰهَ',
    2153: 'القُوَّةَ',
    2670: 'الدِّينَ',
    2714: 'الإِسْلَامَ',
    3106: 'الطَّبِيعَةَ',
    3960: 'الدَّمَ',
    4332: 'العَقْلَ',
    4865: 'النُّصُوصَ',
    7884: 'النُّبُوَّةَ',
    8273: 'اليَقِينَ',
    8391: 'القَلْبَ',
    8516: 'الأَدْوِيَةَ',
    8554: 'السُّجُودَ',
    9550: 'الرُّجُوعَ',
    10924: 'العَالِمَ',
    10945: 'المَعْصِيَةَ',
  };
  var before = 0, after = 0;
  for (final entry in subjects.entries) {
    final list = decodeArabicCandidates(layer.value(entry.key));
    bool matches(Json c) => c['diac'] == entry.value && c['cas'] == 'a';
    if (matches(list.first)) before++;
    final reading = arabicCandidates(book, entry.key, list, modern: false).candidates.first;
    if (matches(reading)) {
      after++;
    } else {
      stderr.writeln('#${entry.key} expected ${entry.value}, got $reading');
    }
  }
  stdout.writeln(
    'Nominal clauses ${subjects.length}, stored first $before, classical first $after',
  );
  if (after != subjects.length) exitCode = 1;

  const senses = {
    0: ('بِسْمِ', 'ٱِسْم'),
    1: ('اللَّٰهِ', 'اللَّٰه'),
    2: ('الرَّحْمَٰنِ', 'رَحْمَٰن'),
    3: ('الرَّحِيمِ', 'رَحِيم'),
    1087: ('بِحُكْمِ', 'حُكْم'),
    1090: ('بِحُكْمِ', 'حُكْم'),
    2777: ('ذِكْرِ', 'ذِكْر'),
    3396: ('ذِكْرِ', 'ذِكْر'),
    6022: ('بِذِكْرِ', 'ذِكْر'),
    7084: ('بِذِكْرِ', 'ذِكْر'),
    8810: ('بِذِكْرِ', 'ذِكْر'),
    2045: ('العَالَمَ', 'عَالَم'),
    2420: ('العَالَمِ', 'عَالَم'),
    4162: ('العَالِمِ', 'عَالِم'),
    10858: ('العَالِمَ', 'عَالِم'),
  };
  var resolved = 0;
  for (final entry in senses.entries) {
    final list = decodeArabicCandidates(layer.value(entry.key));
    final reading = arabicCandidates(book, entry.key, list, modern: false).candidates.first;
    if (reading['diac'] == entry.value.$1 && reading['lex'] == entry.value.$2) {
      resolved++;
    } else {
      stderr.writeln('#${entry.key} expected ${entry.value}, got $reading');
    }
  }
  stdout.writeln('Lexical readings ${senses.length}, classical first $resolved');
  if (resolved != senses.length) exitCode = 1;

  const constructs = {
    106: 'أَقَاوِيلِ',
    114: 'نَشْرِ',
    430: 'طَلَبِ',
    431: 'حَقِيقَةِ',
    460: 'بِحَقَائِقِ',
    465: 'طَلَبِ',
    466: 'حَقِيقَةِ',
    1464: 'تَشْوِيشِ',
    1465: 'أَهْلِ',
    1520: 'تَلْبِيسَاتِ',
    1521: 'أَهْلِ',
    1587: 'اِسْتِخْرَاجِ',
    1588: 'تَنَاقُضَاتِ',
    3778: 'أَسْرَارِ',
    3779: 'عُلُومِ',
    9663: 'أَسْبَابِ',
    9664: 'ضُعْفِ',
    9817: 'كَعَزْلِ',
    9820: 'إِدْرَاكِ',
    9824: 'إِدْرَاكِ',
    10227: 'بِنُورِ',
    10931: 'سَبِيلِ',
  };
  var genitives = 0;
  for (final entry in constructs.entries) {
    final list = decodeArabicCandidates(layer.value(entry.key));
    final reading = arabicCandidates(book, entry.key, list, modern: false).candidates.first;
    if (reading['diac'] == entry.value &&
        reading['cas'] == 'g' &&
        reading['lex'] == list.first['lex']) {
      genitives++;
    } else {
      stderr.writeln('#${entry.key} expected ${entry.value}, got $reading');
    }
  }
  stdout.writeln('Construct nouns ${constructs.length}, classical first $genitives');
  if (genitives != constructs.length) exitCode = 1;

  // Paired adverb and complement readings, including attached pronouns.
  const adverbials = {
    25: 'أَمَّا',
    26: 'بَعْدُ',
    53: 'مَعَ',
    54: 'تَبَايُنِ',
    117: 'مَعَ',
    118: 'كَثْرَةِ',
    125: 'بَعْدَ',
    126: 'طُولِ',
    132: 'بَعْدَ',
    133: 'الوُقُوفِ',
    441: 'بَيْنَ',
    483: 'مَعَهُ',
    622: 'بَعْدَ',
    623: 'حُصُولِ',
    1032: 'عِنْدَ',
    1372: 'بَعْدَ',
    1373: 'مُفَارَقَتِهِ',
    1947: 'بَعْدَ',
    1948: 'فَهْمِهِ',
    2437: 'بَعْدَ',
    2438: 'فَهْمِهَا',
    2495: 'مَعَ',
    2496: 'تَدْقِيقِهِم',
    2937: 'عِنْدَ',
    2938: 'أَهْلِ',
    3013: 'قَبْلَ',
    3014: 'الاِنْتِهَاءِ',
    3321: 'بَيْنَ',
    3322: 'الإِسْلَامِ',
    4541: 'بَعْدَ',
    4542: 'الحِكَايَةِ',
    4664: 'مَعَهُم',
    4841: 'عِنْدَ',
    4842: 'وُجُودِ',
    5195: 'بَيْنَ',
    5196: 'الخَلْقِ',
    5328: 'بَيْنَ',
    5329: 'الخَلْقِ',
    6891: 'بَعْدَ',
    6892: 'الفَرَاغِ',
    6953: 'مَعَ',
    7980: 'بَعْدَ',
    7981: 'الفَهْمِ',
    9986: 'عِنْدَ',
    9987: 'رُكُودِ',
    10272: 'بَيْنَ',
    10273: 'الزَّوَالِ',
    10274: 'وَبَيْنَ',
    10275: 'كَوْنِ',
  };
  var paired = 0, baseline = 0;
  for (final entry in adverbials.entries) {
    final list = decodeArabicCandidates(layer.value(entry.key));
    if (list.first['diac'] == entry.value) baseline++;
    final reading = arabicCandidates(book, entry.key, list, modern: false).candidates.first;
    if (reading['diac'] == entry.value) {
      paired++;
    } else {
      stderr.writeln('#${entry.key} expected ${entry.value}, got $reading');
    }
  }
  stdout.writeln(
    'Adverbials ${adverbials.length}, stored first $baseline, classical first $paired',
  );
  if (paired != adverbials.length) exitCode = 1;

  // Check person and case in the same preview used by the sentence view.
  const particles = {
    183: 'أَنَّهُ',
    538: 'أَنِّي',
    731: 'أَنَّهُ',
    762: 'أَنَّهُ',
    973: 'أَنَّهَا',
    1265: 'فَإِنَّهَا',
    1306: 'أَنَّهُم',
    1334: 'أَنَّهُم',
    1381: 'أَنَّهُ',
    2917: 'بِأَنَّهُ',
    2951: 'أَنَّهُ',
    2966: 'أَنَّهُم',
    2971: 'أَنَّهَا',
    2976: 'لَٰكِنَّهُم',
    3098: 'أَنَّهَا',
    3292: 'إِنَّهُ',
    3548: 'أَنَّهُ',
    3828: 'أَنَّهَا',
    3967: 'أَنَّهُ',
    4142: 'أَنَّهُ',
    4229: 'أَنَّهُ',
    4577: 'أَنَّهُم',
    4958: 'لِأَنَّهُ',
    5214: 'أَنَّهُ',
    5259: 'أَنَّهُ',
    5410: 'أَنَّهُ',
    5433: 'أَنِّي',
    5800: 'أَنَّهُم',
    5949: 'أَنَّهُ',
    6255: 'أَنَّهُ',
    6356: 'أَنِّي',
    7639: 'أَنَّهُ',
    7648: 'أَنَّهُ',
    7829: 'أَنَّهَا',
    8203: 'أَنَّهُ',
    8865: 'أَنَّهُ',
    9616: 'أَنَّهُ',
    9736: 'وَأَنَّنَا',
    9884: 'أَنَّهُ',
    10484: 'أَنِّي',
    10690: 'أَنَّهُ',
    10767: 'أَنَّهُ',
    10838: 'أَنَّهُ',
  };
  var storedParticles = 0, parsed = 0;
  for (final entry in particles.entries) {
    final list = decodeArabicCandidates(layer.value(entry.key));
    if (list.first['diac'] == entry.value) storedParticles++;
    final preview = arabicReadingPreview(book, entry.key, list);
    final split = preview.split;
    final firstPerson = const {538, 5433, 6356, 9736, 10484}.contains(entry.key);
    if (preview.form == entry.value &&
        split != null &&
        split.pronounCase == 'accusative' &&
        split.person == (firstPerson ? '1st person' : '3rd person') &&
        [?split.prefix, split.host, split.suffix].join() == entry.value) {
      parsed++;
    } else {
      stderr.writeln('#${entry.key} expected ${entry.value}, got $preview');
    }
  }
  stdout.writeln(
    'Particles ${particles.length}, stored form $storedParticles, classical with pronoun $parsed',
  );
  if (parsed != particles.length) exitCode = 1;

  // Score entire phrases. An identical spelling with the wrong class
  // or case is still a miss. Distal demonstratives have unspecified case.
  const phrases = {
    575: 'عَلَى هَٰذَا الوَجْهِ',
    899: 'فِي تِلْكَ الحَالَةِ',
    1097: 'مِنْ ذَٰلِكَ المَرَضِ',
    1245: 'مِنْ هَٰذِهِ الحِكَايَاتِ',
    1289: 'مِنْ هَٰذَا المَرَضِ',
    1759: 'مِنْ ذَٰلِكَ الحَقِّ',
    1929: 'فِي هَٰذِهِ الأَوْقَاتِ',
    2497: 'فِي هَٰذَا العِلْمِ',
    2629: 'فِي تِلْكَ العُلُومِ',
    2748: 'فِي هَٰذِهِ العُلُومِ',
    2962: 'فِي هَٰذَا العِلْمِ',
    3187: 'فِي هَٰذِهِ المَسَائِلِ',
    3281: 'مِنْ هَٰذِهِ المَسَائِلِ',
    3764: 'عَنْ هَٰذِهِ الآفَةِ',
    4651: 'إِلَى هَٰذِهِ الدَّرَجَةِ',
    5127: 'فِي ذَٰلِكَ المِيزَانِ',
    5984: 'مِنْ هَٰذِهِ العُلُومِ',
    6531: 'وَفِي هَٰذَا الشَّهْرِ',
    7353: 'مِنْ هَٰذَا الكَلَامِ',
    9163: 'إِلَى هَٰذَا الحَدِّ',
    9202: 'فِي هَٰذَا الوَقْتِ',
    9508: 'فِي هَٰذِهِ العُزْلَةِ',
    9518: 'عَنْ تِلْكَ الأَحْوَالِ',
    9556: 'فِي ذَٰلِكَ الزَّمَانِ',
    9689: 'فِي هَٰذِهِ الرِّسَالَةِ',
    9908: 'إِلَى هَٰذَا الحَدِّ',
    9961: 'عَلَى هَٰذَا الجِنْسِ',
    10052: 'مِنْ هَٰذَا القَبِيلِ',
    10329: 'فِي ذَٰلِكَ الوَقْتِ',
    10333: 'فِي ذَٰلِكَ الثَّوْبِ',
    10340: 'فِي ذَٰلِكَ الوَقْتِ',
    10743: 'فِي هَٰذَا الزَّمَانِ',
    10815: 'عَنْ هَٰذَا المَحْظُورِ',
  };
  var storedPhrases = 0, correctPhrases = 0;
  for (final entry in phrases.entries) {
    var original = true, correct = true;
    for (final (offset, form) in entry.value.split(' ').indexed) {
      final token = entry.key + offset;
      final list = decodeArabicCandidates(layer.value(token));
      bool matches(Json c) =>
          c['diac'] == form &&
          switch (offset) {
            0 => c['pos'] == 'prep',
            1 =>
              c['pos'] == 'pron_dem' &&
                  c['cas'] == (const {'ذَٰلِكَ', 'تِلْكَ'}.contains(form) ? 'u' : 'g'),
            _ => c['pos'] == 'noun' && c['cas'] == 'g',
          };
      if (!matches(list.first)) original = false;
      final reading = arabicReadingPreview(book, token, list).reading;
      if (reading == null || !matches(reading)) {
        stderr.writeln('#$token expected $form in ${entry.value}, got $reading');
        correct = false;
      }
    }
    if (original) storedPhrases++;
    if (correct) correctPhrases++;
  }
  stdout.writeln(
    'Demonstrative phrases ${phrases.length}, stored $storedPhrases, classical $correctPhrases',
  );
  if (correctPhrases != phrases.length) exitCode = 1;

  // Class matters even when the displayed Arabic is unchanged.
  final clauses = {
    for (final token in [
      1701,
      2627,
      3329,
      3537,
      4015,
      4213,
      5830,
      7368,
      7711,
      8213,
      8216,
      8399,
      8986,
      9124,
      9400,
    ])
      token: ('مَنْ', 'pron_rel', 'مَنْ'),
    for (final token in [
      1991,
      2219,
      2567,
      2633,
      3609,
      3762,
      3931,
      4009,
      4012,
      4020,
      4613,
      4956,
      4980,
      5072,
      6454,
      8047,
      8802,
      9542,
      9843,
      10486,
      10531,
      10830,
      10879,
      10896,
    ])
      token: ('وَإِنْ', 'conj_sub', 'إِنْ'),
    7367: ('وَمِنْهُم', 'prep', 'مِنْ'),
    8212: ('يُضِلُّ', 'verb', 'أَضَلّ'),
    8215: ('وَيَهْدِي', 'verb', 'هَدَى'),
    9399: ('تُنْذِرُ', 'verb', 'أَنْذَر'),
    // Retain genuine questions and emphatic particles.
    10196: ('مَنْ', 'part_interrog', 'مَنْ'),
    10358: ('مَنْ', 'part_interrog', 'مَنْ'),
    1198: ('إِنَّ', 'verb_pseudo', 'إِنَّ'),
    8941: ('وَإِنَّ', 'verb_pseudo', 'إِنَّ'),
  };
  var storedClauses = 0, correctClauses = 0;
  for (final entry in clauses.entries) {
    final list = decodeArabicCandidates(layer.value(entry.key));
    bool matches(Json c) => (c['diac'], c['pos'], c['lex']) == entry.value;
    if (matches(list.first)) storedClauses++;
    final reading = arabicReadingPreview(book, entry.key, list).reading;
    if (reading != null && matches(reading)) {
      correctClauses++;
    } else {
      stderr.writeln('#${entry.key} expected ${entry.value}, got $reading');
    }
  }
  stdout.writeln(
    'Clause targets ${clauses.length}, stored $storedClauses, classical $correctClauses',
  );
  if (correctClauses != clauses.length) exitCode = 1;

  // Assess whole phrases, including identical spellings of relative pronouns.
  const quantified = {
    261: 'عَنْ عَقِيدَةِ كُلِّ فِرْقَةٍ',
    2674: 'بِإِنْكَارِ كُلِّ عِلْمٍ مَنْسُوبٍ',
    4917: 'إِلَى غَيْرِ القِبْلَةِ',
    6017: 'عَنْ غَيْرِ اللَّٰهِ',
    9458: 'عَلَى رَأْسِ كُلِّ مِئَةٍ',
    180: 'وَكُلُّ فَرِيقٍ',
    185: 'وَكُلُّ حِزْبٍ',
    250: 'فِي كُلِّ مَظْلِمَةٍ',
    254: 'عَلَى كُلِّ مُشْكِلَةٍ',
    418: 'كُلُّ مَوْلُودٍ',
    571: 'كُلَّ مَا',
    592: 'وَكُلُّ عِلْمٍ',
    1898: 'مِنْ غَيْرِ اِسْتِعَانَةٍ',
    2537: 'فِي كُلِّ صِنَاعَةٍ',
    2559: 'لِكُلِّ صِنَاعَةٍ',
    2906: 'كُلَّ إِنْسَانٍ',
    3333: 'فِي كُلِّ مَا',
    3440: 'فِي كُلِّ عَصْرٍ',
    3535: 'عَلَى كُلِّ مَنْ',
    3598: 'فِي غَيْرِ مَا',
    4670: 'فِي كُلِّ مَا',
    4875: 'فِي كُلِّ وَاقِعَةٍ',
    6343: 'غَيْرُ خَالِصَةٍ',
    7458: 'وَكُلُّ إِدْرَاكٍ مِنْ الإِدْرَاكَاتِ',
    7851: 'فِي كُلِّ أَلْفِ سَنَةٍ',
    8583: 'لِكُلِّ وَاحِدٍ',
    9033: 'غَيْرَ صَحِيحَةٍ',
    9749: 'لِكُلِّ عَالِمٍ',
  };
  var quantifiedCorrect = 0;
  for (final entry in quantified.entries) {
    var correct = true;
    for (final (offset, form) in entry.value.split(' ').indexed) {
      final token = entry.key + offset;
      final list = decodeArabicCandidates(layer.value(token));
      final reading = arabicReadingPreview(book, token, list).reading;
      if (reading?['diac'] != form ||
          (form == 'أَلْفِ' && reading?['pos'] != 'noun_num') ||
          (const {'مَا', 'مَنْ'}.contains(form) && reading?['pos'] != 'pron_rel')) {
        stderr.writeln('#$token expected $form in ${entry.value}, got $reading');
        correct = false;
      }
    }
    if (correct) quantifiedCorrect++;
  }
  stdout.writeln('Quantified phrases ${quantified.length}, classical $quantifiedCorrect');
  if (quantifiedCorrect != quantified.length) exitCode = 1;

  const direction = {4895: 'n', 4910: 'g', 4919: 'g', 4977: 'g', 4997: 'g', 5005: 'g'};
  var correctDirections = 0;
  for (final entry in direction.entries) {
    final token = entry.key;
    final reading = arabicReadingPreview(
      book,
      token,
      decodeArabicCandidates(layer.value(token)),
    ).reading;
    if (reading?['lex'] == 'قِبْلَة' &&
        reading?['pos'] == 'noun' &&
        reading?['cas'] == entry.value) {
      correctDirections++;
    } else {
      stderr.writeln('#$token expected direction of prayer, got $reading');
    }
  }
  stdout.writeln('Prayer direction ${direction.length}, classical $correctDirections');
  if (correctDirections != direction.length) exitCode = 1;
}
