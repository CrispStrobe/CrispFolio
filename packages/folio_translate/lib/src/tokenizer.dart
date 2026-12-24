import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'gguf.dart';

const _space = '\u2581';

/// Cuts text into the pieces a Marian model knows, as SentencePiece does it.
/// Follows `core/marian_tokenizer.h` of CrispASR.
class MarianTokenizer {
  MarianTokenizer(GgufFile file)
    : _tokens = (file.values['tokenizer.ggml.tokens'] as List).cast(),
      _unknown = file.values['marian.unk_token_id'] as int,
      _end = file.values['marian.eos_token_id'] as int {
    for (final (i, t) in _tokens.indexed) {
      _ids[t] = i;
    }
    const pre = 'tokenizer.marian.source.';
    _known = Pieces(
      (file.values['${pre}pieces'] as List).cast<String>(),
      file.values['${pre}scores'] as List,
      file.values['${pre}types'] as List,
    );
    _normalise = Normaliser(file.values['${pre}charsmap']);
  }

  final List<String> _tokens;
  final int _unknown, _end;
  final _ids = <String, int>{};
  late final Pieces _known;
  late final Normaliser _normalise;

  /// Codes such as `>>deu<<` for models that translate into several languages.
  late final Set<String> targets = {
    for (final t in _tokens)
      if (t.startsWith('>>') && t.endsWith('<<')) t.substring(2, t.length - 2),
  };

  /// Numbers of the pieces of [text] with the end mark, and for each piece the
  /// word it belongs to, counted between spaces. The end mark and the code of
  /// the [target] language belong to none: -1.
  ({List<int> ids, List<int> words}) encode(String text, {String? target}) {
    final ids = <int>[], words = <int>[];
    if (target != null) {
      ids.add(_ids['>>$target<<'] ?? _unknown);
      words.add(-1);
    }
    var word = -1;
    for (final piece in _known.divide(_normalise(text))) {
      if (piece.startsWith(_space)) word++;
      ids.add(_ids[piece] ?? _unknown);
      words.add(max(word, 0));
    }
    return (ids: ids..add(_end), words: words..add(-1));
  }

  /// The text of [ids], and for each the word it belongs to.
  ({String text, List<int> words}) decode(List<int> ids) {
    final out = StringBuffer(), words = <int>[];
    var word = -1;
    for (final id in ids) {
      if (id == _end) {
        words.add(-1);
        continue;
      }
      final piece = id == _unknown ? '' : _tokens[id];
      if (piece.startsWith(_space) || word < 0) word++;
      words.add(word);
      out.write(piece.replaceAll(_space, ' '));
    }
    return (text: out.toString().trim(), words: words);
  }
}

/// Replaces characters by the table of a SentencePiece model.
class Normaliser {
  Normaliser(Object? map) {
    if (map is! Uint8List || map.length <= 4) return;
    final size = ByteData.sublistView(map).getUint32(0, Endian.little);
    final data = ByteData.sublistView(map, 4, 4 + size);
    _trie = Uint32List.fromList([
      for (var i = 0; i < size; i += 4) data.getUint32(i, Endian.little),
    ]);
    _replacements = Uint8List.sublistView(map, 4 + size);
  }

  Uint32List? _trie;
  Uint8List _replacements = Uint8List(0);

  /// [text] with other characters, mostly Unicode's compatible forms, and with
  /// marks for the spaces.
  String call(String text) {
    final trie = _trie;
    var out = text;
    if (trie != null) {
      final bytes = utf8.encode(text), result = BytesBuilder();
      for (var i = 0; i < bytes.length;) {
        final (length, value) = _match(trie, bytes, i);
        if (length > 0) {
          var end = value;
          while (_replacements[end] != 0) {
            end++;
          }
          result.add(Uint8List.sublistView(_replacements, value, end));
          i += length;
        } else {
          do {
            result.addByte(bytes[i++]);
          } while (i < bytes.length && bytes[i] & 0xC0 == 0x80);
        }
      }
      out = utf8.decode(result.takeBytes(), allowMalformed: true);
    }
    final words = out.split(RegExp(' +')).where((w) => w.isNotEmpty);
    return words.isEmpty ? '' : '$_space${words.join(_space)}';
  }

  /// The longest key at [from]: its length and its replacement.
  static (int, int) _match(Uint32List trie, Uint8List bytes, int from) {
    int offset(int unit) => (unit >>> 10) << ((unit & 0x200) >>> 6);
    var best = (0, 0), node = offset(trie[0]);
    for (var i = from; i < bytes.length; i++) {
      node ^= bytes[i];
      if (node >= trie.length) break;
      final unit = trie[node];
      if (unit & 0x800000FF != bytes[i]) break;
      node ^= offset(unit);
      if (unit & 0x100 != 0 && node < trie.length) best = (i - from + 1, trie[node] & 0x7FFFFFFF);
    }
    return best;
  }
}

/// The pieces of a SentencePiece model with their scores.
class Pieces {
  Pieces(List<String> pieces, List<Object?> scores, List<Object?> types) {
    var least = double.infinity;
    for (var i = 0; i < pieces.length; i++) {
      final score = (scores[i] as num).toDouble();
      if (types[i] == 1) least = min(least, score);
      if (types[i] == 1 || types[i] == 4) {
        _scores[pieces[i]] = score;
        _longest = max(_longest, pieces[i].length);
      }
    }
    _unknownScore = least - 10;
  }

  final _scores = <String, double>{};
  int _longest = 0;
  late final double _unknownScore;

  /// The most probable division of [text] into pieces.
  List<String> divide(String text) {
    final best = List<double?>.filled(text.length + 1, null)..[0] = 0;
    final from = List.filled(text.length + 1, 0);
    final known = List.filled(text.length + 1, true);
    for (var i = 0; i < text.length; i++) {
      final here = best[i];
      if (here == null) continue;
      final first = text.codeUnitAt(i) & 0xFC00 == 0xD800 && i + 1 < text.length ? 2 : 1;
      var alone = false;
      for (var j = i + first; j <= min(text.length, i + _longest); j++) {
        final score = _scores[text.substring(i, j)];
        if (score == null) continue;
        if (j == i + first) alone = true;
        if (best[j] == null || here + score > best[j]!) {
          best[j] = here + score;
          from[j] = i;
          known[j] = true;
        }
      }
      final j = i + first;
      if (!alone && (best[j] == null || here + _unknownScore > best[j]!)) {
        best[j] = here + _unknownScore;
        from[j] = i;
        known[j] = false;
      }
    }
    final out = <String>[];
    var after = false;
    for (var j = text.length; j > 0; j = from[j]) {
      final piece = text.substring(from[j], j);
      // Unknown characters side by side are one piece.
      if (!known[j] && after) {
        out.last = piece + out.last;
      } else {
        out.add(piece);
      }
      after = !known[j];
    }
    return out.reversed.toList();
  }
}
