import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'gguf_writer.dart';

/// Turns a BERT model as Hugging Face publishes it into one GGUF file with
/// eight bits for most numbers: a quarter of the size. [weights] is
/// `model.safetensors` as it arrives. Nothing of it is kept, so that this also
/// works in a browser; the parts of the new file go to [write] in their order.
///
/// Names and settings are those of CrispEmbed's `convert-bert-to-gguf.py`. The
/// parts of a model for word analysis (see `HebrewModel`) keep their own names.
Future<void> convertBert({
  required String config,
  required String tokenizer,
  required Stream<List<int>> weights,
  required Future<void> Function(Uint8List part) write,
  String name = 'bert',
  void Function(double done)? onProgress,
}) async {
  final settings = jsonDecode(config) as Map<String, Object?>;
  int number(String key) =>
      settings[key] as int? ?? (throw FormatException('The model does not say its $key'));
  if (settings['model_type'] != 'bert' ||
      settings['hidden_act'] != 'gelu' ||
      (settings['position_embedding_type'] ?? 'absolute') != 'absolute') {
    throw const FormatException('Not a BERT model of the usual kind');
  }
  final size = number('hidden_size'), blocks = number('num_hidden_layers');

  final out = GgufWriter()
    ..text('general.architecture', 'bert')
    ..text('general.name', name)
    ..whole('bert.embedding_length', size)
    ..whole('bert.block_count', blocks)
    ..whole('bert.attention.head_count', number('num_attention_heads'))
    ..whole('bert.feed_forward_length', number('intermediate_size'))
    ..number(
      'bert.attention.layer_norm_epsilon',
      (settings['layer_norm_eps'] as num? ?? 1e-12).toDouble(),
    )
    ..whole('bert.context_length', number('max_position_embeddings'))
    ..whole('bert.pooling_type', 1)
    ..yes('bert.normalize_embeddings', true);
  _tokenizer(out, jsonDecode(tokenizer) as Map<String, Object?>);

  final input = _Input(weights);
  try {
    final headerSize = ByteData.sublistView(await input.take(8)).getUint32(0, Endian.little);
    final header = jsonDecode(utf8.decode(await input.take(headerSize))) as Map<String, Object?>;
    // Where the numbers stand in the file is also their order in the new one.
    final matrices = <({String name, List<int> shape, int type, int from, int to})>[];
    for (final MapEntry(:key, :value) in header.entries) {
      final name = key == '__metadata__' ? null : _nameOf(key);
      if (name == null) continue;
      final entry = value as Map<String, Object?>;
      if (entry['dtype'] != 'F32') throw FormatException('Unsupported numbers: ${entry['dtype']}');
      final shape = (entry['shape'] as List).cast<int>();
      final [from, to] = (entry['data_offsets'] as List).cast<int>();
      final small = shape.length == 1 || shape.first * shape.last < 1 << 16;
      matrices.add((name: name, shape: shape, type: small ? 0 : 8, from: from, to: to));
    }
    matrices.sort((a, b) => a.from.compareTo(b.from));
    final layers = matrices.where((m) => m.name.startsWith('blk.')).length;
    if (layers != blocks * 16) {
      throw FormatException('The model has $layers matrices in its layers, not ${blocks * 16}');
    }

    // Eight bits come in blocks of 32 numbers. Rows are filled up with zeros.
    List<int> shapeOf(List<int> shape, int type) =>
        type == 8 ? [shape.first, (shape.last + 31) & ~31] : shape;
    await write(
      out.head([
        for (final m in matrices) (name: m.name, shape: shapeOf(m.shape, m.type), type: m.type),
      ]),
    );
    final total = matrices.isEmpty ? 0 : matrices.last.to;
    for (final m in matrices) {
      await input.skipTo(8 + headerSize + m.from);
      final rows = m.shape.length == 1 ? 1 : m.shape.first, columns = m.shape.last;
      final filled = shapeOf(m.shape, m.type), wide = filled.last;
      // About a megabyte at a time, to spare memory.
      final most = max(1, (1 << 18) ~/ columns);
      for (var r = 0; r < rows; r += most) {
        final count = min(rows - r, most);
        var numbers = floatsOf(await input.take(count * columns * 4));
        if (wide != columns) {
          final all = Float32List(count * wide);
          for (var i = 0; i < count; i++) {
            all.setRange(i * wide, i * wide + columns, numbers, i * columns);
          }
          numbers = all;
        }
        await write(m.type == 8 ? eightBits(numbers) : Uint8List.sublistView(numbers));
        onProgress?.call((m.from + (r + count) * columns * 4) / total);
      }
      final gap = alignedSize(m.type, filled) - sizeOf(m.type, filled);
      if (gap > 0) await write(Uint8List(gap));
    }
  } finally {
    await input.close();
  }
}

/// The parts of a stream of bytes, one after the other.
class _Input {
  _Input(Stream<List<int>> stream) : _parts = StreamIterator(stream);

  final StreamIterator<List<int>> _parts;
  var _part = Uint8List(0);

  /// The place in the part, and in all.
  int _at = 0, _place = 0;

  Future<void> _next() async {
    if (!await _parts.moveNext()) throw const FormatException('The model is incomplete');
    final part = _parts.current;
    _part = part is Uint8List ? part : Uint8List.fromList(part);
    _at = 0;
  }

  Future<Uint8List> take(int count) async {
    final out = Uint8List(count);
    for (var done = 0; done < count;) {
      if (_at == _part.length) await _next();
      final now = min(count - done, _part.length - _at);
      out.setRange(done, done + now, _part, _at);
      done += now;
      _at += now;
    }
    _place += count;
    return out;
  }

  Future<void> skipTo(int place) async {
    while (_place < place) {
      if (_at == _part.length) await _next();
      final now = min(place - _place, _part.length - _at);
      _at += now;
      _place += now;
    }
  }

  Future<void> close() => _parts.cancel();
}

/// Describes how the model cuts text, from its `tokenizer.json`.
void _tokenizer(GgufWriter out, Map<String, Object?> json) {
  final model = json['model'] as Map<String, Object?>;
  if (model['type'] != 'WordPiece' || model['continuing_subword_prefix'] != '##') {
    throw const FormatException('Only models with WordPiece are supported');
  }
  final vocabulary = (model['vocab'] as Map<String, Object?>).cast<String, int>();
  final tokens = List.filled(vocabulary.values.reduce(max) + 1, '');
  vocabulary.forEach((t, id) => tokens[id] = t);
  out
    ..text('tokenizer.ggml.model', 'bert')
    ..whole('tokenizer.ggml.type', 0)
    ..list('tokenizer.ggml.tokens', 8, tokens, out.string);
  for (final (name, token) in [
    ('cls', '[CLS]'),
    ('separator', '[SEP]'),
    ('sep', '[SEP]'),
    ('unknown', '[UNK]'),
    ('padding', '[PAD]'),
  ]) {
    out.whole(
      'tokenizer.ggml.${name}_token_id',
      vocabulary[token] ?? (throw FormatException('The model has no $token')),
    );
  }

  final normal = json['normalizer'] as Map<String, Object?>;
  final split = json['pre_tokenizer'] as Map<String, Object?>;
  if (normal['type'] == 'BertNormalizer' && split['type'] == 'BertPreTokenizer') {
    if (normal['lowercase'] == true && normal['strip_accents'] != false) return;
    throw const FormatException('Models that tell accents apart are not supported');
  }
  final steps = [
    for (final s in normal['normalizers'] as List? ?? const []) s as Map<String, Object?>,
  ];
  if (steps.take(3).map((s) => s['type']).join(' ') != 'NFD Lowercase StripAccents' ||
      steps.skip(3).any((s) => s['type'] != 'Replace') ||
      split['type'] != 'Split' ||
      split['behavior'] != 'Removed' ||
      split['invert'] != true) {
    throw const FormatException('This model cuts text in a way that is not supported');
  }
  String pattern(Object? p) => switch (p) {
    {'Regex': final String regex} => regex,
    {'String': final String text} => RegExp.escape(text),
    _ => throw const FormatException('This model cuts text in a way that is not supported'),
  };
  out
    ..text('tokenizer.folio.split', pattern(split['pattern']))
    ..list('tokenizer.folio.replace', 8, [
      for (final s in steps.skip(3)) ...[pattern(s['pattern']), s['content'] as String],
    ], out.string);
}

const _outside = {
  'embeddings.word_embeddings.weight': 'token_embd.weight',
  'embeddings.position_embeddings.weight': 'position_embd.weight',
  'embeddings.token_type_embeddings.weight': 'token_types.weight',
  'embeddings.LayerNorm.weight': 'token_embd_norm.weight',
  'embeddings.LayerNorm.bias': 'token_embd_norm.bias',
};
const _inside = {
  'attention.self.query': 'attn_q',
  'attention.self.key': 'attn_k',
  'attention.self.value': 'attn_v',
  'attention.output.dense': 'attn_output',
  'attention.output.LayerNorm': 'attn_output_norm',
  'intermediate.dense': 'ffn_up',
  'output.dense': 'ffn_down',
  'output.LayerNorm': 'layer_output_norm',
};

/// Null for what is not needed: the summary of a text, repeated matrices.
String? _nameOf(String full) {
  final name = full.startsWith('bert.') ? full.substring(5) : full;
  if (_outside[name] case final known?) return known;
  final m = RegExp(r'^encoder\.layer\.(\d+)\.(.+)\.(weight|bias)$').firstMatch(name);
  if (m != null) {
    final part = _inside[m[2]] ?? (throw FormatException('Unknown matrix "$full"'));
    return 'blk.${m[1]}.$part.${m[3]}';
  }
  final head = RegExp(r'^(syntax|prefix|morph|classifier|cls\.predictions)\.').hasMatch(name);
  return head && !name.startsWith('cls.predictions.decoder.') ? name : null;
}
