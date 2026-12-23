import 'dart:typed_data';

import 'hash.dart';
import 'msgpack.dart';
import 'symbols.dart';

/// Rules that turn a word into its lemma: cut the ends off, change them in the
/// same way, and keep what is between (spaCy's EditTrees, after Müller and
/// others 2015).
class EditTrees {
  EditTrees(Uint8List file) {
    final reader = MsgpackReader(file);
    for (var left = reader.enterMap(); left > 0; left--) {
      if (reader.read() != 'trees') {
        reader.skip();
        continue;
      }
      final count = reader.enterList();
      _nodes = Int32List(count * 4);
      for (var i = 0; i < count; i++) {
        var from = _none, to = _none, isMatch = false;
        for (var fields = reader.enterMap(); fields > 0; fields--) {
          final name = reader.read(), value = reader.read();
          switch (name) {
            case 'orig':
              from = _text(value);
            case 'subst':
              to = _text(value);
            case 'prefix_len':
              isMatch = true;
              _nodes[i * 4] = value! as int;
            case 'suffix_len':
              _nodes[i * 4 + 1] = value! as int;
            case 'prefix_tree':
              _nodes[i * 4 + 2] = _tree(value! as int);
            case 'suffix_tree':
              _nodes[i * 4 + 3] = _tree(value! as int);
          }
        }
        if (isMatch) continue;
        _nodes[i * 4] = -1;
        _nodes[i * 4 + 1] = from;
        _nodes[i * 4 + 2] = to;
      }
    }
  }

  static const _none = -1;

  /// Four numbers for each node: the lengths of the ends and the trees for
  /// them, or -1 and the numbers of two texts.
  Int32List _nodes = Int32List(0);
  final List<List<int>?> _texts = [];
  final Map<Hash64, int> _byId = {};

  int get length => _nodes.length ~/ 4;

  static int _tree(int number) => number == 0xFFFFFFFF ? _none : number;

  int _text(Object? value) {
    final id = switch (value) {
      final Hash64 id => id,
      final int n => Hash64(n ~/ 0x100000000, n % 0x100000000),
      _ => throw const FormatException('The rules for lemmas cannot be read'),
    };
    return _byId.putIfAbsent(id, () {
      _texts.add(null);
      return _texts.length - 1;
    });
  }

  /// The texts that are missing, to be found in the list of strings.
  Map<Hash64, String?> get wanted {
    for (final MapEntry(key: name, value: number) in symbols.entries) {
      if (_byId[Hash64(0, number)] case final at?) _texts[at] = name.runes.toList();
    }
    if (_byId[const Hash64(0, 0)] case final at?) _texts[at] = const [];
    return {
      for (final MapEntry(:key, :value) in _byId.entries)
        if (_texts[value] == null) key: null,
    };
  }

  /// Fills in the texts that were [wanted].
  void fill(Map<Hash64, String?> found) {
    found.forEach((id, text) {
      if (_byId[id] case final at?) _texts[at] ??= text?.runes.toList();
    });
  }

  /// The lemma of [word] by the rule [tree], or null if it does not fit.
  String? apply(int tree, String word) {
    final runes = word.runes.toList(), out = <int>[];
    return _apply(tree, runes, 0, runes.length, out) ? String.fromCharCodes(out) : null;
  }

  bool _apply(int tree, List<int> word, int from, int end, List<int> out) {
    final at = tree * 4;
    if (_nodes[at] < 0) {
      final old = _texts[_nodes[at + 1]], fresh = _texts[_nodes[at + 2]];
      if (old == null || fresh == null || old.length != end - from) return false;
      for (var i = 0; i < old.length; i++) {
        if (word[from + i] != old[i]) return false;
      }
      out.addAll(fresh);
      return true;
    }
    final start = from + _nodes[at], stop = end - _nodes[at + 1];
    if (start > stop) return false;
    if (_nodes[at + 2] >= 0 && !_apply(_nodes[at + 2], word, from, start, out)) return false;
    out.addAll(word.getRange(start, stop));
    return _nodes[at + 3] < 0 || _apply(_nodes[at + 3], word, stop, end, out);
  }
}
