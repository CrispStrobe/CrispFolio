import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

const greekVoiceDigests = <String, String>{
  'dsp_decoder.npz': '5e492bc00f8268365e10cec092abe26a99cfefe96987b9920e53d6c39675ae9c',
  'front_q8.bin': '640eca5f7b3f367d619eea6cd1ddc9ef3ec6a5e458b0515f65987d6928260fd6',
  'nano_q8_meta.h': '114dd18404a2982f9cf99cb52e3b04143be3e7ed9eb5c7d44b42d32d230f869c',
  'vocab.json': 'ab32ea6a5a77e3e79c52ca8fb7b98c354f143ec49c61d17cdee7e624e675ce53',
};

/// Converts the four pinned model files to a little-endian CFVOICE1 stream.
Uint8List packGreekVoice(Map<String, Uint8List> files) {
  for (final entry in greekVoiceDigests.entries) {
    final bytes = files[entry.key];
    if (bytes == null) {
      throw FormatException('Voice pack file missing: ${entry.key}');
    }
    if (sha256.convert(bytes).toString() != entry.value) {
      throw FormatException('SHA-256 mismatch for ${entry.key}');
    }
  }

  final voice = _VoiceWriter();
  voice.add('VOCAB', [120], _vocabulary(files['vocab.json']!));
  _frontend(voice, files['front_q8.bin']!, files['nano_q8_meta.h']!);
  _decoder(voice, files['dsp_decoder.npz']!);
  return voice.finish();
}

int _elements(List<int> shape) => shape.fold<int>(1, (a, b) => a * b);

class _VoiceWriter {
  final _bytes = BytesBuilder(copy: false);
  final _names = <String>{};

  _VoiceWriter() {
    _bytes.add(ascii.encode('CFVOICE1'));
    _uint32(0);
  }

  void _uint32(int value) {
    final field = ByteData(4)..setUint32(0, value, Endian.little);
    _bytes.add(field.buffer.asUint8List());
  }

  void add(String name, List<int> shape, Uint8List values) {
    if (!_names.add(name) || values.length != 4 * _elements(shape)) {
      throw FormatException('Duplicate tensor or invalid shape for $name');
    }
    final key = ascii.encode(name);
    _uint32(key.length);
    _bytes.add(key);
    _uint32(shape.length);
    shape.forEach(_uint32);
    _bytes.add(values);
  }

  Uint8List finish() {
    final result = _bytes.takeBytes();
    ByteData.sublistView(result).setUint32(8, _names.length, Endian.little);
    return result;
  }
}

Uint8List _vocabulary(Uint8List bytes) {
  final document = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
  final vocab = document['vocab'] as Map<String, dynamic>;
  if (vocab.length != 120) {
    throw const FormatException('Expected 120 vocabulary entries');
  }
  final output = ByteData(120 * 4);
  final seen = <int>{};
  for (final entry in vocab.entries) {
    final index = entry.value;
    if (index is! int || index < 0 || index >= 120 || !seen.add(index)) {
      throw const FormatException('Invalid vocabulary index');
    }
    if (entry.key == '<unk>') continue; // Reserved zero code point.
    final point = entry.key.runes.single;
    if (point == 0 || (point >= 0xd800 && point <= 0xdfff)) {
      throw const FormatException('Invalid vocabulary character');
    }
    output.setFloat32(index * 4, point.toDouble(), Endian.little);
  }
  return output.buffer.asUint8List();
}

void _frontend(_VoiceWriter voice, Uint8List bytes, Uint8List metadata) {
  final definitions = RegExp(
    r'^[ \t]*#define[ \t]+([A-Za-z_]\w*)[ \t]+([0-9]+)\b',
    multiLine: true,
  );
  final constants = <String, int>{
    for (final match in definitions.allMatches(latin1.decode(metadata)))
      match[1]!: int.parse(match[2]!),
  };
  final data = ByteData.sublistView(bytes);
  int offset(String key) => constants['NOFF_$key']!;

  void floats(String name, String field, List<int> shape) {
    final start = offset(field);
    final end = start + 4 * _elements(shape);
    voice.add(name, shape, Uint8List.sublistView(bytes, start, end));
  }

  void layer(String name, int outputs, int inputs, [int? kernel]) {
    final width = inputs * (kernel ?? 1);
    final stride = constants['NANO_${name}_N16']!;
    if (stride < width) {
      throw FormatException('Invalid row width for $name');
    }
    final rows = offset('${name}_W8');
    final scales = offset('${name}_SCALE');
    final weights = ByteData(4 * outputs * width);
    var dest = 0;
    for (var row = 0; row < outputs; row++) {
      final scale = data.getFloat32(scales + 4 * row, Endian.little);
      final start = rows + stride * row;
      for (var col = 0; col < width; col++) {
        final value = scale * data.getInt8(start + col);
        weights.setFloat32(dest, value, Endian.little);
        dest += 4;
      }
    }
    final shape = [outputs, inputs, ?kernel];
    voice.add('${name}_W', shape, weights.buffer.asUint8List());
    floats('${name}_B', '${name}_BIAS', [outputs]);
  }

  floats('DUR_EMB', 'DUR_EMB_F32', [123, 26]);
  floats('AC_EMB', 'AC_EMB_F32', [123, 48]);
  layer('DUR_PROJ', 26, 29);
  layer('DUR_OUT', 1, 26);
  layer('AC_TPROJ', 48, 50);
  layer('AC_FPROJ', 48, 51);
  layer('AC_OUT', 100, 48);

  void blocks(String prefix, int channels, int kernel) {
    for (var i = 0; i < 3; i++) {
      final name = '$prefix$i';
      floats('${name}_SCALE', '${name}_SCALE_F32', [1]);
      layer('${name}_C0', channels, channels, kernel);
      layer('${name}_C1', channels, channels, kernel);
    }
  }

  blocks('DUR_B', 26, 3);
  blocks('AC_TB', 48, 5);
  blocks('AC_FB', 48, 5);
}

void _decoder(_VoiceWriter voice, Uint8List bytes) {
  const omit = {'minphase', 'noise_fft', 'mp_noclamp', 'pads', 'bands'};
  final archive = ZipDecoder().decodeBytes(bytes);
  for (final file in archive.files) {
    if (!file.isFile || !file.name.endsWith('.npy')) continue;
    final name = file.name.substring(0, file.name.length - 4);
    if (omit.contains(name)) continue;
    _decoderTensor(voice, name, file.content);
  }
}

// The pinned decoder uses NPY 1.0, C order and little-endian binary16.
void _decoderTensor(_VoiceWriter voice, String name, Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  if (bytes.length < 10 ||
      latin1.decode(Uint8List.sublistView(bytes, 0, 8)) != '\x93NUMPY\x01\x00') {
    throw FormatException('Unsupported NPY version for $name');
  }
  final start = 10 + data.getUint16(8, Endian.little);
  final header = latin1.decode(Uint8List.sublistView(bytes, 10, start));
  final dimensions = RegExp(r"'shape'\s*:\s*\(([^)]*)\)").firstMatch(header);
  if (dimensions == null ||
      !RegExp(r"'descr'\s*:\s*'<f2'").hasMatch(header) ||
      !RegExp(r"'fortran_order'\s*:\s*False").hasMatch(header)) {
    throw FormatException('Unsupported NPY layout for $name');
  }
  final shape = [
    for (final field in dimensions[1]!.split(','))
      if (field.trim().isNotEmpty) int.parse(field.trim()),
  ];
  final count = _elements(shape);
  if (start + 2 * count != bytes.length) {
    throw FormatException('Incorrect tensor size for $name');
  }
  final output = ByteData(count * 4);
  for (var i = 0; i < count; i++) {
    final bits = data.getUint16(start + i * 2, Endian.little);
    output.setUint32(i * 4, _expandHalf(bits), Endian.little);
  }
  voice.add(name, shape, output.buffer.asUint8List());
}

// Preserve signed zero and NaN payloads while changing the exponent bias.
int _expandHalf(int half) {
  final sign = (half & 0x8000) << 16;
  final exponent = (half >> 10) & 31;
  final fraction = half & 1023;
  if (exponent == 0) {
    if (fraction == 0) return sign;
    // A subnormal half has value fraction * 2^-24.
    final leading = fraction.bitLength - 1;
    final mantissa = (fraction - (1 << leading)) << (23 - leading);
    return sign | ((127 - 24 + leading) << 23) | mantissa;
  }
  final biased = exponent == 31 ? 255 : exponent + (127 - 15);
  return sign | (biased << 23) | (fraction << 13);
}
