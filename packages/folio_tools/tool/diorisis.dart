import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:folio_import/folio_import.dart';
import 'package:http/http.dart' as http;

/// Where the Diorisis Ancient Greek Corpus is published (CC BY 4.0).
const address = 'https://ndownloader.figshare.com/files/11296247';

/// Makes the Diorisis pack. The corpus is 194 MB of zip and 2.5 GB of XML, far
/// too large for a phone, so the app only downloads the finished pack.
///
///     dart run tool/diorisis.dart folder
Future<void> main(List<String> arguments) async {
  final folder = arguments.first;
  final out = File('$folder/diorisis.folio.gz');
  if (out.existsSync()) {
    stdout.writeln('${out.path} is there already');
    return;
  }
  Directory('$folder/src').createSync(recursive: true);
  final zipFile = File('$folder/src/diorisis.zip');
  if (!zipFile.existsSync()) {
    stdout.writeln('Downloading $address');
    final response = await http.get(Uri.parse(address));
    if (response.statusCode != 200) throw HttpException('${response.statusCode} for $address');
    zipFile.writeAsBytesSync(response.bodyBytes);
  }

  final info = catalogue.firstWhere((e) => e.info().id == 'diorisis').info();
  final joiner = PackJoiner(info);
  // Read in the order of the zip: its entries share one stream.
  final stream = InputFileStream(zipFile.path);
  final archive = ZipDecoder().decodeStream(stream);
  final files = [
    for (final file in archive.files)
      if (file.isFile && file.name.endsWith('.xml')) file,
  ];
  stdout.writeln('${files.length} texts');
  for (final (i, file) in files.indexed) {
    joiner.add(importDiorisis(utf8.decode(file.readBytes()!), info));
    if ((i + 1) % 50 == 0) stdout.writeln('${i + 1} of ${files.length}');
  }
  final result = joiner.build();
  final bytes = result.pack.build();
  out.writeAsBytesSync(GZipEncoder().encodeBytes(bytes));
  stdout.writeln('${out.path}: ${(bytes.length / 1e6).round()} MB, warnings ${result.warnings}');
}
