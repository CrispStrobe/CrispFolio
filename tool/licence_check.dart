/// Fails if a package we use has a licence outside the list, or if a text that
/// may only be downloaded has been put into the repository.
///
///     dart run tool/licence_check.dart
library;

import 'dart:convert';
import 'dart:io';

/// Licence and words that identify it. LGPL is allowed by the project's rules
/// but cannot be met by a store build that links statically, so it needs a
/// decision each time and is not on the list.
const _allowed = {
  'BSD': ['Redistribution and use in source and binary forms'],
  'MIT': ['Permission is hereby granted, free of charge'],
  'Apache-2.0': ['Apache License', 'Version 2.0'],
  'MPL-2.0': ['Mozilla Public License', '2.0'],
};

void main() {
  final problems = <String>[];
  final config = File('.dart_tool/package_config.json');
  if (!config.existsSync()) {
    stderr.writeln('Run "dart pub get" in the root folder first.');
    exit(2);
  }
  final packages =
      (jsonDecode(config.readAsStringSync()) as Map<String, Object?>)['packages'] as List<Object?>;
  final seen = <String, int>{};
  for (final p in packages.cast<Map<String, Object?>>()) {
    final name = p['name'] as String;
    final root = config.absolute.uri.resolve('${p['rootUri']}/');
    if (root.path.startsWith(Directory.current.absolute.uri.path)) continue; // our own
    final file = [
      'LICENSE',
      'LICENSE.md',
      'LICENSE.txt',
      'COPYING',
    ].map((f) => File.fromUri(root.resolve(f))).where((f) => f.existsSync()).firstOrNull;
    final text = file?.readAsStringSync().replaceAll(RegExp(r'\s+'), ' ') ?? '';
    final licence = _allowed.entries
        .where((e) => e.value.every((w) => text.toLowerCase().contains(w.toLowerCase())))
        .firstOrNull;
    if (licence == null || RegExp('GNU (AFFERO |LESSER )?GENERAL PUBLIC').hasMatch(text)) {
      problems.add('$name: ${file == null ? 'no licence file' : 'licence not on the list'}');
    } else {
      seen.update(licence.key, (n) => n + 1, ifAbsent: () => 1);
    }
  }

  final tracked = Process.runSync('git', ['ls-files', '-co', '--exclude-standard']);
  if (tracked.exitCode != 0) problems.add('git ls-files failed: ${tracked.stderr}');
  for (final path in const LineSplitter().convert(tracked.stdout as String)) {
    final file = File(path);
    if (path.endsWith('.folio')) problems.add('$path: packs are not kept in the repository');
    if (file.existsSync() && file.lengthSync() > 512 * 1024) {
      problems.add('$path: over 512 KB, so probably data');
    }
  }

  stdout.writeln('Packages: ${seen.entries.map((e) => '${e.value} ${e.key}').join(', ')}');
  problems.forEach(stderr.writeln);
  if (problems.isNotEmpty) exit(1);
}
