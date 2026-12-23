import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'gguf_writer.dart';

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

  final out = GgufWriter();
  out.text('general.architecture', 'marian');
  out.text('general.name', name);
  out.whole('marian.vocab_size', vocabularySize);
  out.whole('marian.d_model', size);
  for (final side in ['encoder', 'decoder']) {
    out.whole('marian.$side.n_layers', number('${side}_layers'));
    out.whole('marian.$side.n_heads', number('${side}_attention_heads'));
    out.whole('marian.$side.ffn_dim', number('${side}_ffn_dim'));
  }
  out.whole('marian.max_position_embeddings', positions);
  out.whole('marian.scale_embedding', settings['scale_embedding'] == true ? 1 : 0);
  out.whole('marian.normalize_before', 0);
  out.text('marian.activation_function', settings['activation_function'] as String);
  out.whole('marian.eos_token_id', number('eos_token_id'));
  out.whole('marian.pad_token_id', number('pad_token_id'));
  out.whole('marian.unk_token_id', tokens.indexOf('<unk>'));
  out.whole('marian.decoder_start_token_id', number('decoder_start_token_id'));
  out.list('marian.suppress_token_ids', 5, [number('pad_token_id')], out.u32);
  out.whole('marian.gen.num_beams', settings['num_beams'] as int? ?? 4);
  out.whole('marian.gen.max_length', settings['max_length'] as int? ?? 512);
  out.whole('marian.gen.early_stopping', settings['early_stopping'] == true ? 1 : 0);
  out.text('marian.source_lang', '');
  out.text('marian.target_lang', '');
  out.text('tokenizer.ggml.model', 'marian');
  out.list('tokenizer.ggml.tokens', 8, tokens, out.string);
  for (final (side, bytes) in [('source', sourcePieces), ('target', targetPieces)]) {
    final model = _readPieces(bytes);
    final pre = 'tokenizer.marian.$side.';
    out.list('${pre}pieces', 8, model.pieces, out.string);
    out.list('${pre}scores', 6, model.scores, out.f32);
    out.list('${pre}types', 5, model.types, out.u32);
    if (model.map.isNotEmpty) {
      out.raw('${pre}charsmap', model.map);
    }
    out.text('${pre}normalizer', 'nmt_nfkc');
    out.yes('${pre}add_dummy_prefix', true);
    out.yes('${pre}remove_extra_whitespaces', true);
    out.yes('${pre}escape_whitespaces', true);
  }
  await write(out.head([for (final m in matrices) (name: m.name, shape: m.shape, type: m.type)]));

  final total = matrices.fold(0, (n, m) => n + alignedSize(m.type, m.shape));
  var done = 0;
  for (final m in matrices) {
    final rows = m.shape.length == 1 ? 1 : m.shape.first, columns = m.shape.last;
    final positional = m.name.endsWith('pos_emb');
    // A few thousand rows at a time, to spare memory.
    for (var r = 0; r < rows; r += 4096) {
      final to = min(rows, r + 4096);
      final numbers = positional
          ? _positions(r, to, columns)
          : floatsOf(await weights(m.from + r * columns * 4, m.from + to * columns * 4));
      final part = m.type == 8 ? eightBits(numbers) : Uint8List.sublistView(numbers);
      await write(part);
      done += part.length;
      onProgress?.call(done / total);
    }
    final gap = alignedSize(m.type, m.shape) - sizeOf(m.type, m.shape);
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
