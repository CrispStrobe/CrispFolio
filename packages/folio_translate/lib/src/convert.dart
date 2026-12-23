import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'gguf.dart';

/// Reads bytes [from] up to [to] of a file that may be too large for memory.
typedef ReadPart = Future<Uint8List> Function(int from, int to);

/// Turns a Marian model as Hugging Face publishes it into one GGUF file with
/// eight bits for most numbers. [weights] reads `model.safetensors`; the parts
/// of the new file go to [write] in their order.
///
/// The names and settings are those of CrispASR's `convert-marian-to-gguf.py`,
/// so its native engine reads the file, too.
Future<void> convertMarian({
  required String config,
  required String generation,
  required String vocabulary,
  required Uint8List sourcePieces,
  required Uint8List targetPieces,
  required ReadPart weights,
  required Future<void> Function(Uint8List part) write,
  String name = 'marian',
  void Function(double done)? onProgress,
}) async {
  final settings = {
    ...jsonDecode(config) as Map<String, Object?>,
    for (final e in (jsonDecode(generation) as Map<String, Object?>).entries)
      if (e.value != null) e.key: e.value,
  };
  int number(String key) =>
      settings[key] as int? ?? (throw FormatException('The model does not say its $key'));
  if (settings['model_type'] != 'marian') throw const FormatException('Not a Marian model');
  for (final other in ['normalize_before', 'normalize_embedding', 'add_final_layer_norm']) {
    if (settings[other] == true) throw FormatException('Models with $other are not supported');
  }
  if (settings['share_encoder_decoder_embeddings'] == false) {
    throw const FormatException('Models with two vocabularies are not supported');
  }
  final size = number('d_model'), vocabularySize = number('vocab_size');
  final tokens = List.filled(vocabularySize, '');
  (jsonDecode(vocabulary) as Map<String, Object?>).forEach((t, id) => tokens[id as int] = t);

  final headerSize = ByteData.sublistView(await weights(0, 8)).getUint32(0, Endian.little);
  final header = jsonDecode(utf8.decode(await weights(8, 8 + headerSize))) as Map<String, Object?>;

  final out = _Writer();
  var count = 0;
  void key(String name) {
    count++;
    out.string(name);
  }

  void text(String name, String value) {
    key(name);
    out
      ..u32(8)
      ..string(value);
  }

  void whole(String name, int value) {
    key(name);
    out
      ..u32(4)
      ..u32(value);
  }

  void yes(String name, bool value) {
    key(name);
    out
      ..u32(7)
      ..bytes([value ? 1 : 0]);
  }

  void list<T>(String name, int type, List<T> values, void Function(T value) add, {int? length}) {
    key(name);
    out
      ..u32(9)
      ..u32(type)
      ..u64(length ?? values.length);
    values.forEach(add);
  }

  // Which matrices there are.
  final positions = min(number('max_position_embeddings'), 1024);
  final matrices = <({String name, List<int> shape, int type, int from, int to})>[];
  for (final MapEntry(:key, :value) in header.entries) {
    if (key == '__metadata__') continue;
    final name = _nameOf(key);
    if (name == null) continue;
    final entry = value as Map<String, Object?>;
    if (entry['dtype'] != 'F32') throw FormatException('Unsupported numbers: ${entry['dtype']}');
    var shape = (entry['shape'] as List).cast<int>();
    if (name == 'final_logits_bias') shape = [shape.last];
    final [from, to] = (entry['data_offsets'] as List).cast<int>();
    final plain = shape.length == 1 || shape.last % 32 != 0;
    matrices.add((
      name: name,
      shape: shape,
      type: plain ? 0 : 8,
      from: 8 + headerSize + from,
      to: 8 + headerSize + to,
    ));
  }
  final expected = number('encoder_layers') * 16 + number('decoder_layers') * 26 + 2;
  if (matrices.length != expected) {
    throw FormatException('The model has ${matrices.length} matrices instead of $expected');
  }
  for (final n in ['enc.pos_emb', 'dec.pos_emb']) {
    matrices.add((name: n, shape: [positions, size], type: 0, from: 0, to: 0));
  }

  out
    ..bytes(ascii.encode('GGUF'))
    ..u32(3)
    ..u64(matrices.length);
  final countAt = out.length;
  out.u64(0);
  text('general.architecture', 'marian');
  text('general.name', name);
  whole('marian.vocab_size', vocabularySize);
  whole('marian.d_model', size);
  for (final side in ['encoder', 'decoder']) {
    whole('marian.$side.n_layers', number('${side}_layers'));
    whole('marian.$side.n_heads', number('${side}_attention_heads'));
    whole('marian.$side.ffn_dim', number('${side}_ffn_dim'));
  }
  whole('marian.max_position_embeddings', positions);
  whole('marian.scale_embedding', settings['scale_embedding'] == true ? 1 : 0);
  whole('marian.normalize_before', 0);
  text('marian.activation_function', settings['activation_function'] as String);
  whole('marian.eos_token_id', number('eos_token_id'));
  whole('marian.pad_token_id', number('pad_token_id'));
  whole('marian.unk_token_id', tokens.indexOf('<unk>'));
  whole('marian.decoder_start_token_id', number('decoder_start_token_id'));
  list('marian.suppress_token_ids', 5, [number('pad_token_id')], out.u32);
  whole('marian.gen.num_beams', settings['num_beams'] as int? ?? 4);
  whole('marian.gen.max_length', settings['max_length'] as int? ?? 512);
  whole('marian.gen.early_stopping', settings['early_stopping'] == true ? 1 : 0);
  text('marian.source_lang', '');
  text('marian.target_lang', '');
  text('tokenizer.ggml.model', 'marian');
  list('tokenizer.ggml.tokens', 8, tokens, out.string);
  for (final (side, bytes) in [('source', sourcePieces), ('target', targetPieces)]) {
    final model = _readPieces(bytes);
    final pre = 'tokenizer.marian.$side.';
    list('${pre}pieces', 8, model.pieces, out.string);
    list('${pre}scores', 6, model.scores, out.f32);
    list('${pre}types', 5, model.types, out.u32);
    if (model.map.isNotEmpty) {
      list('${pre}charsmap', 0, [model.map], out.bytes, length: model.map.length);
    }
    text('${pre}normalizer', 'nmt_nfkc');
    yes('${pre}add_dummy_prefix', true);
    yes('${pre}remove_extra_whitespaces', true);
    yes('${pre}escape_whitespaces', true);
  }
  out.fixU64(countAt, count);
  var offset = 0;
  int bytesOf(int type, List<int> shape) {
    final all = shape.fold(1, (a, b) => a * b);
    return type == 8 ? all ~/ 32 * 34 : all * 4;
  }

  int aligned(int n) => (n + 31) & ~31;
  for (final m in matrices) {
    out
      ..string(m.name)
      ..u32(m.shape.length);
    m.shape.reversed.forEach(out.u64);
    out
      ..u32(m.type)
      ..u64(offset);
    offset += aligned(bytesOf(m.type, m.shape));
  }
  out.bytes(Uint8List(aligned(out.length) - out.length));
  await write(out.take());

  final total = offset;
  var done = 0;
  for (final m in matrices) {
    final rows = m.shape.length == 1 ? 1 : m.shape.first, columns = m.shape.last;
    final positional = m.name.endsWith('pos_emb');
    // A few thousand rows at a time, to spare memory.
    for (var r = 0; r < rows; r += 4096) {
      final to = min(rows, r + 4096);
      final numbers = positional
          ? _positions(r, to, columns)
          : _floats(await weights(m.from + r * columns * 4, m.from + to * columns * 4));
      final part = m.type == 8 ? _eightBits(numbers) : _bytesOf(numbers);
      await write(part);
      done += part.length;
      onProgress?.call(done / total);
    }
    final size = bytesOf(m.type, m.shape), gap = aligned(size) - size;
    if (gap > 0) await write(Uint8List(gap));
  }
}

const _attention = {'q_proj': 'q', 'k_proj': 'k', 'v_proj': 'v', 'out_proj': 'o'};
const _parts = {
  'self_attn_layer_norm': 'attn_ln',
  'encoder_attn_layer_norm': 'cross_ln',
  'final_layer_norm': 'ffn_ln',
  'fc1': 'ffn_up',
  'fc2': 'ffn_down',
};

String? _nameOf(String name) {
  if (name == 'model.shared.weight') return 'shared.embed.weight';
  if (name == 'final_logits_bias') return name;
  if (name == 'lm_head.weight' || name.contains('.embed_')) return null;
  final m = RegExp(
    r'^model\.(encoder|decoder)\.layers\.(\d+)\.(.+)\.(weight|bias)$',
  ).firstMatch(name);
  if (m == null) throw FormatException('Unknown matrix "$name"');
  final part = m[3]!.split('.');
  final short = part.length == 2
      ? '${part[0] == 'self_attn' ? 'attn' : 'cross'}_${_attention[part[1]]}'
      : _parts[part[0]];
  return '${m[1]!.substring(0, 3)}.blk.${m[2]}.$short.${m[4]}';
}

Float32List _positions(int from, int to, int size) {
  final out = Float32List((to - from) * size), half = size ~/ 2;
  for (var p = from; p < to; p++) {
    for (var j = 0; j < size; j++) {
      final turn = p / pow(10000, 2 * (j % half) / size);
      out[(p - from) * size + j] = j < half ? sin(turn) : cos(turn);
    }
  }
  return out;
}

Float32List _floats(Uint8List bytes) => bytes.offsetInBytes % 4 == 0
    ? Float32List.sublistView(bytes)
    : Float32List.sublistView(Uint8List.fromList(bytes));

Uint8List _bytesOf(Float32List numbers) => Uint8List.sublistView(numbers);

/// Blocks of 32 numbers: a common factor and eight bits for each.
Uint8List _eightBits(Float32List numbers) {
  final out = Uint8List(numbers.length ~/ 32 * 34), data = ByteData.sublistView(out);
  for (var i = 0, at = 0; i < numbers.length; i += 32, at += 34) {
    var top = 0.0;
    for (var k = 0; k < 32; k++) {
      top = max(top, numbers[i + k].abs());
    }
    final scale = top / 127, by = scale == 0 ? 0.0 : 1 / scale;
    data.setUint16(at, toHalf(scale), Endian.little);
    for (var k = 0; k < 32; k++) {
      data.setInt8(at + 2 + k, (numbers[i + k] * by).round());
    }
  }
  return out;
}

class _Writer {
  var _out = BytesBuilder();
  final _fixes = <(int, int)>[];

  int get length => _out.length;
  void bytes(List<int> b) => _out.add(b);
  void u32(int v) => bytes(Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little));
  void f32(double v) => bytes(Uint8List(4)..buffer.asByteData().setFloat32(0, v, Endian.little));
  void u64(int v) {
    u32(v % 0x100000000);
    u32(v ~/ 0x100000000);
  }

  void string(String s) {
    final b = utf8.encode(s);
    u64(b.length);
    bytes(b);
  }

  /// Sets a number written before.
  void fixU64(int at, int value) => _fixes.add((at, value));

  Uint8List take() {
    final all = _out.takeBytes();
    for (final (at, value) in _fixes) {
      all.buffer.asByteData().setUint32(at, value, Endian.little);
    }
    _out = BytesBuilder();
    return all;
  }
}

/// What is needed from a SentencePiece model, a message in protocol buffers.
({List<String> pieces, List<double> scores, List<int> types, Uint8List map}) _readPieces(
  Uint8List bytes,
) {
  final pieces = <String>[], scores = <double>[], types = <int>[];
  var map = Uint8List(0);
  for (final (field, value) in _fields(bytes)) {
    if (field == 1 && value is Uint8List) {
      var text = '', score = 0.0, type = 1;
      for (final (f, v) in _fields(value)) {
        if (f == 1) text = utf8.decode(v as Uint8List);
        if (f == 2) score = v as double;
        if (f == 3) type = v as int;
      }
      pieces.add(text);
      scores.add(score);
      types.add(type);
    } else if (field == 2 && value is Uint8List) {
      for (final (f, v) in _fields(value)) {
        if (f == 3 && v != 1) throw const FormatException('Only unigram models are supported');
      }
    } else if (field == 3 && value is Uint8List) {
      for (final (f, v) in _fields(value)) {
        if (f == 2) map = v as Uint8List;
      }
    }
  }
  return (pieces: pieces, scores: scores, types: types, map: map);
}

Iterable<(int, Object)> _fields(Uint8List b) sync* {
  final data = ByteData.sublistView(b);
  var at = 0;
  int number() {
    var out = 0, factor = 1;
    while (true) {
      final byte = b[at++];
      out += (byte & 127) * factor;
      if (byte < 128) return out;
      factor *= 128;
    }
  }

  while (at < b.length) {
    final key = number();
    switch (key & 7) {
      case 0:
        yield (key >> 3, number());
      case 1:
        yield (key >> 3, data.getFloat64((at += 8) - 8, Endian.little));
      case 2:
        final length = number();
        yield (key >> 3, Uint8List.sublistView(b, (at += length) - length, at));
      case 5:
        yield (key >> 3, data.getFloat32((at += 4) - 4, Endian.little));
      default:
        throw const FormatException('Damaged SentencePiece model');
    }
  }
}
