import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack text(String id, Iterable<String> passages) {
  final builder = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'none',
      references: 'plain',
    ),
  );
  for (final (i, p) in passages.indexed) {
    builder.passage('${i + 1}');
    for (final m in RegExp(r'([\p{L}\p{M}⁊]+)([^\p{L}\p{M}⁊]*)', unicode: true).allMatches(p)) {
      builder.token(m[1]!, after: m[2]!);
    }
  }
  return Pack.open(builder.build());
}

void main() {
  const said = [
    'Quoniam universum est contractum maximum, non reperitur nisi in pluribus.',
    'Nam deus est omne id quod esse potest, et omnia sunt in deo, quae sunt.',
    'Forma dat esse rei, et per formam res est id quod est, magis quam materia.',
    'Dicunt enim quod intellectus omnem formam capit cum veritatem intelligit.',
    'Tunc dicitur quod forma est in materia, et sic omnes dicunt.',
  ];
  final known = text('known', [for (var i = 0; i < 40; i++) ...said]);
  Pack made(String printed) => Pack.open(writeOutAbbreviations(text('print', [printed]), [known]));
  String edition(String printed) {
    final pack = made(printed), words = pack.layer(editionLayer)!;
    return [for (var t = 0; t < pack.tokenCount; t++) words.value(t)].join(' ');
  }

  test('strokes over vowels', () {
    expect(
      edition('Quoniã vniuersũ est cõtractũ maximũ, nõ reperitur'),
      'Quoniam vniuersum est contractum maximum non reperitur',
    );
    // The stroke can also stand apart from its letter.
    expect(edition('no\u0304 reperitur nisi i\u0304 pluribus'), 'non reperitur nisi in pluribus');
  });

  test('the words next to it tell which one is meant', () {
    expect(edition('per formã res est'), 'per formam res est');
    expect(edition('Dicũt enim qď intellectus'), startsWith('Dicunt enim'));
  });

  test('short words and left-out letters', () {
    expect(edition('Nam deus est õe id'), 'Nam deus est omne id');
    expect(edition('id quod eẽ potest'), 'id quod esse potest');
    expect(edition('Dicunt eñ quod'), 'Dicunt enim quod');
    expect(edition('est id qõ est'), 'est id quod est');
    expect(edition('Tunc diciť quod'), 'Tunc dicitur quod');
  });

  test('signs that a program misread', () {
    expect(edition('Quoníam vníuerfũ eft cõtraãum'), 'Quoniam vniuersum eft contractum');
  });

  test('what is not clear stays', () {
    // Neither of them follows a word that the other texts have.
    expect(edition('Xerxes formã Zacharias'), isNot(contains('materia')));
    expect(edition('Bãbalus xõrt'), 'Bãbalus xõrt');
  });

  test('the signs of prints before 1500', () {
    const heard = [
      'Et dicitur quod eius omnibus rebus per semper et propter eorum, sed quia dominus.',
      'Quoque dicit enim autem quae homines hominibus, et ecclesia saeculi praeter episcopum et dominum.',
      'Qui prima quam sunt itaque deus et quando contra tenetur, scilicet quasi primo.',
    ];
    final others = text('others', [for (var i = 0; i < 40; i++) ...heard]);
    String read(String printed) {
      final pack = Pack.open(writeOutAbbreviations(text('print', [printed]), [others]));
      final words = pack.layer(editionLayer)!;
      return [for (var t = 0; t < pack.tokenCount; t++) words.value(t)].join(' ');
    }

    expect(read('⁊ dicit̉ ꝙ eiꝰ oībꝰ reb\uA770'), 'et dicitur quod eius omnibus rebus');
    expect(read('ꝑ ſemꝑ ⁊ ꝓpt̓ eoꝝ ſꝫ qꝛ dn̄s'), 'per ſemper et propter eorum ſed quia dominus');
    expect(read('Quoqꝫ dicit em̄ aūt q̄ hoīes ⁊c̄.'), 'Quoque dicit enim autem que homines etc');
    expect(
      read('qͥ pͥma ꝙͣ ſūt itaqꝫ ꝯͣ tenet̉ ſcꝫ'),
      'qui prima quam ſunt itaque contra tenetur ſcilicet',
    );
    // The stems of names and titles, whatever ending they have. This print has no `ae`.
    expect(read('ſcl̓i p̄ter ep̄m ⁊ dn̄m'), 'ſeculi preter episcopum et dominum');
    // Words that no other text has, by the rules alone, for a stroke is never a misread letter here.
    expect(
      read('ꝑſuaſionē ⁊ predicantiū celoꝝ gehēne'),
      'perſuaſionem et predicantium celorum gehenne',
    );
  });

  test('capitals and joined letters stay as printed', () {
    expect(edition('NÕ REPERITVR'), 'NON REPERITVR');
    expect(edition('Quoniã omnia sunt in deo, quæ sũt'), 'Quoniam omnia sunt in deo quæ sunt');
  });

  test('which texts have abbreviations', () {
    final old = text('old', ['vniuersũ est cõtractũ, et nihil aliud est quod reperitur']);
    expect(hasAbbreviations(old), isTrue);
    final done = Pack.open(writeOutAbbreviations(old, [known]));
    expect(hasAbbreviations(done), isFalse);
    expect(wordsWrittenOut(done), 2);
    expect(hasAbbreviations(known), isFalse);
    expect(hasAbbreviations(text('new', ['quàm multa sunt quae hîc desunt'])), isFalse);
    // Long vowels, as schoolbooks mark them.
    expect(
      hasAbbreviations(text('school', ['arma virumque canō, Trōiae quī prīmus ab ōrīs'])),
      isFalse,
    );
  });

  test('the print is kept, and a search finds both', () {
    final pack = made('vniuersũ est cõtractũ maximũ');
    expect(pack.passageText(0).trim(), 'vniuersũ est cõtractũ maximũ');
    expect(pack.info.notes, contains(abbreviationNote));
    expect(Query.parse('contractum').run(pack), hasLength(1));
    expect(Query.parse('cõtractũ').run(pack), hasLength(1));
    expect(Query.parse('"universum est contractum"').run(pack), hasLength(1));
    // Done twice, it is the same and says so once.
    final again = Pack.open(writeOutAbbreviations(pack, [known]));
    expect(again.info.notes.where((n) => n == abbreviationNote), hasLength(1));
    expect(again.layer(editionLayer)!.value(2), 'contractum');
  });
}
