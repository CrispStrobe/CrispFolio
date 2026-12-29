import 'package:folio_translate/src/bert.dart';
import 'package:folio_translate/src/gguf.dart';

import 'random_gguf.dart';

/// Compare with independently sliced position rows, not a second invocation of
/// the same offset implementation. No model downloads or test-runner needed.
void verifyXlmrOffset() {
  GgufFile fixture(String arch, {int? offset}) => GgufFile(
    gguf(
      {
        'general.architecture': arch,
        '$arch.embedding_length': 8,
        '$arch.block_count': 0,
        '$arch.attention.head_count': 2,
        '$arch.attention.layer_norm_epsilon': 1e-5,
        if (offset != null) '$arch.position_offset': offset,
      },
      {
        'token_embd.weight': (8, 8),
        'position_embd.weight': (10, 8),
        'token_types.weight': (1, 8),
        'token_embd_norm.weight': (1, 8),
        'token_embd_norm.bias': (1, 8),
      },
    ),
  );
  final reference = fixture('bert');
  reference.matrices['position_embd.weight'] = Matrix.part(
    reference.matrices['position_embd.weight']!,
    from: 2,
  );
  final expected = BertEncoder(reference);
  final actual = BertEncoder(fixture('xlmr', offset: 2));
  final plain = BertEncoder(fixture('bert'));
  if (actual.longest != 8 || expected.longest != 8 || plain.longest != 10) {
    throw StateError('Wrong position capacity');
  }
  final ids = [0, 4, 7, 2];
  final a = actual.steps(ids).last!, b = expected.steps(ids).last!;
  final c = plain.steps(ids).last!;
  if (a.length != b.length ||
      List.generate(a.length, (i) => a[i] == b[i]).contains(false) ||
      !List.generate(a.length, (i) => a[i] != c[i]).contains(true)) {
    throw StateError('Position offset not applied exactly');
  }
  try {
    BertEncoder(fixture('xlmr'));
    throw StateError('Accepted missing XLM-R offset');
  } on FormatException {
    // Unknown position convention must fail closed.
  }
  for (final offset in [-1, 10]) {
    // Set directly to test corrupt signed metadata as well.
    final broken = fixture('xlmr');
    broken.values['xlmr.position_offset'] = offset;
    try {
      BertEncoder(broken);
      throw StateError('Accepted malformed offset');
    } on FormatException {
      // Expected.
    }
  }
  try {
    actual.steps(List.filled(9, 0)).last;
    throw StateError('Accepted too many tokens');
  } on ArgumentError {
    // Expected.
  }
}

void main() {
  verifyXlmrOffset();
  print('XLM-R offset fixture passed');
}
