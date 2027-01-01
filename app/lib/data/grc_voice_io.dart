import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';

import 'grc_voice.dart';

Future<File> _voice() async {
  final root = await getApplicationSupportDirectory();
  return File.fromUri(root.uri.resolve('folio-voices-v1/mms-grc.cfvoice'));
}

Future<String?> path() async {
  final file = await _voice();
  if (!await file.exists() || await file.length() != greekVoiceBytes) return null;
  return await verifiedGreekVoice(file.openRead()) ? file.path : null;
}

Future<bool> pick() async {
  final selected = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(label: 'CFVOICE1', extensions: ['cfvoice']),
    ],
  );
  if (selected == null) return false;
  if (await selected.length() != greekVoiceBytes) {
    throw const FormatException('Invalid Greek voice file');
  }
  final file = await _voice();
  await file.parent.create(recursive: true);
  final tmp = await file.parent.createTemp('grc-');
  try {
    final stage = File.fromUri(tmp.uri.resolve('model'));
    await selected.openRead(0, greekVoiceBytes).cast<List<int>>().pipe(stage.openWrite());
    if (!await verifiedGreekVoice(stage.openRead())) {
      throw const FormatException('Invalid Greek voice file');
    }
    await stage.rename(file.path);
    return true;
  } finally {
    await tmp.delete(recursive: true);
  }
}

Future<void> remove() async {
  final file = await _voice();
  if (await file.exists()) await file.delete();
}
