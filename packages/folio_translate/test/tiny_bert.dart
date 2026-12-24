/// A tiny model of the kind BERT, made of numbers without sense.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';

const tinySize = 40, _vocabulary = 1700;

/// A few words of Hebrew, and filling so that the matrix is stored in 8 bits.
final tinyWords = [
  '[UNK]', '[CLS]', '[SEP]', '[PAD]', '[MASK]', '[BLANK]', '.', ',', '"', 'ברא', 'בראשית', //
  'ראשית', 'אלהים', '##ים', 'אל', 'שמים', 'ארץ', 'הארץ', '##ת', 'ה', '##שמים', 'ואת', 'את', 'ו',
  'א', 'ב',
  for (var i = 0; i < _vocabulary - 26; i++) 'w$i',
];

final tinyEncoder = {
  'bert.embeddings.word_embeddings.weight': [_vocabulary, tinySize],
  'bert.embeddings.position_embeddings.weight': [32, tinySize],
  'bert.embeddings.token_type_embeddings.weight': [2, tinySize],
  ..._norm('bert.embeddings.LayerNorm'),
  for (final i in [0, 1]) ...{
    for (final n in ['query', 'key', 'value'])
      ..._layer('bert.encoder.layer.$i.attention.self.$n', tinySize),
    ..._layer('bert.encoder.layer.$i.attention.output.dense', tinySize),
    ..._norm('bert.encoder.layer.$i.attention.output.LayerNorm'),
    ..._layer('bert.encoder.layer.$i.intermediate.dense', 48),
    ..._layer('bert.encoder.layer.$i.output.dense', tinySize, 48),
    ..._norm('bert.encoder.layer.$i.output.LayerNorm'),
  },
};

const _features = [4, 6, 5, 5];
final tinyParser = {
  ..._layer('syntax.query', 8),
  ..._layer('syntax.key', 8),
  ..._layer('syntax.cls', 50, 2 * tinySize),
  ..._layer('classifier', 27),
  'prefix.prefix_class_embeddings.weight': [9, 5],
  ..._layer('prefix.transform', tinySize, tinySize + 40),
  for (var i = 0; i < 8; i++) ..._layer('prefix.classifiers.$i', 2),
  'cls.predictions.bias': [_vocabulary],
  ..._layer('cls.predictions.transform.dense', tinySize),
  ..._norm('cls.predictions.transform.LayerNorm'),
  ..._layer('morph.prefix_cls', 6),
  ..._layer('morph.pos_cls', 16),
  ..._layer('morph.suffix_cls', 3),
  for (final (i, n) in _features.indexed) ...{
    ..._layer('morph.features_cls.$i', n),
    ..._layer('morph.suffix_features_cls.$i', n),
  },
};

Map<String, List<int>> _layer(String name, int rows, [int columns = tinySize]) => {
  '$name.weight': [rows, columns],
  '$name.bias': [rows],
};
Map<String, List<int>> _norm(String name) => {
  '$name.weight': [tinySize],
  '$name.bias': [tinySize],
};

/// Numbers that a program in Python can make as well.
Float32List numbersFor(String name, int count) {
  final seed = name.codeUnits.fold(0, (a, b) => a + b) * 31 + name.length;
  final out = Float32List(count);
  for (var i = 0; i < count; i++) {
    out[i] = ((i * 7919 + i ~/ 97 * 331 + seed * 104729) % 1009) / 1009 - 0.5;
    if (name.contains('LayerNorm.weight')) out[i] += 1;
    // Only real words are likely to be dictionary forms.
    if (name == 'cls.predictions.bias' && (i < 6 || i >= 26)) out[i] -= 9;
  }
  return out;
}

/// A file as models are published: safetensors.
Uint8List published(Map<String, List<int>> shapes) {
  final head = <String, Object?>{}, data = BytesBuilder();
  shapes.forEach((name, shape) {
    final from = data.length;
    data.add(Uint8List.sublistView(numbersFor(name, shape.reduce((a, b) => a * b))));
    head[name] = {
      'dtype': 'F32',
      'shape': shape,
      'data_offsets': [from, data.length],
    };
  });
  final text = utf8.encode(jsonEncode(head));
  return (BytesBuilder()
        ..add(Uint8List(8)..buffer.asByteData().setUint32(0, text.length, Endian.little))
        ..add(text)
        ..add(data.takeBytes()))
      .takeBytes();
}

String tinyConfig([String kind = 'bert']) => jsonEncode({
  'model_type': kind,
  'hidden_act': 'gelu',
  'hidden_size': tinySize,
  'num_hidden_layers': 2,
  'num_attention_heads': 4,
  'intermediate_size': 48,
  'max_position_embeddings': 32,
  'layer_norm_eps': 1e-12,
  'vocab_size': _vocabulary,
});

String tinyTokenizer({required bool own}) => jsonEncode({
  'normalizer': own
      ? {
          'type': 'Sequence',
          'normalizers': [
            {'type': 'NFD'},
            {'type': 'Lowercase'},
            {'type': 'StripAccents'},
            {
              'type': 'Replace',
              'pattern': {'Regex': '[^\u0590-\u05ff\u0000-\u200c]+'},
              'content': '[UNK]',
            },
          ],
        }
      : {'type': 'BertNormalizer', 'lowercase': true, 'clean_text': true},
  'pre_tokenizer': own
      ? {
          'type': 'Split',
          'pattern': {'Regex': r'\[UNK\]|\w*[א-ת]\"[א-ת]\w*|\w+|\p{P}|[^\w\s]+'},
          'behavior': 'Removed',
          'invert': true,
        }
      : {'type': 'BertPreTokenizer'},
  'model': {
    'type': 'WordPiece',
    'unk_token': '[UNK]',
    'continuing_subword_prefix': '##',
    'vocab': {for (final (i, w) in tinyWords.indexed) w: i},
  },
});

Future<Uint8List> tinyBert(Map<String, List<int>> shapes, {required bool own}) async {
  final out = BytesBuilder(), all = published(shapes);
  await convertBert(
    config: tinyConfig(),
    tokenizer: tinyTokenizer(own: own),
    weights: inParts(all),
    write: (part) async => out.add(part),
  );
  return out.takeBytes();
}

/// In parts that end anywhere, as they arrive from the net.
Stream<List<int>> inParts(Uint8List all) => Stream.fromIterable([
  for (var i = 0; i < all.length; i += 9973)
    all.sublist(i, i + 9973 > all.length ? all.length : i + 9973),
]);
