import 'dart:convert';

import 'package:folio_core/folio_core.dart';

const chainBankId = 'arabic-chainbank-v1.3';

// The ordinal is part of ChainBank's source identifier, not the spelling.
// Scope editorial forms to the exact CSV and source entry. The separate
// adjective and the broader method/way sense do not inherit this plural.
const _chainCsv = 'bcf3a4f15f7ea5edba24ade243196ecd04dd3b80afaadaaf80464571e6e38e7c';
const _road = 'cb-e786c2d21f197e518a2edfd8c61f5255';
const _roads = 'طُرُقٌ';

/// Hide the source ordinal in the headword, keeping it in the evidence.
String arabicDisplayLemma(CompactLexicalJson entry) {
  final lemma = entry['lemma'] as String;
  final source = entry['source'] as CompactLexicalJson?;
  if (source?['id'] != chainBankId || source?['sha256'] != _chainCsv) return lemma;
  return lemma.replaceFirst(RegExp(r'_[123]$'), '');
}

String? arabicPluralEvidence(CompactLexicalJson entry) {
  if (entry['id'] != _road ||
      entry['lemma'] != 'طَرِيق_1' ||
      entry['pos'] != 'noun' ||
      entry['root'] != 'طرق' ||
      entry['reference'] != 'chainbank_v1.3.csv:36131') {
    return null;
  }
  final source = entry['source'] as CompactLexicalJson?;
  if (source?['id'] != chainBankId || source?['sha256'] != _chainCsv) return null;
  return 'Lane, Arabic-English Lexicon · طَرِيق · $_roads';
}

/// The host authenticates the TSV with the matching compact dictionary.
/// Retain one row per entry and only one reverse index, even for many vowels.
class ArabicPrincipalForms {
  ArabicPrincipalForms._();

  final _byId = <String, String>{};
  final _byForm = <String, List<String>>{};
  int get length => _byId.length;

  static Future<ArabicPrincipalForms> parse(String text) async {
    final rows = const LineSplitter().convert(text).iterator;
    if (!rows.moveNext() || rows.current != 'id\tlemma\tpast\tpresent\timperative\tplural') {
      throw const FormatException('Invalid principal forms header');
    }
    final table = ArabicPrincipalForms._();
    final validId = RegExp(r'^cb-[a-f0-9]{32}$');
    var previous = '';
    while (rows.moveNext()) {
      final fields = rows.current.split('\t');
      final id = fields.first;
      if (fields.length != 6 ||
          !validId.hasMatch(id) ||
          id.compareTo(previous) <= 0 ||
          fields[1].isEmpty ||
          fields.skip(2).every((s) => s.isEmpty)) {
        throw const FormatException('Invalid principal form or duplicate identifier');
      }
      previous = id;
      table._byId[id] = rows.current;
      final keys = <String>{};
      for (final surface in _variants(fields)) {
        final key = _surfaceKey(surface);
        if (key.isEmpty || !isArabicWord(surface)) {
          throw const FormatException('Empty or non-Arabic form');
        }
        if (keys.add(key)) (table._byForm[key] ??= []).add(id);
      }
      // Yield regularly even on platforms without background isolates.
      if (table.length % 1500 == 0) await Future<void>.delayed(Duration.zero);
    }
    if (table.length == 0) throw const FormatException('Empty principal forms');
    return table;
  }

  static Iterable<String> _variants(List<String> fields) =>
      fields.skip(2).where((s) => s.isNotEmpty).expand((s) => s.split('|'));

  Map<String, List<String>> formsFor(CompactLexicalJson entry) {
    if (arabicPluralEvidence(entry) != null) {
      return const {
        'plural': [_roads],
      };
    }
    final fields = _byId[entry['id']]?.split('\t');
    if (fields == null) return const {};
    if (fields[1] != entry['lemma'] ||
        (entry['source'] as CompactLexicalJson)['id'] != chainBankId) {
      throw const FormatException('Forms and dictionary disagree');
    }
    const names = ['past', 'present', 'imperative', 'plural'];
    return {
      for (var i = 0; i < names.length; i++)
        if (fields[i + 2].isNotEmpty) names[i]: fields[i + 2].split('|'),
    };
  }

  // The TSV preserves source order for vowels and shadda. Only decomposed
  // hamza and madda need composition before the vowel-insensitive index.
  static final _seatMarks = RegExp(r'[\u0653-\u0655]');
  static String _surfaceKey(String surface) =>
      compactLexicalFold('ar', _seatMarks.hasMatch(surface) ? compose(surface) : surface);

  /// Exact generated readings precede folded readings. No collapse by lemma.
  Map<String, bool> parents(String word, {bool fold = true}) {
    final exact = <String, bool>{}, others = <String, bool>{};
    final canonical = compose(word);
    final ids = _byForm[compactLexicalFold('ar', canonical)];
    if (ids != null) {
      for (final id in ids) {
        final variants = _variants(_byId[id]!.split('\t'));
        if (variants.any((form) => form == word || compose(form) == canonical)) {
          exact[id] = true;
        } else if (fold) {
          others[id] = false;
        }
      }
    }
    return {...exact, ...others};
  }

  /// Combine source forms with the small set of possible generated parents.
  /// Root lookups use the pack's own paginated postings exclusively.
  Future<CompactLexicalPage> lookup(
    CompactLexicalPack pack,
    String word, {
    bool fold = true,
    int offset = 0,
    int limit = 5,
  }) async {
    if (pack.source.id != chainBankId || offset < 0 || limit < 1 || limit > 1000) {
      throw ArgumentError('Expected ChainBank v1.3 and a valid page');
    }
    final ids = parents(word, fold: fold);
    final numbered = <CompactLexicalJson>[];
    if (pack.source.sha256 == _chainCsv && isArabicWord(word) && !word.contains('_')) {
      // Some groups have _2 or _3 with no _1. Never stop at the first gap.
      for (var n = 1; n <= 3; n++) {
        numbered.addAll(
          await pack.lookup('ar', '${word}_$n', field: CompactLexicalQuery.lemma, fold: fold),
        );
      }
    }
    final road =
        pack.source.sha256 == _chainCsv &&
        (word == _roads || fold && compactLexicalFold('ar', word) == 'طرق');
    if (ids.isEmpty && numbered.isEmpty && !road) {
      return pack.lookupPage('ar', word, fold: fold, offset: offset, limit: limit);
    }
    final direct = [...await pack.lookup('ar', word, fold: fold), ...numbered];
    final byId = {for (final e in direct) e['id'] as String: e};
    if (road && !byId.containsKey(_road)) {
      final item = await pack.entryById(_road);
      if (item != null && arabicPluralEvidence(item) != null) {
        byId[_road] = {...item, 'match': word == _roads ? 'editorial' : 'editorial-folded'};
      }
    }
    final ordered = <String>{
      for (final entry in byId.entries)
        if (entry.value['match'] == 'exact') entry.key,
      if (byId[_road]?['match'] == 'editorial') _road,
      for (final e in ids.entries)
        if (e.value) e.key,
      ...byId.keys,
      ...ids.keys,
    };
    final entries = <CompactLexicalJson>[];
    for (final id in ordered.skip(offset).take(limit)) {
      final item = byId[id] ?? await pack.entryById(id);
      if (item == null) throw const FormatException('Missing parent in dictionary');
      // An attested headword wins ties with a generated reading.
      if (ids.containsKey(id) && item['match'] != 'exact' && (ids[id]! || !byId.containsKey(id))) {
        formsFor(item);
        item['match'] = ids[id]! ? 'generated' : 'generated-folded';
      }
      entries.add(item);
    }
    return CompactLexicalPage(entries, ordered.length, offset);
  }
}

// Matches the explicit class set in CrispNLP's arabic_dictionary.cpp.
final _masdar = RegExp(
  r'^derives:(?:masdar_m|n_masdar|n_verb(?:_(?:i|ii|iii|iv|v|vi|vii|viii|ix|x|!))?|n_quad_verb_(?:i|iv))$',
  caseSensitive: false,
);

/// Preserve each derivational edge as evidence. Class membership alone
/// cannot establish that a noun is the maṣdar of a particular verb sense.
Future<List<CompactLexicalJson>> arabicMasdarCandidates(
  CompactLexicalPack pack,
  CompactLexicalJson parent,
) async {
  if (pack.source.id != chainBankId ||
      parent['pos'] != 'verb' ||
      parent['root'] == '' ||
      (parent['source'] as CompactLexicalJson)['id'] != chainBankId) {
    return const [];
  }
  final result = <CompactLexicalJson>[];
  for (final edge in (parent['relations'] as List<Object?>).cast<CompactLexicalJson>()) {
    if (edge['targetPos'] != 'noun' || !_masdar.hasMatch(edge['kind'] as String)) continue;
    final child = await pack.entryById(edge['target'] as String);
    if (child != null && child['root'] == parent['root'] && child['pos'] == 'noun') {
      result.add(edge);
    }
  }
  return result;
}

/// Suggestions for the learner table only. Keep the complete list from
/// [arabicMasdarCandidates] alongside it for inspecting the source.
List<String> arabicMasdarDisplay(CompactLexicalJson entry, List<CompactLexicalJson> links) {
  final all = links.map((edge) => edge['targetLemma'] as String).toSet();
  if (all.length < 2) return all.toList();
  final preferred = _commonMasdars[(entry['lemma'], entry['root'])];
  if (preferred != null) {
    final supported = preferred.where(all.contains).toList();
    if (supported.isNotEmpty) return supported;
  }
  // The mīm pattern also produces place and time nouns. When ordinary
  // candidates exist keep mīm-only alternatives under Source evidence.
  final ordinary = {
    for (final edge in links)
      if (edge['kind'].toString().toLowerCase() != 'derives:masdar_m')
        edge['targetLemma'] as String,
  };
  return (ordinary.isEmpty ? all : ordinary).toList();
}

// Editorial preferences for ambiguous groups, keyed by vocalized lemma
// and root. Never add a new link or transfer one across homographs.
const _commonMasdars = <(String, String), Set<String>>{
  ('قَرَأ', 'قرأ'): {'قِرَاءَة'},
  ('قَال', 'قول'): {'قَوْل'},
  ('لَعِب', 'لعب'): {'لَعْب'},
  ('شَرِب', 'شرب'): {'شُرْب'},
  ('خَرَج', 'خرج'): {'خُرُوج'},
  ('دَخَل', 'دخل'): {'دُخُول'},
  ('وَعَد', 'وعد'): {'عِدَة'},
  ('رَمَى', 'رمي'): {'رَمْي', 'رِمَايَة'},
  ('سَعَى', 'سعي'): {'سَعْي'},
  ('دَعَا', 'دعو'): {'دُعَاء'},
  ('رَأَى', 'رأي'): {'رُؤْيَة'},
  ('قَام', 'قوم'): {'قِيَام'},
  ('كَان', 'كون'): {'كَوْن'},
  ('عَاد', 'عود'): {'عَوْد'},
  ('بَاع', 'بيع'): {'بَيْع'},
  ('نَام', 'نوم'): {'نَوْم'},
  ('جَاء', 'جيأ'): {'مَجِيء'},
  ('عَلِم', 'علم'): {'عِلْم'},
  ('دَرَس', 'درس'): {'دَرْس', 'دِرَاسَة'},
  ('جَلَس', 'جلس'): {'جُلُوس'},
  ('ذَهَب', 'ذهب'): {'ذَهَاب'},
  ('شَدّ', 'شدد'): {'شَدّ'},
  ('مَدّ', 'مدد'): {'مَدّ'},
  ('وَقَى', 'وقي'): {'وِقَايَة'},
  ('صَار', 'صير'): {'صَيْرُورَة'},
  ('عَمِل', 'عمل'): {'عَمَل'},
  ('عَبَد', 'عبد'): {'عِبَادَة'},
  ('سَمِع', 'سمع'): {'سَمْع', 'سَمَاع'},
  ('سَأَل', 'سأل'): {'سُؤَال'},
  ('حَفِظ', 'حفظ'): {'حِفْظ'},
  ('رَكَع', 'ركع'): {'رُكُوع'},
  ('حَجّ', 'حجج'): {'حَجّ'},
  ('عَاش', 'عيش'): {'عَيْش'},
  ('مَات', 'موت'): {'مَوْت'},
  ('حَمَل', 'حمل'): {'حَمْل'},
  ('نَظَر', 'نظر'): {'نَظَر'},
  ('سَكَن', 'سكن'): {'سُكْنَى', 'سُكُون'},
  ('نَصَر', 'نصر'): {'نَصْر'},
  ('غَفَر', 'غفر'): {'مَغْفِرَة', 'غُفْرَان'},
  ('خَلَق', 'خلق'): {'خَلْق'},
  ('رَجَع', 'رجع'): {'رُجُوع'},
  ('نَزَل', 'نزل'): {'نُزُول'},
  ('بَنَى', 'بني'): {'بِنَاء'},
  ('لَبِس', 'لبس'): {'لُبْس'},
  ('سَار', 'سير'): {'سَيْر'},
  ('طَلَب', 'طلب'): {'طَلَب'},
  ('وَصَل', 'وصل'): {'وُصُول'},
};
