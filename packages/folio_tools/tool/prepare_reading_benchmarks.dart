/// Offline DID-01 and DID-02 benchmark packs. See docs/READING_BENCHMARKS.md.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/io.dart';

const revisions = {
  'grcbrent': 'f6965ae24ee8a4ac3c8a831a665532adf2a260c2c8ff50d950e3a30194d20d85',
  'nt': '7f71504fdee8659bdd9f85342e4103d645864c2851b8205915bb298f0c004cc5',
  'wlc': '965cb0599beed2fe31283b615bcc369178141c0e718a66d97518d94309cfc124',
  'lat': 'ca206efff319e2fc5bcf8730c61ff7251099a0fc8e805fa9f750436dbd73d0df',
  'aug': '30287aab673c861ae500f06fe55d4396f529a0c251b37178e7220b6c51317189',
};

void verify(String key, List<int> bytes) {
  if (sha256.convert(bytes).toString() != revisions[key]) {
    throw FormatException('Unexpected edition for $key');
  }
}

PackBuilder prepare(String key, Uint8List bytes) {
  if (key == 'lat' || key == 'grcbrent') {
    final id = key == 'lat' ? 'vulgata' : 'lxx-brenton';
    final info = catalogue.singleWhere((entry) => entry.info().id == id).info()
      ..revision = revisions[key];
    final books =
        ZipDecoder()
            .decodeBytes(bytes)
            .files
            .where((f) => f.isFile && f.name.endsWith('.usfm'))
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    verify(key, [for (final book in books) ...book.content]);
    return importUsfm(books.map((book) => utf8.decode(book.content)), info, strongs: false).pack;
  }
  final info = PackInfo(
    id: const {'nt': 'sblgnt', 'wlc': 'wlc', 'aug': 'confessiones'}[key]!,
    title: const {'nt': 'SBLGNT', 'wlc': 'WLC', 'aug': 'Confessiones'}[key]!,
    language: key == 'nt'
        ? 'grc'
        : key == 'wlc'
        ? 'hbo'
        : 'la',
    licence: Licence.parse(key == 'nt' || key == 'wlc' ? 'CC-BY-4.0' : 'LicenseRef-Public-Domain'),
    references: key == 'aug' ? 'plain' : 'bible',
    edition: const {
      'nt': 'MACULA SBLGNT',
      'wlc': 'MACULA WLC',
      'aug': 'Gutenberg 33849 VIII.12.29–30',
    }[key],
    revision: revisions[key],
    source: const {
      'nt': 'https://github.com/Clear-Bible/macula-greek',
      'wlc': 'https://github.com/Clear-Bible/macula-hebrew',
      'aug': 'https://www.gutenberg.org/ebooks/33849',
    }[key]!,
    attribution: const {
      'nt':
          'SBLGNT © 2010 Society of Biblical Literature and Logos Bible Software. MACULA Greek © Biblica, Inc. CC BY 4.0, text and morphology only.',
      'wlc':
          'Westminster Leningrad Codex, tanach.us. Open Scriptures Hebrew Bible Project. MACULA Hebrew © Biblica, Inc. CC BY 4.0, text and morphology only.',
      'aug':
          'Augustine, Confessiones, ed. Pusey and Goibaud Du Bois. Public domain, notes removed.',
    }[key]!,
  );
  verify(key, bytes);
  final text = utf8.decode(bytes);
  if (key == 'aug') {
    final b = PackBuilder(info);
    for (final entry in augustine(text).entries) {
      addPassage(b, entry.key, entry.value);
    }
    return b;
  }
  return importMacula(columns(const LineSplitter().convert(text)), info).pack;
}

Map<String, String> augustine(String input) {
  final text = input.replaceAll('\r\n', '\n');
  final start = text.indexOf('\n29. Dicebam hæc');
  final middle = text.indexOf('\n30. Tum interjecto', start + 1);
  final end = text.indexOf('\n\n       *', middle + 1);
  if (start < 0 || middle <= start || end <= middle) {
    throw const FormatException('Missing paragraphs');
  }
  String clean(String s) =>
      s.replaceAll(RegExp(r'\[[^\]]*\]|\{\d+\}|[_*]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  return {
    '8.12.29': clean(text.substring(start + 5, middle)),
    '8.12.30': clean(text.substring(middle + 5, end)),
  };
}

Iterable<String> columns(List<String> rows) sync* {
  final header = rows.first.split('\t');
  const keep = {'ref', 'text', 'after', 'lemma', 'morph', 'class', 'pos', 'lang', 'strongnumberx'};
  final indices = [
    for (final (i, name) in header.indexed)
      if (keep.contains(name)) i,
  ];
  for (final row in rows) {
    if (row.isEmpty) continue;
    final cells = row.split('\t');
    if (cells.length != header.length) throw const FormatException('Malformed MACULA row');
    yield indices.map((i) => cells[i]).join('\t');
  }
}

Future<void> main(List<String> args) async {
  if (args.length != 2) throw ArgumentError('Provide source and empty pack directories');
  final folder = Directory(args[1]);
  if (folder.existsSync() && folder.listSync().isNotEmpty) {
    throw ArgumentError('Choose an empty pack directory');
  }
  final library = FolderLibrary(folder);
  for (final key in revisions.keys) {
    final pack = prepare(key, File('${args.first}/$key').readAsBytesSync());
    await library.store(pack.build());
    stdout.writeln('$key ${pack.tokenCount}');
  }
}
