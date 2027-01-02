import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'IsnadGraph parses ordered chains, ranks common links, finds paths, exports DOT & GraphML',
    () {
      const t1 = 'حدثنا محمد بن بشار حدثنا عبد الرحمن عن سفيان عن مجاهد عن ابن عباس في قوله تعالى';
      const t2 = 'أخبرنا وكيع عن سفيان عن قتادة عن ابن عباس في الآية';
      final chains = [
        ...parseIsnadChains(t1, ref: '1.1', editionId: 'tabari'),
        ...parseIsnadChains(t2, ref: '1.1', editionId: 'tabari'),
      ];
      expect(chains, hasLength(2));
      expect(chains.first.narrators, containsAll(['سفيان', 'مجاهد', 'ابن عباس']));

      final graph = IsnadGraph(chains);
      final common = graph.commonLinks();
      // سفيان (Sufyān) and ابن عباس (Ibn ʿAbbās) both have 2 students in this sample.
      expect(common.take(2).map((c) => c.narrator), containsAll(['سفيان', 'ابن عباس']));

      final path = graph.shortestPath('وكيع', 'ابن عباس');
      expect(path, hasLength(4));
      expect(path.first, 'وكيع');
      expect(path[1], 'سفيان');
      expect(path.last, 'ابن عباس');
      expect(graph.toDot(), contains('digraph IsnadGraph'));
      expect(graph.toGraphMl(), contains('<graphml'));
    },
  );

  test('findQuranMutashabihat detects exact, near, and rasm parallels', () {
    final b = PackBuilder(
      PackInfo(
        id: 'quran-test',
        title: 'Quran',
        language: 'ar',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test://quran',
        references: 'plain',
      ),
    );
    b
      ..passage('55.13')
      ..token('فَبِأَيِّ')
      ..token('آلَاءِ')
      ..token('رَبِّكُمَا')
      ..token('تُكَذِّبَانِ')
      ..passage('55.16')
      ..token('فَبِأَيِّ')
      ..token('آلَاءِ')
      ..token('رَبِّكُمَا')
      ..token('تُكَذِّبَانِ')
      ..passage('2.85')
      ..token('وَمَا')
      ..token('اللَّهُ')
      ..token('بِغَافِلٍ')
      ..token('عَمَّا')
      ..token('تَعْمَلُونَ')
      ..passage('2.140')
      ..token('وَمَا')
      ..token('اللَّهُ')
      ..token('بِغَافِلٍ')
      ..token('عَمَّا')
      ..token('يَعْمَلُونَ');
    final pack = Pack.open(b.build());

    final exact = findQuranMutashabihat(pack, '55:13');
    expect(exact, hasLength(1));
    expect(exact.single.ref, '55.16');
    expect(exact.single.exact, isTrue);

    final byRasm = findQuranMutashabihat(pack, '2:85', byRasm: true);
    expect(byRasm.single.ref, '2.140');
    expect(byRasm.single.exact, isTrue);
  });

  test('analyzeQuranTajwid detects core Hafs phonetic rules', () {
    // نّ (ghunna), بْ (qalqala), نْ ب (iqlab), نْ ي (idgham ghunna), نْ ر (idgham no ghunna),
    // نْ ع (izhar), الشّ (lam shamsiyya), آ/مٓ (madd muttasil)
    const sample =
        'إِنَّ مِن بَعْدِ مِنْ بَعْدِ مِنْ يَعْمَلْ مِنْ رَبِّهِمْ مِنْ عِلْمٍ أَبْوَابٌ ٱلشَّمْسُ ٱلسَّمَآءِ';
    final rules = analyzeQuranTajwid(sample);
    final kinds = rules.map((r) => r.rule).toSet();
    expect(
      kinds,
      containsAll([
        TajwidRuleKind.ghunna,
        TajwidRuleKind.qalqala,
        TajwidRuleKind.iqlab,
        TajwidRuleKind.idghamGhunna,
        TajwidRuleKind.idghamNoGhunna,
        TajwidRuleKind.izhar,
        TajwidRuleKind.lamShamsiyya,
        TajwidRuleKind.maddMuttasil,
      ]),
    );
  });
}
