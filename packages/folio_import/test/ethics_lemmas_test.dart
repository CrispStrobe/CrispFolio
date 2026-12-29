import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  const greek = EthicsLemmaLink.greek, english = EthicsLemmaLink.english;
  const michael = EthicsLemmaLink.michael;
  List<EthicsLemmaLink> links(String id, String ref) => ethicsLemmaLinks(id, ref, forStore: false);

  test('Hayduck lemma anchors are bidirectional, edition specific and open only', () async {
    final all = <EthicsLemmaLink>[
      for (var n = 1129; n <= 1138; n++)
        for (final col in ['a', 'b']) ...links(greek, '$n$col'),
    ];
    expect(all.length, 76);
    expect(all.map((l) => l.ref).toSet().length, 76);
    for (final l in all) {
      expect(l.id, michael);
      final back = links(l.id, l.ref);
      expect(back.map((l) => l.id), [greek, english]);
      for (final target in back) {
        expect(target.ref, matches(RegExp(r'^\d+[ab]$')));
        expect(links(target.id, target.ref).where((t) => t.ref == l.ref).length, 1);
        expect(ethicsLemmaLinks(target.id, target.ref, forStore: true), isEmpty);
      }
      expect(ethicsLemmaLinks(michael, l.ref, forStore: true), isEmpty);
    }
    expect(links(greek, '1129a3'), isEmpty);
    expect(links('tlg0086.tlg010.peters-eng', '1129a'), isEmpty);
    expect(links(michael, 'section-140585'), isEmpty);
    expect(links(michael, '1.p3'), isEmpty);
    final c = collections.singleWhere((c) => c.id == 'first1k');
    final w = (await worksOf(c)).singleWhere((w) => w.id == michael);
    expect(c.entry(w).info().licence.storeSafe, isFalse);
  });

  test('Bywater and Rackham begin the exchange lemma in the next column', () {
    final same = links(michael, '1.p26').first;
    expect((same.printed, same.line, same.ref), ('1131a9', '1131a10', '1131a'));
    final across = links(michael, '1.p69');
    expect(across.map((x) => x.id), [greek, english]);
    for (final l in across) {
      expect((l.printed, l.line, l.ref), ('1133a33', '1133b1', '1133b'));
      expect(links(l.id, '1133a').any((x) => x.ref == '1.p69'), isFalse);
      expect(links(l.id, '1133b').where((x) => x.ref == '1.p69'), hasLength(1));
    }
  });

  test('all 13 VN ranges keep their own starts, including two spanning lines', () {
    final vn = veteraCommentariesAt(greek, '1129a', '1130b');
    expect(vn, hasLength(13));
    for (final source in vn) {
      final anchor = links(
        greek,
        source.firstColumn,
      ).singleWhere((l) => l.vnSection == source.sectionId);
      expect(source.greekEdition, isNull);
      expect(anchor.ref, isNot(source.localRef));
      expect(anchor.line, switch (source.sectionId) {
        140590 => '1129b25',
        140592 => '1130a5',
        _ => source.locus.split('-').first,
      });
    }
    final corrected = links(michael, '1.p30').first;
    expect((corrected.printed, corrected.line, corrected.ref), ('113a24', '1131a24', '1131a'));
  });
}
