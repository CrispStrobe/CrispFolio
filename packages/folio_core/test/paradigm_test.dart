import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

/// A text of [words]: written form, dictionary form, morphology, and the Strong’s
/// number or nothing. A form with `+` at its end belongs to the next word.
Pack text(String language, List<(String, String, String, String)> words) {
  final b = PackBuilder(
    PackInfo(
      id: 'paradigm',
      title: 'Paradigm',
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
      references: 'plain',
    ),
  );
  for (final (i, (form, lemma, morph, strong)) in words.indexed) {
    b
      ..passage('${i + 1}')
      ..token(
        form.replaceAll('+', ''),
        after: form.endsWith('+') ? '' : ' ',
        layers: {'lemma': lemma, 'morph': morph, if (strong.isNotEmpty) 'strong': strong},
      );
  }
  return Pack.open(b.build());
}

/// The tables in one line each.
List<String> shown(List<ParadigmTable> tables) => [
  for (final t in tables)
    '${t.title} (${t.columns.join('/')}): ${[
      for (final r in t.rows) '${r.name} ${[for (final c in r.cells) c.map((f) => '${f.form} ${f.count}').join(' or ')].join('/')}',
    ].join('; ')}',
];

void main() {
  test('a noun has its cases in order, without the accents of the sentence', () {
    final pack = text('grc', [
      ('ὁδὸν', 'ὁδός', 'N-ASF', ''),
      ('ὁδοὶ', 'ὁδός', 'N-NPF', ''),
      ('Ὁδὸς', 'ὁδός', 'N-NSF', ''),
      ('ὁδός', 'ὁδός', 'N-NSF', ''),
      ('καὶ', 'καί', 'CONJ', ''),
    ]);
    final tables = paradigmOf(pack, 'οδος');
    expect(shown(tables), [
      'noun, feminine (singular/plural): nominative ὁδός 2/ὁδοί 1; accusative ὁδόν 1/',
    ]);
    expect(tables.single.count, 4);
    expect(tables.single.rows.first.cells.first.single.first, 2);
    expect(paradigmOf(pack, 'καί'), isEmpty, reason: 'is not inflected');
    expect(paradigmOf(pack, 'λόγος'), isEmpty);
  });

  test('a verb has a table for each tense, voice and mood', () {
    final pack = text('grc', [
      ('λύσας', 'λύω', 'V-AAP-NSM', ''),
      ('λύειν', 'λύω', 'V-PAN', ''),
      ('ἔλυσεν', 'λύω', 'V-AAI-3S', ''),
      ('λύομεν', 'λύω', 'V-PAI-1P', ''),
      ('λύω', 'λύω', 'V-PAI-1S', ''),
    ]);
    expect(shown(paradigmOf(pack, 'λύω')), [
      'present active indicative (singular/plural): 1st person λύω 1/λύομεν 1',
      'present active infinitive ():  λύειν 1',
      'aorist active indicative (singular): 3rd person ἔλυσεν 1',
      'aorist active participle, masculine (singular): nominative λύσας 1',
    ]);
  });

  test('a dictionary form with its accents means only that word', () {
    final pack = text('grc', [
      ('εἰσίν', 'εἰμί', 'V-PAI-3P', ''),
      ('ἴασιν', 'εἶμι', 'V-PAI-3P', ''),
    ]);
    expect(shown(paradigmOf(pack, 'εἶμι')).single, contains('ἴασιν'));
    expect(shown(paradigmOf(pack, 'ειμι')).single, allOf(contains('ἴασιν'), contains('εἰσίν')));
  });

  test('Universal Dependencies and Latin', () {
    final pack = text('la', [
      ('Puellae', 'puella', 'Case=Gen|Gender=Fem|Number=Sing', ''),
      ('puellā', 'puella', 'Case=Abl|Gender=Fem|Number=Sing', ''),
    ]);
    expect(shown(paradigmOf(pack, 'puella')), [
      'feminine (singular): genitive puellae 1; ablative puellā 1',
    ]);
  });

  test('Hebrew: accents, dagesh, pronouns at the end and numbers with zeros', () {
    final pack = text('hbo', [
      ('דְבָרִ֖ים', 'דָּבָר', 'Ncmpa', 'H1697'),
      ('דְּבָר֥+', 'דָּבָר', 'Ncmsc', 'H1697'),
      ('וֹ', 'הוּא', 'Sp3ms', ''),
      ('יֹּ֥אמֶר', 'אָמַר', 'Vqw3ms', 'H0559'),
      ('אָמַ֣ר', 'אָמַר', 'Vqp3ms', 'H0559'),
      ('נֶאֱמַ֖ר', 'אָמַר', 'VNp3ms', 'H0559'),
    ]);
    expect(shown(paradigmOf(pack, 'H1697')), [
      'noun (plural): masculine absolute דְּבָרִים 1',
      'noun, with suffix (singular): 3rd person masculine singular דְּבָרוֹ 1',
    ]);
    expect(shown(paradigmOf(pack, 'H559')), [
      'Qal perfect (singular): 3rd person masculine אָמַר 1',
      'Qal sequential imperfect (singular): 3rd person masculine יֹאמֶר 1',
      'Niphal perfect (singular): 3rd person masculine נֶאֱמַר 1',
    ]);
    expect(studyWord(pack, 'H559').total, 3);
    expect(studyWord(pack, 'H0559').total, 3);
  });

  test('a pronoun that names its owner', () {
    final pack = text('grc', [('ἐμῆς', 'ἐμός', 'S-1SGSF', ''), ('ἐμός', 'ἐμός', 'S-1SNSM', '')]);
    expect(shown(paradigmOf(pack, 'ἐμός')), [
      'possessive pronoun, 1st person of one, masculine (singular): nominative ἐμός 1',
      'possessive pronoun, 1st person of one, feminine (singular): genitive ἐμῆς 1',
    ]);
  });
}
