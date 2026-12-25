import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:args/args.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_translate/folio_translate.dart' show Closeable, HtrCropMode, HtrEngine;
import 'package:http/http.dart' as http;

import 'cancel.dart';
import 'commands.dart';
import 'corpus.dart';
import 'download.dart';
import 'export.dart';
import 'folder.dart';
import 'import_text.dart';
import 'library.dart';
import 'marks.dart';
import 'mcp.dart';
import 'models.dart';
import 'services.dart';
import 'transcribe.dart';

final _formats = importFormats.keys;

/// Ends the program a second after Ctrl+C, or at the second one, if it has not
/// stopped by itself. A computation keeps its own isolate from hearing of the
/// signal, and a server waits for its client. Files are stored whole or not at
/// all, so nothing is left half done.
void _guard(void _) {
  var pressed = false;
  ProcessSignal.sigint.watch().listen((_) {
    if (pressed) exit(130);
    pressed = true;
    Timer(const Duration(seconds: 1), () => exit(130));
  });
}

/// Runs the command line and returns the exit code.
Future<int> runCli(
  List<String> arguments, {
  FolderLibrary? library,
  CancellationToken? cancel,
  http.Client? client,
  HtrEngine? htrEngine,
}) async {
  final ownedLibrary = library == null;
  final shelf = library ?? FolderLibrary.standard();
  final name = arguments.firstOrNull;
  final rest = arguments.skip(1).toList();
  shelf.byUser = name != 'mcp';

  final token = cancel ?? CancellationToken();
  StreamSubscription<ProcessSignal>? sigint;
  Isolate? guard;
  if (cancel == null) {
    try {
      sigint = ProcessSignal.sigint.watch().listen((_) => token.cancel());
      guard = await Isolate.spawn(_guard, null);
    } on SignalException {
      // Signal watching is unavailable on some platforms or test runners.
    }
  }

  try {
    return await runWithCancellation(token, () async {
      switch (name) {
        case null || 'help' || '--help' || '-h':
          stdout.writeln(rest.isEmpty ? _usage() : _help(rest.first));
          return 0;
        case 'mcp':
          return await _serve(shelf);
        case 'get':
          return await _get(shelf, rest, cancel: token, client: client);
        case 'import':
          return await _import(shelf, rest, cancel: token);
        case 'transcribe':
          return await _transcribe(
            shelf,
            rest,
            cancel: token,
            client: client,
            engineOverride: htrEngine,
          );
        case 'export':
          return await _export(shelf, rest);
        case 'services':
          return await _setUpServices(shelf, rest);
      }
      final command = commands.where((c) => c.name == name).firstOrNull;
      if (command == null) throw UserError('Unknown command "$name". Try: folio help');
      return await _run(shelf, command, rest);
    });
  } on CancelledException {
    stderr.writeln('Cancelled');
    return 130;
  } on UserError catch (e) {
    stderr.writeln(e.message);
    return 2;
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    return 2;
  } finally {
    await sigint?.cancel();
    guard?.kill(priority: Isolate.immediate);
    if (ownedLibrary) await shelf.close();
  }
}

/// Commands that only a person can give: what they do in one line, and how.
final _own = {
  'get': (
    'Downloads texts, dictionaries and models',
    'folio get [<id>…]\n\nWithout an id, lists what there is. The collections have thousands of texts more:\n'
        'folio works finds their ids.',
  ),
  'import': (
    'Takes in your own files, one or whole folders',
    'folio import [<format>] <file, folder or zip>… [--language=…]\n\n'
        'Formats: ${_formats.map((f) => '$f (${importFormats[f]})').join(', ')}.\n'
        'Without a format, each file shows its own. A table names its columns: ref, text, note, or\n'
        'languages such as la and de, which gives a text and its translations.\n\n'
        '  --id --title --author --edition --attribution --source   what the text is\n'
        '  --language   such as la, grc, de; without it, a guess\n'
        '  --licence    such as CC-BY-4.0; without it, what the file says, or for your own use only\n'
        '  --manifest   a table with the column "file" and any of the above, for many files\n'
        '  --prefix     what the ids begin with that are made from file names\n'
        '  --again      also files that have not changed since the last time\n'
        '  --entities   a character table, --codes: your own TUSTEP codes and tags\n'
        '  --footnotes  the file with the footnotes of a TUSTEP text\n\n'
        'A file that fails does not stop the others.',
  ),
  'transcribe': (
    'Diplomatically transcribes manuscript scans or IIIF manifests with CrispEmbed HTR',
    'folio transcribe <image, folder or iiif-manifest>… --id=<id> --segmenter=<blla.gguf> --recognizer=<ppocrv6.gguf>\n\n'
        'Produces a strictly diplomatic pack (never normalises the transcribed text) with per-line\n'
        'coordinates, confidence and doubt annotations. Completed folios are cached so interrupted\n'
        'runs resume where they stopped.\n\n'
        '  --id         pack id for the transcribed manuscript (required)\n'
        '  --segmenter  Kraken BLLA GGUF path (or \$FOLIO_HTR_SEGMENTER)\n'
        '  --recognizer Kraken PP-OCRv6 GGUF path (or \$FOLIO_HTR_RECOGNIZER)\n'
        '  --library    CrispEmbed shared library path (or \$CRISPEMBED_LIBRARY)\n'
        '  --folios     folio range to select, e.g. 1r-10v or 3r,4v\n'
        '  --crop       band (default) or polygon-mask\n'
        '  --doubt      confidence threshold below which lines are marked doubtful (0.75)\n'
        '  --threads    CPU threads for native inference (4)\n'
        '  --title --author --edition --attribution --source --language --licence\n'
        '  --again      re-transcribe folios already stored in the resume cache\n'
        '  --json       machine-readable summary',
  ),
  'export': (
    'Writes a text into a file, also with translations beside it',
    'folio export <text> [--format=…] [--with=…] [--view=…] [--by=…] [--marks=yes] [--case-endings=no] [--ref=…] [--out=…]\n'
        'folio export <text> --with=<translation> --into=<document.docx> --out=<new.docx>\n\n'
        'Formats: ${exportFormats.entries.map((e) => '${e.key} (${e.value.$1})').join(', ')}.\n'
        '  --with   ids of the texts beside it, with commas, such as a translation\n'
        '  --view   columns: side by side; lines: line by line; words: word by word\n'
        '  --by     passages, or sentences that belong together. Lines are sentences unless you\n'
        '           say otherwise. This works with one text beside it.\n'
        '  --marks  yes: with the vowel points or accents that add-marks stored\n'
        '  --case-endings  no: leave out Arabic case and mood endings\n'
        '  --ref    only this place\n'
        '  --into   the Word document the text was imported from: the translation takes the place\n'
        '           of its text, and the layout stays\n'
        '  --out    the file; without it <text>.<ending>',
  ),
  'services': (
    'Sets up services that translate, with your own keys',
    'folio services                         what is set up, and what there is\n'
        'folio services models <provider>       which models your key can use\n'
        'folio services add <name> --provider=… [--model=…] [--address=…] [--variable=…]\n'
        'folio services remove <name>\n\n'
        'Keys stay in the environment, under the name that --variable gives or the usual one.\n'
        'The name then stands for the service: folio translate-text <text> --model=<name>.\n'
        'Without setting anything up, --model=provider/model does the same. Assistants (MCP)\n'
        'can only use what is set up here.',
  ),
  'mcp': ('Serves the commands to an assistant over standard input and output', 'folio mcp'),
};

String _usage() {
  String line(String name, String about) => '  ${name.padRight(16)}$about';
  final lines = [
    'folio: read, search, import and translate classical texts',
    '',
    for (final c in commands)
      line(
        c.name,
        '${c.help.split(RegExp(r'\. |: |, so that')).first.replaceFirst(RegExp(r'\.$'), '')}.',
      ),
    for (final MapEntry(:key, :value) in _own.entries) line(key, '${value.$1}.'),
    '',
    'folio help <command> tells more. Add --json for machine-readable output.',
    'Packs are in \$FOLIO_HOME or ~/.crispfolio. \$CRISPASR_LIBRARY can name the native library',
    'of CrispASR for faster translation, \$CRISPEMBED_LIBRARY that of CrispEmbed for the search',
    'by meaning.',
  ];
  return lines.join('\n');
}

String _help(String name) {
  if (_own[name] case final own?) return '${own.$1}.\n\n${own.$2}';
  final c =
      commands.where((c) => c.name == name).firstOrNull ??
      (throw UserError('Unknown command "$name". Try: folio help'));
  return [
    'folio ${[c.name, for (final p in c.params) p.required ? '<${p.name}>' : '[--${p.name}=…]'].join(' ')}',
    '',
    c.help,
    if (c.params.isNotEmpty) '',
    for (final p in c.params)
      '  ${p.name.padRight(12)}${p.help}${p.table ? '; from a file: --${p.name}=@file' : ''}'
          '${p.fallback == null ? '' : ' (${p.fallback})'}',
  ].join('\n');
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
  // A query, a reference or the words to work on may stand without their name
  // even where they can be left out.
  final free = command.params
      .where((p) => !p.required && const {'query', 'ref', 'words'}.contains(p.name))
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
    if (!parsed.wasParsed(p.name)) continue;
    final value = parsed.option(p.name)!;
    values[p.name] = p.table && value.startsWith('@')
        ? readText(value, _bytes(value.substring(1)))
        : value;
  }
  final result = await command(library, values);
  stdout.writeln(
    parsed.flag('json') ? const JsonEncoder.withIndent('  ').convert(result) : command.show(result),
  );
  return 0;
}

Future<int> _serve(Library library) async {
  final server = McpServer(library, notify: stdout.writeln);
  final active = <Future<void>>{};
  await for (final line in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.trim().isEmpty) continue;
    late final Future<void> task;
    task = server
        .handle(line)
        .then((answer) {
          if (answer != null) stdout.writeln(answer);
        })
        .whenComplete(() => active.remove(task));
    active.add(task);
  }
  await Future.wait(active);
  await stdout.flush();
  return 0;
}

Future<int> _get(
  FolderLibrary library,
  List<String> ids, {
  required CancellationToken cancel,
  http.Client? client,
}) async {
  if (ids.isEmpty) {
    for (final e in catalogue) {
      final i = e.info();
      stdout.writeln('${i.id.padRight(20)}${i.title} (${i.language}, ${i.licence.id})');
    }
    stdout.writeln('\nCollections, to be searched with: folio works <query>');
    for (final c in collections) {
      stdout.writeln('${c.id.padRight(20)}${c.title}: ${c.about}');
    }
    stdout.writeln('\nModels for machine translation:');
    for (final m in allModels) {
      stdout.writeln('${m.id.padRight(20)}${m.title} (${m.megabytes} MB, ${m.licence})');
    }
    return 0;
  }
  cancel.throwIfCancelled();
  final entries = [
    for (final id in ids)
      if (!allModels.any((m) => m.id == id))
        await findEntry(id) ??
            (throw UserError('Nothing called "$id" to download. Try: folio get, folio works $id')),
  ];
  final ownedClient = client == null;
  final httpClient = client ?? http.Client();
  final stopClient = ownedClient ? cancel.onCancel(httpClient.close) : null;
  try {
    for (final entry in entries) {
      final (:bytes, :warnings) = await download(entry, httpClient, cancel: cancel);
      _store(library, bytes, warnings);
    }
    for (final model in allModels.where((m) => ids.contains(m.id))) {
      var told = -1;
      await library.getModel(
        model,
        httpClient,
        cancel: cancel,
        onProgress: (done) {
          final tenth = (done * 10).floor();
          if (tenth > told) stderr.writeln('${model.id}: ${(told = tenth) * 10} %');
        },
      );
      stdout.writeln('${model.id}: ready');
    }
  } finally {
    stopClient?.call();
    if (ownedClient) httpClient.close();
  }
  return 0;
}

Future<int> _import(
  FolderLibrary library,
  List<String> arguments, {
  required CancellationToken cancel,
}) async {
  cancel.throwIfCancelled();
  final parser = ArgParser()..addFlag('again', negatable: false);
  for (final o in [...textFacts, 'manifest', 'prefix', 'entities', 'codes', 'footnotes']) {
    parser.addOption(o);
  }
  final parsed = parser.parse(arguments), rest = parsed.rest.toList();
  final format = rest.length > 1 && _formats.contains(rest.first) ? rest.removeAt(0) : 'auto';
  if (rest.isEmpty) throw UserError(_help('import'));
  String? table(String option) => switch (parsed.option(option)) {
    null => null,
    final file => readText(file, _bytes(file)),
  };

  final work = CorpusImport(
    library,
    format: format,
    facts: {for (final f in textFacts) f: ?parsed.option(f)},
    manifest: switch (table('manifest')) {
      null => const {},
      final t => readManifest(t),
    },
    entities: table('entities'),
    codes: table('codes'),
    footnotes: table('footnotes'),
    prefix: parsed.option('prefix') ?? '',
    again: parsed.flag('again'),
  );
  final found = [for (final path in rest) ..._filesIn(path)];
  // Some works are spread over several files, one of which describes them.
  String whole(String path) => File(path).absolute.path;
  UserFile read(String path) => (name: whole(path), bytes: Uint8List.fromList(_bytes(path)));
  final together = <String, List<String>>{}, parts = <String>{};
  for (final (path, _) in found) {
    if (!RegExp(r'\.(ifo|conf)$', caseSensitive: false).hasMatch(path)) continue;
    final belongs = belongingTo(read(path));
    if (belongs == null) continue;
    // Given alone, it finds the others beside it, a module below its folder.
    final folder = File(path).absolute.parent;
    final near = found.length > 1
        ? found
        : _filesIn(path.toLowerCase().endsWith('.conf') ? folder.parent.path : folder.path);
    final own = [
      for (final (other, _) in near)
        if (other != path && belongs(whole(other))) other,
    ];
    together[path] = own;
    parts.addAll(own);
  }
  final paths = [
    for (final f in found)
      if (together.containsKey(f.$1) ||
          !parts.contains(f.$1) && (together.isEmpty || !besideDictionary(f.$1)))
        f,
  ];
  if (work.facts.containsKey('id') && paths.length > 1) {
    throw UserError('--id is for a single file. Use --prefix, or --manifest for many');
  }
  if (work.footnotes != null && paths.length > 1) {
    throw UserError('--footnotes is for a single file');
  }
  var texts = 0, same = 0, failed = 0;
  // One after the other, since a corpus may be larger than memory.
  for (final (path, name) in paths) {
    cancel.throwIfCancelled();
    final Iterable<UserFile> files;
    try {
      final own = together[path];
      files = own == null
          ? unzipped([(name: name, bytes: read(path).bytes)]).toList()
          : [
              for (final f in unzipped([read(path), ...own.map(read)]))
                (name: name, bytes: f.bytes),
            ];
    } on FormatException catch (e) {
      failed++;
      stderr.writeln('$path: ${e.message}');
      continue;
    }
    for (final file in files) {
      final done = work.add(file);
      if (done.problem case final problem?) {
        failed++;
        stderr.writeln(problem.startsWith(file.name) ? problem : '${file.name}: $problem');
      } else if (done.same != null) {
        same++;
      } else {
        for (final (i, bytes) in done.packs.indexed) {
          texts++;
          _store(library, bytes, i == 0 ? done.warnings : const {});
        }
      }
    }
  }
  if (texts + same + failed > 1) {
    stdout.writeln(
      '$texts texts imported${same > 0 ? ', $same files as before' : ''}'
      '${failed > 0 ? ', $failed files failed' : ''}',
    );
  } else if (same > 0) {
    stdout.writeln('Nothing new: the file is as before. --again imports it all the same.');
  }
  return failed == 0
      ? 0
      : texts + same == 0
      ? 2
      : 1;
}

/// The files at [path], with the names they have below it.
List<(String, String)> _filesIn(String path) {
  if (!Directory(path).existsSync()) return [(path, path.split(RegExp(r'[/\\]')).last)];
  final root = Directory(path).absolute.path;
  final out = [
    for (final f in Directory(path).listSync(recursive: true).whereType<File>())
      if (f.absolute.path.substring(root.length).replaceFirst(RegExp(r'^[/\\]'), '') case final name
          when !name.split(RegExp(r'[/\\]')).any((p) => p.startsWith('.')))
        (f.path, name),
  ];
  return out..sort((a, b) => a.$2.compareTo(b.$2));
}

Future<int> _export(FolderLibrary library, List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('format')
    ..addOption('with')
    ..addOption('view', allowed: ExportLayout.values.map((l) => l.name), defaultsTo: 'columns')
    ..addOption('by', allowed: const ['passages', 'sentences'])
    ..addOption('marks', allowed: const ['yes', 'no'], defaultsTo: 'no')
    ..addOption('case-endings', allowed: const ['yes', 'no'], defaultsTo: 'yes')
    ..addOption('ref')
    ..addOption('into')
    ..addOption('out');
  final parsed = parser.parse(arguments);
  if (parsed.rest.length != 1) throw UserError(_help('export'));
  if (parsed.option('into') != null) return _exportInto(library, parsed);
  final layout = ExportLayout.values.byName(parsed.option('view')!);
  final pack = await library.open(parsed.rest.single), out = parsed.option('out');
  final marks = parsed.option('marks') == 'yes';
  if (marks && !hasAddedMarks(pack.info)) {
    throw UserError('No marks were added to this text. Try: folio add-marks ${pack.info.id}');
  }
  // The name of the file may say the format.
  final ending = out?.split('.').last.toLowerCase();
  final format =
      parsed.option('format') ??
      exportFormats.entries.where((e) => e.value.$2 == ending).firstOrNull?.key ??
      'text';
  final bytes = exportText(
    pack,
    format,
    beside: [
      for (final id in parsed.option('with')?.split(',') ?? const <String>[])
        await library.open(id.trim()),
    ],
    layout: layout,
    marks: marks,
    caseEndings: parsed.option('case-endings') == 'yes',
    sentences: switch (parsed.option('by')) {
      null => layout == ExportLayout.lines,
      final by => by == 'sentences',
    },
    passages: switch (parsed.option('ref')) {
      null => null,
      final ref => switch (pack.resolve(ref)) {
        [] => throw UserError('${pack.info.id} has no passage "$ref"'),
        final found => found,
      },
    },
  );
  final target = File(out ?? '${pack.info.id}.${exportFormats[format]!.$2}');
  if (out == null && target.existsSync()) {
    throw UserError('${target.path} is there already. Name another file with --out');
  }
  await target.writeAsBytes(bytes);
  stdout.writeln(target.path);
  return 0;
}

/// Puts a translation into the document that the text comes from.
Future<int> _exportInto(FolderLibrary library, ArgResults parsed) async {
  final into = File(parsed.option('into')!), out = parsed.option('out');
  final other = parsed.option('with');
  final more = ['format', 'view', 'by', 'ref', 'marks', 'case-endings'].where(parsed.wasParsed);
  if (other == null || other.contains(',') || out == null || more.isNotEmpty) {
    throw UserError(
      'This needs one translation and a new file, and nothing else: '
      'folio export <text> --with=<translation> --into=<document.docx> --out=<new.docx>',
    );
  }
  final target = File(out);
  if (!into.existsSync()) throw UserError('There is no file "${into.path}"');
  if (target.existsSync() && FileSystemEntity.identicalSync(into.path, target.path)) {
    throw UserError('--out must name another file than --into');
  }
  final pack = await library.open(parsed.rest.single), translation = await library.open(other);
  final done = exportInto(await into.readAsBytes(), pack, translation);
  await target.writeAsBytes(done.file);
  stdout.writeln(
    '${target.path}: ${done.filled} paragraphs translated'
    '${done.notes > 0 ? ', ${done.notes} notes' : ''}',
  );
  void left(List<String> refs, String why) {
    if (refs.isEmpty) return;
    final some = refs.take(20).join(', ');
    stdout.writeln('  ${refs.length} $why: $some${refs.length > 20 ? ' …' : ''}');
  }

  left(done.missing, 'have no translation and stay as they were');
  left(done.changed, 'are not the same in the text and stay as they were');
  if (!linked(pack, translation)) {
    stdout.writeln(
      '  Bold and italic words are lost where only a part of a paragraph has them. To keep them, '
      'first link the words: folio align ${pack.info.id} ${translation.info.id}',
    );
  }
  return 0;
}

Future<int> _setUpServices(FolderLibrary library, List<String> arguments) async {
  final parser = ArgParser();
  for (final o in ['provider', 'model', 'address', 'variable']) {
    parser.addOption(o);
  }
  final parsed = parser.parse(arguments), known = library.services;
  TranslationService open(String name) =>
      library.serviceNamed(name) ??
      (throw UserError('No service "$name". There are: ${providers.map((p) => p.id).join(', ')}'));
  switch (parsed.rest) {
    case []:
      if (known.isNotEmpty) stdout.writeln('Set up:');
      known.forEach((name, s) {
        stdout.writeln('  ${name.padRight(16)}${s['provider']} ${s['model'] ?? ''}');
      });
      stdout.writeln('Providers, and where they look for your key:');
      for (final p in providers) {
        final variable = p.variable;
        final found = variable != null && (Platform.environment[variable] ?? '').isNotEmpty;
        stdout.writeln(
          '  ${p.id.padRight(16)}${p.title}'
          '${variable == null ? '' : ', $variable${found ? ' (found)' : ''}'}',
        );
      }
      stdout.writeln('\n${_own['services']!.$2}');
    case ['models', final provider]:
      final all = await open(provider).models();
      stdout.writeln(all.isEmpty ? '$provider has no models to choose from' : all.join('\n'));
    case ['add', final name]:
      if (!RegExp(r'^[a-z0-9][a-z0-9._-]*$').hasMatch(name) || name == 'service') {
        throw UserError('"$name" is no name: use a-z, 0-9, "-", "_" and "."');
      }
      if (models.any((m) => m.id == name)) throw UserError('"$name" is the name of a model');
      final choice = {
        for (final o in ['provider', 'model', 'address', 'variable']) o: ?parsed.option(o),
      };
      choice.putIfAbsent('provider', () => name);
      final provider =
          providers.where((p) => p.id == choice['provider']).firstOrNull ??
          (throw UserError('No provider "${choice['provider']}". See: folio services'));
      final missing = TranslationService(
        provider.kind,
        address: choice['address'] ?? provider.address,
        model: choice['model'] ?? '',
      ).missing;
      if (missing != null) {
        throw UserError('$missing. See: folio services models ${provider.id}');
      }
      library.services = {...known, name: choice};
      stdout.writeln('$name: ready. Use it with --model=$name');
    case ['remove', final name]:
      if (known.remove(name) == null) throw UserError('No service "$name" is set up');
      library.services = known;
    default:
      throw UserError(_help('services'));
  }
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

Future<int> _transcribe(
  FolderLibrary library,
  List<String> arguments, {
  required CancellationToken cancel,
  http.Client? client,
  HtrEngine? engineOverride,
}) async {
  final parser = ArgParser()
    ..addFlag('again', negatable: false)
    ..addFlag('json', negatable: false);
  for (final o in [
    'id',
    'title',
    'author',
    'edition',
    'attribution',
    'source',
    'language',
    'licence',
    'segmenter',
    'recognizer',
    'library',
    'folios',
    'crop',
    'doubt',
    'baseline-threshold',
    'region-threshold',
    'threads',
    'max-width',
  ]) {
    parser.addOption(o);
  }
  final parsed = parser.parse(arguments);
  if (parsed.rest.isEmpty) throw UserError(_help('transcribe'));

  final id = parsed.option('id')?.trim() ?? '';
  if (id.isEmpty) {
    throw UserError('Give --id=<id> for the transcribed manuscript pack');
  }
  if (!RegExp(r'^[a-z0-9][a-z0-9._-]*$').hasMatch(id) || id.contains('..')) {
    throw UserError('"$id" is not an id: use a-z, 0-9, "-", "_" and "."');
  }

  final doubt = double.tryParse(parsed.option('doubt') ?? '0.75') ?? 0.75;
  final baselineThreshold = double.tryParse(parsed.option('baseline-threshold') ?? '0.30') ?? 0.30;
  final regionThreshold = double.tryParse(parsed.option('region-threshold') ?? '0.50') ?? 0.50;
  final threads = int.tryParse(parsed.option('threads') ?? '4') ?? 4;
  final maxWidth = int.tryParse(parsed.option('max-width') ?? '2000') ?? 2000;
  final cropArg = (parsed.option('crop') ?? 'band').toLowerCase();
  final cropMode = switch (cropArg) {
    'band' => HtrCropMode.band,
    'polygon-mask' || 'polygon' => HtrCropMode.polygonMask,
    _ => throw UserError('Unknown --crop="$cropArg" (use band or polygon-mask)'),
  };

  final resolved = await resolveFolioSources(
    parsed.rest,
    folioRange: parsed.option('folios'),
    maxImageWidth: maxWidth,
    client: client,
  );
  final manifest = resolved.manifest;

  final licence = parsed.option('licence') != null
      ? Licence.parse(parsed.option('licence')!)
      : (manifest?.licence ?? Licence.parse('LicenseRef-Unknown'));
  final info = PackInfo(
    id: id,
    title:
        parsed.option('title') ??
        (manifest != null && manifest.title.isNotEmpty ? manifest.title : id),
    author: parsed.option('author'),
    edition: parsed.option('edition'),
    language: parsed.option('language') ?? 'la',
    references: 'numbered',
    licence: licence,
    attribution:
        parsed.option('attribution') ??
        (manifest != null && manifest.attribution.isNotEmpty
            ? manifest.attribution
            : 'Diplomatic HTR'),
    source:
        parsed.option('source') ?? (manifest != null && manifest.id.isNotEmpty ? manifest.id : ''),
  );

  final HtrEngine engine;
  final bool ownedEngine;
  if (engineOverride != null) {
    engine = engineOverride;
    ownedEngine = false;
  } else {
    final seg = parsed.option('segmenter') ?? Platform.environment['FOLIO_HTR_SEGMENTER'] ?? '';
    final rec = parsed.option('recognizer') ?? Platform.environment['FOLIO_HTR_RECOGNIZER'] ?? '';
    if (seg.isEmpty) {
      throw UserError('Give --segmenter=<blla.gguf> or set FOLIO_HTR_SEGMENTER');
    }
    if (rec.isEmpty) {
      throw UserError('Give --recognizer=<ppocrv6.gguf> or set FOLIO_HTR_RECOGNIZER');
    }
    engine = openNativeHtrEngine(
      libraryPath: parsed.option('library'),
      segmenterModel: seg,
      recognizerModel: rec,
      threads: threads,
    );
    ownedEngine = true;
  }

  try {
    final summary = await transcribeManuscript(
      library,
      sources: resolved.sources,
      engine: engine,
      info: info,
      baselineThreshold: baselineThreshold,
      regionThreshold: regionThreshold,
      doubtThreshold: doubt,
      cropMode: cropMode,
      again: parsed.flag('again'),
      cancel: cancel,
      onProgress: (done, total, folio, cached) {
        stderr.writeln('[$done/$total] $folio${cached ? ' (cached)' : ''}');
      },
    );
    if (parsed.flag('json')) {
      stdout.writeln(const JsonEncoder.withIndent('  ').convert(summary.toJson()));
    } else {
      stdout.writeln(
        '${summary.id}: ${summary.foliosTotal} folios '
        '(${summary.foliosTranscribed} new, ${summary.foliosCached} cached), '
        '${summary.passages} lines, ${summary.words} words'
        '${summary.doubtfulLines > 0 ? ', ${summary.doubtfulLines} doubtful' : ''}',
      );
    }
    return 0;
  } finally {
    if (ownedEngine && engine is Closeable) {
      await (engine as Closeable).close();
    }
  }
}
