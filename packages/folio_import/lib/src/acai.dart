import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';

const _codes = {'en': 'eng', 'fr': 'fra', 'es': 'spa', 'pt': 'por'};
const _titles = {
  'en': 'People, places and things',
  'fr': 'Personnes, lieux et choses',
  'es': 'Personas, lugares y cosas',
  'pt': 'Pessoas, lugares e coisas',
};
const _kinds = [
  'deity', 'person', 'group', 'place', 'fauna', 'flora', 'realia', 'keyterm', //
];

/// Turns ACAI, the people, places and things of the Bible, into notes that say
/// for each verse who and what is named in it. [records] are its files in JSON;
/// the language of [info] says which descriptions to take.
///
/// A name is one token and its description another, so that names can be
/// searched and descriptions, which come back in many verses, take no space.
ImportResult importAcai(Iterable<String> records, PackInfo info) {
  final result = ImportResult(PackBuilder(info)), language = _codes[info.language] ?? 'eng';
  final main = <String, Map<String, Object?>>{};
  // Another name that stands in a verse, such as Abram for Abraham.
  final names = <(String, int), Set<String>>{};
  String label(Map<String, Object?> r) {
    final all = r['localizations'] as Map<String, Object?>;
    return ((all[language] ?? all['eng']) as Map<String, Object?>)['preferred_label'] as String;
  }

  Iterable<int> verses(Map<String, Object?> r) => [
    for (final v in r['references'] as List? ?? const []) ?int.tryParse('$v'),
  ];

  for (final source in records) {
    final r = jsonDecode(source) as Map<String, Object?>;
    final id = r['id'] as String, primary = r['primary_id'] as String;
    if (id == primary) {
      main[id] = r;
    } else {
      for (final v in verses(r)) {
        (names[(primary, v)] ??= {}).add(label(r));
      }
    }
  }

  final byVerse = <int, List<String>>{};
  final ids = main.keys.toList()
    ..sort((a, b) {
      int kind(String id) => _kinds.indexOf(main[id]!['type'] as String);
      final order = kind(a).compareTo(kind(b));
      return order != 0 ? order : a.compareTo(b);
    });
  for (final id in ids) {
    for (final v in verses(main[id]!)) {
      final list = byVerse[v] ??= [];
      if (!list.contains(id)) list.add(id);
    }
  }

  final pack = result.pack, title = _titles[info.language] ?? _titles['en']!;
  for (final v in byVerse.keys.toList()..sort()) {
    final ref = verseRef(v);
    if (ref == null) {
      result.warn('place that is not a verse left out');
      continue;
    }
    pack.passage(ref);
    pack.token(title, after: '\n', layers: {'lemma': title});
    for (final id in byVerse[v]!) {
      final r = main[id]!, name = label(r);
      final words = {
        for (final n in names[(id, v)] ?? const <String>{})
          // Such as `Abram (Abraham)`.
          if (n.split(' (').first case final short when short != name) short,
        for (final e in ((r['lemmas'] as Map<String, Object?>?) ?? const {}).values)
          for (final w in (e as List).cast<String>().take(3))
            // Some records repeat the English name here.
            if (!w.startsWith(RegExp('[A-Za-z]'))) compose(w),
      };
      pack.token(name, after: words.isEmpty ? '' : ' ');
      pack.token(
        [
          if (words.isNotEmpty) '(${words.join(', ')})',
          ': ${_description(r, language)}',
          if (_position(r) case final at?) ' [$at]',
        ].join(),
        after: '\n',
      );
    }
  }
  return result;
}

String _description(Map<String, Object?> r, String language) {
  final all = r['localizations'] as Map<String, Object?>;
  for (final l in [language, 'eng']) {
    final found = (all[l] as Map<String, Object?>?)?['descriptions'] as List?;
    for (final d in (found ?? const []).cast<Map<String, Object?>>()) {
      final text = (d['description'] as String? ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
      if (text.isNotEmpty) return text;
    }
  }
  return '';
}

/// Where a place is, as a map program takes it.
String? _position(Map<String, Object?> r) {
  final known = r['geocoordinates'] as Map<String, Object?>?;
  final at = (known?['obi'] ?? known?.values.firstOrNull) as Map<String, Object?>?;
  final lat = double.tryParse('${at?['lat']}'), lon = double.tryParse('${at?['lon']}');
  return lat == null || lon == null ? null : '${lat.toStringAsFixed(3)}, ${lon.toStringAsFixed(3)}';
}
