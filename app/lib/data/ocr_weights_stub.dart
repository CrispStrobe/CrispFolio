import 'ocr_weights.dart';

Future<String> fingerprint(String path) async => path;
Future<bool> installed(String path) async => false;
Future<void> removeWeight(String path) async {}
Future<void> installWeight(OcrWeight model, String folder, bool Function(double) progress) async =>
    throw UnsupportedError('GGUF');

Map<String, String> get ocrEnvironment => const {};
