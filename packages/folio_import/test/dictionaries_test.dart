import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String language) => PackInfo(
  id: 'd',
  title: 'D',
  language: language,
  licence: Licence.parse('CC-BY-SA-4.0'),
  attribution: 'A',
  source: 's',
  references: 'lexicon',
);

void main() {
  test('an entry of a Wiktionary, with smaller meanings below the larger', () {
    final import = WiktionaryImport(_info('grc'));
    import.add(
      jsonEncode({
        'word': 'λόγος',
        'pos': 'noun',
        'head_templates': [
          {'expansion': 'λόγος • (lógos) m'},
        ],
        'senses': [
          {
            'glosses': ['that which is said'],
          },
          {
            'glosses': ['that which is thought', 'reason'],
          },
          {
            'glosses': ['that which is thought', 'account'],
          },
        ],
        'derived': [
          {'word': 'ἄλογος'},
        ],
        'etymology_text': 'From λέγω.',
      }),
    );
    // Says only what word it is a form of.
    import.add(
      jsonEncode({
        'word': 'λόγου',
        'pos': 'noun',
        'senses': [
          {
            'glosses': ['genitive of λόγος'],
            'form_of': [
              {'word': 'λόγος'},
            ],
          },
        ],
      }),
    );
    final pack = Pack.open(import.result.pack.build());
    expect(pack.passageCount, 1);
    expect(
      pack.passageText(0),
      'λόγος\nλόγος • (lógos) m, noun\n1. that which is said\n2. that which is thought\n– reason\n'
      '– account\nDerived: ἄλογος\nEtymology: From λέγω.',
    );
    expect(pack.layer('lemma~')!.value(0), 'λογοσ');
  });

  String net(String language, String prefix, String word, String other) =>
      '''
<LexicalResource><Lexicon id="$prefix" label="L" language="$language" version="1">
<LexicalEntry id="e1"><Lemma writtenForm="$word" partOfSpeech="n"/><Sense id="s1" synset="$prefix-1"/></LexicalEntry>
<LexicalEntry id="e2"><Lemma writtenForm="$other" partOfSpeech="n"/><Sense id="s2" synset="$prefix-2"/></LexicalEntry>
<Synset id="$prefix-1" ili="i1" partOfSpeech="n"><Definition>D1 &amp; more</Definition>
<SynsetRelation relType="hypernym" target="$prefix-2"/></Synset>
<Synset id="$prefix-2" ili="i2" partOfSpeech="n"><SynsetRelation relType="hyponym" target="$prefix-1"/></Synset>
</Lexicon></LexicalResource>''';

  test('a wordnet names wider terms and the words of another language', () {
    final result = importWordnet(
      Wordnet(net('de', 'd', 'Haus', 'Bau')),
      _info('de'),
      other: Wordnet(net('en', 'e', 'house', 'building')),
    );
    final pack = Pack.open(result.pack.build());
    final house = pack.passageText(pack.find('Haus').single);
    expect(house, contains('D1 & more'));
    expect(house, contains('Oberbegriffe: Bau'));
    expect(house, contains('Englisch: house'));
    expect(pack.passageText(pack.find('Bau').single), contains('Unterbegriffe: Haus'));
  });
}
