import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

const sentencesOutlineId = 'medieval-ocr.ia-bub-gb-r8njpc49ky8c-headings';
const dionysiusOutlineId = 'medieval-ocr.ia-bub-gb-cgsyeo2ovmac-headings';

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

// Book I has two discontinuities. The running heads at n351 and
// n595 locate surviving text, not the lost opening of a distinction.
const _sentences = {
  0: ('Titulus', 4, 'BEATI'),
  17: ('Index distinctionum', 6, 'INDE'),
  966: ('Prologus', 20, 'D. ALBERTI MAGNI,'),
  994: ('Prologus Magistri', 22, 'PROLOGVS MAGISTRI.'),
  1070: ('Distinctio I', 26, 'DISTINCTIO PRIMJ.'),
  1602: ('Distinctio II', 50, 'Distinctio secvnd'),
  2077: ('Distinctio III', 73, 'DISTINCTIO III.'),
  2820: ('Distinctio IV', 112, 'DISTINCTIO IV.'),
  3034: ('Distinctio V', 124, 'DISTINCTIO V.'),
  3282: ('Distinctio VI', 138, 'DISTINCTIO VI.'),
  3374: ('Distinctio VII', 143, 'DISTINCTIO VII.'),
  3582: ('Distinctio VIII', 154, 'DISTINCTIO VIII.'),
  4187: ('Distinctio IX', 185, 'DISTINCTIO IX.'),
  4604: ('Distinctio X', 207, 'DISTINCTIO X.'),
  4884: ('Distinctio XI', 223, 'DISTINCTIO XI.'),
  5080: ('Distinctio XII', 234, 'DISTINCTIO XII.'),
  5203: ('Distinctio XIII', 240, 'DISTINCTIO XIIL'),
  5454: ('Distinctio XIV', 257, 'DISTINCTIO XIV.'),
  5683: ('Distinctio XV', 269, 'DISTINCTIO XV.'),
  6096: ('Distinctio XVI', 288, 'distinctio XVI.'),
  6349: ('Distinctio XVII', 300, 'DISTINCTIO XVII.'),
  6651: ('Distinctio XVIII', 317, 'DISTINCTIO XVIII'),
  6856: ('Distinctio XIX', 329, 'DISTINCTIO XIX'),
  7284: ('Distinctio XX (fragmentum)', 351, 'In Lib.I Sent. Diftin6t.X IX. 536'),
  7405: ('Distinctio XXI', 356, 'DISTINCTIO XXL'),
  7492: ('Distinctio XXII', 361, 'DISTINCTIO XXII'),
  7652: ('Distinctio XXIII', 369, 'DISTINCTIO XXIIL'),
  7904: ('Distinctio XXIV', 385, 'distinctio XXIV-'),
  8122: ('Distinctio XXV', 396, 'DISTINCTIO XXV'),
  8302: ('Distinctio XXVI', 407, 'DISTINCTIO XXVI-'),
  8666: ('Distinctio XXVII', 426, 'DISTINCTIO XXVII'),
  8850: ('Distinctio XXVIII', 437, 'DISTINCTIO XXVIII'),
  9068: ('Distinctio XXIX', 451, 'DISTINCTIO XXIX'),
  9235: ('Distinctio XXX', 460, 'DISTINCTIO XXX-'),
  9377: ('Distinctio XXXI', 468, 'DISTINCTIO XXXI'),
  9632: ('Distinctio XXXII', 482, 'DISTINCTIO XXXII'),
  9813: ('Distinctio XXXIII', 494, 'DISTINCTIO XXXIIL'),
  10022: ('Distinctio XXXIV', 507, 'DISTINCTIO XXXIV-'),
  10169: ('Distinctio XXXV', 516, 'DISTINCTIO XXXV.'),
  10483: ('Distinctio XXXVI', 535, 'DISTINCTIO XXXVL'),
  10717: ('Distinctio XXXVII', 548, 'DISTINCTIO XXXVIL'),
  11290: ('Distinctio XXXVIII', 579, 'DISTINCTIO XXXVIIL'),
  11420: ('Distinctio XXXIX', 588, 'DISTINCTIO XXXIX-'),
  11558: ('Distinctio XL (fragmentum)', 595, "In Libil. Sene. Diftind; X L. ' ' 5 8 1"),
  11943: ('Distinctio XLI', 615, 'DISTINCTIO XLI'),
  12122: ('Distinctio XLII', 625, 'DISTINCTIO XLII'),
  12369: ('Distinctio XLIII', 638, 'DISTINCTIO XLIII'),
  12485: ('Distinctio XLIV', 645, 'DISTINCTIO XLIV-'),
  12638: ('Distinctio XLV', 653, 'DISTINCTIO XLV-'),
  12899: ('Distinctio XLVI', 665, "DISTINCTIO XLVI'"),
  13370: ('Distinctio XLVII', 691, 'DISTIMCTIO XLVII'),
  13429: ('Distinctio XLVIII', 695, 'DISTINCTIO XLVIII'),
  13585: ('Index rerum', 703, 'I N D E X'),
  14986: ('Index locorum Scripturae', 730, 'INDEX'),
};

const _sentencesChanges = {
  1070: ('DISTINCTIO PRIMJ.', 'DISTINCTIO PRIMA.'),
  1602: ('Distinctio secvnd', 'DISTINCTIO SECVNDA.'),
  5203: ('DISTINCTIO XIIL', 'DISTINCTIO XIII.'),
  7405: ('DISTINCTIO XXL', 'DISTINCTIO XXI.'),
  7652: ('DISTINCTIO XXIIL', 'DISTINCTIO XXIII.'),
  9813: ('DISTINCTIO XXXIIL', 'DISTINCTIO XXXIII.'),
  10483: ('DISTINCTIO XXXVL', 'DISTINCTIO XXXVI.'),
  10717: ('DISTINCTIO XXXVIL', 'DISTINCTIO XXXVII.'),
  11290: ('DISTINCTIO XXXVIIL', 'DISTINCTIO XXXVIII.'),
  13370: ('DISTIMCTIO XLVII', 'DISTINCTIO XLVII.'),
};

/// The ordinary OCR variant retains its numeric references. This separate
/// reading adds an outline and keeps the original block on every changed span.
ImportResult albertVolume(List<String> blocks, PackInfo info) {
  final bookOne = info.id == sentencesOutlineId;
  final starts = bookOne ? _sentences : _starts;
  final changes = bookOne ? _sentencesChanges : _changes;
  if (blocks.length != (bookOne ? 15103 : 13014) ||
      starts.entries.any((e) => !blocks[e.key].startsWith(e.value.$3)) ||
      changes.entries.any((e) => blocks[e.key] != e.value.$1)) {
    throw const FormatException('Unexpected OCR layout for Albert (1651)');
  }
  final pack = PackBuilder(info);
  var title = '', leaf = 0;
  for (final (i, original) in blocks.indexed) {
    final start = pack.tokenCount;
    if (starts[i] case final section?) {
      title = section.$1;
      leaf = section.$2;
      pack.annotations.add(Annotation('milestone', start, start, {'n': 'n$leaf'}));
    }
    final change = changes[i];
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
