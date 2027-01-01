import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/latin_reading.dart';
import 'package:test/test.dart';

void main() {
  Pack printCopy(String id, String ending, {bool indent = false}) {
    final builder = PackBuilder(
      PackInfo(
        id: id,
        title: 'Print',
        language: 'la',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'Example',
        source: 'local',
      ),
    );
    for (var i = 1; i <= 8; i++) {
      final start = builder.tokenCount;
      final text = switch (i) {
        2 => 'Appellatur in hoc loco graeca uoce $ending',
        3 => 'barum appellatur autem in hoc loco alio modo.',
        _ => 'Hoc dicitur de substantiis et de accidentibus.',
      };
      addPassage(builder, '42.$i', text);
      builder.annotations.add(
        Annotation('line', start, builder.tokenCount, {
          'region': 'MainZone',
          'bbox': '${indent && i == 4 ? 160 : 100},${50 * i},1000,40',
        }),
      );
    }
    return Pack.open(builder.build());
  }

  test('peer evidence needs the same context and a different physical print', () {
    final source = printCopy(duxPrints.keys.first, 'zzq');
    final peer = printCopy(duxPrints.keys.last, 'zzq¬');
    final single = Pack.open(buildLatinReading(source));
    final joint = Pack.open(buildLatinReading(source, copies: [source, peer]));
    expect(single.passageText(0), contains('zzq barum'));
    expect(joint.passageText(0), contains('zzqbarum'));
    expect(joint.annotations[2].data['witness'], '${peer.info.id}@42.2');
    expect(single.info.id, isNot(joint.info.id));
    final wrong = printCopy(duxPrints.keys.last, 'xyz¬');
    final unrelated = Pack.open(buildLatinReading(source, copies: [wrong]));
    expect(unrelated.passageText(0), contains('zzq barum'));
  });

  test('protect punctuation unless two peers explicitly mark the same split', () {
    final source = printCopy(duxPrints.keys.first, 'zzq.');
    final a = printCopy(duxPrints.keys.last, 'zzq¬');
    final b = printCopy(duxPrints.keys.elementAt(1), 'zzq¬');
    final one = Pack.open(buildLatinReading(source, copies: [a, a]));
    expect(one.passageText(0), contains('zzq. barum'));
    final two = Pack.open(buildLatinReading(source, copies: [a, b]));
    expect(two.passageText(0), contains('zzqbarum'));
    expect(two.annotations[2].data['removed'], '.');
  });

  test('indent after punctuation creates an auditable paragraph', () {
    final source = printCopy('local', 'zzq', indent: true);
    final reading = Pack.open(buildLatinReading(source));
    expect(reading.passageCount, 2);
    expect(reading.refs[1], '42.4');
    expect(reading.annotations[3].data['paragraph'], 'geometry');
  });

  test('distinguish signs, evidence and independent forms', () {
    final e = LatinEvidence(['a verbum verbum est in esse et iam per se']);
    expect(e.decide('ver¬', 'bum'), LatinBoundary.division);
    expect(e.decide('ver-', 'bum'), LatinBoundary.hyphen);
    expect(e.decide('ver', 'bum'), LatinBoundary.inferred);
    expect(e.decide('in', 'esse'), LatinBoundary.space);
    expect(e.decide('et', 'iam'), LatinBoundary.space);
    expect(e.decide('ver.', 'bum'), LatinBoundary.space);
    expect(e.decide('ita-', 'Roma'), LatinBoundary.space);
  });

  test('require paired ALTO metadata and an exact diplomatic reconstruction', () {
    final info = PackInfo(
      id: 'paired',
      title: 'Source',
      language: 'la',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'Example',
      source: 'local',
    );
    Pack read(String second) {
      final result = importAlto('''
<alto><Layout><Page><PrintSpace><TextBlock>
<TextLine><String CONTENT="ver" SUBS_TYPE="HypPart1" SUBS_CONTENT="verbum"/><HYP/></TextLine>
<TextLine><String CONTENT="bum" SUBS_TYPE="HypPart2" SUBS_CONTENT="$second"/></TextLine>
</TextBlock></PrintSpace></Page></Layout></alto>''', info);
      return Pack.open(buildLatinReading(Pack.open(result.pack.build())));
    }

    final correct = read('verbum');
    expect(correct.passageText(0), 'verbum');
    expect(correct.annotations.last.data['evidence'], 'ALTO');
    expect(read('other').passageCount, 2);
  });

  test('preserve pages, columns, non-body lines, rights and source offsets', () {
    final builder = PackBuilder(
      PackInfo(
        id: 'test',
        title: 'Source',
        language: 'la',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'Example',
        source: 'local',
      ),
    );
    const left = 'Et sciendum est quod hic scriptum est ver¬';
    const right = 'bum in hoc loco.';
    for (final (ref, text) in [
      ('1a.1', left),
      ('1a.2', right),
      ('1a.3', left),
      ('1b.1', left),
      ('2a.1', left),
      ('2a.2', right),
    ]) {
      final start = builder.tokenCount;
      addPassage(builder, ref, text);
      builder.annotations.add(
        Annotation('line', start, builder.tokenCount, {
          'region': ref == '2a.2' ? 'margin' : 'MainZone',
        }),
      );
    }
    final source = Pack.open(builder.build());
    final copy = Pack.open(latinReadingFromBytes(source.bytes));
    expect(copy.passageCount, 5);
    expect(copy.passageText(0), endsWith('verbum in hoc loco.'));
    expect(copy.annotations[1].data['offset'], '${left.length - 1}');
    expect(copy.annotations[1].data['removed'], '¬');
    expect(copy.annotations[1].start, copy.end(0) - 4);
    expect(copy.info.licence.id, source.info.licence.id);
    expect(copy.info.id, isNot(source.info.id));
    expect(hasLatinLines(copy), isFalse);
    expect(source.passageText(0), left);
  });
}
