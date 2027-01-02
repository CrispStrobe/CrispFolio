import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

Pack read(String source) => Pack.open(
  importMigneGreek(
    source,
    PackInfo(
      id: 'pg.test',
      title: 'Test',
      language: 'grc',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'none',
      source: 'none',
    ),
  ).pack.build(),
);

Map<String, String> passages(Pack p) => {
  for (var i = 0; i < p.passageCount; i++) p.refs[i]: p.passageText(i),
};

const about = '''
# Constitutiones apostolicae

Migne, PG 1, PDF pp. 104-169. [col. N] = start of Migne column N. ⟦?⟧ = uncertain line. Uncorrected OCR.

''';

void main() {
  test('passages are the paragraphs in each column', () {
    final p = read('''
$about### [beginning]  (PDF p. 104)

[col. 805] Ὁ μὲν γὰρ δι´ ἡλικίαν. [col. 808] λαμβάνων,

ὁ τοιοῦτος οὖν [col. 805] ἐν τῇ αἰωνίῳ ζωῇ.

### Περὶ φιλαργυρίας.  (PG 1, 809)

[col. 809] Ὁ γὰρ ἔχων ἀργύρια.
''');
    // A column that comes again goes on counting; the text keeps its order.
    expect(passages(p), {
      '805.1': 'Ὁ μὲν γὰρ δι᾽ ἡλικίαν.',
      '808.1': 'λαμβάνων,',
      '808.2': 'ὁ τοιοῦτος οὖν',
      '805.2': 'ἐν τῇ αἰωνίῳ ζωῇ.',
      '809.1': 'Ὁ γὰρ ἔχων ἀργύρια.',
    });
    final head = p.annotations.singleWhere((a) => a.type == 'head');
    expect((head.data['text'], head.start), ('Περὶ φιλαργυρίας.', p.start(4)));
    // Also as `PG 1, 808 B`.
    expect([for (final i in p.resolve('808 B')) p.refs[i]], ['808.1', '808.2']);
    expect(p.resolve('808B-809A'), hasLength(4));
    expect(p.resolve('811'), isEmpty);
  });

  test('volume 87, part 2, has the numbers of Migne, not those of the files', () {
    final source = '$about### [beginning]  (PDF p. 104)\n\n[col. 22] Γρηγορίου. [col. 25] Νύσσης.';
    final info = PackInfo.fromJson({...read('').info.toJson(), 'id': 'pg87-2.in-canticum'});
    expect(passages(Pack.open(importMigneGreek(source, info).pack.build())).keys, [
      '1545.1',
      '1548.1',
    ]);
  });

  test('columns that the files count wrongly have the numbers of the print', () {
    const source =
        '$about### [beginning]  (PDF p. 104)\n\n[col. 524] Ἅγιος. [col. 526] Λουκᾶς. [col. 816] Τέλος.';
    List<String> columns(String id) => passages(
      Pack.open(
        importMigneGreek(
          source,
          PackInfo.fromJson({...read('').info.toJson(), 'id': id}),
        ).pack.build(),
      ),
    ).keys.toList();
    // Only a part of the work is a page off, or all of it.
    expect(columns('pg72.in-lucam'), ['522.1', '524.1', '816.1']);
    expect(columns('pg60.hom-in-acta-38'), ['522.1', '524.1', '814.1']);
    expect(columns('pg53.hom-in-genesim-12'), ['524.1', '526.1', '816.1']);
    expect(columns('pg82.in-romanos'), ['495.1', '497.1', '787.1']);
    // Or a single column.
    expect(columns('pg50.de-s-phoca'), ['525.1', '527.1', '817.1']);
    expect(columns('pg50.spuria-in-venerabilem-crucem'), ['526.1', '528.1', '818.1']);
  });

  test('lines and columns can break words', () {
    final p = read('''
# Quis dives salvetur

Migne, PG 9, PDF pp. 307–345. [col. N] marks the Migne column.
Catalogue range: cols. 603–680.

[col. 604]

Οἱ μὲν τοὺς πλου-
σίοις δωροφοροῦντες κεφά-

[col. 605]

λαιον, ὑποκειμένοις
''');
    expect(passages(p), {
      '604.1': 'Οἱ μὲν τοὺς πλουσίοις δωροφοροῦντες κεφάλαιον,',
      '605.1': 'ὑποκειμένοις',
    });
  });

  test('uncertain lines are marked as doubtful', () {
    final p = read('$about[col. 1] α β ⟦?⟧ γ δ ε ζ η θ ι κ λ ⟦?⟧ μ ν');
    expect(p.passageText(0), 'α β γ δ ε ζ η θ ι κ λ μ ν');
    expect(
      [
        for (final a in p.annotations)
          if (a.type == 'doubt') p.text(a.start, a.end),
      ],
      ['γ δ ε ζ η θ ι', 'μ ν'],
    );
  });

  test('text before the first column has no number, and none may be there', () {
    expect(passages(read('$about## Liber 1\n\nἈρχὴ\n\n[col. 7] τέλος')), {
      '0.1': 'Ἀρχὴ',
      '7.1': 'τέλος',
    });
    expect(read(about.trim()).passageCount, 0);
  });
}
