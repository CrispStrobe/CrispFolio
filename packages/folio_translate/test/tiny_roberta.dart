/// A tiny model of the kind RoBERTa, made of numbers without sense, in the two
/// kinds of file that models are published in.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';

import 'tiny_bert.dart';

const _marks = ['<s>', '<pad>', '</s>', '<unk>', '<mask>'];

/// Every byte, a few pairs, and filling so that the matrix is stored in 8 bits.
/// `Ġ` stands for a space and `Î¸` for θ.
final _merges = ['Î ¸', 'Î µ', 'Î¸ Îµ', 'Ġ Î¸Îµ', 'Ġ g', 'o d', 'Ġg od', 'Ġ .'];
final robertaPieces = [
  ..._marks,
  for (final b in [
    for (var b = 0x21; b < 0x7F; b++) b,
    for (var b = 0xA1; b < 0x100; b++)
      if (b != 0xAD) b,
    for (var b = 0x100; b < 0x144; b++) b,
  ])
    String.fromCharCode(b),
  for (final m in _merges) m.replaceAll(' ', ''),
  for (var i = 0; i < 1700 - 269; i++) 'w$i',
];

final _encoder = {
  for (final MapEntry(:key, :value) in tinyEncoder.entries)
    'ro${key.replaceFirst('bert.', 'berta.')}': key.contains('token_type')
        ? [1, tinySize]
        : key.contains('position')
        ? [34, tinySize]
        : value,
};

String robertaConfig([String kind = 'roberta', List<String>? labels]) => jsonEncode({
  ...jsonDecode(tinyConfig(kind)) as Map<String, Object?>,
  'max_position_embeddings': 34,
  'layer_norm_eps': 1e-5,
  'type_vocab_size': 1,
  if (labels != null) ...{
    'architectures': ['XLMRobertaForTokenClassification'],
    'id2label': {for (final (i, l) in labels.indexed) '$i': l},
  },
});

String robertaTokenizer() => jsonEncode({
  'normalizer': null,
  'pre_tokenizer': {'type': 'ByteLevel', 'add_prefix_space': false},
  'model': {
    'type': 'BPE',
    'vocab': {for (final (i, p) in robertaPieces.indexed) p: i},
    'merges': _merges,
  },
});

/// The file as PyTorch writes it: an archive with a pickle and the numbers.
Uint8List robertaAsTorch({
  String function = 'torch._utils\n_rebuild_tensor_v2',
  Map<String, List<int>> more = const {},
}) {
  final p = BytesBuilder();
  void u32(int v) => p.add(Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little));
  void text(String s) {
    p.addByte(0x58);
    u32(utf8.encode(s).length);
    p.add(utf8.encode(s));
  }

  void whole(int v) {
    p.addByte(0x4A);
    u32(v);
  }

  void tuple(List<int> values) {
    p.addByte(0x28);
    values.forEach(whole);
    p.addByte(0x74);
  }

  // Older models have a list of places, in whole numbers of eight bytes.
  const places = 'roberta.embeddings.position_ids';
  final shapes = [
    const MapEntry(places, [1, 34]),
    ..._encoder.entries,
    ...more.entries,
  ];
  p
    ..add([0x80, 2])
    ..add(ascii.encode('ccollections\nOrderedDict\n'))
    ..add([0x29, 0x52, 0x71, 0, 0x28]);
  for (final (i, MapEntry(:key, :value)) in shapes.indexed) {
    final count = value.reduce((a, b) => a * b);
    text(key);
    p.add(ascii.encode('c$function\n'));
    p.add([0x28, 0x28]);
    text('storage');
    p.add(ascii.encode('ctorch\n${key == places ? 'Long' : 'Float'}Storage\n'));
    text('$i');
    text('cpu');
    whole(count);
    p.add([0x74, 0x51, 0x4B, 0]);
    tuple(value);
    tuple(value.length == 1 ? [1] : [value.last, 1]);
    p
      ..add([0x89])
      ..add(ascii.encode('ccollections\nOrderedDict\n'))
      ..add([0x29, 0x52, 0x74, 0x52]);
  }
  p.add([0x75, 0x2E]);

  final out = BytesBuilder(), directory = BytesBuilder();
  var parts = 0;
  void part(String name, List<int> data) {
    final from = out.length, path = utf8.encode('model/$name');
    final sum = _crc(data);
    // The numbers begin at multiples of 64.
    final gap = (64 - (from + 34 + path.length) % 64) % 64;
    final sizes = ByteData(12)
      ..setUint32(0, sum, Endian.little)
      ..setUint32(4, data.length, Endian.little)
      ..setUint32(8, data.length, Endian.little);
    out
      ..add([0x50, 0x4B, 3, 4, 0, 0, 8, 8, 0, 0, 0, 0, 0, 0])
      ..add(Uint8List(12))
      ..add([path.length, 0, 4 + gap, 0])
      ..add(path)
      ..add([0x46, 0x42, gap, 0])
      ..add(Uint8List(gap))
      ..add(data)
      ..add([0x50, 0x4B, 7, 8])
      ..add(sizes.buffer.asUint8List());
    directory
      ..add([0x50, 0x4B, 1, 2, 0, 0, 0, 0, 8, 8, 0, 0, 0, 0, 0, 0])
      ..add(sizes.buffer.asUint8List())
      ..add([path.length, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
      ..add(Uint8List(4)..buffer.asByteData().setUint32(0, from, Endian.little))
      ..add(path);
    parts++;
  }

  part('data.pkl', p.takeBytes());
  part('byteorder', ascii.encode('little'));
  for (final i in [for (var i = 0; i < shapes.length; i++) '$i']..sort()) {
    final MapEntry(:key, :value) = shapes[int.parse(i)];
    final count = value.reduce((a, b) => a * b) * (key == places ? 2 : 1);
    part('data/$i', Uint8List.sublistView(numbersFor(key, count)));
  }
  part('version', ascii.encode('3\n'));
  final from = out.length, size = directory.length;
  out
    ..add(directory.takeBytes())
    ..add([0x50, 0x4B, 5, 6, 0, 0, 0, 0, parts, 0, parts, 0])
    ..add(
      (ByteData(8)
            ..setUint32(0, size, Endian.little)
            ..setUint32(4, from, Endian.little))
          .buffer
          .asUint8List(),
    )
    ..add([0, 0]);
  return out.takeBytes();
}

int _crc(List<int> data) {
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc ^= b;
    for (var k = 0; k < 8; k++) {
      crc = crc & 1 == 1 ? crc >>> 1 ^ 0xEDB88320 : crc >>> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}

Uint8List robertaAsSafetensors() => published(_encoder);

/// A SentencePiece model with [pieces] besides its marks, and no table of
/// characters.
Uint8List sentencePieces(Map<String, double> pieces) {
  final out = BytesBuilder();
  void add(String text, double score, int type) {
    final t = utf8.encode(text);
    out
      ..add([0x0A, t.length + 9, 0x0A, t.length, ...t, 0x15])
      ..add(Uint8List(4)..buffer.asByteData().setFloat32(0, score, Endian.little))
      ..add([0x18, type]);
  }

  add('<unk>', 0, 2);
  add('<s>', 0, 3);
  add('</s>', 0, 3);
  pieces.forEach((text, score) => add(text, score, 1));
  return out.takeBytes();
}

Future<Uint8List> convertRoberta(
  Uint8List weights, {
  int? layers,
  Uint8List? pieces,
  String kind = 'roberta',
  List<String>? labels,
  String? script,
}) async {
  final out = BytesBuilder();
  await convertBert(
    config: robertaConfig(kind, labels),
    tokenizer: pieces == null ? robertaTokenizer() : null,
    pieces: pieces,
    layers: layers,
    script: script,
    weights: inParts(weights),
    write: (part) async => out.add(part),
  );
  return out.takeBytes();
}
