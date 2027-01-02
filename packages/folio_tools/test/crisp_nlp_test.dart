import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('a prefix tag can hide a corroborated stem class without changing the raw POS', () {
    const verb = <String, Object?>{
      'lex': 'رَأَى',
      'diac': 'فَرَأَى',
      'pos': 'verb',
      'source': 'lex',
      'prc2': 'fa_conj',
    };
    const token = <String, Object?>{
      'text': 'فرأى',
      'selected': 0,
      'analyses': [verb],
      'segments': ['ف', 'رأى'],
      'segment_pos': ['CCONJ', 'VERB'],
      'pos': 'CCONJ',
    };
    expect(arabicNlpMorphology(token)!.stemHint, 'VERB');
    expect(token['pos'], 'CCONJ');
    for (final change in <Map<String, Object?>>[
      {'pos': 'NOUN'},
      {
        'segment_pos': ['CCONJ', 'NOUN'],
      },
      {
        'segments': ['ف', 'رأي'],
      },
      {
        'analyses': [
          {...verb, 'prc2': '0'},
        ],
      },
    ]) {
      expect(arabicNlpMorphology({...token, ...change})!.stemHint, isNull);
    }
    final unknown = {...token, 'pos': 'X', 'segments': <String>[], 'segment_pos': null};
    expect(arabicNlpMorphology(unknown)!.stemHint, 'VERB');
    expect(
      arabicNlpMorphology({
        ...unknown,
        'analyses': [
          {...verb, 'source': 'backoff'},
        ],
      })!.stemHint,
      isNull,
    );
  });

  test('noun and adjective alternatives stay attached to the selected lemma', () {
    const noun = <String, Object?>{
      'lex': 'بَاقِي',
      'diac': 'بَاقِيَةٌ',
      'pos': 'noun',
      'root': 'ب.ق.ي',
      'cas': 'n',
      'enc0': '0',
      'rat': 'i',
    };
    final adj = {...noun, 'pos': 'adj', 'rat': 'n'};
    final token = <String, Object?>{
      'text': 'باقية',
      'selected': 0,
      'analyses': [noun, adj],
    };
    expect(arabicNlpMorphology(token)!.alternatePos, 'adj');
    expect(arabicNlpMorphology({...token, 'selected': 1})!.alternatePos, 'noun');
    expect(arabicNlpMorphology(token)!.lemmas, ['بَاقِي']);
    for (final change in [
      {'root': 'ب.ك.ي'},
      {'cas': 'g'},
      {'lex': 'بَاقِيَة'},
      {'enc0': '3ms_poss'},
      {'diac': 'بَاقِيَةً'},
      {'pos': 'noun_prop'},
      {'rat': ''},
    ]) {
      final result = arabicNlpMorphology({
        ...token,
        'analyses': [
          noun,
          {...adj, ...change},
        ],
      });
      expect(result!.alternatePos, isNull, reason: change.toString());
    }
  });

  test('a shared form can support two lemmas with the same grammatical evidence', () {
    const chosen = <String, Object?>{
      'lex': 'حَقِيق',
      'diac': 'حَقِيقَةِ',
      'pos': 'noun',
      'root': 'ح.ق.ق',
      'cas': 'g',
    };
    final other = {...chosen, 'lex': 'حَقِيقَة'};
    final token = <String, Object?>{
      'text': 'حقيقة',
      'selected': 1,
      'analyses': [
        other,
        chosen,
        other,
        {...other, 'lex': 'wrong-root', 'root': 'other'},
        {...other, 'lex': 'wrong-pos', 'pos': 'adj'},
        {...other, 'lex': 'wrong-case', 'cas': 'a'},
        {...other, 'lex': 'wrong-form', 'diac': 'حَقِيقَةٌ'},
        {...other, 'lex': 'extra', 'prc0': '0'},
      ],
    };
    expect(arabicNlpMorphology(token)!.lemmas, ['حَقِيق', 'حَقِيقَة']);
    expect(arabicNlpMorphology({...token, 'selected': 0})!.lemmas, ['حَقِيقَة', 'حَقِيق']);
    expect(arabicNlpMorphology({...token, 'selected': -1}), isNull);
    expect(arabicNlpMorphology({...token, 'text': 'حَقِيقَةٌ'}), isNull);
  });

  test('variants follow language aliases independently of the default', () {
    expect(crispNlpOptions('hbo').map((m) => m.variant), [
      null,
      'components',
      'distilled',
      'biblical',
      'biblical-broader',
      'biblical-library',
      'biblical-library-names',
      'biblical-expanded',
      'biblical-clitics',
    ]);
    expect(crispNlpOptions('ara-SA').map((m) => m.variant), [
      null,
      'distilled',
      'continued',
      'tafsir',
      'tafsir-encoder',
    ]);
    expect(crispNlpOptions('grc').map((m) => m.variant), [null, 'expanded']);
    expect(crispNlpOptions('el'), isEmpty);
  });

  test('Biblical Hebrew is a distinct optional model with Hebrew runtime input', () {
    final model = crispNlpFor('he-biblical')!;
    expect(model.id, 'nlp-he-v3-biblical');
    expect(model.language, 'he');
    expect(model.sha256, '5d4a479118fd9a5abfb781f27f88d4767a14e97d498eb6fa57e8778563c2f6f7');
    expect(model.address, endsWith('/hebrew-biblical/he_v3_biblical-q8_0.gguf'));
    expect(crispNlpFor('he'), isNot(same(model)));
    expect(crispNlpOptions('he'), contains(model));
  });

  test('broader Biblical Hebrew has a separate cache entry and pinned model', () {
    final model = crispNlpFor('HE-BIBLICAL-BROADER')!;
    expect(model.id, 'nlp-he-v3-biblical-broader');
    expect(model.language, 'he');
    expect(model.sha256, '00d958169c004096387721fc891222f0fb75de8507d8d6c2d05d5b2eba6d6257');
    expect(
      model.address,
      'https://huggingface.co/cstr/CrispNLP-GGUF/resolve/'
      'a650cade6273683fc816c88e1c17a358e48e4afc/hebrew-biblical-broader/he_v3_biblical-broader-q8_0.gguf',
    );
    expect(allModels.singleWhere((other) => model.id == other.id), same(model));
    expect(crispNlpFor('he'), isNot(same(model)));
    expect(crispNlpFor('he-biblical'), isNot(same(model)));
    expect(crispNlpOptions('hbo'), contains(model));
  });

  test('31-book Biblical Hebrew has a separate cache entry and pinned model', () {
    final model = crispNlpFor('HE-BIBLICAL-LIBRARY')!;
    expect(model.id, 'nlp-he-v3-biblical-library');
    expect(model.language, 'he');
    expect(model.sha256, '6f9487fd1016bd6200d93e7e9914bcbf1180fa481c4cc3f532155cd34e3ac261');
    expect(
      model.address,
      'https://huggingface.co/cstr/CrispNLP-GGUF/resolve/'
      'e5bacdab0d2fed429e0c82daaf8306572384284b/hebrew-biblical-library/he_v3_biblical-library-q8_0.gguf',
    );
    expect(allModels.singleWhere((other) => model.id == other.id), same(model));
    expect(crispNlpFor('he'), isNot(same(model)));
    expect(crispNlpFor('he-biblical'), isNot(same(model)));
    expect(crispNlpOptions('hbo'), contains(model));
  });

  test('dictionary-assisted Biblical Hebrew has a separate cache entry and pinned model', () {
    final model = crispNlpFor('HE-BIBLICAL-LIBRARY-NAMES')!;
    expect(model.id, 'nlp-he-v3-biblical-library-names');
    expect(model.language, 'he');
    expect(model.sha256, '234ccea5b9310ad0e1586ceaf9eb9a051f216ef88385178b80c37ffab8e56baa');
    expect(
      model.address,
      'https://huggingface.co/cstr/CrispNLP-GGUF/resolve/'
      '411f3f9bb15480503872024e84037224106a1ba0/hebrew-biblical-library-names/he_v3_biblical-library-names-q8_0.gguf',
    );
    expect(allModels.singleWhere((other) => model.id == other.id), same(model));
    expect(crispNlpFor('he'), isNot(same(model)));
    expect(crispNlpFor('he-biblical'), isNot(same(model)));
    expect(crispNlpOptions('hbo'), contains(model));
  });

  test('expanded Biblical Hebrew has a separate cache entry and pinned model', () {
    final model = crispNlpFor('HE-BIBLICAL-EXPANDED')!;
    expect(model.id, 'nlp-he-v3-biblical-expanded');
    expect(model.language, 'he');
    expect(model.sha256, 'cb07da2893a377c8cb7c91dc1f3b4995e2bd1d71c5b706ced9eebc32e2ef4b67');
    expect(
      model.address,
      'https://huggingface.co/cstr/CrispNLP-GGUF/resolve/'
      '81ff1d3c7c0d7964764e12e9c94fc7b253d7240e/hebrew-biblical-expanded/he_v3_biblical-expanded-q8_0.gguf',
    );
    expect(allModels.singleWhere((other) => model.id == other.id), same(model));
    expect(crispNlpFor('he'), isNot(same(model)));
    expect(crispNlpFor('he-biblical'), isNot(same(model)));
    expect(crispNlpOptions('hbo'), contains(model));
  });
  test('Biblical Hebrew clitics has a separate cache entry and pinned model', () {
    final model = crispNlpFor('HE-BIBLICAL-CLITICS')!;
    expect(model.id, 'nlp-he-v3-biblical-clitics');
    expect(model.language, 'he');
    expect(model.sha256, '8b07df28a77f446125eacdaa0c1b7a650b8ed8331c5a956e0365e2066e9ea30b');
    expect(
      model.address,
      'https://huggingface.co/cstr/CrispNLP-GGUF/resolve/'
      '8e6f759c7c38dbd937db371765fded995a007165/hebrew-biblical-clitics/he_v3_biblical-clitics-q8_0.gguf',
    );
    expect(allModels.singleWhere((other) => model.id == other.id), same(model));
    expect(crispNlpFor('he'), isNot(same(model)));
    expect(crispNlpFor('he-biblical'), isNot(same(model)));
    expect(crispNlpOptions('hbo'), contains(model));
  });

  test('Qurʾanic Arabic is a distinct optional Arabic model', () {
    final model = crispNlpFor('ar-tafsir')!;
    expect(model.id, 'nlp-ar-v3-tafsir');
    expect(model.language, 'ar');
    expect(model.sha256, '99cf2d341f73c90a65ce2ce866e5effa9bd747185c6ea8a0b1cab64e241edd05');
    expect(model.address, endsWith('/arabic-tafsir/ar_v3_tafsir-mixed.gguf'));
    expect(crispNlpFor('ar'), isNot(same(model)));
    expect(crispNlpOptions('ar'), contains(model));
  });

  test('the contextual Qurʾanic Arabic model has its own pinned download and alias', () {
    final model = crispNlpFor('AR-TAFSIR-ENCODER')!;
    expect(model.id, 'nlp-ar-v3-tafsir-encoder');
    expect(model.language, 'ar');
    expect(model.megabytes, 14);
    expect(model.sha256, 'bff618aa977b1143dfcd96ae8aca63ac77de66601c3671ed43193ba1febc7cb9');
    expect(
      model.address,
      'https://huggingface.co/cstr/CrispNLP-GGUF/resolve/'
      '37aa8c6bb3e5b745f17bc8a626c0e55a4aced3a6/arabic-tafsir-encoder/ar_v3_tafsir-encoder-mixed.gguf',
    );
    expect(allModels.singleWhere((other) => model.id == other.id), same(model));
    expect(crispNlpFor('ar'), isNot(same(model)));
    expect(crispNlpFor('ar-tafsir'), isNot(same(model)));
    expect(crispNlpOptions('ar'), contains(model));
  });

  test('Arabic model input keeps hamza, punctuation, and exact original byte ranges', () {
    const source = '🪶 قُلْ هُوَ اللَّهُ أَحَدٌ';
    final input = ArabicNlpInput(source);
    expect(input.input, '🪶 قل هو الله أحد');
    expect(ArabicNlpInput('َ ٱلْ أَ آ بٰ').input, 'َ ٱل أ آ ب');
    var offset = 0;
    final tokens = <Json>[];
    for (final word in input.input.split(' ')) {
      final end = offset + utf8.encode(word).length;
      tokens.add({
        'start': offset,
        'end': end,
        'head': 0,
        'text': word,
        'segments': [word],
        'pos': 'X',
        'dep': 'root',
      });
      offset = end + 1;
    }
    final doc = <String, Object?>{'text': input.input, 'tokens': tokens};
    final restored = input.restore(doc);
    expect(restored['text'], source);
    final words = (restored['tokens']! as List<Object?>).cast<Json>();
    expect(words.map((t) => t['text']), source.split(' '));
    expect(words.last['end'], utf8.encode(source).length);
    expect(words[3]['modelText'], 'الله');
    expect(tokens[3]['text'], 'الله');
    tokens[1]['text'] = 'wrong';
    expect(() => input.restore(doc), throwsA(isA<UserError>()));
  });

  test('match repeated written words only at full spans with all segment tags', () {
    final builder =
        PackBuilder(
            PackInfo(
              id: 'sample',
              title: 'Sample',
              language: 'ar',
              source: 'test',
              licence: Licence.parse('CC-BY-4.0'),
              attribution: 'test',
            ),
          )
          ..passage('1', lead: '«')
          ..token('و', after: '', layers: {'tag': 'CONJ'})
          ..token('هو', after: '، ', layers: {'tag': 'PRON'})
          ..token('هو', after: ' ', layers: {'pos': 'PRON'})
          ..token('هو', after: '');
    final pack = Pack.open(builder.build());
    final doc = <String, Object?>{
      'text': pack.passageText(0),
      'tokens': [
        {'start': 2, 'end': 8},
        {'start': 11, 'end': 15},
        {'start': 16, 'end': 20},
      ],
    };
    expect(matchingEditionTags(pack, 0, doc), {
      0: ['CONJ', 'PRON'],
      1: ['PRON'],
    });
    expect(
      matchingEditionTags(pack, 0, {
        ...doc,
        'tokens': [
          {'start': 4, 'end': 8},
        ],
      }),
      isEmpty,
    );
    expect(matchingEditionTags(pack, 0, {...doc, 'text': 'هو'}), isEmpty);
  });

  test('the five default passage models use pinned assets', () {
    expect(crispNlpModels.map((m) => m.language).toSet(), {'ar', 'grc', 'he', 'fa', 'la'});
    expect(crispNlpFor('la-x-medieval')?.language, 'la');
    expect(crispNlpFor('hbo')?.language, 'he');
    expect(crispNlpFor('pes')?.language, 'fa');
    expect(crispNlpFor('el'), isNull);
    for (final m in crispNlpModels) {
      expect(allModels.singleWhere((other) => m.id == other.id), same(m));
      final suffix = switch (Platform.environment['CRISPNLP_REFINED']) {
        '0' => null,
        '1' => const {'grc': 'expanded', 'he': 'components'}[m.language],
        '2' => const {
          'grc': 'expanded',
          'he': 'distilled',
          'fa': 'distilled',
          'la': 'distilled',
          'ar': 'distilled',
        }[m.language],
        _ => const {
          'grc': 'expanded',
          'he': 'distilled',
          'fa': 'distilled',
          'la': 'distilled',
          'ar': 'continued',
        }[m.language],
      };
      expect(m.address, endsWith('/${m.language}_v3_${suffix ?? "md"}-q8_0.gguf'));
      expect(m.id, 'nlp-${m.language}-v3${suffix == null ? "" : "-$suffix"}');
      expect(m.address, contains(RegExp(r'/resolve/[0-9a-f]{40}/')));
      expect(m.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
    }
  });

  test('UTF-8 offsets and dependency indices must belong to this passage', () {
    const source = 'وكتب علي';
    final first = <String, Object?>{
      'start': 0,
      'end': 8,
      'text': 'وكتب',
      'pos': 'VERB',
      'dep': 'root',
      'head': 0,
      'segments': ['و', 'كتب'],
    };
    final second = <String, Object?>{
      'start': 9,
      'end': 15,
      'text': 'علي',
      'pos': 'PROPN',
      'dep': 'nsubj',
      'head': 0,
      'segments': <String>[],
    };
    String output() => jsonEncode({
      'text': source,
      'tokens': [first, second],
    });
    expect(parseCrispNlp(source, output())['tokens'], [first, second]);
    String enriched(List<Json> readings) =>
        jsonEncode({'native': jsonDecode(output()), 'readings': readings});
    final verb = {'lemma': 'كتب', 'feats': 'Tense=Past', 'start': 99};
    final name = {'lemma': 'علي', 'feats': '', 'upos': 'NOUN'};
    final doc = parseCrispNlp(source, enriched([verb, name]));
    final tokens = (doc['tokens']! as List<Object?>).cast<Json>();
    expect(tokens.first['start'], 0);
    expect(tokens.first['lemma'], 'كتب');
    expect(tokens.first['feats'], 'Tense=Past');
    expect(tokens.last['pos'], 'NOUN');
    expect(() => parseCrispNlp(source, enriched([verb])), throwsA(isA<UserError>()));
    expect(() => parseCrispNlp('كتب', output()), throwsA(isA<UserError>()));
    second['head'] = 2;
    expect(() => parseCrispNlp(source, output()), throwsA(isA<UserError>()));
    second['head'] = 0;
    first['end'] = 4;
    expect(() => parseCrispNlp(source, output()), throwsA(isA<UserError>()));
  });

  test('unverified bytes never replace the installed model', () async {
    final folder = await Directory.systemTemp.createTemp('folio-crisp-nlp');
    addTearDown(() => folder.delete(recursive: true));
    final library = FolderLibrary(folder);
    final target = library.modelFile('nlp-la-v3');
    await target.parent.create(recursive: true);
    await target.writeAsString('previous');
    final client = MockClient((_) async => http.Response('wrong', 200));
    addTearDown(client.close);
    await expectLater(
      library.getModel(crispNlpFor('la')!, client, pause: Duration.zero),
      throwsA(isA<UserError>()),
    );
    expect(await target.readAsString(), 'previous');
  });
}
