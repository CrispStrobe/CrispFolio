import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

import '../tool/src/who_speaks.dart';

const _persons = {
  'Σωκράτης': (sign: 'Sok', name: 'Sokrates'),
  'Μένων': (sign: 'Men', name: 'Menon'),
};

Pack _pack(String language, Map<String, String> sections, {Map<String, String>? speakers}) {
  final pack = PackBuilder(
    PackInfo(
      id: language,
      title: 'Menon',
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: '',
      source: '',
      references: 'plain',
    ),
  );
  final names = <String>[];
  sections.forEach((ref, text) {
    var speaker = names.isEmpty ? '' : names.last;
    pack.passage(ref);
    for (final word in text.split(' ')) {
      speaker = speakers?[word] ?? speaker;
      final parts = RegExp(r'^(.*?)([.,:;?!]*)$').firstMatch(word)!;
      pack.token(parts[1]!, after: '${parts[2]} ');
      names.add(speaker);
    }
  });
  if (speakers != null) pack.layer(speakerLayer, names);
  return Pack.open(pack.build());
}

/// The words of each turn after the name of who says them.
List<String> _said(Pack pack) {
  final names = pack.layer(speakerLayer)!, out = <String>[];
  String? last;
  for (var t = 0; t < pack.tokenCount; t++) {
    if (names.value(t) != last) out.add('${last = names.value(t)}:');
    out.last += ' ${pack.text(t, t + 1)}';
  }
  return out;
}

void main() {
  final greek = _pack(
    'grc',
    {
      '70a': 'ΜΕΝ. Ἔχεις μοι εἰπεῖν; ΣΩ. Ὦ Μένων, οὔ.',
      '70b': 'ΜΕΝ. Τί δέ; ΣΩ. Οὐκ οἶδα. ΜΕΝ. Ναί. ΣΩ. Καλῶς.',
      '70c': 'πρὸ τοῦ μὲν Θετταλοὶ',
      '70d': 'εὐδόκιμοι ἦσαν',
      '70e': 'ἐν τοῖς Ἕλλησιν',
      '71a': 'καὶ ἐθαυμάζοντο. ΜΕΝ. Ναί.',
    },
    speakers: {'ΜΕΝ.': 'Μένων', 'ΣΩ.': 'Σωκράτης'},
  );

  test('names that were misread are told by who speaks in the original', () {
    final german = whoSpeaks(
      _pack('de', {
        '70a': 'Men. Kannst du es sagen? Sox. O Menon, nein.',
        '70b': 'Mex. Wie doch? Sok. Ich weiß nicht. Men, Ja. Sok. Schön. Also. Ja.',
      }),
      greek,
      _persons,
    );
    expect(_said(german), [
      'Menon: Men. Kannst du es sagen?',
      'Sokrates: Sok. O Menon, nein.',
      'Menon: Men. Wie doch?',
      'Sokrates: Sok. Ich weiß nicht.',
      'Menon: Men. Ja.',
      'Sokrates: Sok. Schön. Also. Ja.',
    ]);
    expect(german.passageText(1), contains('Men. Wie doch? Sok. Ich weiß nicht. Men. Ja.'));
    final read = german.layer(misreadLayer)!;
    expect(
      [
        for (var t = 0; t < german.tokenCount; t++)
          if (read.value(t).isNotEmpty) read.value(t),
      ],
      ['Sox', 'Mex'],
    );
  });

  test('where a name is missing only the first sentence is sure', () {
    final german = whoSpeaks(
      _pack('de', {
        '70a': 'Men. Kannst du es sagen? Sok. O Menon, nein.',
        // Here he says yes himself, for all that one can see.
        '70b': 'Men. Wie doch? Sok. Ich weiß nicht. Freilich, ja. Sok. Schön.',
      }),
      greek,
      _persons,
    );
    expect(_said(german).skip(2), [
      'Menon: Men. Wie doch?',
      'Sokrates: Sok. Ich weiß nicht.',
      ': Freilich, ja.',
      'Sokrates: Sok. Schön.',
    ]);
  });

  test('a long speech has its speaker though its beginning was not read', () {
    final german = whoSpeaks(
      _pack('de', {
        '70b': 'Men. Ja. #. Schön.',
        '70c': 'Vorher waren',
        '70d': 'die Thessalier berühmt',
        '70e': 'unter den Hellenen',
        '71a': 'und bewundert. Men. Ja.',
      }),
      greek,
      _persons,
    );
    expect(_said(german), [
      'Menon: Men. Ja.',
      ': #. Schön. Vorher waren',
      'Sokrates: die Thessalier berühmt',
      ': unter den Hellenen und bewundert.',
      'Menon: Men. Ja.',
    ]);
  });
}
