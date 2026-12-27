import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('Peters edition keeps its own milestone addresses, gaps, printed pages and notes', () {
    final info = PackInfo(
      id: 'tlg0086.tlg010.peters-eng',
      title: 'Nicomachean Ethics',
      language: 'en',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'Test fixture',
      source: 'https://dev.oll.libertyfund.org/titles/peters-the-nicomachean-ethics/read',
    );
    final result = importPetersEthics('''<TEI><text><body>
      <div><head>Book VI</head><div n="3"><head>Chapter 3</head>
      <p><milestone unit="peters" n="6.3.4"/>A short text <pb n="123"/>with <note type="footnote" n="*">a note</note>some more words.
      <milestone unit="peters" n="6.3.6"/>The source skips an address.</p>
      </div></div></body></text></TEI>''', info);
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 2);
    expect(pack.refs[0], '6.3.4');
    expect(pack.refs[1], '6.3.6');
    expect(pack.find('6.3.5'), isEmpty);
    expect(pack.annotations.where((a) => a.type == 'note'), hasLength(1));
    expect(pack.annotations.where((a) => a.type == 'page').single.data['n'], '123');
    expect(hasBekkerColumns(pack), false);
  });
}
