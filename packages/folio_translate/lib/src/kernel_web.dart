import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'kernel_plain.dart' as plain;

export 'kernel_plain.dart' hide Kernel, PlainTiles;

/// Multiplies in WebAssembly, which can work on four numbers at once in a
/// browser. Old browsers that cannot do that go number by number.
class Kernel {
  static final _Module? _module = () {
    try {
      return _Module(base64Decode(_code).toJS);
    } on Object {
      return null;
    }
  }();

  late final _Exports? _exports = _module == null ? null : _Instance(_module!).exports;

  /// Up to here the memory is taken. The rest is for vectors.
  var _used = 0;

  plain.Tiles tiles(Float32List numbers, int rows, int columns) {
    final exports = _exports;
    if (exports == null) return plain.PlainTiles(numbers, rows, columns);
    final at = _used;
    _used += numbers.lengthInBytes;
    _numbers(at, numbers.length).setAll(0, numbers);
    return _WebTiles(this, at, rows, columns);
  }

  /// A view of the memory. Growing makes all earlier views useless.
  Float32List _numbers(int at, int length) {
    final memory = _exports!.memory;
    final missing = at + length * 4 - memory.buffer.toDart.lengthInBytes;
    if (missing > 0) memory.grow((missing + _page - 1) ~/ _page);
    return memory.buffer.toDart.asFloat32List(at, length);
  }

  static const _page = 65536;
}

class _WebTiles implements plain.Tiles {
  _WebTiles(this._kernel, this._at, this._rows, this._columns);

  final Kernel _kernel;
  final int _at, _rows, _columns;

  @override
  void multiply(Float32List x, int n, Float32List y) {
    final from = _kernel._used, size = n * _columns;
    final memory = _kernel._numbers(from, size + y.length)..setRange(0, size, x);
    _kernel._exports!.multiply(_at, _rows, _columns, from, n, from + size * 4);
    y.setRange(0, y.length, memory, size);
  }
}

@JS('WebAssembly.Module')
extension type _Module._(JSObject _) implements JSObject {
  external _Module(JSUint8Array code);
}

@JS('WebAssembly.Instance')
extension type _Instance._(JSObject _) implements JSObject {
  external _Instance(_Module module);
  external _Exports get exports;
}

extension type _Exports._(JSObject _) implements JSObject {
  external _Memory get memory;
  external void multiply(int tiles, int rows, int columns, int x, int n, int y);
}

extension type _Memory._(JSObject _) implements JSObject {
  external JSArrayBuffer get buffer;
  external int grow(int pages);
}

/// Made by tool/generate_wasm.js.
const _code =
    'AGFzbQEAAAABCgFgBn9/f39/fwADAgEABQYBAQGAgAQHFQIGbWVtb3J5AgAIbXVsdGlwbHkAAAqHBQGEBQIJfwl7'
    'IAJBAnQhBiABQQJ0IQcgACABIAZsaiEIA0AgACAGQQN0aiEJIAMhDCAFIQ0gBCEOAkADQCAOQQNJDQH9DAAAAAAA'
    'AAAAAAAAAAAAAAAhD/0MAAAAAAAAAAAAAAAAAAAAACEQ/QwAAAAAAAAAAAAAAAAAAAAAIRH9DAAAAAAAAAAAAAAA'
    'AAAAAAAhEv0MAAAAAAAAAAAAAAAAAAAAACET/QwAAAAAAAAAAAAAAAAAAAAAIRQgACEKIAwhCwNAIAr9AAQAIRUg'
    'Cv0ABBAhFiAL/QkCACEXIA8gFSAX/eYB/eQBIQ8gECAWIBf95gH95AEhECALIAZq/QkCACEXIBEgFSAX/eYB/eQB'
    'IREgEiAWIBf95gH95AEhEiALIAZBAXRq/QkCACEXIBMgFSAX/eYB/eQBIRMgFCAWIBf95gH95AEhFCAKQSBqIQog'
    'C0EEaiELIAogCUkNAAsgDSAP/QsEACANIBD9CwQQIA0gB2ohDSAMIAZqIQwgDSAR/QsEACANIBL9CwQQIA0gB2oh'
    'DSAMIAZqIQwgDSAT/QsEACANIBT9CwQQIA0gB2ohDSAMIAZqIQwgDkEDayEODAALCwJAA0AgDkUNAf0MAAAAAAAA'
    'AAAAAAAAAAAAACEP/QwAAAAAAAAAAAAAAAAAAAAAIRAgACEKIAwhCwNAIAr9AAQAIRUgCv0ABBAhFiAL/QkCACEX'
    'IA8gFSAX/eYB/eQBIQ8gECAWIBf95gH95AEhECAKQSBqIQogC0EEaiELIAogCUkNAAsgDSAP/QsEACANIBD9CwQQ'
    'IA0gB2ohDSAMIAZqIQwgDkEBayEODAALCyAFQSBqIQUgCSEAIAAgCEkNAAsL';
