const supportsReading = false;
Future<bool> readText(
  String language,
  String voice,
  String text,
  void Function(String) report,
) async => false;
void stopReading() {}

Future<Set<String>> nativeSpeechBackends() async => <String>{};
