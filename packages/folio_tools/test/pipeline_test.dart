import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

PackInfo info(String id, String language, [String references = 'plain']) => PackInfo(
  id: id,
  title: 'T $id',
  author: 'Auctor',
  language: language,
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'A $id',
  source: 'S',
  references: references,
);

Pack plain(String id, String text, [String language = 'la']) =>
    Pack.open(importPlain(text, info(id, language)).pack.build());

UserFile file(String name, String content) =>
    (name: name, bytes: Uint8List.fromList(utf8.encode(content)));

class _Shelf extends MemoryLibrary implements ServiceLibrary {
  _Shelf(super.packs, this.services);

  final Map<String, Machine> services;
  var stored = 0;

  @override
  Machine? serviceNamed(String name) => services[name];

  @override
  Future<void> store(Uint8List bytes) {
    stored++;
    return super.store(bytes);
  }
}

void main() {
  test('Quran morphology keeps the source address and silent suffixes', () {
    final parts = quranSegments([
      '(1:1:1:1)\twa\tCONJ\tPREFIX|w:CONJ+',
      '(1:1:1:2)\tkaAtibi\tN\tSTEM|POS:N|LEM:kaAtib|ROOT:ktb|MS|GEN',
      '(1:1:1:3)\t\tPRON\tSUFFIX|PRON:1S',
      '(1:1:2:1)\tqulo\tV\tSTEM|POS:V|IMPV|LEM:qaAla|ROOT:qwl|2MS',
    ]).toList();
    expect(parts.map((p) => p.form), ['وَ', 'كَاتِبِ', '', 'قُلْ']);
    expect(parts[1].layers['root'], 'كتب');
    expect(parts[1].layers['lemma'], 'كَاتِب');
    expect(parts[1].layers['morph'], contains('Case=Gen'));
    expect(parts[2].layers['morph'], 'Person=1|Number=Sing');
    expect(parts[2].layers['location'], '1:1:1:3');
    expect(parts.last.layers['analysis'], contains('IMPV'));
    expect(parts.last.layers['morph'], contains('Mood=Imp'));
    const stem = '(1:1:1:1)\tkataba\tV\tSTEM|POS:V|ROOT:ktb';
    final noun = quranSegments(['(1:1:1:1)\tkitAb\tN\tSTEM|POS:N|VN|DEF']).single;
    expect(noun.layers['morph'], 'VerbForm=Vnoun|Definite=Def');
    final demonstrative = quranSegments(['(1:1:1:1)\th*A\tDEM\tSTEM|POS:DEM|MS']).single;
    expect(demonstrative.layers['morph'], 'PronType=Dem|Gender=Masc|Number=Sing');
    final jussive = quranSegments(['$stem|IMPF|MOOD:JUS']).single;
    expect(explainMorphology(jussive.layers['morph']!, 'ar'), 'imperfective, jussive');
    for (final broken in [
      [stem, stem],
      [stem, stem.replaceFirst('1:1:1:1', '1:3:1:1')],
      [stem, stem.replaceFirst('1:1:1:1', '1:1:3:1')],
      [stem.replaceFirst('kataba', '')],
      [stem.replaceFirst('kataba', '?')],
      [stem.replaceFirst('STEM', 'PREFIX')],
    ]) {
      expect(() => quranSegments(broken).toList(), throwsFormatException);
    }
    const header =
        '# Quranic Arabic Corpus (morphology, version 0.4)\nLOCATION\tFORM\tTAG\tFEATURES\n';
    final file = (name: 'reading.tsv', bytes: utf8.encode('$header$stem'));
    expect(formatOf(file), 'qac');
    expect(CorpusImport(MemoryLibrary([])).add(file).problem, contains('source notices'));
  });

  test('tafsir imports in numeric order and finds overlaps across suras', () {
    Imported read(String text) => CorpusImport(
      MemoryLibrary(const []),
      facts: const {'language': 'en'},
    ).add((name: 'Notes.tafsir.json', bytes: utf8.encode(text)));
    final pack = Pack.open(
      read("""[
      {"ref":"2:11","text":"Later"},
      {"ref":"1:7","text":"End"},
      {"ref":"2:1-3","text":"Opening"},
      {"ref":"2:2","text":"Specific"}
    ]""").packs.single,
    );
    expect(pack.info.references, 'tafsir');
    expect(List.generate(pack.passageCount, (i) => pack.refs[i]), ['1.7', '2.1-3', '2.2', '2.11']);
    expect(tafsirPlaces(pack, '1.7', '2.2'), [0, 1, 2]);
    expect(tafsirPlaces(pack, '2.3', '2.4'), [1]);
    expect(tafsirPlaces(pack, '2.4', '2.10'), isEmpty);
    expect(tafsirPlaces(pack, '2.11', '2.2'), isEmpty);
    for (final ref in ['2:0', '2:287', '1:7-8', '2:2-1', '115:1', '3:2-3:4', '2.1-3']) {
      final bad = read('[{"ref":"2:1-3","text":"A"},{"ref":"$ref","text":"B"}]');
      expect(bad.problem, contains('row 2'), reason: ref);
      expect(bad.packs, isEmpty);
    }
    for (final bad in ['[]', '{}', '[{}]', '[{"ref":"1:1","text":" "}]', 'bad']) {
      expect(read(bad).problem, isNotNull);
    }
  });

  Future<Json> call(Library library, String name, Json values) async {
    final command = commands.singleWhere((c) => c.name == name);
    final result = await command(library, values);
    expect(command.show(result), isNotEmpty);
    return result;
  }

  test('opening a Folio pack preserves its layers and can keep both copies', () {
    final builder = PackBuilder(info('arabic-test', 'ar'))
      ..passage('1.1')
      ..token('النبوة', layers: {'camelCandidates': '[{"lex":"نُبُوَّة"}]'});
    final bytes = builder.build();
    final pack = Pack.open(bytes);
    final imported = (name: 'prepared.folio', bytes: bytes);
    final library = MemoryLibrary([pack]);
    final work = CorpusImport(library, replace: false);
    expect(work.earlier(imported)?.id, 'arabic-test');
    final copy = Pack.open(work.add(imported).packs.single);
    expect(copy.info.id, 'arabic-test-2');
    expect(copy.layer('camelCandidates')?.value(0), '[{"lex":"نُبُوَّة"}]');
    expect(copy.info.licence.id, pack.info.licence.id);
  });

  group('translating a text', () {
    late HttpServer server;

    /// Answers to the passages of a request, as [status] and text.
    late (int, Object?) Function(HttpRequest request, Json body) answer;
    var requests = <Json>[];
    var open = 0, most = 0;
    setUp(() async {
      requests = [];
      open = most = 0;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) async {
        most = ++open > most ? open : most;
        final text = await utf8.decodeStream(r);
        final body = text.isEmpty ? <String, Object?>{} : jsonDecode(text) as Json;
        requests.add(body);
        final (status, reply) = answer(r, body);
        await Future<void>.delayed(const Duration(milliseconds: 5));
        r.response.statusCode = status;
        r.response.headers.contentType = ContentType.json;
        r.response.write(jsonEncode(reply));
        open--;
        await r.response.close();
      });
    });
    tearDown(() => server.close(force: true));
    TranslationService service([ServiceKind kind = ServiceKind.chat, String model = 'm']) =>
        TranslationService(
          kind,
          address: 'http://127.0.0.1:${server.port}/$model',
          key: 'k',
          model: model,
          pause: const Duration(milliseconds: 1),
        );
    Json says(String text) => {
      'choices': [
        {
          'message': {'content': text},
        },
      ],
      'usage': {'prompt_tokens': 10, 'completion_tokens': 5},
    };
    String asked(Json body) => ((body['messages']! as List).last as Json)['content']! as String;

    /// Turns `[[1]] unum` into `[[1]] <unum>`.
    String echo(String request) => request
        .split('To translate:\n')
        .last
        .split('\n')
        .map((l) {
          final m = RegExp(r'^(\[\[\d+\]\] )?(.*)$').firstMatch(l)!;
          return '${m[1] ?? ''}de ${m[2]}';
        })
        .join('\n');

    test('passages go together, with a glossary and what comes before', () async {
      answer = (_, body) => (200, says('<think>\n[[9]]</think>${echo(asked(body))}'));
      final shelf = _Shelf(
        [
          plain('t', [for (var i = 1; i <= 30; i++) 'deus numero $i verba habet.'].join('\n\n')),
        ],
        {'s': service()},
      );
      final r = await call(shelf, 'translate-text', {
        'text': 't',
        'to': 'de',
        'model': 's',
        'glossary': '# Kommentar\ndeus = de/Gott\nhomo = Mensch',
        'wishes': 'Schreibe wie Luther.',
      });
      final done = (r['texts']! as List).single as Json;
      expect((done['done'], done['of'], done['open']), (30, 30, null));
      expect(done['tokens'], {'sent': 30, 'received': 15});
      expect(requests, hasLength(3));
      final [system, user] = requests.last['messages']! as List;
      expect(
        (system as Json)['content'],
        allOf(contains('from Latin into German'), contains('Luther')),
      );
      expect((user as Json)['content'], allOf(contains('deus = de/Gott'), isNot(contains('homo'))));
      expect(user['content'], contains('What comes before'));
      final made = await shelf.open('t-de-machine');
      expect(made.passageText(29), 'de deus numero 30 verba habet.');
      expect(made.info.attribution, endsWith('Translated by a machine: m at 127.0.0.1'));
      // There is nothing left to do.
      await call(shelf, 'translate-text', {'text': 't', 'to': 'de', 'model': 's'});
      expect(requests, hasLength(3));
    });

    test('notes are translated when wanted, and only once', () async {
      answer = (_, body) => (200, says(echo(asked(body))));
      final text = importBlocks([
        Block('Homo homini lupus est.', notes: [(4, 'Vide Plautum.'), (22, '***')]),
        Block('Sine nota.'),
        Block('Finis operis.', notes: [(5, 'Nota ultima.')]),
      ], info('t', 'la')).pack;
      final shelf = _Shelf([Pack.open(text.build())], {'s': service()});
      Future<Json> run([Json more = const {}]) async =>
          ((await call(shelf, 'translate-text', {
                        'text': 't',
                        'to': 'de',
                        'model': 's',
                        ...more,
                      }))['texts']!
                      as List)
                  .single
              as Json;
      expect((await run())['notes'], isNull);
      expect((await shelf.open('t-de-machine')).annotations, isEmpty);
      final count = await run({'notes': 'yes', 'only_count': 'yes'});
      expect((count['passages'], count['notes'], count['characters_of_notes']), (0, 3, 28));

      requests.clear();
      final r = await run({'notes': 'yes'});
      expect((r['done'], r['notes'], r['notes_open'], r['notes_failed']), (3, 3, 0, null));
      expect(requests, hasLength(1));
      List<Object?> noted(Pack p) => [
        for (final a in p.annotations)
          if (a.type == 'note') (p.refs[p.passageOf(a.start)], a.data[noteOf], a.data['text']),
      ];
      final all = [
        ('1', '0', 'de Vide Plautum.'),
        ('1', '1', '***'),
        ('3', '0', 'de Nota ultima.'),
      ];
      final made = await shelf.open('t-de-machine');
      expect(noted(made), unorderedEquals(all));
      expect(made.passageText(0), 'de Homo homini lupus est.');

      requests.clear();
      await run({'notes': 'yes'});
      expect(requests, isEmpty);
      // Work without the notes keeps them.
      await run({'redo': 'all'});
      expect(noted(await shelf.open('t-de-machine')), unorderedEquals(all));
      requests.clear();
      await run({'redo': 'all', 'notes': 'yes'});
      expect(requests, hasLength(2)); // The passages, and the notes.

      // What fails stays open, and is said.
      answer = (_, body) => asked(body).contains('Nota')
          ? (
              400,
              {
                'error': {'message': 'no notes'},
              },
            )
          : (200, says(echo(asked(body))));
      final other = _Shelf([Pack.open(text.build())], {'s': service()});
      final failed = await call(other, 'translate-text', {
        'text': 't',
        'to': 'de',
        'model': 's',
        'notes': 'yes',
      });
      final state = (failed['texts']! as List).single as Json;
      expect(state['done'], 3);
      expect(state['notes_failed'], contains('no notes'));
      expect(state['notes_open'], greaterThan(0));
    });

    test('when numbers get mixed up, it asks for fewer passages', () async {
      answer = (_, body) {
        final text = echo(asked(body));
        // Two passages melt together where there are more than four.
        return (
          200,
          says('[['.allMatches(text).length > 4 ? text.replaceFirst('\n[[2]]', '') : text),
        );
      };
      final shelf = _Shelf(
        [
          plain('t', [for (var i = 0; i < 12; i++) 'verbum$i a b'].join('\n\n')),
        ],
        {'s': service()},
      );
      await call(shelf, 'translate-text', {'text': 't', 'to': 'de', 'model': 's'});
      final made = await shelf.open('t-de-machine');
      expect(
        [for (var p = 0; p < 12; p++) made.passageText(p)],
        [for (var i = 0; i < 12; i++) 'de verbum$i a b'],
      );
      expect(requests, hasLength(1 + 2 + 4));
    });

    test('a busy service is asked again, a wrong key ends the work', () async {
      var n = 0;
      answer = (_, body) => ++n < 4
          ? (
              n == 1 ? 429 : 503,
              {
                'error': {'message': 'busy'},
              },
            )
          : (200, says(echo(asked(body))));
      final shelf = _Shelf([plain('t', 'unum duo tria')], {'s': service()});
      await call(shelf, 'translate-text', {'text': 't', 'to': 'de', 'model': 's'});
      expect((await shelf.open('t-de-machine')).passageText(0), 'de unum duo tria');

      requests.clear();
      answer = (_, _) => (
        401,
        {
          'error': {'message': 'wrong key'},
        },
      );
      await expectLater(
        call(shelf, 'translate-text', {'text': 't', 'to': 'en', 'model': 's'}),
        throwsA(isA<UserError>().having((e) => e.message, 'message', contains('wrong key'))),
      );
      expect(requests, hasLength(1));
    });

    test('the next machine gets only what the first could not do', () async {
      answer = (r, body) {
        final text = asked(body);
        if (r.uri.path.startsWith('/a/') && text.contains('malum')) {
          return (
            400,
            {
              'error': {'message': 'no'},
            },
          );
        }
        return (200, says('${r.uri.pathSegments.first} ${echo(text)}'));
      };
      final long = 'verbum ' * 450;
      final shelf = _Shelf(
        [plain('t', '$long\n\nmalum $long\n\n$long')],
        {'a': service(ServiceKind.chat, 'a'), 'b': service(ServiceKind.chat, 'b')},
      );
      final r = await call(shelf, 'translate-text', {'text': 't', 'to': 'de', 'model': 'a,b'});
      expect(((r['texts']! as List).single as Json)['done'], 3);
      final made = await shelf.open('t-de-machine');
      expect([for (var p = 0; p < 3; p++) made.passageText(p)[0]], ['a', 'b', 'a']);
      expect(made.info.attribution, contains('a at 127.0.0.1; b at 127.0.0.1'));
    });

    test('single failures are named, and can be given back as a place', () async {
      var broken = true;
      answer = (_, body) => broken && asked(body).contains('malum')
          ? (400, {'error': 'no'})
          : (200, says(echo(asked(body))));
      final long = 'verbum ' * 450;
      final shelf = _Shelf(
        [
          plain(
            't',
            [for (var i = 0; i < 6; i++) '${i == 2 || i == 3 ? 'malum' : ''} $long'].join('\n\n'),
          ),
        ],
        {'s': service()},
      );
      Future<Json> run(Json more) async =>
          ((await call(shelf, 'translate-text', {
                        'text': 't', 'to': 'de', 'model': 's', 'parallel': 1, ...more, //
                      }))['texts']!
                      as List)
                  .single
              as Json;
      final r = await run({});
      expect((r['failed'], r['open'], r['done']), ('3-4', '3-4', 4));
      expect(r['reason'], contains('no'));
      broken = false;
      requests.clear();
      expect((await run({'ref': r['failed']}))['done'], 2);
      expect(requests, hasLength(2));
      expect((await shelf.open('t-de-machine')).refs[2], '3');
    });

    test('what looks wrong is noted, and only replaced by something better', () async {
      final wrong = {
        'anno 1453': 'im Jahre 1435 dann',
        'homo homini': 'homo homini lupus.',
        'quid est': 'Was ist ist ist ist ist ist das',
        'deus est': 'Он есть любовь и свет',
        'veni vidi': 'Ich kam, sah und siegte',
      };
      var better = false;
      answer = (_, body) => (
        200,
        says(
          asked(body)
              .split('To translate:\n')
              .last
              .split('\n')
              .map((l) {
                final i = l.indexOf(']] '), text = l.substring(i + 3);
                final key = wrong.keys.firstWhere(text.startsWith);
                final now = better && key == 'anno 1453' ? 'im Jahre 1453 dann' : wrong[key];
                return '${l.substring(0, i + 3)}$now';
              })
              .join('\n'),
        ),
      );
      final shelf = _Shelf(
        [
          plain(
            't',
            'anno 1453 tunc\n\nhomo homini lupus.\n\nquid est hoc\n\ndeus est caritas\n\nveni vidi vici',
          ),
        ],
        {'s': service()},
      );
      Future<Json> run(Json more) async =>
          ((await call(shelf, 'translate-text', {
                        'text': 't', 'to': 'de', 'model': 's', ...more, //
                      }))['texts']!
                      as List)
                  .single
              as Json;
      expect((await run({}))['doubtful_places'], '1-4');
      Future<List<String?>> why() async {
        final made = await shelf.open('t-de-machine');
        return [
          for (var p = 0; p < made.passageCount; p++)
            made.annotationsOf(p).where((a) => a.type == Doubt.mark).firstOrNull?.data['why'],
        ];
      }

      expect(await why(), ['numbers', 'same', 'repeats', 'script', null]);
      better = true;
      requests.clear();
      expect((await run({'redo': 'doubtful'}))['doubtful_places'], '2-4');
      expect(asked(requests.single), isNot(contains('[[5]]')));
      expect(await why(), [null, 'same', 'repeats', 'script', null]);

      final checked = await call(shelf, 'check', {
        'text': 't', 'translation': 't-de-machine', 'glossary': 'veni = gehen', //
      });
      expect((checked['checked'], checked['doubtful']), (5, 4));
      expect((await why()).last, 'glossary');
    });

    test('words left in the original language are found, names are not counted', () {
      final work = TextTranslation(
        plain(
          't',
          'omnis natura appetit quietem in loco suo\n\n'
              'Marcus Tullius Cicero Romae cum Quinto Catulo ambulat',
        ),
        'de',
      );
      work.done.addAll({
        0: const (passage: 0, text: 'Omnis natura appetit quietem in seinem Ort.', links: []),
        1: const (
          passage: 1,
          text: 'Marcus Tullius Cicero geht mit Quinto Catulo in Rom spazieren',
          links: [],
        ),
      });
      expect(work.doubtsOf(0), {Doubt.same});
      expect(work.doubtsOf(1), isEmpty);
    });

    test('it only counts when asked to, and does not work beyond its limit', () async {
      answer = (_, body) => (200, says(echo(asked(body))));
      final shelf = _Shelf(
        [
          plain('t', [for (var i = 0; i < 100; i++) 'unum duo tria'].join('\n\n')),
        ],
        {'s': service()},
      );
      final r = await call(shelf, 'translate-text', {
        'text': 't',
        'model': 's',
        'only_count': 'yes',
      });
      expect((r['texts']! as List).single, {
        'text': 't',
        'passages': 100,
        'characters': 1300,
        'requests': 9,
        'machine': 'm at 127.0.0.1', //
      });
      expect((requests.length, shelf.stored), (0, 0));
      // Near the user, one request at a time is enough.
      await call(shelf, 'translate-text', {'text': 't', 'model': 's'});
      expect(most, 1);
      most = 0;
      await call(shelf, 'translate-text', {'text': 't', 'to': 'de', 'model': 's', 'parallel': 3});
      expect(most, 3);
      await expectLater(
        call(shelf, 'translate-text', {'text': 't', 'model': 'other'}),
        throwsA(isA<UserError>()),
      );
    });

    test('Claude, DeepL and Lingva get what they expect', () async {
      final text = plain('t', 'unum duo tria\n\nquattuor quinque');
      answer = (r, body) {
        expect(r.uri.path, '/m/messages');
        expect(r.headers.value('x-api-key'), 'k');
        expect(r.headers.value('anthropic-version'), isNotEmpty);
        expect(body.keys, unorderedEquals(['model', 'max_tokens', 'system', 'messages']));
        return (
          200,
          {
            'content': [
              {'type': 'thinking', 'thinking': ''},
              {'type': 'text', 'text': '[[1]] eins\n[[2]] vier'},
            ],
            'stop_reason': 'end_turn',
            'usage': {'input_tokens': 7, 'output_tokens': 3},
          },
        );
      };
      Future<List<String>> texts(TranslationService s) async => [
        await for (final p in s.translate(text, [0, 1], 'de')) p.text,
      ];
      final claude = service(ServiceKind.claude);
      expect(await texts(claude), ['eins', 'vier']);
      expect((claude.tokensSent, claude.tokensReceived), (7, 3));
      answer = (_, _) => (200, {'content': <Object?>[], 'stop_reason': 'refusal'});
      await expectLater(texts(claude), throwsA(isA<ServiceError>()));

      answer = (r, body) {
        expect(r.headers.value('authorization'), 'DeepL-Auth-Key k');
        expect((body['source_lang'], body['target_lang']), ('LA', 'DE'));
        return (
          200,
          {
            'translations': [
              for (final t in body['text']! as List) {'text': 'de $t'},
            ],
          },
        );
      };
      expect(await texts(service(ServiceKind.deepl)), ['de unum duo tria', 'de quattuor quinque']);

      final paths = <List<String>>[];
      answer = (r, _) {
        paths.add(r.uri.pathSegments);
        return (200, {'translation': 'ja'});
      };
      final odd = plain('u', 'שלום a/b?', 'hbo');
      expect((await service(ServiceKind.lingva).translate(odd, [0], 'de').single).text, 'ja');
      expect(paths.single, ['m', 'api', 'v1', 'iw', 'de', 'שלום a/b?']);
    });

    test('the models of a provider are listed', () async {
      answer = (r, _) => (
        200,
        {
          'data': [
            {'id': r.uri.path},
            {'id': 'a'},
          ],
        },
      );
      expect(await service().models(), ['/m/models', 'a']);
      expect(await service(ServiceKind.lingva).models(), isEmpty);
    });
  });

  group('importing a corpus', () {
    test('a table of witnesses becomes one text, also from a spreadsheet', () {
      const rows = [
        ['ref', 'A', 'B'],
        ['1', 'in principio erat uerbum et hoc', 'in primo erat uerbum et hoc'],
        ['2', 'non est nisi ratio', 'non est ratio'],
      ];
      final sheet = Archive()
        ..add(ArchiveFile.string('mimetype', 'application/vnd.oasis.opendocument.spreadsheet'))
        ..add(
          ArchiveFile.string(
            'content.xml',
            '<o xmlns:t="t" xmlns:x="x"><t:table>${[
              for (final r in rows) '<t:table-row>${[for (final c in r) '<t:table-cell><x:p>$c</x:p></t:table-cell>'].join()}</t:table-row>',
            ].join()}</t:table></o>',
          ),
        );
      final csv = file('witnesses.csv', [for (final r in rows) r.join(',')].join('\n'));
      final ods = (name: 'witnesses.ods', bytes: ZipEncoder().encodeBytes(sheet));
      for (final f in [csv, ods]) {
        // It is not taken apart as an archive.
        final whole = unzipped([f]).single;
        expect(witnessesIn(whole), ['A', 'B']);
        Imported read(Map<String, String> facts) =>
            CorpusImport(MemoryLibrary(const []), facts: facts).add(whole);
        final pack = Pack.open(read({'language': 'la'}).packs.single);
        expect(pack.passageText(0).trim(), rows[1][1]);
        expect(TextStates.of(pack).places, hasLength(2));
        final other = Pack.open(read({'language': 'la', 'base': 'B'}).packs.single);
        expect(other.passageText(1).trim(), rows[2][2]);
        expect(other.info.revision, isNot(pack.info.revision));
        expect(read({'base': 'C'}).problem, contains('There are: A, B'));
      }
      expect(formatOf(file('paar.csv', 'ref,la,de\n1,unum duo,eins zwei')), 'table');
      expect(
        CorpusImport(MemoryLibrary(const []), format: 'collation').add(file('a.txt', 'x')).problem,
        startsWith('This is not a collation'),
      );
    });

    test('each file finds its format, and one that fails does not stop the others', () async {
      final library = MemoryLibrary(const []);
      final manifest = readManifest(
        'file;id;title;licence;language\na/pax.txt;pax;De pace;CC0-1.0;la\nb.csv;paar;;;\n',
      );
      CorpusImport work() => CorpusImport(library, manifest: manifest, prefix: 'x-');
      final files = [
        file('a/pax.txt', 'unum duo\n\ntria quattuor'),
        file('b.csv', 'ref,la,de\n1.1,unum duo,eins zwei'),
        file('Über Öl.md', '# Eins\n\nDer Mensch ist nicht das und die Welt\n\n# Zwei\n\nnoch'),
        file('leer.txt', '  '),
        file('c.pdf', '%PDF-1.7'),
        file(
          'd.xml',
          '<TEI><teiHeader><title>x</title><licence target="https://creativecommons.org/licenses/'
              'by-nd/4.0/">BY-ND</licence></teiHeader><text xml:lang="deu"><p>eins</p></text></TEI>',
        ),
      ];
      final importer = work(), done = [for (final f in files) importer.add(f)];
      for (final d in done) {
        for (final p in d.packs) {
          await library.store(p);
        }
      }
      expect(
        [for (final p in library.packs) '${p.id} ${p.language} ${p.licence.id}'],
        [
          'pax la CC0-1.0',
          'paar la LicenseRef-Unknown',
          'paar-de de LicenseRef-Unknown',
          'x-ueber-oel de LicenseRef-Unknown',
          'x-d de LicenseRef-Unknown',
        ],
      );
      expect([for (final d in done) d.problem != null], [false, false, false, true, true, false]);
      expect(done.last.warnings.keys.single, contains('by-nd'));
      expect((await library.open('pax')).info.title, 'De pace');
      expect((await library.open('x-ueber-oel')).refs[1], '1.1');

      // The second time, only what has changed.
      final again = work();
      expect(again.add(files[0]).same, 'pax');
      final changed = again.add(file('Über Öl.md', '# A\n\nder und die\n\n# B\n\ndas ist'));
      expect(Pack.open(changed.packs.single).info.id, 'x-ueber-oel');
      // Another file must not take its place.
      final other = file('andere/pax.txt', 'aliud est in et non');
      expect(Pack.open(CorpusImport(library).add(other).packs.single).info.id, 'pax-2');
    });

    test('the modules of a SWORD folder are told apart by their descriptions', () {
      UserFile module(String id, String driver, String path) =>
          file('.sword/mods.d/$id.conf', '[$id]\nModDrv=$driver\nDataPath=./modules/$path\n');
      final files = [
        module('one', 'RawLD', 'lexdict/rawld/one/one'),
        module('two', 'RawText', 'texts/rawtext/two'),
        file('.sword/modules/lexdict/rawld/one/one.idx', 'idx'),
        file('.sword/modules/lexdict/rawld/one/one.dat', 'dat'),
        file('.sword/modules/lexdict/rawld/one/dict.old', 'not used'),
        file('.sword/modules/texts/rawtext/two/nt', 'nt'),
        file('.sword/modules/texts/rawtext/two/nt.vss', 'vss'),
        file('.sword/modules/texts/rawtext/two2/nt.vss', 'not used'),
        file('mine.txt', 'My own text'),
      ];
      final [one, two, mine] = unzipped(files).toList();
      List<String> parts(UserFile f) => [for (final p in ZipDecoder().decodeBytes(f.bytes)) p.name];
      expect((formatOf(one), formatOf(two)), ('sword', 'sword'));
      expect(parts(one), ['one.conf', 'one.idx', 'one.dat']);
      expect(parts(two), ['two.conf', 'nt', 'nt.vss']);
      expect(mine.name, 'mine.txt');
    });

    test('a dictionary for StarDict is made of several files', () {
      List<int> number(int n) => (ByteData(4)..setUint32(0, n)).buffer.asUint8List();
      final articles = [
        utf8.encode(
          '<i>noun</i><br><ol><li><div>Ahn</div></li><li><ol><li>Vater</li></ol></li></ol>',
        ),
        utf8.encode('weg'),
      ];
      final files = <UserFile>[
        (
          name: 'x/lat-deu.ifo',
          bytes: utf8.encode('StarDict\nbookname=Wörterbuch\nsametypesequence=h\n'),
        ),
        (
          name: 'x/lat-deu.idx',
          bytes: Uint8List.fromList([
            ...utf8.encode('avus'), 0, ...number(0), ...number(articles[0].length), //
            ...utf8.encode('via'), 0, ...number(articles[0].length), ...number(3),
            ...utf8.encode('vis'), 0, ...number(9999), ...number(3),
          ]),
        ),
        (
          name: 'x/lat-deu.dict.dz',
          bytes: GZipEncoder().encodeBytes([...articles[0], ...articles[1]]),
        ),
        (
          name: 'x/lat-deu.syn',
          bytes: Uint8List.fromList([...utf8.encode('avi'), 0, ...number(0)]),
        ),
        file('x/COPYING', 'This is the licence and it is long'),
      ];
      final tar = Archive();
      for (final f in files) {
        tar.addFile(ArchiveFile.bytes(f.name, f.bytes));
      }
      final packed = (
        name: 'd.tar.gz',
        bytes: GZipEncoder().encodeBytes(TarEncoder().encodeBytes(tar)),
      );
      final one = unzipped(files).single, same = unzipped([packed]).single;
      expect(one.bytes, same.bytes);
      expect(formatOf(one), 'stardict');
      final done = CorpusImport(MemoryLibrary(const [])).add(same);
      expect(done.problem, isNull);
      expect(done.warnings['entry outside of the file left out'], 1);
      final pack = Pack.open(done.packs.single), info = pack.info;
      expect((info.id, info.language, info.title), ('lat-deu', 'la', 'Wörterbuch'));
      expect(info.references, 'lexicon');
      expect(
        [for (var p = 0; p < pack.passageCount; p++) pack.passageText(p)],
        ['avus\nnoun\n1. Ahn\n2. a) Vater', 'via\nweg', 'avi\n→ avus'],
      );
      // One of the files alone is not enough.
      expect(
        CorpusImport(MemoryLibrary(const [])).add(unzipped([files.first]).single).problem,
        contains('.idx'),
      );
    });

    test('a dictionary goes to TEI Lex-0 and comes back', () {
      const tei =
          '<TEI><teiHeader><fileDesc><titleStmt><title>W</title></titleStmt></fileDesc></teiHeader>'
          '<text><body><entry><form xml:lang="la"><orth>avus</orth><form type="infl"><orth>avi</orth>'
          '</form></form><gramGrp><pos>noun</pos><gen>m</gen></gramGrp>'
          '<sense><cit type="trans"><quote>Ahn</quote></cit><cit type="trans"><quote>Alter</quote>'
          '</cit></sense><sense><usg>poet.</usg><def>Greis &amp; Vater</def><note>selten</note></sense>'
          '<etym>dunkel</etym></entry></body></text></TEI>';
      final first = Pack.open(
        CorpusImport(MemoryLibrary(const [])).add(file('w.xml', tei)).packs.single,
      );
      expect((first.info.references, first.info.language), ('lexicon', 'la'));
      const article =
          'avus\nnoun, m (avi)\n1. Ahn, Alter\n2. (poet.) Greis & Vater\nselten\nEtymology: dunkel';
      expect(first.passageText(0), article);
      final written = utf8.decode(exportText(first, 'tei'));
      expect(written, contains('<sense xml:id="e1.s1" n="1"><def>Ahn, Alter</def></sense>'));
      expect(written, contains('<etym>dunkel</etym>'));
      XmlDocument.parse(written);
      final again = CorpusImport(MemoryLibrary(const [])).add(file('w2.xml', written)).packs.single;
      expect(Pack.open(again).passageText(0), article);
    });

    test('a manifest with a wrong column is refused', () {
      expect(() => readManifest('file,titel\na,b'), throwsA(isA<UserError>()));
      expect(() => readManifest('title\na'), throwsA(isA<UserError>()));
    });
  });

  group('exporting', () {
    final source = Pack.open(
      readMarkdown(
        '# I\n\nunum & <duo>[^1] tria.\n\nquattuor "quinque"; sex\n\n# II\n\n=septem\n\n'
        '[^1]: nota *bene*',
      ).$1(info('t', 'la')).pack.build(),
    );
    final other = Pack.open(
      readTable(
        'ref;text\n1.1;eins, zwei\n2.1;sieben',
        language: 'ar',
      ).of(0, info('u', 'ar')).pack.build(),
    );
    String text(String format, {bool both = false}) =>
        utf8.decode(exportText(source, format, beside: [if (both) other]));

    test('what was written can be read again, with its notes', () {
      List<String> said(Pack p) => [
        for (var i = 0; i < p.passageCount; i++)
          '${p.refs[i]} ${p.passageText(i)}'
              '${p.annotationsOf(i).where((a) => a.type == 'note').map((a) => ' {${a.data['text']}}').join()}',
      ];
      final wanted = said(source);
      expect(wanted[1], '1.1 unum & <duo> tria. {nota bene}');
      Pack again(ImportResult r) => Pack.open(r.pack.build());
      final word = said(again(readDocx(exportText(source, 'docx')).$1(info('x', 'la'))));
      expect(word, containsAllInOrder(wanted));
      final web = said(again(readHtml(text('html')).$1(info('x', 'la'))));
      expect(
        web.map((l) => l.replaceFirst(RegExp(r'^\S+ '), '')),
        containsAllInOrder(wanted.map((l) => l.replaceFirst(RegExp(r'^\S+ '), ''))),
      );
      final tei = again(importTei(text('tei'), info('x', 'la')));
      expect(
        [for (var i = 0; i < 5; i++) tei.passageText(i)],
        [for (var i = 0; i < 5; i++) source.passageText(i)],
      );
      expect(licenceIn(describeTei(text('tei'))['licence']!)!.id, 'CC-BY-4.0');
    });

    test('translations stand beside the text, with all credits', () {
      final table = readTable(text('csv', both: true));
      expect(table.languages, ['la', 'ar']);
      expect(table.rows[1].$2, ['unum & <duo> tria.', 'eins, zwei']);
      // Not a formula.
      expect(table.rows.last.$2.first, ' =septem');
      expect(readTmx(text('tmx', both: true)).rows.map((r) => r.$1), ['1.1', '2.1']);
      expect(() => text('tmx'), throwsA(isA<UserError>()));
      expect(jsonDecode(text('jsonl', both: true).split('\n')[4]), {
        'ref': '2.1', 'la': '=septem', 'ar': 'sieben', //
      });
      for (final format in ['html', 'markdown', 'text', 'tei', 'tmx']) {
        expect(text(format, both: true), allOf(contains('A t'), contains('A u'), contains('CC')));
      }
      expect(text('html', both: true), contains('<td lang="ar" dir="rtl">sieben</td>'));
      expect(exportText(source, 'docx', beside: [other]), isNotEmpty);
    });

    test('sentences that belong together, in every layout', () {
      Pack plain(String id, String language, String text) =>
          Pack.open(readMarkdown(text).$1(info(id, language)).pack.build());
      final a = plain(
        'a',
        'la',
        'Primum est hoc verbum. «Alterum est illud»[^1] dixit.\n\n[^1]: n',
      );
      final b = plain('b', 'de', 'Das erste ist dieses Wort. „Das andere ist jenes“, sagte er.');
      String out(String format, ExportLayout layout) =>
          utf8.decode(exportText(a, format, beside: [b], layout: layout, sentences: true));
      final rows = readTable(out('csv', ExportLayout.columns)).rows;
      expect(rows.map((r) => r.$2), [
        ['Primum est hoc verbum.', 'Das erste ist dieses Wort.'],
        ['«Alterum est illud» dixit.', '„Das andere ist jenes“, sagte er.'],
      ]);
      expect(readTmx(out('tmx', ExportLayout.columns)).rows, hasLength(2));
      expect(
        out('text', ExportLayout.lines),
        startsWith('Primum est hoc verbum.\nDas erste ist dieses Wort.\n\n«Alterum'),
      );
      expect(
        out('html', ExportLayout.columns),
        contains('<td lang="de">Das erste ist dieses Wort.'),
      );
      expect(out('html', ExportLayout.lines), contains('<p lang="de" class="t">Das erste'));
      expect(out('html', ExportLayout.words), contains('<div class="w"><span>Primum</span></div>'));
      for (final layout in ExportLayout.values) {
        final file = ZipDecoder().decodeBytes(exportText(a, 'docx', beside: [b], layout: layout));
        final page = utf8.decode(file.findFile('word/document.xml')!.content);
        XmlDocument.parse(page);
        expect(page, allOf(contains('Primum'), contains('Das erste')));
      }
    });

    test('a translation with its original below each word', () {
      final hebrew = PackBuilder(info('h', 'hbo', 'bible'))..passage('GEN.1.1');
      for (final (word, lemma, morph, strong) in const [
        ('בראשית', 'ראשית', 'Ncfsa', 'H7225'),
        ('ברא', 'ברא', 'Vqp3ms', 'H1254'),
        ('אלהים', 'אלהים', 'Ncmpa', 'H0430'),
      ]) {
        hebrew.token(word, layers: {'lemma': lemma, 'morph': morph, 'strong': strong});
      }
      final builder = PackBuilder(info('g', 'de', 'bible'))..passage('GEN.1.1');
      for (final (word, link) in const [
        ('Am', '1'),
        ('Anfang', '1'),
        ('schuf', '2?'),
        ('Gott', '3'),
      ]) {
        builder.token(word, after: ' ', layers: {'link:h': link});
      }
      final h = Pack.open(hebrew.build()), g = Pack.open(builder.build());
      Uint8List out(String format, [Set<OriginalLine> lines = const {...OriginalLine.values}]) =>
          exportText(g, format, beside: [h], layout: ExportLayout.words, original: lines);
      final text = utf8.decode(out('text')).replaceAll('\u200E', '').split('\n');
      expect(text.first, 'Genesis 1:1');
      expect(text[1].split(RegExp(' {2,}')), ['Am Anfang', 'schuf', 'Gott']);
      expect(text[2].split(RegExp(' {2,}')), ['בראשית¹', 'ברא² ?', 'אלהים³']);
      expect(text, contains(startsWith('Ncfsa')));
      expect(
        text,
        contains(startsWith('Grammar: Ncfsa = noun, feminine singular absolute; Ncmpa')),
      );
      final few = utf8.decode(out('text', {OriginalLine.lemma}));
      expect(few, isNot(contains('Ncfsa')));
      expect(
        utf8.decode(out('html')),
        contains('<span>Am Anfang</span><span lang="hbo" dir="rtl">בראשית¹</span>'),
      );
      final page = utf8.decode(
        ZipDecoder().decodeBytes(out('docx')).findFile('word/document.xml')!.content,
      );
      XmlDocument.parse(page);
      expect(page, contains('<w:rtl/></w:rPr><w:t xml:space="preserve">בראשית¹'));
      // The other way round, the translation stands below as before.
      final forward = exportText(h, 'html', beside: [g], layout: ExportLayout.words);
      expect(utf8.decode(forward), contains('<small dir="auto">Am Anfang</small>'));
    });

    test('unzipped rejects archives exceeding the uncompressed size cap', () {
      final archive = Archive()..addFile(ArchiveFile.bytes('big.txt', utf8.encode('a' * 2048)));
      final zip = Uint8List.fromList(ZipEncoder().encodeBytes(archive));
      expect(
        () => unzipped([(name: 'bundle.zip', bytes: zip)], maxBytes: 1024),
        throwsA(isA<UserError>()),
      );
      expect(unzipped([(name: 'bundle.zip', bytes: zip)], maxBytes: 4096), hasLength(1));
    });

    test('Markdown quotes unsafe YAML frontmatter scalars and CSV guards formula prefixes', () {
      final riskyInfo = PackInfo(
        id: 'civ',
        title: 'De civitate Dei: libri #22\n"editio"',
        author: 'Aurelius: Augustinus',
        language: 'la',
        licence: Licence.known.first,
        attribution: 'A civ',
        source: 's',
      );
      final builder = readTable(
        'ref;text\n1.1;-sum\n1.2;+plus\n1.3;@at',
        language: 'la',
      ).of(0, riskyInfo).pack;
      builder.annotations.add(Annotation('note', 0, 1, {'text': '\ttab'}));
      final risky = Pack.open(builder.build());
      final md = utf8.decode(exportText(risky, 'markdown'));
      expect(md, contains('title: "De civitate Dei: libri #22\\n\\"editio\\""'));
      expect(md, contains('author: "Aurelius: Augustinus"'));
      expect(md, contains('language: la'));

      final csv = utf8.decode(exportText(risky, 'csv'));
      final rows = readTable(csv).rows;
      expect(rows.map((r) => r.$2.first).toList(), [' -sum', ' +plus', ' @at']);
      expect(csv, contains(', \ttab\r\n'));
    });

    test('woerterbuchAddress encodes segments and decodeWoerterbuchText guards code points', () {
      final uri = woerterbuchAddress('DWB/../../evil', 'foo/bar?x=1');
      expect(
        uri.toString(),
        'https://api.woerterbuchnetz.de/open-api/dictionaries/DWB%2F..%2F..%2Fevil/lemmata/foo%2Fbar%3Fx=1',
      );
      expect(uri.pathSegments, [
        'open-api',
        'dictionaries',
        'DWB/../../evil',
        'lemmata',
        'foo/bar?x=1',
      ]);
      expect(decodeWoerterbuchText('&#x00fc;ber &#x1f600;'), 'über 😀');
      expect(decodeWoerterbuchText('bad &#xFFFFFF; and &#xD800;'), 'bad &#xFFFFFF; and &#xD800;');
      expect(decodeWoerterbuchText('12 [?]'), isNull);
      expect(decodeWoerterbuchText(123), isNull);
    });
  });
}
