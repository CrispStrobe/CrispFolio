import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'byte_input.dart';
import 'gguf_writer.dart';
import 'sentencepiece.dart';
import 'torch_file.dart';

/// Turns a BERT model as Hugging Face publishes it into one GGUF file with
/// eight bits for most numbers: a quarter of the size. [weights] is
/// `model.safetensors` or `pytorch_model.bin` as it arrives. Nothing of it is
/// kept, so that this also works in a browser; the parts of the new file go to
/// [write] in their order. How text is cut stands in [tokenizer]
/// (`tokenizer.json`), or for XLM-RoBERTa in [pieces]
/// (`sentencepiece.bpe.model`). Of a model with more, only the first [layers] are taken.
///
/// Names and settings are those of CrispEmbed's `convert-bert-to-gguf.py`. The
/// parts of a model for word analysis (see `HebrewModel`) keep their own names.
Future<void> convertBert({
  required String config,
  String? tokenizer,
  Uint8List? pieces,
  required Stream<List<int>> weights,
  required Future<void> Function(Uint8List part) write,
  String name = 'bert',
  int? layers,
  void Function(double done)? onProgress,
}) async {
  final settings = jsonDecode(config) as Map<String, Object?>;
  int number(String key) =>
      settings[key] as int? ?? (throw FormatException('The model does not say its $key'));
  final kind = settings['model_type'], roberta = '$kind'.endsWith('roberta');
  if (kind != 'bert' && !roberta ||
      settings['hidden_act'] != 'gelu' ||
      (settings['position_embedding_type'] ?? 'absolute') != 'absolute') {
    throw const FormatException('Not a BERT model of the usual kind');
  }
  final size = number('hidden_size'), all = number('num_hidden_layers');
  final blocks = min(layers ?? all, all);
  // RoBERTa counts places from 2, and leaves the first rows to other uses.
  final unused = roberta ? 2 : 0;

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
    ..whole('bert.context_length', number('max_position_embeddings') - unused)
    ..whole('bert.pooling_type', 1)
    ..yes('bert.normalize_embeddings', true);
  if (pieces != null) {
    _sentencePieces(out, pieces, number('vocab_size'));
  } else {
    _tokenizer(out, jsonDecode(tokenizer!) as Map<String, Object?>);
  }

  final input = ByteInput(weights);
  try {
    final (:list, :open) = await _contents(input);
    final matrices = <({String name, List<int> shape, int type, int at})>[];
    var total = 0;
    for (final (i, m) in list.indexed) {
      final name = _nameOf(m.name);
      if (name == null || _layerOf(name) >= blocks) continue;
      final small = m.shape.length == 1 || m.shape.first * m.shape.last < 1 << 16;
      final [...before, last] = m.shape;
      final rows = before.isEmpty ? 1 : before.first - (name == _places ? unused : 0);
      matrices.add((
        name: name,
        shape: before.isEmpty ? m.shape : [rows, last],
        type: small ? 0 : 8,
        at: i,
      ));
      total += rows * last;
    }
    final found = matrices.where((m) => _layerOf(m.name) >= 0).length;
    if (found != blocks * 16) {
      throw FormatException('The model has $found matrices in its layers, not ${blocks * 16}');
    }

    // Eight bits come in blocks of 32 numbers. Rows are filled up with zeros.
    List<int> shapeOf(List<int> shape, int type) =>
        type == 8 ? [shape.first, (shape.last + 31) & ~31] : shape;
    await write(
      out.head([
        for (final m in matrices) (name: m.name, shape: shapeOf(m.shape, m.type), type: m.type),
      ]),
    );
    var done = 0;
    for (final m in matrices) {
      await open(m.at);
      final rows = m.shape.length == 1 ? 1 : m.shape.first, columns = m.shape.last;
      if (m.name == _places) await input.skip(unused * columns * 4);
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
        onProgress?.call((done += count * columns) / total);
      }
      final gap = alignedSize(m.type, filled) - sizeOf(m.type, filled);
      if (gap > 0) await write(Uint8List(gap));
    }
  } finally {
    await input.close();
  }
}

/// The matrices of a model in the order of their numbers, and how to go on to
/// those of one of them.
typedef _Contents = ({
  List<({String name, List<int> shape})> list,
  Future<void> Function(int which) open,
});

Future<_Contents> _contents(ByteInput input) async {
  final first = await input.take(4);
  if (first.join(' ') == TorchFile.mark.join(' ')) {
    final file = TorchFile(input), all = await file.matrices();
    return (
      list: [for (final m in all) (name: m.name, shape: m.shape)],
      open: (int i) => file.open(all[i]),
    );
  }
  await input.skip(4);
  final size = ByteData.sublistView(first).getUint32(0, Endian.little);
  final header = jsonDecode(utf8.decode(await input.take(size))) as Map<String, Object?>;
  final all = <({String name, List<int> shape, int from})>[];
  for (final MapEntry(key: name, :value) in header.entries) {
    if (name == '__metadata__' || _nameOf(name) == null) continue;
    final entry = value as Map<String, Object?>;
    if (entry['dtype'] != 'F32') throw FormatException('Unsupported numbers: ${entry['dtype']}');
    all.add((
      name: name,
      shape: (entry['shape'] as List).cast(),
      from: 8 + size + ((entry['data_offsets'] as List).first as int),
    ));
  }
  all.sort((a, b) => a.from.compareTo(b.from));
  return (
    list: [for (final m in all) (name: m.name, shape: m.shape)],
    open: (int i) => input.skipTo(all[i].from),
  );
}

/// The pieces of XLM-RoBERTa, which has its own marks at the start and the end.
void _sentencePieces(GgufWriter out, Uint8List file, int count) {
  final model = readPieces(file);
  const marks = ['<s>', '<pad>', '</s>', '<unk>'];
  if (count != model.pieces.length + 2 || model.pieces.take(3).join() != '<unk><s></s>') {
    throw const FormatException('This model cuts text in a way that is not supported');
  }
  out
    ..text('tokenizer.ggml.model', 't5')
    ..list('tokenizer.ggml.tokens', 8, [...marks, ...model.pieces.skip(3), '<mask>'], out.string)
    ..list('tokenizer.ggml.scores', 6, [
      0.0, 0.0, 0.0, 0.0, //
      ...model.scores.skip(3), 0.0,
    ], out.f32)
    ..list('tokenizer.ggml.token_type', 5, [3, 3, 3, 2, ...model.types.skip(3), 3], out.u32)
    ..raw('tokenizer.ggml.precompiled_charsmap', model.map);
  for (final (i, name) in ['bos', 'padding', 'eos', 'unknown'].indexed) {
    out.whole('tokenizer.ggml.${name}_token_id', i);
  }
}

/// Describes how the model cuts text, from its `tokenizer.json`.
void _tokenizer(GgufWriter out, Map<String, Object?> json) {
  final model = json['model'] as Map<String, Object?>;
  if (model['type'] == 'BPE') return _bytePairs(out, json, model);
  if (model['type'] != 'WordPiece' || model['continuing_subword_prefix'] != '##') {
    throw const FormatException('Only models with WordPiece are supported');
  }
  final vocabulary = (model['vocab'] as Map<String, Object?>).cast<String, int>();
  out
    ..text('tokenizer.ggml.model', 'bert')
    ..whole('tokenizer.ggml.type', 0);
  _vocabulary(out, vocabulary, const {
    'cls': '[CLS]',
    'separator': '[SEP]',
    'sep': '[SEP]',
    'unknown': '[UNK]',
    'padding': '[PAD]',
  });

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

void _vocabulary(GgufWriter out, Map<String, int> vocabulary, Map<String, String> marks) {
  final tokens = List.filled(vocabulary.values.reduce(max) + 1, '');
  vocabulary.forEach((t, id) => tokens[id] = t);
  out.list('tokenizer.ggml.tokens', 8, tokens, out.string);
  marks.forEach((name, token) {
    out.whole(
      'tokenizer.ggml.${name}_token_id',
      vocabulary[token] ?? (throw FormatException('The model has no $token')),
    );
  });
}

/// For models that join bytes to pieces, as GPT-2 and RoBERTa do.
void _bytePairs(GgufWriter out, Map<String, Object?> json, Map<String, Object?> model) {
  if (json['normalizer'] != null ||
      json['pre_tokenizer'] is! Map ||
      (json['pre_tokenizer'] as Map)['type'] != 'ByteLevel' ||
      model['continuing_subword_prefix'] != null && model['continuing_subword_prefix'] != '' ||
      model['end_of_word_suffix'] != null && model['end_of_word_suffix'] != '') {
    throw const FormatException('This model cuts text in a way that is not supported');
  }
  out.text('tokenizer.ggml.model', 'gpt2');
  _vocabulary(out, (model['vocab'] as Map).cast(), const {
    'bos': '<s>',
    'eos': '</s>',
    'unknown': '<unk>',
    'padding': '<pad>',
  });
  out.list('tokenizer.ggml.merges', 8, [
    for (final m in model['merges'] as List) m is List ? m.join(' ') : m as String,
  ], out.string);
}

const _places = 'position_embd.weight';
const _outside = {
  'embeddings.word_embeddings.weight': 'token_embd.weight',
  'embeddings.position_embeddings.weight': _places,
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

int _layerOf(String name) => int.parse(RegExp(r'^blk\.(\d+)\.').firstMatch(name)?[1] ?? '-1');

/// Null for what is not needed: the summary of a text, repeated matrices.
String? _nameOf(String full) {
  final name = full.replaceFirst(RegExp(r'^(?:ro)?bert(?:a)?\.'), '');
  if (_outside[name] case final known?) return known;
  final m = RegExp(r'^encoder\.layer\.(\d+)\.(.+)\.(weight|bias)$').firstMatch(name);
  if (m != null) {
    final part = _inside[m[2]] ?? (throw FormatException('Unknown matrix "$full"'));
    return 'blk.${m[1]}.$part.${m[3]}';
  }
  final head = RegExp(r'^(syntax|prefix|morph|classifier|cls\.predictions)\.').hasMatch(name);
  return head && !name.startsWith('cls.predictions.decoder.') ? name : null;
}
