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

  static final _spaces = RegExp(' +');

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
    final words = out.split(_spaces).where((w) => w.isNotEmpty);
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
    final map = <String, double>{};
    for (var i = 0; i < pieces.length; i++) {
      final score = (scores[i] as num).toDouble();
      if (types[i] == 1) least = min(least, score);
      if (types[i] == 1 || types[i] == 4) {
        final piece = pieces[i];
        if (piece.isNotEmpty) map[piece] = score;
      }
    }
    _unknownScore = least - 10;

    // Build a compact CSR code-unit trie from sorted pieces so Viterbi walks
    // code units directly without allocating substrings.
    final entries = map.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final parents = <int>[0];
    final chars = <int>[0];
    final nodeScores = <double>[0.0];
    final nodeHasScore = <int>[0];
    final pathNodes = <int>[0];
    var prev = '';
    for (final entry in entries) {
      final key = entry.key;
      final limit = min(prev.length, key.length);
      var lcp = 0;
      while (lcp < limit && prev.codeUnitAt(lcp) == key.codeUnitAt(lcp)) {
        lcp++;
      }
      pathNodes.length = lcp + 1;
      var node = pathNodes[lcp];
      for (var k = lcp; k < key.length; k++) {
        final next = parents.length;
        parents.add(node);
        chars.add(key.codeUnitAt(k));
        nodeScores.add(0.0);
        nodeHasScore.add(0);
        pathNodes.add(next);
        node = next;
      }
      nodeScores[node] = entry.value;
      nodeHasScore[node] = 1;
      prev = key;
    }
    final nodeCount = parents.length;
    final edgeCount = nodeCount - 1;
    final childStart = Int32List(nodeCount + 1);
    for (var child = 1; child < nodeCount; child++) {
      childStart[parents[child] + 1]++;
    }
    for (var u = 1; u <= nodeCount; u++) {
      childStart[u] += childStart[u - 1];
    }
    final cursor = Int32List.fromList(childStart);
    final edgeChar = Uint16List(edgeCount);
    final edgeTarget = Int32List(edgeCount);
    for (var child = 1; child < nodeCount; child++) {
      final pos = cursor[parents[child]]++;
      edgeChar[pos] = chars[child];
      edgeTarget[pos] = child;
    }
    _childStart = childStart;
    _edgeChar = edgeChar;
    _edgeTarget = edgeTarget;
    _nodeScore = Float64List.fromList(nodeScores);
    _hasScore = Uint8List.fromList(nodeHasScore);
  }

  late final Int32List _childStart, _edgeTarget;
  late final Uint16List _edgeChar;
  late final Float64List _nodeScore;
  late final Uint8List _hasScore;
  late final double _unknownScore;

  /// The most probable division of [text] into pieces.
  List<String> divide(String text) {
    final n = text.length;
    final best = Float64List(n + 1);
    final from = Int32List(n + 1);
    // 0 = unreached, 1 = known, 2 = unknown.
    final state = Uint8List(n + 1)..[0] = 1;
    final childStart = _childStart;
    final edgeChar = _edgeChar;
    final edgeTarget = _edgeTarget;
    final nodeScore = _nodeScore;
    final hasScore = _hasScore;
    for (var i = 0; i < n; i++) {
      if (state[i] == 0) continue;
      final here = best[i];
      final first = text.codeUnitAt(i) & 0xFC00 == 0xD800 && i + 1 < n ? 2 : 1;
      var alone = false;
      var node = 0;
      for (var k = i; k < n; k++) {
        final code = text.codeUnitAt(k);
        var lo = childStart[node];
        var hi = childStart[node + 1];
        var next = -1;
        if (hi - lo <= 8) {
          for (var e = lo; e < hi; e++) {
            final c = edgeChar[e];
            if (c == code) {
              next = edgeTarget[e];
              break;
            }
            if (c > code) break;
          }
        } else {
          while (lo < hi) {
            final mid = (lo + hi) >>> 1;
            final c = edgeChar[mid];
            if (c < code) {
              lo = mid + 1;
            } else if (c > code) {
              hi = mid;
            } else {
              next = edgeTarget[mid];
              break;
            }
          }
        }
        if (next < 0) break;
        node = next;
        final j = k + 1;
        if (j < i + first || hasScore[node] == 0) continue;
        if (j == i + first) alone = true;
        final candidate = here + nodeScore[node];
        if (state[j] == 0 || candidate > best[j]) {
          best[j] = candidate;
          from[j] = i;
          state[j] = 1;
        }
      }
      final j = i + first;
      final fallback = here + _unknownScore;
      if (!alone && (state[j] == 0 || fallback > best[j])) {
        best[j] = fallback;
        from[j] = i;
        state[j] = 2;
      }
    }
    final out = <String>[];
    var after = false;
    for (var j = n; j > 0; j = from[j]) {
      final piece = text.substring(from[j], j);
      // Unknown characters side by side are one piece.
      final isUnknown = state[j] == 2;
      if (isUnknown && after) {
        out.last = piece + out.last;
      } else {
        out.add(piece);
      }
      after = isUnknown;
    }
    return out.reversed.toList();
  }
}
