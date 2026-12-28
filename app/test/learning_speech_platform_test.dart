import 'package:crispfolio/data/learning_voice_linux.dart';
import 'package:flutter_test/flutter_test.dart';

const _listing = '''
Pty Language Age/Gender VoiceName File Other Languages
 5  grc     --/M Greek_Ancient grk/grc
 5  el      --/M Greek grk/el
 5  he-IL   --/M Hebrew sem/he
 5  el      --/M Duplicate grk/el
 5  el-X    --/M Mbrola mb/mb-gr2
 5  el-../x --/M Malformed grk/x
 5  la      --/M Latin itc/la
 5  en-US   --/M English gmw/en-US (el 8)
''';

void main() {
  test('Linux voices match the edition primary language and declared alternatives', () async {
    final speech = LinuxLearningVoice(invoke: (_, _) async => _listing);
    if (const bool.fromEnvironment('FOLIO_STORE_BUILD')) {
      expect(await speech.voices('grc'), isEmpty);
      return;
    }
    expect((await speech.voices('grc')).map((e) => e.$1), ['el', 'grc']);
    expect((await speech.voices('el')).single.$1, 'el');
    expect((await speech.voices('hbo')).single.$1, 'he-IL');
    expect((await speech.voices('la')).single.$2, contains('Latin'));
    expect(await speech.voices('unavailable'), isEmpty);
    expect(await speech.voices('ar'), isEmpty);
  });

  test('Linux revalidates voice and sends spoken text only over standard input', () async {
    final received = <(List<String>, String?)>[];
    var available = true;
    final speech = LinuxLearningVoice(
      invoke: (args, input) async {
        received.add((args, input));
        return input == null ? (available ? _listing : '') : '';
      },
    );
    const text = '--help; λόγος';
    if (const bool.fromEnvironment('FOLIO_STORE_BUILD')) {
      expect(await speech.speak('grc', 'el', text), isFalse);
      expect(received, isEmpty);
      return;
    }
    expect(await speech.speak('grc', 'el', text), isTrue);
    expect(received.last.$1, ['-b', '1', '-s', '140', '-v', 'el', '--stdin']);
    expect(received.last.$2, text);
    expect(await speech.speak('el', 'en-US', text), isFalse);
    expect(await speech.speak('el', '--help', text), isFalse);
    expect(await speech.speak('el', 'el', 'x\ny'), isFalse);
    expect(await speech.speak('el', 'el', 'α' * 513), isFalse);
    expect(await speech.speak('el', 'el', '  '), isFalse);
    available = false;
    expect(await speech.speak('el', 'el', text), isFalse);
    expect(received.where((entry) => entry.$2 != null), hasLength(1));
  });

  test('absent engine and failing synthesis degrade to unavailable', () async {
    final missing = LinuxLearningVoice(invoke: (_, _) async => null);
    expect(await missing.voices('el'), isEmpty);
    expect(await missing.speak('el', 'el', 'λόγος'), isFalse);
    final failed = LinuxLearningVoice(invoke: (_, input) async => input == null ? _listing : null);
    expect(await failed.speak('la', 'la', 'verbum'), isFalse);
  });
}
