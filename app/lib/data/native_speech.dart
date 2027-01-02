import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef SpeechCommand = Future<bool> Function(String program, List<String> args, Directory folder);

/// Only packaged helpers, known installations or explicit absolute overrides.
/// Never search the current working directory or a book's folder.
Future<String?> _executable(String? override, List<String> candidates) async {
  for (final path in override == null ? candidates : [override]) {
    final file = File(path);
    if (!file.isAbsolute || (Platform.isWindows && !path.toLowerCase().endsWith('.exe'))) continue;
    final stat = await file.stat();
    if (stat.type == FileSystemEntityType.file && (Platform.isWindows || stat.mode & 0x49 != 0)) {
      return path;
    }
  }
  return null;
}

const _single = {'mms-grc', 'piper', 'arktts', 'pokka-tts', 'tiny-voca'};
const _paired = {'qwen3-tts', 'chatterbox', 'moss-tts', 'moss-tts-local'};

/// An installed CLI may have been compiled with just a subset of engines.
Set<String> speechBackends(String listing) {
  final data = jsonDecode(listing);
  if (data case {'backends': final List<dynamic> entries}) {
    return {
      for (final entry in entries)
        if (entry case {'name': final String name})
          if (_single.contains(name) || _paired.contains(name)) name,
    };
  }
  return {};
}

class NativeSpeech {
  NativeSpeech(this.helper, this.player, {this.run, this.greekHelper});

  final String? greekHelper;
  final String helper;
  final String player;
  final SpeechCommand? run;
  Process? _process;
  bool _cancelled = false;

  static Future<NativeSpeech?> discover({Map<String, String>? environment}) async {
    if (const bool.fromEnvironment('FOLIO_STORE_BUILD') ||
        !(Platform.isLinux || Platform.isMacOS || Platform.isWindows)) {
      return null;
    }
    final env = environment ?? Platform.environment;
    final app = File(Platform.resolvedExecutable).uri;
    final name = Platform.isWindows ? 'crispasr.exe' : 'crispasr';
    final helper = await _executable(env['CRISPASR_EXECUTABLE'], [
      if (Platform.isMacOS) ...[
        app.resolve('../Helpers/crispasr').toFilePath(),
        app.resolve('../Helpers/crispasr/bin/crispasr').toFilePath(),
      ],
      app.resolve('crispasr/bin/$name').toFilePath(),
      app.resolve('crispasr-tools/$name').toFilePath(),
      app.resolve(name).toFilePath(),
      if (Platform.isMacOS) '/opt/homebrew/bin/crispasr',
      if (!Platform.isWindows) ...['/usr/local/bin/crispasr', '/usr/bin/crispasr'],
    ]);
    if (helper == null) return null;
    final player = await _executable(env['CRISPFOLIO_AUDIO_PLAYER'], [
      if (Platform.isMacOS) '/usr/bin/afplay',
      if (Platform.isLinux) ...['/usr/bin/pw-play', '/usr/bin/paplay', '/usr/bin/aplay'],
      if (Platform.isWindows) ...[
        File(helper).uri.resolve('ffplay.exe').toFilePath(),
        app.resolve('ffplay.exe').toFilePath(),
      ],
    ]);
    if (player == null) return null;
    // Only the direct desktop package supplies this optional backend.
    // An explicitly selected CLI remains authoritative.
    final greekHelper = env.containsKey('CRISPASR_EXECUTABLE')
        ? null
        : await _executable(null, [
            if (Platform.isMacOS) app.resolve('../Helpers/crispasr-grc').toFilePath(),
            if (Platform.isLinux) app.resolve('crispasr-tools/crispasr-grc').toFilePath(),
          ]);
    return NativeSpeech(helper, player, greekHelper: greekHelper);
  }

  void cancel() {
    _cancelled = true;
    _process?.kill(ProcessSignal.sigkill);
  }

  Future<bool> _execute(
    String program,
    List<String> args,
    Directory? folder, {
    StringBuffer? listing,
  }) async {
    if (_cancelled) return false;
    final child = await Process.start(program, args, workingDirectory: folder?.path);
    _process = child;
    if (_cancelled) child.kill(ProcessSignal.sigkill);
    final timer = Timer(
      listing == null ? const Duration(minutes: 5) : const Duration(seconds: 8),
      cancel,
    );
    try {
      final result = await (
        child.exitCode,
        child.stdin.close(),
        listing == null
            ? child.stdout.drain<void>()
            : child.stdout.transform(utf8.decoder).forEach(listing.write),
        child.stderr.drain<void>(),
      ).wait;
      return !_cancelled && result.$1 == 0;
    } finally {
      timer.cancel();
      _process = null;
    }
  }

  Future<Set<String>> backends() async {
    final listing = StringBuffer();
    try {
      final ok = await _execute(helper, ['--list-backends-json'], null, listing: listing);
      return {if (ok) ...speechBackends(listing.toString()), if (greekHelper != null) 'mms-grc'};
    } catch (_) {
      return {};
    }
  }

  Future<bool> speak({
    required String backend,
    required String model,
    required String language,
    required String text,
    String? codec,
    String? speaker,
  }) async {
    if (_cancelled || text.trim().isEmpty || !File(model).isAbsolute) return false;
    if (codec == null ? !_single.contains(backend) : !_paired.contains(backend)) return false;
    if (codec != null && !File(codec).isAbsolute) return false;
    if (speaker != null && !RegExp(r'^[a-zA-Z0-9_][a-zA-Z0-9_-]*$').hasMatch(speaker)) return false;
    // CrispASR reads one UTF-8 argument per line from @file. Never put
    // passage text on the process command line, or let it add other flags.
    final greek = backend == 'mms-grc' ? greekHelper : null;
    if (backend == 'mms-grc' && (language != 'grc' || speaker != null)) return false;
    final args = greek != null
        ? [model, text]
        : [
            '--backend',
            backend,
            '-m',
            model,
            if (codec != null) ...['--codec-model', codec],
            '--language',
            language,
            if (speaker != null) ...['--voice', speaker],
            '--threads',
            '2',
            '--no-prints',
            '--tts-output',
            'speech.wav',
            '--tts',
            text,
          ];
    if (args.any((a) => a.isEmpty || a.contains(RegExp(r'[\r\n\x00\x1a]')))) return false;
    final folder = await Directory.systemTemp.createTemp('folio-speech-');
    try {
      final request = File.fromUri(folder.uri.resolve('speech.rsp'));
      await request.writeAsString('${args.join('\n')}\n');
      final SpeechCommand run = this.run ?? _execute;
      if (_cancelled || !await run(greek ?? helper, greek == null ? ['@speech.rsp'] : [], folder)) {
        return false;
      }
      await request.delete();
      final wav = File.fromUri(folder.uri.resolve('speech.wav'));
      if (_cancelled || !await wav.exists() || await wav.length() <= 44) return false;
      final header = await wav.openRead(0, 12).expand((chunk) => chunk).toList();
      if (String.fromCharCodes(header.take(4)) != 'RIFF' ||
          String.fromCharCodes(header.skip(8)) != 'WAVE' ||
          _cancelled) {
        return false;
      }
      final command = File(player).uri.pathSegments.last.toLowerCase();
      return await run(player, [
            if (command == 'ffplay.exe' || command == 'ffplay') ...['-nodisp', '-autoexit'],
            'speech.wav',
          ], folder) &&
          !_cancelled;
    } finally {
      await folder.delete(recursive: true);
    }
  }
}
