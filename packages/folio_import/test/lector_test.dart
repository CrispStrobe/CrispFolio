import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final info = PackInfo(
    id: 'banezius-1602',
    title: 'Scholastica Commentaria',
    author: 'Domingo Báñez',
    language: 'la',
    references: 'plain',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Lector-4B-v2 transcription',
    source: 'https://example.org/banez',
  );

  test('unloopLectorOutput strips hallucinated tables and collapses repetition loops', () {
    const raw =
        '| col1 | col2 |\n'
        '| --- | --- |\n'
        'In principio ſapientia erat et veritas permanet in ſaecula. '
        'et veritas permanet in ſaecula. et veritas permanet in ſaecula. '
        'et veritas permanet in ſaecula.';
    final cleaned = unloopLectorOutput(raw);
    expect(cleaned, isNot(contains('| col1')));
    expect('et veritas permanet in ſaecula.'.allMatches(cleaned).length, 1);
  });

  test('importLector preserves long s and maps headings, footnotes, marginalia, and pages', () {
    const md = '''
<!-- page: 1r -->
**QVAESTIO I.**

In principio *ſapientia*^[1. Vide Thomam I, q. 1.] regnat^[⟦M⟧ Marginalia de ſapientia.] et docet^[⟦M⟧⟦R⟧ Summa paragraphi.].

⟦CONTINUED-NOTE⟧ Continuatio notae praecedentis.

<!-- page: 1v -->
Secunda pagina incipit cum **fide**.
''';

    expect(isLectorMarkdown(md), isTrue);
    final res = importLector(md, info);
    final pack = Pack.open(res.pack.build());

    expect(pack.passageCount, 3);
    expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], ['1r.1', '1r.2', '1v.1']);
    expect(pack.passageText(0).trim(), 'QVAESTIO I.');
    expect(pack.passageText(1), contains('ſapientia'));
    expect(pack.passageText(1), isNot(contains('^[')));
    expect(pack.passageText(1), isNot(contains('⟦M⟧')));

    // Heading annotation on 1r.1.
    expect(pack.annotationsOf(0).where((a) => a.type == 'head'), isNotEmpty);

    // Footnote, margin note, marginal summary, and continued-footnote annotations.
    final notes = [
      for (final a in pack.annotations)
        if (a.type == 'note') a,
    ];
    expect(
      notes.any((n) => n.data['kind'] == 'footnote' && n.data['text']!.contains('Thomam')),
      isTrue,
    );
    expect(
      notes.any((n) => n.data['kind'] == 'margin' && n.data['text']!.contains('Marginalia')),
      isTrue,
    );
    expect(notes.any((n) => n.data['kind'] == 'margin' && n.data['summary'] == 'true'), isTrue);
    expect(
      notes.any(
        (n) => n.data['kind'] == 'continued-footnote' && n.data['text']!.contains('Continuatio'),
      ),
      isTrue,
    );

    // Page annotations for 1r and 1v.
    final pages = [
      for (final a in pack.annotations)
        if (a.type == 'page') a.data['folio'],
    ];
    expect(pages, ['1r', '1v']);

    // Inline italic & bold style annotations.
    final styles = [
      for (final a in pack.annotations)
        if (a.type == 'style') a.data['kind'],
    ];
    expect(styles, containsAll(['italic', 'bold']));
  });
}
