import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crispfolio/data/learning_voice_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('crispfolio/learning_voice');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'native adapter maps classical languages without silently choosing a voice',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'voices') {
          return [
            {'id': 'local-el', 'label': 'Device Greek'},
            {'id': 42},
          ];
        }
        return true;
      });
      expect(await localVoices('grc'), [('local-el', 'Device Greek')]);
      expect(calls.single.arguments, {'language': 'el'});
      expect(await speak('grc', 'local-el', 'λόγος'), isTrue);
      expect(calls.last.arguments, {
        'language': 'el',
        'voice': 'local-el',
        'word': 'λόγος',
      });
      expect(await speak('grc', 'local-el', ' '), isFalse);
      expect(calls, hasLength(2));
    },
  );

  test('missing native channel fails closed', () async {
    messenger.setMockMethodCallHandler(channel, null);
    expect(await localVoices('la'), isEmpty);
    expect(await speak('la', 'unknown', 'verbum'), isFalse);
  });
}
