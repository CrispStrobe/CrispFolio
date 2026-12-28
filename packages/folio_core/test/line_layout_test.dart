import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PagePoint at(double x, double y) => (x: x, y: y);

void main() {
  final wide = LineShape(
    baseline: [at(0, 30), at(100, 40), at(200, 30)],
    polygon: [at(0, 10), at(100, 20), at(200, 10), at(200, 40), at(100, 50), at(0, 40)],
  );

  group('Shape', () {
    test('splits baseline and outline, and joins them again', () {
      final (left, right) = wide.split(50)!;
      expect(left.baseline, [at(0, 30), at(50, 35)]);
      expect(right.baseline, [at(50, 35), at(100, 40), at(200, 30)]);
      expect(left.bounds, (left: 0.0, top: 10.0, right: 50.0, bottom: 45.0));
      expect(right.bounds, (left: 50.0, top: 10.0, right: 200.0, bottom: 50.0));
      for (final joined in [left.joined(right), right.joined(left)]) {
        expect(joined.baseline, [at(0, 30), at(50, 35), at(100, 40), at(200, 30)]);
        expect(joined.bounds, wide.bounds);
        // The outline goes around once, first above and then below the letters.
        expect(joined.polygon.map((p) => p.x), [0, 50, 50, 100, 200, 200, 100, 50, 50, 0]);
      }
      expect(wide.split(0), isNull);
      expect(wide.split(250), isNull);
    });

    test('the outline follows a moved baseline point, less towards the next points', () {
      final moved = wide.moveBaselinePoint(1, at(100, 60));
      expect(moved.baseline, [at(0, 30), at(100, 60), at(200, 30)]);
      expect(moved.polygon, [
        at(0, 10), at(100, 40), at(200, 10), at(200, 40), at(100, 70), at(0, 40), //
      ]);
    });

    test('text form keeps tenths and skips what is no point', () {
      expect(LineShape.format([at(1.04, 2), at(3.16, 4.5)]), '1,2 3.2,4.5');
      expect(LineShape.parse('1,2 x 3.2,4.5 NaN,1'), [at(1, 2), at(3.2, 4.5)]);
      expect(LineShape.parse(null), isEmpty);
    });

    test('an outline loses only points that it does not need', () {
      final dense = LineShape(
        polygon: [
          for (var x = 0.0; x <= 100; x += 5) at(x, 0),
          at(100, 20),
          for (var x = 95.0; x >= 0; x -= 5) at(x, x == 50 ? 30 : 20),
        ],
      ).simplified(1);
      expect(dense.polygon.length, lessThan(9));
      expect(dense.polygon, containsAll([at(0, 0), at(100, 0), at(100, 20), at(50, 30)]));
    });
  });

  group('Page', () {
    // Two pages, the first with three lines and a note on the last word of line 2.
    Pack build() {
      final b = PackBuilder(
        PackInfo(
          id: 'scan-1',
          title: 't',
          language: 'de',
          licence: Licence.parse('CC0-1.0'),
          attribution: '',
          source: '',
        ),
      );
      void line(String ref, List<String> words, String box) {
        final from = b.tokenCount;
        b.passage(ref);
        for (final (i, w) in words.indexed) {
          b.token(w, after: i + 1 < words.length ? ' ' : '');
        }
        b.annotations.add(
          Annotation('line', from, b.tokenCount, {
            'id': ref,
            'region': 'paragraph',
            'bbox': box,
            'conf': '0.9',
          }),
        );
      }

      b.annotations.add(Annotation('page', 0, 0, {'n': '1', 'width': '200', 'height': '100'}));
      line('1.1', ['eins', 'zwei', 'drei'], '0,0,100,20');
      line('1.2', ['vier', 'fünf'], '0,20,100,20');
      line('1.3', ['sechs'], '0,40,100,20');
      b.annotations.add(Annotation('note', 4, 5, {'text': 'zu fünf'}));
      b.annotations.add(Annotation('section', 1, 7, {'n': 'A'}));
      b.annotations.add(Annotation('page', 6, 6, {'n': '2'}));
      line('2.1', ['sieben', 'acht'], '0,0,100,20');
      b.annotations.add(Annotation('note', 7, 8, {'text': 'zu acht'}));
      return Pack.open(b.build());
    }

    List<String> refs(Pack pack) => [for (var p = 0; p < pack.passageCount; p++) pack.refs[p]];

    String noted(Pack pack, String note) {
      final a = pack.annotations.firstWhere((a) => a.data['text'] == note);
      return pack.text(a.start, a.end).trim();
    }

    test('unchanged lines give the same edition', () {
      final pack = build();
      final (:bytes, :moved) = editPageLines(pack, 0, 2, pageLinesOf(pack, 0, 2));
      final same = Pack.open(bytes);
      expect(moved, [0, 1, 2, 3]);
      expect(refs(same), refs(pack));
      for (var p = 0; p < 4; p++) {
        expect(same.passageText(p), pack.passageText(p));
      }
      List<String> marks(Pack p) => [
        for (final a in p.annotations)
          if (a.type != 'line') '${a.type} ${a.start} ${a.end} ${a.data}',
      ]..sort();
      expect(marks(same), marks(pack));
    });

    test('order changes with the words and notes of each line', () {
      final pack = build(), lines = pageLinesOf(pack, 0, 2);
      final (:bytes, :moved) = editPageLines(pack, 0, 2, [lines[1], lines[2], lines[0]]);
      final next = Pack.open(bytes);
      expect(moved, [2, 0, 1, 3]);
      expect(refs(next), ['1.2', '1.3', '1.1', '2.1']);
      expect(next.passageText(0).trim(), 'vier fünf');
      expect(noted(next, 'zu fünf'), 'fünf');
      expect(noted(next, 'zu acht'), 'acht');
      final pages = next.annotations.where((a) => a.type == 'page').toList();
      expect(pages.map((a) => a.start), unorderedEquals([0, 6]));
    });

    test('a split line has two texts and a new reference', () {
      final pack = build(), lines = pageLinesOf(pack, 0, 2);
      final (left, right) = lines.first.shape.split(40)!;
      final (:bytes, :moved) = editPageLines(pack, 0, 2, [
        PageLine(passages: const [0], text: 'eins', region: 'heading', shape: left),
        PageLine(text: 'zwei drei', region: 'paragraph', shape: right),
        ...lines.skip(1),
      ]);
      final next = Pack.open(bytes);
      expect(moved, [0, 2, 3, 4]);
      expect(refs(next), ['1.1', '1.1a', '1.2', '1.3', '2.1']);
      expect(
        [for (var p = 0; p < 3; p++) next.passageText(p).trim()],
        ['eins', 'zwei drei', 'vier fünf'],
      );
      final data = [
        for (var p = 0; p < 2; p++) next.annotationsOf(p).firstWhere((a) => a.type == 'line').data,
      ];
      expect(data[0], containsPair('region', 'heading'));
      expect(data[0], containsPair('conf', '0.9'));
      expect(data[1], isNot(contains('conf')));
      expect(data[1]['bbox'], '40,0,60,20');
      expect(proofreadStateOf(next, 0).rawOcr, 'eins zwei drei');
      expect(noted(next, 'zu fünf'), 'fünf');
      expect(noted(next, 'zu acht'), 'acht');
    });

    test('joined lines keep their words, and a line can be left out', () {
      var pack = build();
      pack = Pack.open(setProofreadStatus(pack, 0, ProofreadStatus.validated));
      final lines = pageLinesOf(pack, 0, 2);
      final (:bytes, :moved) = editPageLines(pack, 0, 2, [
        PageLine(
          passages: const [0, 1],
          region: 'paragraph',
          shape: lines[0].shape.joined(lines[1].shape),
        ),
      ]);
      final next = Pack.open(bytes);
      expect(moved, [0, 0, 0, 1]);
      expect(refs(next), ['1.1', '2.1']);
      expect(next.passageText(0).trim(), 'eins zwei drei vier fünf');
      expect(noted(next, 'zu fünf'), 'fünf');
      expect(noted(next, 'zu acht'), 'acht');
      expect(proofreadStateOf(next, 0).status, ProofreadStatus.unproofread);
      expect(next.annotationsOf(0).where((a) => a.type == 'line'), hasLength(1));
    });

    test('refuses an empty page, a passage used twice and one of another page', () {
      final pack = build(), lines = pageLinesOf(pack, 0, 2);
      expect(() => editPageLines(pack, 0, 2, const []), throwsArgumentError);
      expect(() => editPageLines(pack, 0, 2, [lines[0], lines[0]]), throwsArgumentError);
      expect(() => editPageLines(pack, 0, 2, pageLinesOf(pack, 3, 3)), throwsArgumentError);
    });
  });
}
