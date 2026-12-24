import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info() => PackInfo(
  id: 't',
  title: 'Test',
  language: 'la',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test',
  source: 'Test',
);

Uint8List _zip(Map<String, List<int>> files) {
  final archive = Archive();
  for (final MapEntry(:key, :value) in files.entries) {
    archive.addFile(ArchiveFile.bytes(key, value));
  }
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

void main() {
  test('StarDict rejects corrupt gzip/dz and out-of-range offsets cleanly', () {
    expect(
      () => readStarDict({
        'd.ifo': Uint8List.fromList(utf8.encode('bookname=D\n')),
        // Valid gzip magic/method followed by corrupt deflate data.
        'd.idx.gz': Uint8List.fromList([0x1F, 0x8B, 0x08, 0, 0, 0, 0, 0, 0, 0, 0xFF, 0xFF]),
        'd.dict': Uint8List(0),
      }),
      throwsFormatException,
    );
    // Out-of-bounds offset in .idx warns and skips without throwing RangeError.
    final idx = BytesBuilder()
      ..add(utf8.encode('word'))
      ..addByte(0)
      ..add([0xFF, 0xFF, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x10]);
    final (make, _) = readStarDict({
      'd.ifo': Uint8List.fromList(utf8.encode('bookname=D\nsametypesequence=m\n')),
      'd.idx': idx.takeBytes(),
      'd.dict': Uint8List.fromList(utf8.encode('short')),
    });
    final res = make(_info());
    expect(res.warnings, isNotEmpty);
  });

  test('SWORD rejects corrupt blocks, missing zdx/zdt, and truncated genbook trees cleanly', () {
    // Corrupt ZIP compressed block in ztext throws FormatException (not ArchiveException/RangeError).
    final conf = utf8.encode('[T]\nModDrv=zText\nCompressType=ZIP\nLang=en\nVersification=KJV\n');
    // Slot 4 in KJV OT is Genesis 1:1 (slots 0..3 are testament/book/chapter intros).
    Uint8List verseSlot(int block) {
      final bzv = Uint8List(50);
      final bd = bzv.buffer.asByteData();
      bd
        ..setUint32(40, block, Endian.little)
        ..setUint32(44, 0, Endian.little)
        ..setUint16(48, 4, Endian.little);
      return bzv;
    }

    final bzs = Uint8List(12)
      ..buffer.asByteData().setUint32(0, 0, Endian.little)
      ..buffer.asByteData().setUint32(4, 5, Endian.little);
    final (makeBadZip, _) = readSword({
      't.conf': Uint8List.fromList(conf),
      'ot.bzv': verseSlot(0),
      'ot.bzs': bzs,
      'ot.bzz': Uint8List.fromList([0x78, 0x9C, 0xFF, 0xFE, 0xFD]),
    });
    expect(() => makeBadZip(_info()), throwsFormatException);

    // Out-of-bounds block index throws FormatException (not RangeError).
    final (makeOobBlock, _) = readSword({
      't.conf': Uint8List.fromList(conf),
      'ot.bzv': verseSlot(99),
      'ot.bzs': bzs,
      'ot.bzz': Uint8List(5),
    });
    expect(() => makeOobBlock(_info()), throwsFormatException);

    // Truncated rawgenbook tree without NUL terminator does not crash with RangeError.
    final genConf = Uint8List.fromList(utf8.encode('[G]\nModDrv=RawGenBook\nLang=en\n'));
    final genIdx = Uint8List(4); // node at offset 0
    final genDat = Uint8List(20)..fillRange(0, 20, 0x41); // no NUL byte
    final (makeGen, _) = readSword({
      'g.conf': genConf,
      'g.idx': genIdx,
      'g.dat': genDat,
      'g.bdt': Uint8List(0),
    });
    expect(makeGen(_info()).pack.tokenCount, 0);

    // Compressed dictionary missing .zdx/.zdt throws FormatException (not null-check TypeError).
    final zldConf = Uint8List.fromList(utf8.encode('[Z]\nModDrv=zLD\nCompressType=ZIP\nLang=en\n'));
    final zldDat = Uint8List.fromList([...utf8.encode('head\n'), 0, 0, 0, 0, 0, 0, 0, 0]);
    final zldIdx = Uint8List(8)
      ..buffer.asByteData().setUint32(0, 0, Endian.little)
      ..buffer.asByteData().setUint32(4, zldDat.length, Endian.little);
    expect(
      () => readSword({'z.conf': zldConf, 'z.idx': zldIdx, 'z.dat': zldDat}),
      throwsFormatException,
    );
  });

  test('DOCX, EPUB, TEI, and TUSTEP turn malformed inputs into FormatException', () {
    expect(() => readDocx(Uint8List.fromList([1, 2, 3, 4])), throwsFormatException);
    expect(
      () => readDocx(_zip({'word/document.xml': utf8.encode('<unclosed')})),
      throwsFormatException,
    );
    expect(
      () => readEpub(_zip({'META-INF/container.xml': utf8.encode('<broken')})),
      throwsFormatException,
    );
    // EPUB with malformed percent-encoding in item href skips cleanly without ArgumentError.
    final epub = _zip({
      'META-INF/container.xml': utf8.encode(
        '<container><rootfiles><rootfile full-path="content.opf"/></rootfiles></container>',
      ),
      'content.opf': utf8.encode(
        '<package><manifest><item id="a" href="bad%ZZ.xhtml"/><item id="b" href="ok.xhtml"/></manifest>'
        '<spine><itemref idref="a"/><itemref idref="b"/></spine></package>',
      ),
      'ok.xhtml': utf8.encode('<html><body><p>Salve mundus</p></body></html>'),
    });
    expect(readEpub(epub).$1(_info()).pack.tokenCount, 2);

    expect(() => importTei('<TEI><broken', _info()), throwsFormatException);
    // Out-of-range Unicode scalar in TEI entity table does not throw RangeError.
    expect(parseEntities('<!ENTITY bad "&#xFFFFFF;">')['bad'], '&#xFFFFFF;');
    expect(parseEntities('<!ENTITY sur "&#xD800;">')['sur'], '&#xD800;');

    // Corrupt TUSTEP binary header pointing outside file throws FormatException.
    final badTustep = Uint8List(600)
      ..setAll(0, ascii.encode('TEXT****'))
      ..buffer.asByteData().setUint32(80, 0x3FFFFFFF, Endian.little)
      ..buffer.asByteData().setUint32(96, 1, Endian.little);
    expect(() => tustepExchange(badTustep), throwsFormatException);
  });
}
