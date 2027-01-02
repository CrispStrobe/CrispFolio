import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Loads the file at an address, or a [range] of it: where that begins, and how
/// many bytes it has. The caller decides how: network, cache, disk.
typedef Fetch = Future<Uint8List> Function(Uri address, {(int, int)? range});

/// Gives the importers their sources in the form they need.
class Loader {
  Loader(this._fetch);

  final Fetch _fetch;

  Future<String> call(Uri address) async =>
      utf8.decode(await _fetch(address), allowMalformed: true);

  /// A text whose XML declaration may name ISO-8859-1 instead of UTF-8.
  Future<String> xml(Uri address) async {
    final bytes = await _fetch(address);
    final head = latin1.decode(bytes.length > 256 ? bytes.sublist(0, 256) : bytes);
    final match = RegExp(r'''encoding\s*=\s*["']([^"']+)''', caseSensitive: false).firstMatch(head);
    final encoding = match?.group(1)?.toLowerCase();
    if (encoding == 'iso-8859-1' || encoding == 'latin1' || encoding == 'latin-1') {
      return latin1.decode(bytes);
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  /// The lines of a large file, each made when it is asked for. A phone has no
  /// room for the whole file as text, let alone for that and all its lines.
  Future<Iterable<String>> lines(Uri address) async => linesOf(await _fetch(address));

  /// The file at [address] as it is, for compressed or binary sources.
  Future<Uint8List> bytes(Uri address) => _fetch(address);

  /// A part of a large file, in pieces that a phone can hold.
  Stream<Uint8List> pieces(Uri address, int from, int length) async* {
    const most = 16000000;
    for (var done = 0; done < length; done += most) {
      final left = length - done;
      yield await _fetch(address, range: (from + done, left < most ? left : most));
    }
  }

  /// One file of a large ZIP archive, whose compressed bytes are at [range].
  Future<String> unzipped(Uri address, (int, int) range) async => utf8.decode(
    ZLibDecoder().decodeBytes(await _fetch(address, range: range), raw: true),
    allowMalformed: true,
  );

  /// The files of a ZIP archive whose names end in [ending], sorted by name.
  Future<List<String>> zip(Uri address, String ending) async => [
    for (final (_, contents) in await zipEntries(address, ending)) contents,
  ];

  /// The files and their names of a ZIP archive, sorted by name.
  Future<List<(String, String)>> zipEntries(Uri address, String ending) async {
    final files = ZipDecoder()
        .decodeBytes(await _fetch(address))
        .files
        .where((f) => f.isFile && f.name.endsWith(ending))
        .toList();
    files.sort((a, b) => a.name.compareTo(b.name));
    return [for (final f in files) (f.name, utf8.decode(f.content))];
  }

  /// Several files, a few at a time, in their order.
  Future<List<String>> all(Iterable<Uri> addresses) async {
    final list = addresses.toList(), out = List.filled(list.length, '');
    var next = 0;
    await Future.wait([
      for (var worker = 0; worker < 8; worker++)
        () async {
          while (next < list.length) {
            final i = next++;
            out[i] = await this(list[i]);
          }
        }(),
    ]);
    return out;
  }
}

/// The address of a file on GitHub: owner, repository, commit and path.
Uri raw(String path) =>
    Uri(scheme: 'https', host: 'raw.githubusercontent.com', pathSegments: path.split('/'));

/// The file beside the web app that stands in for the source at [address]. A
/// fragment gives it a name if several sources have the same.
String mirrorName(Uri address) {
  final name = address.hasFragment ? address.fragment : address.pathSegments.last;
  return '$name${_isZip(address) ? '' : '.gz'}';
}

bool _isZip(Uri address) => address.path.endsWith('.zip');

/// The contents of such a file for the source [bytes], and back.
Uint8List toMirror(Uri address, Uint8List bytes) =>
    _isZip(address) ? bytes : GZipEncoder().encodeBytes(bytes);
Uint8List fromMirror(Uri address, Uint8List bytes) =>
    _isZip(address) ? bytes : GZipDecoder().decodeBytes(bytes);

/// The contents of a pack that was compressed for its way through the net.
Uint8List unpacked(Uint8List bytes) => GZipDecoder().decodeBytes(bytes);

/// The lines of the UTF-8 text [bytes], as [LineSplitter] divides them.
Iterable<String> linesOf(Uint8List bytes) sync* {
  var start = 0;
  for (var i = 0; i < bytes.length; i++) {
    final sign = bytes[i];
    if (sign != 0x0A && sign != 0x0D) continue;
    yield utf8.decode(Uint8List.sublistView(bytes, start, i), allowMalformed: true);
    if (sign == 0x0D && i + 1 < bytes.length && bytes[i + 1] == 0x0A) i++;
    start = i + 1;
  }
  if (start < bytes.length) {
    yield utf8.decode(Uint8List.sublistView(bytes, start), allowMalformed: true);
  }
}
