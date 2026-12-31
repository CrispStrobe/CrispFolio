import 'dart:convert';
import 'dart:typed_data';

import 'package:crispfolio/parts/latin_dictionary.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'package:folio_tools/folio_tools.dart' show latinDictionaryArticles;

import 'support.dart';

// Browser widget tests do not serve the application bundle. Only substitute
// this XML, leaving all other asset requests on the normal Flutter path.
class _Sample extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key != 'assets/georges-1843-sample.xml') return rootBundle.load(key);
    const source = String.fromEnvironment('GEORGES_SAMPLE_BASE64');
    final content = source.isEmpty
        ? utf8.encode(
            '<TEI><entry><form><orth>creo</orth></form><sense><def>hervorbringen, erschaffen</def></sense></entry></TEI>',
          )
        : base64Decode(source);
    return ByteData.sublistView(content);
  }
}

void main() {
  testWidgets('install ETH excerpts from creavit without closing the word', (tester) async {
    final shelf = await shelfWith([
      importVerseLines('In principio creavit Deus.', 'GEN 1:1', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(
      tester,
      shelf,
      desktop,
      route: '/read/vulgata/GEN.1.1',
      assets: kIsWeb ? _Sample() : null,
    );
    await tapWord(tester, 'creavit');
    await tapVisible(tester, find.byTooltip('Download Latin dictionary').first);
    await tapVisible(tester, find.text('Georges 1843 · Latin–German (selected entries)'));
    await tester.pumpAndSettle();
    final pack = await shelf.open('georges-1843-sample');
    expect(pack.info.references, 'lexicon');
    expect(pack.info.source, 'https://doi.org/10.3931/e-rara-102286');
    if (!kIsWeb || const String.fromEnvironment('GEORGES_SAMPLE_BASE64').isNotEmpty) {
      final entries = latinDictionaryArticles(pack, ['creo', 'Creo']);
      expect(entries.map((e) => e.head), containsAll(['crĕo', 'Crĕo od. Crĕon']));
      final verb = entries.singleWhere((e) => e.head == 'crĕo');
      expect(verb.lines.where((l) => l.definition), hasLength(4));
      expect(verb.lines.last.definition, isFalse);
      expect(verb.lines.last.text, contains('Sp. 989'));
    }
    expect(find.text('Georges (de)'), findsOneWidget);
    expect(find.textContaining('hervorbringen, erschaffen', findRichText: true), findsWidgets);
  });

  test('the later Georges edition remains external', () {
    expect(catalogue.any((e) => e.info().id == 'georges'), isFalse);
    expect(
      georgesArticle('013203').toString(),
      'https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_013203',
    );
  });

  testWidgets('Nun at a stanza boundary opens the Hebrew letter offline', (tester) async {
    const source = 'Nun Lucerna pedibus meis verbum tuum.';
    final shelf = await shelfWith([
      importVerseLines(source, 'PSA 118:105', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/PSA.118.105');
    await tapWord(tester, 'Nun');
    expect(find.text('Nun · Hebrew letter נ'), findsOneWidget);
    expect(find.text('Nun, a personal name'), findsNothing);
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('Revelation opens the creation noun before the verb without a download', (
    tester,
  ) async {
    const source = 'qui est principium creaturæ Dei.';
    final shelf = await shelfWith([
      importVerseLines(source, 'REV 3:14', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/REV.3.14');
    await tapWord(tester, 'creaturæ');
    final noun = find.text('creatura · creature, creation');
    final verb = find.text('creo · create, bring into being');
    expect(tester.getTopLeft(noun).dy, lessThan(tester.getTopLeft(verb).dy));
    await tapVisible(tester, find.byTooltip('Word study'));
    expect(find.text('Word study: creatura'), findsOneWidget);
    expect(shelf.has('whitaker-la'), isFalse);
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('Mark 6 distinguishes Herodias and Herod in one verse offline', (tester) async {
    const source = 'cumque introisset filia ipsius Herodiadis, et saltasset, et placuisset Herodi,';
    final shelf = await shelfWith([
      importVerseLines(source, 'MRK 6:22', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/MRK.6.22');
    await tapWord(tester, 'Herodiadis');
    expect(find.text('Herodias, a personal name'), findsOneWidget);
    await tapWord(tester, 'Herodi,');
    expect(find.text('Herodes · Herod, a personal name'), findsOneWidget);
    expect(shelf.has('whitaker-la'), isFalse);
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('Acts opens Philippi as a city from the inflected form Philippos', (tester) async {
    const source = 'et inde Philippos, quæ est prima partis Macedoniæ civitas';
    final shelf = await shelfWith([
      importVerseLines(source, 'ACT 16:12', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/ACT.16.12');
    await tapWord(tester, 'Philippos');
    expect(find.text('Philippi, a city in Macedonia'), findsOneWidget);
    expect(find.textContaining('Philip, a personal name'), findsNothing);
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('Sirach ranks incense first while keeping the geographical article', (tester) async {
    const source = 'Quasi Libanus odorem suavitatis habete.';
    final shelf = await shelfWith([
      importVerseLines(source, 'SIR 39:18', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/SIR.39.18');
    await tapWord(tester, 'Libanus');
    final incense = find.text('libanus · frankincense');
    final place = find.text('Libanus · Lebanon, the mountain range');
    expect(tester.getTopLeft(incense).dy, lessThan(tester.getTopLeft(place).dy));
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('Exodus ranks the agreeing adjective before the Egyptian noun', (tester) async {
    const source = 'virum ægyptium percutientem quemdam';
    final shelf = await shelfWith([
      importVerseLines(source, 'EXO 2:11', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/EXO.2.11');
    await tapWord(tester, 'ægyptium');
    final adj = find.text('Ægyptius · Egyptian');
    final noun = find.text('Ægyptius · an Egyptian');
    expect(tester.getTopLeft(adj).dy, lessThan(tester.getTopLeft(noun).dy));
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('Matthew opens the tribe and personal name hint from Manassen offline', (
    tester,
  ) async {
    const source = 'Ezechias autem genuit Manassen.';
    final shelf = await shelfWith([
      importVerseLines(source, 'MAT 1:10', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/MAT.1.10');
    await tapWord(tester, 'Manassen');
    expect(find.text('Manasses · Manasseh, a person or tribe'), findsOneWidget);
    expect(shelf.has('whitaker-la'), isFalse);
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('Genesis 2 opens the pronoun behind quocumque without a download', (tester) async {
    const source = 'in quocumque enim die comederis ex eo, morte morieris.';
    final shelf = await shelfWith([
      importVerseLines(source, 'GEN 2:17', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.2.17');
    await tapWord(tester, 'quocumque');
    expect(find.text('quicumque · whoever, whatever'), findsOneWidget);
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('Genesis 1:10 ranks seas first and retains the personal name', (tester) async {
    const source = 'Et congregationesque aquarum appellavit Maria.';
    final shelf = await shelfWith([
      importVerseLines(source, 'GEN 1:10', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.10');
    await tapWord(tester, 'Maria');
    final seas = find.text('mare · seas');
    final name = find.text('Maria · Mary or Miriam');
    expect(tester.getTopLeft(seas).dy, lessThan(tester.getTopLeft(name).dy));
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('word study identifies inflected Daniel without a dictionary download', (
    tester,
  ) async {
    const source = 'Dedit autem Deus Danieli gratiam';
    final shelf = await shelfWith([
      importVerseLines(source, 'DAN 1:9', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/DAN.1.9');
    await tapWord(tester, 'Danieli');
    expect(find.text('Daniel, a personal name'), findsOneWidget);
    expect(find.text('Georges (de)'), findsOneWidget);
    expect(shelf.has('whitaker-la'), isFalse);
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('Genesis keeps both meanings of hæres available offline', (tester) async {
    const source = 'Mihi autem non dedisti semen, et ecce vernaculus meus, hæres meus erit.';
    final shelf = await shelfWith([
      importVerseLines(source, 'GEN 15:3', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.15.3');
    await tapWord(tester, 'hæres');
    expect(find.text('heres · heir, heiress'), findsOneWidget);
    expect(find.text('haereo · cling, be stuck'), findsOneWidget);
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('both ordinal orders open from the same verse in Chronicles', (tester) async {
    final shelf = await shelfWith([
      importVerseLines(
        'tertiadecima Hoppha, decimaquarta Isbaab,',
        '1CH 24:13',
        info('vulgata', 'la', 'bible'),
      ),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/1CH.24.13');
    await tapWord(tester, 'tertiadecima');
    expect(find.text('tertiusdecimus · thirteenth'), findsOneWidget);
    await tapWord(tester, 'decimaquarta');
    expect(find.text('quartusdecimus · fourteenth'), findsOneWidget);
  });

  testWidgets('a verse spelling opens the WORDS lemma for the ephod', (tester) async {
    final shelf = await shelfWith([
      importVerseLines(
        'in utroque latere superhumeralis',
        'EXO 28:12',
        info('vulgata', 'la', 'bible'),
      ),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/EXO.28.12');
    await tapWord(tester, 'superhumeralis');
    expect(find.text('superumerale · ephod, a priestly vestment'), findsOneWidget);
  });

  testWidgets('interius offers both a comparative adjective and an adverb', (tester) async {
    final shelf = await shelfWith([
      importVerseLines('Et interius', 'GEN 1:1', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'interius');
    expect(find.text('interior · inner, more inward'), findsOneWidget);
    expect(find.text('intra · further inside'), findsOneWidget);
  });

  testWidgets('word study uses the local phrase for Setim and explains ephi', (tester) async {
    final shelf = await shelfWith([
      importVerseLines('de lignis setim et ephi', 'EXO 25:10', info('vulgata', 'la', 'bible')),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/EXO.25.10');
    await tapWord(tester, 'setim');
    expect(find.text('setim · acacia wood'), findsOneWidget);
    expect(find.textContaining('Shittim'), findsNothing);
    await tapWord(tester, 'ephi');
    expect(find.text('ephi · ephah, a dry measure'), findsOneWidget);
  });

  testWidgets('Latin hints and dictionary choices are available without a model', (tester) async {
    final shelf = await shelfWith([
      importVerseLines(
        'In principio creavit Deus cælum et terram.',
        'GEN 1:1',
        info('vulgata', 'la', 'bible'),
      ),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    for (final (word, hint) in [
      ('creavit', 'creo · create, bring into being'),
      ('Deus', 'deus · god, deity'),
      ('cælum', 'caelum · sky, heaven'),
      ('terram', 'terra · earth, land'),
    ]) {
      await tapWord(tester, word);
      expect(find.text(hint), findsOneWidget);
    }
    await tester.tap(find.byType(LatinDictionaryDownloads));
    await tester.pumpAndSettle();
    expect(find.textContaining("Whitaker's WORDS"), findsOneWidget);
    expect(find.textContaining('Wiktionary'), findsNothing);
    expect(shelf.has('whitaker-la'), isFalse);
  });

  testWidgets('Genesis links a finite verb to a German infinitive article', (tester) async {
    final dictionary = PackBuilder(entryOf('wikt-la-de').info())
      ..passage('creare')
      ..token('creare', layers: {'lemma': 'creare'})
      ..token('erschaffen');
    final shelf = await shelfWith([
      importVerseLines('In principio creavit Deus.', 'GEN 1:1', info('vulgata', 'la', 'bible')),
      ImportResult(dictionary),
    ], forStore: false);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'creavit');
    expect(find.text('creāvit · from creo'), findsOneWidget);
    expect(find.text('Georges (de)'), findsOneWidget);
    expect(find.textContaining('erschaffen', findRichText: true), findsWidgets);
    expect((await shelf.open('vulgata')).passageText(0), 'In principio creavit Deus.');
  });

  testWidgets('word study switches senses and keeps both when evidence is insufficient', (
    tester,
  ) async {
    const source = 'Dixit et dicavit. Populus.';
    final shelf = await shelfWith([
      importVerseLines(source, 'GEN 1:1', info('vulgata', 'la', 'bible')),
    ]);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'Dixit');
    expect(find.text('dīcere · say, speak'), findsOneWidget);
    expect(find.text('dicāre · dedicate, consecrate'), findsNothing);
    await tapWord(tester, 'dicavit');
    expect(find.text('dicāre · dedicate, consecrate'), findsOneWidget);
    expect(find.text('dīcere · say, speak'), findsNothing);
    await tapWord(tester, 'Populus');
    expect(find.text('populus · people, nation'), findsOneWidget);
    expect(find.text('pōpulus · poplar tree'), findsOneWidget);
    expect((await shelf.open('vulgata')).passageText(0), source);
  });

  testWidgets('a previous WORDS download can be updated in place once', (tester) async {
    final old = entryOf('whitaker-la').info();
    old.revision = old.source.split('/').last;
    final shelf = await shelfWith([
      latin(),
      importForms(old, const ['1\tverba\tverbum\tNOUN\t_']),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgate/JHN.1.1');
    await tapWord(tester, 'principio');
    await tester.tap(find.byType(LatinDictionaryDownloads));
    await tester.pumpAndSettle();
    final action = find.textContaining("Update Whitaker's WORDS");
    expect(action, findsOneWidget);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(shelf.packById('whitaker-la')!.revision, entryOf('whitaker-la').info().revision);
    expect(shelf.packs.where((p) => p.id == 'whitaker-la'), hasLength(1));
    // Other Latin dictionaries may still be offered.
    final menu = find.byTooltip('Download Latin dictionary');
    if (menu.evaluate().isNotEmpty) {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      expect(find.textContaining("Whitaker's WORDS"), findsNothing);
    }
  });
}
