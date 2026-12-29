import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';

import 'documents.dart' show About, Block, importBlocks;
import 'report.dart';
import 'sword_canons.g.dart';
import 'usfm.dart';

/// What the `.conf` of a SWORD module says. A name can come more than once.
Map<String, List<String>> swordFacts(List<int> conf) {
  final String text;
  try {
    text = utf8.decode(conf);
  } on FormatException {
    return swordFacts(utf8.encode(latin1.decode(conf)));
  }
  final out = <String, List<String>>{};
  // A backslash continues a line on the next.
  for (final line in text.replaceAll(RegExp(r'\\\r?\n'), ' ').split(RegExp(r'\r?\n'))) {
    final m = RegExp(r'^\s*([\w.]+)\s*=\s*(.*?)\s*$').firstMatch(line);
    if (m != null) (out[m[1]!] ??= []).add(m[2]!);
  }
  return out;
}

/// Reads a module of the SWORD Project: a Bible, a commentary, a dictionary or
/// another book.
/// [files] are its `.conf` and the files with its data, by their names.
(ImportResult Function(PackInfo), About) readSword(
  Map<String, Uint8List> files, {
  Set<String>? commentaryBooks,
}) {
  Uint8List? named(bool Function(String name) fits) =>
      files.entries.where((f) => fits(f.key.split('/').last.toLowerCase())).firstOrNull?.value;
  final conf = swordFacts(named((n) => n.endsWith('.conf')) ?? Uint8List(0));
  String? fact(String name) => conf[name]?.firstOrNull;
  final driver = (fact('ModDrv') ?? '').toLowerCase();
  if (conf.containsKey('CipherKey')) {
    throw const FormatException('This module is locked by its publisher');
  }
  final features = conf['Feature'] ?? const [];
  final said = fact('DistributionLicense') ?? '';
  final about = {
    'title': ?fact('Description'),
    'language': switch (features) {
      _ when features.contains('GreekDef') => 'grc',
      _ when features.contains('HebrewDef') => 'hbo',
      _ => fact('Lang') ?? 'en',
    },
    'licence': said.replaceFirst('Creative Commons:', 'CC'),
    'edition': ?switch (fact('Version')) {
      null => null,
      final version => 'SWORD module, version $version',
    },
    'attribution': [
      fact('ShortCopyright') ?? fact('Copyright') ?? fact('Description'),
      said,
    ].nonNulls.where((s) => s.isNotEmpty).join(', '),
  }..removeWhere((_, v) => v.trim().isEmpty);

  final data = _Data(named, driver, fact('CompressType') ?? 'LZSS', fact('Encoding') ?? '');
  if (RegExp(r'^(raw|z)ld4?$').hasMatch(driver)) {
    final entries = data.entries().toList();
    return ((info) => _dictionary(entries, info, features), about);
  }
  if (driver == 'rawgenbook') {
    final blocks = data.book();
    return ((info) => importBlocks(blocks, info), about);
  }
  if (!RegExp(r'^(rawtext|ztext|rawcom|zcom)4?$').hasMatch(driver)) {
    throw FormatException('Modules of the kind "${fact('ModDrv') ?? 'unknown'}" cannot be read');
  }
  final canon = swordCanons[(fact('Versification') ?? 'KJV').toLowerCase()];
  if (canon == null) {
    throw FormatException(
      'The verses are counted in a way we do not know: ${fact('Versification')}',
    );
  }
  final books = [for (final line in _booksOf(canon)) _Book.read(line)];
  return (
    (info) => driver.contains('com')
        ? _commentary(data, books, info, commentaryBooks)
        : _bible(data, books, info, gbf: fact('SourceType')?.toUpperCase() == 'GBF'),
    about,
  );
}

/// The books of a canon in [swordCanons], each with its testament.
Iterable<(String, String)> _booksOf((String, String) canon) => [
  for (final (testament, books) in [('ot', canon.$1), ('nt', canon.$2)])
    for (final line in books.split('\n'))
      if (line.isNotEmpty) (testament, line),
];

class _Book {
  _Book(this.testament, this.code, this.chapters);

  factory _Book.read((String, String) line) {
    final parts = line.$2.split(' ');
    return _Book(
      line.$1,
      parts.first,
      parts.length > 1 ? [for (final n in parts.skip(1)) int.parse(n)] : _usual[parts.first]!,
    );
  }

  static final Map<String, List<int>> _usual = {
    for (final (_, line) in _booksOf(swordCanons['kjv']!))
      line.split(' ').first: [for (final n in line.split(' ').skip(1)) int.parse(n)],
  };

  final String testament, code;
  final List<int> chapters;
}

/// The files of a module, packed in blocks or not.
class _Data {
  _Data(this._named, this.driver, this._packing, String encoding)
    : _utf8 = encoding.toUpperCase() == 'UTF-8',
      _utf16 = encoding.toUpperCase() == 'UTF-16' {
    if (encoding.toUpperCase() == 'SCSU') {
      throw const FormatException(
        'The letters of this module are coded as SCSU, which we do not read',
      );
    }
  }

  final Uint8List? Function(bool Function(String name) fits) _named;
  final String driver, _packing;
  final bool _utf8, _utf16;

  bool get _packed => driver.startsWith('z');
  bool get _large => driver.endsWith('4');

  String _text(Uint8List bytes) => _utf8
      ? utf8.decode(bytes, allowMalformed: true)
      : _utf16
      ? String.fromCharCodes([
          for (var i = 0; i + 1 < bytes.length; i += 2) bytes[i] | bytes[i + 1] << 8,
        ])
      : _windows(bytes);

  /// Without a word about it, letters are those of Windows.
  static String _windows(Uint8List bytes) => String.fromCharCodes([
    for (final b in bytes) b >= 0x80 && b < 0xA0 ? _windowsSigns[b - 0x80] : b,
  ]);

  Uint8List _unpack(Uint8List bytes) {
    try {
      return switch (_packing.toUpperCase()) {
        'ZIP' => const ZLibDecoder().decodeBytes(bytes, verify: true),
        'BZIP2' => BZip2Decoder().decodeBytes(bytes, verify: true),
        'XZ' => XZDecoder().decodeBytes(bytes, verify: true),
        'LZSS' => _lzss(bytes),
        _ => throw FormatException('This module is packed in a way we do not read: $_packing'),
      };
    } on FormatException {
      rethrow;
    } on Object {
      throw const FormatException('This file is damaged: it cannot be unpacked');
    }
  }

  /// The oldest packing: letters, and places among the last 4,096 letters.
  static Uint8List _lzss(Uint8List bytes) {
    const size = 4096;
    final ring = Uint8List(size)..fillRange(0, size, 0x20), out = BytesBuilder();
    var to = size - 18, at = 0;
    void put(int letter) {
      out.addByte(letter);
      ring[to] = letter;
      to = (to + 1) % size;
    }

    while (at < bytes.length) {
      final kinds = bytes[at++];
      for (var bit = 0; bit < 8 && at < bytes.length; bit++) {
        if (kinds >> bit & 1 == 1) {
          put(bytes[at++]);
        } else if (at + 1 < bytes.length) {
          final from = bytes[at] | (bytes[at + 1] & 0xF0) << 4, n = (bytes[at + 1] & 0x0F) + 3;
          at += 2;
          for (var i = 0; i < n; i++) {
            put(ring[(from + i) % size]);
          }
        } else {
          return out.takeBytes();
        }
      }
    }
    return out.takeBytes();
  }

  /// The chapters of a book that is neither Bible nor dictionary, in order.
  List<Block> book() {
    final index = _named((n) => n.endsWith('.idx'));
    final tree = _named((n) => n.endsWith('.dat')), texts = _named((n) => n.endsWith('.bdt'));
    if (index == null || tree == null || texts == null) {
      throw const FormatException(_missing);
    }
    final places = ByteData.sublistView(index), view = ByteData.sublistView(tree);
    final out = <Block>[], seen = <int>{};
    void walk(int first, int level) {
      // A node names its next sister and its first child by their place in the index.
      for (var node = first; node >= 0 && node + 4 <= index.length && seen.add(node);) {
        final at = places.getUint32(node, Endian.little);
        if (at + 14 > tree.length) return;
        final end = tree.indexOf(0, at + 12);
        if (end < 0 || end + 3 > tree.length) return;
        final name = _text(Uint8List.sublistView(tree, at + 12, end)).trim();
        if (level > 0 && name.isNotEmpty) out.add(Block(name, level: level.clamp(1, 6)));
        if (view.getUint16(end + 1, Endian.little) >= 8 && end + 11 <= tree.length) {
          final from = view.getUint32(end + 3, Endian.little);
          final size = view.getUint32(end + 7, Endian.little);
          if (from <= texts.length && size <= texts.length - from) {
            for (final line in _lines(_text(Uint8List.sublistView(texts, from, from + size)))) {
              if (line != name) out.add(Block(line));
            }
          }
        }
        walk(view.getInt32(at + 8, Endian.little), level + 1);
        node = view.getInt32(at + 4, Endian.little);
      }
    }

    walk(0, 0);
    return out;
  }

  final _blocks = <(String, int), Uint8List>{};
  Uint8List _block(String name, int n, Uint8List list, Uint8List packed, int width) {
    if (_blocks[(name, n)] case final known?) return known;
    if (n < 0 || n * width + 8 > list.length) {
      throw const FormatException('This file is damaged: it cannot be unpacked');
    }
    final at = ByteData.sublistView(list, n * width, n * width + 8);
    final from = at.getUint32(0, Endian.little), size = at.getUint32(4, Endian.little);
    if (from > packed.length || size > packed.length - from) {
      throw const FormatException('This file is damaged: it cannot be unpacked');
    }
    // Verses are read in order, so one block at a time is enough.
    if (_blocks.length > 3) _blocks.clear();
    return _blocks[(name, n)] = _unpack(Uint8List.sublistView(packed, from, from + size));
  }

  /// For each place of the canon in [testament]: where its text stands, so
  /// that verses with one text between them are found, and the text.
  List<(Object, String Function())?> places(String testament) {
    Uint8List? file(String ending) => _named((n) => n == '$testament$ending');
    final index = _packed
        ? _named((n) => RegExp('^$testament\\.[bcv]zv\$').hasMatch(n))
        : file('.vss');
    if (index == null) return const [];
    final width = (_packed ? 8 : 4) + (_large ? 4 : 2), view = ByteData.sublistView(index);
    final list = _packed ? _named((n) => RegExp('^$testament\\.[bcv]zs\$').hasMatch(n)) : null;
    final text = _packed
        ? _named((n) => RegExp('^$testament\\.[bcv]zz\$').hasMatch(n))
        : _named((n) => n == testament);
    if (text == null || _packed && list == null) {
      throw const FormatException(_missing);
    }
    return [
      for (var at = 0; at + width <= index.length; at += width)
        () {
          final block = _packed ? view.getUint32(at, Endian.little) : 0;
          final from = view.getUint32(at + width - (_large ? 8 : 6), Endian.little);
          final size = _large
              ? view.getUint32(at + width - 4, Endian.little)
              : view.getUint16(at + width - 2, Endian.little);
          if (size == 0) return null;
          return (
            (testament, block, from, size),
            () {
              final whole = _packed ? _block(testament, block, list!, text, 12) : text;
              if (from + size > whole.length) return '';
              return _text(Uint8List.sublistView(whole, from, from + size));
            },
          );
        }(),
    ];
  }

  /// The words of a dictionary and their articles.
  Iterable<(String, String)> entries() sync* {
    final index = _named((n) => n.endsWith('.idx')), words = _named((n) => n.endsWith('.dat'));
    if (index == null || words == null) {
      throw const FormatException(_missing);
    }
    final wide = _packed || _large, width = wide ? 8 : 6, view = ByteData.sublistView(index);
    final zdx = _packed ? _named((n) => n.endsWith('.zdx')) : null;
    final zdt = _packed ? _named((n) => n.endsWith('.zdt')) : null;
    for (var at = 0; at + width <= index.length; at += width) {
      final from = view.getUint32(at, Endian.little);
      final size = wide
          ? view.getUint32(at + 4, Endian.little)
          : view.getUint16(at + 4, Endian.little);
      if (from + size > words.length) continue;
      final entry = Uint8List.sublistView(words, from, from + size);
      final end = entry.indexOf(10);
      if (end < 0) continue;
      final word = _text(Uint8List.sublistView(entry, 0, end)).replaceAll(_trailingSlashOrCr, '');
      var article = Uint8List.sublistView(entry, end + 1);
      if (_packed) {
        if (article.length < 8) continue;
        if (zdx == null || zdt == null) throw const FormatException(_missing);
        final where = ByteData.sublistView(article);
        final block = _block('dict', where.getUint32(0, Endian.little), zdx, zdt, 8);
        final inside = ByteData.sublistView(block), n = where.getUint32(4, Endian.little);
        if (4 + n * 8 + 8 > block.length) continue;
        final start = inside.getUint32(4 + n * 8, Endian.little);
        final len = inside.getUint32(8 + n * 8, Endian.little);
        if (start > block.length || len > block.length - start) continue;
        article = Uint8List.sublistView(block, start, start + len);
      }
      yield (word, _text(article).replaceAll('\u0000', ''));
    }
  }
}

const _missing =
    'Some files of this module are missing. Import its .zip as it was downloaded, or the folder '
    'with "mods.d" and "modules"';

const _windowsSigns = [
  0x20AC,
  0x81,
  0x201A,
  0x192,
  0x201E,
  0x2026,
  0x2020,
  0x2021,
  0x2C6,
  0x2030,
  0x160,
  0x2039,
  0x152, //
  0x8D, 0x17D, 0x8F, 0x90, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, 0x2DC, 0x2122,
  0x161, 0x203A, 0x153, 0x9D, 0x17E, 0x178,
];

/// Places of a canon in their order: the parts of each book with their verses.
/// Verse 0 is what stands before a chapter, and chapter 0 before a book.
Iterable<(_Book, int, int, (Object, String Function())?)> _walk(
  _Data data,
  List<_Book> books,
) sync* {
  for (final testament in ['ot', 'nt']) {
    final places = data.places(testament);
    // The first two are for the whole module and for the testament.
    var at = 2;
    (Object, String Function())? next() => at < places.length ? places[at++] : null;
    for (final book in books.where((b) => b.testament == testament)) {
      yield (book, 0, 0, next());
      for (final (chapter, verses) in book.chapters.indexed) {
        for (var verse = 0; verse <= verses; verse++) {
          yield (book, chapter + 1, verse, next());
        }
      }
    }
  }
}

final _tag = RegExp(r'<(/?)([A-Za-z]\w*)([^<>]*?)(/?)>|[^<]+|<');
final _trailingSlashOrCr = RegExp(r'[\\\r]+$');
final _attrPatterns = <String, RegExp>{};
final _entityRef = RegExp(r'&(?:#(\d+)|#x([0-9a-fA-F]+)|(\w+));');
final _strongCode = RegExp(r'([GH])0*(\d+)([a-z]?)');
final _trailingWord = RegExp(r'([^\s\\*]+)([^\w\\]*)$', unicode: true);
final _usfmEscape = RegExp(r'[\\|]');
final _gbfStrong = RegExp(r'^W[GH]\d+');
final _strongPrefix = RegExp(r'^[GH]\d');
final _lemmaAttr = RegExp(r'lemma(?:\.\w+)?:(\S+)');
final _morphAttr = RegExp(r'(?:robinson|packard|oshm):(\S+)');
final _lineBreaks = RegExp(
  r'^(p|lb|br|div|title|item|list|ul|li|l|lg|sense|def|etym|tr|row|entry|entryfree|h\d)$',
  caseSensitive: false,
);
final _lineMarked = RegExp(r'<(p|lb|br|div|title|item|def|sense)\b', caseSensitive: false);
final _spaces = RegExp(r'\s+');
final _singleNewline = RegExp(r'(?<!\n)\n(?!\n)[ \t]*');
final _wordTokens = RegExp(r'(\S+)(\s*)');
final _standaloneBackslash = RegExp(r'(?<=\s)\\(?=\s)');
final _dictLink = RegExp(r'^@LINK\s+(.+?)\s*$');
final _orthHead = RegExp(r'<orth\b[^>]*>([^<]+)</orth>');
final _plainHead = RegExp(r'^\d+\s+(\S+)');

String? _attribute(String tag, String name) {
  final pattern = _attrPatterns[name] ??= RegExp('\\b$name\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\')');
  final m = pattern.firstMatch(tag);
  return m?[1] ?? m?[2];
}

String _signs(String text) => text.replaceAllMapped(_entityRef, (m) {
  if (m[1] != null || m[2] != null) {
    final code = m[1] != null ? int.tryParse(m[1]!) : int.tryParse(m[2]!, radix: 16);
    if (code == null || code < 0 || code > 0x10FFFF || (code >= 0xD800 && code <= 0xDFFF)) {
      return m[0]!;
    }
    return String.fromCharCode(code);
  }
  return const {
        'amp': '&',
        'lt': '<',
        'gt': '>',
        'quot': '"',
        'apos': "'",
        'nbsp': '\u00A0',
      }[m[3]] ??
      m[0]!;
});

/// `G976` as `G0976`, the way our dictionaries write it.
String? _strong(String code) {
  final m = _strongCode.firstMatch(code);
  return m == null || m[2] == '0' ? null : '${m[1]}${m[2]!.padLeft(4, '0')}${m[3]}';
}

/// Bibles become USFM first, whose importer knows headings, notes and spaces.
ImportResult _bible(_Data data, List<_Book> books, PackInfo info, {required bool gbf}) {
  final psalms = books.where((b) => b.code == 'PSA').firstOrNull?.chapters;
  final original = const {'grc', 'hbo', 'he', 'syc'}.contains(info.language);
  final out = StringBuffer();
  String? book;
  int? chapter;
  Object? before;
  var joined = 0;
  for (final (b, c, v, place) in _walk(data, books)) {
    if (v == 0 || place == null) continue;
    final (key, read) = place;
    if (key == before) {
      joined++;
      continue;
    }
    before = key;
    final text = _asUsfm(read(), gbf: gbf, original: original);
    if (text.verse.trim().isEmpty) continue;
    if (b.code != book) {
      out.write('\n\\id ${book = b.code}\n');
      chapter = null;
    }
    if (c != chapter) out.write('\n\\c ${chapter = c}\n\\p\n');
    // Where the title of a psalm is not counted, it becomes verse 0.
    final titled = b.code == 'PSA' && v == 1 && text.title.isNotEmpty;
    if (titled) out.write('\\d ${text.title}\n');
    out.write('\\v $v ${text.verse}\n');
  }
  final numbering = psalms == null
      ? 'eng'
      : numberingOf({for (final (i, n) in psalms.indexed) i + 1: n}, info.language);
  final result = importUsfm(
    [out.toString()],
    PackInfo.fromJson({...info.toJson(), 'references': 'bible', 'numbering': ?numbering}),
    lemmas: original,
  );
  if (joined > 0) result.warn('verse whose text stands with the one before', joined);
  return result;
}

({String title, String verse}) _asUsfm(String source, {required bool gbf, required bool original}) {
  final title = StringBuffer(), verse = StringBuffer(), word = StringBuffer();
  var note = 0, crossed = false, inTitle = false, psalm = false;
  String? attributes;
  final noteText = StringBuffer(), heading = StringBuffer();

  StringBuffer to() => note > 0
      ? noteText
      : inTitle
      ? heading
      : attributes != null
      ? word
      : verse;
  void numbered(String attributes) {
    // Older formats put the number behind its word.
    if (attributes.isEmpty) return;
    final all = verse.toString();
    final m = _trailingWord.firstMatch(all);
    if (m == null) return;
    verse
      ..clear()
      ..write('${all.substring(0, m.start)}\\w ${m[1]}|$attributes\\w*${m[2]}');
  }

  for (final m in _tag.allMatches(source)) {
    final name = m[2], tag = m[0]!;
    if (name == null) {
      to().write(_signs(tag).replaceAll(_usfmEscape, ' '));
      continue;
    }
    final closes = m[1] == '/', empty = m[4] == '/';
    if (gbf) {
      if (_gbfStrong.hasMatch(name)) {
        if (_strong(name) case final s? when note == 0) numbered('strong="$s"');
      } else if (name == 'RF') {
        note++;
      } else if (name == 'Rf') {
        note = 0;
        if (noteText.toString().trim().isNotEmpty) verse.write('\\f + \\ft $noteText\\f*');
        noteText.clear();
      } else if (name == 'TS' || name == 'Ts') {
        inTitle = name == 'TS';
        if (!inTitle && heading.isNotEmpty) verse.write('\n\\s $heading\n\\p ');
        if (!inTitle) heading.clear();
      } else if (const {'CM', 'CL'}.contains(name)) {
        to().write(' ');
      }
      continue;
    }
    switch (name) {
      case 'note' when !empty:
        if (!closes) {
          note++;
          crossed = (_attribute(tag, 'type') ?? '').toLowerCase().contains('cross');
        } else if (note > 0 && --note == 0) {
          final text = noteText.toString().trim();
          noteText.clear();
          final into = attributes != null ? word : verse;
          if (text.isNotEmpty && !crossed && !inTitle) into.write('\\f + \\ft $text\\f*');
        }
      case 'title' when !empty && note == 0:
        if (!closes) {
          inTitle = true;
          psalm =
              _attribute(tag, 'type') == 'psalm' ||
              _attribute(tag, 'canonical') == 'true' ||
              tag.contains('acrostic');
        } else if (inTitle) {
          inTitle = false;
          final text = heading.toString().trim();
          heading.clear();
          if (text.isEmpty) continue;
          psalm ? title.write('$text ') : verse.write('\n\\s $text\n\\p ');
        }
      case 'w' when !empty && note == 0:
        if (!closes) {
          final lemma = _attribute(tag, 'lemma') ?? '';
          final numbers = [
            for (final part in lemma.split(' '))
              if (part.toLowerCase().startsWith('strong:') || _strongPrefix.hasMatch(part))
                ?_strong(part),
          ];
          final own = original ? _lemmaAttr.firstMatch(lemma)?.group(1) : null;
          final form = original
              ? _morphAttr.firstMatch(_attribute(tag, 'morph') ?? '')?.group(1)
              : null;
          attributes = [
            if (numbers.isNotEmpty) 'strong="${numbers.join(' ')}"',
            if (own != null) 'lemma="$own"',
            if (form != null) 'x-morph="$form"',
          ].join(' ');
        } else if (attributes != null) {
          final known = attributes, text = '$word';
          attributes = null;
          word.clear();
          final into = inTitle ? heading : verse;
          into.write(known.isEmpty || inTitle ? text : '\\w $text|$known\\w*');
        }
      case 'transChange' when note == 0 && !inTitle && attributes == null && !empty:
        if (closes || _attribute(tag, 'type') == 'added') verse.write(closes ? '\\add*' : '\\add ');
      case 'sync' when note == 0:
        // ThML: the number of the word before.
        final value = _attribute(tag, 'value') ?? '';
        if (_attribute(tag, 'type')?.toLowerCase() == 'strongs') {
          if (_strong(value) case final s?) numbered('strong="$s"');
        }
      case 'lb' || 'l' || 'lg' || 'br' || 'p' || 'P' || 'div' || 'verse' || 'milestone':
        to().write(' ');
    }
  }
  return (title: title.toString().trim(), verse: verse.toString());
}

/// The lines of an article or comment without its marks.
List<String> _lines(String source) {
  final out = StringBuffer();
  final text = _lineMarked.hasMatch(source)
      ? source.replaceAll(_spaces, ' ')
      // Plain text has its lines, and an empty one between paragraphs.
      : source.replaceAll('\r', '').replaceAll(_singleNewline, ' ');
  for (final m in _tag.allMatches(text)) {
    if (m[2] == null) {
      out.write(_signs(m[0]!));
    } else if (m[2] == 'note' && m[4]!.isEmpty) {
      out.write(m[1] == '/' ? ']' : ' [');
    } else if (_lineBreaks.hasMatch(m[2]!)) {
      out.write('\n');
    }
  }
  return [
    for (final l in '$out'.split('\n'))
      if (l.replaceAll(_spaces, ' ').trim() case final line when line.isNotEmpty) line,
  ];
}

ImportResult _commentary(_Data data, List<_Book> books, PackInfo info, Set<String>? selected) {
  final psalms = books.where((b) => b.code == 'PSA').firstOrNull?.chapters;
  final numbering = psalms == null
      ? 'eng'
      : numberingOf({for (final (i, n) in psalms.indexed) i + 1: n}, info.language);
  final result = ImportResult(
    PackBuilder(
      PackInfo.fromJson({...info.toJson(), 'references': 'commentary', 'numbering': ?numbering}),
    ),
  );
  final pack = result.pack;
  void note(String from, String to, String source) {
    // The SermonIndex Geneva module separates emphasis with standalone
    // backslashes. They are formatting, not words in the quotation.
    final lines = _lines(
      info.id == 'geneva-notes' && info.source.endsWith('/sigeneva.zip')
          ? source.replaceAll(_standaloneBackslash, '')
          : source,
    );
    if (lines.isEmpty) return;
    pack.passage(from == to ? from : '$from-$to');
    pack.token(info.title, after: '\n', layers: {'lemma': info.title});
    for (final line in lines) {
      final words = _wordTokens.allMatches(line).toList();
      for (final (i, w) in words.indexed) {
        pack.token(w[1]!, after: i == words.length - 1 ? '\n' : w[2]!);
      }
    }
  }

  final said = <Object>{};
  // Verses in a row with one comment between them.
  Object? key;
  String? from, to;
  String Function()? read;
  void flush() {
    if (read != null) note(from!, to!, read!());
    key = read = null;
  }

  for (final (book, c, v, place) in _walk(data, books)) {
    // Always advance the canon index, but decompress only selected books.
    if (selected != null && !selected.contains(book.code)) continue;
    if (place == null) {
      if (v > 0) flush();
      continue;
    }
    final ref = '${book.code}.$c.$v';
    if (v > 0 && place.$1 == key) {
      to = ref;
      continue;
    }
    flush();
    if (v == 0) {
      // Some modules have the same for a book and each of its chapters.
      if (!said.add(place.$1)) continue;
      // What is said of a chapter belongs to all its verses, what is said of a
      // book to its first.
      final first = '${book.code}.${c == 0 ? 1 : c}.1';
      note(first, c == 0 ? first : '${book.code}.$c.${book.chapters[c - 1]}', place.$2());
      continue;
    }
    (key, read) = place;
    from = to = ref;
  }
  flush();
  return result;
}

ImportResult _dictionary(List<(String, String)> entries, PackInfo info, List<String> features) {
  final result = ImportResult(
    PackBuilder(PackInfo.fromJson({...info.toJson(), 'references': 'lexicon'})),
  );
  final pack = result.pack;
  final letter = features.contains('GreekDef')
      ? 'G'
      : features.contains('HebrewDef')
      ? 'H'
      : null;
  for (final (key, source) in entries) {
    final link = _dictLink.firstMatch(source.trim());
    var lines = link == null ? _lines(source) : ['→ ${link[1]}'];
    var word = key.trim();
    final number = letter == null ? null : _strong('$letter${word.replaceFirst(letter, '')}');
    if (letter != null) {
      if (number == null) continue;
      // The headword is marked, or stands behind the number.
      final marked = _orthHead.firstMatch(source)?[1];
      final plain = lines.isEmpty ? null : _plainHead.firstMatch(lines.first)?[1];
      word = _signs(marked ?? plain ?? number).trim();
    } else if (word == word.toUpperCase() && word.length > 1) {
      // Older modules have their words in capitals only.
      word = word[0] + word.substring(1).toLowerCase();
    }
    lines = [
      for (final l in lines)
        if (l != word) l,
    ];
    if (word.isEmpty || lines.isEmpty) {
      result.warn('entry without a word or text left out');
      continue;
    }
    pack.passage(number ?? word.replaceAll(' ', '_'));
    pack.annotations.add(Annotation('head', pack.tokenCount, pack.tokenCount, {'text': word}));
    pack.token(word, after: '\n', layers: {'lemma': word, 'strong': ?number});
    for (final l in lines) {
      pack.token(l, after: '\n');
    }
  }
  return result;
}
