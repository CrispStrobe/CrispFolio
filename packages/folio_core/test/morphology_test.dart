import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('Diorisis keeps each dialect with the corresponding reading', () {
    expect(
      explainMorphology('neut acc pl; neut nom pl', 'grc'),
      'neuter accusative plural or neuter nominative plural',
    );
    expect(
      explainMorphology('pres ind act 3rd sg', 'grc-Grek'),
      'present indicative active 3rd person singular',
    );
    expect(
      explainMorphology('dat sg ionic; dat pl attic', 'grc'),
      'dative singular Ionic or dative plural Attic form',
    );
    expect(explainMorphology('nom dual aeolic', 'grc'), 'nominative dual Aeolic');
    expect(explainMorphology('nom sg; nom pl unknown', 'grc'), isNull);
    expect(explainMorphology('N-DSF', 'el'), 'noun, dative singular feminine');
  });

  test('OSHM language markers govern all parts of one written word', () {
    expect(
      explainMorphology('HTd/Ncfsa', 'he'),
      'particle, definite article + noun, feminine singular absolute',
    );
    expect(
      explainMorphology('AC/R/Vqc/Sp3ms', 'hbo'),
      'conjunction + preposition + verb, Peal infinitive construct + '
      'suffix, pronominal, 3rd person masculine singular',
    );
    expect(explainMorphology('Aamsa', 'he'), 'adjective, masculine singular absolute');
    expect(explainMorphology('Vqp3ms', 'arc-Hebr'), startsWith('verb, Peal'));
    expect(explainMorphology('Vqp3ms', 'heb'), startsWith('verb, Qal'));
    expect(explainMorphology('HVqp3ms', 'arc'), startsWith('verb, Qal'));
    expect(explainMorphology('HC/unknown', 'hbo'), isNull);
    expect(explainMorphology('HR/', 'he'), isNull);
  });

  test('Coptic Scriptorium tags are independent of Greek morphology', () {
    expect(explainMorphology('PREP_PPERO', 'cop'), 'preposition + personal pronoun (object)');
    expect(explainMorphology('PDEM', 'cop'), 'demonstrative pronoun');
    expect(explainMorphology('VIMP', 'cop'), 'verb, imperative');
    expect(explainMorphology('PREP_UNKNOWN', 'cop'), isNull);
    expect(explainMorphology('N-DSF', 'cop'), isNull);
  });

  test('agreement on a possessor or suffix stays separate from the word', () {
    expect(
      explainFeatures('Gender=Masc|Number=Sing|Gender[psor]=Fem|Number[psor]=Plur|Person[psor]=3'),
      'singular, masculine, possessor: 3rd person, plural, feminine',
    );
    expect(
      explainFeatures(
        'Gender=Masc|Number=Sing|Gender[suffix]=Fem|Number[suffix]=Plur|Person[suffix]=3',
      ),
      'singular, masculine, with suffix: 3rd person, plural, feminine',
    );
  });

  test('UD values are feature-specific and unknown attributes stay inspectable', () {
    expect(
      explainFeatures('Aspect=Imp|Tense=Imp|Mood=Imp|PronType=Int,Rel|Dialect=Test'),
      'imperfect, imperfective, imperative, interrogative or relative, Dialect=Test',
    );
    expect(explainFeatures('Case=Imp|Voice=Mid,Pass'), 'middle or passive, Case=Imp');
    expect(
      explainFeatures('Abbr=Yes|AdpType=Prep|VerbForm=Vnoun'),
      'verbal noun, abbreviation, preposition',
    );
  });

  test('Arabic clitics and UD inflection retain their own labels', () {
    expect(
      explainFeatures('Conj=و|Prep=ب|Pron=ه'),
      'conjunction و, preposition ب, pronominal suffix ه',
    );
    expect(
      explainMorphology('Mood=Jus|Person=3|Number=Dual|Gender=Fem', 'ar'),
      'jussive, 3rd person, dual, feminine',
    );
  });

  test('word classes accept raw UPOS as well as local importer names', () {
    expect(explainWordClass('SCONJ'), 'subordinating conjunction');
    expect(explainWordClass('PROPN'), 'proper noun');
    expect(explainWordClass('CCONJ'), 'conjunction');
    expect(explainWordClass('noun_prop'), 'proper noun');
    expect(explainWordClass('ARBITRARY'), 'ARBITRARY');
  });
}
