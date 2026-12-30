import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';

const _plain = 'aeiouy', _long = 'āēīōūȳ', _acute = 'áéíóúý';

class MarkCounts {
  int observations = 0, longs = 0, shared = 0, sharedHits = 0, added = 0, addedHits = 0;

  void observe(String word, int i, bool expected, String consensus, String prediction) {
    final v = _plain.indexOf(word[i].toLowerCase());
    if (v < 0) throw FormatException('Expected vowel');
    bool marked(String output) {
      if (output[i] == word[i]) return false;
      if (output[i].toLowerCase() != _long[v]) throw StateError('Wrong vowel');
      return true;
    }

    final base = marked(consensus), extra = marked(prediction);
    if (base && !extra) throw StateError('Lost consensus mark');
    observations++;
    if (expected) longs++;
    if (base) {
      shared++;
      if (expected) sharedHits++;
    } else if (extra) {
      added++;
      if (expected) addedHits++;
    }
  }

  Map<String, int> toJson() {
    if (observations == 0) throw StateError('Empty sample');
    return {
      'observations': observations,
      'long': longs,
      'shared': shared,
      'sharedHits': sharedHits,
      'added': added,
      'addedHits': addedHits,
    };
  }
}

void main(List<String> args) {
  final sample = jsonDecode(File(args.single).readAsStringSync()) as Map<String, dynamic>;
  final builder = PackBuilder(
    PackInfo(
      id: 'sample',
      title: 'Sample',
      language: 'la',
      licence: Licence.parse('LicenseRef-Unknown'),
      attribution: 'local evaluation',
      source: 'local',
    ),
  );
  final prose = sample['prose'] as List;
  for (final (s, section) in prose.indexed) {
    builder.passage('${s + 1}');
    final text = section[0]['text'] as String;
    final words = section[1] as List;
    for (final (i, row) in words.indexed) {
      final end = i + 1 == words.length ? text.length : words[i + 1][0] as int;
      builder.token(
        text.substring(row[0] as int, row[1] as int),
        after: text.substring(row[1] as int, end),
      );
    }
  }
  final book = Pack.open(builder.build());
  final offline = MarkCounts(), syntax = MarkCounts();
  int t = 0, aligned = 0;
  int gained = 0, lost = 0, introduced = 0, resolved = 0;
  for (final section in prose) {
    final tokens = (section[0]['tokens'] as List).cast<Map<String, dynamic>>();
    final ranges = {for (final (i, token) in tokens.indexed) (token['start'], token['end']): i};
    for (final row in section[1] as List) {
      final word = book.layer('text')!.value(t);
      final gold = row[2] as String;
      final readings = latinReadingsAt(book, t++);
      final i = ranges[(row[0], row[1])];
      final matched = i != null && tokens[i]['text'] == word;
      if (matched) aligned++;
      final ranked = matched ? rankLatinReadings(readings, tokens, i) : readings;
      final shared = latinQuantityConsensus(word, readings);
      final first = latinQuantityPrediction(word, readings);
      final second = latinQuantityPrediction(word, ranked);
      for (var j = 0; j < word.length; j++) {
        if (!_plain.contains(word[j].toLowerCase())) continue;
        final expected = _acute.contains(gold[j]);
        offline.observe(word, j, expected, shared, first);
        syntax.observe(word, j, expected, shared, second);
        if (first[j] == second[j]) continue;
        if (first[j] == word[j]) {
          if (expected) {
            gained++;
          } else {
            introduced++;
          }
        } else if (expected) {
          lost++;
        } else {
          resolved++;
        }
      }
    }
  }
  final verse = <String, MarkCounts>{};
  for (final entry in (sample['verse'] as Map<String, dynamic>).entries) {
    final counts = verse[entry.key] = MarkCounts();
    for (final row in entry.value as List) {
      final word = row[0] as String;
      final readings = latinReadings(word);
      counts.observe(
        word,
        row[1] as int,
        _long.contains(row[2] as String),
        latinQuantityConsensus(word, readings),
        latinQuantityPrediction(word, readings),
      );
    }
  }
  print(
    jsonEncode({
      'words': t,
      'aligned': aligned,
      'offline': offline,
      'syntax': syntax,
      'syntaxChanges': {
        'gained': gained,
        'lost': lost,
        'introduced': introduced,
        'resolved': resolved,
      },
      'verse': verse,
    }),
  );
}
