import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack text(String id, List<String> passages, [String language = 'de']) {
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
  for (final (i, p) in passages.indexed) {
    builder.passage('${i + 1}');
    for (final m in RegExp(r'([\p{L}\d]+)([^\p{L}\d]*)', unicode: true).allMatches(p)) {
      builder.token(m[1]!, after: m[2]!);
    }
  }
  return Pack.open(builder.build());
}

void main() {
  const said =
      'Daß die Tugend lehrbar ist, das sprach er, und daß ich nicht weiß, ob ich sie noch besser '
      'untersuchen muß. Die Wahrheit aber ist schön.';
  final known = text('known', [for (var i = 0; i < 40; i++) said]);
  // The scan has some words right, so that the letters can be learnt.
  Pack scan(String last) => text('scan', [for (var i = 0; i < 60; i++) said, last]);

  String corrected(String last, {Pack? by}) {
    final pack = Pack.open(correctMisreadings(scan(last), [by ?? known]));
    return pack.text(pack.start(60), pack.tokenCount);
  }

  test('words that look like known ones are put right', () {
    expect(
      corrected('Er spracli, dafs ıch nıcht weifs, was ich mufs, dafs'),
      'Er sprach, daß ich nicht weiß, was ich muß, daß',
    );
    expect(corrected('DIE WAIIRHEIT'), 'DIE WAHRHEIT');
  });

  test('old and rare words stay', () {
    const old = 'Jezt sezen wir uns zur Unterredung.';
    expect(corrected(old), old);
    expect(corrected(said), said);
  });

  test('broken words and words run together are made whole', () {
    expect(corrected('nicht unter- suchen und unter= suchen'), 'nicht untersuchen und untersuchen');
    expect(corrected('dieTugend, . ist'), 'die Tugend, ist');
    expect(corrected('Tugend- und'), 'Tugend- und');
    expect(corrected('ich-sie und nicht- das'), 'ich-sie und nicht- das');
    expect(corrected('dieTu- gxnd'), startsWith('dieTu'), reason: 'no word ends there');
  });

  test('letters that never stand together are misread, however often', () {
    final by = text('latin', [
      for (var i = 0; i < 60; i++) 'Finis fidei est infinitum bonum, flamma fluit.',
    ], 'la');
    final scan = text('scan', [
      for (var i = 0; i < 20; i++) 'Finis fidei est infinitum bonum, flamma fluit.',
      for (var i = 0; i < 30; i++) 'Flnis fldei est inflnitum bonum, flamma fluit.',
    ], 'la');
    final pack = Pack.open(correctMisreadings(scan, [by]));
    expect(pack.passageText(49), 'Finis fidei est infinitum bonum, flamma fluit.');
  });

  test('d and b, w and m in Gothic type', () {
    const printed = 'Die Zeit und der Ort, wie es dem Volke dann wird, bis er kommt.';
    final by = text('german', [for (var i = 0; i < 40; i++) printed]);
    final scan = text('scan', [
      for (var i = 0; i < 40; i++)
        'Die Zeit und ber Ort, mie es bem Volke bann mirb, bis er kommt.',
    ]);
    expect(Pack.open(correctMisreadings(scan, [by])).passageText(3), printed);
  });

  test('a digit in a word is a misread letter, but numbers stay', () {
    const printed = 'Sic scientia et sensus eius sunt.';
    final by = text('latin', [for (var i = 0; i < 60; i++) printed], 'la');
    final scan = text('scan', [
      for (var i = 0; i < 40; i++) printed,
      for (var i = 0; i < 9; i++) 'Sic 8cientia et 8en8us eius sunt. 80 8o 11',
    ], 'la');
    expect(
      Pack.open(correctMisreadings(scan, [by])).passageText(44),
      'Sic scientia et sensus eius sunt. 80 8o 11',
    );
  });

  test('a misprint in the reference texts is no word', () {
    final by = text('latin', [
      for (var i = 0; i < 300000; i++) 'hoc est verbum et',
      'hoe amnem',
    ], 'la');
    final scan = text('scan', [
      for (var i = 0; i < 900; i++) 'hoc est verbum et',
      for (var i = 0; i < 90; i++) 'hoe est verbum et',
      'amnem',
    ], 'la');
    final pack = Pack.open(correctMisreadings(scan, [by]));
    expect(pack.passageText(950), 'hoc est verbum et');
    // This word is rare, but nothing speaks against it.
    expect(pack.passageText(990), 'amnem');
  });

  test('a frequent word is misread if just as many of another are missing', () {
    const others = [
      ...['nec', 'dictum', 'factum', 'lectum', 'tectum', 'rectum', 'pactum', 'tactum'],
      ...['luctum', 'fructum', 'lacum', 'locum', 'secum', 'tecum', 'decem', 'dulcem'],
    ];
    // Of 80 `nunc` that others would have, the scan has 40, and 40 `nune`, which stands
    // in some of the others, too.
    String? read({int misread = 16, int nunc = 40, int nune = 5}) => Misreadings(
      language: 'la',
      reference: {
        'nunc': 100000,
        if (nune > 0) 'nune': nune,
        for (final word in others) word: 60000,
        'sine': 20000,
        'munera': 20000,
      },
      text: {
        'nunc': nunc,
        'nune': 40,
        for (final word in others) word: 48,
        'sine': 16,
        'munera': 16,
        for (final word in others.take(misread)) word.replaceFirst('c', 'e'): 24 ~/ misread,
      },
    ).printed('nune');
    expect(read(), 'nunc');
    expect(read(misread: 3), isNull, reason: 'few words show that c is read as e');
    expect(read(nunc: 200), isNull, reason: 'no nunc is missing');
    expect(read(nunc: 200, nune: 0), 'nunc', reason: 'no other text has nune');
    expect(read(misread: 3, nune: 0), isNull, reason: 'few words show it');
  });

  test('a good word is none that is misread, however often a volume has it', () {
    String? read(String word, int times) => Misreadings(
      language: 'la',
      reference: {
        'papa': 50, 'papæ': 40, 'quum': 3, 'quam': 30000, 'cepit': 6, 'cœpit': 90, //
        'suum': 6000,
        'ævum': 80,
        'villam': 900,
        'quæ': 60000,
        'terræ': 5000,
        'animæ': 4000,
        'vitæ': 5000,
      },
      text: {
        word: times,
        'papæ': 20, 'quam': 300, 'cœpit': 10, 'suum': 60, 'ævum': 2, //
        'quæ': 300, 'qua': 300, 'terræ': 25, 'terra': 25, 'animæ': 20, 'anima': 20,
        'villelmi': 4000, 'terre': 25, 'vite': 25,
      },
    ).printed(word);
    expect(read('papa', 600), isNull);
    expect(read('quum', 60), isNull);
    expect(read('cepit', 60), isNull);
    expect(read('willelmi', 2), isNull);
    expect(read('witæ', 2), 'vitæ');
    expect(read('svum', 20), 'suum');
    expect(read('SVUM', 20), 'SUUM');
    expect(read('SVVM', 20), isNull, reason: 'capitals are printed so');
  });

  test('a program that does not know æ', () {
    final by = text('latin', [
      for (var i = 0; i < 60; i++) 'Quae res haec est, suae vitae et animae hoc.',
    ], 'la');
    final scan = text('scan', [
      for (var i = 0; i < 60; i++) 'Quz res hzc est, suz vitz et animz hoc.',
    ], 'la');
    expect(
      Pack.open(correctMisreadings(scan, [by])).passageText(5),
      'Quæ res hæc est, suæ vitæ et animæ hoc.',
    );
  });

  test('of two words that would fit none is taken', () {
    // In Gothic type L and S look alike as well as h and b.
    final by = text('german', [
      for (var i = 0; i < 40; i++) 'Die Liebe ist da, siehe die Liebe, siehe das Land.',
    ]);
    final scan = text('scan', [for (var i = 0; i < 40; i++) 'Die Siebe ist da, das Land.']);
    expect(Pack.open(correctMisreadings(scan, [by])).passageText(0), contains('Siebe'));
  });

  test('a word goes on in the next passage', () {
    final pack = Pack.open(
      correctMisreadings(text('scan', ['Er will unter- ', 'suchen, ob']), [known]),
    );
    expect(pack.passageText(0).trim(), 'Er will untersuchen,');
    expect(pack.passageText(1).trim(), 'ob');
  });

  test('a Latin print with ligatures', () {
    const said = 'Quae sunt aeterna, prae filio nec poenae vestrae.';
    const printed = 'Quæ sunt æterna, præ filio nec pœnæ vestræ.';
    final by = text('latin', [for (var i = 0; i < 40; i++) said], 'la');
    final scan = text('scan', [
      for (var i = 0; i < 60; i++) printed,
      for (var i = 0; i < 9; i++) 'Quz sunt zterna, pre ſilio nec pœnz vestre, vestrz.',
    ], 'la');
    final pack = Pack.open(correctMisreadings(scan, [by]));
    expect(pack.passageText(60), 'Quæ sunt æterna, præ filio nec pœnæ vestræ, vestræ.');
  });

  test('an old print with its own u, v, i and long s', () {
    const said =
        'Unum est verum sive non, et ejus esse ipsum in se sic possit. Veritate veritatem.';
    const printed = 'Vnum est verum siue non, et eius esse ipsum in se sic possit. ';
    const read = 'Vnum eft yerum fiue non, et eíus effe ipfum ín fe fic poffit. ';
    final by = text('latin', [for (var i = 0; i < 40; i++) said], 'la');
    final scan = text('scan', [
      for (var i = 0; i < 30; i++) '${printed}veritaté',
      for (var i = 0; i < 30; i++) '${read}veritaté',
    ], 'la');
    final pack = Pack.open(correctMisreadings(scan, [by]));
    // The last word is short for `veritatem`.
    expect(pack.passageText(59), '${printed}veritaté');
    expect(pack.passageText(0), '${printed}veritaté');
  });

  test('marks move with their words', () {
    const said = 'Quod divisione naturae legitur verum est.';
    final by = text('latin', [for (var i = 0; i < 40; i++) said], 'la');
    final builder = PackBuilder(text('scan', ['Quod'], 'la').info);
    final words = ['Quod', 'divi', 'sione', 'naturae', 'legitur', 'verum', 'est'];
    builder.passage('1');
    for (final (i, w) in words.indexed) {
      builder.token(w, after: i == 1 ? '- ' : ' ');
    }
    builder.annotations.addAll([
      Annotation('note', 1, 3, const {'text': 'broken'}),
      Annotation('milestone', 2, 2, const {'n': '122.2'}),
      Annotation('milestone', 4, 4, const {'n': '122.3'}),
      Annotation('page', 7, 7, const {'n': 'end'}),
    ]);
    final pack = Pack.open(correctMisreadings(Pack.open(builder.build()), [by]));
    expect(pack.passageText(0).trim(), 'Quod divisione naturae legitur verum est');
    expect(
      [for (final a in pack.annotations) (a.data.values.single, a.start, a.end)],
      [('broken', 1, 2), ('122.2', 2, 2), ('122.3', 3, 3), ('end', 6, 6)],
    );
  });

  test('a word that a line cut without a hyphen is joined', () {
    final by = text('la', [
      for (var i = 0; i < 9000; i++) 'nam omnia non reperiuntur nisi in deo a quo sunt et fuit',
    ], 'la');
    String made(String read) =>
        Pack.open(correctMisreadings(text('scan', [read], 'la'), [by])).passageText(0).trim();
    expect(made('omnia non reperiun tur nisi'), 'omnia non reperiuntur nisi');
    expect(made('omnia non repe riuntur, nisi'), 'omnia non reperiuntur, nisi');
    // Two words, or with a sign between them.
    expect(made('omnia non reperiun, tur nisi'), 'omnia non reperiun, tur nisi');
    expect(made('omnia sunt et nam'), 'omnia sunt et nam');
    final pack = Pack.open(correctMisreadings(text('scan', ['non reperiun tur nisi'], 'la'), [by]));
    expect(pack.layer(misreadLayer)!.value(1), 'reperiun tur');
  });

  test('Greek letters, breathings and accents are misread, too', () {
    final by = text('la', [
      for (var i = 0; i < 4000; i++)
        'καὶ ἐν τῇ ἁγίᾳ καθολικῇ ἐκκλησίᾳ ἔλαβεν ὁ ἄνθρωπος τοὺς νόμους ΘΕΟΣ χάριν',
    ], 'grc');
    final read = [
      for (var i = 0; i < 30; i++)
        'χαὶ ἐν τῇ ἁγίᾳ χαθολιχῇ ἐχχλησίᾳ ἔλαδεν ὁ ἄγθρωπος τοὺς νόμους θεὸς χάριν',
    ];
    final made = Pack.open(correctMisreadings(text('scan', read, 'grc'), [by]));
    expect(
      made.passageText(0).trim(),
      'καὶ ἐν τῇ ἁγίᾳ καθολικῇ ἐκκλησίᾳ ἔλαβεν ὁ ἄνθρωπος τοὺς νόμους θεὸς χάριν',
    );
  });

  test('Latin letters in Greek print are misread, but a Latin note stays', () {
    final by = text('la', [
      for (var i = 0; i < 4000; i++) 'καὶ ὁ λόγος ἦν πρὸς τὸν θεὸν ἐκ τοῦ οὐρανοῦ',
    ], 'grc');
    final read = [
      for (var i = 0; i < 30; i++) 'xal ὁ λόγος ἦν πρὸς τὸν θεὸν xaX ὁ λόγος ὃὲ xai ἐκ τοῦ οὐρανοῦ',
      'ὁ λόγος. Sic ex codice, xal ed. Rom. ὁ θεὸς',
    ];
    final made = Pack.open(correctMisreadings(text('scan', read, 'grc'), [by]));
    expect(made.passageText(0).trim(), startsWith('καὶ ὁ λόγος ἦν πρὸς τὸν θεὸν καὶ ὁ λόγος'));
    expect(made.passageText(0).trim(), endsWith('καὶ ἐκ τοῦ οὐρανοῦ'));
    expect(made.passageText(30).trim(), 'ὁ λόγος. Sic ex codice, xal ed. Rom. ὁ θεὸς');
  });

  test('what was read is kept', () {
    final pack = Pack.open(correctMisreadings(scan('Er spracli'), [known], id: 'better'));
    expect(pack.info.id, 'better');
    expect(pack.info.notes.last, contains('corrected'));
    final read = pack.layer(misreadLayer)!;
    expect(read.value(pack.tokenCount - 1), 'spracli');
    expect(read.value(0), isEmpty);
  });
}
