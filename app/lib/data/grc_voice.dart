import 'package:crypto/crypto.dart';

import 'grc_voice_stub.dart' if (dart.library.io) 'grc_voice_io.dart' as storage;

const greekVoiceBytes = 2217601;
const greekVoiceId = 'folio:mms-grc';
const greekVoiceName = 'MMS · grc';
const greekVoiceLicense = 'CC BY-NC 4.0';

// Only the deterministic CFVOICE1 conversion of the pinned Ancient Greek pack.
Future<bool> verifiedGreekVoice(Stream<List<int>> data) async =>
    (await sha256.bind(data).first).toString() ==
    'aae2cdd898f6e4f1599617e9108aeef230bb98e9d626ec0d0863cc92f5b98917';

Future<String?> greekVoicePath() => storage.path();
Future<bool> importGreekVoice() => storage.pick();
Future<void> removeGreekVoice() => storage.remove();

const greekVoiceRevision = 'a72e8fba9d1e9bc84433d95403f8ab37463de577';
const greekVoiceRepo = 'https://huggingface.co/ampixa/sanoTTS';
const greekVoiceParts = {
  'vocab.json': 2115,
  'nano_q8_meta.h': 6424,
  'front_q8.bin': 206864,
  'dsp_decoder.npz': 779628,
};
String greekVoiceFolder(String name) =>
    name == 'dsp_decoder.npz' ? 'universal-mms-s128' : 'mms-grc-nano';
String greekVoiceUrl(String name) =>
    '$greekVoiceRepo/resolve/$greekVoiceRevision/${greekVoiceFolder(name)}/$name';
final greekDownloadBytes = greekVoiceParts.values.reduce((a, b) => a + b);

Future<void> downloadGreekVoice(bool Function(double) progress) => storage.download(progress);

bool matchesGreekVoice(String query, String languageName) {
  final index = [
    greekVoiceName,
    'mms-grc-nano ampixa sanotts meta facebook/mms-tts-grc',
    'universal-mms-s128 ancient greek grc.cfvoice cfvoice1 crispasr',
    greekVoiceLicense,
    languageName,
  ].join(' ').toLowerCase();
  return query.toLowerCase().split(RegExp(r'\s+')).every(index.contains);
}
