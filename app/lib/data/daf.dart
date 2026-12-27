import 'dart:convert';

import 'package:http/http.dart' as http;

typedef JsonObject = Map<String, Object?>;
JsonObject fields(Object? value) => value is JsonObject ? value : const {};
List<JsonObject> rows(Object? value) =>
    value is List<Object?> ? value.whereType<JsonObject>().toList() : [];
String stringOf(Object? value) => value is String ? value.trim() : '';

class Daf {
  const Daf(this.slug, this.page);
  final String slug, page;
  String get tractate => slug.split('-').map((s) => s[0].toUpperCase() + s.substring(1)).join(' ');
  String get route => Uri(pathSegments: ['', 'daf', tractate, page]).toString();
  String get id => 'sefaria.bavli.$slug';
  static Daf? parse(String name, String ref) {
    final slug = name.toLowerCase().replaceAll(RegExp('[_ ]'), '-');
    if (!RegExp(r'^[a-z]+(?:-[a-z]+)*$').hasMatch(slug) ||
        !RegExp(r'^[1-9][0-9]{0,2}[ab]$').hasMatch(ref)) {
      return null;
    }
    return Daf(slug, ref);
  }
}

/// Requests are scoped to one explicitly opened study page. No bulk fetch,
/// generation request, persistent cache, credentials or user documents.
class DafClient {
  DafClient(this.client, this.daf);
  final http.Client client;
  final Daf daf;
  static const timeout = Duration(seconds: 25);
  JsonObject decode(http.Response response) {
    if (response.statusCode != 200) throw const FormatException();
    return fields(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  Future<JsonObject> get(String endpoint) async {
    final uri = Uri.https('talmud.dev', '/api/$endpoint/${daf.tractate}/${daf.page}');
    final data = decode(await client.get(uri).timeout(timeout));
    if (endpoint != 'daf' && (data['tractate'] != daf.tractate || data['page'] != daf.page)) {
      throw const FormatException();
    }
    return data;
  }

  Future<DafNotes> notes() async => DafNotes(fields((await get('daf-view'))['pieces']));
  Future<PrintedDaf?> printed() async {
    final pair = await Future.wait([get('daf'), get('daf-layout')]);
    return PrintedDaf.read(pair.first, pair.last);
  }

  Future<JsonObject> word(String word, String before, String after) async {
    final response = await client
        .post(
          Uri.https('talmud.dev', '/api/word-info'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'tractate': daf.tractate,
            'page': daf.page,
            'word': word,
            'hebrewBefore': before,
            'hebrewAfter': after,
          }),
        )
        .timeout(timeout);
    return fields(decode(response)['info']);
  }
}

class PrintedDaf {
  const PrintedDaf(this.columns);
  final Map<String, List<List<String>>> columns;
  static PrintedDaf? read(JsonObject source, JsonObject layout) {
    final plans = fields(fields(layout['printed'])['columns']);
    final result = <String, List<List<String>>>{};
    for (final entry in const {'main': 'mainText', 'inner': 'rashi', 'outer': 'tosafot'}.entries) {
      final text = fields(source[entry.value]);
      final pieces = text['pieces'];
      final raw = entry.key != 'main' && pieces is List<Object?> && pieces.isNotEmpty
          ? pieces.whereType<String>().join(' ')
          : stringOf(text['hebrew']).replaceAll(RegExp('<[^>]+>'), ' ');
      final words = raw
          .replaceAll('&nbsp;', ' ')
          .replaceAll('&quot;', '"')
          .replaceAll('&#39;', "'")
          .replaceAll('&amp;', '&')
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      final plan = fields(plans[entry.key]);
      if (words.isEmpty && plan.isEmpty && entry.key != 'main') continue;
      final breaks = plan['breaks'];
      if (words.isEmpty || plan['words'] != words.length || breaks is! List<Object?>) return null;
      final lines = <List<String>>[];
      var start = 0;
      for (final end in breaks) {
        if (end is! int || end < start || end >= words.length - 1) return null;
        lines.add(words.sublist(start, end + 1));
        start = end + 1;
      }
      lines.add(words.sublist(start));
      result[entry.key] = lines;
    }
    return PrintedDaf(result);
  }
}

class DafNotes {
  DafNotes(this.pieces);
  final JsonObject pieces;
  JsonObject parsed(String id) => fields(fields(pieces[id])['parsed']);
  String get summary => stringOf(parsed('argument')['summary']);
  String synthesis(String key) => stringOf(parsed('$key.synthesis')['synthesis']);
  List<JsonObject> get sections => rows(parsed('argument')['instances']);
  List<JsonObject> get connections => rows(parsed('argument-overview.flow')['connections']);
  List<JsonObject> get concepts {
    final terms = [
      for (final g in rows(parsed('daf-background.concepts')['groups'])) ...rows(g['terms']),
    ];
    final context = '$summary ${synthesis("argument-overview")} ${synthesis("daf-background")}'
        .toLowerCase();
    int score(JsonObject item) {
      final name = stringOf(item['term']).toLowerCase().replaceFirst(RegExp('^(the |a |an )'), '');
      if (name.isEmpty) return 0;
      return RegExp(r'\b' + RegExp.escape(name) + r'\b').allMatches(context).length;
    }

    final scores = terms.map(score).toList();
    final order = List.generate(terms.length, (i) => i)
      ..sort((a, b) {
        final rank = scores[b].compareTo(scores[a]);
        return rank == 0 ? a.compareTo(b) : rank;
      });
    return [for (final i in order) terms[i]];
  }

  Iterable<JsonObject> laws(JsonObject section) sync* {
    final start = section['startSegIdx'], end = section['endSegIdx'] ?? start;
    if (start is! int || end is! int) return;
    for (final h in rows(parsed('halacha')['instances'])) {
      final a = h['startSegIdx'] ?? h['segIdx'], b = h['endSegIdx'] ?? a;
      if (a is int && b is int && a <= end && b >= start) yield fields(h['fields']);
    }
  }

  JsonObject codes(String topic) {
    for (final e in pieces.entries) {
      if (e.key.startsWith('halacha.codification::') && fields(e.value)['instanceLabel'] == topic) {
        return parsed(e.key);
      }
    }
    return {};
  }
}

String codeRef(Object? value) => stringOf(fields(value)['ref'] ?? value);

/// A bibliographic hint, never a practical ruling.
String eraOf(JsonObject codes) {
  if (['tur', 'shulchanAruch', 'rema'].any((k) => codeRef(codes[k]).isNotEmpty)) return 'today';
  final ref = codeRef(codes['mishnehTorah']).toLowerCase();
  if (RegExp('sanhedrin|new month|kings and wars|rebels|testimony|סנהדרין|עדות|ממרים')
      .hasMatch(ref)) {
    return 'court';
  }
  if (RegExp('temple|sacrific|offerings|altar|מקדש|קרבנות').hasMatch(ref)) return 'temple';
  if (RegExp('tithes|terumot|first fruits|מעשר|תרומות').hasMatch(ref)) return 'land';
  return 'unknown';
}

/// Only unambiguous common forms. A bare three-letter string may belong
/// to either language, so do not strip affixes or guess from its length.
(String, String)? knownDafWord(String value) {
  final key = value
      .replaceAll(RegExp(r'[\u0591-\u05bd\u05bf\u05c1\u05c2\u05c4\u05c5]'), '')
      .replaceAll(RegExp(r'^[.,:;!?]+|[.,:;!?]+$'), '');
  return switch (key) {
    'איתמר' || 'קאמר' || 'אמרינן' || 'דאמרינן' => ('arc', 'אמר'),
    'אשכחן' || 'אשכחיה' => ('arc', 'שכח'),
    'בעינן' || 'איבעיא' || 'איבעית' => ('arc', 'בעי'),
    'שמעינן' || 'אשמעינן' => ('arc', 'שמע'),
    'דתניא' || 'תניא' || 'תנינא' => ('arc', 'תני'),
    'דכתיב' => ('arc', 'כתב'),
    'חזינן' || 'חזיתיה' => ('arc', 'חזי'),
    'הולכין' || 'הולכים' || 'מהלכין' => ('he', 'הלך'),
    'אומרים' || 'אומרין' || 'האומר' => ('he', 'אמר'),
    'קורין' || 'קוראים' => ('he', 'קרא'),
    'שנאמר' || 'שאמרו' => ('he', 'אמר'),
    'שכתוב' || 'הכתוב' => ('he', 'כתב'),
    _ => null,
  };
}
