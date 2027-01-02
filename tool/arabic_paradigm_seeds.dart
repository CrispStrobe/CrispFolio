import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

void main(List<String> args) {
  final pack = Pack.open(File(args.single).readAsBytesSync());
  final layer = pack.layer('camelCandidates')!;
  final keys = <String>{};
  for (int t = 0; t < pack.tokenCount; t++) {
    for (final c in decodeArabicCandidates(layer.value(t))) {
      final p = c['pos'], s = c['lex'];
      if ((p == 'noun' || p == 'verb') &&
          s is String &&
          RegExp(r'^[؀-ۿ]+$').hasMatch(s) &&
          camelRoot(c['root']) != null) {
        keys.add('$p $s');
      }
    }
  }
  print(keys.join('\n'));
}
