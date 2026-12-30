part of 'parallel_navigation.dart';

typedef _Prediction = (String, int, int, int);

// Bump when prediction semantics or row layout change. A row is the method,
// predicted token and half-open target passage range. Zero means no match.
const _methods = ['none', 'position', 'sequence', 'structure', 'lexical'];
const _rowSize = 13;
const _headerSize = 32;

String parallelMapName(String a, String b) =>
    '${sha256.convert(utf8.encode(jsonEncode([a, b])))}.parallel';

Digest _signature(Pack source, Pack target, Uint8List rows) => sha256.convert([
  3,
  ...sha256.convert(source.bytes).bytes,
  ...sha256.convert(target.bytes).bytes,
  ...sha256.convert(rows).bytes,
]);

/// Return new bytes only on a cache miss. Never persist previews, reader
/// decisions or semantic rankings. Reverse comparisons are independent.
({ParallelSuggestions result, Uint8List? replacement}) compareWithMap(
  Pack source,
  int passage,
  Pack target,
  Uint8List? cached,
) {
  final index = ParallelIndex(source, target);
  final count = source.passageCount;
  // Direct references and editorial chapters already have an index. Bound cold sequence search
  // on large books, particularly on web where compute runs synchronously.
  if (passage < 0 ||
      passage >= count ||
      target.tokenCount == 0 ||
      count > 4096 ||
      index._teaching ||
      index._study ||
      index._judaica ||
      index._reference ||
      index.usesEditorialAddresses ||
      index._editorialPair) {
    return (result: index.at(passage), replacement: null);
  }
  final size = _headerSize + count * _rowSize;
  ParallelSuggestions read(ByteData data) {
    final offset = passage * _rowSize;
    final method = data.getUint8(offset);
    if (method == 0) return (method: 'none', choices: <ParallelPreview>[]);
    final token = data.getUint32(offset + 1);
    final first = data.getUint32(offset + 5), last = data.getUint32(offset + 9);
    if (method >= _methods.length ||
        first >= last ||
        last > target.passageCount ||
        token < target.start(first) ||
        token >= target.end(last - 1)) {
      throw const FormatException('Invalid alignment row');
    }
    return index._render((_methods[method], token, first, last));
  }

  if (cached != null && cached.length == size) {
    final rows = Uint8List.sublistView(cached, _headerSize);
    if (Digest(cached.sublist(0, _headerSize)) == _signature(source, target, rows)) {
      try {
        return (result: read(ByteData.sublistView(rows)), replacement: null);
      } on FormatException {
        // Replace invalid rows with a fresh map.
      }
    }
  }
  final bytes = Uint8List(size);
  final rows = Uint8List.sublistView(bytes, _headerSize);
  final data = ByteData.sublistView(rows);
  for (var i = 0; i < count; i++) {
    final prediction = index._predict(i);
    if (prediction == null) continue;
    final (method, token, first, last) = prediction;
    final offset = i * _rowSize;
    data.setUint8(offset, _methods.indexOf(method));
    data.setUint32(offset + 1, token);
    data.setUint32(offset + 5, first);
    data.setUint32(offset + 9, last);
  }
  bytes.setRange(0, _headerSize, _signature(source, target, rows).bytes);
  return (result: read(data), replacement: bytes);
}
