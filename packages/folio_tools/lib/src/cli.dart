import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:args/args.dart';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_translate/folio_translate.dart'
    show Closeable, HtrCropMode, HtrEngine, HtrRecognizerKind;
import 'package:folio_translate/native.dart' show NativeHtrEngine;
import 'package:http/http.dart' as http;

import '../witness_ocr_io.dart';
import 'arud_io.dart';
import 'cancel.dart';
import 'crisp_nlp.dart';
import 'crisp_nlp_io.dart';
import 'commands.dart';
import 'compact_lexical_assets.dart';
import 'compact_lexical_io.dart';
import 'corpus.dart';
import 'data_server_io.dart';
import 'download.dart';
import 'expand.dart';
import 'export.dart';
import 'external_nlp_io.dart';
import 'folder.dart';
import 'historical_batch_io.dart';
import 'historical_ocr.dart';
import 'import_text.dart';
import 'library.dart';
import 'marks.dart';
import 'mcp.dart';
import 'models.dart';
import 'script_runner.dart';
import 'services.dart';
import 'transcribe.dart';
import 'version.dart';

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
  ExpansionBackend? expansionBackend,
}) async {
  final ownedLibrary = library == null;
  final shelf = library ?? FolderLibrary.standard();
  if (ownedLibrary) {
    setReaderIndexLoader((id) async {
      if (id != datasetEtextCollection.id) return null;
      final uri = Uri.https('crispstrobe.github.io', '/CrispFolio/assets/reader-index.tsv.gz');
      try {
        final response = await (client?.get(uri) ?? http.get(uri)).timeout(
          const Duration(seconds: 8),
        );
        if (response.statusCode == 200) {
          return decodeReaderIndex(response.bodyBytes, collection: id)[id] ?? const [];
        }
      } on Exception {
        // The bundled catalogue remains available if Pages cannot be reached.
      }
      throw const FormatException('The published reader catalogue is unavailable.');
    });
  }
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
        case 'version' || '--version' || '-V':
          stdout.writeln('CrispFolio $folioVersionLabel');
          return 0;
        case 'mcp':
          return await _serve(shelf);
        case 'get':
          return await _get(shelf, rest, cancel: token, client: client);
        case 'arud':
          if (rest.isNotEmpty) throw UserError(_help('arud'));
          final input = BytesBuilder(copy: false);
          await for (final chunk in token.bind(stdin)) {
            if (input.length + chunk.length > 65536) {
              throw UserError('Choose a non-empty passage of at most 64 KiB.');
            }
            input.add(chunk);
          }
          for (final report in await scanArud(utf8.decode(input.takeBytes()), token)) {
            stdout.writeln(jsonEncode(report));
          }
          return 0;
        case 'nlp':
          final unpointed = rest.length == 2 && rest.last == '--without-vowels';
          final model = rest.length == 1 || unpointed ? crispNlpFor(rest.first) : null;
          if (model == null || unpointed && model.language != 'ar') throw UserError(_help('nlp'));
          final input = BytesBuilder(copy: false);
          await for (final chunk in token.bind(stdin)) {
            if (input.length + chunk.length > 65536) {
              throw UserError('Choose a non-empty passage of at most 64 KiB.');
            }
            input.add(chunk);
          }
          // Dart can release fd 0 at EOF on macOS. If Process.start then
          // reuses it for the child's pipe, the child sees a closed stdin.
          final guardFd = Platform.isMacOS ? await File('/dev/null').open() : null;
          try {
            final source = utf8.decode(input.takeBytes());
            final reading = unpointed ? ArabicNlpInput(source) : null;
            final result = await predictCrispNlp(
              model,
              shelf.modelFile(model.id),
              reading?.input ?? source,
              cancel: token,
            );
            stdout.writeln(
              jsonEncode({...(reading?.restore(result) ?? result), 'model': model.id}),
            );
          } finally {
            await guardFd?.close();
          }
          return 0;
        case 'import':
          return await _import(shelf, rest, cancel: token);
        case 'import-overlay':
          return await _importOverlay(shelf, rest, cancel: token);
        case 'historical-ocr':
          return await historicalBatchCli(shelf, rest, token, client);
        case 'witness-ocr':
          final args = (ArgParser()..addOption('out')).parse(rest);
          final output = args.option('out');
          if (args.rest.length != 1 || output == null) throw UserError(_help('witness-ocr'));
          final destination = File(output);
          if (await destination.exists()) throw UserError('Output already exists: $output');
          final plan = await File(args.rest.single).readAsString();
          final result = await runWitnessOcrWorker(plan, cancel: token, progress: stderr.writeln);
          token.throwIfCancelled();
          final staged = await destination.parent.createTemp('.witness-ocr-');
          try {
            final file = await File('${staged.path}/result').writeAsString(result, flush: true);
            if (await destination.exists()) throw UserError('Output already exists: $output');
            await file.rename(destination.path);
          } finally {
            await staged.delete(recursive: true);
          }
          return 0;
        case 'transcribe':
          return await _transcribe(
            shelf,
            rest,
            cancel: token,
            client: client,
            engineOverride: htrEngine,
          );
        case 'expand'
            when expansionBackend != null ||
                rest.any((a) => a.startsWith('--model') || a.startsWith('--recognizer')):
          return await _expand(
            shelf,
            rest,
            cancel: token,
            client: client,
            backendOverride: expansionBackend,
          );
        case 'export':
          return await _export(shelf, rest);
        case 'tag-external':
          return await _tagExternal(shelf, rest);
        case 'run':
          return await _runScript(shelf, rest);
        case 'shell':
          return await _runShell(shelf, rest);
        case 'serve-data':
          return await _serveData(shelf, rest, cancel: token);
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
    if (ownedLibrary) {
      setReaderIndexLoader(null);
      await shelf.close();
    }
  }
}

/// Commands that only a person can give: what they do in one line, and how.
final _own = {
  'version': ('Shows the version and the GitHub commit hash', 'folio version'),
  'get': (
    'Downloads texts, dictionaries and models',
    'folio get [--books] [<id>…]\n\n'
        '  --books  not only this text, but all books of its edition, where they are texts of\n'
        '           their own\n\nWithout an id, lists what there is. The collections have thousands of texts more:\n'
        'folio works finds their ids.',
  ),
  'arud': (
    'Reads vowelled Arabic verses from stdin and writes one local metre report per line as JSON',
    'folio arud < verses.txt\nSeparate the halves with # or three spaces. '
        'Install crisp-arud on PATH or set CRISP_ARUD_EXECUTABLE to its full path.',
  ),
  'nlp': (
    'Reads one UTF-8 passage from stdin and writes local CrispNLP predictions as JSON',
    'folio nlp <ar|grc|he|fa|la> [--without-vowels]\n'
        'For Arabic, --without-vowels keeps original UTF-8 token offsets.\nInstall the selected weights with folio get ${crispNlpModels.map((m) => m.id).join(' ')}. '
        'For Biblical Hebrew, run folio get nlp-he-v3-biblical and use folio nlp he-biblical.\n'
        'For broader coverage, run folio get nlp-he-v3-biblical-broader and use folio nlp he-biblical-broader.\n'
        'For 31 books, run folio get nlp-he-v3-biblical-library and use folio nlp he-biblical-library.\n'
        'For the Biblical Hebrew name dictionary, run folio get nlp-he-v3-biblical-library-names and use folio nlp he-biblical-library-names.\n'
        'For expanded Biblical Hebrew POS, run folio get nlp-he-v3-biblical-expanded and use folio nlp he-biblical-expanded.\n'
        'For Biblical Hebrew clitics POS, run folio get nlp-he-v3-biblical-clitics and use folio nlp he-biblical-clitics.\n'
        'For contextual Qurʾanic Arabic, run folio get nlp-ar-v3-tafsir-encoder and use '
        'folio nlp ar-tafsir-encoder.\n'
        'The earlier Qurʾanic model is available as nlp-ar-v3-tafsir (folio nlp ar-tafsir).\n'
        'Set CRISPNLP_EXECUTABLE to the full path of crisp-ar.',
  ),
  'tag-external': (
    'Tags and parses a pack using an external CoNLL-U NLP pipeline (COMBO, UDPipe, Stanza, spaCy, CLTK, TreeTagger)',
    'folio tag-external <text> --backend=${externalNlpPresets.keys.join('|')} [--model=<path>] [--cmd="<exe> [args…]"] [--as-overlay] [--overlay-id=<id>] [--licence=<spdx>] [--json]\n\n'
        'Exports <text> as Universal Dependencies CoNLL-U to stdin of the selected external NLP\n'
        'process and merges the returned lemma, POS, morphology, head, and relation layers back\n'
        'into the pack with provenance — or, with --as-overlay, saves a non-destructive stand-off\n'
        '.folio-layer overlay without modifying the base pack bytes and reports tagger agreement.',
  ),
  'run': (
    'Executes a reproducible CrispFolio workbench script or pipeline expression',
    'folio run <script.folio | -> [--json]\n'
        'folio run --expr "<statement; ...>" [--json]\n\n'
        'Supports \$var assignments, every folio command, and pipe operators:\n'
        '  | filter <field><op><val> | sort <field> [asc|desc] | take <n> | count [by=<field>] | select <cols> | csv | tsv | json',
  ),
  'shell': (
    'Starts an interactive CrispFolio workbench REPL (same language as the GUI Console)',
    'folio shell\n\n'
        'Type commands, \$var assignments, and pipes interactively. Enter "help", "texts", "vars", or "exit".',
  ),
  'serve-data': (
    'Starts a local-only (127.0.0.1) read-only HTTP data bridge for R and Python clients',
    'folio serve-data [--port=7420] [--token=<secret>]\n\n'
        'Binds strictly to 127.0.0.1 and serves /health, /texts, /dfm, /keyness, /concordance,\n'
        '/reuse, /sketch, /appendix, /client.R, and /client.py without exporting intermediate files.',
  ),
  'import': (
    'Takes in your own files, one or whole folders',
    'folio import [<format>] <file, folder or zip>… [--language=…]\n\n'
        'folio import <file.folio-layer> [--again]  attach annotations to their installed edition\n'
        'Formats: ${_formats.map((f) => '$f (${importFormats[f]})').join(', ')}.\n'
        'Without a format, each file shows its own. A table names its columns: ref, text, note, or\n'
        'languages such as la and de, which gives a text and its translations.\n'
        'Or it is a collation: a column for each witness with its sign above, and a row for each place.\n\n'
        '  --id --title --author --edition --attribution --source   what the text is\n'
        '  --language   such as la, grc, de; without it, a guess\n'
        '  --licence    such as CC-BY-4.0; without it, what the file says, or for your own use only\n'
        '  --manifest   a table with the column "file" and any of the above, for many files\n'
        '  --base       the witness whose words the text of a collation has; without it, the first\n'
        '  --prefix     what the ids begin with that are made from file names\n'
        '  --graph      also write native corpus graph sections for TEI, ALTO, and PAGE XML\n'
        '  --again      also files that have not changed since the last time\n'
        '  --entities   a character table, --codes: your own TUSTEP codes and tags\n'
        '  --footnotes  the file with the footnotes of a TUSTEP text\n\n'
        'A file that fails does not stop the others.',
  ),
  'import-overlay': (
    'Compiles external Text-Fabric (.tf) feature modules into a stand-off .folio-layer overlay',
    'folio import-overlay <base-text> <file.tf, folder or zip>… [options]\n\n'
        'Builds a stand-off .folio-layer overlay anchored to an installed base text (with its own\n'
        'licence and attribution) and attaches it, or writes it to --out=<file.folio-layer>.\n\n'
        '  --id --title --language --licence --attribution --source   overlay metadata\n'
        '  --out        write the built .folio-layer file instead of attaching it to the library\n'
        '  --again      replace an existing overlay with the same id (or overwrite --out)',
  ),
  'historical-ocr': (
    'Exports historical scans or saved OCR to ALTO, TEI and a diplomatic pack',
    historicalBatchHelp,
  ),
  'witness-ocr': (
    'Run a pinned OCR job with a configured worker and save its importable result',
    'folio witness-ocr <plan.witness-ocr.json> --out=<result.witness-ocr.json>\n'
        'Set FOLIO_WITNESS_OCR_WORKER to the worker or remote relay executable.',
  ),
  'transcribe': (
    'Diplomatically transcribes manuscript scans or IIIF manifests with CrispEmbed HTR or two-pass LLM OCR',
    'folio transcribe <image, folder or iiif-manifest>… --id=<id> [--segmenter=<GGUF>] --recognizer=<GGUF or alias>\n\n'
        'Produces a strictly diplomatic pack (never normalises the transcribed text) with per-line\n'
        'coordinates, confidence and doubt annotations. Completed folios are cached so interrupted\n'
        'runs resume where they stopped. Recognizer engine (Kraken PP-OCRv6, Eynollah, medieval\n'
        'TrOCR, or Qwen3.5 Medusa0.2Line) is detected automatically from GGUF metadata.\n\n'
        'Two-pass LLM OCR:\n'
        '  folio transcribe <images> --id=<id> --engine=llm --service=<service> [--ocr-model=…] [--review-model=…]\n'
        '  Uses a configured OpenAI-compatible service (for example OpenRouter) for Qwen3-VL page OCR\n'
        '  followed by DeepSeek V4.1 Flash page-grounded LLM review. No human review step.\n\n'
        '  --id         pack id for the transcribed manuscript (required)\n'
        '  --segmenter  Kraken BLLA or Eynollah text line GGUF path (or \$FOLIO_HTR_SEGMENTER)\n'
        '  --layout-model  Heron GGUF path for full-page region annotations (no --segmenter)\n'
        '  --recognizer GGUF path or cached Lector alias (or \$FOLIO_HTR_RECOGNIZER)\n'
        '               lector-2b-v1 or lector-4b-v2 with -f16, -q8_0 or -q4_k\n'
        '               Full-page models can omit --segmenter. Lector uses a fixed prompt.\n'
        '  --download-recognizer  allow a missing Lector GGUF to download (1.45–9.09 GB)\n'
        '  --engine     auto (default), ppocrv6, greek_compact, trocr, qwen35, qwen2vl, tesseract, eynollah,\n'
        '               lector2b, lector4b, paddleocr-vl, minicpm, or llm (two-pass Qwen3-VL OCR + DeepSeek review)\n'
        '  --service    configured service to use with --engine=llm (default: service)\n'
        '  --ocr-model  OCR model for --engine=llm (qwen/qwen3-vl-235b-a22b-instruct)\n'
        '  --review-model review model for --engine=llm (deepseek/deepseek-v4.1-flash-1214)\n'
        '  --prompt     custom prompt for qwen35 VLM recognizers\n'
        '  --library    CrispEmbed shared library path (or \$CRISPEMBED_LIBRARY)\n'
        '  --folios     folio range to select, e.g. 1r-10v,12r; a number is a position\n'
        '               if no folio has it as its name\n'
        '  --crop       band (default), polygon-mask, or baseline (straightened as Kraken does)\n'
        '  --doubt      confidence threshold below which lines are marked doubtful (0.75)\n'
        '  --redo       nothing (default), doubtful (re-recognize doubtful lines only), or all\n'
        '  --threads    CPU threads for native inference (4)\n'
        '  --title --author --edition --attribution --source --language --licence\n'
        '  --again      alias for --redo=all\n'
        '  --json       machine-readable summary',
  ),
  'export': (
    'Writes a text into a file, also with translations beside it',
    'folio export <text> [--format=…] [--with=…] [--view=…] [--by=…] [--below=…] [--marks=yes] [--case-endings=no] [--ref=…] [--out=…]\n'
        'folio export <text> --with=<translation> --into=<document.docx> --out=<new.docx>\n\n'
        'Formats: ${exportFormats.entries.map((e) => '${e.key} (${e.value.$1})').join(', ')}.\n'
        '  --with   ids of the texts beside it, with commas, such as a translation\n'
        '  --view   columns: side by side; lines: line by line; words: word by word\n'
        '  --by     passages, or sentences that belong together. Lines are sentences unless you\n'
        '           say otherwise. This works with one text beside it.\n'
        '  --below  word by word, a translation has the words of its original below, if that is\n'
        '           beside it: which lines follow, of ${OriginalLine.values.map((l) => l.name).join(', ')},\n'
        '           with commas. Without it all, or none\n'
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

const _expandModelHelp =
    'Model-backed expansion (separate provenance-tagged linked pack; leaves diplomatic base unchanged):\n'
    'folio expand <id> --model=<service-or-provider/model> [--mode=expand|normalize] [--id=<out>]\n'
    'folio expand <id> --recognizer=<tridis_v2.gguf> [--id=<out>]\n'
    '  --model      BYOK service name or provider/model (e.g. openai/gpt-4o, ollama/qwen3)\n'
    '  --recognizer local semi-diplomatic HTR GGUF (e.g. tridis_v2 TrOCR)\n'
    '  --engine     auto (default), ppocrv6, greek_compact, trocr, or qwen35 (with --recognizer)\n'
    '  --mode       expand (default) or normalize\n'
    '  --id         output pack id (default <id>-expanded or <id>-normalized)\n'
    '  --folios     folios to expand now, e.g. 1r-5v,12r; the others stay as they are\n'
    '  --redo       nothing (default), doubtful, or all';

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
    if (name == 'expand') ...['', _expandModelHelp],
  ].join('\n');
}

Future<int> _run(Library library, Command command, List<String> arguments) async {
  final parser = ArgParser()..addFlag('json', negatable: false);
  for (final p in command.params) {
    // As in `folio export`, whose options have hyphens.
    parser.addOption(p.name, aliases: [if (p.name.contains('_')) p.name.replaceAll('_', '-')]);
  }
  // A query may start with a minus sign. After `--` nothing is an option.
  final parsed = parser.parse(arguments);
  final positional = parsed.rest.toList();
  final values = <String, Object?>{};
  // A query, a reference or the words to work on may stand without their name
  // even where they can be left out.
  final free = command.params
      .where(
        (p) =>
            !p.required &&
            (const {'query', 'ref', 'words'}.contains(p.name) ||
                (command.name == 'eval-reuse' && p.name == 'text')),
      )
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
  studyRuntimeProbe ??= (
    environment: () => BenchmarkEnvironment(
      surface: 'cli',
      platform: Platform.operatingSystem,
      cpuCount: Platform.numberOfProcessors,
      notes: 'Dart ${Platform.version.split(' ').first}',
    ),
    peakRssBytes: () => ProcessInfo.maxRss,
  );
  for (final p in command.params) {
    if (!parsed.wasParsed(p.name)) continue;
    final value = parsed.option(p.name)!;
    if (command.name == 'study-benchmark' && p.name == 'manifest' && value.startsWith('@')) {
      values['manifest_path'] = value.substring(1);
    }
    if (command.name == 'study-diff' &&
        (p.name == 'baseline' || p.name == 'candidate') &&
        value.startsWith('@')) {
      values['${p.name}_label'] ??= value.substring(1);
    }
    values[p.name] = p.table && value.startsWith('@')
        ? readText(value, _bytes(value.substring(1)))
        : value;
  }
  final result = await command(library, values);
  stdout.writeln(
    parsed.flag('json') ? const JsonEncoder.withIndent('  ').convert(result) : command.show(result),
  );
  if ((command.name == 'study-benchmark' || command.name == 'eval-ud') &&
      result['format'] == 'verify' &&
      result['summary'] is Map) {
    return (result['summary'] as Map)['all_passed'] == true ? 0 : 2;
  }
  if (command.name == 'study-diff' && result['format'] == 'verify') {
    return (result['summary'] as Map)['has_regressions'] == true ? 2 : 0;
  }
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

/// The new version of a text with the readings that the reader added to the one that is here.
Future<Uint8List> _withOwnReadings(FolderLibrary library, Uint8List bytes) async {
  final pack = Pack.open(bytes);
  if (!library.packs.any((p) => p.id == pack.info.id)) return bytes;
  final own = keepOwnReadings(await library.openTransient(pack.info.id), pack);
  if (own == null) return bytes;
  if (own.lost > 0) {
    stderr.writeln(
      '${pack.info.id}: ${own.lost} of the readings you added are gone, since their passages are different now',
    );
  }
  return own.bytes;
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
    stdout.writeln('\nCompact lexical dictionaries (offline; separate notices):');
    for (final asset in reviewedCompactLexicalAssets) {
      final size = asset.files.values.fold<int>(0, (n, f) => n + f.bytes);
      stdout.writeln('${asset.id} (${(size / 1000000).toStringAsFixed(1)} MB, ${asset.licence})');
    }
    stdout.writeln('\nLocal models:');
    for (final m in allModels) {
      stdout.writeln('${m.id.padRight(20)}${m.title} (${m.megabytes} MB, ${m.licence})');
    }
    return 0;
  }
  cancel.throwIfCancelled();
  if (ids.contains('--books')) {
    ids = await _withBooks(library, ids);
    if (ids.isEmpty) stdout.writeln('All these books are here already');
  }
  final entries = [
    for (final id in ids)
      if (!allModels.any((m) => m.id == id) && !reviewedCompactLexicalAssets.any((a) => a.id == id))
        await findEntry(id) ??
            (throw UserError('Nothing called "$id" to download. Try: folio get, folio works $id')),
  ];
  final ownedClient = client == null;
  final httpClient = client ?? http.Client();
  final stopClient = ownedClient ? cancel.onCancel(httpClient.close) : null;
  try {
    for (final entry in entries) {
      final (:bytes, :warnings) = await download(entry, httpClient, cancel: cancel);
      _store(library, await _withOwnReadings(library, bytes), warnings);
    }
    for (final asset in reviewedCompactLexicalAssets.where((a) => ids.contains(a.id))) {
      var told = -1;
      await installCompactFolder(
        library.folder,
        asset,
        httpClient,
        cancel: cancel,
        onProgress: (done, total) {
          final tenth = (done * 10 / total).floor();
          if (tenth > told) stderr.writeln('${asset.id}: ${(told = tenth) * 10} %');
        },
      );
      stdout.writeln('${asset.id}: ready');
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

/// For each of [ids] all books of its edition that are not here yet.
Future<List<String>> _withBooks(Library library, List<String> ids) async {
  if (ids.length == 1) throw UserError('Of which book? ${_help('get')}');
  final corpus = corpusOf(await corpusTexts(collections));
  final here = {for (final p in library.packs) p.id};
  final all = <String>{};
  for (final id in ids.where((id) => id != '--books')) {
    final text = await findEntry(id);
    final books = text == null
        ? const <CorpusText>[]
        : corpus.workOf(factsOf(text.info()))?.booksWith(id) ?? const <CorpusText>[];
    if (books.isEmpty) throw UserError('"$id" is not one of several books. Try: folio get $id');
    all.addAll([
      for (final b in books)
        if (!here.contains(b.id)) b.id,
    ]);
  }
  return all.toList();
}

Future<int> _import(
  FolderLibrary library,
  List<String> arguments, {
  required CancellationToken cancel,
}) async {
  cancel.throwIfCancelled();
  final parser = ArgParser()
    ..addFlag('again', negatable: false)
    ..addFlag('graph', negatable: false);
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

  if (format == 'auto' && rest.length == 1 && rest.single.toLowerCase().endsWith('.folio-layer')) {
    final bytes = await File(rest.single).readAsBytes();
    cancel.throwIfCancelled();
    final layer = await attachGraphOverlay(library, bytes, replace: parsed.flag('again'));
    stdout.writeln('${layer.baseId} · ${layer.info.id} · ${layer.info.licence.id}');
    return 0;
  }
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
    preserveGraph: parsed.flag('graph'),
  );
  final found = [for (final path in rest) ..._filesIn(path)];
  // Some works are spread over several files, one of which describes them.
  String whole(String path) => File(path).absolute.path;
  UserFile read(String path) => (name: whole(path), bytes: Uint8List.fromList(_bytes(path)));
  final together = <String, List<String>>{}, parts = <String>{};
  for (final (path, _) in found) {
    if (!RegExp(r'(\.(ifo|conf)|(^|[/\\])otype\.tf)$', caseSensitive: false).hasMatch(path)) {
      continue;
    }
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
      final lowerName = name.toLowerCase();
      final isTfDir = lowerName == 'otype.tf' || lowerName.endsWith('/otype.tf');
      files = own == null
          ? unzipped([(name: name, bytes: read(path).bytes)]).toList()
          : [
              for (final f in unzipped([read(path), ...own.map(read)]))
                (name: isTfDir ? f.name : name, bytes: f.bytes),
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

Future<int> _importOverlay(
  FolderLibrary library,
  List<String> arguments, {
  required CancellationToken cancel,
}) async {
  cancel.throwIfCancelled();
  final parser = ArgParser()
    ..addFlag('again', negatable: false)
    ..addOption('out');
  for (final o in const ['id', 'title', 'language', 'licence', 'attribution', 'source']) {
    parser.addOption(o);
  }
  final parsed = parser.parse(arguments);
  if (parsed.rest.length < 2) throw UserError(_help('import-overlay'));
  final baseId = parsed.rest.first;
  final inputs = parsed.rest.skip(1).toList();
  final basePack = await library.open(baseId);
  cancel.throwIfCancelled();
  final baseSha = sha256.convert(basePack.bytes).toString();

  final firstInput = inputs.first;
  final defaultStem = firstInput
      .replaceFirst(RegExp(r'[/\\]+$'), '')
      .split(RegExp(r'[/\\]'))
      .last
      .replaceFirst(RegExp(r'\.(zip|tf)$', caseSensitive: false), '');
  final id = parsed.option('id') ?? idFrom(defaultStem);
  if (!RegExp(r'^[a-z0-9][a-z0-9._-]*$').hasMatch(id)) {
    throw UserError('"$id" is not an id: use a-z, 0-9, "-", "_" and "."');
  }
  final givenLicence = parsed.option('licence');
  final licence = givenLicence != null
      ? licenceIn(givenLicence) ?? Licence.parse(givenLicence)
      : Licence.parse('LicenseRef-Unknown');
  final overlayInfo = PackInfo(
    id: id,
    title: parsed.option('title') ?? (defaultStem.isEmpty ? id : defaultStem),
    language: parsed.option('language') ?? basePack.info.language,
    licence: licence,
    attribution: parsed.option('attribution') ?? (defaultStem.isEmpty ? id : defaultStem),
    source: parsed.option('source') ?? firstInput,
  );

  final ({Uint8List bytes, GraphOverlay overlay, List<String> warnings}) built;
  if (inputs.length == 1 && inputs.single.toLowerCase().endsWith('.zip')) {
    built = importTextFabricOverlayZip(
      _bytes(inputs.single),
      basePack: basePack,
      overlayInfo: overlayInfo,
      baseSha256: baseSha,
    );
  } else {
    final tfFiles = <String, String>{};
    for (final path in inputs) {
      for (final (full, _) in _filesIn(path)) {
        final base = full.split(RegExp(r'[/\\]')).last;
        if (!base.toLowerCase().endsWith('.tf') || base.startsWith('.')) continue;
        tfFiles[base] = readText(full, _bytes(full));
      }
    }
    if (tfFiles.isEmpty) {
      throw UserError('No .tf feature files found in ${inputs.join(', ')}');
    }
    built = importTextFabricOverlay(
      tfFiles,
      basePack: basePack,
      overlayInfo: overlayInfo,
      baseSha256: baseSha,
    );
  }

  for (final w in built.warnings) {
    stderr.writeln('  $w');
  }
  if (parsed.option('out') case final out?) {
    final target = File(out);
    if (target.existsSync() && !parsed.flag('again')) {
      throw UserError('${target.path} is there already. Pass --again to overwrite');
    }
    await target.writeAsBytes(built.bytes);
    stdout.writeln(target.path);
    return 0;
  }
  final layer = await attachGraphOverlay(
    library,
    built.bytes,
    expectedText: basePack.info.id,
    replace: parsed.flag('again'),
  );
  stdout.writeln('${layer.baseId} · ${layer.info.id} · ${layer.info.licence.id}');
  return 0;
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
    ..addMultiOption('below', allowed: ['none', for (final l in OriginalLine.values) l.name])
    ..addOption('marks', allowed: const ['yes', 'no'], defaultsTo: 'no')
    ..addOption('edition', allowed: const ['yes', 'no'], defaultsTo: 'no')
    ..addOption(
      'case-endings',
      aliases: const ['case_endings'],
      allowed: const ['yes', 'no'],
      defaultsTo: 'yes',
    )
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
  final edition = parsed.option('edition') == 'yes';
  if (edition && !pack.layerNames.contains(editionLayer)) {
    throw UserError('No edition layer in this text. Try: folio expand ${pack.info.id}');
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
    edition: edition,
    original: parsed.wasParsed('below')
        ? {
            for (final l in OriginalLine.values)
              if (parsed.multiOption('below').contains(l.name)) l,
          }
        : const {...OriginalLine.values},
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

HtrRecognizerKind _parseRecognizerKind(String raw) => switch (raw.toLowerCase()) {
  'auto' || '' => HtrRecognizerKind.auto,
  'ppocrv6' || 'kraken' => HtrRecognizerKind.ppocrv6,
  'greek_compact' => HtrRecognizerKind.greekCompact,
  'trocr' || 'math_ocr' => HtrRecognizerKind.trocr,
  'qwen35' || 'qwen35_ocr' || 'medusa' => HtrRecognizerKind.qwen35,
  'minicpm' || 'minicpm-ocr' || 'minicpm_ocr' => HtrRecognizerKind.minicpm,
  'paddleocr-vl' ||
  'paddleocr-vl-1.8' ||
  'qwen2vl' ||
  'qari' ||
  'qari-ocr' => HtrRecognizerKind.qwen2vl,
  'eynollah' || 'eynollah_ocr' => HtrRecognizerKind.eynollah,
  'tesseract' || 'fraktur' || 'frk' => HtrRecognizerKind.tesseract,
  'lighton4b' || 'lector4b' || 'lector-4b-v2' => HtrRecognizerKind.lighton4b,
  'lector2b' || 'lector-2b-v1' => HtrRecognizerKind.lector2b,
  _ => throw UserError(
    'Unknown --engine="$raw" (use auto, ppocrv6, greek_compact, trocr, qwen35, qwen2vl, paddleocr-vl, minicpm, tesseract, eynollah, lighton4b, or lector2b)',
  ),
};

Future<int> _transcribe(
  FolderLibrary library,
  List<String> arguments, {
  required CancellationToken cancel,
  http.Client? client,
  HtrEngine? engineOverride,
}) async {
  final parser = ArgParser()
    ..addFlag('again', negatable: false)
    ..addFlag('download-recognizer', negatable: false)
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
    'layout-model',
    'recognizer',
    'engine',
    'service',
    'ocr-model',
    'review-model',
    'prompt',
    'library',
    'folios',
    'crop',
    'doubt',
    'redo',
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
    'baseline' => HtrCropMode.baseline,
    _ => throw UserError('Unknown --crop="$cropArg" (use band, polygon-mask or baseline)'),
  };
  final redoArg = (parsed.option('redo') ?? (parsed.flag('again') ? 'all' : 'nothing'))
      .toLowerCase();
  final redoMode = switch (redoArg) {
    'nothing' => HtrRedoMode.nothing,
    'doubtful' => HtrRedoMode.doubtful,
    'all' => HtrRedoMode.all,
    _ => throw UserError('Unknown --redo="$redoArg" (use nothing, doubtful, or all)'),
  };
  final engineArg = (parsed.option('engine') ?? 'auto').trim().toLowerCase();
  final llmEngine = const {'llm', 'llm-2pass', 'two-pass', 'qwen-deepseek'}.contains(engineArg);
  final recognizerKind = llmEngine ? HtrRecognizerKind.auto : _parseRecognizerKind(engineArg);
  final recognizerPrompt = parsed.option('prompt') ?? '';
  final layout = parsed.option('layout-model')?.trim() ?? '';
  if (layout.isNotEmpty && (llmEngine || redoMode == HtrRedoMode.doubtful)) {
    throw UserError('--layout-model requires full-page native recognition.');
  }

  final resolved = await resolveFolioSources(
    parsed.rest,
    folioRange: parsed.option('folios'),
    maxImageWidth: maxWidth,
    client: client,
  );
  final manifest = resolved.manifest;
  if (resolved.withoutImage.isNotEmpty) {
    stderr.writeln('Left out, without an image: ${resolved.withoutImage.join(', ')}');
  }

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
  } else if (llmEngine) {
    final serviceName = (parsed.option('service') ?? 'service').trim();
    if (serviceName.isEmpty) throw UserError('Give --service=<name> for --engine=llm');
    final service = library.serviceNamed(serviceName);
    if (service == null) {
      throw UserError(
        'No service "$serviceName". Try: folio services add openrouter --provider=openrouter --model=...',
      );
    }
    if (!service.supportsLlmOcr) {
      throw UserError(
        'Service "$serviceName" must use an OpenAI-compatible provider such as OpenRouter for --engine=llm',
      );
    }
    engine = LlmHtrEngine(
      service: service,
      ocrModel: parsed.option('ocr-model')?.trim().isNotEmpty == true
          ? parsed.option('ocr-model')!.trim()
          : defaultLlmOcrModel,
      reviewModel: parsed.option('review-model')?.trim().isNotEmpty == true
          ? parsed.option('review-model')!.trim()
          : defaultLlmReviewModel,
      language: info.language,
      title: info.title,
      context: id,
      httpClient: client,
      onProgress: (pass, stage) => stderr.writeln('  LLM OCR pass $pass/3: $stage'),
    );
    ownedEngine = false;
  } else {
    final seg = parsed.option('segmenter') ?? Platform.environment['FOLIO_HTR_SEGMENTER'] ?? '';
    final rec = parsed.option('recognizer') ?? Platform.environment['FOLIO_HTR_RECOGNIZER'] ?? '';
    if (rec.isEmpty) {
      throw UserError('Give --recognizer=<model.gguf> or set FOLIO_HTR_RECOGNIZER');
    }
    final path = await resolveRecognizerFile(
      rec,
      libraryPath: parsed.option('library'),
      download: parsed.flag('download-recognizer'),
      kind: recognizerKind,
      prompt: recognizerPrompt,
    );
    final kind = NativeHtrEngine.resolveKind(recognizerKind, path);
    if (seg.isEmpty && !kind.isFullPageVlm && redoMode != HtrRedoMode.doubtful) {
      throw UserError(
        'Give --segmenter=<blla or eynollah textline GGUF> or set FOLIO_HTR_SEGMENTER',
      );
    }
    engine = openNativeHtrEngine(
      libraryPath: parsed.option('library'),
      segmenterModel: seg,
      layoutModel: layout,
      recognizerModel: path,
      recognizerKind: kind,
      recognizerPrompt: recognizerPrompt,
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
      redo: redoMode,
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
        '${summary.linesRedone > 0 ? ', ${summary.linesRedone} redone' : ''}'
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

Future<int> _expand(
  FolderLibrary library,
  List<String> arguments, {
  required CancellationToken cancel,
  http.Client? client,
  ExpansionBackend? backendOverride,
}) async {
  final parser = ArgParser()..addFlag('json', negatable: false);
  for (final o in [
    'id',
    'model',
    'recognizer',
    'engine',
    'prompt',
    'mode',
    'folios',
    'redo',
    'crop',
    'library',
    'threads',
  ]) {
    parser.addOption(o);
  }
  final parsed = parser.parse(arguments);
  if (parsed.rest.length != 1) throw UserError(_help('expand'));
  final sourceId = parsed.rest.single;

  final outId = parsed.option('id')?.trim();
  if (outId != null && outId.isNotEmpty) {
    if (!RegExp(r'^[a-z0-9][a-z0-9._-]*$').hasMatch(outId) || outId.contains('..')) {
      throw UserError('"$outId" is not an id: use a-z, 0-9, "-", "_" and "."');
    }
  }

  final modeArg = (parsed.option('mode') ?? 'expand').toLowerCase();
  final mode = switch (modeArg) {
    'expand' => ExpansionMode.expand,
    'normalize' || 'normalise' => ExpansionMode.normalize,
    _ => throw UserError('Unknown --mode="$modeArg" (use expand or normalize)'),
  };
  final redoArg = (parsed.option('redo') ?? 'nothing').toLowerCase();
  final redo = switch (redoArg) {
    'nothing' => ExpandRedoMode.nothing,
    'doubtful' => ExpandRedoMode.doubtful,
    'all' => ExpandRedoMode.all,
    _ => throw UserError('Unknown --redo="$redoArg" (use nothing, doubtful, or all)'),
  };
  final cropArg = (parsed.option('crop') ?? 'band').toLowerCase();
  final cropMode = switch (cropArg) {
    'band' => HtrCropMode.band,
    'polygon-mask' || 'polygon' => HtrCropMode.polygonMask,
    'baseline' => HtrCropMode.baseline,
    _ => throw UserError('Unknown --crop="$cropArg" (use band, polygon-mask or baseline)'),
  };
  final threads = int.tryParse(parsed.option('threads') ?? '4') ?? 4;

  final ExpansionBackend backend;
  Closeable? ownedResource;
  if (backendOverride != null) {
    backend = backendOverride;
  } else if (parsed.option('recognizer') case final rec? when rec.isNotEmpty) {
    final engine = openNativeHtrEngine(
      libraryPath: parsed.option('library'),
      recognizerModel: rec,
      recognizerKind: _parseRecognizerKind(parsed.option('engine') ?? 'auto'),
      recognizerPrompt: parsed.option('prompt') ?? '',
      threads: threads,
    );
    ownedResource = engine;
    backend = HtrExpansionBackend(engine, cropMode: cropMode, httpClient: client);
  } else if (parsed.option('model') case final modelName? when modelName.isNotEmpty) {
    final service = library.serviceNamed(modelName);
    if (service == null) {
      throw UserError('Unknown service "$modelName". Try: folio services');
    }
    backend = ServiceExpansionBackend(service, client: client);
  } else {
    throw UserError('Give --model=<service-or-provider/model> or --recognizer=<model.gguf>');
  }

  try {
    final summary = await expandManuscript(
      library,
      sourceId: sourceId,
      backend: backend,
      outputId: (outId != null && outId.isNotEmpty) ? outId : null,
      mode: mode,
      redo: redo,
      folioFilter: parsed.option('folios'),
      cancel: cancel,
      onProgress: (done, total) {
        stderr.writeln('[$done/$total] expanded');
      },
    );
    if (parsed.flag('json')) {
      stdout.writeln(const JsonEncoder.withIndent('  ').convert(summary.toJson()));
    } else {
      stdout.writeln(
        '${summary.outputId} (from ${summary.sourceId}, ${summary.mode.name}): '
        '${summary.passagesTotal} lines '
        '(${summary.passagesExpanded} new, ${summary.passagesCached} cached), '
        '${summary.words} words'
        '${summary.doubtfulPassages > 0 ? ', ${summary.doubtfulPassages} doubtful' : ''}',
      );
    }
    return 0;
  } finally {
    await ownedResource?.close();
  }
}

List<String> _splitCommandLine(String cmd) {
  final parts = <String>[];
  final buf = StringBuffer();
  String? quote;
  for (var i = 0; i < cmd.length; i++) {
    final ch = cmd[i];
    if (quote != null) {
      if (ch == quote) {
        quote = null;
      } else {
        buf.write(ch);
      }
    } else if (ch == '"' || ch == "'") {
      quote = ch;
    } else if (ch.trim().isEmpty) {
      if (buf.isNotEmpty) {
        parts.add(buf.toString());
        buf.clear();
      }
    } else {
      buf.write(ch);
    }
  }
  if (buf.isNotEmpty) parts.add(buf.toString());
  return parts;
}

Future<int> _tagExternal(FolderLibrary library, List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('backend')
    ..addOption('cmd')
    ..addOption('model')
    ..addFlag('as-overlay', negatable: false)
    ..addOption('overlay-id')
    ..addOption('licence')
    ..addFlag('json', negatable: false);
  final parsed = parser.parse(arguments);
  if (parsed.rest.length != 1) throw UserError(_help('tag-external'));
  final id = parsed.rest.single;
  final backend = parsed.option('backend')?.trim().toLowerCase();
  final cmd = parsed.option('cmd')?.trim();
  final model = parsed.option('model')?.trim();
  final overlayIdOpt = parsed.option('overlay-id')?.trim();
  final asOverlay = parsed.flag('as-overlay') || (overlayIdOpt != null && overlayIdOpt.isNotEmpty);
  final licenceOpt = parsed.option('licence')?.trim();

  late final String executable;
  late final List<String> args;
  late final String label;

  if (cmd != null && cmd.isNotEmpty) {
    final split = _splitCommandLine(cmd);
    if (split.isEmpty) throw UserError('Give a non-empty --cmd executable.');
    executable = split.first;
    args = [...split.skip(1), if (model != null && model.isNotEmpty) model];
    label = backend != null && backend.isNotEmpty ? backend : executable;
  } else if (backend != null && externalNlpPresets.containsKey(backend)) {
    final preset = externalNlpPresets[backend]!;
    executable = preset.first;
    args = [...preset.skip(1), if (model != null && model.isNotEmpty) model];
    label = backend;
  } else {
    throw UserError(
      'Give --backend=${externalNlpPresets.keys.join('|')} or --cmd="<executable> [args…]".',
    );
  }

  final pack = await library.open(id);
  if (asOverlay) {
    final safeBackend = label.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '-');
    final overlayId = (overlayIdOpt != null && overlayIdOpt.isNotEmpty)
        ? overlayIdOpt
        : '$id-$safeBackend';
    final Licence? parsedLicence;
    if (licenceOpt != null && licenceOpt.isNotEmpty) {
      try {
        parsedLicence = Licence.parse(licenceOpt);
      } on FormatException catch (e) {
        throw UserError('Invalid --licence "$licenceOpt": ${e.message}');
      }
    } else {
      parsedLicence = null;
    }
    final result = await runExternalConlluOverlay(
      pack,
      executable: executable,
      arguments: args,
      overlayId: overlayId,
      backendLabel: label,
      licence: parsedLicence,
    );
    await library.saveOverlay(id, result.overlayBytes);
    final agr = result.agreement;
    if (parsed.flag('json')) {
      stdout.writeln(
        const JsonEncoder.withIndent('  ').convert({
          'text': id,
          'overlay_id': result.overlayId,
          'backend': result.backend,
          'tokens': result.tokenCount,
          'bytes': result.overlayBytes.length,
          if (agr != null) 'agreement': agr.toJson(),
        }),
      );
    } else {
      final agrSummary = agr == null
          ? ''
          : ' (UPOS ${agr.uposAgreement.toStringAsFixed(1)}%, '
                'lemma ${agr.lemmaAgreement.toStringAsFixed(1)}%, '
                'UAS ${agr.uas.toStringAsFixed(1)}%, LAS ${agr.las.toStringAsFixed(1)}%)';
      stdout.writeln(
        'Saved stand-off NLP overlay "${result.overlayId}" for $id '
        '(${result.tokenCount} tokens, ${result.overlayBytes.length} bytes) via '
        '${result.backend} without modifying base pack$agrSummary.',
      );
    }
    return 0;
  }

  final result = await runExternalConlluNlp(
    pack,
    executable: executable,
    arguments: args,
    backendLabel: label,
  );
  await library.store(result.pack.build());

  if (parsed.flag('json')) {
    stdout.writeln(
      const JsonEncoder.withIndent(
        '  ',
      ).convert({'text': id, 'backend': result.backend, 'tokens': result.tokenCount}),
    );
  } else {
    stdout.writeln(
      'Tagged $id (${result.tokenCount} tokens) via ${result.backend} and saved pack.',
    );
  }
  return 0;
}

Future<int> _runScript(Library library, List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('expr', abbr: 'e')
    ..addFlag('json', negatable: false);
  final parsed = parser.parse(arguments);
  final expr = parsed.option('expr');
  final String source;
  if (expr != null) {
    source = expr;
  } else if (parsed.rest.length == 1) {
    final target = parsed.rest.single;
    source = target == '-'
        ? await stdin.transform(utf8.decoder).join()
        : await File(target).readAsString();
  } else {
    throw UserError(_help('run'));
  }

  final session = FolioScriptSession(library);
  final results = await session.run(source);
  final asJson = parsed.flag('json');
  if (asJson) {
    stdout.writeln(
      const JsonEncoder.withIndent('  ').convert([for (final r in results) r.toJson()]),
    );
  } else {
    for (final r in results) {
      if (!r.ok) {
        stderr.writeln('Error (${r.commandName}): ${r.error}');
        return 2;
      }
      if (r.text.isNotEmpty) stdout.writeln(r.text);
    }
  }
  return results.any((r) => !r.ok) ? 2 : 0;
}

Future<int> _runShell(Library library, List<String> arguments) async {
  if (arguments.isNotEmpty) throw UserError(_help('shell'));
  final session = FolioScriptSession(library);
  final interactive = stdin.hasTerminal;
  if (interactive) {
    stdout.writeln('CrispFolio Workbench Shell — type "help", "texts", "vars", or "exit".');
    stdout.write('folio> ');
  }
  await for (final line in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    final trimmed = line.trim();
    if (trimmed == 'exit' || trimmed == 'quit') break;
    if (trimmed.isNotEmpty) {
      final results = await session.run(trimmed);
      for (final r in results) {
        if (!r.ok) {
          stderr.writeln('Error: ${r.error}');
        } else if (r.text.isNotEmpty) {
          stdout.writeln(r.text);
        }
      }
    }
    if (interactive) stdout.write('folio> ');
  }
  return 0;
}

Future<int> _serveData(Library library, List<String> arguments, {CancellationToken? cancel}) async {
  final parser = ArgParser()
    ..addOption('port', defaultsTo: '7420')
    ..addOption('token');
  final parsed = parser.parse(arguments);
  if (parsed.rest.isNotEmpty) throw UserError(_help('serve-data'));
  final port = int.tryParse(parsed.option('port') ?? '7420');
  if (port == null || port < 0 || port > 65535) {
    throw UserError('Port must be an integer between 0 and 65535');
  }
  final token = parsed.option('token') ?? Platform.environment['FOLIO_DATA_TOKEN'];
  final server = await FolioDataServer.start(library, port: port, token: token);
  stdout.writeln(
    'CrispFolio local data bridge listening on ${server.baseUrl} (127.0.0.1 loopback only)',
  );
  stdout.writeln('  R client:      ${server.baseUrl}/client.R');
  stdout.writeln('  Python client: ${server.baseUrl}/client.py');
  final done = Completer<void>();
  cancel?.onCancel(() {
    if (!done.isCompleted) done.complete();
  });
  try {
    await done.future;
  } finally {
    await server.close(force: true);
  }
  return 0;
}
