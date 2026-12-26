import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Zero-based OCR blocks after reflow and zero-based IA scan leaves. The
/// numbers intentionally describe this particular scan, including repeats.
/// See docs/MED_ALBERT.md for the inspection record.
const _starts = {
  0: ('Praelimina', 0, '1'),
  11: ('De caelesti hierarchia', 6, 'D ALBERTI MAGNI'),
  3785: ('De ecclesiastica hierarchia', 206, 'D.ALBERTI MAGNI;'),
  5593: ('De mystica theologia (117)', 322, "HBRVM 'B. D10NTSU"),
  5604: ('De ecclesiastica hierarchia (108–116 bis)', 323, 'io8 D.Alb.Mag.OrdPrjed.'),
  5725: ('De mystica theologia (117 bis)', 332, 'D. ALBERTI MAGNI'),
  6088: ('In epistolas', 352, 'D. ALBERTI MAGNI,'),
  7033: ('Indices', 412, 'INDEX CAPITVM'),
  8278: ('Compendium theologiae veritatis', 436, '. D.ALBERTI MAGNE'),
};

const _changes = {
  14: ('VE CAELESTI HIERARCHIA.', 'DE CÆLESTI HIERARCHIA.'),
  15: ('FRQLOGVS.', 'PROLOGVS.'),
  3789: ('COMME N T A R I I', 'COMMENTARII'),
  5729: ('DE MTSTl C A THEOLOGIA.', 'DE MYSTICA THEOLOGIA.'),
  6096: ('C A 1 0 JH 0 N A C H 0.', 'CAIO MONACHO.'),
  8278: ('. D.ALBERTI MAGNE', 'D. ALBERTI MAGNI,'),
  8284: ('prologfs.', 'PROLOGVS.'),
};

/// The ordinary OCR variant retains its numeric references. This separate
/// reading adds an outline and keeps the original block on every changed span.
ImportResult albertVolume(List<String> blocks, PackInfo info) {
  if (blocks.length != 13014 ||
      _starts.entries.any((e) => !blocks[e.key].startsWith(e.value.$3)) ||
      _changes.entries.any((e) => blocks[e.key] != e.value.$1)) {
    throw const FormatException('Unexpected OCR layout for Albert XIII (1651)');
  }
  final pack = PackBuilder(info);
  var title = '', leaf = 0;
  for (final (i, original) in blocks.indexed) {
    final start = pack.tokenCount;
    if (_starts[i] case final section?) {
      title = section.$1;
      leaf = section.$2;
      pack.annotations.add(Annotation('milestone', start, start, {'n': 'n$leaf'}));
    }
    final change = _changes[i];
    addPassage(pack, '$title.${i + 1}', change?.$2 ?? original);
    if (change != null) {
      pack.annotations.add(
        Annotation('ocr-correction', start, pack.tokenCount, {
          'before': original,
          'after': change.$2,
          'passage': '${i + 1}',
          'scan': '${info.source}/page/n$leaf',
        }),
      );
    }
  }
  return ImportResult(pack);
}
