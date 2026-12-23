import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:args/args.dart';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:http/http.dart' as http;

import 'commands.dart';
import 'download.dart';
import 'folder.dart';
import 'import_text.dart';
import 'library.dart';
import 'mcp.dart';
import 'models.dart';

final _formats = importFormats.keys;

/// Runs the command line and returns the exit code.
Future<int> runCli(List<String> arguments, {FolderLibrary? library}) async {
  final shelf = library ?? FolderLibrary.standard();
  final name = arguments.firstOrNull;
  final rest = arguments.skip(1).toList();
  try {
    switch (name) {
      case null || 'help' || '--help' || '-h':
        stdout.writeln(_usage());
        return 0;
      case 'mcp':
        return await _serve(shelf);
      case 'get':
        return await _get(shelf, rest);
      case 'import':
        return _import(shelf, rest);
    }
    final command = commands.where((c) => c.name == name).firstOrNull;
    if (command == null) throw UserError('Unknown command "$name". Try: folio help');
    return await _run(shelf, command, rest);
  } on UserError catch (e) {
    stderr.writeln(e.message);
    return 2;
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    return 2;
  }
}

String _usage() {
  final lines = [
    'folio: read and search classical texts',
    '',
    for (final c in commands)
      '  ${[c.name, for (final p in c.params) p.required ? '<${p.name}>' : '[--${p.name}=…]'].join(' ')}\n'
          '      ${c.help}',
    '  get [<id>…]\n      Downloads texts and builds their packs. Without an id, lists what there is.',
    '  import <${_formats.join('|')}> <file> --id=… --title=… --language=… --licence=… --attribution=…\n'
        '      Turns your own file into a pack. Also --author, --edition, --source,\n'
        '      --entities=<file> (character table) and --codes=<file> (your own TUSTEP codes and tags).',
    '  mcp\n      Serves these commands to an assistant over standard input and output.',
    '',
    'Add --json for machine-readable output. Packs are in \$FOLIO_HOME or ~/.crispfolio.',
    '\$CRISPASR_LIBRARY can name the native library of CrispASR for faster translation,',
    '\$CRISPEMBED_LIBRARY that of CrispEmbed for the search by meaning.',
  ];
  return lines.join('\n');
}

Future<int> _run(Library library, Command command, List<String> arguments) async {
  final parser = ArgParser()..addFlag('json', negatable: false);
  for (final p in command.params) {
    parser.addOption(p.name);
  }
  // A query may start with a minus sign. After `--` nothing is an option.
  final parsed = parser.parse(arguments);
  final positional = parsed.rest.toList();
  final values = <String, Object?>{};
  // A query or a reference may stand without its name even where it can be
  // left out.
  final free = command.params
      .where((p) => !p.required && const {'query', 'ref'}.contains(p.name))
      .firstOrNull;
  final required = [
    for (final p in command.params)
      if ((p.required || p == free) && !parsed.wasParsed(p.name)) p,
  ];
  for (final p in required) {
    if (positional.isEmpty) break;
    // The last argument takes all remaining words: `folio read sblgnt Mk 1,1`.
    final last = p == required.last || positional.length == 1;
    values[p.name] = last ? positional.join(' ') : positional.removeAt(0);
    if (last) break;
  }
  for (final p in command.params) {
    if (parsed.wasParsed(p.name)) values[p.name] = parsed.option(p.name);
  }
  final result = await command(library, values);
  stdout.writeln(
    parsed.flag('json') ? const JsonEncoder.withIndent('  ').convert(result) : command.show(result),
  );
  return 0;
}

Future<int> _serve(Library library) async {
  final server = McpServer(library);
  await for (final line in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.trim().isEmpty) continue;
    final answer = await server.handle(line);
    if (answer != null) stdout.writeln(answer);
  }
  await stdout.flush();
  return 0;
}

Future<int> _get(FolderLibrary library, List<String> ids) async {
  if (ids.isEmpty) {
    for (final e in catalogue) {
      final i = e.info();
      stdout.writeln('${i.id.padRight(20)}${i.title} (${i.language}, ${i.licence.id})');
    }
    stdout.writeln('\nModels for machine translation:');
    for (final m in allModels) {
      stdout.writeln('${m.id.padRight(20)}${m.title} (${m.megabytes} MB, ${m.licence})');
    }
    return 0;
  }
  final entries = [
    for (final id in ids)
      if (!allModels.any((m) => m.id == id))
        catalogue.where((e) => e.info().id == id).firstOrNull ??
            (throw UserError('Nothing called "$id" to download. Try: folio get')),
  ];
  final client = http.Client();
  try {
    for (final entry in entries) {
      final (:bytes, :warnings) = await download(entry, client);
      _store(library, bytes, warnings);
    }
    for (final model in allModels.where((m) => ids.contains(m.id))) {
      var told = -1;
      await library.getModel(
        model,
        client,
        onProgress: (done) {
          final tenth = (done * 10).floor();
          if (tenth > told) stderr.writeln('${model.id}: ${(told = tenth) * 10} %');
        },
      );
      stdout.writeln('${model.id}: ready');
    }
  } finally {
    client.close();
  }
  return 0;
}

int _import(FolderLibrary library, List<String> arguments) {
  final parser = ArgParser();
  const required = ['id', 'title', 'language', 'licence', 'attribution'];
  for (final o in [...required, 'author', 'edition', 'source', 'entities', 'codes']) {
    parser.addOption(o);
  }
  final parsed = parser.parse(arguments);
  if (parsed.rest.length != 2 || !_formats.contains(parsed.rest.first)) {
    throw UserError('Usage: folio import <${_formats.join('|')}> <file> --id=…');
  }
  for (final o in required) {
    if (parsed.option(o) == null) throw UserError('Missing --$o');
  }
  final [format, path] = parsed.rest;
  final info = PackInfo(
    id: parsed.option('id')!,
    title: parsed.option('title')!,
    author: parsed.option('author'),
    edition: parsed.option('edition'),
    language: parsed.option('language')!,
    licence: Licence.parse(parsed.option('licence')!),
    attribution: parsed.option('attribution')!,
    source: parsed.option('source') ?? path.split(RegExp(r'[/\\]')).last,
  );
  final bytes = _bytes(path);
  info.revision = 'sha256:${sha256.convert(bytes)}';
  final source = readText(path, bytes);
  String? table(String option) {
    final file = parsed.option(option);
    return file == null ? null : readText(file, _bytes(file));
  }

  final result = importText(
    format,
    source,
    info,
    entities: table('entities'),
    codes: table('codes'),
  );
  _store(library, result.pack.build(), result.warnings);
  return 0;
}

List<int> _bytes(String path) {
  try {
    return File(path).readAsBytesSync();
  } on FileSystemException catch (e) {
    throw UserError('Cannot read $path: ${e.osError?.message ?? e.message}');
  }
}

void _store(FolderLibrary library, Uint8List bytes, Map<String, int> warnings) {
  final pack = Pack.open(bytes);
  if (pack.tokenCount == 0) throw UserError('No text found for ${pack.info.id}');
  library.save(pack.info.id, bytes);
  stdout.writeln('${pack.info.id}: ${pack.passageCount} passages, ${pack.tokenCount} words');
  warnings.forEach((w, n) => stderr.writeln('  $n × $w'));
}
