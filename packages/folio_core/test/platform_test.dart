@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

import 'package_root.dart';

/// folio_core is used by the app on every platform, browsers included, and by
/// the native engines. It must stay pure Dart: no files, no platform channels.
void main() async {
  final root = await packageRoot();
  test('folio_core imports nothing from the platform or a UI framework', () {
    const forbidden = ['dart:io', 'dart:ffi', 'dart:html', 'dart:js_interop', 'package:flutter/'];
    final offenders = <String>[];
    final lib = Directory.fromUri(root.uri.resolve('lib/'));
    for (final file in lib.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final source = file.readAsStringSync();
      for (final line in source.split('\n')) {
        final trimmed = line.trimLeft();
        if (!trimmed.startsWith('import ') && !trimmed.startsWith('export ')) continue;
        for (final name in forbidden) {
          if (trimmed.contains("'$name")) offenders.add('${file.path}: $name');
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
