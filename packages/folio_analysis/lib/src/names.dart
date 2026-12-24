import 'dart:typed_data';

import 'parser.dart';

/// What can be said of the next word: it begins a name, goes on with it, ends
/// it, is a name alone, or none. The first is only for training.
enum NameMove { unknown, begin, inside, last, alone, none }

/// The names in a text, as spaCy's EntityRecognizer finds them.
class NameBuilding implements Building {
  /// [starts] says of each word whether it begins a sentence: no name reaches
  /// from one into the next. No name begins with a word that [isSpace].
  NameBuilding(this.length, this._moves, {required this.starts, required this.isSpace})
    : labels = List.filled(length, '');

  final int length;
  final List<(NameMove, String)> _moves;
  final bool Function(int word) starts, isSpace;

  /// The label of the name that each word belongs to, or nothing.
  final List<String> labels;

  int _next = 0, _first = -1;
  String _label = '';

  @override
  int get moves => _moves.length;

  @override
  bool get isFinal => _next >= length;

  @override
  void look(Int32List out) {
    out[0] = isFinal ? -1 : _next;
    out[1] = _first;
    out[2] = isFinal || _first < 0 ? -1 : _next - 1;
  }

  @override
  void mark(Uint8List allowed) {
    final isOpen = _first >= 0, space = isSpace(_next);
    final goesOn = _next + 1 < length && !starts(_next + 1);
    for (var i = 0; i < _moves.length; i++) {
      final (move, label) = _moves[i];
      final may = switch (move) {
        NameMove.unknown => false,
        NameMove.begin => !isOpen && goesOn && !space && label.isNotEmpty,
        NameMove.inside => isOpen && goesOn && label == _label,
        NameMove.last => isOpen && label == _label,
        NameMove.alone => !isOpen && !space && label.isNotEmpty,
        NameMove.none => !isOpen,
      };
      allowed[i] = may ? 1 : 0;
    }
  }

  @override
  void take(int move) {
    final (kind, label) = _moves[move];
    if (kind == NameMove.begin) {
      _first = _next;
      _label = label;
    }
    if (kind != NameMove.none) labels[_next] = label;
    if (kind == NameMove.last) _first = -1;
    _next++;
  }

  @override
  void give() => _next = length;
}
