import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:folio_tools/folio_tools.dart' show CancelledException;
import 'package:path_provider/path_provider.dart';

import 'asset_store.dart';
import 'grc_voice.dart';
import 'grc_voice_pack.dart';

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
  await _install(selected.openRead(0, greekVoiceBytes).cast<List<int>>(), (_) => true);
  return true;
}

Future<void> download(bool Function(double) progress) async {
  final inputs = <String, Uint8List>{};
  var completed = 0;
  for (final part in greekVoiceParts.entries) {
    final bytes = BytesBuilder(copy: false);
    await downloadCheckedAsset(
      greekVoiceUrl(part.key),
      part.value,
      greekVoiceDigests[part.key]!,
      (ratio) => progress(.95 * (completed + ratio * part.value) / greekDownloadBytes),
      (stream) => stream.forEach(bytes.add),
    );
    inputs[part.key] = bytes.takeBytes();
    completed += part.value;
  }
  final packed = await _convert(inputs);
  if (!progress(.99)) throw const CancelledException();
  await _install(Stream.value(packed), progress);
}

// Keep callbacks and widget state out of the isolate's closure.
Future<Uint8List> _convert(Map<String, Uint8List> inputs) =>
    Isolate.run(() => packGreekVoice(inputs));

Future<void> _install(Stream<List<int>> source, bool Function(double) progress) async {
  final file = await _voice();
  await file.parent.create(recursive: true);
  final tmp = await file.parent.createTemp('grc-');
  try {
    final stage = File.fromUri(tmp.uri.resolve('model'));
    await source.pipe(stage.openWrite());
    if (!await verifiedGreekVoice(stage.openRead())) {
      throw const FormatException('Invalid Greek voice file');
    }
    if (!progress(1)) throw const CancelledException();
    await stage.rename(file.path);
  } finally {
    await tmp.delete(recursive: true);
  }
}

Future<void> remove() async {
  final file = await _voice();
  if (await file.exists()) await file.delete();
}
