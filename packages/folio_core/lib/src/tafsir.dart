part of 'quran.dart';

/// Both local verse notes and the verse-indexed collection are commentaries.
bool isTafsirInfo(PackInfo info) => info.references == 'tafsir' || info.id.startsWith('tafsir.');

bool isTafsir(Pack pack) => isTafsirInfo(pack.info);

final _verseKey = RegExp(r'^(\d+)[.:,](\d+)(?:[-–](\d+))?$');

/// Expand only the range explicitly printed in a witness. Missing verses stay missing.
List<String> verseKeys(String ref) {
  final m = _verseKey.firstMatch(quranDigits(ref).trim());
  if (m == null) return const [];
  final s = int.tryParse(m[1]!) ?? 0;
  final a = int.tryParse(m[2]!) ?? 0;
  final b = int.tryParse(m[3] ?? m[2]!) ?? 0;
  if (s < 1 || s > suras.length || a < 1 || b < a || b > suras[s - 1].verses) return const [];
  return [for (var n = a; n <= b; n++) '$s.$n'];
}

final _verseIndex = Expando<Map<String, List<int>>>();

Map<String, List<int>> _indexTafsir(Pack pack) {
  final result = <String, List<int>>{};
  for (var i = 0; i < pack.passageCount; i++) {
    for (final key in verseKeys(pack.refs[i])) {
      (result[key] ??= []).add(i);
    }
  }
  return result;
}

/// Preserve overlapping source groups, showing each matching passage once.
List<int>? resolveTafsir(Pack pack, String ref) {
  ref = quranDigits(ref);
  final named = _named.firstMatch(ref.trim());
  if (named != null) {
    final name = named[1]!.trim(), numbers = named[2];
    final sura = suraNamed(name);
    if (sura != null) {
      if (numbers == null) return pack.find('${sura.number}');
      ref = '${sura.number}.$numbers';
    } else if (_sura.hasMatch(name) && numbers != null) {
      ref = numbers;
    }
  }
  if (!_verseKey.hasMatch(ref.trim())) return null;
  final index = _verseIndex[pack] ??= _indexTafsir(pack);
  return {for (final key in verseKeys(ref)) ...?index[key]}.toList()..sort();
}

/// Thematic pointers only. These do not imply dependence on a particular text.
String? bibleParallels(String key) {
  for (final pair in const {
    '3.45-47': 'LUK.1.26-38',
    '19.16-21': 'LUK.1.26-38',
    '12.4-6': 'GEN.37.5-11',
    '12.19-20': 'GEN.37.25-28',
    '20.9-14': 'EXO.3.1-6',
    '28.7-13': 'EXO.2.1-10',
    '11.36-44': 'GEN.7.1-24',
  }.entries) {
    if (verseKeys(pair.key).contains(key)) return pair.value;
  }
  return null;
}

/// Keep every character. Report verbs are cues, never inferred chain boundaries.
Iterable<(String, String)> tafsirSegments(String text) sync* {
  final marks = RegExp(r'¬[^¥]*¥|﴿[^﴾]*﴾|\{[^{}]*\}|(?:حدثنا|أخبرنا|حدثني|أخبرني)(?=\s)');
  var start = 0;
  for (final m in marks.allMatches(text)) {
    if (start < m.start) yield ('text', text.substring(start, m.start));
    final value = m[0]!;
    yield (
      switch (value[0]) {
        '¬' => 'note',
        '﴿' || '{' => 'quote',
        _ => 'report',
      },
      value,
    );
    start = m.end;
  }
  if (start < text.length) yield ('text', text.substring(start));
}
