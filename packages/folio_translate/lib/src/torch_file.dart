import 'dart:convert';
import 'dart:typed_data';

import 'byte_input.dart';

/// A matrix in a file of PyTorch, and the part of the file with its numbers.
typedef TorchMatrix = ({String name, List<int> shape, String part});

/// Reads a model as PyTorch saves it (`pytorch_model.bin`) while it arrives: a
/// zip archive with the list of matrices first, and then a part for the numbers
/// of each.
///
/// The list is a pickle, which is a small program that could do anything. Here
/// only the few commands that build such a list are read, and nothing is run.
class TorchFile {
  /// The first four bytes of [_input] have been read, to tell what it is.
  TorchFile(this._input);

  final ByteInput _input;
  final _sizes = <String, int>{};

  /// What comes before each part, and after it.
  static const mark = [0x50, 0x4B, 0x03, 0x04], _after = [0x50, 0x4B, 0x07, 0x08];
  static const _unknown = FormatException('The model is not a file of PyTorch of the usual kind');

  /// The matrices, in the order in which their numbers follow. Those of whole
  /// numbers, such as a list of places, are left out: no model needs them.
  Future<List<TorchMatrix>> matrices() async {
    if (!(await _name()).endsWith('/data.pkl')) throw _unknown;
    final list = await _input.until(_after);
    await _input.skip(12);
    final out = _Pickle(list).matrices();
    for (final (m, width) in out) {
      // Two matrices may have the same numbers.
      var size = width;
      for (final dim in m.shape) {
        if (dim < 0 || (dim > 0 && size > _maxTensorBytes ~/ dim)) throw _unknown;
        size *= dim;
      }
      if ((_sizes[m.part] ??= size) != size) throw _unknown;
    }
    // The archive has the parts by the letters of their names: 0, 1, 10, 100, 101.
    return [
      for (final (m, width) in out)
        if (width == 4) m,
    ]..sort((a, b) => a.part.compareTo(b.part));
  }

  /// Goes on to the numbers of [matrix]. Those before it are left out.
  Future<void> open(TorchMatrix matrix) async {
    while (true) {
      if (_left != null) {
        await _input.skip(_left!);
        _left = null;
        if (!_same(await _input.take(4), _after)) throw _unknown;
        await _input.skip(12);
      }
      if (!_same(await _input.take(4), mark)) throw _unknown;
      final name = await _name();
      final part = RegExp(r'/data/(\d+)$').firstMatch(name)?[1];
      if (part == null) {
        await _input.until(_after);
        await _input.skip(12);
        continue;
      }
      final size = _sizes[part] ?? (throw _unknown);
      _left = part == matrix.part ? 0 : size;
      if (part == matrix.part) return;
      if (part.compareTo(matrix.part) > 0) throw _unknown;
    }
  }

  /// What is still to come of the part that was opened.
  int? _left;

  /// The name of the next part, behind its mark.
  Future<String> _name() async {
    final head = ByteData.sublistView(await _input.take(26));
    if (head.getUint16(4, Endian.little) != 0) throw _unknown; // compressed
    final name = utf8.decode(await _input.take(head.getUint16(22, Endian.little)));
    await _input.skip(head.getUint16(24, Endian.little));
    return name;
  }

  static bool _same(List<int> a, List<int> b) =>
      ascii.decode(a, allowInvalid: true) == ascii.decode(b);
}

/// Follows the commands of a pickle that builds a list of matrices.
const _maxTensorBytes = 0x1000000000;

class _Pickle {
  _Pickle(this._bytes) : _data = ByteData.sublistView(_bytes);

  static const _maxSteps = 2000000;

  final Uint8List _bytes;
  final ByteData _data;
  int _at = 0;
  final _stack = <Object?>[], _marks = <int>[], _known = <int, Object?>{};

  void _need(int count) {
    if (count < 0 || count > _bytes.length - _at) throw _unknown;
  }

  int get _byte {
    _need(1);
    return _bytes[_at++];
  }

  int get _long {
    _need(4);
    return _data.getUint32((_at += 4) - 4, Endian.little);
  }

  String _text(int length) {
    _need(length);
    return utf8.decode(Uint8List.sublistView(_bytes, _at, _at += length));
  }

  String get _line {
    final end = _bytes.indexOf(10, _at);
    if (end < 0) throw _unknown;
    final out = _text(end - _at);
    _at++;
    return out;
  }

  /// What was put on the pile since the last mark.
  List<Object?> _taken() {
    if (_marks.isEmpty) throw _unknown;
    final from = _marks.removeLast(), out = _stack.sublist(from);
    _stack.length = from;
    return out;
  }

  List<Object?> _last(int count) {
    if (_stack.length < count) throw _unknown;
    final out = _stack.sublist(_stack.length - count);
    _stack.length -= count;
    return out;
  }

  static const _unknown = TorchFile._unknown;

  /// The matrices, and how many bytes each number of them has.
  List<(TorchMatrix, int)> matrices() {
    final Object? all;
    try {
      all = _run();
    } on RangeError {
      throw _unknown;
    } on TypeError {
      throw _unknown;
    } on StateError {
      throw _unknown;
    }
    if (all is! Map) throw _unknown;
    return [
      for (final MapEntry(:key, :value) in all.entries)
        if ((key, value) case (
          final String name,
          (:final String part, :final List<int> shape, :final int width),
        ))
          ((name: name, shape: shape, part: part), width)
        else
          throw _unknown,
    ];
  }

  Object? _run() {
    for (var step = 0; step < _maxSteps; step++) {
      switch (_byte) {
        case 0x80: // the version
          _need(1);
          _at++;
        case 0x63: // a function, of which only the name is of interest
          _stack.add(('$_line.$_line',));
        case 0x71:
          _known[_byte] = _stack.last;
        case 0x72:
          _known[_long] = _stack.last;
        case 0x68:
          _stack.add(_known[_byte]);
        case 0x6A:
          _stack.add(_known[_long]);
        case 0x58:
          _stack.add(_text(_long));
        case 0x4B:
          _stack.add(_byte);
        case 0x4D:
          _need(2);
          _stack.add(_data.getUint16((_at += 2) - 2, Endian.little));
        case 0x4A:
          _need(4);
          _stack.add(_data.getInt32((_at += 4) - 4, Endian.little));
        case 0x88:
          _stack.add(true);
        case 0x89:
          _stack.add(false);
        case 0x28:
          _marks.add(_stack.length);
        case 0x29:
          _stack.add(const <Object?>[]);
        case 0x74:
          _stack.add(_taken());
        case 0x85:
          _stack.add(_last(1));
        case 0x86:
          _stack.add(_last(2));
        case 0x87:
          _stack.add(_last(3));
        case 0x7D:
          _stack.add(<Object?, Object?>{});
        case 0x51: // the numbers of a matrix: ('storage', kind, part, device, count)
          final [_, kind, part, _, count] = _stack.removeLast() as List;
          _stack.add((kind, part as String, count as int));
        case 0x52:
          final [function, given] = _last(2);
          _stack.add(_made(function as (String,), given as List));
        case 0x73:
          final [key, value] = _last(2);
          (_stack.last as Map)[key] = value;
        case 0x75:
          final all = _taken(), map = _stack.last as Map;
          if (all.length.isOdd) throw _unknown;
          for (var i = 0; i < all.length; i += 2) {
            map[all[i]] = all[i + 1];
          }
        case 0x62: // further notes on the last thing
          _stack.removeLast();
        case 0x2E:
          return _stack.single;
        default:
          throw _unknown;
      }
    }
    throw _unknown;
  }

  Object _made((String,) function, List<Object?> given) {
    if (function.$1 == 'collections.OrderedDict') return <Object?, Object?>{};
    if (function.$1 != 'torch._utils._rebuild_tensor_v2') throw _unknown;
    if (given.length < 4) throw _unknown;
    final (kind as (String,), String part, int count) = given[0]! as (Object?, String, int);
    if (given[2] is! List || given[3] is! List) throw _unknown;
    final rawShape = given[2]! as List, rawSteps = given[3]! as List;
    if (rawShape.length != rawSteps.length) throw _unknown;
    final shape = <int>[], steps = <int>[];
    for (var i = 0; i < rawShape.length; i++) {
      final d = rawShape[i], s = rawSteps[i];
      if (d is! int || s is! int || d < 0 || s < 0) throw _unknown;
      shape.add(d);
      steps.add(s);
    }
    // Row by row, from the first number to the last.
    var all = 1;
    for (var i = shape.length - 1; i >= 0; i--) {
      if (steps[i] != all && shape[i] != 1) throw _unknown;
      if (shape[i] > 0 && all > _maxTensorBytes ~/ shape[i]) throw _unknown;
      all *= shape[i];
    }
    final width = switch (kind.$1) {
      'torch.FloatStorage' => 4,
      'torch.LongStorage' => 8,
      final other => throw FormatException('Unsupported numbers: $other'),
    };
    if (given[1] != 0 || count != all) throw _unknown;
    return (part: part, shape: shape, width: width);
  }
}
