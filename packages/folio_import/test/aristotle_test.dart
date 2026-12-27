import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('Aristotle rows keep Bekker columns and line milestones', () {
    final info = PackInfo(
      id: 'tlg0086.tlg010.reader-grc',
      title: 'Nicomachean Ethics',
      language: 'grc',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
    );
    final r = importAristotle(
      '[{"ref":"1094a","text":"Πᾶσα τέχνη καὶ πᾶσα μέθοδος. προαίρεσις ἀγαθοῦ.",'
      '"lines":[{"n":"1094a1","offset":0},{"n":"1094a2","offset":24}]}]',
      info,
    );
    final p = Pack.open(r.pack.build());
    expect([for (var i = 0; i < p.passageCount; i++) p.refs[i]], ['1094a']);
    expect(p.passageText(0), 'Πᾶσα τέχνη καὶ πᾶσα μέθοδος. προαίρεσις ἀγαθοῦ.');
    expect(p.resolve('1094a'), [0]);
    // The column row carries the exact line milestones for citations.
    expect(p.resolve('1094a2'), [0]);
    final marks = [
      for (final a in p.annotations)
        if (a.type == 'milestone') a.data['n'],
    ];
    expect(marks, ['1094a1', '1094a2']);
  });

  test('offsets survive whitespace folding and astral Unicode characters', () {
    final info = PackInfo(
      id: 'translated',
      title: 'Translation',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
    );
    const raw = '  Alpha 🜁\n\t  beta   gamma.  ';
    int offset(String word) => raw.substring(0, raw.indexOf(word)).runes.length;
    final r = importAristotle(
      jsonEncode([
        {
          'ref': '1094a',
          'text': raw,
          'lines': [
            {'n': '1094a5', 'offset': offset('beta')},
            {'n': '1094a10', 'offset': offset('gamma'), 'placement': 'reviewed'},
            {'n': '1094a15', 'offset': raw.runes.length},
            {'n': '1094a20', 'offset': -1},
          ],
        },
      ]),
      info,
    );
    final p = Pack.open(r.pack.build());
    expect(p.passageText(0), 'Alpha 🜁 beta gamma.');
    final marks = p.annotations.where((a) => a.type == 'milestone').toList();
    expect(marks.map((a) => a.data['n']), ['1094a5', '1094a10']);
    expect(marks.map((a) => p.layer('text')!.value(a.start)), ['beta', 'gamma']);
    expect(marks.map((a) => a.data['placement']), ['approximate', 'reviewed']);
    expect(r.warnings['Invalid line milestone'], 2);
  });

  test('bad Aristotle rows are refused', () {
    final info = PackInfo(
      id: 'x',
      title: 'x',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'x',
      source: 'x',
    );
    expect(() => importAristotle('{}', info), throwsFormatException);
    expect(() => importAristotle('[{"ref":"1a"}]', info), throwsFormatException);
  });
}
