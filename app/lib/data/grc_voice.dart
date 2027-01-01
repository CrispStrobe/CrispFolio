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
