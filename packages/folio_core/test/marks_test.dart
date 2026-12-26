import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

String join(List<MarkedWord> words) => words.map((w) => w.text).join();

Marker taught(String language, List<String> passages) {
  final marker = Marker(language);
  for (final p in passages) {
    if (!marker.learn(p)) throw StateError('No marks in: $p');
  }
  return marker;
}

void main() {
  final hebrew = taught('hbo', [
    for (var i = 0; i < 5; i++) 'בְּרֵאשִׁ֖ית בָּרָ֣א אֱלֹהִ֑ים אֵ֥ת הַשָּׁמַ֖יִם וְאֵ֥ת הָאָֽרֶץ׃',
    'דָּבָר טוֹב',
    'דָּבָר טוֹב',
    'דֶּבֶר כָּבֵד',
  ]);

  test('Hebrew points come back, without accents and meteg', () {
    const bare = 'בראשית ברא אלהים, את השמים ואת הארץ!';
    final marked = join(hebrew.restore(bare));
    expect(marked, compose('בְּרֵאשִׁית בָּרָא אֱלֹהִים, אֵת הַשָּׁמַיִם וְאֵת הָאָרֶץ!'));
    expect(withoutMarks(marked, 'hbo'), bare);
  });

  test('a model marks only the words without a sure reading', () {
    final model = [Reading('בָּרָא', 0.5), Reading('דְּבַר', 0.95), Reading('חָדָשׁ', 0.8)];
    final words = hebrew.restore('ברא דבר חדש', model: model).where((w) => w.marking != null);
    expect([for (final w in words) w.marking], [Marking.added, Marking.modelled, Marking.modelled]);
    expect(words.elementAt(1).text, 'דְּבַר');
    expect([for (final r in words.elementAt(1).readings) r.text], contains(compose('דָּבָר')));
    expect(words.last.share, 0.8);
    final same = hebrew.restore('דבר', model: [Reading('דָּבָר', 0.6)]).single;
    expect(same.readings, hasLength(2), reason: 'each reading is named once');
    expect(() => hebrew.restore('ברא', model: model), throwsArgumentError);
    final arabic = Marker('ar')..learn('الْرَّجُلُ الْرَّجُلِ');
    final read = arabic.restore('الرجل', model: [Reading('الرَّجُلُ', 0.6)]).single;
    expect([for (final r in read.readings) r.text], ['الرَّجُلُ', 'الْرَّجُلِ']);
    final less = [Reading('דְּבַר', 0.3)];
    expect(hebrew.restore('דבר', model: less).single.text, 'דְּבַר');
    expect(hebrew.restore('דבר', model: less, surer: true).single.marking, Marking.added);
    expect(hebrew.restore('חדש', model: [model.last], surer: true).single.text, 'חָדָשׁ');
  });

  test('rules are compared with the texts, as they do not say how sure they are', () {
    final hebrew = Marker('he')..learn('דָּבָר דָּבָר דָּבָר דֶּבֶר דֶּבֶר בָּרָא');
    MarkedWord read(String word, String rule) =>
        hebrew.restore(word, model: [Reading(rule, 0)], rules: true).single;
    final alone = hebrew.restore('דבר').single;
    expect((alone.text, alone.share < 0.9), ('דָּבָר', true));

    final same = read('דבר', 'דָּבָר');
    expect((same.marking, same.share), (Marking.added, alone.share));

    final listed = read('דבר', 'דֶּבֶר');
    expect((listed.marking, listed.text), (Marking.modelled, 'דֶּבֶר'));
    expect(listed.share, Marker.listedByRules);
    expect(listed.readings, hasLength(2), reason: 'each reading is named once');
    expect(listed.readings.last.share, closeTo(0.45 * alone.share, 1e-9));

    expect(read('דבר', 'דִּבֵּר').share, Marker.newByRules);
    expect(read('חדש', 'חָדָשׁ').share, Marker.newByRules);
    // An abbreviation, to which the rules add nothing.
    expect(read('חדש', 'חדש').marking, Marking.unknown);
    expect(read('דבר', 'דבר').text, 'דָּבָר');
  });

  test('a mark that an edition has twice by mistake is learnt once', () {
    const twice = 'ל\u05B9\u05B9א';
    final hebrew = Marker('he')..learn('$twice טוֹב');
    expect(hebrew.restore('לא').single.text, 'לֹא');
    expect(hebrew.restore(twice).single.text, twice);
  });

  test('Hebrew abbreviations stay without points', () {
    final hebrew = Marker('he')..learn('בַּב דָּ מֵט הַגָּדוֹל שָׁלוֹם רַבִּי גַּם');
    String marked(String text) => hebrew.restore(text).map((w) => w.text).join();
    for (final text in ['בב"ד', 'בב״ד', 'גם׳ ', "גם' ", 'רבי׳']) {
      expect(marked(text), text);
    }
    expect(hebrew.restore('בב"ד').first.marking, Marking.kept);
    // Quotations are none.
    expect(marked('"שלום"'), '"שָׁלוֹם"');
    expect(marked('ה"גדול"'), contains('"'));
    expect(marked("'שלום'"), "'שָׁלוֹם'");
    expect(marked('ב"שלום רבי"'), endsWith('"שָׁלוֹם רַבִּי"'));
  });

  test('rules decide more often where many words were never learnt', () {
    final hebrew = Marker('he')..learn('דָּבָר דָּבָר דָּבָר דֶּבֶר דֶּבֶר בָּרָא');
    String text(int unknown) =>
        [for (var i = 0; i < 1000; i++) i < unknown ? 'חדש' : 'דבר'].join(' ');
    expect(hebrew.sureAgainstRules([text(0)]), closeTo(0.52, 0.01));
    expect(hebrew.sureAgainstRules([text(50)]), closeTo(0.71, 0.01));
    expect(hebrew.sureAgainstRules([text(500)]), 0.9);
    // One word says nothing yet.
    expect(hebrew.sureAgainstRules(['דבר']), closeTo(0.9, 0.01));
    expect(hebrew.sureAgainstRules([]), 0.9);
  });

  test('a model that is sure overrules texts of another tradition', () {
    final hebrew = Marker('he')..learn('רְבִּי ' * 50);
    MarkedWord read(double? weakest, {bool rules = true}) => hebrew
        .restore(
          'רבי',
          model: [Reading('רִבִּי', 0.8, weakest: weakest)],
          rules: rules,
        )
        .single;
    final texts = hebrew.restore('רבי').single;
    expect(texts.share, greaterThan(0.95));
    final word = read(0.9);
    expect((word.text, word.marking), (compose('רִבִּי'), Marking.modelled));
    expect(word.share, Marker.newByRules, reason: 'it stays doubtful');
    expect(compose(word.readings[1].text), compose(texts.text));
    // Not one that is less sure, nor rules, which do not say, nor a model alone.
    for (final other in [read(0.89), read(null), read(0.99, rules: false)]) {
      expect((other.text, other.marking), (texts.text, Marking.added));
    }
    // One alone may, too, where it has proved to be right more often.
    MarkedWord alone(double weakest, [String reading = 'רִבִּי']) => hebrew
        .restore(
          'רבי',
          model: [Reading(reading, 0.8, weakest: weakest)],
          surer: true,
          overrules: true,
        )
        .single;
    final overruled = alone(0.9);
    expect((overruled.text, overruled.marking), (compose('רִבִּי'), Marking.modelled));
    expect(overruled.share, Marker.agreedAgainstTexts, reason: 'it stays doubtful');
    expect(compose(overruled.readings[1].text), compose(texts.text));
    for (final other in [alone(0.89), alone(0.99, 'רְבִּי')]) {
      expect((other.text, other.marking, other.share), (texts.text, Marking.added, texts.share));
    }
    // Nor where the text itself is quoted.
    final quoted = Marker('he')..learn('רְבִּי');
    expect(
      quoted
          .restore('רְבִּי', model: [Reading('רִבִּי', 1, weakest: 1)], rules: true)
          .single
          .marking,
      Marking.kept,
    );
  });

  test('what rules and a model read alike is surer', () {
    final hebrew = Marker('he')..learn('דָּבָר דָּבָר דָּבָר דֶּבֶר דֶּבֶר בָּרָא');
    MarkedWord read(String text, double weakest, bool agreed) => hebrew
        .restore(
          'דבר',
          model: [Reading(text, 0.7, weakest: weakest, agreed: agreed)],
          rules: true,
          sure: 0.9,
        )
        .single;
    final texts = hebrew.restore('דבר').single;
    // The word is the same, and only its share is another.
    for (final (weakest, share) in [(0.8, 0.91), (0.97, 0.95)]) {
      final word = read('דָּבָר', weakest, true);
      expect((word.text, word.marking, word.share), (texts.text, Marking.added, share));
      expect(word.readings, hasLength(texts.readings.length));
      final all = word.readings.fold(0.0, (n, r) => n + r.share);
      expect(all, lessThanOrEqualTo(1));
      expect(word.readings[1].share, lessThan(texts.readings[1].share));
    }
    expect(read('דָּבָר', 0.97, false).share, texts.share);
    final other = read('דֶּבֶר', 0.97, true);
    expect((other.marking, other.share), (Marking.modelled, Marker.agreedAgainstTexts));
    expect(read('דֶּבֶר', 0.97, false).share, Marker.listedByRules);
    // Also where the texts would have decided alone.
    final sure = hebrew.restore(
      'דבר',
      model: [Reading('דָּבָר', 0.7, weakest: 0.97, agreed: true)],
      rules: true,
      sure: 0.1,
    );
    expect(sure.single.share, 0.95);
  });

  test('what else a model would read comes after the readings of the texts', () {
    const others = ['דָּבָר', 'דֹּבֵר'];
    List<Reading> read(double share) =>
        hebrew.restore('דבר', model: [Reading('דְּבַר', share, others: others)]).single.readings;
    final doubtful = read(0.6);
    expect(
      [for (final r in doubtful) compose(r.text)],
      [
        for (final w in const ['דְּבַר', 'דָּבָר', 'דֶּבֶר', 'דֹּבֵר']) compose(w),
      ],
      reason: 'each reading is named once',
    );
    expect(doubtful[1].share, greaterThan(0));
    expect(doubtful.last.share, 0);
    expect(read(0.95), hasLength(3), reason: 'there is no doubt');

    // Greek models write an acute where it turns grave.
    final greek = taught('grc', ['καὶ τότε', 'τὸν δὲ λόγον']);
    final word = greek
        .restore(
          'αγαθον δε',
          model: [
            Reading('ἀγαθόν', 0.6, others: const ['ἀγάθον']),
            Reading('δέ', 0.6),
          ],
        )
        .first;
    expect([for (final r in word.readings) compose(r.text)], ['ἀγαθὸν', 'ἀγάθον'].map(compose));
  });

  test('the words before and after decide between readings', () {
    expect(join(hebrew.restore('דבר טוב')), compose('דָּבָר טוֹב'));
    expect(join(hebrew.restore('דבר כבד')), compose('דֶּבֶר כָּבֵד'));
    final alone = hebrew.restore('דבר').single;
    expect([for (final r in alone.readings) r.text], [compose('דָּבָר'), compose('דֶּבֶר')]);
    expect(alone.share, lessThan(0.9));
  });

  test('marks that are there are kept', () {
    // One point is enough to choose the rarer reading.
    expect(join(hebrew.restore('דֶבר טוב')), compose('דֶּבֶר טוֹב'));
    // Marks that no known reading has.
    final other = hebrew.restore('דִבר').single;
    expect(other.text, 'דִבר');
    expect(other.marking, Marking.kept);
    // Cantillation stays, whether the word is known or not.
    expect(join(hebrew.restore('ברא֣')), compose('בָּרָא֣'));
    final whole = hebrew.restore(compose('בָּרָא')).single;
    expect((whole.text, whole.marking), (compose('בָּרָא'), Marking.kept));
  });

  test('a word that is fully marked is not said to be marked by a program', () {
    final arabic = taught('ar', [
      for (final word in ['بَيْتُ', 'قَلَمُ', 'كِلَابُ']) '$word وَ$word',
      'كِتَابُ',
    ]);
    final kept = arabic.restore('وَكِتَابُ').single;
    expect([kept.text, kept.marking], ['وَكِتَابُ', Marking.kept]);
    expect(arabic.restore('وكِتاب').single.marking, Marking.added);
  });

  test('unknown words stay bare and are named', () {
    final words = hebrew.restore('מחשב ברא');
    expect(words.first.text, 'מחשב');
    expect(words.first.marking, Marking.unknown);
    expect(words.first.readings, isEmpty);
    // A word seen once is not certain.
    expect(hebrew.restore('כבד').single.share, lessThan(0.9));
    expect(hebrew.restore('ברא').single.share, greaterThan(0.9));
  });

  test('Hebrew words behind a prefix and bare stems seen behind a prefix are pointed', () {
    // Seen bare (`דָּבָר`, `הָאָרֶץ`), now behind a prefix (`ו` / `ל`).
    final prefixed = hebrew.restore('ודבר והארץ');
    expect(prefixed.first.marking, Marking.added);
    expect(prefixed.first.text, compose('וְדָבָר'));
    expect(prefixed.first.share, lessThan(0.9));
    expect(prefixed.last.text, compose('וְהָאָרֶץ'));
    expect(withoutMarks(join(prefixed), 'hbo'), 'ודבר והארץ');

    // Seen only behind `ה` (`הַשָּׁמַיִם`), now bare (`שמים`) — dagesh forte removed.
    final bare = hebrew.restore('שמים').single;
    expect(bare.marking, Marking.added);
    expect(bare.text, compose('שָׁמַיִם'));
    expect(bare.share, lessThan(0.9));
    expect(withoutMarks(bare.text, 'hbo'), 'שמים');
  });

  test('Hebrew prefixes follow the rules of grammar', () {
    final marker = taught('hbo', [
      'דָּבָר מֶלֶךְ אִישׁ שְׁמוּאֵל אֲנִי יְהוּדָה שָׁלוֹם',
      'הַגָּמָל לַנָּבִיא',
    ]);
    List<String> readings(String word) => [
      for (final r in marker.restore(word).single.readings) r.text,
    ];
    for (final (bare, marked) in [
      ('ומלך', 'וּמֶלֶךְ'),
      ('ושמואל', 'וּשְׁמוּאֵל'),
      ('ודבר', 'וְדָבָר'),
      ('מדבר', 'מִדָּבָר'),
      ('מאיש', 'מֵאִישׁ'),
      ('שדבר', 'שֶׁדָּבָר'),
      ('הדבר', 'הַדָּבָר'),
      ('האיש', 'הָאִישׁ'),
      // From one prefix to another, or to none.
      ('גמל', 'גָּמָל'),
      ('הנביא', 'הַנָּבִיא'),
    ]) {
      expect(readings(bare), [compose(marked)], reason: bare);
    }
    // With and without the article, "and" and "then".
    for (final (bare, both) in [
      ('בדבר', ['בְּדָבָר', 'בַּדָּבָר']),
      ('לשמואל', ['לִשְׁמוּאֵל', 'לַשְּׁמוּאֵל']),
      ('ויהודה', ['וִיהוּדָה', 'וַיְהוּדָה']),
      ('ואני', ['וַאֲנִי', 'וָאֲנִי']),
    ]) {
      expect(readings(bare), unorderedEquals(both.map(compose)), reason: bare);
    }
    // The vowel after the first letter shows that it is no prefix.
    expect(marker.restore('לום').single.marking, Marking.unknown);
  });

  test('an Arabic word that was seen only with or without a prefix gets its marks', () {
    final marker = taught('ar', [
      'بَيْتُ وَبَيْتُ',
      'قَلَمُ وَقَلَمُ',
      'كِلَابُ وَكِلَابُ',
      'كِتَابُ',
      'وَرَجُلُ',
    ]);
    final book = marker.restore('وكتاب').single;
    expect(book.text, 'وَكِتَابُ');
    expect(book.marking, Marking.added);
    expect(book.share, lessThan(0.9), reason: 'always doubtful');
    expect(marker.restore('رجل').single.text, 'رَجُلُ');
    expect(marker.restore('وشمس').single.marking, Marking.unknown);
  });

  test('texts without marks teach nothing', () {
    final marker = Marker('ar');
    expect(marker.learn('في البدء كان الكلمة'), isFalse);
    expect(marker.learn('في البدءِ كانَ الكلمة والكلمة كان عند الله'), isFalse);
    expect(marker.learn(''), isFalse);
    expect(marker.words, 0);
  });

  test('Arabic keeps hamza, tatweel and alif wasla as written', () {
    final arabic = taught('ar', ['أَنَا ٱلْأَوَّلُ وَٱلْآخِرُ عِنْدَ اللهِ', 'عِندَ اللهِ']);
    for (final bare in ['أنا الأول والآخر', 'أنا الأوّل والآخر', 'أنـا ٱلأول والآخر']) {
      final marked = join(arabic.restore(bare));
      expect(withoutMarks(marked, 'ar'), withoutMarks(bare, 'ar'));
      expect(marked, contains('خِرُ'));
    }
    expect(join(arabic.restore('الأول')), compose('الْأَوَّلُ'));
    // Another spelling of the letters is another word.
    expect(arabic.restore('الاول').single.marking, Marking.unknown);
    // A sign that one edition leaves out makes no second reading.
    final word = arabic.restore('عند').single;
    expect(word.text, compose('عِنْدَ'));
    expect(word.readings, hasLength(1));
  });

  final greek = taught('grc', [
    'ἐν ἀρχῇ ἦν ὁ λόγος, καὶ ὁ λόγος ἦν πρὸς τὸν θεόν, καὶ θεὸς ἦν ὁ λόγος.',
    'ὅτι ἄνθρωπος ἔλεγεν οὕτως.',
    'θεός τις ἔφη· τίς λέγει; τί λέγει; τίς ἔλεγεν;',
  ]);

  test('Greek accents stand after breathings, in one character', () {
    expect(join(greek.restore('οτι ανθρωπος ελεγεν ουτως')), 'ὅτι ἄνθρωπος ἔλεγεν οὕτως');
    expect(join(greek.restore('Εν αρχη ην ο λογος')), 'Ἐν ἀρχῇ ἦν ὁ λόγος');
    // An accent that is there takes the breathing before it.
    expect(join(greek.restore('ότι')), 'ὅτι');
    expect(join(greek.restore('ὁτι')), 'ὅτι');
  });

  test('a Greek accent is grave before a word, acute before a pause', () {
    expect(join(greek.restore('προς τον θεον')), 'πρὸς τὸν θεόν');
    expect(join(greek.restore('θεον προς')), 'θεὸν πρός');
    expect(join(greek.restore('θεον, προς')), 'θεόν, πρός');
    // Not before an enclitic, and not in a question word.
    expect(join(greek.restore('θεον τις')).split(' ').first, 'θεόν');
    expect(join(greek.restore('τι λεγει')), 'τί λέγει');
    // So are those that a model writes.
    List<String> read(String text, List<String> words) => [
      for (final w in greek.restore(text, model: [for (final m in words) Reading(m, 0.8)]))
        if (w.marking != null) w.text,
    ];
    expect(read('σοφος ανηρ', ['σοφός', 'ἀνήρ']), ['σοφὸς', 'ἀνήρ']);
    expect(read('σοφος, ανηρ', ['σοφός', 'ἀνήρ']), ['σοφός', 'ἀνήρ']);
  });

  test('whatever the text, only marks are added', () {
    for (final text in [
      '',
      ' ',
      'θεος\u0000 x\n\nλογος',
      '123 ἀλλ᾽ 𐤀 abc',
      'e\u0301 λογος',
      '\u0301',
    ]) {
      final words = greek.restore(text);
      expect(words.map((w) => w.original).join(), text);
      expect(withoutMarks(join(words), 'grc'), withoutMarks(text, 'grc'));
    }
  });

  group('from an edition', () {
    Pack edition(String language, String id, List<String> passages, {String other = 'x'}) {
      final b = PackBuilder(
        PackInfo(
          id: id,
          title: id,
          language: language,
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'Test',
        ),
      );
      for (final (i, p) in passages.indexed) {
        b.passage('1.${i + 1}');
        p.split(' ').forEach(b.token);
      }
      // Other words, so that those above are not common.
      b.passage('2.1');
      for (var i = 0; i < 500; i++) {
        b.token('$other$i');
      }
      return Pack.open(b.build());
    }

    const verse = 'בְּרֵאשִׁ֖ית בָּרָ֣א אֱלֹהִ֑ים אֵ֥ת הַשָּׁמַ֖יִם וְאֵ֥ת הָאָֽרֶץ';
    final bible = edition('hbo', 'bible', [verse, 'דִּבֶּר מֹשֶׁה לִפְנֵי הָעָם']);

    test('known words take its marks, and the place is named', () {
      const text = 'דבר לו: בראשית ברא אלהים את השמים ואת הארץ, דבר טוב';
      final quoted = quotedIn([bible], text), one = quoted.single;
      expect((one.first, one.count, one.places.length, one.ref), (2, 7, 1, '1.1'));
      final words = hebrew.restore(text, quoted: quoted);
      expect(
        join(words),
        compose(
          'דָּבָר לו: בְּרֵאשִׁית בָּרָא אֱלֹהִים אֵת הַשָּׁמַיִם וְאֵת הָאָרֶץ, דָּבָר טוֹב',
        ),
      );
      expect(withoutMarks(join(words), 'hbo'), text);
      expect(words.where((w) => w.marking == Marking.quoted), hasLength(7));
      expect(words.firstWhere((w) => w.marking == Marking.quoted).quoted, one);
    });

    test('Hebrew accents only when asked for', () {
      const text = 'בראשית ברא אלהים את השמים ואת הארץ';
      final quoted = quotedIn([bible], text);
      expect(compose(join(hebrew.restore(text, quoted: quoted, accents: true))), compose(verse));
    });

    test('other letters, too few words or no marks are no quotation', () {
      expect(quotedIn([bible], 'בראשית ברא אלהים'), isEmpty);
      expect(quotedIn([bible], 'ראשית ברא אלהים את'), isEmpty);
      final bare = edition('hbo', 'bare', [withoutMarks(verse, 'hbo')]);
      expect(quotedIn([bare], 'בראשית ברא אלהים את השמים'), isEmpty);
      expect(
        quotedIn([
          edition('la', 'latin', ['arma virumque cano Troiae']),
        ], 'arma virumque cano Troiae'),
        isEmpty,
      );
      final common = edition('grc', 'common', List.filled(100, 'καὶ ὁ καὶ ὁ'));
      expect(quotedIn([common], 'και ο και ο'), isEmpty);
    });

    test('where places differ, the word is left to the readings', () {
      final two = edition('hbo', 'two', [
        'דָּבָר הָיָה אֶל יִרְמְיָהוּ',
        'דִּבֶּר הָיָה אֶל יִרְמְיָהוּ',
      ]);
      const text = 'דבר היה אל ירמיהו';
      final quoted = quotedIn([two], text);
      expect(quoted.single.places, hasLength(2));
      final words = [
        for (final w in hebrew.restore(text, quoted: quoted))
          if (w.marking != null) w,
      ];
      expect(words.map((w) => w.marking).skip(1).toSet(), {Marking.quoted});
      expect(words.first.marking, Marking.added);
      expect(words.first.text, compose('דָּבָר'));
    });

    test('the longest stretch wins, and marks that are there stay', () {
      final part = edition('hbo', 'part', ['בְּרֵאשִׁית בָּרָא אֱלֹהִים אֵת']);
      expect(quotedIn([part, bible], 'בראשית ברא אלהים את השמים').single.pack, bible);
      expect(quotedIn([part, bible], 'בראשית ברא אלהים את').single.pack, part);
      const other = 'בראשית בְרוא אלהים את השמים ואת הארץ';
      expect(quotedIn([bible], other).single.first, 2);
      const marked = 'בראשית בִרא אלהים את השמים';
      final words = hebrew.restore(marked, quoted: quotedIn([bible], marked));
      expect(words[2].text, 'בִרא');
      expect(words[2].marking, Marking.kept);
    });

    test('a Greek quotation ends with the accent that its place here asks for', () {
      final john = edition('grc', 'john', ['ὅτι ὁ λόγος ἦν πρὸς τὸν θεὸν καὶ'], other: 'χ');
      String mark(String text) => join(greek.restore(text, quoted: quotedIn([john], text)));
      expect(mark('ην προς τον θεον.'), 'ἦν πρὸς τὸν θεόν.');
      expect(mark('ην προς τον θεον και'), 'ἦν πρὸς τὸν θεὸν καὶ'.replaceFirst('καὶ', 'καί'));
    });

    test('quotations in another spelling keep the reader’s letters and transfer marks', () {
      // Hebrew plene `אלוהים` quoting defective `אֱלֹהִים`.
      const plene = 'בראשית ברא אלוהים את השמים ואת הארץ';
      final quoted = quotedIn([bible], plene);
      expect(quoted, hasLength(1));
      expect((quoted.single.first, quoted.single.count), (0, 7));
      final restored = hebrew.restore(plene, quoted: quoted);
      expect(join(restored), compose('בְּרֵאשִׁית בָּרָא אֱלוֹהִים אֵת הַשָּׁמַיִם וְאֵת הָאָרֶץ'));
      expect(withoutMarks(join(restored), 'hbo'), plene);
      expect(restored.where((w) => w.marking == Marking.quoted), hasLength(7));

      // Arabic without hamza (`الاول` quoting `الْأَوَّلُ`).
      final arEdition = edition('ar', 'ar', ['أَنَا الْأَوَّلُ وَالْآخِرُ عِنْدَ اللَّهِ']);
      final arMarker = taught('ar', ['أَنَا الْأَوَّلُ وَالْآخِرُ عِنْدَ اللَّهِ']);
      const noHamza = 'انا الاول والاخر عند الله';
      final arQuoted = quotedIn([arEdition], noHamza);
      expect(arQuoted, hasLength(1));
      final arRestored = arMarker.restore(noHamza, quoted: arQuoted);
      expect(withoutMarks(join(arRestored), 'ar'), noHamza);
      expect(arRestored.where((w) => w.marking == Marking.quoted), hasLength(5));
    });
  });

  test('only for scripts that leave marks out', () {
    expect(hasOptionalMarks('grc'), isTrue);
    expect(hasOptionalMarks('ar'), isTrue);
    expect(hasOptionalMarks('el'), isFalse);
    expect(hasOptionalMarks('cop'), isFalse);
    expect(hasOptionalMarks('la'), isFalse);
    expect(() => Marker('la'), throwsArgumentError);
  });

  test('the marks that were added are used for Latin letters', () {
    final builder = PackBuilder(
      PackInfo(
        id: 'a',
        title: 'a',
        language: 'ar',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'x',
        source: 'none',
      ),
    )..passage('1');
    for (final w in ['قال', 'الله']) {
      builder.token(w);
    }
    builder
      ..layer(markedLayer, [compose('قَالَ'), compose('اللَّهُ')])
      ..layer(marksLayer, ['95', '80']);
    final pack = Pack.open(builder.build()), units = interlinear(pack, 0, null);
    expect([for (final u in units) u.transliteration(pack)], ['qāl', 'allh']);
    expect([for (final u in units) u.transliteration(pack, marks: true)], ['qāla', 'allāhu']);
    expect(
      [for (final u in units) u.transliteration(pack, marks: true, caseEndings: false)],
      ['qāl', 'allāh'],
    );
  });

  group('Arabic case endings switch (FD-5a)', () {
    test(
      'withoutArabicCaseEndings strips final iʿrāb while keeping shadda, sukūn, and clitics',
      () {
        expect(
          withoutArabicCaseEndings('الْحَمْدُ لِلّٰهِ رَبِّ الْعَالَمِينَ'),
          'الْحَمْد لِلّٰه رَبّ الْعَالَمِين',
        );
        expect(withoutArabicCaseEndings('مَدِينَةٌ،'), 'مَدِينَة،');
        expect(withoutArabicCaseEndings('كِتَابًا'), 'كِتَابا');
        expect(withoutArabicCaseEndings('كِتَاباً'), 'كِتَابا');
        expect(withoutArabicCaseEndings('هُدًى'), 'هُدى');
        expect(withoutArabicCaseEndings('مِنْ'), 'مِنْ');
        // Single-letter particle keeps its vowel.
        expect(withoutArabicCaseEndings('وَ'), 'وَ');
        // Non-Arabic text stays untouched.
        expect(withoutArabicCaseEndings('λόγος'), 'λόγος');
      },
    );

    test('the pronouns for he and she end in no case ending', () {
      for (final word in [
        'هُوَ',
        'هِيَ',
        'وَهُوَ',
        'فَهِيَ',
        'لَهُوَ',
        'أَهِيَ',
        'كَهُوَ',
        'وَهْوَ',
      ]) {
        expect(withoutArabicCaseEndings(word), word);
      }
      expect(transliterate('هُوَ', 'ar', caseEndings: false), 'huwa');
      expect(transliterate('وَهِيَ', 'ar', caseEndings: false), 'wahiya');
      // "Play" has the same letters, and the verb has a mood vowel.
      expect(withoutArabicCaseEndings('لَهْوَ'), 'لَهْو');
      expect(withoutArabicCaseEndings('يَدْعُوَ'), 'يَدْعُو');
    });

    test('the final i that links Persian words is no case ending', () {
      final pack = Pack.open(
        (PackBuilder(
                PackInfo(
                  id: 'p',
                  title: 'p',
                  language: 'fa',
                  licence: Licence.parse('CC0-1.0'),
                  attribution: 'x',
                  source: 'none',
                ),
              )
              ..passage('1')
              ..token('کِتابِ', after: ' ')
              ..token('مَن'))
            .build(),
      );
      expect(shownWord(pack, 0, caseEndings: false), pack.layer('text')!.value(0));
      expect(transliterate('کِتابِ', 'fa', caseEndings: false), transliterate('کِتابِ', 'fa'));
    });

    test('the indefinite accusative is written on either of the last two letters', () {
      for (final (word, latin) in [
        ('شُكْراً', 'šukran'),
        ('شُكْرًا', 'šukran'),
        ('كِتَاباً', 'kitāban'),
        ('كِتَابًا', 'kitāban'),
        ('هُدًى', 'hudan'),
        ('هُدىً', 'hudan'),
        ('هُدَىً', 'hudan'),
        ('فَتًى', 'fatan'),
        ('عَصَاً', 'ʿaṣan'),
        ('عَلَى', 'ʿalā'),
        // An older way to write a final ya.
        ('فِى', 'fī'),
        ('أَوِىَ', 'ʾawiya'),
      ]) {
        expect(transliterate(word, 'ar'), latin, reason: word);
      }
    });

    test('transliterate supports caseEndings: false for Arabic', () {
      expect(transliterate('الْحَمْدُ', 'ar'), 'al-ḥamdu');
      expect(transliterate('الْحَمْدُ', 'ar', caseEndings: false), 'al-ḥamd');
      expect(transliterate('مَدِينَةٌ', 'ar'), 'madīnatun');
      expect(transliterate('مَدِينَةٌ', 'ar', caseEndings: false), 'madīnah');
      expect(transliterate('كِتَابًا', 'ar', caseEndings: false), 'kitāb');
      expect(transliterate('هُدًى', 'ar', caseEndings: false), 'hudā');
    });
  });

  group('fewer doubts without Arabic case endings (FD-7)', () {
    test('readingsWithoutArabicCaseEndings merges case-ending variants and sums shares', () {
      final merged = readingsWithoutArabicCaseEndings([
        Reading('كِتَابٌ', 0.55),
        Reading('كِتَابٍ', 0.40),
        Reading('كُتُبٌ', 0.05),
      ]);
      expect([for (final r in merged) r.text], ['كِتَاب', 'كُتُب']);
      expect(merged[0].share, closeTo(0.95, 1e-9));
      expect(merged[1].share, closeTo(0.05, 1e-9));

      // A secondary stem whose merged case endings beat the primary rises to the top
      // unless keepPrimaryFirst is set.
      final reordered = readingsWithoutArabicCaseEndings([
        Reading('كَتَبَ', 0.40),
        Reading('كُتُبٌ', 0.35),
        Reading('كُتُبٍ', 0.25),
      ]);
      expect(reordered.first.text, 'كُتُب');
      expect(reordered.first.share, closeTo(0.60, 1e-9));

      final kept = readingsWithoutArabicCaseEndings([
        Reading('كَتَبَ', 0.40),
        Reading('كُتُبٌ', 0.35),
        Reading('كُتُبٍ', 0.25),
      ], keepPrimaryFirst: true);
      expect(kept.first.text, 'كَتَب');
      expect(kept.first.share, closeTo(0.40, 1e-9));
      expect(kept[1].text, 'كُتُب');
      expect(kept[1].share, closeTo(0.60, 1e-9));

      // Combined share is capped at 1.0 even with rounded inputs.
      final capped = readingsWithoutArabicCaseEndings([
        Reading('كِتَابٌ', 0.51),
        Reading('كِتَابٍ', 0.51),
      ]);
      expect(capped.single.share, 1.0);
    });

    test('readingsWithoutArabicCaseEndings keeps model and text distributions separate', () {
      final merged = readingsWithoutArabicCaseEndings([
        Reading('كِتَابٌ', 0.80),
        Reading('كِتَابٍ', 0.60),
        Reading('كُتُبٌ', 0.25),
        Reading('كُتُبٍ', 0.15),
      ], byModel: true);
      expect(merged.first.text, 'كِتَاب');
      expect(merged.first.share, closeTo(0.80, 1e-9));
      expect(merged.length, 2);
      expect(merged[1].text, 'كُتُب');
      expect(merged[1].share, closeTo(0.40, 1e-9));
    });

    test('a reader chooses another reading, also of a word with several tokens', () {
      final b =
          PackBuilder(
              PackInfo(
                id: 'ar-c',
                title: 'Arabic',
                language: 'ar',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'x',
                source: 'none',
              ),
            )
            ..passage('1')
            ..token('و', after: '')
            ..token('كتب', after: ' ')
            ..token('كتب');
      const origin = '55 وَكُتُبٌ:40 وَكَتَّبَ:0';
      b
        ..layer(markedLayer, ['وَ', 'كَتَبَ', 'كَتَبَ'])
        ..layer(marksLayer, [origin, origin, '95']);
      final pack = Pack.open(b.build());
      final chosen = Pack.open(withReading(pack, [1], 'وَكُتُبٌ'));
      expect(markedText(chosen, 0, 3), 'وَكُتُبٌ كَتَبَ ');
      for (final t in [0, 1]) {
        final marks = AddedMarks.of(chosen, t)!;
        expect(
          (marks.chosen, marks.doubtful, marks.unknown, marks.share),
          (true, false, false, null),
        );
        expect(marks.others, [('وَكَتَبَ', 0.55), ('وَكَتَّبَ', 0.0)]);
      }
      expect(AddedMarks.of(chosen, 2)!.share, 0.95);
      expect(chosen.text(0, 3), pack.text(0, 3), reason: 'the text itself stays');
      // And back again.
      final back = Pack.open(withReading(chosen, [0], 'وَكَتَبَ'));
      expect(markedText(back, 0, 3), markedText(pack, 0, 3));
      expect(AddedMarks.of(back, 0)!.others, contains(('وَكُتُبٌ', 0.0)));
      // As it is shown without case endings.
      final short = Pack.open(withReading(pack, [1], 'وَكُتُب'));
      expect(markedText(short, 0, 2), 'وَكُتُبٌ ');
      expect(() => withReading(pack, [1], 'وَكِتَابٌ'), throwsArgumentError);
      expect(() => withReading(pack, [2], 'كُتُبٌ'), throwsArgumentError);
    });

    test('a choice can be taken over where the word was read the same way', () {
      final b = PackBuilder(
        PackInfo(
          id: 'he-c',
          title: 'Hebrew',
          language: 'he',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'x',
          source: 'none',
        ),
      );
      const tav = 'דָּבָר', segol = 'דֶּבֶר', verb = 'דִּבֵּר';
      const read = [
        (tav, '60 $segol:40'),
        (tav, '*70 $segol:30 $verb:0'),
        (tav, '95 $segol:5'), // no doubt
        (segol, '60 $tav:40'), // read otherwise
        (tav, '60 $verb:40'), // without that reading
        (tav, '=wlc GEN.1.1'),
      ];
      for (final (i, _) in read.indexed) {
        b
          ..passage('$i')
          ..token('דבר');
      }
      b
        ..layer(markedLayer, [for (final (word, _) in read) word])
        ..layer(marksLayer, [for (final (_, origin) in read) origin]);
      final pack = Pack.open(b.build());
      expect(placesLikeChosen(pack, 0).doubtful, isEmpty, reason: 'nobody chose');
      final one = Pack.open(withReading(pack, [0], segol));
      expect(placesLikeChosen(one, 0).doubtful, [1]);
      expect(placesLikeChosen(one, 0).chosen, isEmpty);
      final all = Pack.open(withReading(one, [1], segol));
      expect([for (var t = 0; t < 6; t++) shownWord(all, t)], [segol, segol, tav, segol, tav, tav]);
      expect(placesLikeChosen(all, 0).doubtful, isEmpty);
      // The way back.
      final back = Pack.open(withReading(all, [0], tav));
      expect(placesLikeChosen(back, 0).chosen, [1]);
      expect(placesLikeChosen(back, 0).doubtful, [3], reason: 'read otherwise in doubt');
    });

    test('a chosen reading teaches where the word stands between the same ones', () {
      Pack text(String id, List<String> passages) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: id,
            language: 'he',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'x',
            source: 'none',
          ),
        );
        for (final (i, passage) in passages.indexed) {
          b.passage('$i');
          for (final word in passage.split(' ')) {
            b.token(word, after: ' ');
          }
        }
        return Pack.open(b.build());
      }

      const tav = 'דָּבָר', segol = 'דֶּבֶר';
      final bare = text('bare', ['אמר דבר טוב']);
      final read = Pack.open(
        (PackBuilder.from(bare)
              ..layer(markedLayer, ['', tav, ''])
              ..layer(marksLayer, ['', '60 $segol:40', '']))
            .build(),
      );
      final marker = Marker('he');
      for (var i = 0; i < 4; i++) {
        marker.learn('הִנֵּה $tav גָּדוֹל');
      }
      marker.learn('הִנֵּה $segol גָּדוֹל');
      String shown(String words) => marker.restore(words)[2].text;
      expect(teachChosen(marker, read), 0, reason: 'nobody chose');
      expect(shown('אמר דבר טוב'), compose(tav));
      expect(teachChosen(marker, Pack.open(withReading(read, [1], segol))), 1);
      expect(shown('אמר דבר טוב'), compose(segol));
      expect(shown('הנה דבר גדול'), compose(tav));
    });

    test('choices are kept apart and put back', () {
      const tav = 'דָּבָר', segol = 'דֶּבֶר', verb = 'דִּבֵּר';
      Pack text(List<(String, String)> read) {
        final b = PackBuilder(
          PackInfo(
            id: 'he-k',
            title: 'Hebrew',
            language: 'he',
            licence: Licence.parse('CC0-1.0'),
            attribution: 'x',
            source: 'none',
          ),
        )..passage('1');
        for (final _ in read) {
          b
            ..token('ו', after: '')
            ..token('דבר');
        }
        b
          ..layer(markedLayer, [
            for (final (word, _) in read) ...['וְ', word],
          ])
          ..layer(marksLayer, [
            for (final (_, origin) in read) ...[origin, origin],
          ]);
        return Pack.open(b.build());
      }

      final pack = text([(tav, '95 וְ$segol:5'), (tav, '60 וְ$segol:40'), (tav, '60 וְ$segol:40')]);
      final chosen = chosenReadings(Pack.open(withReading(pack, [3], 'וְ$segol')));
      expect(chosen, [(ref: '1', word: 'ודבר', nth: 1, reading: 'וְ$segol')]);

      // The same text later, read otherwise: also a reading that no program names.
      final later = text([(tav, '95'), (verb, '*50'), (tav, '60 וְ$segol:40')]);
      final again = Pack.open(withChosenReadings(later, chosen)!);
      expect(
        [for (var t = 0; t < 6; t += 2) shownWholeWord(again, t)],
        ['וְ$tav', 'וְ$segol', 'וְ$tav'],
      );
      expect(AddedMarks.of(again, 2)!.chosen, isTrue);
      expect(AddedMarks.of(again, 2)!.others, [('וְ$verb', 0.0)]);
      expect(withChosenReadings(again, chosen), isNull, reason: 'it is there');
      final other = text([(tav, '95')]);
      expect(withChosenReadings(other, chosen), isNull, reason: 'no such word');
    });

    test('the next doubt, and how many are left in the chapter', () {
      final b = PackBuilder(
        PackInfo(
          id: 'he-d',
          title: 'Hebrew',
          language: 'he',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'x',
          source: 'none',
          references: 'bible',
        ),
      );
      // The first word has two tokens.
      const read = [
        ('GEN.1.1', 'ו', '60', ''),
        ('GEN.1.1', 'דבר', '60', ' '),
        ('GEN.1.2', 'דבר', '95', ' '),
        ('GEN.1.3', 'דבר', '*70', ' '),
        ('GEN.2.1', 'דבר', '50', ' '),
        ('GEN.2.2', 'דבר', '=wlc GEN.2.2', ' '),
      ];
      for (final (i, (ref, text, _, after)) in read.indexed) {
        if (i != 1) b.passage(ref);
        b.token(text, after: after);
      }
      b
        ..layer(markedLayer, [for (final _ in read) ''])
        ..layer(marksLayer, [for (final (_, _, origin, _) in read) origin]);
      final pack = Pack.open(b.build());
      expect(doubtsAfter(pack, 0), (next: 3, near: 1));
      expect(doubtsAfter(pack, 1), (next: 3, near: 1));
      expect(doubtsAfter(pack, 2), (next: 3, near: 2));
      expect(doubtsAfter(pack, 3), (next: 4, near: 1));
      expect(doubtsAfter(pack, 4), (next: 0, near: 0), reason: 'from the start again');
    });

    test('AddedMarks.of merges case-ending alternatives and clears doubt when surer', () {
      final b =
          PackBuilder(
              PackInfo(
                id: 'ar-m',
                title: 'Arabic',
                language: 'ar',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'x',
                source: 'none',
              ),
            )
            ..passage('1')
            ..token('كتاب', after: ' ')
            ..token('كتب');
      b
        ..layer(markedLayer, [compose('كِتَابٌ'), compose('كِتَابٌ')])
        ..layer(marksLayer, [
          '55 ${compose('كِتَابٍ')}:40 ${compose('كُتُبٌ')}:5',
          '*80 ${compose('كِتَابٍ')}:60 ${compose('كُتُبٌ')}:25 ${compose('كُتُبٍ')}:15 '
              '${compose('كَتَّابٌ')}:0',
        ]);
      final pack = Pack.open(b.build());

      final withCase = AddedMarks.of(pack, 0)!;
      expect(withCase.share, closeTo(0.55, 1e-9));
      expect(withCase.doubtful, isTrue);
      expect(withCase.others.length, 2);

      final withoutCase = AddedMarks.of(pack, 0, caseEndings: false)!;
      expect(withoutCase.share, closeTo(0.95, 1e-9));
      expect(withoutCase.doubtful, isFalse);
      expect(withoutCase.others, [(compose('كُتُب'), 0.05)]);

      // Model-chosen reading keeps its own share while merging and deduplicating text others.
      final modelWithoutCase = AddedMarks.of(pack, 1, caseEndings: false)!;
      expect(modelWithoutCase.byModel, isTrue);
      expect(modelWithoutCase.share, closeTo(0.80, 1e-9));
      expect(modelWithoutCase.doubtful, isTrue);
      expect(modelWithoutCase.others, hasLength(2));
      expect(modelWithoutCase.others.first.$1, compose('كُتُب'));
      expect(modelWithoutCase.others.first.$2, closeTo(0.40, 1e-9));
      expect(modelWithoutCase.others.last, (compose('كَتَّاب'), 0.0));
    });
  });
}
