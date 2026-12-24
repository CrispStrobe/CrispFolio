import 'dart:typed_data';

/// One record of a TUSTEP file: usually a line, with the number its editors
/// see, such as `12.7` or `12.7/5`. The text is in TUSTEP's notation.
typedef TustepRecord = ({int page, int line, String text});

/// The number of a record as TUSTEP writes it. In files without pages the line
/// counts in hundreds, otherwise in thousands; the rest is the part after the
/// slash, without its final zeros.
String recordNumber(int page, int line) {
  final unit = page == 0 ? 100 : 1000;
  final part = (line % unit).toString().padLeft(page == 0 ? 2 : 3, '0');
  final sub = part.replaceFirst(RegExp(r'0+$'), '');
  return '${page == 0 ? '' : '$page.'}${line ~/ unit}${sub.isEmpty ? '' : '/$sub'}';
}

/// Whether [bytes] are a file in TUSTEP's own format.
bool isTustepFile(List<int> bytes) =>
    bytes.length > 512 && String.fromCharCodes(bytes, 0, 8) == 'TEXT****';

/// Reads a file in TUSTEP's own format and returns it in the data exchange
/// format, the text TUSTEP writes with `#UMWANDLE, …, MODUS=TX`.
///
/// The header holds the addresses, counted in units of four bytes, of the first
/// and last record and the number of records. Each record starts with the
/// addresses of the next and the previous one, its number in two parts and its
/// length in bytes.
String tustepExchange(Uint8List bytes) {
  Never damaged(String why) => throw FormatException('Damaged TUSTEP file: $why');
  if (!isTustepFile(bytes)) throw const FormatException('Not a TUSTEP file');
  final data = ByteData.sublistView(bytes);
  int word(int at) {
    if (at < 0 || at + 4 > bytes.length) damaged('address outside the file');
    return data.getUint32(at, Endian.little);
  }

  final last = word(84), count = word(96);
  final out = StringBuffer('^TUSTEP[X]:#=$count\n'.padRight(81));
  final body = StringBuffer();
  var at = word(80), previous = 0, read = 0;
  while (at != 0) {
    final start = at * 4;
    if (start < 0 || start > bytes.length - 20) damaged('address outside the file');
    final size = word(start + 16);
    if (word(start + 4) != previous) damaged('broken chain of records');
    if (++read > count) damaged('more records than it announces');
    if (size < 0 || size > bytes.length - start - 20) damaged('record outside the file');
    final text = StringBuffer();
    // TUSTEP's own characters are an ASCII character with the high bit set.
    for (final b in Uint8List.sublistView(bytes, start + 20, start + 20 + size)) {
      if (b < 0x20) {
        text.write('#[${b.toRadixString(16).padLeft(4, '0')}]');
        continue;
      }
      if (b >= 0x80) text.write('^');
      text.writeCharCode(b & 0x7F);
    }
    final page = word(start + 8), line = word(start + 12);
    body.write('${text.length}#$page.${line ~/ 1000}/${line % 1000}=$text');
    previous = at;
    at = word(start);
  }
  if (previous != last || read != count) damaged('records are missing');
  out.write(body);
  return out.toString();
}

/// Whether [source] is in the data exchange format.
bool isTustepExchange(String source) => source.startsWith('^TUSTEP[X]:');

/// Reads the data exchange format: `length#page.line/part=text`, one after the
/// other in lines of 80 characters. Omitted parts of a number repeat the
/// previous record's.
List<TustepRecord> readTustepExchange(String source) {
  Never damaged() => throw const FormatException('Damaged TUSTEP exchange file');
  var first = source.indexOf('\n');
  if (first < 0) first = source.length;
  final body = source.substring(first).trimLeft();
  // Lines may have lost the spaces at their end.
  final stream = !body.contains('\n')
      ? body
      : body.split(RegExp(r'\r?\n')).map((l) => l.padRight(80)).join();
  final head = RegExp(r'(\d+)#(\d+(?=\.))?(?:\.?(\d+))?(?:/(\d+))?=');
  final records = <TustepRecord>[];
  var at = 0, page = 0, line = 0;
  while (at < stream.length) {
    // The last line is filled with spaces and may end with ^*EOF.
    if (stream[at] == '^' || stream[at] == ' ') break;
    final m = head.matchAsPrefix(stream, at);
    if (m == null) damaged();
    if (m[2] != null) page = int.parse(m[2]!);
    if (m[3] != null) line = int.parse(m[3]!);
    final length = int.tryParse(m[1]!);
    if (length == null || length < 0 || length > stream.length - m.end) damaged();
    final end = m.end + length;
    records.add((
      page: page,
      line: line * 1000 + int.parse(m[4] ?? '0'),
      text: stream.substring(m.end, end),
    ));
    at = end;
  }
  final count = RegExp(r'#=(\d+)').firstMatch(source.substring(0, first))?[1];
  if (count != null && int.parse(count) != records.length) damaged();
  return records;
}
