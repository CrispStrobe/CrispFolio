import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/vetera_commentaries.dart';
import 'package:test/test.dart';

PackInfo info(String lang) => PackInfo(
  id: 'test',
  title: 'Commentary',
  language: lang,
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Vetera Novis',
  source: 'https://veteranovis.org',
);
String tei(String lang, String kind, String heading, String reading) =>
    '<TEI><text><body><div type="liber" xml:id="section-20"><head>$heading</head>'
    '<div type="$kind" xml:lang="$lang"><p>$reading<note>editorial note</note></p></div>'
    '<div xml:id="section-44"><div type="$kind" xml:lang="$lang"><list><item>A</item><item>B</item></list></div></div>'
    '</div></body></text></TEI>';
void main() {
  test('paired source references survive different translated headings', () {
    final grc = Pack.open(
      importVeteraCommentary(tei('grc', 'edition', 'Λόγος', 'λόγος'), info('grc')).pack.build(),
    );
    final en = Pack.open(
      importVeteraCommentary(
        tei('en', 'translation', 'Book', 'Reason speaks'),
        info('en'),
      ).pack.build(),
    );
    expect(grc.passageCount, 2);
    expect(en.passageCount, 2);
    for (final (i, ref) in ['section-20', 'section-44'].indexed) {
      expect(grc.refs[i], ref);
      expect(en.refs[i], ref);
    }
    expect(grc.tokenCount, 3); // note not inserted into body
    expect(en.tokenCount, 4);
  });
  test('multilingual witnesses preserve stable source IDs and explicit kind', () {
    for (final (language, kind, reading) in [
      ('la', 'edition', 'Ratio loquitur'),
      ('es', 'translation', 'La razón habla'),
      ('pt', 'translation', 'A razão fala'),
      ('la', 'translation', 'Ratio loquitur'),
    ]) {
      final raw = tei(language, kind, 'Title', reading);
      final pack = Pack.open(importVeteraSections(raw, info(language), kind: kind).pack.build());
      expect(pack.passageCount, 2);
      expect(pack.refs[0], 'section-20');
      expect(pack.refs[1], 'section-44');
      expect(pack.passageText(0), reading);
      expect(
        () => importVeteraSections(
          raw,
          info(language),
          kind: kind == 'edition' ? 'translation' : 'edition',
        ),
        throwsFormatException,
      );
    }
  });
  test('reject malformed reference, duplicate and foreign language', () {
    final raw = tei('grc', 'edition', 'Λόγος', 'λόγος');
    expect(() => importVeteraCommentary(raw, info('en')), throwsFormatException);
    expect(
      () => importVeteraCommentary(raw.replaceAll('section-44', 'section-20'), info('grc')),
      throwsFormatException,
    );
    expect(
      () => importVeteraCommentary(raw.replaceAll('section-44', 'bad'), info('grc')),
      throwsFormatException,
    );
  });
}
