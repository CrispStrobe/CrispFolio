import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Optional system program on non-store Linux builds. No shell, voice downloads,
/// application-managed voice files, or text in the process argument list.
class LinuxLearningVoice {
  const LinuxLearningVoice({this.invoke = _systemSpeech});

  final Future<String?> Function(List<String> arguments, String? input) invoke;
  static const _store = bool.fromEnvironment('FOLIO_STORE_BUILD');
  static final _locale = RegExp(r'^[A-Za-z]{2,3}(?:-[a-zA-Z0-9]{1,8})*$');
  static final _controls = RegExp(r'[\x00-\x1f\x7f-\x9f]');
  static final _fields = RegExp(r'\s+');

  Future<List<(String, String)>> voices(String language) async {
    if (_store || !_locale.hasMatch(language)) return const [];
    final primary = language.toLowerCase().split('-').first;
    final accepted = {primary, if (primary == 'grc') 'el', if (primary == 'hbo') 'he'};
    final listing = await invoke(const ['--voices'], null);
    if (listing == null) return const [];
    final names = <String, String>{};
    for (final row in const LineSplitter().convert(listing)) {
      // eSpeak NG: priority, language, age/gender, name, file, alternatives.
      final parts = row.trim().split(_fields);
      if (parts.length < 5 || int.tryParse(parts[0]) == null) continue;
      final tag = parts[1];
      if (!_locale.hasMatch(tag) ||
          !accepted.contains(tag.toLowerCase().split('-').first) ||
          parts[4].toLowerCase().startsWith('mb/')) {
        continue;
      }
      names.putIfAbsent(tag, () => 'eSpeak NG · ${parts[3].replaceAll('_', ' ')} · $tag');
    }
    return [for (final tag in names.keys.toList()..sort()) (tag, names[tag]!)];
  }

  Future<bool> speak(String language, String voice, String word) async {
    if (_store || word.length > 512 || word.trim().isEmpty || _controls.hasMatch(word)) {
      return false;
    }
    // A previous listing can be stale. Use only a newly verified language tag.
    final selected = (await voices(language)).where((v) => v.$1 == voice).firstOrNull;
    if (selected == null) return false;
    return await invoke(['-b', '1', '-s', '140', '-v', selected.$1, '--stdin'], word) != null;
  }

  static Future<String?> _systemSpeech(List<String> arguments, String? input) async {
    if (_store || !Platform.isLinux) return null;
    Process? child;
    try {
      final process = await Process.start('/usr/bin/espeak-ng', arguments);
      child = process;
      Future<void> sendInput() async {
        if (input != null) process.stdin.add(utf8.encode(input));
        await process.stdin.close();
      }

      final result = await (
        process.exitCode,
        process.stdout.transform(utf8.decoder).join(),
        process.stderr.drain<void>(),
        sendInput(),
      ).wait.timeout(Duration(seconds: input == null ? 3 : 15));
      return result.$1 == 0 ? result.$2 : null;
    } catch (_) {
      child?.kill(ProcessSignal.sigkill);
      return null;
    }
  }
}
