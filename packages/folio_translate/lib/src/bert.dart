import 'dart:typed_data';

import 'gguf.dart';
import 'kernel.dart';
import 'layers.dart';

/// The encoder of a BERT model: gives a vector for each piece of a text that
/// tells what the piece means where it stands.
class BertEncoder {
  BertEncoder(GgufFile file) {
    final architecture = file.values['general.architecture'];
    if (architecture != 'bert' && architecture != 'xlmr') {
      throw const FormatException('This model is not a BERT or XLM-R encoder');
    }
    // CrispEmbed's converted BERTs use the encoder tensor names. Bind
    // aliases without copying a second set of weights into browser memory.
    if (architecture == 'bert' && file.values.containsKey('bert.num_hidden_layers')) {
      for (final pair in const {
        'embedding_length': 'hidden_size',
        'attention.head_count': 'num_attention_heads',
        'attention.layer_norm_epsilon': 'layer_norm_eps',
        'block_count': 'num_hidden_layers',
      }.entries) {
        file.values['bert.${pair.key}'] = file.values['bert.${pair.value}']!;
      }
      final names = {
        'token_types': 'token_type_embd',
        'token_embd_norm': 'embd_ln',
        for (var i = 0; i < (file.values['bert.block_count'] as int); i++)
          for (final pair in const {
            'attn_q': 'attn.q',
            'attn_k': 'attn.k',
            'attn_v': 'attn.v',
            'attn_output': 'attn.o',
            'attn_output_norm': 'ln1',
            'layer_output_norm': 'ln2',
            'ffn_up': 'ffn.fc1',
            'ffn_down': 'ffn.fc2',
          }.entries)
            'blk.$i.${pair.key}': 'enc.$i.${pair.value}',
      };
      for (final name in names.entries) {
        for (final end in ['weight', 'bias']) {
          if (file.matrices['${name.value}.$end'] case final matrix?) {
            file.matrices['${name.key}.$end'] = matrix;
          }
        }
      }
    }
    int number(String key) => file.values['$architecture.$key'] as int;
    size = number('embedding_length');
    _heads = number('attention.head_count');
    final least = (file.values['$architecture.attention.layer_norm_epsilon'] as num).toDouble();
    LayerNorm norm(String name) => layerNorm(file, name, least: least);
    Linear linear(String name) => layer(file, name, columns: size, kernel: kernel);
    _words = matrixOf(file, 'token_embd.weight', columns: size);
    _positions = matrixOf(file, 'position_embd.weight', columns: size);
    final offset =
        file.values['$architecture.position_offset'] ?? (architecture == 'bert' ? 0 : null);
    if (offset is! int || offset < 0 || offset >= _positions.rows) {
      throw const FormatException('Invalid encoder position offset');
    }
    _positionOffset = offset;
    _kind = Float32List(size);
    file.matrices['token_types.weight']?.read(0, _kind);
    _first = norm('token_embd_norm');
    for (var i = 0; i < number('block_count'); i++) {
      final n = 'blk.$i', up = linear('$n.ffn_up');
      _layers.add((
        q: linear('$n.attn_q'),
        k: linear('$n.attn_k'),
        v: linear('$n.attn_v'),
        o: linear('$n.attn_output'),
        attended: norm('$n.attn_output_norm'),
        up: up,
        down: layer(file, '$n.ffn_down', columns: up.weight.rows, kernel: kernel),
        forwarded: norm('$n.layer_output_norm'),
      ));
    }
  }

  static Matrix matrixOf(GgufFile file, String name, {int? columns}) {
    final whole = file.matrices[name] ?? (throw FormatException('The model lacks "$name"'));
    return columns == null || columns == whole.columns
        ? whole
        : Matrix.part(whole, columns: columns);
  }

  static Linear layer(GgufFile file, String name, {int? columns, Kernel? kernel}) => Linear(
    matrixOf(file, '$name.weight', columns: columns),
    matrixOf(file, '$name.bias').toList(),
    kernel: kernel,
  );

  static LayerNorm layerNorm(GgufFile file, String name, {required double least}) => LayerNorm(
    matrixOf(file, '$name.weight').toList(),
    matrixOf(file, '$name.bias').toList(),
    least: least,
  );

  /// How many numbers a vector has.
  late final int size;

  /// How many pieces a text may have.
  int get longest => _positions.rows - _positionOffset;
  final kernel = Kernel();
  late final int _heads, _positionOffset;
  late final Matrix _words, _positions;
  late final Float32List _kind;
  late final LayerNorm _first;
  final _layers =
      <
        ({
          Linear q,
          Linear k,
          Linear v,
          Linear o,
          LayerNorm attended,
          Linear up,
          Linear down,
          LayerNorm forwarded,
        })
      >[];

  /// The vectors for the pieces [ids], one after the other. They come with the
  /// last step; the others give null, so that a page can stay responsive.
  Iterable<Float32List?> steps(List<int> ids) sync* {
    final n = ids.length;
    if (n > longest) throw ArgumentError('Too many encoder tokens');
    var x = Float32List(n * size);
    final word = Float32List(size), place = Float32List(size);
    for (final (i, id) in ids.indexed) {
      _words.read(id, word);
      _positions.read(i + _positionOffset, place);
      for (var j = 0; j < size; j++) {
        x[i * size + j] = word[j] + place[j] + _kind[j];
      }
    }
    x = _first(x, n);
    for (final layer in _layers) {
      yield null;
      final seen = attend(kernel, layer.q(x, n), layer.k(x, n), layer.v(x, n), n, _heads);
      x = layer.attended.add(x, layer.o(seen, n), n);
      final fed = feed(kernel, layer.up, layer.down, Activation.gelu, x, n);
      x = layer.forwarded.add(x, fed, n);
    }
    yield x;
  }
}
