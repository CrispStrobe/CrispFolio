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

  test('unknown words stay bare and are named', () {
    final words = hebrew.restore('מחשב ברא');
    expect(words.first.text, 'מחשב');
    expect(words.first.marking, Marking.unknown);
    expect(words.first.readings, isEmpty);
    // A word seen once is not certain.
    expect(hebrew.restore('כבד').single.share, lessThan(0.9));
    expect(hebrew.restore('ברא').single.share, greaterThan(0.9));
  });

  test('a word that was seen only with or without a prefix gets its marks', () {
    final marker = taught('hbo', [
      'דָּבָר הַדָּבָר',
      'גָּמָל הַגָּמָל וְגָמָל',
      'דָּם וְדָם',
      'דֶּלֶת הַדֶּלֶת וְדֶלֶת',
      'גָּדוֹל',
      'הַדֶּרֶךְ',
    ]);
    MarkedWord mark(String word) => marker.restore(word).single;
    expect(mark('הגדול').text, compose('הַגָּדוֹל'));
    expect(mark('דרך').text, compose('דֶּרֶךְ'), reason: 'from the word with the article');
    // The letter behind "and" loses its dagesh, and one prefix gives another.
    expect(mark('וגדול').text, compose('וְגָדוֹל'));
    expect(mark('ודרך').text, compose('וְדֶרֶךְ'));
    expect(mark('הגדול').marking, Marking.added);
    expect(mark('הגדול').share, allOf(greaterThan(0), lessThan(0.9)));
    // Marks that are there and fit no reading stay.
    expect(mark('הִגדול').text, 'הִגדול');
    // Learning goes on.
    expect(mark('הנהר').marking, Marking.unknown);
    marker.learn('נָהָר');
    expect(mark('הנהר').marking, Marking.unknown, reason: 'no such letter behind it was seen');
    // Greek has no such prefixes.
    expect(taught('grc', ['λόγος']).restore('ολογος').single.marking, Marking.unknown);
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
  });

  test('only for scripts that leave marks out', () {
    expect(hasOptionalMarks('grc'), isTrue);
    expect(hasOptionalMarks('ar'), isTrue);
    expect(hasOptionalMarks('el'), isFalse);
    expect(hasOptionalMarks('cop'), isFalse);
    expect(hasOptionalMarks('la'), isFalse);
    expect(() => Marker('la'), throwsArgumentError);
  });
}
