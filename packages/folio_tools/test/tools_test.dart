import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_tools/src/meaning_styles.g.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

import 'compact_fixture_library.dart';

PackInfo info(String id, String language, String references) => PackInfo(
  id: id,
  title: id,
  language: language,
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Someone',
  source: 'none',
  references: references,
);

Pack open(ImportResult r) => Pack.open(r.pack.build());

final _library = MemoryLibrary([
  open(
    importMacula([
      'ref\ttext\tafter\tlemma\tstrong\tmorph\tgloss',
      'JHN 1:1!1\tἘν\t \tἐν\t1722\tPREP\tIn',
      'JHN 1:1!2\tἀρχῇ\t \tἀρχή\t746\tN-DSF\tbeginning',
      'JHN 1:2!1\tοὗτος\t.\tοὗτος\t3778\tD-NSM\tHe',
    ], info('gnt', 'grc', 'bible')),
  ),
  open(importCrossReferences(['John.1.1\tGen.1.1\t347'], info('cross', 'en', crossReferences))),
  open(
    importStepLexicon(
      'G0746\tG0746 =\tG0746\tἀρχή\tarchē\tG:N-F\tbeginning\t<b>ἀρχή</b>, ἡ, beginning',
      info('lex', 'grc', 'lexicon'),
    ),
  ),
  open(() {
    final r = ImportResult(PackBuilder(info('comm', 'en', 'commentary')));
    importAquifer([
      {'index_reference': '43001001-43001018', 'title': 'Prologue', 'content': '<p>A hymn.</p>'},
      {'index_reference': '43002001', 'title': 'Cana', 'content': '<p>A wedding.</p>'},
    ], r);
    return r;
  }()),
]);

Future<Json> run(String name, Json arguments) =>
    commands.singleWhere((c) => c.name == name)(_library, arguments);

void main() {
  test('learning commands preserve context and reject unsupported skills and stale IDs', () async {
    final deck = await run('learn-deck', {'text': 'gnt'});
    final words = (deck['words'] as List).cast<Json>();
    final first = words.first;
    final example = (first['attestations'] as List).first as Json;
    expect(example['gloss'], first['gloss']);
    expect(example['edition'], 'gnt');
    for (final skill in ['recognition', 'production', 'morphology', 'spelling']) {
      final result = await run('learn-review', {'text': 'gnt', 'skill': skill});
      final question = (result['exercises'] as List).cast<Json>().first;
      expect(question['edition'], 'gnt');
      final args = <String, Object?>{
        'text': 'gnt',
        'skill': skill,
        'id': question['id'],
        'answer': question['answer'],
        'context': question['context'],
      };
      final updated = LearningProfile.fromJson(await run('learn-answer', args));
      final key = LearningDeck(await _library.open('gnt')).word(question['id'] as String)!.key;
      expect(
        updated
            .review(
              key,
              LearningSkill.values.byName(skill),
              contextId: question['context'] as String,
            )
            ?.streak,
        1,
      );
      if (skill == 'morphology') {
        await expectLater(
          run('learn-answer', {...args, 'context': 'missing'}),
          throwsA(isA<UserError>()),
        );
      }
    }
    await expectLater(
      run('learn-review', {'text': 'gnt', 'skill': 'missing'}),
      throwsA(isA<UserError>()),
    );
    await expectLater(
      run('learn-answer', {'text': 'gnt', 'id': first['id'], 'skill': 'missing'}),
      throwsA(isA<UserError>()),
    );
    await expectLater(
      run('learn-answer', {'text': 'gnt', 'id': '["grc","ἐν",""]', 'mode': 'declare'}),
      throwsA(isA<UserError>()),
    );
  });

  test('a passage says in which column of Migne it stands', () async {
    final text = PackBuilder(info('policraticus', 'la', 'plain'));
    for (final p in ['1', '2']) {
      text
        ..passage(p)
        ..token('verbum')
        ..token('Domini');
    }
    text.annotations.addAll([
      Annotation('milestone', 0, 0, const {'unit': 'PL', 'n': '199.385'}),
      Annotation('milestone', 1, 1, const {'unit': 'PL', 'n': '199.385B'}),
      Annotation('milestone', 3, 3, const {'unit': 'PL', 'n': '199.385C'}),
    ]);
    final library = MemoryLibrary([open(ImportResult(text))]);
    final read = commands.singleWhere((c) => c.name == 'read');
    final found = await read(library, {'text': 'policraticus', 'ref': 'PL 199, 385 C'});
    final passage = (found['passages'] as List).single as Json;
    expect(passage['ref'], '2');
    expect(passage['place'], 'PL 199, 385 B–C');
    expect(read.show(found), contains('[place] PL 199, 385 B–C'));
    expect(read.show(found), isNot(contains('[milestone]')));
  });

  test('commentaries on a line of the Talmud', () async {
    Pack text(String id, Map<String, String> passages) {
      final b = PackBuilder(info(id, 'he', 'plain'));
      passages.forEach(
        (ref, word) => b
          ..passage(ref)
          ..token(word),
      );
      return Pack.open(b.build());
    }

    final library = MemoryLibrary([
      text('sefaria.bavli.berakhot', {'2a.1': 'מאימתי', '2a.2': 'תנא', '2b.1': 'דילמא'}),
      text('sefaria.bavli.horayot', {'2a.1': 'הורו'}),
      text('talmud-commentaries.rashi.berakhot', {'2a.1': 'קורין', '2b.1': 'קא'}),
      text('talmud-commentaries.tosafot.berakhot', {'2a.1': 'פירש'}),
      text('talmud-commentaries.rashi.horayot', {'2b.1': 'אחר'}),
    ]);
    final notes = commands.singleWhere((c) => c.name == 'notes');
    Future<List<(Object?, Object?, Object?)>> on(String id, String ref) async => [
      for (final n
          in ((await notes(library, {'text': id, 'ref': ref}))['notes'] as List).cast<Json>())
        (n['id'], n['ref'], n['text']),
    ];
    expect(await on('sefaria.bavli.berakhot', '2a.1-2b.1'), [
      ('talmud-commentaries.rashi.berakhot', '2a.1', 'קורין'),
      ('talmud-commentaries.rashi.berakhot', '2b.1', 'קא'),
      ('talmud-commentaries.tosafot.berakhot', '2a.1', 'פירש'),
    ]);
    expect(await on('sefaria.bavli.berakhot', '2a.2'), isEmpty);
    expect(await on('sefaria.bavli.horayot', '2a.1'), isEmpty);
    expect(on('sefaria.bavli.berakhot', '9a'), throwsA(isA<UserError>()));
    expect(on('talmud-commentaries.rashi.berakhot', '2a.1'), throwsA(isA<UserError>()));
    final one = await notes(library, {
      'text': 'sefaria.bavli.berakhot',
      'ref': '2a.1',
      'sources': 'talmud-commentaries.tosafot.berakhot',
    });
    expect([for (final n in (one['notes'] as List).cast<Json>()) n['text']], ['פירש']);
    final shown = await notes(library, {'text': 'sefaria.bavli.berakhot', 'ref': '2b.1'});
    expect(notes.show(shown), startsWith('2b.1  '));
  });

  test('CAMeL lists round trip and a saved choice restores on the same word only', () {
    const raw =
        '[{"lex":"نُبُوَّة","diac":"النُّبُوَّةِ","root":"ن.ب.و","pos":"noun","cas":"g"},'
        '{"lex":"نُبُوَّة","diac":"النُّبُوَّةُ","root":"ن.ب.و","pos":"noun","cas":"n"}]';
    final source = PackBuilder(info('arabic', 'ar', 'plain'))
      ..passage('1.1')
      ..token('صاحب', after: ' ')
      ..token('النبوة', after: '.', layers: {'camelCandidates': raw});
    final pack = Pack.open(source.build());
    expect(pack.layer('camelCandidates')!.value(0), '');
    expect(pack.layer('camelCandidates')!.value(1), raw);
    expect(pack.searchLayers, isNot(contains('camelCandidates')));
    expect(pack.token(1)['camelCandidates'], raw);
    final corrected = Pack.open(withReading(pack, [1], 'النُّبُوَّةِ'));
    expect(corrected.layer('text')!.value(1), 'النبوة');
    expect(shownWholeWord(corrected, 1), 'النُّبُوَّةِ');
    expect(corrected.layer('camelCandidates')!.value(1), raw);
    final restored = Pack.open(withChosenReadings(pack, chosenReadings(corrected))!);
    expect(shownWholeWord(restored, 1), 'النُّبُوَّةِ');
    expect(() => withReading(pack, [0], 'النُّبُوَّةِ'), throwsArgumentError);
    final sourceText = [pack.passageText(0)];
    expect(const Guide().request(pack, 0, sourceText, target: 'en'), contains('prophethood'));
    expect(
      const Guide().request(pack, 0, sourceText, target: 'fr'),
      isNot(contains('prophethood')),
    );
    const guide = Guide(glossary: {'نبوة': 'prophetic office'});
    final prompt = guide.request(pack, 0, sourceText, target: 'en');
    expect(prompt, contains('prophetic office'));
    expect(prompt, isNot(contains('prophethood')));
  });

  test('compact candidate copies survive append, replacement and repeated builds', () {
    const name = 'camelCandidates';
    const raw = '[{"lex":"نُبُوَّة"}]';
    final source = PackBuilder(info('book', 'ar', 'plain'))
      ..passage('1')
      ..token('النبوة', layers: {name: raw});
    final pack = Pack.open(source.build());
    final copy = PackBuilder.from(pack);
    List<String> readings() {
      final result = Pack.open(copy.build());
      return List.generate(result.tokenCount, result.layer(name)!.value);
    }

    expect(readings(), [raw]);
    expect(readings(), [raw]);
    copy.token('حق');
    expect(readings(), [raw, '']);
    copy.layer(name, ['', raw]);
    expect(readings(), ['', raw]);
    expect(() => copy.copyArabicReadings(pack), throwsArgumentError);
    final replacement = PackBuilder.from(pack)..layer(name, ['[]']);
    expect(Pack.open(replacement.build()).layer(name)!.value(0), '[]');
    final extension = PackBuilder.from(pack)..token('آخر', layers: {name: '[]'});
    expect(Pack.open(extension.build()).layer(name)!.value(1), '[]');
  });

  test('a dictionary names the places that it cites', () async {
    final dictionary = PackBuilder(info('lex', 'grc', 'lexicon'))
      ..passage('μῆνις')
      ..token('μῆνις', after: '\n', layers: const {'lemma': 'μῆνις'})
      ..token('wrath', after: '\n')
      ..token(
        'of gods, Il. 1.1',
        after: '\n',
        layers: {
          placesLayer: writePlaces(const [(start: 9, end: 16, work: 'tlg0012.tlg001', ref: '1.1')]),
        },
      );
    final library = MemoryLibrary([Pack.open(dictionary.build())]);
    final define = commands.firstWhere((c) => c.name == 'define');
    Future<Json> entry(Json a) async =>
        ((await define(library, {'word': 'μηνις', ...a}))['entries'] as List).single as Json;
    expect(await entry({}), isNot(contains('places')));
    final found = await entry({'places': 'yes'});
    final place = (found['places'] as List).single as Json;
    expect(
      (found['text'] as String).substring(place['start'] as int, place['end'] as int),
      'Il. 1.1',
    );
    expect([place['work'], place['ref']], ['tlg0012.tlg001', '1.1']);
    expect(
      define.show(await define(library, {'word': 'μηνις', 'places': 'yes'})),
      contains('Places: tlg0012.tlg001:1.1'),
    );

    // And the other way round.
    final text = PackBuilder(info('tlg0012.tlg001.x', 'grc', 'plain'))
      ..passage('1.1')
      ..token('μῆνιν')
      ..passage('1.2')
      ..token('οὐλομένην');
    final both = MemoryLibrary([Pack.open(dictionary.build()), Pack.open(text.build())]);
    final attested = commands.firstWhere((c) => c.name == 'attested');
    Future<Json> citing(String ref) async =>
        attested(both, {'text': 'tlg0012.tlg001.x', 'ref': ref});
    final article = ((await citing('1.1'))['articles'] as List).single as Json;
    expect([article['headword'], article['said']], ['μῆνις', 'of gods, Il. 1.1']);
    expect((await citing('1.2'))['total'], 0);
    expect((await citing('1'))['total'], 1);
  });

  test('cross-references are counted as in the text', () async {
    PackInfo counted(PackInfo i, String numbering) =>
        PackInfo.fromJson({...i.toJson(), 'numbering': numbering});
    // Psalm 51:1 of English Bibles is 51:3 in Hebrew, and Malachi 4:5 is 3:23.
    final index = importCrossReferences([
      'Ps.51.1\tMal.4.5-Mal.4.6\t7',
      'Ps.51.1\tMatt.11.14\t12',
    ], counted(info('cross', 'en', crossReferences), 'eng'));
    final hebrew = PackBuilder(info('wlc', 'hbo', 'bible'));
    for (final (ref, word) in [('PSA.51.3', 'a'), ('MAL.3.23', 'b'), ('MAL.3.24', 'c')]) {
      hebrew
        ..passage(ref)
        ..token(word);
    }
    final library = MemoryLibrary([open(index), Pack.open(hebrew.build())]);
    final command = commands.firstWhere((c) => c.name == 'crossrefs');
    final r = await command(library, {'text': 'wlc', 'ref': 'Ps 51:3'});
    expect(
      [for (final p in (r['places'] as List).cast<Json>()) (p['ref'], p['votes'], p['text'])],
      [('MAT.11.14', 12, ''), ('MAL.3.23-MAL.3.24', 7, 'b c')],
    );
    expect(command.show(r), contains('Malachi 3:23–24  (7)'));
    final few = await command(library, {'text': 'wlc', 'ref': 'Ps 51:3', 'votes': 10});
    expect(few['total'], 1);
  });

  test('commands answer with edition and licence', () async {
    final read = await run('read', {'text': 'gnt', 'ref': 'Joh 1,1-2'});
    expect([for (final p in read['passages'] as List) (p as Json)['text']], ['Ἐν ἀρχῇ', 'οὗτος.']);
    expect(read['source'], containsPair('licence', 'CC-BY-4.0'));

    final found = await run('search', {'text': 'gnt', 'query': 'lemma:αρχη'});
    expect(found['distribution'], {'JHN': 1});
    expect(((found['hits'] as List).single as Json)['matches'], ['ἀρχῇ']);
    final outside = await run('search', {'text': 'gnt', 'query': 'αρχη', 'within': 'Joh 1,2'});
    expect(outside['passages'], 0);
    expect((await run('search', {'text': 'gnt', 'query': 'αρχι~'}))['forms'], {'αρχη': 1});
    final all = await run('search', {'text': 'all', 'query': 'αρχη'});
    expect([for (final t in all['texts'] as List) (t as Json)['heading']], ['gnt']);
    expect(
      await run('search', {'text': 'gnt,gnt', 'query': 'nihil'}),
      containsPair('nothing', ['gnt', 'gnt']),
    );
    expect((await run('search', {'text': 'all', 'query': 'pos:verb'}))['skipped'], contains('gnt'));

    for (final word in ['ἀρχή', 'αρχη', 'G746', 'g0746']) {
      final e = await run('define', {'word': word});
      expect(e['entries'], hasLength(1), reason: word);
    }
    final notes = await run('notes', {'ref': 'John 1:5'});
    expect(((notes['notes'] as List).single as Json)['ref'], 'JHN.1.1-JHN.1.18');
    final quote = await run('quote', {'quote': 'εν αρχη'});
    expect([quote['ref'], quote['fidelity']], ['JHN.1.1', 'spelling']);
    expect(await run('quote', {'quote': 'arma virumque'}), containsPair('found', false));

    // Verified inline citations and incoming backlinks.
    final citer = Pack.open(
      (PackBuilder(info('treatise', 'grc', 'plain'))
            ..passage('1')
            ..token('Cf.', after: ' ')
            ..token('Joh', after: ' ')
            ..token('1,1', after: ' ')
            ..token('et', after: ' ')
            ..token('Rom.', after: ' ')
            ..token('5,12'))
          .build(),
    );
    final citLib = MemoryLibrary([await _library.open('gnt'), citer]);
    final citCmd = commands.singleWhere((c) => c.name == 'citations');
    final out = await citCmd(citLib, {'text': 'treatise', 'direction': 'out'});
    expect(out['outgoing_total'], 1);
    expect(out['unresolved'], 1);
    expect((out['outgoing'] as List).single, containsPair('to', 'gnt'));
    expect(citCmd.show(out), contains('Cites (1):'));

    final back = await citCmd(citLib, {'text': 'gnt', 'direction': 'in'});
    expect(back['incoming_total'], 1);
    expect(back['cited_by'], {'treatise': 1});
    expect(citCmd.show(back), contains('Cited by (1):'));
  });

  test('commentary lookup retains overlapping notes in print order across blocks', () async {
    MemoryLibrary volume(List<String> refs) {
      final builder = PackBuilder(info('same-id', 'en', 'commentary'));
      for (final ref in refs) {
        builder
          ..passage(ref)
          ..token('text');
      }
      return MemoryLibrary([Pack.open(builder.build())]);
    }

    final lookup = commands.singleWhere((c) => c.name == 'notes');
    Future<List<String>> query(MemoryLibrary library, String ref) async {
      final result = await lookup(library, {'ref': ref});
      return [for (final row in (result['notes'] as List).cast<Json>()) row['ref'] as String];
    }

    final first = volume([
      'JHN.1.1-JHN.3.2',
      for (var i = 1; i <= 130; i++) 'PSA.119.$i',
      'JHN.2.1~2',
      'heading',
      'JHN.2.1',
      'JHN.3.2-JHN.3.5',
    ]);
    expect(await query(first, 'John 2:1'), ['JHN.1.1-JHN.3.2', 'JHN.2.1~2', 'JHN.2.1']);
    expect(await query(first, 'John 3:2'), ['JHN.1.1-JHN.3.2', 'JHN.3.2-JHN.3.5']);
    expect(await query(first, 'Psalms 119:63-65'), ['PSA.119.63', 'PSA.119.64', 'PSA.119.65']);
    expect(await query(first, 'John 3:6'), isEmpty);
    expect(await query(volume(['JHN.3.6']), 'John 3:6'), ['JHN.3.6']);
  });

  test('compare and notes recount cited ranges across mismatched verse numbering', () async {
    Pack makePack(PackInfo meta, Map<String, String> verses) {
      final b = PackBuilder(meta);
      for (final MapEntry(:key, :value) in verses.entries) {
        b.passage(key);
        final words = value.split(' ');
        for (var i = 0; i < words.length; i++) {
          b.token(words[i], after: i + 1 < words.length ? ' ' : '');
        }
      }
      return Pack.open(b.build());
    }

    final wlc = makePack(
      PackInfo(
        id: 'wlc',
        title: 'Hebrew Bible',
        language: 'hbo',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'WLC',
        source: 'none',
        references: 'bible',
      ),
      {
        'PSA.51.1': 'לַמְנַצֵּחַ מִזְמוֹר לְדָוִד',
        'PSA.51.2': 'בְּבוֹא אֵלָיו נָתָן הַנָּבִיא',
        'PSA.51.3': 'חָנֵּנִי אֱלֹהִים כְּחַסְדֶּךָ',
        'PSA.51.4': 'הֶרֶב כַּבְּסֵנִי מֵעֲוֺנִי',
        'PSA.51.5': 'כִּי פְשָׁעַי אֲנִי אֵדָע',
        'MAL.3.19': 'כִּי הִנֵּה הַיּוֹם בָּא',
        'MAL.3.20': 'וְזָרְחָה לָכֶם שֶׁמֶשׁ צְדָקָה',
      },
    );
    final eng = makePack(
      PackInfo(
        id: 'eng',
        title: 'English Bible',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'ENG',
        source: 'none',
        references: 'bible',
        numbering: 'eng',
      ),
      {
        'PSA.51.1': 'Have mercy on me O God',
        'PSA.51.2': 'Wash me thoroughly from my iniquity',
        'PSA.51.3': 'For I know my transgressions',
        'PSA.51.4': 'Against you only have I sinned',
        'PSA.51.5': 'Behold I was brought forth in iniquity',
        'MAL.4.1': 'For behold the day is coming',
        'MAL.4.2': 'But for you the sun of righteousness shall rise',
      },
    );
    final comm = makePack(
      PackInfo(
        id: 'comm',
        title: 'Psalms Commentary',
        language: 'en',
        licence: Licence.parse('CC-BY-4.0'),
        attribution: 'Comm',
        source: 'none',
        references: 'commentary',
        numbering: 'eng',
      ),
      {
        'PSA.51.1-PSA.51.2': 'Opening plea for mercy and cleansing',
        'PSA.51.3': 'Confession of transgression',
        'PSA.51.5': 'Later verse outside the Hebrew 51:3-5 range',
        'MAL.4.1-MAL.4.2': 'Eschatological day and sun of righteousness',
      },
    );

    final lib = MemoryLibrary([wlc, eng, comm]);
    final compareCmd = commands.singleWhere((c) => c.name == 'compare');
    final notesCmd = commands.singleWhere((c) => c.name == 'notes');

    // Hebrew Ps 51:3-5 maps to English Ps 51:1-3 (NOT English 51:3-5).
    final cmpPs = await compareCmd(lib, {'ref': 'PSA.51.3-PSA.51.5', 'numbering': 'original'});
    final engPs = (cmpPs['editions'] as List).cast<Json>().singleWhere((e) => e['id'] == 'eng');
    expect(engPs['refs'], ['PSA.51.1', 'PSA.51.2', 'PSA.51.3']);
    expect(engPs['text'], contains('Have mercy on me'));
    expect(engPs['text'], isNot(contains('brought forth')));

    // Commentary in English numbering overlaps English 51:1-3, excluding 51:5.
    final notesPs = await notesCmd(lib, {'ref': 'PSA.51.3-PSA.51.5', 'numbering': 'original'});
    final psNotes = (notesPs['notes'] as List).cast<Json>();
    expect([for (final n in psNotes) n['ref']], ['PSA.51.1-PSA.51.2', 'PSA.51.3']);
    expect(psNotes.first['id'], 'comm');
    expect(psNotes.first['title'], 'Psalms Commentary');

    // Hebrew Mal 3:19-20 maps across chapter boundary to English Mal 4:1-2.
    final cmpMal = await compareCmd(lib, {'ref': 'MAL.3.19-MAL.3.20', 'numbering': 'original'});
    final engMal = (cmpMal['editions'] as List).cast<Json>().singleWhere((e) => e['id'] == 'eng');
    expect(engMal['refs'], ['MAL.4.1', 'MAL.4.2']);
    expect(engMal['text'], contains('sun of righteousness'));

    final notesMal = await notesCmd(lib, {'ref': 'MAL.3.19-MAL.3.20', 'numbering': 'original'});
    expect(
      [for (final n in (notesMal['notes'] as List).cast<Json>()) n['ref']],
      ['MAL.4.1-MAL.4.2'],
    );
  });

  test('marks are learnt from installed texts', () async {
    final marked = await run('marks', {'words': 'ουτος ην εν αρχη.'});
    final passage = (marked['passages'] as List).single as Json;
    expect(passage['text'], 'οὗτος ην ἐν ἀρχῇ.');
    expect(marked['language'], 'grc');
    expect([for (final s in marked['learnt_from'] as List) (s as Json)['licence']], ['CC-BY-4.0']);
    expect(
      showMarks(marked),
      allOf(contains('Never seen: ην'), contains('gnt (CC-BY-4.0)'), contains('Doubtful:')),
    );

    Matcher says(String text) =>
        throwsA(isA<UserError>().having((e) => e.message, 'message', contains(text)));
    await expectLater(run('marks', {}), says('Give either'));
    await expectLater(run('marks', {'words': 'α', 'ref': '1'}), says('Give either'));
    await expectLater(run('marks', {'words': 'arma'}), says('Hebrew, Arabic and Ancient Greek'));
    await expectLater(run('marks', {'words': 'arma', 'language': 'la'}), says('not to "la"'));
    await expectLater(run('marks', {'words': 'ברא'}), says('folio get wlc'));
    // A text does not teach itself.
    await expectLater(run('marks', {'text': 'gnt', 'ref': 'JHN.1.1'}), says('folio get sblgnt'));
  });

  test('an installed model marks what no text knows, and is named', () async {
    final library = _LibraryWithMarks([]);
    Future<Json> marks(Json a) => commands.firstWhere((c) => c.name == 'marks').call(library, a);
    final marked = await marks({'words': 'كتب, ولد'});
    final passage = (marked['passages'] as List).single as Json;
    expect(passage['text'], 'كَتب, وَلد');
    expect(
      [for (final w in passage['words'] as List) (w as Json)['marks']],
      ['modelled', 'modelled'],
    );
    expect(showMarks(marked), allOf(contains('By Ichkil 0.3.0'), contains('كَتب (79 %)')));
    expect(showMarks(marked), isNot(contains('Learnt from')));
    // Only for the language it was made for, and only if it is wanted.
    await expectLater(marks({'words': 'كتب', 'model': 'no'}), throwsA(isA<UserError>()));
    await expectLater(marks({'words': 'λογος'}), throwsA(isA<UserError>()));
    await expectLater(
      marks({'words': 'רבי', 'model': 'mishnah'}),
      throwsA(
        isA<UserError>().having(
          (e) => '$e',
          'text',
          contains('folio get marks-older-hebrew-rules'),
        ),
      ),
    );
    await expectLater(marks({'words': 'كتب', 'model': 'mishnah'}), throwsA(isA<UserError>()));
    // Rabbinic texts have the code of modern Hebrew.
    expect(showMarks(await marks({'words': 'ברא'})), contains('By Older Hebrew points'));
    await expectLater(
      marks({'words': 'ברא', 'model': 'marks-hebrew'}),
      throwsA(isA<UserError>().having((e) => '$e', 'text', contains('folio get marks-hebrew'))),
    );
    await expectLater(
      marks({'words': 'ברא', 'model': 'marks-arabic'}),
      throwsA(isA<UserError>().having((e) => '$e', 'text', contains('marks-older-hebrew'))),
    );
  });

  test('a model reads the words that it is sure of in place of the rules', () async {
    final library = _RulesAndModel(), rules = markModelsFor('he').first;
    final helper = helperOf(library, rules, 'he')!;
    expect(helper.id, 'marks-rabbinic-hebrew');
    // It reads Aramaic without the rules.
    expect(markModelFor(library, 'arc'), helper);
    expect(helperOf(library, helper, 'arc'), isNull);
    // The rules contain the Bible.
    expect(helperOf(library, rules, 'hbo'), isNull);
    expect(helperOf(library, helper, 'he'), isNull);
    expect(helperOf(library, null, 'he'), isNull);
    expect(helperOf(library, mishnahRules, 'he'), isNull, reason: 'they are asked for as they are');
    expect(helperOf(MemoryLibrary(const []), rules, 'he'), isNull);
    List<List<String>> texts(List<List<Reading>> read) => [
      for (final words in read) [for (final r in words) r.text],
    ];
    const given = ['אב גד', 'אב'];
    expect(texts(await readMarks(library, rules, given)), [
      ['r', 'r'],
      ['r'],
    ]);
    expect(texts(await readMarks(library, rules, given, helper: helper)), [
      ['m', 'r'],
      ['m'],
    ]);
    // Neither waits for the other.
    final together = _Together();
    expect(texts(await readMarks(together, rules, given, helper: helper)), [
      ['m', 'r'],
      ['m'],
    ]);
    final alike = [
      [Reading('r', 1), Reading('r', 1)],
    ];
    takeSure(alike, [
      [Reading('r', 0.5, weakest: 0.9), Reading('m', 0.5, weakest: 0.9)],
    ], 0.8);
    expect([for (final r in alike.single) (r.text, r.agreed)], [('r', true), ('m', false)]);
    // Texts marked by the rules alone can be marked again, and the credits name both.
    final marks = commands.singleWhere((c) => c.name == 'marks');
    Future<String> credit(String model) async =>
        showMarks(await marks.call(library, {'words': 'אב', 'language': 'he', 'model': model}));
    expect(await credit('yes'), allOf(contains('Crisp Diacritics'), contains('Guggenheimer')));
    expect(await credit(rules.id), isNot(contains('Guggenheimer')));
    final sampleHebrew = PackInfo(
      id: 'he',
      title: 'he',
      language: 'he',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'a',
      source: 's',
    );
    PackInfo marked(ModelReadings read) => PackInfo.fromJson({
      ...sampleHebrew.toJson(),
      'notes': ['A program added the vowel points or accents: ${read.readBy}'],
    });
    final pack = Pack.open(
      (PackBuilder(sampleHebrew)
            ..passage('1')
            ..token('אב'))
          .build(),
    );
    final alone = marked(await readByModel(library, rules, pack));
    final both = marked(await readByModel(library, rules, pack, helper: helper));
    expect(isMarkedWithout(alone, rules), isFalse);
    expect(isMarkedWithout(alone, rules, helper: helper), isTrue);
    expect(isMarkedWithout(both, rules, helper: helper), isFalse);
  });

  test('what a model says of its letters becomes how often it is right', () {
    for (final m in markModels) {
      double judged(double weakest) => m.judged(Reading('x', 0.3, weakest: weakest)).share;
      // Those that are compared with the texts keep the share of the whole word.
      expect(m.measured.isEmpty, m.surer || m.rules || m.experimental, reason: m.id);
      if (m.measured.isEmpty) {
        expect(judged(0.95), m.experimental ? 0.0 : 0.3, reason: m.id);
        continue;
      }
      var before = 0.0;
      for (var i = 0; i <= 100; i++) {
        final share = judged(i / 100);
        expect(share, inInclusiveRange(before, 0.99), reason: m.id);
        before = share;
      }
      expect(before, greaterThan(sureShare), reason: m.id);
      for (final (said, right) in m.measured) {
        expect(judged(said), closeTo(right, 1e-9), reason: m.id);
      }
      expect(m.judged(Reading('x', 0.3)).share, 0.3);
    }
    // Ichkil was made to give no letter more than about 0.9.
    expect(markModels.first.judged(Reading('x', 0.4, weakest: 0.9)).share, greaterThan(sureShare));
  });

  test('what a program misread is corrected in a copy', () async {
    Pack text(String id, String words, int times) {
      final builder = PackBuilder(
        PackInfo(
          id: id,
          title: 'Title of $id',
          language: 'de',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'By $id',
          source: 'none',
          references: 'plain',
        ),
      )..passage('1');
      for (var i = 0; i < times; i++) {
        for (final w in words.split(' ')) {
          builder.token(w, after: ' ');
        }
      }
      return Pack.open(builder.build());
    }

    const said = 'daß die Tugend lehrbar ist sprach er weiß muß';
    final library = MemoryLibrary([
      text('known', said, 15000),
      text('few', said, 10),
      text('scan', '$said dafs er spracli weifs mufs', 60),
    ]);
    Future<Json> correct(Json a) =>
        commands.firstWhere((c) => c.name == 'correct').call(library, {'text': 'scan', ...a});
    await expectLater(
      correct({'from': 'few'}),
      throwsA(isA<UserError>().having((e) => e.message, 'message', contains('there are 90'))),
    );
    final done = await correct({});
    expect(done['stored'], 'scan-corrected');
    expect(done['corrected'], 240);
    expect((done['most_often'] as List).first, containsPair('times', 60));
    final made = await library.open('scan-corrected');
    expect(made.passageText(0), contains('muß daß er sprach weiß muß'));
    expect(made.token(9)[misreadLayer], 'dafs');
    expect((await library.open('scan')).passageText(0), contains('dafs er spracli weifs'));
    // What was corrected by a program teaches nothing, unless it is asked for.
    expect((await correct({'id': 'again'}))['learnt_from'], ['known', 'few']);
  });

  test('expand writes out abbreviations by other Latin texts', () async {
    Pack text(String id, String line, int times, [String language = 'la']) {
      final builder = PackBuilder(
        PackInfo(
          id: id,
          title: id,
          language: language,
          licence: Licence.parse('CC0-1.0'),
          attribution: 'test',
          source: 'none',
          references: 'plain',
        ),
      );
      for (var i = 0; i < times; i++) {
        builder.passage('${i + 1}');
        line.split(' ').forEach(builder.token);
      }
      return Pack.open(builder.build());
    }

    final library = MemoryLibrary([
      text('known', 'nam universum est contractum maximum et non reperitur alibi', 12000),
      text('few', 'universum est contractum', 10),
      text('old', 'vniuersũ est cõtractũ', 2),
      text('other', 'das ist', 2, 'de'),
    ]);
    Future<Json> expand(Json a) => commands.firstWhere((c) => c.name == 'expand').call(library, a);
    final done = await expand({'text': 'old', 'from': 'all', 'limit': 3});
    expect([done['changed'], done['more']], [4, 1]);
    expect(done['learnt_from'], ['known', 'few']);
    expect((done['changes'] as List).first, containsPair('after', 'vniuersum'));
    final made = await library.open('old');
    expect(made.passageText(0).trim(), 'vniuersũ est cõtractũ');
    expect(made.token(2)[editionLayer], 'contractum');
    Matcher refuses(String why) =>
        throwsA(isA<UserError>().having((e) => e.message, 'message', contains(why)));
    await expectLater(expand({'text': 'old', 'from': 'few'}), refuses('there are 30'));
    await expectLater(expand({'text': 'other', 'from': 'all'}), refuses('for Latin'));
    await expectLater(
      expand({'text': 'old', 'from': 'all', 'spelling': 'form\tedition\n'}),
      refuses('either'),
    );
  });

  test('a model reads the doubtful words of a whole text', () async {
    PackInfo info(String id) => PackInfo(
      id: id,
      title: 'Title of $id',
      language: 'ar',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'By $id',
      source: 'none',
      references: 'plain',
    );
    Pack text(String id, String words) {
      final builder = PackBuilder(info(id))..passage('1');
      for (final w in words.split(' ')) {
        builder.token(w, after: w == 'وَ' || w == 'و' ? '' : ' ');
      }
      return Pack.open(builder.build());
    }

    final library = _LibraryWithMarks([
      text('source', 'قَرَأَ كِتَابُ مَنْ كِتَابِ فِي كِتَابُ لَا وَ كَتَبَ'),
      text('bare', 'كتاب و كتب كتابِ ولد'),
    ]);
    Future<Json> call(String name, Json a) =>
        commands.firstWhere((c) => c.name == name).call(library, a);
    Future<String> read() async =>
        ((((await call('read', {'text': 'bare', 'ref': '1', 'marks': 'yes'}))['passages'] as List)
                    .single
                as Json)['marked']
            as String);

    final alone = await call('add-marks', {'text': 'bare', 'model': 'no'});
    expect(alone['by_model'], isNull);
    var pack = await library.open('bare');
    expect(isMarkedWithout(pack.info, markModels.first), isTrue);
    expect(await read(), 'كِتَابُ وَكَتَبَ كِتَابِ ولد');
    expect(AddedMarks.of(pack, 0)!.others, hasLength(1));

    final done = await call('add-marks', {'text': 'bare'});
    expect(done['by_model'], greaterThan(0));
    pack = await library.open('bare');
    expect(isMarkedWithout(pack.info, markModels.first), isFalse);
    // Before, all that the model read was doubtful. Such a text can be done again.
    final before = PackInfo.fromJson({
      ...pack.info.toJson(),
      'notes': [for (final n in pack.info.notes) n.replaceFirst(', with measured certainty', '')],
    });
    expect(isMarkedWithout(before, markModels.first), isTrue);
    expect(shownWord(pack, 4), 'وَلد');
    expect(AddedMarks.of(pack, 4)!.byModel, isTrue);
    expect(AddedMarks.of(pack, 4)!.share, 0.79);
    expect(AddedMarks.of(pack, 4)!.others, [('وُلد', 0.0)]);
    // What a reader has chosen stays when the marks are added again.
    await library.store(withReading(pack, [4], 'وُلد'));
    await call('add-marks', {'text': 'bare'});
    pack = await library.open('bare');
    expect(shownWord(pack, 4), 'وُلد');
    expect(AddedMarks.of(pack, 4)!.chosen, isTrue);
    // So a reader does it here.
    final choose = commands.firstWhere((c) => c.name == 'choose-reading');
    Future<String> chosen(Json a) async =>
        choose.show(await call('choose-reading', {'text': 'bare', 'ref': '1', ...a}));
    expect(await chosen({}), contains('1  وُلد (chosen), or وَلد'));
    expect(await chosen({'reading': 'وَلد'}), 'وَلد is now shown at 1 place of bare.');
    expect(shownWord(await library.open('bare'), 4), 'وَلد');
    await expectLater(chosen({'reading': 'وِلد'}), throwsA(isA<UserError>()));
    await expectLater(chosen({'reading': 'وُلد', 'which': 2}), throwsA(isA<UserError>()));
    final shown = await call('marks', {'words': 'ولد'});
    expect(showMarks(shown), contains('وَلد (79 %), or وُلد (by the model)'));
    expect(pack.searchLayers, allOf(contains('marked'), isNot(contains('marks'))));
  });

  test('marks are added to a whole text and stay apart from it', () async {
    PackInfo own(String id, String language) => PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse(id == 'edition' ? 'CC-BY-SA-4.0' : 'CC0-1.0'),
      attribution: 'By $id',
      source: 'none',
    );
    Uint8List text(String id, List<List<String>> passages) {
      final pack = PackBuilder(own(id, 'hbo'));
      for (final (i, words) in passages.indexed) {
        pack.passage('${i + 1}');
        for (final w in words) {
          pack.token(w, after: w == 'ו' || w == 'וְ' ? '' : ' ');
        }
      }
      return pack.build();
    }

    final library = MemoryLibrary([
      for (final bytes in [
        text('edition', [
          for (var i = 0; i < 9; i++)
            ['בָּרָא', 'אֱלֹהִים', 'אֵת', 'הַשָּׁמַיִם', 'וְ', 'אֵת', 'הָאָרֶץ'],
          ['דָּבָר', 'טוֹב'],
          ['דֶּבֶר', 'כָּבֵד'],
          // Enough other words that five in a row are no chance.
          for (var i = 0; i < 300; i++)
            [
              for (var j = 0; j < 10; j++)
                'זַ${String.fromCharCodes([0x5E0 + i % 9, 0x5D0 + i ~/ 9 % 9, 0x5D0 + i ~/ 81, 0x5D0 + j])}',
            ],
        ]),
        // Quoted without its first word; "and" is a token of its own.
        text('bare', [
          ['אלהים', 'את', 'השמים', 'ו', 'את', 'הארץ'],
          ['מחשב', 'דבר', 'טוב', 'דבר'],
        ]),
        text('chosen', [
          ['דבר', 'טוב'],
        ]),
      ])
        Pack.open(bytes),
    ]);
    Future<Json> call(String name, Json a) =>
        commands.firstWhere((c) => c.name == name)(library, a);
    Matcher says(String text) =>
        throwsA(isA<UserError>().having((e) => e.message, 'message', contains(text)));
    await expectLater(
      call('read', {'text': 'bare', 'ref': '1', 'marks': 'yes'}),
      says('add-marks bare'),
    );
    await expectLater(call('add-marks', {'text': 'edition'}), says('with marks already'));

    final done = await call('add-marks', {'text': 'bare', 'from': 'edition'});
    expect(done, containsPair('words', 10));
    expect(done, containsPair('quoted', 6));
    expect(done, containsPair('chosen', 3));
    expect(done, containsPair('unknown', 1));
    final read = await call('read', {'text': 'bare', 'ref': '1', 'marks': 'yes'});
    final passage = (read['passages'] as List).single as Json;
    expect(passage['text'], 'אלהים את השמים ואת הארץ');
    expect(passage['marked'], compose('אֱלֹהִים אֵת הַשָּׁמַיִם וְאֵת הָאָרֶץ'));

    final shown = commands.firstWhere((c) => c.name == 'read').show(read);
    expect(shown, contains(compose('אֱלֹהִים אֵת הַשָּׁמַיִם וְאֵת הָאָרֶץ')));
    final second = await call('read', {'text': 'bare', 'ref': '2', 'marks': 'yes'});
    expect(((second['passages'] as List).single as Json)['doubtful'], contains(compose('דָּבָר')));

    final pack = await library.open('bare');
    // A file has them only if wished, and says then who added them.
    for (final format in ['text', 'html', 'markdown', 'tei', 'jsonl']) {
      final with_ = utf8.decode(exportText(pack, format, marks: true));
      final without = utf8.decode(exportText(pack, format));
      expect(with_, contains(compose('הַשָּׁמַיִם')), reason: format);
      // Lines of JSON are bare data, without any credits.
      if (format != 'jsonl') expect(with_, contains('A program added the vowel points'));
      expect(without, contains('השמים'), reason: format);
      expect(without, isNot(contains('A program added')), reason: format);
    }
    // What was copied from an edition has its licence, too.
    expect(pack.info.licence.id, 'CC-BY-SA-4.0');
    expect(pack.info.attribution, 'By bare; marks: By edition');
    expect(hasAddedMarks(pack.info), isTrue);
    expect(lacksMarks(pack), isTrue);
    final quoted = AddedMarks.of(pack, 0)!, unknown = AddedMarks.of(pack, 6)!;
    expect((quoted.edition, quoted.ref, quoted.share), ('edition', '1', null));
    expect((unknown.unknown, shownWord(pack, 6)), (true, 'מחשב'));
    final chosen = AddedMarks.of(pack, 7)!;
    expect(chosen.doubtful, isTrue);
    expect(chosen.others.single.$1, compose('דֶּבֶר'));
    expect(shownWord(pack, 7, marks: false), 'דבר');
    // The words are found as before.
    expect(Query.parse('דבר').run(pack), hasLength(1));

    await call('add-marks', {'text': 'chosen', 'from': 'edition'});
    expect((await library.open('chosen')).info.licence.id, 'CC0-1.0');
    // Once more changes nothing.
    await call('add-marks', {'text': 'bare', 'from': 'edition'});
    expect((await library.open('bare')).info.notes, pack.info.notes);
    expect((await library.open('bare')).info.attribution, pack.info.attribution);
  });

  test('case endings are also left out of a text beside another', () async {
    final greek = open(importVerseLines('ὁ λόγος', 'JHN 1:1', info('el', 'grc', 'bible')));
    final arabic = Pack.open(
      (PackBuilder.from(
        open(importVerseLines('الْكَلِمَةُ هُوَ', 'JHN 1:1', info('ar', 'ar', 'bible'))),
      )..layer(linkLayer('el'), ['1', ''])).build(),
    );
    final library = MemoryLibrary([greek, arabic]);
    Future<Json> passage(String command) async {
      final result = await commands.firstWhere((c) => c.name == command)(library, {
        'text': 'el',
        'ref': 'JHN.1.1',
        'with': 'ar',
        'case_endings': 'no',
      });
      return (result['passages'] as List).single as Json;
    }

    const wanted = 'الْكَلِمَة هُوَ';
    expect(((await passage('read'))['aligned'] as List).single, containsPair('beside', wanted));
    final inter = await passage('interlinear');
    expect(inter['translation'], wanted);
    expect([
      for (final w in inter['words'] as List) (w as Json)['translation'],
    ], contains('الْكَلِمَة'));
    for (final layout in ExportLayout.values) {
      final file = utf8.decode(
        exportText(greek, 'text', beside: [arabic], layout: layout, caseEndings: false),
      );
      expect(file, contains('الْكَلِمَة'), reason: layout.name);
      expect(file, isNot(contains('الْكَلِمَةُ')), reason: layout.name);
    }
  });

  test('the renderings of a word are counted, with places', () async {
    final source = open(
      importPlain('λόγος ἦν\n\nτὸν λόγον εἶπεν\n\nοὗτος', info('gr', 'grc', 'plain')),
    );
    final made = PackBuilder(info('la', 'la', 'plain'));
    for (final (i, words) in const [
      [('Verbum', '1'), ('erat', '2')],
      [('sermonem', '2'), ('dixit', '3')],
      [('hic', '1')],
    ].indexed) {
      made.passage(source.refs[i]);
      for (final (word, link) in words) {
        made.token(word, layers: {linkLayer('gr'): link});
      }
    }
    final library = MemoryLibrary([source, Pack.open(made.build())]);
    final renderings = commands.firstWhere((c) => c.name == 'renderings');
    await expectLater(
      renderings(library, {'text': 'gr', 'word': 'λόγου'}),
      throwsA(isA<UserError>().having((e) => '$e', 'text', contains('does not stand in'))),
    );
    final r = await renderings(library, {'text': 'gr', 'word': 'λόγον'});
    expect((r['places'], r['linked']), (2, 2));
    expect([for (final w in r['renderings'] as List) (w as Json)['text']], ['verbum', 'sermonem']);
    expect(renderings.show(r), contains('verbum  (${source.refs[0]})'));
    await expectLater(
      renderings(library, {'text': 'la', 'word': 'verbum', 'with': 'nothing'}),
      throwsA(isA<UserError>()),
    );
  });

  test('marks that a word has already are not in doubt', () async {
    final library = MemoryLibrary([
      open(
        importPlain(
          'بَيْتُ وَبَيْتُ قَلَمُ وَقَلَمُ كِلَابُ وَكِلَابُ كِتَابُ',
          info('ed', 'ar', 'plain'),
        ),
      ),
    ]);
    Future<String> marks(String words) async {
      final command = commands.firstWhere((c) => c.name == 'marks');
      return command.show(await command(library, {'words': words, 'from': 'ed'}));
    }

    expect(await marks('وكتاب'), contains('Doubtful'));
    expect(await marks('وَكِتَابُ'), isNot(contains('Doubtful')));
  });

  test(
    'Arabic case endings can be omitted in read, interlinear, marks, and export (FD-5a)',
    () async {
      PackInfo arInfo(String id) => PackInfo(
        id: id,
        title: id,
        language: 'ar',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'By $id',
        source: 'none',
      );
      Uint8List arPack(String id, List<String> words) {
        final b = PackBuilder(arInfo(id))..passage('1');
        for (final (i, w) in words.indexed) {
          b.token(w, after: i + 1 == words.length ? '' : ' ');
        }
        return b.build();
      }

      final edBytes = arPack('ar-ed', ['الْحَمْدُ', 'لِلّٰهِ', 'رَبِّ', 'الْعَالَمِينَ']);
      final bareBytes = arPack('ar-bare', ['الحمد', 'لله', 'رب', 'العالمين']);
      final library = MemoryLibrary([Pack.open(edBytes), Pack.open(bareBytes)]);
      Future<Json> call(String name, Json a) =>
          commands.firstWhere((c) => c.name == name)(library, a);

      await call('add-marks', {'text': 'ar-bare', 'from': 'ar-ed'});
      final marked = await library.open('ar-bare');

      // Export with caseEndings: false strips final Arabic case vowels across formats.
      final plainNoCase = utf8.decode(exportText(marked, 'text', marks: true, caseEndings: false));
      expect(plainNoCase, contains('الْحَمْد لِلّٰه رَبّ الْعَالَمِين'));
      expect(plainNoCase, isNot(contains('الْحَمْدُ')));
      final teiNoCase = utf8.decode(exportText(marked, 'tei', marks: true, caseEndings: false));
      expect(teiNoCase, contains('الْحَمْد'));
      expect(teiNoCase, isNot(contains('الْحَمْدُ')));

      // Interlinear export honors caseEndings in both text and transliteration.
      final wordsWithCase = utf8.decode(
        exportText(marked, 'html', layout: ExportLayout.words, marks: true),
      );
      expect(wordsWithCase, contains('al-ḥamdu'));
      final wordsNoCase = utf8.decode(
        exportText(marked, 'html', layout: ExportLayout.words, marks: true, caseEndings: false),
      );
      expect(wordsNoCase, contains('al-ḥamd'));
      expect(wordsNoCase, isNot(contains('al-ḥamdu')));

      // Commands: read, interlinear, and marks honor case_endings: 'no'.
      final readNoCase = await call('read', {
        'text': 'ar-bare',
        'ref': '1',
        'marks': 'yes',
        'case_endings': 'no',
      });
      final readPassage = (readNoCase['passages'] as List).single as Json;
      expect(readPassage['marked'], 'الْحَمْد لِلّٰه رَبّ الْعَالَمِين');

      // Also works on natively vocalised Arabic texts without marks=yes.
      final readNativeNoCase = await call('read', {
        'text': 'ar-ed',
        'ref': '1',
        'case_endings': 'no',
      });
      expect(
        ((readNativeNoCase['passages'] as List).single as Json)['text'],
        'الْحَمْد لِلّٰه رَبّ الْعَالَمِين',
      );

      final inter = await call('interlinear', {
        'text': 'ar-bare',
        'ref': '1',
        'marks': 'yes',
        'case_endings': 'no',
      });
      final words = ((inter['passages'] as List).single as Json)['words'] as List;
      expect((words.first as Json)['marked'], 'الْحَمْد');
      expect((words.first as Json)['transliteration'], 'al-ḥamd');

      final restoredNoCase = await call('marks', {
        'words': 'الحمد لله',
        'from': 'ar-ed',
        'case_endings': 'no',
      });
      expect(((restoredNoCase['passages'] as List).single as Json)['text'], 'الْحَمْد لِلّٰه');

      // FD-7: readings that differ only in Arabic case endings merge when case_endings is no.
      final caseEdBytes = PackBuilder(
        PackInfo(
          id: 'ar-cases',
          title: 'Arabic cases',
          language: 'ar',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'test',
          source: 'test',
        ),
      );
      for (var i = 1; i <= 5; i++) {
        caseEdBytes
          ..passage('$i')
          ..token('قَالَ', after: ' ')
          ..token('كِتَابٌ');
        caseEdBytes
          ..passage('${i + 5}')
          ..token('قَالَ', after: ' ')
          ..token('كِتَابٍ');
      }
      final caseBareBytes =
          PackBuilder(
              PackInfo(
                id: 'ar-cases-bare',
                title: 'Arabic cases bare',
                language: 'ar',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'test',
                source: 'test',
              ),
            )
            ..passage('1')
            ..token('كتاب');
      final caseEdPack = Pack.open(caseEdBytes.build());
      final caseLib = MemoryLibrary([
        caseEdPack,
        Pack.open(addMarks(Pack.open(caseBareBytes.build()), [caseEdPack])),
      ]);
      Future<Json> callCase(String name, Json a) =>
          commands.firstWhere((c) => c.name == name)(caseLib, a);

      final marksWithCase = await callCase('marks', {'words': 'كتاب', 'from': 'ar-cases'});
      final wordWithCase =
          (((marksWithCase['passages'] as List).single as Json)['words'] as List).single as Json;
      expect(wordWithCase['doubtful'], isTrue);
      expect((wordWithCase['other'] as List).length, 1);

      final marksNoCase = await callCase('marks', {
        'words': 'كتاب',
        'from': 'ar-cases',
        'case_endings': 'no',
      });
      final wordNoCase =
          (((marksNoCase['passages'] as List).single as Json)['words'] as List).single as Json;
      expect(wordNoCase['text'], 'كِتَاب');
      expect(wordNoCase['share'] as num, greaterThanOrEqualTo(sureShare));
      expect(wordNoCase['doubtful'], isNull);
      expect(wordNoCase['other'], isNull);

      final readCasesYes = await callCase('read', {
        'text': 'ar-cases-bare',
        'ref': '1',
        'marks': 'yes',
      });
      expect(((readCasesYes['passages'] as List).single as Json)['doubtful'], isNotEmpty);

      final readCasesNo = await callCase('read', {
        'text': 'ar-cases-bare',
        'ref': '1',
        'marks': 'yes',
        'case_endings': 'no',
      });
      expect(((readCasesNo['passages'] as List).single as Json)['doubtful'], isEmpty);

      // CLI export --marks=yes --case-endings=no
      final temp = Directory.systemTemp.createTempSync('folio_export_marks_');
      addTearDown(() => temp.deleteSync(recursive: true));
      final folder = FolderLibrary(temp)
        ..save('ar-bare', addMarks(Pack.open(bareBytes), [Pack.open(edBytes)]));
      // Commands of both kinds take the option in either spelling.
      for (final option in ['--case-endings', '--case_endings']) {
        final outPath = '${temp.path}/$option.txt';
        expect(
          await runCli([
            'export',
            'ar-bare',
            '--marks=yes',
            '$option=no',
            '--out=$outPath',
          ], library: folder),
          0,
        );
        final exported = File(outPath).readAsStringSync();
        expect(exported, contains('الْحَمْد لِلّٰه رَبّ الْعَالَمِين'));
        expect(exported, isNot(contains('الْحَمْدُ')));
        expect(await runCli(['read', 'ar-bare', '1', '$option=no'], library: folder), 0);
        expect(await runCli(['read', 'ar-bare', '1', '$option=perhaps'], library: folder), 2);
      }
    },
  );

  test('works of the collections are found', () async {
    final all = await run('works', {});
    expect([for (final c in all['collections'] as List) (c as Json)['id']], contains('glaux'));
    final ion = await run('works', {'query': 'Plato Ion', 'collection': 'perseus-greek'});
    expect([
      for (final w in ion['works'] as List) (w as Json)['id'],
    ], contains('tlg0059.tlg027.perseus-grc2'));
    final some = await run('works', {'collection': 'glaux', 'language': 'grc', 'limit': 2});
    expect((some['works'] as List).length, 2);
    expect(some['more'], greaterThan(1000));
    expect(await run('works', {'query': 'xyzzy'}), {'works': <Object?>[]});
    expect(() => run('works', {'collection': 'no'}), throwsA(isA<UserError>()));
  });

  test('the corpus leads from an author to works, languages and texts', () async {
    final all = await run('corpus', {'limit': 2});
    expect([for (final a in all['authors'] as List) (a as Json)['author']], ['Bible', "Qur'an"]);
    expect(all['more'], greaterThan(1000));

    // Plato, though there is a Plato Comicus.
    final plato = await run('corpus', {'query': 'platon'});
    final republic = (plato['works'] as List).cast<Json>().singleWhere(
      (w) => w['title'] == 'Republic',
    );
    expect((republic['languages'] as Json).keys, containsAll(['grc', 'de', 'en']));
    // Between a language and its texts stands who translated them.
    final ion = await run('corpus', {'query': 'plato ion'});
    final german = (ion['languages'] as List).cast<Json>().singleWhere(
      (l) => l['language'] == 'de',
    );
    expect(
      {for (final t in german['texts'] as List) (t as Json)['translator']},
      {'Friedrich Schleiermacher'},
    );
    expect(showCorpus(ion), contains('\nde\n translated by Friedrich Schleiermacher\n'));
    // A work in a collective volume, with the place where it begins.
    final agnellus = await run('corpus', {'query': 'agnellus liber pontificalis'});
    expect(showCorpus(agnellus), contains('from 265'));
    // Whoever is no author, and in no title, may be a translator.
    final scorso = await run('corpus', {'query': 'francesco scorso'});
    expect(showCorpus(scorso), contains('Theophanes Cerameus'));

    // By the title of a translation, and in one language.
    final odes = await run('corpus', {'query': 'horace odes', 'language': 'la'});
    expect(odes['title'], 'Carmina');
    final latin = (odes['languages'] as List).cast<Json>().single;
    expect(latin['language'], 'la');
    expect([
      for (final t in latin['texts'] as List) (t as Json)['id'],
    ], containsAll(['phi0893.phi001.perseus-lat2', 'latin-library.horace-carm']));
    final none = await run('corpus', {'query': 'horace odes', 'language': 'cop'});
    expect(none['works'], isEmpty);
    expect(none['only_in'], containsAll(['la', 'en']));

    // A volume with other works says where this one begins in it.
    final joseph = await run('corpus', {'query': 'philo de josepho'});
    final volume = [
      for (final l in joseph['languages'] as List) ...(l as Json)['texts'] as List,
    ].cast<Json>().singleWhere((t) => t['id'] == 'ogl.philo-4');
    expect(volume['begins_at'], 'VOL._IV..2.head1');
    expect(showCorpus(joseph), contains('with other works; from VOL._IV..2.head1'));

    // Without an author, and what the user has.
    final mark = await run('corpus', {'query': 'gospel of mark'});
    expect((mark['author'], mark['title']), ('Bible', 'Mark'));
    expect(await run('corpus', {'query': 'xyzzy'}), {'works': <Object?>[]});
    // The language is said beside every one, for the terminal.
    expect(showCorpus(odes), contains('\nla\n'));
    expect(showCorpus(none), contains('only in: '));
  });

  test('Guide edition discovery agrees across browsing, CLI and MCP in both directions', () async {
    Set<String> ids(Json row) => {
      for (final l in (row['languages']! as List).cast<Json>())
        for (final t in (l['texts']! as List).cast<Json>()) t['id']! as String,
    };
    const weiss = 'maimonides-guide-weiss';
    const latin = 'maimonides-dux-munich-clm-7936b';
    const buxtorf = 'dataset-etext.buxtorf-1629';
    final snapshot = decodeReaderIndex(
      Uint8List.fromList(
        gzip.encode(
          utf8.encode(
            [
              'crispfolio-reader-index-v2\t${'a' * 40}\t${'b' * 40}',
              'dataset-etext\t$buxtorf\tla\t1\tMoses Maimonides\tGuide for the Perplexed\t'
                  'Johann Buxtorf, Doctor perplexorum (1629)',
            ].join('\n'),
          ),
        ),
      ),
    );
    setReaderIndexLoader((id) async => snapshot[id]);
    addTearDown(() => setReaderIndexLoader(null));
    final germanResult = await run('editions', {'text': weiss, 'published': 'no'});
    final latinResult = await run('editions', {'text': latin, 'published': 'no'});
    expect(ids(germanResult), ids(latinResult));
    expect(ids(germanResult), ids(await run('editions', {'text': buxtorf, 'published': 'no'})));
    expect(ids(germanResult), ids(await run('corpus', {'query': weiss})));
    expect((await findEntry(buxtorf))?.info().id, buxtorf);
    expect(
      ids(germanResult),
      containsAll([
        weiss,
        latin,
        buxtorf,
        'otzar-etext-a.guide-munk-1856-jrb',
        'guide-arabic-munk-draft',
        'sefaria-classics.guide-for-the-perplexed',
        'judaica-etext-a.sefaria-tc-b3d4934366b6-fr',
      ]),
    );
    final response =
        jsonDecode(
              (await McpServer(_library).handle(
                jsonEncode({
                  'jsonrpc': '2.0',
                  'id': 42,
                  'method': 'tools/call',
                  'params': {
                    'name': 'find_editions',
                    'arguments': {'text': weiss, 'published': 'no'},
                  },
                }),
              ))!,
            )
            as Json;
    expect((response['result'] as Json)['structuredContent'], germanResult);
    final french = await run('editions', {'text': latin, 'language': 'fr', 'published': 'no'});
    expect(ids(french), {'judaica-etext-a.sefaria-tc-b3d4934366b6-fr'});
  });

  test('a search takes all installed books of a work', () async {
    Pack book(String id, String title, String words) => Pack.open(
      (PackBuilder(
              PackInfo.fromJson({
                'id': id,
                'title': title,
                'author': 'Varro',
                'language': 'la',
                'licence': 'CC0-1.0',
                'attribution': 'A',
                'source': 'none',
                'references': 'plain',
              }),
            )
            ..passage('1')
            ..token(words))
          .build(),
    );
    final library = MemoryLibrary([
      book('latin-library.varro-ll10', 'Lingua Latina X', 'verbum'),
      book('latin-library.varro-ll9', 'Lingua Latina VIIII', 'verbum'),
      book('own.varro', 'Res rusticae', 'verbum'),
    ]);
    Future<Json> search(String text) =>
        commands.singleWhere((c) => c.name == 'search')(library, {'text': text, 'query': 'verbum'});
    List<Object?> found(Json r) => [for (final t in r['texts'] as List) (t as Json)['heading']];
    expect(found(await search('varro lingua latina')), ['Lingua Latina VIIII', 'Lingua Latina X']);
    expect(found(await search('varro')), hasLength(3));
    expect((await search('own.varro'))['passages'], 1);
    // There are such works, but none is here.
    expect(() => search('plato republic'), throwsA(isA<UserError>()));
  });

  test('every result can be shown and sent as JSON', () async {
    final arguments = <String, Json>{
      'texts': <String, Object?>{},
      'works': {'query': 'plato ion'},
      'corpus': {'query': 'plato ion'},
      'editions': {'text': 'maimonides-guide-weiss', 'published': 'no'},
      'edition-concordance': {
        'concordance': 'eckhart',
        'from': 'dw',
        'to': 'pfeiffer',
        'ref': 'DW 52',
      },
      'read': {'text': 'gnt', 'ref': 'JHN.1'},
      'search': {'text': 'gnt', 'query': 'εν'},
      'kwic': {'text': 'gnt', 'word': 'λόγος'},
      'aggregate': {'text': 'gnt'},
      'sketch': {'text': 'gnt', 'word': 'ἀρχή'},
      'sketch-diff': {'text': 'gnt', 'word': 'ἀρχή', 'other': 'λόγος'},
      'textometry': {'text': 'gnt'},
      'keyness': {'text': 'gnt', 'reference': 'gnt'},
      'thesaurus': {'text': 'gnt', 'word': 'ἀρχή'},
      'trends': {'text': 'gnt', 'words': 'ἀρχή,λόγος', 'segments': 3},
      'ngrams': {'text': 'gnt', 'n': 2, 'min_freq': 1},
      'stylometry': {'text': 'gnt', 'by_part': 'yes', 'mfw': 10},
      'concordance': {'text': 'gnt', 'query': 'λόγος', 'sort': 'right1'},
      'vocab-growth': {'text': 'gnt', 'steps': 4},
      'research': {'recipe': '{"version":1,"text":"gnt","steps":[{"op":"coverage"}]}'},
      'reuse': {'text': 'gnt'},
      'citation-graph': {'text': 'gnt'},
      'collate-multi': {'text': 'gnt,gnt'},
      'stemma': {'text': 'apparatus'},
      'publish': {'text': 'apparatus'},
      'correct-token': {'text': 'gnt', 'token': 0},
      'annotate-apparatus': {
        'text': 'gnt',
        'stream': 'commentary',
        'body': 'Editorial note',
        'token': 0,
      },
      'eval-ud': {'predicted': 'gnt', 'gold': 'gnt'},
      'matrix': {'text': 'gnt'},
      'tei-extract': {'text': 'gnt', 'selector': 'cit'},
      'tei-network': {'text': 'gnt'},
      'stemma-diagnostics': {'text': 'apparatus'},
      'study-benchmark': {'suite': 'builtin', 'timings': 'no'},
      'study-scale': {'scales': '1000', 'samples': 3, 'check_cancel': 'yes'},
      'study-diff': {
        'baseline': '{"tables":{"checks":[{"id":"c1","passed":true,"actual":1}]}}',
        'candidate': '{"tables":{"checks":[{"id":"c1","passed":true,"actual":1}]}}',
      },
      'reuse-budget': {'dataset': 'builtin', 'external': 'builtin', 'budget': 8},
      'commentary-map': {'action': 'list'},
      'quran': {'ref': '1:1', 'presets': 'yes'},
      'tafsir': {'ref': '1:1'},
      'qiraat': {'readers': 'yes'},
      'quran-witnesses': {'year_ce': 700},
      'quran-parallels': {'ref': '5:32'},
      'mutashabihat': {'ref': '1:1'},
      'tajwid': {'arabic': 'مِنْ بَعْدِ'},
      'isnad': {'arabic': 'حدثنا محمد عن مجاهد عن ابن عباس'},
      'quran-research': {'ref': '1:1'},
      'semitic-cognates': {
        'text_a': 'قرآن فرقان صلاة',
        'lang_a': 'ar',
        'text_b': 'ܩܪܝܢܐ ܦܘܪܩܢܐ ܨܠܘܬܐ',
        'lang_b': 'syr',
      },
      'intertext-discover': {'query': 'seven sleepers in the cave ephesus'},
      'intertext-graph': {'ref': '112:1'},
      'word': {'text': 'gnt', 'ref': 'JHN.1.1'},
      'define': {'word': 'ἀρχή'},
      'compact-define': {'word': 'كتب', 'field': 'root', 'dictionary': 'arabic-chainbank-v1.3'},
      'variants': {'text': 'gnt', 'within': 'JHN.1.1'},
      'states': {'text': 'apparatus', 'state': 'B', 'ref': '1'},
      'arose': {'text': 'apparatus', 'ref': '1', 'reading': 'c', 'from': 'b'},
      'family': {'text': 'apparatus'},
      'compare': {'ref': 'JHN.1.1'},
      'notes': {'ref': 'JHN.1.1'},
      'attested': {'text': 'gnt', 'ref': 'JHN.1.1'},
      'crossrefs': {'text': 'gnt', 'ref': 'JHN.1.1'},
      'quote': {'quote': 'εν αρχη'},
      'citations': {'text': 'gnt'},
      'screen': {'text': 'gnt'},
      'expand': {'text': 'gnt'},
      'collate': {'text': 'gnt', 'witness': 'gnt'},
      'witness': {'text': 'apparatus', 'transcript': 'apparatus', 'sign': 'C'},
      'reading': {
        'text': 'apparatus',
        'ref': '1',
        'words': 'b',
        'reading': 'd',
        'witnesses': 'D E',
      },
      'interlinear': {'text': 'gnt', 'ref': 'JHN.1.1'},
      'marks': {'words': 'εν αρχη'},
      'syntax': {'text': 'tree', 'ref': '1'},
      'parallels': {'text': 'gnt'},
      'words': {'text': 'gnt'},
      'align': {'text': 'gnt', 'translation': 'gnt-de'},
      'aids': {'text': 'gnt'},
      'check': {'text': 'gnt', 'translation': 'gnt-de'},
      'phrases': {'text': 'gnt'},
      'lexicon': {'language': 'grc'},
      'study': {'text': 'gnt', 'word': 'λόγος'},
      'paradigm': {'text': 'gnt', 'word': 'λόγος'},
      'inspect': {'language': 'ar', 'words': 'الكتاب'},
      'metre': {'text': 'gnt', 'ref': 'JHN.1.1'},
      'themes': <String, Object?>{},
      'terms': {'query': 'intellect'},
      'identity': {'query': 'Maimonides'},
      'quotations': {'text': 'gnt', 'source': 'gnt'},
      'shelfmarks': {'references': 'SCTA|Paris, BnF, MS lat. 15880|w1;DRCS|BnF lat. 15880|w2'},
      'reception': {'query': 'Dux neutrorum'},
      'diplomatic': {'text': 'gnt', 'ref': 'John.1.1'},
      'historical-dict': {'query': 'Lewis & Short'},
      'topics': {'query': 'creation'},
      'alignment-export': {'text': 'gnt', 'target': 'gnt', 'limit': 2},
      'lxx': {'book': 'JER.46.1'},
      'dependence': {'query': 'λόγος', 'text': 'gnt', 'source': 'gnt'},
      'marks-evidence': {'text': 'gnt'},
      'citation': {'text': 'gnt', 'ref': 'JHN.1.1'},
      'scopes': {'action': 'list'},
      'arabic-names': {'nasab': 'ibn Rushd'},
      'search-export': {'text': 'gnt', 'query': 'λόγος', 'limit': 5},
      'variant-passages': {'text': 'gnt', 'required': 'λόγος', 'limit': 5},
      'dossier': {'text': 'gnt'},
      'reconcile-corpus': {
        'manifest_json':
            '[{"id":"c1","sourceName":"OpenITI","title":"Logos","language":"grc","textLicence":"CC-BY-4.0","attribution":"Test","sourceVersion":"v1"}]',
      },
      'usage': {'text': 'gnt'},
      'plan': {'text': 'gnt', 'days': 30},
      'learn-deck': {'text': 'gnt'},
      'learn-coverage': {'text': 'gnt'},
      'learn-preferences': {'skill': 'spelling', 'new': 0, 'multiple': 'no'},
      'learn-sections': {'text': 'gnt'},
      'learn-review': {'text': 'gnt'},
      'learn-answer': {
        'text': 'gnt',
        'id': LearningKey.at(await _library.open('gnt'), 0)!.id,
        'mode': 'declare',
      },
      'learn-tsv': {'text': 'gnt'},
      'profile': {'text': 'gnt'},
      'features': {'text': 'gnt'},
      'values': {'text': 'gnt', 'feature': 'text'},
      'graph-search': {'text': 'gnt', 'query': 'passage\n  word'},
      'node': {'text': 'gnt', 'node': 0},
      'traverse': {'text': 'gnt', 'node': 0, 'relation': 'levUp'},
      'graph-aggregate': {'text': 'gnt', 'query': 'word', 'group_by': '@ref'},
      'doc': {'text': 'gnt'},
      'overlays': {'text': 'gnt'},
      'apparatus': {'text': 'apparatus'},
      'appendix': {'text': 'gnt', 'format': 'markdown'},
      'prosody-overlay': {'text': 'gnt', 'attach': 'no'},
      'index': {'action': 'status', 'kind': 'all', 'text': 'gnt'},
      'standoff-align': {'action': 'list'},
      'study-job': {'action': 'list'},
      'lexicon-search': {'query': 'ἀρχ*'},
      'lexicon-senses': {'query': 'beginning'},
      'cluster': {'text': 'gnt,gnt-de', 'method': 'ward', 'k': 2},
      'rolling-style': {'target': 'gnt', 'references': 'gnt-de', 'window': 10, 'step': 10},
      'eval-reuse': {
        'text': 'gnt,gnt-de',
        'gold': 'gnt,JHN 1:1,gnt-de,JHN 1:1',
        'mode': 'verbatim',
      },
      'diachronic': {'text': 'gnt,gnt-de', 'queries': 'ἀρχῇ', 'bin_years': 100},
      'adjudicate': {
        'action': 'agreement',
        'reviews': 'span:a:0-5->b:0-5,alice,confirmed\nspan:a:0-5->b:0-5,bob,confirmed',
      },
      'notebook': {'action': 'init', 'text': 'gnt', 'title': 'Smoke Notebook'},
      'intertext-network': {'text': 'gnt,gnt-de', 'mode': 'verbatim'},
      'edition-concordance': {
        'concordance': 'eckhart',
        'ref': '52',
        'from': 'dw',
        'to': 'pfeiffer',
      },
      'hypotheses': {'text': 'gnt', 'reference': 'gnt-de', 'budget': 5},
      'topic-model': {'text': 'gnt,gnt-de', 'topics': 2, 'iterations': 15},
      'authorship': {'mode': 'zeta', 'target': 'gnt', 'candidates': 'gnt-de', 'slice_tokens': 10},
      'grammar-profile': {'text': 'tree'},
    };
    final library = await CompactFixtureLibrary.openFixture([
      for (final p in _library.packs) await _library.open(p.id),
      open(importVerseLines('Im Anfang', 'JHN 1:1', info('gnt-de', 'de', 'bible'))),
      open(
        importTei(
          '<TEI><text><body><p n="1">a <app><lem wit="#A">b</lem><rdg wit="#B">c</rdg></app></p></body></text></TEI>',
          info('apparatus', 'la', 'numbers'),
        ),
      ),
      open(
        importConllu(info('tree', 'la', 'numbers'), [
          '1\tArma\tarma\tNOUN\t_\t_\t2\tobj\t_\t_\n2\tcano\tcano\tVERB\t_\t_\t0\troot\t_\t_\n',
        ]),
      ),
    ]);
    final trees = await run('syntax', {
      'text': 'gnt',
      'ref': 'JHN.1',
    }).then((_) => '', onError: (Object e) => '$e');
    expect(trees, contains('has no syntax'));
    for (final c in commands.where(
      (c) =>
          !c.online &&
          !const {
            'translate',
            'renderings',
            'lemmas',
            'add-marks',
            'choose-reading',
            'correct',
            'analyse',
            'meanings',
            'prepare',
            'meaning',
            // Needs the two indexed fixtures in cross_language_test.dart.
            'related-passages',
            'names',
          }.contains(c.name),
    )) {
      final result = await c(library, arguments[c.name]!);
      expect(jsonEncode(result), isNotEmpty);
      expect(c.show(result), isNotEmpty, reason: c.name);
    }
  });

  test('the text of a manuscript can be read from the apparatus', () async {
    final library = MemoryLibrary([
      open(
        importTei(
          '<TEI><teiHeader><listWit><witness xml:id="s"><abbr type="siglum">ϛ</abbr> later books'
          '</witness></listWit></teiHeader><text><body><p n="1">Arma <app><lem wit="#A #B">virum</lem>'
          '<rdg wit="#s">viros</rdg></app> <app><lem wit="#A">cano</lem><rdg wit="#s"/><rdg wit="#B" '
          'type="lac"/></app>.</p></body></text></TEI>',
          info('aen', 'la', 'numbers'),
        ),
      ),
    ]);
    final command = commands.singleWhere((c) => c.name == 'states');
    final all = await command(library, {'text': 'aen'});
    expect(command.show(all), contains('ϛ  witness  2 places  later books'));
    final one = await command(library, {'text': 'aen', 'state': 'ϛ', 'ref': '1'});
    expect(((one['passages'] as List).single as Json)['text'], 'Arma viros .');
    expect(command.show(one), contains('viros  ]  virum  (attested)'));
    final lost = await command(library, {'text': 'aen', 'state': 'B', 'ref': '1'});
    expect(command.show(lost), contains('Arma virum ⟨…⟩ .'));
    // Without a state, all texts of the passage and who has them.
    final versions = await command(library, {'text': 'aen', 'ref': '1'});
    expect(
      command.show(versions),
      stringContainsInOrder(['Arma virum cano.', 'A', 'Arma virum ⟨…⟩ .', 'B', 'viros .', 'ϛ']),
    );
    expect(
      () => command(library, {'text': 'aen', 'state': 'Z', 'ref': '1'}),
      throwsA(isA<UserError>()),
    );
  });

  test('the witnesses of a text are put in a family', () async {
    String app(String first, String second, {bool arrow = true}) =>
        '<app><rdg n="a" wit="$first">unus</rdg><rdg n="b" wit="$second">duo</rdg>'
        '${arrow ? '<note><graph><arc from="a" to="b"/></graph></note>' : ''}</app>';
    Pack text(String id, {required bool arrow}) => Pack.open(
      importTei(
        '<TEI><teiHeader><listWit>${[for (final w in 'ABCDEF'.split('')) '<witness n="$w"/>'].join()}</listWit>'
        '</teiHeader><text><body><p n="1">${[for (var i = 0; i < 6; i++) app('A B C', 'D E', arrow: arrow), app('A C D E', 'B', arrow: arrow)].join(' ')}</p><p n="2">${app('A B D', 'C E', arrow: arrow)}</p></body></text></TEI>',
        info(id, 'la', 'numbers'),
      ).pack.build(),
    );
    final library = MemoryLibrary([text('stated', arrow: true), text('open', arrow: false)]);
    final command = commands.singleWhere((c) => c.name == 'family');
    Future<Json> run(String id, [Json a = const {}]) => command(library, {'text': id, ...a});

    final all = await run('stated');
    expect(all, allOf(containsPair('order', 'stated'), containsPair('places', 8)));
    expect(all['left_out'], ['F']);
    expect(
      [
        for (final b in (all['tree'] as List).cast<Json>())
          '${b['depth']}${b['witness']}${b['from']}',
      ],
      ['0A[]', '1B[A]', '1C[A]', '1D[A]', '2E[D]'],
    );
    expect(command.show(all), contains('\n    E  1 changes'));
    // The numbers tell of the other one: A has the older reading at seven places.
    final e = await run('stated', {'witness': 'E'});
    expect(e, allOf(containsPair('changes', 1), containsPair('from', ['D'])));
    expect(
      (e['kin'] as List).cast<Json>().singleWhere((k) => k['witness'] == 'A'),
      allOf(containsPair('older', 7), containsPair('younger', 0), containsPair('agreement', 12.5)),
    );
    final place = await run('stated', {'ref': '2'});
    expect((place['readings'] as List).last, containsPair('first', ['C', 'E']));
    expect(await run('stated', {'within': '2'}), containsPair('places', 1));
    await expectLater(run('stated', {'witness': 'F'}), throwsA(isA<UserError>()));

    final open = await run('open');
    expect(open, allOf(containsPair('order', 'unknown'), isNot(contains('tree'))));
    expect((open['nearest'] as List).cast<Json>().last, containsPair('to', 'D'));
    await expectLater(run('open', {'ref': '2'}), throwsA(isA<UserError>()));
    final supposed = await run('open', {'original': 'yes'});
    expect(supposed, containsPair('order', 'supposed'));
    expect(supposed['tree'], all['tree']);

    // The reader sees it the other way round, and the export takes it along.
    Future<Json> arose(Json a) => commands.singleWhere((c) => c.name == 'arose')(library, {
      'text': 'open',
      'ref': '2',
      'reading': 'unus',
      ...a,
    });
    expect((await arose({'from': 'DUO'}))['order'], [
      {'reading': 'unus', 'from': 'duo'},
    ]);
    final now = await run('open', {'within': '2'});
    expect(now, allOf(containsPair('order', 'stated'), containsPair('stated_places', 1)));
    final xml = utf8.decode(exportText(await library.open('open'), 'tei'));
    final again = Pack.open(importTei(xml, info('again', 'la', 'numbers')).pack.build());
    expect(TextStates.of(again).places.last.order, [('unus', 'duo')]);
    await expectLater(arose({'from': 'tres'}), throwsA(isA<UserError>()));
    await expectLater(arose({}), throwsA(isA<UserError>()));
    expect((await arose({'open': 'yes'}))['order'], isEmpty);
    await arose({'remove': 'yes'});
    expect(await run('open'), containsPair('order', 'unknown'));
    // Seven places of the first passage are alike.
    await expectLater(arose({'ref': '1', 'from': 'duo'}), throwsA(isA<UserError>()));
  });

  test('transcripts and readings make an apparatus, which goes to TEI', () async {
    Uint8List text(String id, String words) => importTei(
      '<TEI><text><body><p n="1">$words</p></body></text></TEI>',
      info(id, 'la', 'numbers'),
    ).pack.build();
    final library = MemoryLibrary([
      Pack.open(text('aen', 'Arma virumque cano, Troiae qui primus ab oris')),
      Pack.open(text('codex', 'Arma virumque cano, Troie qui ab oris Italiam')),
    ]);
    Future<Json> run(String name, Json a) =>
        commands.singleWhere((c) => c.name == name)(library, {'text': 'aen', ...a});
    Future<String> of(String state) async =>
        (((await run('states', {'state': state, 'ref': '1'}))['passages'] as List).single
                as Json)['marked']
            as String;

    final compared = await run('witness', {'transcript': 'codex', 'sign': 'M', 'name': 'Mediceus'});
    expect(compared, allOf(containsPair('readings', 3), containsPair('spelling', 1)));
    expect(await of('M'), 'Arma virumque cano, Troie qui ab oris Italiam');
    await run('reading', {
      'ref': '1',
      'words': 'cano',
      'reading': 'canto',
      'witnesses': 'P, R',
      'note': 'fol. 1',
    });
    await run('reading', {'ref': '1', 'after': 'cano', 'reading': 'bene', 'witnesses': 'P'});
    await run('reading', {'ref': '1', 'words': 'arma', 'lost': 'yes', 'witnesses': 'R'});
    expect(await of('P'), 'Arma virumque canto bene, ⟨?Troiae⟩ qui ⟨?primus⟩ ab oris');
    expect(await of('R'), '⟨…⟩ virumque canto, ⟨?Troiae⟩ qui ⟨?primus⟩ ab oris');
    // It was compared as a whole, so it has the words of the edition here.
    expect(await of('M'), 'Arma virumque cano, Troie qui ab oris Italiam');

    final xml = utf8.decode(exportText(await library.open('aen'), 'tei'));
    expect(xml, contains('<lem wit="#M">cano</lem><rdg xml:id="'));
    final again = Pack.open(importTei(xml, info('again', 'la', 'numbers')).pack.build());
    final states = TextStates.of(again);
    expect(
      markedStateText(states.textOf(again, 0, 'M')),
      'Arma virumque cano, Troie qui ab oris Italiam',
    );
    expect(states.states['M']!.name, 'Mediceus');
    expect([states.states['M']!.collated, states.states['P']!.collated], [true, false]);

    await run('reading', {'ref': '1', 'words': 'cano', 'witnesses': 'P', 'remove': 'yes'});
    expect(await of('P'), startsWith('Arma virumque ⟨?cano⟩ bene'));
    await run('witness', {'sign': 'M', 'remove': 'yes'});
    expect(() => of('M'), throwsA(isA<UserError>()));
    for (final wrong in [
      {'words': 'dux', 'reading': 'rex'},
      {'reading': 'rex'},
      {'words': 'cano', 'after': 'arma', 'reading': 'rex'},
      {'words': 'cano'},
    ]) {
      expect(
        () => run('reading', {'ref': '1', 'witnesses': 'P', ...wrong}),
        throwsA(isA<UserError>()),
      );
    }
  });

  test('names are listed by their dictionary forms', () async {
    final text = PackBuilder(info('acts', 'grc', 'bible'));
    final lemmas = <String>[], kinds = <String>[];
    String? last;
    for (final (ref, word, lemma, kind) in [
      ('ACT.1.1', 'Παῦλος', 'Παῦλος', 'person'),
      ('ACT.1.1', 'εἰς', 'εἰς', ''),
      ('ACT.1.1', 'Ῥώμην', 'ῥώμη', 'place'),
      ('ACT.1.2', 'Παύλου', 'Παῦλος', 'person'),
      ('ACT.2.1', 'Ἰουδαῖοι', 'Ἰουδαῖος', 'people'),
    ]) {
      if (last != ref) text.passage(last = ref);
      text.token(word);
      lemmas.add(lemma);
      kinds.add(kind);
    }
    final before = Pack.open((text..layer('lemma', lemmas)).build());
    final after = Pack.open((PackBuilder.from(before)..layer(nameLayer, kinds)).build());
    final command = commands.singleWhere((c) => c.name == 'names');
    Future<List<Object?>> list(Json more) async => [
      for (final n
          in (await command(MemoryLibrary([after]), {'text': 'acts', ...more}))['names'] as List)
        [
          for (final k in ['name', 'kind', 'count']) (n as Json)[k],
        ].join(' '),
    ];
    expect(await list({}), ['Παῦλος person 2', 'Ῥώμη place 1', 'Ἰουδαῖος people 1']);
    expect(await list({'kind': 'place'}), ['Ῥώμη place 1']);
    expect(await list({'within': 'ACT 1:2'}), ['Παῦλος person 1']);
    final all = await command(MemoryLibrary([after]), {'text': 'acts', 'limit': 1});
    expect(all['more'], 2);
    expect(command.show(all), contains('Παῦλος  (person)  ACT.1.1; ACT.1.2'));

    Future<void> refused(Library library, Json asked, String says) => expectLater(
      command(library, asked),
      throwsA(isA<UserError>().having((e) => e.message, 'message', contains(says))),
    );
    await refused(MemoryLibrary([after]), {'text': 'acts', 'kind': 'river'}, 'person, place');
    await refused(MemoryLibrary([before]), {'text': 'acts'}, 'folio get names-grc');
    expect(all.containsKey('advice'), isFalse);
    final bare = PackBuilder(info('acts', 'grc', 'bible'))..passage('ACT.1.1');
    bare.token('Παύλου');
    final forms = await command(
      MemoryLibrary([
        Pack.open((bare..layer(nameLayer, ['person'])).build()),
      ]),
      {'text': 'acts'},
    );
    expect(command.show(forms), contains('folio lemmas acts'));
    await refused(_library, {'text': 'comm'}, 'folio get words-en');
    final hebrew = PackBuilder(info('gen', 'hbo', 'bible'))..passage('GEN.1.1');
    hebrew.token('בראשית');
    await refused(MemoryLibrary([Pack.open(hebrew.build())]), {'text': 'gen'}, 'no program yet');
  });

  test('a passage stands with its translation, sentence by sentence', () async {
    Pack bible(String id, String language, Map<String, String> verses) => open(
      importMacula([
        'ref\ttext\tafter\tlemma\tstrong\tmorph\tgloss',
        for (final MapEntry(key: ref, value: text) in verses.entries)
          for (final (i, w) in text.split(' ').indexed)
            'JHN $ref!${i + 1}\t${w.replaceAll('.', '')}\t${w.endsWith('.') ? '. ' : ' '}\t\t\t\t',
      ], info(id, language, 'bible')),
    );
    final library = MemoryLibrary([
      bible('la', 'la', {'1:1': 'unum erat verbum. alterum erat lumen.'}),
      bible('de', 'de', {'1:1': 'eins war Wort. anderes war Licht.', '1:2': 'nur hier.'}),
    ]);
    final read = commands.firstWhere((c) => c.name == 'read');
    Json asked(String view) => {'text': 'la', 'ref': 'Joh 1', 'with': 'de', 'view': view};
    final result = await read(library, asked('columns'));
    final verse = (result['passages'] as List).single as Json;
    expect(verse['aligned'], [
      {'text': 'unum erat verbum.', 'beside': 'eins war Wort.'},
      {'text': 'alterum erat lumen.', 'beside': 'anderes war Licht.'},
    ]);
    expect(verse['only_beside_after'], [
      {'ref': 'JHN.1.2', 'text': 'nur hier.'},
    ]);
    expect(read.show(result), contains(RegExp(r'alterum erat lumen\. {20,}anderes war Licht\.\n')));
    expect(
      read.show(await read(library, asked('lines'))),
      contains('  unum erat verbum.\n      eins war Wort.\n'),
    );
    await expectLater(read(library, asked('rows')), throwsA(isA<UserError>()));
    await expectLater(
      read(library, {...asked('lines'), 'text': 'de', 'ref': 'Joh 1,2', 'with': 'la'}),
      throwsA(isA<UserError>().having((e) => e.message, 'message', contains('folio align de la'))),
    );
  });

  test('mistakes are explained', () {
    Matcher says(String text) =>
        throwsA(isA<UserError>().having((e) => e.message, 'message', contains(text)));
    expect(() => run('read', {'text': 'gnt'}), says('Missing argument "ref"'));
    expect(() => run('read', {'text': 'gnt', 'ref': 'x', 'y': 1}), says('Unknown argument "y"'));
    expect(() => run('read', {'text': 'gnt', 'ref': 'Joh 9,9'}), says('no passage'));
    expect(() => run('read', {'text': 'no', 'ref': '1'}), says('No text'));
    expect(() => run('search', {'text': 'gnt', 'query': '"a'}), says('quotation mark'));
    expect(() => run('search', {'text': 'gnt', 'query': 'pos:verb'}), says('It has: '));
    expect(() => run('search', {'text': 'gnt', 'query': 'a', 'limit': -1}), says('whole number'));
  });

  group('MCP', () {
    final server = McpServer(_library);
    Future<Json> ask(Object? message) async =>
        jsonDecode((await server.handle(jsonEncode(message)))!) as Json;

    test('handshake', () async {
      Future<Object?> version(String asked) async =>
          ((await ask({
                'jsonrpc': '2.0',
                'id': 1,
                'method': 'initialize',
                'params': {'protocolVersion': asked},
              }))['result']
              as Json)['protocolVersion'];
      expect(await version('2025-06-18'), '2025-06-18');
      expect(await version('1999-01-01'), '2025-11-25');
      expect(await server.handle('{"jsonrpc":"2.0","method":"notifications/initialized"}'), isNull);
    });

    test('lists every command with a schema', () async {
      final tools = ((await ask({'id': 2, 'method': 'tools/list'}))['result'] as Json)['tools'];
      expect(tools, hasLength(commands.length));
      expect({for (final t in tools as List) (t as Json)['name']}, hasLength(commands.length));
    });

    test('calls tools and reports errors in the right place', () async {
      Future<Json> call(String name, Json arguments) => ask({
        'id': 'a',
        'method': 'tools/call',
        'params': {'name': name, 'arguments': arguments},
      });
      final good =
          (await call('read_passage', {'text': 'gnt', 'ref': 'JHN.1.1'}))['result'] as Json;
      expect(good['isError'], isNull);
      expect(
        jsonDecode(((good['content'] as List).single as Json)['text'] as String),
        good['structuredContent'],
      );
      final bad = (await call('read_passage', {'text': 'gnt'}))['result'] as Json;
      expect(bad['isError'], isTrue);
      expect(((await call('nothing', {}))['error'] as Json)['code'], -32602);
      expect(((await ask({'id': 1, 'method': 'x'}))['error'] as Json)['code'], -32601);
      expect(((await ask([1]))['error'] as Json)['code'], -32600);
      expect(jsonDecode((await server.handle('{'))!), containsPair('id', null));
    });

    test('announces aligned version, marks machine_translate online, and catches Errors', () async {
      final init =
          (await ask({
                'jsonrpc': '2.0',
                'id': 10,
                'method': 'initialize',
                'params': {'protocolVersion': '2025-11-25'},
              }))['result']
              as Json;
      expect((init['serverInfo'] as Json)['version'], mcpServerVersion);

      final tools =
          ((await ask({'id': 11, 'method': 'tools/list'}))['result'] as Json)['tools'] as List;
      final translate = tools.cast<Json>().singleWhere((t) => t['name'] == 'machine_translate');
      expect((translate['annotations'] as Json)['openWorldHint'], isTrue);

      final broken = McpServer(_ThrowingLibrary());
      final reply =
          jsonDecode(
                (await broken.handle(
                  jsonEncode({
                    'id': 12,
                    'method': 'tools/call',
                    'params': {
                      'name': 'read_passage',
                      'arguments': {'text': 'x', 'ref': '1'},
                    },
                  }),
                ))!,
              )
              as Json;
      expect((reply['error'] as Json)['code'], -32603);
      expect((reply['error'] as Json)['message'], contains('boom'));
    });

    test('emits progress notifications and honours notifications/cancelled', () async {
      final notes = <Json>[];
      final lib = _Thoughts([
        open(
          importPlain(
            'lux et veritas in principio\n\nnox et umbra in fine',
            info('p', 'la', 'plain'),
          ),
        ),
      ]);
      final progressServer = McpServer(lib, notify: (line) => notes.add(jsonDecode(line) as Json));
      final reply =
          jsonDecode(
                (await progressServer.handle(
                  jsonEncode({
                    'id': 20,
                    'method': 'tools/call',
                    'params': {
                      'name': 'prepare_meaning_search',
                      'arguments': {'text': 'p'},
                      '_meta': {'progressToken': 'tok-1'},
                    },
                  }),
                ))!,
              )
              as Json;
      expect((reply['result'] as Json)['structuredContent'], containsPair('done', 2));
      expect(notes, hasLength(2));
      expect(notes.first['method'], 'notifications/progress');
      expect((notes.first['params'] as Json)['progressToken'], 'tok-1');
      expect((notes.last['params'] as Json)['progress'], 2);
      expect((notes.last['params'] as Json)['total'], 2);

      final gate = Completer<void>();
      final slowLib = _SlowThoughts([
        open(
          importPlain(
            'lux et veritas in principio\n\nnox et umbra in fine',
            info('p', 'la', 'plain'),
          ),
        ),
      ], gate);
      final cancelServer = McpServer(slowLib);
      final inflight = cancelServer.handle(
        jsonEncode({
          'id': 21,
          'method': 'tools/call',
          'params': {
            'name': 'prepare_meaning_search',
            'arguments': {'text': 'p'},
          },
        }),
      );
      await slowLib.started.future;
      expect(
        await cancelServer.handle(
          jsonEncode({
            'jsonrpc': '2.0',
            'method': 'notifications/cancelled',
            'params': {'requestId': 21},
          }),
        ),
        isNull,
      );
      gate.complete();
      expect(await inflight, isNull);
    });
  });

  test('a call that is cancelled in the last moment stores nothing', () async {
    final bare = open(importPlain('ولد', info('bare', 'ar', 'plain')));
    final gate = Completer<void>(), library = _SlowMarks([bare], gate);
    final server = McpServer(library);
    final reply = server.handle(
      jsonEncode({
        'id': 1,
        'method': 'tools/call',
        'params': {
          'name': 'store_marks',
          'arguments': {'text': 'bare'},
        },
      }),
    );
    await library.started.future;
    await server.handle('{"method": "notifications/cancelled", "params": {"requestId": 1}}');
    gate.complete();
    expect(await reply, isNull);
    expect((await library.open('bare')).layerNames, isNot(contains('marked')));
  });

  test('a call does not undo what another one stores at the same time', () async {
    Pack plain(String id) => open(importPlain('Verba ne', info(id, 'la', 'plain')));
    final library = MemoryLibrary([
      open(importForms(info('f', 'la', 'forms'), ['1\tverba\tverbum\tNOUN\t_'])),
      plain('t'),
      plain('u'),
      Pack.open(
        (PackBuilder.from(plain('m'))
              ..layer('lemma', ['uerbum', 'ne'])
              ..layer('morph', ['Case=Acc', '']))
            .build(),
      ),
    ]);
    final server = McpServer(library);
    Future<String?> call(int id, String tool, Json arguments) => server.handle(
      jsonEncode({
        'id': id,
        'method': 'tools/call',
        'params': {'name': tool, 'arguments': arguments},
      }),
    );
    final replies = await Future.wait([
      call(1, 'analyse_words', {'text': 't', 'from': 'm'}),
      call(2, 'assign_lemmas', {'text': 't'}),
      // Given up before its turn.
      call(3, 'assign_lemmas', {'text': 'u'}),
      server.handle('{"method": "notifications/cancelled", "params": {"requestId": 3}}'),
    ]);
    expect(replies[0], contains('"same":2'));
    expect(replies[1], contains('t has dictionary forms already'));
    expect(replies.sublist(2), [null, null]);
    final text = await library.open('t');
    expect([text.layer('lemma')?.value(0), text.layer('morph')?.value(0)], ['uerbum', 'Case=Acc']);
    expect((await library.open('u')).layerNames, isNot(contains('lemma')));
  });

  group('folder', () {
    late Directory folder;
    setUp(() => folder = Directory.systemTemp.createTempSync('folio'));
    tearDown(() => folder.deleteSync(recursive: true));

    test('a text that is replaced while the old one is read stays replaced', () async {
      final shelf = FolderLibrary(folder);
      List<int> text(String words) => importPlain(words, info('t', 'en', 'plain')).pack.build();
      shelf.save('t', Uint8List.fromList(text('old')));
      final old = shelf.open('t');
      shelf.save('t', Uint8List.fromList(text('new')));
      await old;
      expect((await shelf.open('t')).passageText(0), 'new');
    });

    test('import stores a pack that can be read again', () async {
      final shelf = FolderLibrary(Directory('${folder.path}/lib'));
      final source = File('${folder.path}/a.txt')..writeAsStringSync('Eins zwei\n\nDrei');
      final options = ['--title=T', '--language=de', '--attribution=A'];
      Future<int> import(List<String> more) =>
          runCli(['import', 'text', source.path, ...options, ...more], library: shelf);
      expect(await import(['--id=own', '--licence=CC0-1.0']), 0);
      expect(shelf.packs.single.revision, startsWith('sha256:'));
      expect((await shelf.open('own')).passageText(1), 'Drei');
      expect(await runCli(['read', 'own', '1'], library: shelf), 0);
      expect(await import(['--id=own2', '--licence=All rights reserved']), 2);
      expect(await import(['--id=../evil', '--licence=CC0-1.0']), 2);
      expect(await runCli(['read', '../a', '1'], library: shelf), 2);
      source.writeAsBytesSync([0xE4, 0x20]);
      expect(await import(['--id=own3', '--licence=CC0-1.0']), 2);
      expect(shelf.packs, hasLength(1));
    });

    test('puts a translation into the document it was made from', () async {
      final folder = Directory.systemTemp.createTempSync('folio');
      addTearDown(() => folder.deleteSync(recursive: true));
      final shelf = FolderLibrary(Directory('${folder.path}/lib'));
      final text = importPlain('unum duo', info('la', 'la', 'plain'));
      final document = File('${folder.path}/a.docx')
        ..writeAsBytesSync(exportText(open(text), 'docx'));
      final filled = File('${folder.path}/b.docx');
      Future<int> folio(List<String> arguments) => runCli(arguments, library: shelf);
      expect(await folio(['import', document.path, '--id=la', '--language=la']), 0);
      final la = await shelf.open('la'), one = la.refs[1];
      final german = PackBuilder(info('de', 'de', 'plain'));
      addPassage(german, one, 'eins zwei');
      await shelf.store(german.build());
      final into = ['export', 'la', '--into=${document.path}'];
      expect(await folio([...into, '--with=de']), 2);
      expect(await folio([...into, '--out=${filled.path}']), 2);
      expect(await folio([...into, '--with=de', '--out=${document.path}']), 2);
      expect(await folio([...into, '--with=de', '--out=${filled.path}', '--by=sentences']), 2);
      expect(await folio(['export', 'la', '--into=no.docx', '--with=de', '--out=c.docx']), 2);
      expect(await folio([...into, '--with=de', '--out=${filled.path}']), 0);
      expect(await folio(['import', filled.path, '--id=new', '--language=de']), 0);
      final made = await shelf.open('new');
      expect(made.passageText(0), la.passageText(0));
      expect(made.passageText(1), 'eins zwei');
    });
  });

  test('texts are aligned, then shown word by word', () async {
    Pack text(String id, String language, List<String> verses) => open(
      importVerseLines(
        verses.join('\n'),
        [for (var i = 1; i <= verses.length; i++) 'JHN 1:$i'].join('\n'),
        info(id, language, 'bible'),
      ),
    );
    final shelf = MemoryLibrary([
      text('la', 'la', ['deus creavit', 'deus dixit', 'homo dixit', 'homo creavit']),
      text('de', 'de', ['Gott schuf', 'Gott sprach', 'Mensch sprach', 'Mensch schuf']),
    ]);
    Future<Json> call(String name, Json a) => commands.singleWhere((c) => c.name == name)(shelf, a);
    const place = {'text': 'la', 'ref': 'Joh 1,3', 'with': 'de'};
    await expectLater(call('interlinear', place), throwsA(isA<UserError>()));
    final done = await call('align', {'text': 'la', 'translation': 'de'});
    expect(done['linked'], 8);
    final shown = await call('interlinear', place);
    final words = ((shown['passages'] as List).single as Json)['words'] as List;
    expect([for (final w in words) (w as Json)['translation']], ['Mensch', 'sprach']);
    expect(showInterlinear(shown), contains('= Mensch sprach'));
    expect(done.containsKey('morphology'), isFalse);
    await expectLater(
      call('align', {'text': 'la', 'translation': 'de', 'morphology': 'unknown'}),
      throwsA(isA<UserError>()),
    );
    for (final option in ['model', 'semantic']) {
      await expectLater(
        call('align', {
          'text': 'la',
          'translation': 'de',
          'morphology': 'latin-german',
          option: 'explicit',
        }),
        throwsA(
          isA<UserError>().having((e) => e.message, 'message', contains('Offline morphology')),
        ),
      );
    }
    final normalized = await call('align', {
      'model': 'none',
      'semantic': 'none',
      'text': 'la',
      'translation': 'de',
      'morphology': 'latin-german',
    });
    expect(normalized['morphology'], 'latin-german');
    expect(normalized['linked'], 8);
    expect(normalized.containsKey('model'), isFalse);
    expect(normalized.containsKey('semantic'), isFalse);
    expect(showInterlinear(await call('interlinear', place)), contains('= Mensch sprach'));
  });

  test('texts divided differently are matched with a model for meaning and known places', () async {
    // Every third sentence is about light, which only the model sees in both.
    String latin(int i) => i % 3 == 0 ? 'lux venit $i' : 'nox abit $i';
    String german(int i) => i % 3 == 0 ? 'das Licht kam $i' : 'es wurde dunkel $i';
    Pack text(String id, String language, Iterable<(String, String)> passages) {
      final out = PackBuilder(info(id, language, 'plain'));
      for (final (ref, words) in passages) {
        out.passage(ref);
        for (final w in words.split(' ')) {
          out.token(w.replaceAll('.', ''), after: w.endsWith('.') ? '. ' : ' ');
        }
      }
      return Pack.open(out.build());
    }

    final packs = [
      text('la', 'la', [for (var i = 0; i < 40; i++) ('1.${i + 1}', '${latin(i)}.')]),
      text('de', 'de', [
        for (var p = 0; p < 8; p++)
          ('s$p', [for (var i = 5 * p; i < 5 * p + 5; i++) '${german(i)}.'].join(' ')),
      ]),
    ];
    final align = commands.singleWhere((c) => c.name == 'align');
    Future<Json> call(MemoryLibrary shelf, [Json more = const {}]) =>
        align(shelf, {'text': 'la', 'translation': 'de', 'model': 'none', ...more});

    final shelf = _Thoughts(packs), done = await call(shelf);
    expect(done['semantic'], startsWith('multilingual-e5-small'));
    expect(shelf.asked, 80);
    expect(shelf.last, startsWith('query: '));
    expect(done['source_found'], greaterThan(90));
    expect(done['translation'], 'de-as-la');
    final made = await shelf.open('de-as-la');
    expect(made.passageText(made.resolve('1.7').single).trim(), 'das Licht kam 6.');

    final without = _Thoughts(packs);
    expect(await call(without, {'semantic': 'none'}), isNot(contains('semantic')));
    expect(without.asked, 0);
    expect(await call(MemoryLibrary(packs)), isNot(contains('semantic')));
    expect((await call(without, {'anchors': '1.6=s1, 1.31=s6'}))['anchors'], 2);

    Matcher says(String text) =>
        throwsA(isA<UserError>().having((e) => e.message, 'message', contains(text)));
    await expectLater(call(shelf, {'anchors': '1.31=s6,1.6=s1'}), says('goes back'));
    await expectLater(call(shelf, {'anchors': '9.9=s1'}), says('no "9.9" in la'));
    await expectLater(call(shelf, {'anchors': 'some'}), says('pairs of places'));
    await expectLater(call(shelf, {'semantic': 'meaning-large'}), says('folio get meaning-large'));
    await expectLater(call(shelf, {'semantic': 'meaning-hebrew'}), says('languages'));
    await expectLater(
      align(shelf, {'text': 'la', 'translation': 'de-as-la', 'anchors': 'auto'}),
      says('divided alike'),
    );
  });

  test('a model links the words better, if there is one for the languages', () async {
    Pack text(String id, String language, String verse) =>
        open(importVerseLines(verse, 'JHN 1:1', info(id, language, 'bible')));
    final shelf = _LibraryWithLinks([
      text('gr', 'grc', 'θεὸς ἔκτισεν'),
      text('en', 'en', 'he made'),
      text('de', 'de', 'er schuf'),
      text('he', 'hbo', 'ברא אלהים'),
    ]);
    final align = commands.singleWhere((c) => c.name == 'align');
    Future<Json> link(String to, [String? model]) =>
        align(shelf, {'text': 'gr', 'translation': to, 'model': ?model});
    String at(String id) => shelf.packs.firstWhere((p) => p.id == id).notes.join();

    // The words stand crosswise, which only the model knows.
    final done = await link('en');
    expect(done['model'], startsWith('PhilBerta'));
    final en = await shelf.open('en');
    expect([for (var t = 0; t < 2; t++) en.layer(linkLayer('gr'))!.value(t)], ['2', '1']);
    expect(at('en'), contains('PhilBerta'));
    expect(isLinkedBy(linkModels.first, (await shelf.open('gr')).info, en.info), isTrue);

    // What helped with another text stays noted.
    await link('en', 'none');
    expect(at('en'), isEmpty);
    await link('en');
    await align(shelf, {'text': 'de', 'translation': 'en'});
    expect(at('en'), contains('linked the words to gr: PhilBerta'));

    expect(await link('en', 'none'), isNot(contains('model')));
    expect(at('en'), isEmpty);
    // This one is for other languages, and not installed.
    expect(await link('de'), isNot(contains('model')));
    Matcher says(String text) =>
        throwsA(isA<UserError>().having((e) => e.message, 'message', contains(text)));
    await expectLater(link('de', 'links'), says('There is: links-ugarit'));
    await expectLater(link('de', 'links-ugarit'), says('folio get links-ugarit'));
    await expectLater(link('he', 'links'), says('There is none'));
  });

  test('works with a translation teach the words of others', () async {
    Pack text(String id, String language, {String references = 'plain', int words = 6}) {
      final builder = PackBuilder(info(id, language, references));
      for (var p = 1; p <= 3; p++) {
        builder.passage(references == 'bible' ? 'GEN.1.$p' : '1.$p');
        for (var w = 0; w < words; w++) {
          builder.token('w$w', after: ' ');
        }
      }
      return Pack.open(builder.build());
    }

    final crito = text('tlg0059.tlg003.perseus-grc2', 'grc');
    final english = text('tlg0059.tlg003.perseus-eng2', 'en');
    final bibles = [
      text('gnt', 'grc', references: 'bible'),
      text('kjv', 'en', references: 'bible'),
    ];
    Future<List<String>> helpers(List<Pack> packs) async => [
      for (final h in await alignmentHelpers(
        MemoryLibrary([crito, english, ...bibles, ...packs]),
        crito,
        english,
      ))
        '${h.source.info.id}+${h.translation.info.id}',
    ];
    expect(await helpers([]), ['gnt+kjv']);
    expect(
      await helpers([
        text('tlg0032.tlg007.perseus-grc2', 'grc'),
        text('tlg0032.tlg007.perseus-eng2', 'en'),
        text('tlg0059.tlg002.perseus-grc2', 'grc'),
        text('tlg0059.tlg002.perseus-eng2', 'en'),
        // Without a translation, with one by a machine, or divided otherwise.
        text('tlg0059.tlg004.perseus-grc2', 'grc'),
        text('tlg0059.tlg005.perseus-grc2', 'grc'),
        text('tlg0059.tlg005.perseus-grc2-en-machine', 'en'),
        text('tlg0059.tlg006.perseus-grc2', 'grc'),
        text('tlg0059.tlg006.perseus-eng2', 'en', words: 90),
      ]),
      [
        'tlg0059.tlg002.perseus-grc2+tlg0059.tlg002.perseus-eng2',
        'tlg0032.tlg007.perseus-grc2+tlg0032.tlg007.perseus-eng2',
      ],
    );
  });

  test('another translation of the Bible teaches a short one', () async {
    Pack bible(String id, String language, {String? layer}) {
      final builder = PackBuilder(info(id, language, 'bible'));
      for (var p = 1; p <= 3; p++) {
        builder
          ..passage('GEN.1.$p')
          ..token('w', layers: {?layer: 'H1'});
      }
      return Pack.open(builder.build());
    }

    final hebrew = bible('wlc', 'hbo', layer: 'strong'), mine = bible('mine', 'en');
    Future<List<String>> helpers(List<Pack> others) async => [
      for (final h in await alignmentHelpers(
        MemoryLibrary([hebrew, mine, ...others]),
        hebrew,
        mine,
      ))
        '${h.source.info.id}+${h.translation.info.id}',
    ];
    expect(await helpers([]), isEmpty);
    expect(await helpers([bible('luther', 'de', layer: 'strong')]), isEmpty);
    expect(await helpers([bible('wlc-en-machine', 'en')]), isEmpty);
    expect(await helpers([bible('web', 'en')]), ['wlc+web']);
    // One that people have linked is better.
    expect(await helpers([bible('web', 'en'), bible('kjv', 'en', layer: 'strong')]), ['wlc+kjv']);
  });

  test('editions with other verse numbers are compared by content', () async {
    Pack psalm(String id, String language, String? numbering, List<String> refs) {
      final builder = PackBuilder(
        PackInfo(
          id: id,
          title: id,
          language: language,
          licence: Licence.parse('CC0-1.0'),
          attribution: id,
          source: 'none',
          references: 'bible',
          numbering: numbering,
        ),
      );
      for (final r in refs) {
        builder
          ..passage(r)
          ..token('$id-$r', after: '');
      }
      return Pack.open(builder.build());
    }

    final shelf = MemoryLibrary([
      psalm('hebrew', 'hbo', null, ['PSA.3.1', 'PSA.3.2']),
      psalm('english', 'en', 'eng', ['PSA.3.0', 'PSA.3.1', 'PSA.3.2']),
    ]);
    final compare = commands.singleWhere((c) => c.name == 'compare');
    final r = await compare(shelf, {'ref': 'Ps 3,2'});
    expect(
      [for (final e in r['editions'] as List) (e as Json)['text']],
      ['hebrew-PSA.3.2', 'english-PSA.3.1'],
    );
    final back = await compare(shelf, {'ref': 'Ps 3,1', 'numbering': 'eng'});
    expect(
      [for (final e in back['editions'] as List) (e as Json)['text']],
      ['hebrew-PSA.3.2', 'english-PSA.3.1'],
    );
  });

  test('a passage is translated sentence by sentence, linked and stored', () async {
    final latin = open(
      importPlain('Deus creavit; homo dixit magna voce.', info('la', 'la', 'plain')),
    );
    final shelf = _Shelf([latin]);
    final translate = commands.singleWhere((c) => c.name == 'translate');
    final place = {'text': 'la', 'ref': latin.refs[0], 'to': 'de', 'save': 'la-de'};
    final r = await translate(shelf, place);
    expect(shelf.asked, ['Deus creavit;', 'homo dixit magna voce.']);
    expect(r['machine'], isTrue);
    expect(translate.show(r), contains('Machine translation, not checked'));
    final saved = await shelf.open('la-de');
    expect(saved.passageText(0), 'creavit; Deus voce. magna dixit homo');
    expect(saved.info.edition, contains('not checked'));
    final links = saved.layer('link:la')!;
    expect([for (var t = 0; t < 6; t++) links.value(t)], ['2', '1', '6', '5', '4', '3?']);
    await expectLater(translate(shelf, place), throwsA(isA<UserError>()));
  });

  test('models are not offered for what they do not know', () {
    final plato = info('p', 'grc', 'plain'), john = info('j', 'grc', 'bible');
    final large = models.singleWhere((m) => m.id == 'many-languages');
    expect(large.fits(john, 'de'), isTrue);
    expect(large.fits(plato, 'de'), isFalse);
    expect(large.experimentalFor(plato, 'de'), isTrue);
    expect(large.experimentalFor(plato, 'fr'), isFalse);
    expect(large.experimentalFor(john, 'de'), isFalse);
    expect(TranslationService(ServiceKind.lingva).usesModernGreek('grc'), isTrue);
    expect(TranslationService(ServiceKind.chat).usesModernGreek('grc'), isFalse);
    expect(large.fits(info('l', 'la-x-medieval', 'plain'), 'de'), isTrue);
    expect(models.singleWhere((m) => m.id == 'madlad').fits(plato, 'fr'), isTrue);

    final german = info('kant', 'de', 'plain'), english = info('hume', 'en', 'plain');
    expect(models.singleWhere((m) => m.id == 'wmt21-x-en').fits(german, 'en'), isTrue);
    expect(models.singleWhere((m) => m.id == 'wmt21-x-en').fits(german, 'fr'), isFalse);
    expect(models.singleWhere((m) => m.id == 'wmt21-en-x').fits(english, 'de'), isTrue);
    expect(models.singleWhere((m) => m.id == 'wmt21-en-x').fits(german, 'en'), isFalse);
    expect(models.singleWhere((m) => m.id == 'm2m100').fits(german, 'fr'), isTrue);
    expect(models.singleWhere((m) => m.id == 'm2m100').fits(plato, 'de'), isFalse);
  });

  test('translatePassages forwards source and target language codes', () async {
    final text = Pack.open(importPlain('Sapere aude.', info('kant', 'de', 'plain')).pack.build());
    final shelf = _Shelf([]);
    final wmt = models.singleWhere((m) => m.id == 'wmt21-x-en');
    await translatePassages(shelf, wmt, text, [0], 'en').toList();
    expect(shelf.lastSource, 'de');
    expect(shelf.lastTarget, 'en');

    final m2m = models.singleWhere((m) => m.id == 'm2m100');
    await translatePassages(shelf, m2m, text, [0], 'fr').toList();
    expect(shelf.lastSource, 'de');
    expect(shelf.lastTarget, 'fr');
  });

  test('machinesFor selects WMT21 and M2M-100 by name and validates pairs', () async {
    final german = info('kant', 'de-DE', 'plain');
    final english = info('hume', 'en', 'plain');
    final greek = info('plato', 'grc', 'plain');
    final shelf = _Shelf([], ready: {'wmt21-x-en', 'wmt21-en-x', 'm2m100'});

    final wmtDeEn = await machinesFor(shelf, german, 'en', 'wmt21-x-en');
    expect((wmtDeEn.single as LocalMachine).model.id, 'wmt21-x-en');

    final wmtEnDe = await machinesFor(shelf, english, 'de', 'wmt21-en-x');
    expect((wmtEnDe.single as LocalMachine).model.id, 'wmt21-en-x');

    final m2mDeFr = await machinesFor(shelf, german, 'fr', 'm2m100');
    expect((m2mDeFr.single as LocalMachine).model.id, 'm2m100');

    // Default choice prefers the highest-priority installed fitting model.
    final bestDeEn = await machinesFor(shelf, german, 'en', null);
    expect((bestDeEn.single as LocalMachine).model.id, 'wmt21-x-en');

    // Wrong direction or unsupported ancient language fails with UserError.
    await expectLater(
      () => machinesFor(shelf, german, 'en', 'wmt21-en-x'),
      throwsA(isA<UserError>()),
    );
    await expectLater(() => machinesFor(shelf, greek, 'de', 'm2m100'), throwsA(isA<UserError>()));

    // Uninstalled WMT21 reports a clear download hint.
    final empty = _Shelf([], ready: const {});
    await expectLater(
      () => machinesFor(empty, german, 'en', 'wmt21-x-en'),
      throwsA(
        isA<UserError>().having((e) => e.message, 'message', contains('folio get wmt21-x-en')),
      ),
    );
  });

  test('allModels have unique ids, valid licences, URLs, and native backends', () {
    const knownModelLicences = {
      'BSD-3-Clause',
      'MIT',
      'Apache-2.0',
      'CC0-1.0',
      'CC-BY-4.0',
      'CC-BY-SA-4.0',
      'CC-BY-NC-SA-4.0',
      'LGPL-LR',
      // Free also in apps that are sold, as for the fonts of the app.
      'OFL-1.1',
    };
    final ids = <String>{};
    for (final m in allModels) {
      expect(ids.add(m.id), isTrue, reason: 'duplicate model id: ${m.id}');
      expect(m.title.trim(), isNotEmpty, reason: m.id);
      expect(m.credit.trim(), isNotEmpty, reason: m.id);
      expect(m.megabytes, greaterThan(0), reason: m.id);
      expect(Uri.parse(m.address).scheme, 'https', reason: m.id);
      expect(knownModelLicences, contains(m.licence), reason: '${m.id}: ${m.licence}');
      expect(const {null, 'madlad', 'm2m100'}, contains(m.native), reason: m.id);
      if (m.sha256 case final sha?) {
        expect(sha, matches(RegExp(r'^[0-9a-f]{64}$')), reason: m.id);
      }
    }
    // Store-safety rules: NC/SA/LGPL-LR models are hidden in store builds; permissive ones pass.
    expect(allModels.singleWhere((m) => m.id == 'wmt21-x-en').storeSafe, isTrue);
    expect(allModels.singleWhere((m) => m.id == 'm2m100').storeSafe, isTrue);
    expect(allModels.singleWhere((m) => m.id == 'words-grc').storeSafe, isTrue);
    expect(allModels.singleWhere((m) => m.id == 'names-grc').storeSafe, isTrue);
    expect(allModels.singleWhere((m) => m.id == 'marks-older-hebrew-rules').storeSafe, isTrue);
    expect(allModels.singleWhere((m) => m.id == 'words-grc-classical').storeSafe, isFalse);
    expect(allModels.singleWhere((m) => m.id == 'words-grc-koine').storeSafe, isFalse);
    expect(allModels.singleWhere((m) => m.id == 'words-grc-nt').storeSafe, isFalse);
    expect(allModels.singleWhere((m) => m.id == 'words-fr').storeSafe, isFalse);
  });

  test('phrases command finds recurrent, comparative, and corpus phrases', () async {
    final a = Pack.open(
      importPlain(
        'In principio erat verbum. In principio creavit Deus. In principio lux.',
        info('a', 'la', 'plain'),
      ).pack.build(),
    );
    final b = Pack.open(
      importPlain(
        'In principio erat lux. Terra autem erat inanis.',
        info('b', 'la', 'plain'),
      ).pack.build(),
    );
    final lib = MemoryLibrary([a, b]);
    final phrases = commands.singleWhere((c) => c.name == 'phrases');

    final single = await phrases(lib, {'text': 'a', 'length': 2, 'min_count': 2});
    final list = (single['phrases'] as List).cast<Map<String, Object?>>();
    expect(list.first['phrase'], 'In principio');
    expect(list.first['count'], 3);
    expect(phrases.show(single), contains('In principio'));

    // Multi-text corpus mode
    final corpus = await phrases(lib, {'text': 'a,b', 'length': 2, 'min_count': 2});
    final cList = (corpus['phrases'] as List).cast<Map<String, Object?>>();
    expect(cList.first['count'], 4);

    // Invalid parameters rejected cleanly
    await expectLater(() => phrases(lib, {'text': 'a', 'length': 9}), throwsA(isA<UserError>()));
    await expectLater(
      () => phrases(lib, {'text': 'a,b', 'against': 'b'}),
      throwsA(isA<UserError>()),
    );
    await expectLater(
      () => phrases(lib, {'text': 'a', 'sort': 'bogus'}),
      throwsA(isA<UserError>()),
    );
  });

  test('lexicon command aggregates lemmas across analysed texts and filters properly', () async {
    Pack analysed(String id, List<(String text, String lemma, String pos, String gloss)> tokens) {
      final b = PackBuilder(info(id, 'grc', 'plain'))..passage('1');
      for (final (text, lemma, pos, gloss) in tokens) {
        b.token(text, after: ' ', layers: {'lemma': lemma, 'pos': pos, 'gloss': gloss});
      }
      return Pack.open(b.build());
    }

    final p1 = analysed('p1', const [
      ('λόγος', 'λόγος', 'NOUN', 'word'),
      ('λόγον', 'λόγος', 'NOUN', 'word'),
      ('ἦν', 'εἰμί', 'VERB', 'be'),
    ]);
    final p2 = analysed('p2', const [
      ('λόγου', 'λόγος', 'NOUN', 'word'),
      ('θεός', 'θεός', 'NOUN', 'god'),
    ]);
    final raw = Pack.open(importPlain('ἄνθρωπος', info('raw', 'grc', 'plain')).pack.build());
    final lib = MemoryLibrary([p1, p2, raw]);
    final lexicon = commands.singleWhere((c) => c.name == 'lexicon');

    final all = await lexicon(lib, {'language': 'grc'});
    expect(all['texts'], 2);
    expect(all['skipped'], 1);
    final rows = (all['lemmas'] as List).cast<Map<String, Object?>>();
    expect(rows.first['lemma'], 'λόγος');
    expect(rows.first['count'], 3);
    expect(rows.first['works'], 2);
    expect(rows.first['gloss'], 'word');
    expect(lexicon.show(all), contains('λόγος'));

    // Filter by POS and diacritic-insensitive query
    final verbs = await lexicon(lib, {'pos': 'VERB'});
    expect(((verbs['lemmas'] as List).single as Map)['lemma'], 'εἰμί');
    final filtered = await lexicon(lib, {'query': 'θεο'});
    expect(((filtered['lemmas'] as List).single as Map)['lemma'], 'θεός');
  });

  test('paradigm arranges the forms that occur', () async {
    final b = PackBuilder(info('gnt-p', 'grc', 'bible'));
    for (final (ref, form, morph) in const [
      ('JHN.1.1', 'λόγος', 'N-NSM'),
      ('JHN.1.14', 'λόγον', 'N-ASM'),
      ('JHN.2.22', 'λόγον', 'N-ASM'),
    ]) {
      b
        ..passage(ref)
        ..token(form, layers: {'lemma': 'λόγος', 'morph': morph});
    }
    final library = MemoryLibrary([Pack.open(b.build())]);
    final command = commands.singleWhere((c) => c.name == 'paradigm');
    final result = await command(library, {'text': 'gnt-p', 'word': 'λόγος'});
    final said = command.show(result);
    expect(said, contains('noun, masculine (3)\n  nominative:  singular λόγος (1)\n'));
    expect(said, contains('  accusative:  singular λόγον (2)'));
    expect('${result['tables']}', contains('first: JHN.1.14'));
    final none = await command(library, {'text': 'gnt-p', 'word': 'θεός'});
    expect(command.show(none), contains('No inflected forms of θεός'));
  });

  test('study command returns Perseus-style grammatical breakdown for lemma and Strongs', () async {
    final b = PackBuilder(info('gnt-s', 'grc', 'bible'))
      ..passage('JHN.1.1')
      ..token(
        'λόγος',
        after: ' ',
        layers: {
          'lemma': 'λόγος',
          'strong': 'G3056',
          'pos': 'NOUN',
          'morph': 'Case=Nom|Number=Sing',
        },
      )
      ..passage('JHN.1.14')
      ..token(
        'λόγον',
        after: '.',
        layers: {
          'lemma': 'λόγος',
          'strong': 'G3056',
          'pos': 'NOUN',
          'morph': 'Case=Acc|Number=Sing',
        },
      );
    final lib = MemoryLibrary([Pack.open(b.build())]);
    final study = commands.singleWhere((c) => c.name == 'study');

    final byLemma = await study(lib, {'text': 'gnt-s', 'word': 'λογος'});
    expect(byLemma['total'], 2);
    expect((byLemma['features'] as Map)['Case'], {'Acc': 1, 'Nom': 1});
    expect(study.show(byLemma), contains('λόγος: 2 occurrence(s)'));

    final byStrong = await study(lib, {'text': 'gnt-s', 'word': 'G3056'});
    expect(byStrong['by_strong'], isTrue);
    expect(byStrong['total'], 2);
    final ranked = await study(lib, {'text': 'gnt-s', 'word': 'G3056', 'anchor': 1, 'samples': 1});
    expect(study.show(ranked), contains('JHN.1.14 [1]'));
    final scoped = await study(lib, {
      'text': 'gnt-s',
      'word': 'λογος',
      'form': 'λόγον',
      'offset': 1,
    });
    expect(scoped['total'], 2);
    expect(scoped['matching'], 1);
    expect(scoped['samples'], isEmpty);
    await expectLater(
      study(lib, {'text': 'gnt-s', 'word': 'G3056', 'anchor': 999}),
      throwsA(isA<UserError>()),
    );
  });

  test('a model that repeats itself is cut off', () async {
    final text = Pack.open(importPlain('la la la la la.', info('x', 'la', 'plain')).pack.build());
    final r = await translatePassages(_Shelf([]), models.last, text, [0], 'de').single;
    expect(r.text, '[…]');
    expect(r.links, isEmpty);
  });

  test('dictionary forms are stored with the text', () async {
    final forms = importForms(info('f', 'la', 'forms'), ['1\tverba\tverbum\tNOUN\t_']);
    final library = MemoryLibrary([
      open(forms),
      open(importPlain('Verba ne', info('t', 'la', 'plain'))),
    ]);
    final lemmas = commands.singleWhere((c) => c.name == 'lemmas');
    final r = await lemmas(library, {'text': 't'});
    expect(
      [r['known'], r['words'], r['learnt_from']],
      [
        1,
        2,
        ['f'],
      ],
    );
    final text = await library.open('t');
    expect(text.layer('lemma')!.value(0), 'verbum');
    expect(text.info.notes, [lemmaNote]);
    // It can be repeated, but never replaces what people have done.
    await lemmas(library, {'text': 't'});
    await expectLater(() => lemmas(_library, {'text': 'gnt'}), throwsA(isA<UserError>()));
  });

  group('search by meaning', () {
    late _Thoughts library;
    Future<Map<String, Object?>> call(String name, Map<String, Object?> values) =>
        commands.singleWhere((c) => c.name == name)(library, values);
    setUp(() {
      library = _Thoughts([
        open(importPlain('nox est longa\n\nfiat lux magna', info('la', 'la', 'plain'))),
        open(importPlain('Licht ist überall\n\nDunkel ist es', info('de', 'de', 'plain'))),
      ]);
    });
    List<Object?> refs(Map<String, Object?> r) => [
      for (final t in r['texts'] as List)
        for (final h in (t as Map)['hits'] as List) (h as Map)['ref'],
    ];

    test('finds a thought in another language', () async {
      await expectLater(
        call('meaning', {'text': 'la', 'query': 'Licht'}),
        throwsA(isA<UserError>()),
      );
      expect((await call('prepare', {'text': 'la'}))['done'], 2);
      expect(refs(await call('meaning', {'text': 'la', 'query': 'Licht'})), ['2', '1']);
    });

    test('a word leads to the passages that have it, in other texts of the work too', () async {
      // The model takes `Kerze` for night, but it stands where there is light.
      String text(String dark, String light) =>
          [for (var i = 1; i <= 24; i++) i == 7 || i == 8 ? light : dark].join('\n\n');
      library = _Thoughts([
        open(importPlain(text('nox est longa', 'fiat lux magna'), info('w.la', 'la', 'plain'))),
        open(
          importPlain(text('Dunkel ist es', 'Licht gibt die Kerze'), info('w.de', 'de', 'plain')),
        ),
        open(importPlain(text('umbra est longa', 'lux est clara'), info('o', 'la', 'plain'))),
      ]);
      for (final id in ['w.la', 'w.de', 'o']) {
        await call('prepare', {'text': id});
      }
      Future<List<Object?>> first(String id, String query) async =>
          refs(await call('meaning', {'text': id, 'query': query, 'limit': 2}));
      expect(await first('w.la', 'Kerze'), unorderedEquals(['7', '8']));
      expect(await first('w.de', 'Kerzen'), isNot(contains('7')), reason: 'nowhere so');
      expect(await first('o', 'Kerze'), unorderedEquals(['7', '8']), reason: 'another work');
      expect(await first('w.la', 'Dunkel'), isNot(contains('7')), reason: 'is nearly everywhere');

      // Such words need no model.
      final asked = library.asked;
      library.installedModels.clear();
      expect(await first('w.la', 'Kerze'), unorderedEquals(['7', '8']));
      expect(library.asked, asked);
      await expectLater(first('w.la', 'Mond'), throwsA(isA<UserError>()));
    });

    test('directions made beforehand need no model, and must be for the same words', () async {
      Pack luther(String text) => open(importPlain(text, info('luther', 'de', 'plain')));
      const words = 'Licht ist überall\n\nDunkel ist es';
      final maker = _Thoughts([luther(words)]);
      final made = (await openMeaning(maker, await maker.open('luther')))!;
      await prepareMeaning(maker, made).drain<void>();
      final finished = await made.finished();
      Future<_Thoughts> prepared(String text, Uint8List? finished) async {
        library = _Thoughts([luther(text)])..finished = finished;
        expect((await call('prepare', {'text': 'luther'}))['done'], 2);
        expect(library.fetched.single, endsWith('/meaning/luther.meaning'));
        expect(library.stored, hasLength(1));
        return library;
      }

      expect((await prepared(words, finished)).asked, 0);
      // Fetched once is enough.
      await call('prepare', {'text': 'luther'});
      expect(library.fetched, hasLength(1));
      expect((await prepared('Licht war überall\n\nDunkel ist es', finished)).asked, 2);
      expect((await prepared(words, made.bytes)).asked, 2, reason: 'no digest');
      expect((await prepared(words, null)).asked, 2);
    });

    test('what a query says of its language and kind is taken away', () {
      for (final MapEntry(:key, :value) in meaningStyles.entries) {
        final bytes = base64.decode(value.data);
        expect(bytes.length % value.size, 0);
        for (var at = 0; at < bytes.length; at += value.size) {
          final style = Float32List.fromList([
            for (var i = 0; i < value.size; i++) bytes[at + i].toSigned(8) / 1,
          ]);
          toLength1(style);
          // Half of it is style, the other half a direction that says something.
          final said = withoutStyle(key, Float32List(value.size)..[at % 97] = 1);
          final mixed = Float32List.fromList([
            for (var i = 0; i < value.size; i++) said[i] + style[i],
          ]);
          final rest = withoutStyle(key, mixed);
          var alike = 0.0;
          for (var i = 0; i < value.size; i++) {
            alike += rest[i] * said[i];
          }
          expect(alike, greaterThan(0.999));
        }
      }
      // Of another size: not the model that was measured.
      expect(
        withoutStyle('meaning', Float32List.fromList([0.6, 0.8])).map((x) => x.toStringAsFixed(1)),
        ['0.6', '0.8'],
      );
    });

    test('typed Hebrew and Arabic is read without vowel signs, like the texts', () async {
      await call('prepare', {'text': 'la'});
      await call('meaning', {'text': 'la', 'query': 'יְהִי אוֹר, «لِيَكُنْ نُورٌ», été'});
      expect(library.last, 'query: יהי אור, «ليكن نور», été');
    });

    test('a prepared passage needs no model', () async {
      await call('prepare', {'text': 'la'});
      await call('prepare', {'text': 'de'});
      library.asked = 0;
      final r = await call('meaning', {'text': 'la,de', 'from': 'de', 'ref': '1'});
      // Its own text does not give the passage itself.
      expect(refs(r), ['2', '1', '2']);
      expect(library.asked, 0);
    });

    test('a model for certain languages is used when it is asked for', () async {
      library.installedModels.add('meaning-hebrew');
      await library.store(
        importPlain('ויהי אור גדול\n\nויהי חשך גדול', info('he', 'hbo', 'plain')).pack.build(),
      );
      await call('prepare', {'text': 'he'});
      await call('prepare', {'text': 'he', 'model': 'meaning-hebrew'});
      expect(library.stored.keys, ['he meaning', 'he meaning-hebrew']);
      expect(library.last, 'ויהי חשך גדול', reason: 'this model expects no word before the text');
      Future<Object?> search(Map<String, Object?> what) =>
          call('meaning', {'text': 'he', 'model': 'meaning-hebrew', ...what});
      expect(refs((await search({'query': 'אור'}))! as Map<String, Object?>), hasLength(2));
      await expectLater(search({'query': 'Licht'}), throwsA(isA<UserError>()));
      await expectLater(search({'from': 'de', 'ref': '1'}), throwsA(isA<UserError>()));
      await expectLater(search({'text': 'la', 'query': 'אור'}), throwsA(isA<UserError>()));
    });

    test('goes on where it stopped', () async {
      final pack = await library.open('la');
      await prepareMeaning(library, (await openMeaning(library, pack))!).first;
      final index = (await openMeaning(library, pack))!;
      expect((index.done, index.complete), (1, false));
      library.asked = 0;
      await prepareMeaning(library, index).drain<void>();
      expect((library.asked, index.complete), (1, true));
      // Another state of the text starts afresh.
      final changed = open(importPlain('nox est\n\nfiat lux', info('la', 'la', 'plain')));
      expect(MeaningIndex.read(changed, 'meaning', library.stored['la meaning']).done, 0);
    });

    test('long passages are divided at the end of sentences', () {
      final text = [for (var i = 0; i < 12; i++) 'unus duo tres quattuor quinque sex septem octo.'];
      final pack = open(importPlain(text.join(' '), info('x', 'la', 'plain')));
      final pieces = MeaningIndex(pack, 'meaning').pieces;
      expect(pieces.length, 2);
      expect(pack.text(pieces.first.start, pieces.first.end).trim(), endsWith('octo.'));
      expect(pieces.last.end, pack.tokenCount);
    });
  });

  test('a missing model is named', () {
    final call = commands.singleWhere((c) => c.name == 'translate')(_Shelf([], ready: {}), {
      'text': 'gnt',
      'ref': 'JHN.1.1',
    });
    expect(call, throwsA(isA<UserError>()));
  });

  test('folder library rejects unsafe ids and MeaningIndex ignores damaged files', () async {
    final dir = Directory.systemTemp.createTempSync('folio-safe-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final lib = FolderLibrary(dir);
    expect(() => lib.modelFile('../evil'), throwsA(isA<UserError>()));
    expect(() => lib.modelFile('a..b'), throwsA(isA<UserError>()));
    await expectLater(lib.readDirections('gnt', '../evil'), throwsA(isA<UserError>()));
    await expectLater(lib.readDirections('a..b', 'meaning'), throwsA(isA<UserError>()));

    final p = open(importPlain('one two three four five', info('t', 'en', 'plain')));
    final truncatedHeader = utf8.encode(
      jsonEncode({'model': 'meaning', 'words': p.tokenCount, 'pieces': 1, 'size': 8, 'done': 1}),
    );
    final truncated = BytesBuilder()
      ..add(Uint8List.sublistView(ByteData(4)..setUint32(0, truncatedHeader.length, Endian.little)))
      ..add(truncatedHeader)
      ..add(Uint8List(3)); // shorter than 8 bytes
    expect(MeaningIndex.read(p, 'meaning', truncated.takeBytes()).done, 0);
    expect(
      MeaningIndex.read(p, 'meaning', Uint8List.fromList([4, 0, 0, 0, 123, 123, 123, 123])).done,
      0,
    );
  });

  test('PackCache and FolderLibrary evict least-recently-used packs by byte budget', () async {
    final cache = PackCache<String>(maxBytes: 10);
    cache.put('a', 'A', 6);
    cache.put('b', 'B', 6);
    expect(cache.containsKey('a'), isFalse);
    expect(cache.containsKey('b'), isTrue);
    cache.put('c', 'C', 4);
    expect(cache.get('b'), 'B'); // touches b so c becomes oldest
    cache.put('d', 'D', 4);
    expect(
      [cache.containsKey('b'), cache.containsKey('c'), cache.containsKey('d')],
      [true, false, true],
    );
    expect(cache.totalBytes, 10);

    final dir = Directory.systemTemp.createTempSync('folio-lru-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final a = importPlain('alpha beta gamma', info('a', 'en', 'plain')).pack.build();
    final b = importPlain('delta epsilon zeta', info('b', 'en', 'plain')).pack.build();
    final c = importPlain('eta theta iota', info('c', 'en', 'plain')).pack.build();
    final lib = FolderLibrary(dir, cacheBytes: a.length + b.length);
    lib
      ..save('a', a)
      ..save('b', b)
      ..save('c', c);

    await lib.open('a');
    await lib.open('b');
    expect(lib.cachedCount, 2);
    // Searching all texts opens `c` transiently without evicting `a` or `b`.
    final found = await commands.singleWhere((cmd) => cmd.name == 'search')(lib, {
      'text': 'all',
      'query': 'iota',
    });
    expect(found['texts'], hasLength(1));
    expect(lib.cachedCount, 2);

    // Opening `c` permanently evicts the oldest (`a`) to stay within budget.
    await lib.open('c');
    expect(lib.cachedCount, 2);
  });

  test('screen and expand check and derive a provenance-tagged edition layer', () async {
    final b = PackBuilder(info('ms', 'la', 'plain'))
      ..passage('f1r.1')
      ..token('ſcientia')
      ..token('quæſtio')
      ..token('ꝑfectio')
      ..token('coeteris')
      ..token('coeternus')
      ..token('PROBATVR')
      ..token('iusticia')
      ..token('iusticia')
      ..token('iustitia')
      ..token('iustitia', after: '');
    final pack = Pack.open(b.build());
    final lib = MemoryLibrary([pack]);

    final screenCmd = commands.singleWhere((c) => c.name == 'screen');
    final expandCmd = commands.singleWhere((c) => c.name == 'expand');

    final before = await screenCmd(lib, {'text': 'ms'});
    expect(before['total_findings'], 5); // 2 long-s, 1 ligature, 1 abbrev_mark, 1 capital_v
    expect(before['variants_total'], 1);
    expect(screenCmd.show(before), contains('iusticia (2) / iustitia (2)'));

    final expanded = await expandCmd(lib, {
      'text': 'ms',
      'abbreviations': 'pattern\texpansion\tkind\tnote\nꝑ\tper\tliteral\tbarred p\n',
      'spelling': 'form\tedition\treason\ncoeter\tceter\toe→e\ncoetern\tKEEP\tkeep coeternus\n',
      'capital_v': 'yes',
    });
    expect(expanded['changed'], 5);
    expect(expandCmd.show(expanded), contains('diplomatic text unchanged'));

    final updated = await lib.open('ms');
    // Diplomatic layer untouched.
    expect(updated.layer('text')!.value(0), 'ſcientia');
    // Edition layer expanded and indexed.
    expect(updated.layer(editionLayer)!.value(0), 'scientia');
    expect(updated.layer(editionLayer)!.value(1), 'quaestio');
    expect(updated.layer(editionLayer)!.value(2), 'perfectio');
    expect(updated.layer(editionLayer)!.value(3), 'ceteris');
    expect(updated.layer(editionLayer)!.value(4), 'coeternus');
    expect(updated.layer(editionLayer)!.value(5), 'PROBATUR');

    // Screening the edition layer reports 0 mechanical findings.
    final after = await screenCmd(lib, {'text': 'ms', 'layer': 'edition'});
    expect(after['total_findings'], 0);

    // CLI supports --abbreviations=@file and --spelling=@file.
    final temp = Directory.systemTemp.createTempSync('folio_expand_cli_');
    addTearDown(() => temp.deleteSync(recursive: true));
    final folder = FolderLibrary(temp)..save('ms', b.build());
    final abbrevPath = '${temp.path}/abbreviations.tsv';
    File(abbrevPath).writeAsStringSync('ꝑ\tper\tliteral\tbarred p\n');
    expect(await runCli(['expand', 'ms', '--abbreviations=@$abbrevPath'], library: folder), 0);
    final saved = await folder.open('ms');
    expect(saved.layer(editionLayer)!.value(2), 'perfectio');
  });

  test('collate compares two witnesses and reports omissions, spelling, and brackets', () async {
    final a = PackBuilder(info('wit-a', 'la', 'plain'))
      ..passage('1', lead: '«')
      ..token('In')
      ..token('principio')
      ..token('iustitia', after: ' [')
      ..token('Dei', after: '] ')
      ..token('erat', after: '»');
    final b = PackBuilder(info('wit-b', 'la', 'plain'))
      ..passage('1')
      ..token('In')
      ..token('iusticia', after: ' (')
      ..token('Dei', after: ') ')
      ..token('erat', after: '');
    final lib = MemoryLibrary([Pack.open(a.build()), Pack.open(b.build())]);
    final cmd = commands.singleWhere((c) => c.name == 'collate');

    final res = await cmd(lib, {'text': 'wit-a', 'witness': 'wit-b'});
    expect(res['base_words'], 5);
    expect(res['witness_words'], 4);
    expect(res['matched_words'], 3);
    final counts = res['counts'] as Json;
    expect(counts['omission'], 1);
    expect(counts['spelling'], 1);
    expect(counts['punctuation'], 2);
    expect(cmd.show(res), contains('[omission]'));
    expect(cmd.show(res), contains('square bracket'));

    // With spelling=no, spelling-only differences are omitted.
    final strict = await cmd(lib, {'text': 'wit-a', 'witness': 'wit-b', 'spelling': 'no'});
    expect((strict['counts'] as Json)['spelling'], isNull);
    expect(strict['total_flags'], 3);
  });

  test('exportText and folio export support the edition layer with provenance', () async {
    final diplomaticBytes =
        (PackBuilder(info('ms-ed', 'la', 'plain'))
              ..passage('f1r.1')
              ..token('ſcientia', after: ' ')
              ..token('quæſtio', after: ' ')
              ..token('ꝑfectio', after: '.'))
            .build();
    final diplomatic = Pack.open(diplomaticBytes);
    final expanded = expandDiplomatic(
      diplomatic,
      abbreviations: [AbbreviationRule(pattern: 'ꝑ', expansion: 'per', note: 'barred p')],
    );
    final pack = expanded.pack;

    final plainDip = utf8.decode(exportText(pack, 'text'));
    expect(plainDip, contains('ſcientia quæſtio ꝑfectio.'));
    expect(plainDip, isNot(contains('Edition layer expanded')));

    final plainEd = utf8.decode(exportText(pack, 'text', edition: true));
    expect(plainEd, contains('scientia quaestio perfectio.'));
    expect(plainEd, contains('Edition layer expanded'));

    final teiEd = utf8.decode(exportText(pack, 'tei', edition: true));
    expect(teiEd, contains('scientia quaestio perfectio.'));

    final temp = Directory.systemTemp.createTempSync('folio_export_edition_');
    addTearDown(() => temp.deleteSync(recursive: true));
    final folder = FolderLibrary(temp)
      ..save('ms-ed', expanded.bytes)
      ..save('ms-plain', diplomaticBytes);
    final outPath = '${temp.path}/ed.txt';
    expect(
      await runCli(['export', 'ms-ed', '--edition=yes', '--out=$outPath'], library: folder),
      0,
    );
    expect(File(outPath).readAsStringSync(), contains('scientia quaestio perfectio.'));
    // Rejects --edition=yes when pack has no edition layer.
    expect(
      await runCli([
        'export',
        'ms-plain',
        '--edition=yes',
        '--out=${temp.path}/fail.txt',
      ], library: folder),
      isNonZero,
    );
  });

  test(
    'SCH-04 identity resolves four-level IDs, cross-script variants, and ambiguity guards',
    () async {
      final guide =
          PackBuilder(
              PackInfo(
                id: 'guide-he-tibbon',
                title: 'מורה נבוכים',
                author: 'רמב״ם',
                translator: 'Samuel ibn Tibbon',
                language: 'he',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
                references: 'numbers',
              ),
            )
            ..passage('1')
            ..token('שכל');
      final lib = MemoryLibrary([Pack.open(guide.build())]);
      final cmd = commands.firstWhere((c) => c.name == 'identity');

      final byText = await cmd.run(lib, {'text': 'guide-he-tibbon'});
      final ed = byText['edition']! as Map<String, Object?>;
      expect(ed['authorId'], 'author:maimonides');
      expect(ed['workId'], 'work:maimonides/guide-for-the-perplexed');
      expect(
        ed['translationId'],
        'translation:maimonides/guide-for-the-perplexed:he:samuel-ibn-tibbon',
      );
      expect(ed['editionId'], 'guide-he-tibbon');

      final byArabic = await cmd.run(lib, {'query': 'دلالة الحائرين'});
      expect(
        (byArabic['work']! as Map<String, Object?>)['id'],
        'work:maimonides/guide-for-the-perplexed',
      );
      expect((byArabic['editions']! as List).length, 1);

      final bare = await cmd.run(lib, {'query': 'Gregory'});
      expect(bare['ambiguous'], isTrue);
      expect(cmd.show(bare), contains('Ambiguous bare short author name'));

      final authorsTsv = await cmd.run(lib, {'kind': 'authors', 'format': 'tsv'});
      expect(cmd.show(authorsTsv), startsWith('author_id\tpreferred_name\tfloruit\t'));
      expect(cmd.show(authorsTsv), contains('author:john-scottus-eriugena\tJohn Scottus Eriugena'));
      final worksTsv = await cmd.run(lib, {'query': 'Periphyseon', 'format': 'tsv'});
      expect(cmd.show(worksTsv), startsWith('work_id\tauthor_id\tpreferred_title\t'));
      expect(cmd.show(worksTsv), contains('work:john-scottus-eriugena/periphyseon'));
      final authorsMd = await cmd.run(lib, {'kind': 'authors', 'format': 'markdown'});
      expect(cmd.show(authorsMd), contains('# Canonical Scholarly Authors ('));
      expect(cmd.show(authorsMd), contains('`author:maximus-confessor`'));
      final worksMd = await cmd.run(lib, {'query': 'Periphyseon', 'format': 'markdown'});
      expect(cmd.show(worksMd), contains('# Canonical Scholarly Works ('));
      expect(cmd.show(worksMd), contains('`work:john-scottus-eriugena/periphyseon`'));
    },
  );

  test('PARITY-01 usage screens local vs ungranted remote providers fail-closed', () async {
    final cmd = commands.firstWhere((c) => c.name == 'usage');
    final localUsage = await cmd.run(_library, {'text': 'gnt'});
    final localPerm = localUsage['providerPermission']! as Map<String, Object?>;
    expect(localPerm['provider'], 'local');
    expect(localPerm['allowed'], isTrue);
    expect(localPerm['status'], 'active');

    final remoteUsage = await cmd.run(_library, {'text': 'gnt', 'provider': 'remote-api'});
    final remotePerm = remoteUsage['providerPermission']! as Map<String, Object?>;
    expect(remotePerm['provider'], 'remote-api');
    expect(remotePerm['allowed'], isFalse);
    expect(remotePerm['status'], 'missing');
  });

  test('SCH-03 terms supports domain, language, and passage concept detection across languages', () async {
    final faPack = open(
      importPlain('سعادت و فضیلت در فلسفه اخلاق', info('ethics-fa', 'fa', 'numbers')),
    );
    final dePack = open(
      importPlain('Die Tugend und die Glückseligkeit', info('ethics-de', 'de', 'numbers')),
    );
    final lib = MemoryLibrary([faPack, dePack]);
    final cmd = commands.firstWhere((c) => c.name == 'terms');

    // Domain + language filter
    final ethicsSa = await cmd.run(lib, {'domain': 'Ethics', 'language': 'sa'});
    final ethicsConcepts = (ethicsSa['concepts']! as List).cast<Map<String, Object?>>();
    expect(
      ethicsConcepts.map((c) => c['id']),
      containsAll(['virtue-arete', 'justice-dikaiosyne', 'happiness-eudaimonia']),
    );
    for (final c in ethicsConcepts) {
      final exprs = (c['expressions']! as List).cast<Map<String, Object?>>();
      expect(exprs.every((e) => e['language'] == 'sa'), isTrue);
    }
    expect(
      (ethicsSa['languages']! as List).cast<String>(),
      containsAll(['ar', 'he', 'grc', 'la', 'fa', 'syc', 'sa', 'en', 'de', 'fr']),
    );

    // Passage detection on Persian text finds virtue-arete and happiness-eudaimonia
    // and collects attestations from both Persian and German installed editions.
    final detected = await cmd.run(lib, {'text': 'ethics-fa', 'ref': '1'});
    final found = (detected['concepts']! as List).cast<Map<String, Object?>>();
    expect(found.map((c) => c['id']), containsAll(['virtue-arete', 'happiness-eudaimonia']));
    final virtue = found.firstWhere((c) => c['id'] == 'virtue-arete');
    final atts = (virtue['attestations']! as List).cast<Map<String, Object?>>();
    expect(atts.map((a) => a['editionId']), containsAll(['ethics-fa', 'ethics-de']));

    // Cross-edition terminology audit (`--with`) matches فضیلت → Tugend and سعادت → Glückseligkeit.
    final audit = await cmd.run(lib, {'text': 'ethics-fa', 'with': 'ethics-de'});
    expect(audit['matchedCount'], greaterThanOrEqualTo(2));
    expect(audit['unmatchedCount'], 0);
    final shown = cmd.show(audit);
    expect(shown, contains('Terminology comparison: ethics-fa → ethics-de'));
    expect(shown, contains('Tugend'));
    expect(shown, contains('Glückseligkeit'));

    // TSV output for both glossary export and --with comparison audit, plus inline --glossary.
    final tsvGlossary = await cmd.run(lib, {'domain': 'Ethics', 'language': 'sa', 'format': 'tsv'});
    expect(cmd.show(tsvGlossary), contains('id\tlabel\tdomain\tsense\tloci\texpressions'));
    expect(cmd.show(tsvGlossary), contains('virtue-arete'));

    final customTsv = 'custom-akhlaq\tMoral Character\tEthics\tfa: اخلاق; de: Tugend';
    final customAudit = await cmd.run(lib, {
      'text': 'ethics-fa',
      'with': 'ethics-de',
      'glossary': customTsv,
      'query': 'custom-akhlaq',
      'format': 'tsv',
    });
    expect(customAudit['matchedCount'], 1);
    expect(cmd.show(customAudit), contains('custom-akhlaq'));
    expect(cmd.show(customAudit), contains('\tmatched\t'));

    // Whole-work concept profile when --text is passed without --ref (plus TSV & co-occurrences).
    final profiled = await cmd.run(lib, {'text': 'ethics-de'});
    final profile = profiled['profile']! as Map<String, Object?>;
    expect(profile['editionId'], 'ethics-de');
    expect(profile['passagesWithTerms'], 1);
    expect(profile['coOccurrences'], isNotEmpty);
    expect(cmd.show(profiled), contains('Concept profile:'));
    expect(cmd.show(profiled), contains('Co-occurring concepts:'));
    final profileTsv = await cmd.run(lib, {'text': 'ethics-de', 'format': 'tsv'});
    expect(cmd.show(profileTsv), startsWith('concept_id\tlabel\tdomain\tpassage_count\t'));
    final profileMd = await cmd.run(lib, {'text': 'ethics-de', 'format': 'markdown'});
    expect(cmd.show(profileMd), contains('# Philosophical Concept Profile:'));
    expect(cmd.show(profileMd), contains('`virtue-arete`'));
    final queryMd = await cmd.run(lib, {'query': 'active intellect', 'format': 'markdown'});
    expect(cmd.show(queryMd), contains('# Active Intellect (`active-intellect`)'));
    expect(cmd.show(queryMd), contains('| Language | Form | Transliteration | Variants |'));

    // Cross-work concept profile comparison across Persian & German via --profile_with.
    final profileCmp = await cmd.run(lib, {
      'text': 'ethics-fa',
      'profile_with': 'ethics-de',
      'format': 'tsv',
    });
    final cmpMap = profileCmp['profileComparison']! as Map<String, Object?>;
    expect(cmpMap['sharedCount'], greaterThanOrEqualTo(2));
    expect(cmd.show(profileCmp), startsWith('status\tconcept_id\tlabel\tdomain\t'));
    expect(cmd.show(profileCmp), contains('shared\tvirtue-arete\t'));
    final profileCmpMd = await cmd.run(lib, {
      'text': 'ethics-fa',
      'profile_with': 'ethics-de',
      'format': 'markdown',
    });
    expect(cmd.show(profileCmpMd), contains('# Cross-Work Concept Comparison:'));
    expect(cmd.show(profileCmpMd), contains('`virtue-arete`'));

    // Cross-corpus concept profile via comma-separated IDs & CAT-07 scope:<facet-expr>.
    final corpusRes = await cmd.run(lib, {'text': 'ethics-fa,ethics-de', 'format': 'tsv'});
    final corpusMap = corpusRes['corpusProfile']! as Map<String, Object?>;
    expect(corpusMap['editionCount'], 2);
    expect((corpusMap['languages']! as List).cast<String>(), containsAll(['fa', 'de']));
    expect(
      cmd.show(corpusRes),
      startsWith('concept_id\tlabel\tdomain\twork_count\ttotal_passages\tlanguages\t'),
    );
    expect(cmd.show(corpusRes), contains('virtue-arete\t'));
    final corpusMd = await cmd.run(lib, {'text': 'ethics-fa,ethics-de', 'format': 'markdown'});
    expect(cmd.show(corpusMd), contains('# Subcorpus Concept Profile:'));
    expect(cmd.show(corpusMd), contains('`virtue-arete`'));

    final scopedRes = await cmd.run(lib, {'text': 'scope:lang:de'});
    final scopedCorpus = scopedRes['corpusProfile']! as Map<String, Object?>;
    expect(scopedCorpus['editionIds'], ['ethics-de']);
    expect(scopedRes['scope'], isA<Map<Object?, Object?>>());
    expect(cmd.show(scopedRes), contains('Corpus concept profile: 1 editions (de)'));
    final scopedVirtue = (scopedRes['concepts']! as List).cast<Map<String, Object?>>().firstWhere(
      (c) => c['id'] == 'virtue-arete',
    );
    final scopedAtts = (scopedVirtue['attestations']! as List).cast<Map<String, Object?>>();
    expect(scopedAtts.every((a) => a['editionId'] == 'ethics-de'), isTrue);

    // Concept co-occurrence network export (--format=graphml & --format=dot) and --progression=yes.
    final gmlRes = await cmd.run(lib, {'text': 'ethics-fa,ethics-de', 'format': 'graphml'});
    expect(cmd.show(gmlRes), contains('<graphml '));
    expect(cmd.show(gmlRes), contains('virtue-arete'));
    final dotRes = await cmd.run(lib, {'text': 'ethics-de', 'format': 'dot'});
    expect(cmd.show(dotRes), startsWith('graph '));
    expect(cmd.show(dotRes), contains('--'));
    final progRes = await cmd.run(lib, {'text': 'ethics-de', 'progression': 'yes', 'bins': 2});
    expect(progRes['progression'], isA<Map<Object?, Object?>>());
    expect(cmd.show(progRes), contains('Concept progression:'));
    final progTsv = await cmd.run(lib, {
      'text': 'ethics-de',
      'progression': 'yes',
      'format': 'tsv',
    });
    expect(cmd.show(progTsv), startsWith('concept_id\tlabel\tdomain\ttotal_passages\t'));

    // Edition × concept frequency matrix (--matrix=yes --format=csv|tsv --per_thousand=yes).
    final matRes = await cmd.run(lib, {
      'text': 'ethics-fa,ethics-de',
      'matrix': 'yes',
      'format': 'csv',
      'per_thousand': 'yes',
    });
    expect(matRes['matrix'], isA<Map<Object?, Object?>>());
    expect(cmd.show(matRes), startsWith('edition_id,title,language,total_passages,'));
    expect(cmd.show(matRes), contains('ethics-de'));
    final matText = await cmd.run(lib, {'text': 'scope:lang:de', 'matrix': 'yes'});
    expect(cmd.show(matText), contains('Concept matrix: 1 edition(s)'));

    // Cross-language conceptual similarity ranking (--similar=yes --format=tsv).
    final simRes = await cmd.run(lib, {
      'text': 'ethics-fa,ethics-de',
      'similar': 'yes',
      'format': 'tsv',
    });
    expect(simRes['similarity'], isA<List<Object?>>());
    expect(
      cmd.show(simRes),
      startsWith('first_edition\tfirst_language\tsecond_edition\tsecond_language\t'),
    );
    expect(cmd.show(simRes), contains('ethics-fa\tfa\tethics-de\tde\t'));

    // SCH-08: folio historical-dict --format=tsv exports filtered dictionaries and resolved citations.
    final hdTsvCmd = commands.firstWhere((c) => c.name == 'historical-dict');
    final hdDicts = await hdTsvCmd.run(lib, {
      'language': 'la',
      'target_language': 'de',
      'format': 'tsv',
    });
    expect(hdTsvCmd.show(hdDicts), startsWith('id\ttitle\tauthor\tyear\t'));
    expect(hdTsvCmd.show(hdDicts), contains('ingerslev-la-de\t'));
    final hdTsvCites = await hdTsvCmd.run(lib, {
      'citations': 'Arist. Metaph. 1028a; BSB II.1.14',
      'format': 'tsv',
    });
    expect(hdTsvCmd.show(hdTsvCites), startsWith('work\tref\tresolved_work_id\t'));
    expect(hdTsvCmd.show(hdTsvCites), contains('work:aristotle/metaphysics'));

    // SCH-09: folio apparatus / critical_apparatus extracts, filters, exports, and computes witness agreement.
    final appCmd = commands.firstWhere((c) => c.name == 'apparatus');
    final appBuilder = PackBuilder(info('wit-base', 'la', 'numbers'))
      ..passage('1.1')
      ..token('principium', after: ' ')
      ..token('sapientiae', after: ' ')
      ..token('timor')
      ..annotations.addAll([
        Annotation('reading', 0, 1, {'text': 'initium', 'wit': '#A #B', 'note': 'fol. 1r'}),
        Annotation('reading', 0, 2, {'text': 'principium verae', 'wit': '#C'}),
        Annotation('unclear', 2, 3, {'text': 'amor', 'wit': '#B', 'cert': 'low'}),
      ]);
    final witB = PackBuilder(info('wit-b', 'la', 'numbers'))
      ..passage('1.1')
      ..token('initium', after: ' ')
      ..token('sapientiae', after: ' ')
      ..token('timor');
    final appLib = MemoryLibrary([Pack.open(appBuilder.build()), Pack.open(witB.build())]);
    final appRes = await appCmd.run(appLib, {'text': 'wit-base'});
    expect(appCmd.show(appRes), contains('Apparatus: wit-base'));
    expect(appCmd.show(appRes), contains('principium ] initium'));
    final appOverlap = await appCmd.run(appLib, {
      'text': 'wit-base',
      'overlapping': 'yes',
      'format': 'markdown',
    });
    expect(appCmd.show(appOverlap), contains('### 1.1'));
    expect(appCmd.show(appOverlap), contains('principium ] initium'));
    expect(appCmd.show(appOverlap), isNot(contains('amor')));
    final appTsv = await appCmd.run(appLib, {'text': 'wit-base', 'witness': 'B', 'format': 'tsv'});
    expect(appCmd.show(appTsv), startsWith('ref\tkind\tstart\tend\tlemma\treading\twitnesses\t'));
    expect(appCmd.show(appTsv), contains('initium'));
    final appAgree = await appCmd.run(appLib, {
      'text': 'wit-base,wit-b',
      'agreement': 'yes',
      'format': 'tsv',
    });
    expect(appCmd.show(appAgree), startsWith('witness_a\twitness_b\tshared_passages\texact\t'));
    expect(appCmd.show(appAgree), contains('wit-base\twit-b\t1\t0\t0\t1'));
    final appAgreeMd = await appCmd.run(appLib, {
      'text': 'wit-base,wit-b',
      'agreement': 'yes',
      'format': 'markdown',
    });
    expect(appCmd.show(appAgreeMd), contains('# Witness Agreement Matrix'));
    expect(appCmd.show(appAgreeMd), contains('| `wit-base` | `wit-b` |'));

    // SCH-05: folio quotations --proclitics=yes --format=tsv matches Syriac proclitic quotations.
    final quoteCmd = commands.firstWhere((c) => c.name == 'quotations');
    final sycSrc = PackBuilder(info('arist-syc', 'syc', 'numbers'))
      ..passage('3.5')
      ..token('ܗܘܢܐ', after: ' ')
      ..token('ܥܒܘܕܐ', after: ' ')
      ..token('ܡܦܩ', after: ' ')
      ..token('ܡܬܝܕܥܢܐ');
    final sycCit = PackBuilder(info('barheb-syc', 'syc', 'numbers'))
      ..passage('1.1')
      ..token('ܐܡܪ', after: ' ')
      ..token('ܕܗܘܢܐ', after: ' ')
      ..token('ܥܒܘܕܐ', after: ' ')
      ..token('ܡܦܩ', after: ' ')
      ..token('ܠܡܬܝܕܥܢܐ');
    final quoteLib = MemoryLibrary([Pack.open(sycSrc.build()), Pack.open(sycCit.build())]);
    final quoteTsv = await quoteCmd.run(quoteLib, {
      'text': 'barheb-syc',
      'source': 'arist-syc',
      'proclitics': 'yes',
      'format': 'tsv',
    });
    expect(quoteTsv['stripSemiticProclitics'], isTrue);
    expect((quoteTsv['summary']! as Map)['totalCandidates'], 1);
    expect(quoteCmd.show(quoteTsv), startsWith('citing_edition\tciting_ref\tciting_start\t'));
    expect(quoteCmd.show(quoteTsv), contains('barheb-syc\t1.1\t1\t5\tarist-syc\t3.5'));
    final quoteMd = await quoteCmd.run(quoteLib, {
      'text': 'barheb-syc',
      'source': 'arist-syc',
      'proclitics': 'yes',
      'format': 'markdown',
    });
    expect(quoteCmd.show(quoteMd), contains('# Quotation Candidates Report'));
    expect(quoteCmd.show(quoteMd), contains('barheb-syc 1.1'));

    // Cross-language Anki TSV deck generation via --format=anki --language=grc,ar.
    final ankiDeck = await cmd.run(lib, {
      'domain': 'Ethics',
      'language': 'grc,ar',
      'format': 'anki',
    });
    expect(ankiDeck['sourceLanguage'], 'grc');
    expect(ankiDeck['targetLanguage'], 'ar');
    expect((ankiDeck['count']! as int), greaterThanOrEqualTo(5));
    expect(cmd.show(ankiDeck), startsWith('#separator:tab'));
    expect(cmd.show(ankiDeck), contains('grc-ar'));

    // SCH-10 × SCH-03: folio reception --trace=yes --terms maps concepts across the reception chain.
    final recCmd = commands.firstWhere((c) => c.name == 'reception');
    final recRes = await recCmd.run(lib, {
      'query': 'work:aristotle/de-anima',
      'trace': 'yes',
      'reviewed': 'yes',
      'terms': 'active intellect',
    });
    final bridge = recRes['terminologyBridge']! as Map<String, Object?>;
    expect(bridge['languages'], containsAll(['grc', 'ar', 'jrb', 'he', 'la', 'fr']));
    expect(recCmd.show(recRes), contains('Terminology bridge'));
    expect(recCmd.show(recRes), contains('العقل الفعّال'));
    final recTsv = await recCmd.run(lib, {
      'query': 'work:aristotle/de-anima',
      'trace': 'yes',
      'reviewed': 'yes',
      'format': 'tsv',
    });
    expect(recCmd.show(recTsv), startsWith('id\tsource_work_id\tsource_language\trelation\t'));
    final recGml = await recCmd.run(lib, {
      'query': 'work:aristotle/de-anima',
      'trace': 'yes',
      'format': 'graphml',
    });
    expect(
      recCmd.show(recGml),
      contains('<graphml xmlns="http://graphml.graphdrawing.org/xmlns">'),
    );
    final recDot = await recCmd.run(lib, {'format': 'dot', 'reviewed': 'yes'});
    expect(recCmd.show(recDot), startsWith('digraph reception_graph {'));

    // SCH-06: folio shelfmarks --format=tsv reconciles Süleymaniye & CUL Geniza variants.
    final shelfCmd = commands.firstWhere((c) => c.name == 'shelfmarks');
    final shelfTsv = await shelfCmd.run(lib, {
      'references':
          'DARE|Istanbul, Süleymaniye, Ayasofya 2457|work:ibn-rushd/tahafut-al-tahafut||13th c.\n'
          'OpenITI|Ayasofya 2457|work:ibn-rushd/tahafut-al-tahafut||1289\n'
          'FGP|CUL T-S Ar. 43.1|work:maimonides/guide-of-the-perplexed||12th c.',
      'format': 'tsv',
    });
    expect(shelfCmd.show(shelfTsv), startsWith('canonical_key\tkind\trepository\t'));
    expect(shelfCmd.show(shelfTsv), contains('ms:suleymaniye:ayasofya:2457'));
    expect(shelfCmd.show(shelfTsv), contains('ms:cul:ts:ar. 43.1'));
    expect((shelfTsv['summary']! as Map)['reconciledMultiAuthorityWitnesses'], 1);
    final shelfMd = await shelfCmd.run(lib, {
      'references':
          'DARE|Istanbul, Süleymaniye, Ayasofya 2457|work:ibn-rushd/tahafut-al-tahafut||13th c.\n'
          'OpenITI|Ayasofya 2457|work:ibn-rushd/tahafut-al-tahafut||1289\n'
          'FGP|CUL T-S Ar. 43.1|work:maimonides/guide-of-the-perplexed||12th c.',
      'conflicts_only': 'yes',
      'format': 'markdown',
    });
    expect(shelfCmd.show(shelfMd), contains('# Shelfmark Reconciliation Report'));
    expect(shelfCmd.show(shelfMd), contains('ms:suleymaniye:ayasofya:2457'));
    expect(shelfCmd.show(shelfMd), isNot(contains('ms:cul:ts:ar. 43.1')));

    // SCH-07: folio diplomatic --rules=medieval --summary=yes expands scholastic contractions.
    final msPack = open(importPlain('ꝙ ē tñ', info('ms-la', 'la', 'numbers')));
    final msLib = MemoryLibrary([msPack]);
    final dipCmd = commands.firstWhere((c) => c.name == 'diplomatic');
    final dipRes = await dipCmd.run(msLib, {
      'text': 'ms-la',
      'rules': 'medieval',
      'summary': 'yes',
    });
    final dipSummary = dipRes['summary']! as Map<String, Object?>;
    expect(dipSummary['offsetsVerified'], isTrue);
    expect(dipSummary['expandedCount'], greaterThanOrEqualTo(3));
    expect(dipCmd.show(dipRes), contains('offsetsVerified=true'));
    expect(dipCmd.show(dipRes), contains('quod est tamen'));
    final dipTsv = await dipCmd.run(msLib, {'text': 'ms-la', 'rules': 'medieval', 'format': 'tsv'});
    expect(dipCmd.show(dipTsv), startsWith('edition_id\tfolio\tscan_number\tfirst_passage\t'));
    expect(dipCmd.show(dipTsv), contains('\tyes\tꝙ ē tñ\tquod est tamen'));
    final dipMd = await dipCmd.run(msLib, {
      'text': 'ms-la',
      'rules': 'medieval',
      'format': 'markdown',
    });
    expect(dipCmd.show(dipMd), contains('# Diplomatic / Normalized Synchronization Report'));
    expect(dipCmd.show(dipMd), contains('quod est tamen'));

    // SCH-08 × SCH-04: folio historical-dict filters by language and resolves inline citations.
    final hdCmd = commands.firstWhere((c) => c.name == 'historical-dict');
    final hdFiltered = await hdCmd.run(lib, {'language': 'la', 'target_language': 'de'});
    expect(
      (hdFiltered['dictionaries']! as List).cast<Map<String, Object?>>().map((d) => d['id']),
      containsAll(['georges', 'georges-1843']),
    );
    final hdCites = await hdCmd.run(lib, {
      'citations': 'See Arist. Metaph. 1028a; Porph. Isag. 2.15; BSB II.2.31.',
    });
    final extracted = (hdCites['extractedCitations']! as List).cast<Map<String, Object?>>();
    expect(
      extracted.map((c) => c['canonicalWorkId']),
      containsAll([
        'work:aristotle/metaphysics',
        'work:porphyry/isagoge',
        'work:shankara/brahmasutrabhashya',
      ]),
    );
    expect(hdCmd.show(hdCites), contains('→ work:porphyry/isagoge'));
    final hdDictMd = await hdCmd.run(lib, {
      'language': 'la',
      'target_language': 'de',
      'format': 'markdown',
    });
    expect(hdCmd.show(hdDictMd), contains('# Historical Dictionary Register'));
    expect(hdCmd.show(hdDictMd), contains('`georges`'));
    final hdCiteMd = await hdCmd.run(lib, {
      'citations': 'See Eriug. Periph. I.441; Ghaz. Mustasfa I.',
      'format': 'markdown',
    });
    expect(hdCmd.show(hdCiteMd), contains('# Resolved Historical Dictionary Citations'));
    expect(hdCmd.show(hdCiteMd), contains('`work:john-scottus-eriugena/periphyseon`'));
    expect(hdCmd.show(hdCiteMd), contains('`work:al-ghazali/al-mustasfa`'));
  });

  test('BIB-10, MED-33, EVD-03 CLI/MCP commands: lxx, dependence, and marks-evidence', () async {
    // 1. BIB-10: MT + LXX packs with Strong's links across Psalm numbering shift
    final mtBuilder = PackBuilder(
      PackInfo(
        id: 'mt-cli',
        title: 'MT CLI Fixture',
        language: 'he',
        references: 'bible',
        numbering: 'original',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'MT Fixture',
        source: 'fixture',
      ),
    );
    mtBuilder.passage('PSA.23.6');
    mtBuilder
      ..token('טוֹב', after: ' ')
      ..token('וָחֶסֶד', after: '');
    mtBuilder
      ..layer('lemma~', ['טוֹב', 'חֶסֶד'])
      ..layer('strong', ['H2896', 'H2617']);

    final lxxBuilder = PackBuilder(
      PackInfo(
        id: 'lxx-cli',
        title: 'LXX CLI Fixture',
        language: 'grc',
        references: 'bible',
        numbering: 'lxx',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'LXX Fixture',
        source: 'fixture',
      ),
    );
    lxxBuilder.passage('PSA.22.6');
    lxxBuilder
      ..token('τὸ', after: ' ')
      ..token('ἔλεος', after: '');
    lxxBuilder
      ..layer('lemma~', ['ὁ', 'ἔλεος'])
      ..layer('strong', ['', 'H2617']);

    // 2. MED-33: Latin source + scholastic citing pack with verbatim quote & paraphrase
    final srcBuilder = PackBuilder(
      PackInfo(
        id: 'da-la',
        title: 'De anima Latin (13th century)',
        author: 'Aristotle',
        language: 'la',
        references: 'numbers',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Aristotle Fixture',
        source: 'fixture',
        edition: 'Critical philosophy edition 1260',
      ),
    );
    srcBuilder.passage('3.5');
    for (final (i, w) in const [
      'intellectus',
      'agens',
      'separabilis',
      'impassibilis',
      'immixtus',
      'substantia',
    ].indexed) {
      srcBuilder.token(w, after: i < 5 ? ' ' : '');
    }
    srcBuilder.layer('lemma~', [
      'intellectus',
      'agens',
      'separabilis',
      'impassibilis',
      'immixtus',
      'substantia',
    ]);

    final citeBuilder = PackBuilder(
      PackInfo(
        id: 'st-la',
        title: 'Summa theologiae (13th century)',
        author: 'Thomas Aquinas',
        language: 'la',
        references: 'numbers',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Aquinas Fixture',
        source: 'fixture',
        edition: 'Critical philosophy edition 1270',
      ),
    );
    citeBuilder.passage('q79.a4');
    for (final (i, w) in const [
      'substantiam',
      'intellectus',
      'agentis',
      'separabilem',
      'immixtam',
    ].indexed) {
      citeBuilder.token(w, after: i < 4 ? ' ' : '');
    }
    citeBuilder.layer('lemma~', ['substantia', 'intellectus', 'agens', 'separabilis', 'immixtus']);

    // 3. EVD-03: Arabic pack with editorial case ending + generated lexical final sukūn
    final arBuilder = PackBuilder(
      PackInfo(
        id: 'ar-evd',
        title: 'Kitab al-Shifa (11th century)',
        author: 'Ibn Sina',
        language: 'ar',
        references: 'numbers',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Ibn Sina Fixture',
        source: 'fixture',
        edition: 'Cairo 1952 critical philosophy edition',
      ),
    );
    arBuilder.passage('1');
    arBuilder
      ..token('كِتَابٌ', after: ' ')
      ..token('من', after: '');
    arBuilder
      ..layer(markedLayer, ['', 'مِنْ'])
      ..layer(marksLayer, ['', '*95']);

    final lib = MemoryLibrary([
      Pack.open(mtBuilder.build()),
      Pack.open(lxxBuilder.build()),
      Pack.open(srcBuilder.build()),
      Pack.open(citeBuilder.build()),
      Pack.open(arBuilder.build()),
    ]);

    // Verify `lxx` divergence mode and lexical correspondence mode
    final lxxCmd = commands.firstWhere((c) => c.name == 'lxx');
    final jerDiv = await lxxCmd.run(lib, {'book': 'JER.46.1'});
    expect((jerDiv['divergences']! as List), isNotEmpty);
    expect(lxxCmd.show(jerDiv), contains('JER 46–51'));

    final lxxLex = await lxxCmd.run(lib, {'hebrew': 'mt-cli', 'greek': 'lxx-cli', 'query': 'חסד'});
    final renderings = (lxxLex['renderings']! as List).cast<Json>();
    expect(renderings.single['targetLemma'], 'ἔλεος');
    expect(renderings.single['editorialCount'], 1);
    expect(lxxCmd.show(lxxLex), contains('ἔλεος'));

    // Verify `dependence` combined lemma + paraphrase command
    final depCmd = commands.firstWhere((c) => c.name == 'dependence');
    final dep = await depCmd.run(lib, {
      'query': 'intellectus,agens',
      'text': 'st-la',
      'source': 'da-la',
      'match_all': 'yes',
    });
    expect((dep['concordanceHits']! as List), hasLength(2));
    expect((dep['paraphrases']! as List), hasLength(1));
    expect(depCmd.show(dep), contains('Paraphrase candidates (unreviewed)'));

    // Verify `marks-evidence` single-edition audit AND catalogue filtering
    final evdCmd = commands.firstWhere((c) => c.name == 'marks-evidence');
    final audit = await evdCmd.run(lib, {'text': 'ar-evd'});
    final metrics = audit['metrics']! as Json;
    expect(metrics['editorialMarkedWords'], 1);
    expect(metrics['generatedMarkedWords'], 1);
    expect(metrics['grammaticalCaseEndingCount'], 1);
    expect(metrics['visibleFinalMarkCount'], 2);
    expect(metrics['lexicalFinalMarkCount'], 1);
    expect(evdCmd.show(audit), contains('caseEndings=1'));

    final cat = await evdCmd.run(lib, {
      'language': 'ar',
      'genre': 'philosophy',
      'century_min': 10,
      'century_max': 12,
    });
    final eds = (cat['editions']! as List).cast<Json>();
    expect(eds.map((e) => e['id']), ['ar-evd']);
    expect(evdCmd.show(cat), contains('ar-evd'));
  });

  test('CAT-05 citation CLI/MCP command formats Chicago/MLA and reports page evidence', () async {
    final builder = PackBuilder(
      PackInfo(
        id: 'farabi-ara',
        title: 'Kitab al-Siyasa',
        author: 'Abu Nasr al-Farabi',
        language: 'ar',
        references: 'numbers',
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: 'Arabic Wikisource contributors',
        source: 'Arabic Wikisource',
        revision: '09d1faf2',
        edition: 'Beirut 1964',
      ),
    );
    builder.passage('1');
    builder.token('المبادئ', after: ' ');
    builder.token('الأولى', after: '');
    builder.annotations.add(Annotation('page', 0, 1, {'n': 'p. 31', 'edition': 'Beirut 1964'}));
    builder.passage('2');
    builder.token('الثاني', after: '');
    builder.annotations.add(
      Annotation('page', 2, 2, {'n': 'scan-0032', 'canvas': 'https://iiif.example/32'}),
    );

    final lib = MemoryLibrary([Pack.open(builder.build())]);
    final cmd = commands.firstWhere((c) => c.name == 'citation');
    expect(cmd.tool, 'format_citation');

    // Verified printed pagination with optional reviewed native & transliterated titles
    final printed = await cmd.run(lib, {
      'text': 'farabi-ara',
      'ref': '1',
      'native_title': 'كتاب السياسة المدنية',
      'transliterated_title': 'Kitāb al-Siyāsa al-Madaniyya',
    });
    expect(printed['editionId'], 'farabi-ara');
    expect(printed['sourceVersion'], '09d1faf2');
    final evPrint = printed['pageEvidence']! as Json;
    expect(evPrint['kind'], 'editionPrintPage');
    expect(evPrint['verifiedPrintPagination'], isTrue);
    expect(evPrint['labels'], ['p. 31']);
    final styles = printed['styles']! as Json;
    expect(styles['chicagoNote'], contains('p. 31'));
    expect(styles['chicagoNote'], contains('كتاب السياسة المدنية'));
    expect(styles['chicagoNote'], contains('[Kitāb al-Siyāsa al-Madaniyya]'));
    expect(styles['mlaWorksCited'], contains('rev. 09d1faf2'));
    final shownAll = cmd.show(printed);
    expect(shownAll, contains('Chicago (note):'));
    expect(shownAll, contains('MLA (works cited):'));
    expect(shownAll, contains('Edition print page (p. 31)'));

    // Scan-only passage omits printed pagination with explicit explanation
    final scan = await cmd.run(lib, {'text': 'farabi-ara', 'ref': '2', 'style': 'mla_in_text'});
    expect(scan['selectedStyle'], 'mlaInText');
    final evScan = scan['pageEvidence']! as Json;
    expect(evScan['kind'], 'scanImage');
    expect(evScan['verifiedPrintPagination'], isFalse);
    expect(evScan['omissionReason'], isNotNull);
    final shownMla = cmd.show(scan);
    expect(shownMla, contains('al-Farabi'));
    expect(shownMla, isNot(contains('Chicago (note):')));
    expect(shownMla, contains('Note:'));
  });

  test('CAT-07 scopes CLI/MCP command saves/resolves scopes and powers search & kwic', () async {
    final grc = PackBuilder(
      PackInfo(
        id: 'plato-grc',
        title: 'Republic',
        author: 'Plato',
        language: 'grc',
        references: 'plain',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Fixture',
        source: 'Perseus',
        revision: 'r1',
      ),
    );
    grc
      ..passage('1')
      ..token('λόγος', after: ' ')
      ..token('ἀληθής', after: '');

    final lat = PackBuilder(
      PackInfo(
        id: 'aquinas-la',
        title: 'Summa',
        author: 'Thomas Aquinas',
        language: 'la',
        references: 'plain',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Fixture',
        source: 'Open Latin',
        revision: 'r2',
      ),
    );
    lat
      ..passage('1')
      ..token('veritas', after: ' ')
      ..token('ratio', after: '');

    final lib = MemoryLibrary([Pack.open(grc.build()), Pack.open(lat.build())]);
    final scopesCmd = commands.firstWhere((c) => c.name == 'scopes');
    final searchCmd = commands.firstWhere((c) => c.name == 'search');
    final kwicCmd = commands.firstWhere((c) => c.name == 'kwic');
    expect(scopesCmd.tool, 'search_scopes');

    // Save a named scope including one installed pack and one missing pack.
    final saved = await scopesCmd(lib, {
      'action': 'save',
      'name': 'Greek Philosophy',
      'editions': 'plato-grc,plotinus-missing',
    });
    final resolved = saved['resolved']! as Json;
    expect(resolved['scopeId'], 'greek-philosophy');
    expect(resolved['matchedIds'], ['plato-grc']);
    expect(resolved['missingIds'], ['plotinus-missing']);
    expect(scopesCmd.show(saved), contains('missing: plotinus-missing'));

    // Search via scope:<id> searches only matched packs and records recent history.
    final searchRes = await searchCmd(lib, {'text': 'scope:greek-philosophy', 'query': 'λόγος'});
    expect((searchRes['texts']! as List), hasLength(1));
    expect((searchRes['scope']! as Json)['missingIds'], ['plotinus-missing']);

    // Concordance (kwic) via inline facet scope expression.
    final kwicRes = await kwicCmd(lib, {'text': 'scope:lang:la', 'word': 'veritas'});
    expect(kwicRes['occurrences'], 1);
    expect((kwicRes['scope']! as Json)['matchedIds'], ['aquinas-la']);

    // Star a query, clear recent history (keeping starred), pause logging.
    await scopesCmd(lib, {
      'action': 'star',
      'name': 'greek-philosophy',
      'query': 'λόγος',
      'label': 'Logos study',
    });
    final cleared = await scopesCmd(lib, {'action': 'clear_history'});
    expect(cleared['recentQueries'], isEmpty);
    expect((cleared['savedQueries']! as List), hasLength(1));

    await scopesCmd(lib, {'action': 'pause_history'});
    await searchCmd(lib, {'text': 'scope:greek-philosophy', 'query': 'ἀληθής'});
    final hist = await scopesCmd(lib, {'action': 'history'});
    expect(hist['historyEnabled'], isFalse);
    expect(hist['recentQueries'], isEmpty);
    expect(scopesCmd.show(hist), contains('History logging: paused'));
  });

  test(
    'CAT-06 reception CLI/MCP filters base/derivatives/translations and saves related scope',
    () async {
      final shifa =
          PackBuilder(
              PackInfo(
                id: 'shifa-ar-cli',
                title: 'Kitab al-Shifa',
                author: 'Ibn Sina',
                language: 'ar',
                references: 'plain',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
              ),
            )
            ..passage('1')
            ..token('الوجود', after: '');

      final isharat =
          PackBuilder(
              PackInfo(
                id: 'isharat-ar-cli',
                title: 'al-Isharat wa-l-tanbihat',
                author: 'Ibn Sina',
                language: 'ar',
                references: 'plain',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
              ),
            )
            ..passage('1')
            ..token('الوجود', after: '');

      final lib = MemoryLibrary([Pack.open(shifa.build()), Pack.open(isharat.build())]);
      final recCmd = commands.firstWhere((c) => c.name == 'reception');
      final searchCmd = commands.firstWhere((c) => c.name == 'search');

      // Directional base works for al-Isharat includes Kitab al-Shifa and saves a related scope.
      final res = await recCmd(lib, {
        'query': 'work:ibn-sina/al-isharat-wa-l-tanbihat',
        'direction': 'base',
        'save_scope': 'Isharat Circle',
      });
      final relations = res['relations']! as Json;
      expect((relations['baseWorks']! as List), isNotEmpty);
      expect(
        (relations['matchedInstalledIds']! as List),
        containsAll(['shifa-ar-cli', 'isharat-ar-cli']),
      );
      final savedScope = res['savedScope']! as Json;
      expect((savedScope['resolved']! as Json)['scopeId'], 'isharat-circle');
      expect(recCmd.show(res), contains('Saved related scope Isharat Circle'));

      // Immediately search the newly saved CAT-06 related scope via CAT-07 scope:<id>.
      final searchRes = await searchCmd(lib, {'text': 'scope:isharat-circle', 'query': 'الوجود'});
      expect((searchRes['texts']! as List), hasLength(2));

      // Export reception chain as Markdown table.
      final recMd = await recCmd(lib, {
        'query': 'work:aristotle/de-anima',
        'trace': 'yes',
        'format': 'markdown',
      });
      expect(recCmd.show(recMd), contains('# Translation & Reception: De anima'));
      expect(recCmd.show(recMd), contains('| Source | Relation | Target |'));
    },
  );

  test(
    'CAT-08 arabic-names CLI/MCP disambiguates Ibn Rushd, reports contradictions, and filters by reviewed death dates',
    () async {
      final cmd = commands.firstWhere((c) => c.name == 'arabic-names');
      expect(cmd.tool, 'search_arabic_names');

      final loose = await cmd(_library, {
        'kunya': 'Abū al-Walīd',
        'nasab': 'ibn Rushd',
        'laqab': 'al-Ḥafīd',
        'mode': 'loose',
      });
      final matches = (loose['matches']! as List).cast<Json>();
      expect(matches.length, greaterThanOrEqualTo(2));
      expect((matches.first['profile']! as Json)['id'], 'author:ibn-rushd');
      final jadd = matches.firstWhere(
        (m) => (m['profile']! as Json)['id'] == 'author:ibn-rushd-al-jadd',
      );
      expect(jadd['hasContradictions'], isTrue);
      expect(cmd.show(loose), contains('evidence only, not identity verdicts'));

      // Date-bounded AH death filter (500–530 AH -> keeps Ibn Rushd al-Jadd d. 520 AH, excludes al-Hafid d. 595 AH).
      final dated = await cmd(_library, {
        'nasab': 'ibn Rushd',
        'death_from': 500,
        'death_through': 530,
        'era': 'ah',
      });
      final datedMatches = (dated['matches']! as List).cast<Json>();
      expect(datedMatches.map((m) => (m['profile']! as Json)['id']), ['author:ibn-rushd-al-jadd']);
    },
  );

  test(
    'CAT-09 search-export CLI/MCP exports formula-safe TSV & XLSX with clitic expansion and truncation disclosure',
    () async {
      final b =
          PackBuilder(
              PackInfo(
                id: 'ar-export-cli',
                title: 'Kitab al-Nafs',
                author: 'Ibn Sina',
                language: 'ar',
                references: 'plain',
                licence: Licence.parse('CC-BY-4.0'),
                attribution: 'Cairo 1952',
                source: 'https://example.org/nafs',
                revision: 'rev-1952',
              ),
            )
            ..passage('1')
            ..token('والعلم', after: ' ')
            ..token('نور', after: '')
            ..passage('2')
            ..token('بالعلم', after: ' ')
            ..token('حياة', after: '');
      b.annotations.add(Annotation('page', 0, 1, {'n': 'p. 11', 'edition': 'Cairo 1952'}));

      final lib = MemoryLibrary([Pack.open(b.build())]);
      final cmd = commands.firstWhere((c) => c.name == 'search-export');
      expect(cmd.tool, 'export_search_results');

      // Clitic-aware TSV export capped at 1 row discloses truncation explicitly.
      final tsvRes = await cmd(lib, {
        'text': 'ar-export-cli',
        'query': 'علم',
        'clitic_aware': 'yes',
        'format': 'tsv',
        'limit': 1,
      });
      expect(tsvRes['exportedRows'], 1);
      expect(tsvRes['totalMatchingSpans'], 2);
      expect(tsvRes['truncated'], isTrue);
      expect(tsvRes['tsv'], contains('والعلم'));
      expect(tsvRes['tsv'], contains('p. 11'));
      expect(tsvRes['tsv'], contains('rev-1952'));
      expect(cmd.show(tsvRes), contains('[Truncated at 1 of 2 spans]'));

      // XLSX base64 export decodes to a valid ZIP archive.
      final xlsxRes = await cmd(lib, {
        'text': 'ar-export-cli',
        'query': 'علم',
        'clitic_aware': 'yes',
        'format': 'xlsx_base64',
      });
      expect(xlsxRes['exportedRows'], 2);
      expect(xlsxRes['truncated'], isFalse);
      final bytes = base64Decode(xlsxRes['xlsxBase64']! as String);
      expect(bytes.sublist(0, 4), [0x50, 0x4B, 0x03, 0x04]);
    },
  );

  test(
    'CAT-10 variant-passages CLI/MCP ranks synonym/clitic retrieval candidates with exact spans and non-dependence notice',
    () async {
      final b =
          PackBuilder(
              PackInfo(
                id: 'ghazali-var-cli',
                title: 'Tahafut al-Falasifa',
                author: 'Al-Ghazali',
                language: 'ar',
                references: 'plain',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
              ),
            )
            ..passage('4.2')
            ..token('الضروري', after: ' ')
            ..token('بالوجود', after: ' ')
            ..token('واحد', after: ' ')
            ..token('بذاته', after: '');
      final lib = MemoryLibrary([Pack.open(b.build())]);
      final cmd = commands.firstWhere((c) => c.name == 'variant-passages');
      expect(cmd.tool, 'research_variant_passages');

      final res = await cmd(lib, {
        'text': 'all',
        'required': 'واجب|ضروري;وجود',
        'optional': 'واحد;شريك',
        'min_coverage': 50,
        'window': 10,
      });
      final hits = (res['candidates']! as List).cast<Json>();
      expect(hits, hasLength(1));
      expect(hits.single['editionId'], 'ghazali-var-cli');
      expect(hits.single['ref'], '4.2');
      expect(hits.single['status'], 'candidate');
      expect(cmd.show(res), contains('not a proven textual variant'));
    },
  );

  test(
    'CAT-04 dossier CLI/MCP separates source IDs, preserves calendar, and aggregates works without double-counting',
    () async {
      final origBuilder =
          PackBuilder(
              PackInfo(
                id: 'aristotle-metaph-grc-cli',
                author: 'Aristotle',
                title: 'Metaphysics',
                language: 'grc',
                edition: 'Oxford: Clarendon, 1924 CE, ed. W. D. Ross',
                licence: Licence.parse('CC-BY-4.0'),
                attribution: 'Perseus',
                source: 'urn:cts:greekLit:tlg0086.tlg025.perseus-grc2',
                revision: 'v2026',
              ),
            )
            ..passage('1.1')
            ..token('πάντες', after: ' ')
            ..token('ἄνθρωποι', after: '.');
      origBuilder.annotations.add(Annotation('page', 0, 2, {'n': '980a'}));

      final trBuilder =
          PackBuilder(
              PackInfo(
                id: 'aristotle-metaph-en-cli',
                author: 'Aristotle',
                title: 'Metaphysics',
                language: 'en',
                translator: 'W. D. Ross',
                licence: Licence.parse('LicenseRef-Public-Domain'),
                attribution: 'Ross 1924',
                source: 'https://archive.org/details/aristotlesmetaph00aris',
              ),
            )
            ..passage('1.1')
            ..token('All', after: ' ')
            ..token('men', after: '.');

      final lib = MemoryLibrary([Pack.open(origBuilder.build()), Pack.open(trBuilder.build())]);
      final cmd = commands.firstWhere((c) => c.name == 'dossier');
      final res = await cmd(lib, {'text': 'aristotle-metaph-grc-cli'});
      final ed = res['editionDossier']! as Json;
      final auth = res['authorDossier']! as Json;
      final agg = auth['aggregation']! as Json;

      expect(ed['packId'], 'aristotle-metaph-grc-cli');
      expect((ed['verifiedSourceIds'] as List).first, containsPair('scheme', 'cts'));
      expect((ed['imprint']! as Json)['publicationDate'], '1924 CE');
      expect((ed['metrics']! as Json)['tokenCount'], 2);
      expect((ed['metrics']! as Json)['printedPageCount'], 1);
      expect(ed['deepLink'], '/read/aristotle-metaph-grc-cli');

      expect(auth['authorId'], 'author:aristotle');
      expect(agg['distinctWorkCount'], 1);
      expect(agg['originalEditionCount'], 1);
      expect(agg['translationEditionCount'], 1);
      expect(agg['measuredTokenCount'], 4);
      expect(cmd.show(res), contains('1 distinct work(s)'));
    },
  );

  test(
    'CAT-12 MCP exposes only permitted scope and citation metadata, redacts local paths, and blocks private history by default',
    () async {
      final permitted =
          PackBuilder(
              PackInfo(
                id: 'cat12-open-pack',
                author: 'Al-Farabi',
                title: 'Kitab al-Huruf',
                language: 'ar',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Open Arabic Corpus',
                source: 'file:///home/private/user/local-copy.txt',
              ),
            )
            ..passage('1.1')
            ..token('الحرف');

      final tierB =
          PackBuilder(
              PackInfo(
                id: 'cat12-tierb-pack',
                author: 'Ibn Rushd',
                title: 'Tahafut (NC witness)',
                language: 'ar',
                licence: Licence.parse('CC-BY-NC-SA-4.0'),
                attribution: 'OpenITI NC',
                source: 'https://openiti.org/example',
              ),
            )
            ..passage('1.1')
            ..token('التهافت');

      final lib = MemoryLibrary([Pack.open(permitted.build()), Pack.open(tierB.build())]);
      lib.searchScopes.saveStarredQuery(query: 'private draft', scopeId: 'all');

      final mcp = McpServer(lib, forStore: true);

      // 1. Permitted edition citation succeeds and strips local file:// source path.
      final okResp =
          jsonDecode(
                (await mcp.handle(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'id': 1,
                    'method': 'tools/call',
                    'params': {
                      'name': 'format_citation',
                      'arguments': {'text': 'cat12-open-pack', 'ref': '1.1'},
                    },
                  }),
                ))!,
              )
              as Json;
      final okResult = okResp['result']! as Json;
      expect(okResult['isError'], isNot(true));
      final okStructured = okResult['structuredContent']! as Json;
      expect(okStructured['editionId'], 'cat12-open-pack');
      expect(okStructured.containsKey('source'), isFalse);

      // 2. Non-permitted Tier B edition citation is rejected in store/MCP mode.
      final blockedResp =
          jsonDecode(
                (await mcp.handle(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'id': 2,
                    'method': 'tools/call',
                    'params': {
                      'name': 'format_citation',
                      'arguments': {'text': 'cat12-tierb-pack', 'ref': '1.1'},
                    },
                  }),
                ))!,
              )
              as Json;
      final blockedResult = blockedResp['result']! as Json;
      expect(blockedResult['isError'], isTrue);
      expect(
        ((blockedResult['content']! as List).first as Json)['text'],
        contains('not permitted'),
      );

      // 3. Scope preview over MCP filters out non-permitted Tier B packs.
      final scopeResp =
          jsonDecode(
                (await mcp.handle(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'id': 3,
                    'method': 'tools/call',
                    'params': {
                      'name': 'search_scopes',
                      'arguments': {'action': 'preview', 'languages': 'ar'},
                    },
                  }),
                ))!,
              )
              as Json;
      final scopeStructured = (scopeResp['result']! as Json)['structuredContent']! as Json;
      final matched = ((scopeStructured['resolved']! as Json)['matchedIds']! as List)
          .cast<String>();
      expect(matched, ['cat12-open-pack']);
      expect(matched, isNot(contains('cat12-tierb-pack')));

      // 4. Private local search history is blocked over MCP by default.
      final histResp =
          jsonDecode(
                (await mcp.handle(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'id': 4,
                    'method': 'tools/call',
                    'params': {
                      'name': 'search_scopes',
                      'arguments': {'action': 'history'},
                    },
                  }),
                ))!,
              )
              as Json;
      final histResult = histResp['result']! as Json;
      expect(histResult['isError'], isTrue);
      expect(
        ((histResult['content']! as List).first as Json)['text'],
        contains('Private local search history is not exposed over MCP'),
      );
    },
  );

  test(
    'CAT-11 reconcile-corpus audits overlap, 3-layer rights, discovery blocks, and TSV via CLI and MCP',
    () async {
      final heldPack = Pack.open(
        (PackBuilder(
                PackInfo(
                  id: 'ar-ihya',
                  title: 'Ihya ulum al-din',
                  author: 'al-Ghazali',
                  language: 'ar',
                  licence: Licence.parse('CC-BY-4.0'),
                  attribution: 'OpenITI verified witness',
                  source: 'https://raw.githubusercontent.com/OpenITI/0505Ghazali.IhyaCulumDin',
                  notes: const ['source-id: 0505Ghazali.IhyaCulumDin.Shamela0009472-ara1'],
                ),
              )
              ..passage('1.1')
              ..token('العلم'))
            .build(),
      );
      final shelf = MemoryLibrary([heldPack]);
      final cmd = commands.singleWhere((c) => c.name == 'reconcile-corpus');

      final manifest = jsonEncode([
        // 1. Exact OpenITI source-ID overlap, clean Tier A
        {
          'id': 'cand-exact',
          'sourceName': 'OpenITI',
          'sourceId': '0505Ghazali.IhyaCulumDin.Shamela0009472-ara1',
          'author': 'al-Ghazali',
          'title': 'Ihya ulum al-din',
          'language': 'ar',
          'textLicence': 'CC-BY-4.0',
          'metadataLicence': 'CC0-1.0',
          'attribution': 'OpenITI',
          'sourceVersion': '2023.1.8',
        },
        // 2. Normalized work overlap (different witness of same OpenITI work), CC-BY-SA annotations -> Tier B
        {
          'id': 'cand-ann-tierb',
          'sourceName': 'OpenITI',
          'sourceId': '0505Ghazali.IhyaCulumDin.JK000001-ara1',
          'author': 'al-Ghazali',
          'title': 'Ihya ulum al-din',
          'language': 'ar',
          'textLicence': 'CC-BY-4.0',
          'annotationLicence': 'CC-BY-SA-4.0',
          'metadataLicence': 'CC0-1.0',
          'attribution': 'OpenITI + CC-BY-SA morph',
          'sourceVersion': '2023.1.8',
        },
        // 3. Discovery-only reference (kashshaf.com) — never an ingestion grant
        {
          'id': 'cand-kashshaf',
          'sourceName': 'Kashshaf',
          'author': 'Ibn Sina',
          'title': 'al-Shifa',
          'language': 'ar',
          'discoveryReferenceOnly': true,
          'authorDeathYear': 1037,
        },
        // 4. Unverified edition licence despite medieval death year -> rights-blocked
        {
          'id': 'cand-death-only',
          'sourceName': 'ModernPrintScan',
          'author': 'Ibn Rushd',
          'title': 'Tahafut al-Tahafut',
          'language': 'ar',
          'authorDeathYear': 1198,
        },
      ]);

      final full = await cmd(shelf, {'manifest_json': manifest, 'format': 'tsv'});
      final summary = full['summary']! as Json;
      expect(summary['totalCandidates'], 4);
      expect(summary['exactOverlaps'], 1);
      expect(summary['normalizedOverlaps'], 1);
      expect(summary['discoveryReferences'], 1);
      expect(summary['rightsBlocked'], 1);
      expect(summary['tierAEligible'], 1);
      expect(summary['tierBOnly'], 1);
      expect(full['tsv'] as String, contains('cand-ann-tierb\tOpenITI'));
      expect(cmd.show(full), contains('candidate_id\tsource_name'));

      // Store mode excludes Tier B (CC-BY-SA annotation) candidate as rightsBlocked.
      final store = await cmd(shelf, {'manifest_json': manifest, 'for_store': 'yes'});
      final storeSummary = store['summary']! as Json;
      expect(storeSummary['tierAEligible'], 1);
      expect(storeSummary['tierBOnly'], 0);
      expect(storeSummary['rightsBlocked'], 2);

      // MCP store-mode automatically enforces forStore: true.
      final mcp = McpServer(shelf, forStore: true);
      final mcpResp =
          jsonDecode(
                (await mcp.handle(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'id': 91,
                    'method': 'tools/call',
                    'params': {
                      'name': 'reconcile_arabic_corpus',
                      'arguments': {'manifest_json': manifest},
                    },
                  }),
                ))!,
              )
              as Json;
      final mcpStructured = (mcpResp['result']! as Json)['structuredContent']! as Json;
      expect(mcpStructured['forStore'], isTrue);
      expect((mcpStructured['summary']! as Json)['tierBOnly'], 0);

      // Malformed JSON throws UserError.
      await expectLater(cmd(shelf, {'manifest_json': '{not-a-list}'}), throwsA(isA<UserError>()));
    },
  );

  test(
    'DH-38 CQP regex, grouped alternation, agreement constraints, within s, dep(), and GraphOverlay bridge work via CLI search, concordance, and MCP search_text',
    () async {
      final b = PackBuilder(
        PackInfo(
          id: 'dh38-lat',
          title: 'DH-38 Latin UD Sample',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'local',
        ),
      );
      b.passage('1.1');
      b.token(
        'Ille',
        layers: {'lemma': 'ille', 'pos': 'DET', 'morph': 'Case=Nom|Number=Sing', 'relation': 'det'},
      );
      b.token(
        'bonus',
        layers: {
          'lemma': 'bonus',
          'pos': 'ADJ',
          'morph': 'Case=Nom|Number=Sing',
          'relation': 'amod',
        },
      );
      b.token(
        'rex',
        layers: {
          'lemma': 'rex',
          'pos': 'NOUN',
          'morph': 'Case=Nom|Number=Sing',
          'relation': 'nsubj',
        },
      );
      b.token(
        'legit',
        layers: {
          'lemma': 'lego',
          'pos': 'VERB',
          'morph': 'Tense=Pres|Number=Sing',
          'relation': 'root',
        },
      );
      b.token(
        'librum',
        after: '. ',
        layers: {
          'lemma': 'liber',
          'pos': 'NOUN',
          'morph': 'Case=Acc|Number=Sing',
          'relation': 'obj',
        },
      );
      b.token(
        'Bonus',
        layers: {
          'lemma': 'bonus',
          'pos': 'ADJ',
          'morph': 'Case=Nom|Number=Sing',
          'relation': 'amod',
        },
      );
      b.token(
        'librum',
        after: '.',
        layers: {
          'lemma': 'liber',
          'pos': 'NOUN',
          'morph': 'Case=Acc|Number=Sing',
          'relation': 'obj',
        },
      );
      b.layer('head', ['2', '2', '3', '', '3', '2', '3']);
      final pack = Pack.open(b.build());

      final ob = GraphOverlayBuilder(
        info: PackInfo(
          id: 'dh38-overlay',
          title: 'DH-38 Discourse Overlay',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Overlay Test',
          source: 'local',
        ),
        baseId: pack.info.id,
        tokenCount: pack.tokenCount,
      );
      ob.graph.addContiguousNode('discourse', 0, 5);
      final shelf = MemoryLibrary([pack]);
      await shelf.saveOverlay(pack.info.id, ob.build());
      final searchCmd = commands.singleWhere((c) => c.name == 'search');
      final concCmd = commands.singleWhere((c) => c.name == 'concordance');

      // 1. Grouped alternation + regex + agreement within s.
      final agr = await searchCmd(shelf, {
        'text': 'dh38-lat',
        'query': 'a:[pos="ADJ" & lemma=/^bon.*/] b:[pos="NOUN"] :: a.Case == b.Case within s',
        'offset': 0,
        'order': 'text',
      });
      expect(agr['matches'], 1);
      final hitMatches = ((agr['hits']! as List).single as Json)['matches']! as List;
      expect(hitMatches, ['bonus rex']);

      // 2. dep(v, n, "obj") bridging UD layers into CorpusGraph + overlay boundary `within discourse`.
      final depRes = await searchCmd(shelf, {
        'text': 'dh38-lat',
        'query': 'v:[pos="VERB"] []* n:[pos="NOUN"] :: dep(v, n, "obj") within discourse',
        'offset': 0,
        'order': 'text',
      });
      expect(depRes['matches'], 1);
      expect(depRes['overlays'], isNotEmpty);

      // 3. KWIC concordance supports CQP grouped alternation seamlessly.
      final kwic = await concCmd(shelf, {
        'text': 'dh38-lat',
        'query': '([pos="ADJ"]|[pos="DET"])+ [pos="NOUN"]',
        'sort': 'document',
        'window': 3,
        'limit': 10,
        'format': 'json',
      });
      expect(kwic['total_hits'], 2);

      // 4. MCP `search_text` exposes DH-38 CQP query execution.
      final mcp = McpServer(shelf);
      final resp =
          jsonDecode(
                (await mcp.handle(
                  jsonEncode({
                    'jsonrpc': '2.0',
                    'id': 92,
                    'method': 'tools/call',
                    'params': {
                      'name': 'search_text',
                      'arguments': {
                        'text': 'dh38-lat',
                        'query': 's:[pos="NOUN"] v:[pos="VERB"] :: dep(v, s, "nsubj") within s',
                      },
                    },
                  }),
                ))!,
              )
              as Json;
      final sc = (resp['result']! as Json)['structuredContent']! as Json;
      expect(sc['matches'], 1);
    },
  );
}

/// Has a model that says the words backwards.
/// Knows two thoughts, light and night, in two languages. Each language also
/// has a direction of its own, as with real models.
class _Thoughts extends MemoryLibrary implements MeaningLibrary, Encoder {
  _Thoughts(super.packs);

  final stored = <String, Uint8List>{};
  var asked = 0;
  String? last;

  /// What the site has, and what was asked for there.
  Uint8List? finished;
  final fetched = <String>[];

  @override
  Future<Uint8List?> finishedDirections(Uri address) async {
    fetched.add('$address');
    return finished;
  }

  @override
  final installedModels = {'meaning'};

  @override
  Future<Encoder> encoder(MeaningSearchModel model) async => this;

  @override
  Future<Uint8List?> readDirections(String text, String model) async => stored['$text $model'];

  @override
  Future<void> writeDirections(String text, String model, Uint8List bytes) async =>
      stored['$text $model'] = bytes;

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final t in texts) {
      asked++;
      last = t;
      final light = RegExp('lux|Licht').hasMatch(t), latin = RegExp('lux|nox').hasMatch(t);
      yield toLength1(Float32List.fromList([light ? 1 : 0, light ? 0 : 1, latin ? 9 : 0, 2]));
    }
  }
}

class _Shelf extends MemoryLibrary implements ModelLibrary, Translator {
  _Shelf(super.packs, {this.ready = const {'many-languages'}});

  final Set<String> ready;
  final asked = <String>[];
  String? lastSource, lastTarget;

  @override
  Set<String> get installedModels => ready;

  @override
  Future<Translator> translator(TranslationModel model) async => this;

  @override
  Future<Uint8List> analyse(Uint8List text, AnalysisModel model) => throw UnimplementedError();

  @override
  Stream<Rendering> translate(List<String> sentences, {String? source, String? target}) async* {
    lastSource = source;
    lastTarget = target;
    for (final s in sentences) {
      asked.add(s);
      final words = s.split(' ');
      yield (
        text: words.reversed.join(' '),
        links: [
          for (var i = words.length - 1; i >= 0; i--)
            (source: i, weight: words[i] == 'homo' ? 0.1 : 0.9),
        ],
      );
    }
  }
}

/// Throws a Dart Error (not Exception) to verify MCP error hardening.
class _ThrowingLibrary implements Library {
  @override
  List<PackInfo> get packs => const [];

  @override
  Future<Pack> open(String id) async => throw StateError('boom');
}

class _SlowThoughts extends _Thoughts {
  _SlowThoughts(super.packs, this._gate);

  final Completer<void> _gate;
  final started = Completer<void>();

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final t in texts) {
      if (!started.isCompleted) started.complete();
      await _gate.future;
      yield* super.encode([t]);
    }
  }
}

/// Has a model that puts a fatha on the first letter of each word.
class _LibraryWithMarks extends MemoryLibrary implements MarkingLibrary {
  _LibraryWithMarks(super.packs);

  @override
  Set<String> get installedModels => {'marks-arabic', 'marks-older-hebrew'};

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) async => [
    for (final t in texts)
      [
        for (final m in wordPattern.allMatches(t))
          Reading(
            '${m[0]![0]}\u064E${m[0]!.substring(1)}',
            0.3,
            weakest: 0.8,
            others: ['${m[0]![0]}\u064F${m[0]!.substring(1)}'],
          ),
      ],
  ];
}

/// Has rules that read `r`, and a model that reads `m` and is sure of the first word.
class _RulesAndModel extends MemoryLibrary implements MarkingLibrary {
  _RulesAndModel() : super(const []);

  @override
  Set<String> get installedModels => {'marks-older-hebrew-rules', 'marks-rabbinic-hebrew'};

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) async => [
    for (final t in texts)
      [
        for (final (i, _) in wordPattern.allMatches(t).indexed)
          model.rules ? Reading('r', 1) : Reading('m', 0.5, weakest: i == 0 ? 0.8 : 0.79),
      ],
  ];
}

/// Answers only once it has been asked by both.
class _Together extends _RulesAndModel {
  var _asked = 0;
  final _both = Completer<void>();

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) async {
    if (++_asked == 2) _both.complete();
    await _both.future;
    return super.mark(model, texts);
  }
}

class _SlowMarks extends _LibraryWithMarks {
  _SlowMarks(super.packs, this._gate);

  final Completer<void> _gate;
  final started = Completer<void>();

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) async {
    started.complete();
    await _gate.future;
    return super.mark(model, texts);
  }
}

/// Has a model that links the first words with the last.
class _LibraryWithLinks extends MemoryLibrary implements LinkingLibrary {
  _LibraryWithLinks(super.packs);

  @override
  Set<String> get installedModels => {'links'};

  @override
  bool get judgesFast => false;

  @override
  Stream<Float32List> judge(WordLinkModel model, List<SentencePair> pairs) async* {
    for (final (:source, :target) in pairs) {
      final n = target.words.length;
      yield Float32List.fromList([
        for (var i = 0; i < source.words.length; i++)
          for (var j = 0; j < n; j++) i + j == n - 1 ? 1 : 0,
      ]);
    }
  }
}
