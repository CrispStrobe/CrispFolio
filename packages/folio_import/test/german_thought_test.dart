import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/tex.dart';
import 'package:test/test.dart';

ImportResult read(String body) => importPaged(
  '<TEI><text><body>$body</body></text></TEI>',
  PackInfo(
    id: 'm',
    title: 'M',
    language: 'de',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'test',
    source: 'test',
  ),
);

List<String> texts(ImportResult r) {
  final p = Pack.open(r.pack.build());
  return [for (var i = 0; i < p.passageCount; i++) '${p.refs[i]} ${p.passageText(i)}'];
}

void main() {
  final all = collections.singleWhere((c) => c.id == 'german-thought');

  test('217 volumes and the New Testament of 1522 are pinned', () async {
    final works = await worksOf(all);
    final bible = works.where((w) => w.book != null).toList();
    expect(works, hasLength(217 + 27 + 1));
    expect({for (final w in works) w.id}, hasLength(works.length));
    expect({for (final w in bible) w.book}, hasLength(27));
    expect(works.every((w) => w.language == 'de'), isTrue);
    expect(
      works.every(
        (w) => RegExp(
          r'^deutsches-textarchiv/[^|]+\.xml\|[0-9a-f]{40}\|[0-9a-f]{64}$',
        ).hasMatch(w.place),
      ),
      isTrue,
    );
    expect(
      {for (final w in works) w.licence},
      {'CC-BY-SA-4.0', 'CC-BY-SA-3.0', 'CC-BY-SA-2.0', 'CC-BY-4.0', 'CC0-1.0'},
    );
    final matthew = all.entry(bible.firstWhere((w) => w.book == 'MAT')).info();
    expect(matthew.translator, 'Martin Luther');
    expect(matthew.attribution, contains('luther_septembertestament_1522'));
  });

  test('fractions stand in a line', () {
    expect(plainFormula(r'\frac{m}{c + v}'), 'm/(c + v)');
    expect(plainFormula(r'\frac{1}{2}'), '1/2');
    expect(plainFormula(r'\begin{matrix}a\end{matrix}'), isNull);
  });

  test('formulas are read, left in TeX or marked as missing', () {
    final result = read(
      '<pb n="1"/><p>Rate <formula notation="TeX">\\frac{m}{v}</formula> und '
      '<formula notation="TeX">\\begin{matrix}a\\end{matrix}</formula> und <formula/> l.</p>',
    );
    expect(texts(result).single, contains('m/v'));
    expect(texts(result).single, contains(r'\begin{matrix}'));
    expect(result.warnings, {
      'Formulas that the source does not have': 1,
      'Formulas that are shown in TeX': 1,
    });
    expect(result.pack.annotations.where((a) => a.type == 'gap'), hasLength(1));
  });

  test('a note beside a divided word stands before the word', () {
    final result = read(
      '<pb n="1"/><p>wil verſtanden ha-<note place="right">Betrach-<lb/>\ntung</note><lb/>\nben.</p>',
    );
    expect(texts(result), ['1.1 wil verſtanden haben.']);
    expect(result.pack.annotations.where((a) => a.type == 'note'), hasLength(1));
  });

  test('words in a picture and the page that begins in it are kept', () {
    final result = read(
      '<pb n="1"/><p>Eins.</p><figure><head>Der Titel</head><p>Im Bilde.</p><pb n="2"/></figure><p>Zwei.</p>',
    );
    expect(texts(result), ['1.1 Eins.', '1.2 Der Titel', '1.3 Im Bilde.', '2.1 Zwei.']);
  });

  test('a misprinted page number gives way to the right one', () {
    expect(texts(read('<pb n="109[107]"/><p>Eins.</p>')), ['107.1 Eins.']);
    expect(texts(read('<pb n="[7]"/><p>Eins.</p>')), ['7.1 Eins.']);
  });
}
