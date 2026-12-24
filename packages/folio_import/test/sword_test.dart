import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

Uint8List _numbers(List<(int, int)> values) {
  final out = BytesBuilder();
  for (final (value, bytes) in values) {
    for (var i = 0; i < bytes; i++) {
      out.addByte(value >> 8 * i & 0xFF);
    }
  }
  return out.takeBytes();
}

/// The index and the text of verses in the New Testament. A verse that is the
/// same as the one before has its place.
({List<(int, int)> places, Uint8List text}) _verses(Map<int, String> at, int count) {
  final text = BytesBuilder(), places = <(int, int)>[];
  for (var i = 0; i < count; i++) {
    final verse = at[i];
    if (verse == null) {
      places.add((0, 0));
    } else if (verse == '=') {
      places.add(places.last);
    } else {
      final bytes = utf8.encode(verse);
      places.add((text.length, bytes.length));
      text.add(bytes);
    }
  }
  return (places: places, text: text.takeBytes());
}

Uint8List _conf(String lines) => utf8.encode('[Test]\nEncoding=UTF-8\n$lines\n');

(Pack, Map<String, String>) _read(Map<String, Uint8List> files) {
  final (make, about) = readSword(files);
  return (
    Pack.open(
      make(
        PackInfo(
          id: 'test',
          title: about['title'] ?? '',
          language: about['language'] ?? 'en',
          source: 'test',
          licence: Licence.parse('CC0-1.0'),
          attribution: '',
        ),
      ).pack.build(),
    ),
    about,
  );
}

String _text(Pack pack, String ref) => pack.passageText(pack.resolve(ref).first);

void main() {
  // Matthew 1 begins after the module, the testament, the book and the chapter.
  const start = 4;

  test('a packed Bible with numbers, notes, headings and joined verses', () {
    final (:places, :text) = _verses({
      start - 1: '<title type="chapter">CHAPTER 1</title>',
      start:
          '<title>The family of Jesus</title><w lemma="strong:G976 lemma.TR:βιβλος">The book</w> '
          'of &amp; <transChange type="added">the</transChange> birth<note>Or, <hi>origin</hi></note>.'
          '<note type="crossReference">Gen 5:1</note>',
      start + 1: 'Abraham and <w lemma="strong:G0846 strong:G1161">Isaac</w>',
      start + 2: '=',
    }, start + 25);
    final packed = const ZLibEncoder().encodeBytes(text);
    final (pack, about) = _read({
      'test.conf': _conf(
        'ModDrv=zText\nCompressType=ZIP\nSourceType=OSIS\nLang=en\nDescription=A Bible\n'
        'DistributionLicense=Creative Commons: BY-SA 4.0',
      ),
      'nt.bzv': _numbers([
        for (final (from, size) in places) ...[(0, 4), (from, 4), (size, 2)],
      ]),
      'nt.bzs': _numbers([(0, 4), (packed.length, 4), (text.length, 4)]),
      'nt.bzz': Uint8List.fromList(packed),
    });
    expect(about['title'], 'A Bible');
    expect(about['licence'], 'CC BY-SA 4.0');
    expect(_text(pack, 'MAT.1.1').trim(), 'The book of & the birth.');
    expect(_text(pack, 'MAT.1.2').trim(), 'Abraham and Isaac');
    // As in USFM, joined verses stand under the first.
    expect(pack.passageCount, 2);
    final notes = pack.annotations.where((a) => a.type == 'note').toList();
    expect(notes.single.data['text'], contains('Or, origin'));
    expect(
      pack.annotations.where((a) => a.type == 'head').map((a) => a.data['text']),
      contains('The family of Jesus'),
    );
    final last = pack.end(pack.resolve('MAT.1.2').first) - 1;
    expect(pack.token(last)['strong'], 'G0846 G1161');
  });

  test('an older Bible that is not packed and has its numbers behind the words', () {
    final (:places, :text) = _verses({
      start: '<TS>A heading<Ts>The book<WG976> of birth<RF>Or, origin<Rf>.',
    }, start + 25);
    final (pack, _) = _read({
      'test.conf': _conf('ModDrv=RawText\nSourceType=GBF'),
      'nt.vss': _numbers([
        for (final (from, size) in places) ...[(from, 4), (size, 2)],
      ]),
      'nt': text,
    });
    expect(_text(pack, 'MAT.1.1').trim(), 'The book of birth.');
    final first = pack.start(pack.resolve('MAT.1.1').first);
    expect(pack.token(first + 1)['strong'], 'G0976');
  });

  test('a commentary, whose comments may cover several verses', () {
    final (:places, :text) = _verses({
      start - 1: '<p>On the chapter</p>',
      start: '<p>On two<note>a note</note> verses</p><p>More</p>',
      start + 1: '=',
    }, start + 25);
    final (pack, _) = _read({
      'test.conf': _conf('ModDrv=RawCom\nDescription=Comments'),
      'nt.vss': _numbers([
        for (final (from, size) in places) ...[(from, 4), (size, 2)],
      ]),
      'nt': text,
    });
    expect(pack.info.references, 'commentary');
    expect(
      [for (var p = 0; p < pack.passageCount; p++) pack.refs[p]],
      ['MAT.1.1-MAT.1.25', 'MAT.1.1-MAT.1.2'],
    );
    expect(pack.passageText(1), contains('On two [a note] verses'));
  });

  Map<String, Uint8List> dictionary(List<(String, String)> entries, String more) {
    final data = BytesBuilder(), index = <(int, int)>[];
    for (final (word, text) in entries) {
      final bytes = utf8.encode('$word\r\n$text');
      index
        ..add((data.length, 4))
        ..add((bytes.length, 2));
      data.add(bytes);
    }
    return {
      'test.conf': _conf('ModDrv=RawLD\n$more'),
      'test.idx': _numbers(index),
      'test.dat': data.takeBytes(),
    };
  }

  test('a dictionary by words and one by the numbers of Strong', () {
    final (words, _) = _read(
      dictionary([('AARON', '<p>A priest</p>'), ('ARON', '@LINK AARON')], 'Lang=en'),
    );
    expect(words.info.references, 'lexicon');
    expect(words.passageText(0), contains('A priest'));
    expect(words.passageText(1), contains('→ AARON'));

    final (numbers, about) = _read(
      dictionary([
        ('00000', 'Preface'),
        ('00976', '<orth>βίβλος</orth><def>a book</def>'),
      ], 'Feature=GreekDef'),
    );
    expect(about['language'], 'grc');
    expect(numbers.refs[0], 'G0976');
    expect(numbers.token(0)['lemma'], 'βίβλος');
  });

  test('another book, with its chapters in order', () {
    final tree = BytesBuilder(), index = <(int, int)>[], text = utf8.encode('<p>One</p><p>Two</p>');
    // Links are places in the index, four bytes for each chapter.
    for (final (name, next, child, from, size) in [
      ('', -1, 4, 0, 0),
      ('First', 12, 8, 0, 10),
      ('Inside', -1, -1, 0, 0),
      ('Second', -1, -1, 10, 10),
    ]) {
      index.add((tree.length, 4));
      tree
        ..add(_numbers([(0, 4), (next, 4), (child, 4)]))
        ..add(utf8.encode('$name\u0000'))
        ..add(size == 0 ? _numbers([(0, 2)]) : _numbers([(8, 2), (from, 4), (size, 4)]));
    }
    final (pack, _) = _read({
      'test.conf': _conf('ModDrv=RawGenBook'),
      'test.idx': _numbers(index),
      'test.dat': tree.takeBytes(),
      'test.bdt': text,
    });
    expect(
      [for (var i = 0; i < pack.passageCount; i++) pack.passageText(i).trim()],
      ['First', 'One', 'Inside', 'Second', 'Two'],
    );
  });

  test('what cannot be read is said', () {
    Matcher says(String text) =>
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains(text)));
    expect(() => readSword({'a.conf': _conf('ModDrv=zText\nCipherKey=')}), says('locked'));
    expect(() => readSword({'a.conf': _conf('ModDrv=RawFiles')}), says('RawFiles'));
    expect(() => readSword({'a.conf': _conf('ModDrv=RawText\nVersification=Own')}), says('Own'));
  });
}
