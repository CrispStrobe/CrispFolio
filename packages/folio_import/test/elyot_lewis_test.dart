import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

const _sampleElementaryLewis = '''<?xml version="1.0" encoding="UTF-8"?>
<TEI.2><text><body>
<entry id="n3726" type="main" key="creo">
  <form><orth extent="full" lang="la">cre&omacr;</orth></form>
  <gramGrp><itype>&amacr;v&imacr;</itype>, &amacr;tus, &amacr;re</gramGrp>
  <sense id="n3726.0" level="0" n="0"><etym lang="la">1 CER-</etym>,
    <trans><tr>to bring forth, produce, make, create, beget, give origin to</tr></trans>:
    <foreign lang="la">vapor omn&imacr;s Res creat</foreign>, <usg>O.</usg>
  </sense>
</entry>
<entry id="n9999" type="main" key="choriambus">
  <form><orth extent="full" lang="la">choriambus</orth></form>
  <sense id="n9999.0" level="0" n="0">
    <trans><tr>a choriamb (a foot in verse, &breve; &acutemacr; &acutemacr; &breve;)</tr></trans>;
    <foreign lang="la">HS CCCI&cj;&cj;&cj;</foreign>
  </sense>
</entry>
</body></text></TEI.2>''';

const _sampleElyot1538 = '''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <text>
    <body>
      <div type="dictionary">
        <div type="part">
          <pb n="I" facs="tcp:11816:7"/>
          <list>
            <item>
              <note place="margin">Hieron.</note>
              <label>Abanec,</label> a gyrdell that the prieſtes of Iewes dyd weare.
            </item>
            <item>
              <label>Abbatiſſa,</label> an abbeſſe.
            </item>
            <item>
              <label>Abatis,</label> two wordes made of the prepoſi<g ref="char:EOLhyphen"/>
              tion, a, and the ablatiue caſe, utrin<expan><am><g ref="char:abque"/></am><ex>que</ex></expan>.
            </item>
            <item>
              <label>Abortrium, idem quod abortus.</label>
            </item>
          </list>
        </div>
        <div type="part">
          <pb n="XXVII" facs="tcp:11816:33"/>
          <list>
            <item>
              <label>Creo, aui, are,</label> to make of nothynge. Alſo to gette chyldren.
            </item>
          </list>
        </div>
      </div>
      <div type="addition">
        <pb n="CCI" facs="tcp:11816:207"/>
        <list>
          <item>
            <label>Abalienatio,</label> alienation.
          </item>
        </list>
      </div>
    </body>
  </text>
</TEI>''';

void main() {
  test('Elementary Lewis importer parses <entry>, entry-id, and Perseus custom entities', () {
    final info = PackInfo(
      id: 'lewis-elementary',
      title: 'An Elementary Latin Dictionary',
      language: 'la',
      references: 'lexicon',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution: 'Perseus',
      source: 'https://example.invalid',
    );
    final res = importElementaryLewis(_sampleElementaryLewis, info);
    expect(res.warnings, isEmpty);
    final pack = Pack.open(res.pack.build());
    expect(pack.passageCount, 2);

    final creoIdx = pack.find('creo').single;
    final creoStart = pack.start(creoIdx);
    expect(pack.layer('entry-id')!.value(creoStart), 'n3726');
    expect(pack.layer('gloss')!.value(creoStart), contains('to bring forth'));
    expect(pack.passageText(creoIdx), contains('creō'));
    expect(pack.passageText(creoIdx), isNot(contains('0. ')));

    final chIdx = pack.find('choriambus').single;
    expect(pack.passageText(chIdx), contains('\u00AF\u0301'));
    expect(pack.passageText(chIdx), contains('CCCI\u2183\u2183\u2183'));
  });

  test(
    'Elyot 1538 importer preserves historic spellings, joins EOL hyphens, and separates margin notes',
    () {
      final info = entryOf('elyot-1538').info();
      final res = importElyot1538(_sampleElyot1538, info);
      expect(res.warnings, isEmpty);
      final pack = Pack.open(res.pack.build());
      expect(pack.passageCount, 6);

      final creoIdx = pack.find('Creo').single;
      final creoStart = pack.start(creoIdx);
      expect(pack.layer('page')!.value(creoStart), 'XXVII (tcp:11816:33)');
      expect(pack.layer('section')!.value(creoStart), 'dictionary');
      expect(pack.passageText(creoIdx), contains('to make of nothynge. Alſo to gette chyldren.'));

      // Lookup by normalized modern s finds historical Abbatiſſa intact.
      final abbIdx = pack.find('Abbatissa').single;
      expect(pack.layer('text')!.value(pack.start(abbIdx)), 'Abbatiſſa');
      expect(pack.passageText(abbIdx), contains('Abbatiſſa, an abbeſſe.'));

      // Marginal note stays out of definition prose in margin-note layer.
      final abanecIdx = pack.find('Abanec').single;
      expect(pack.layer('margin-note')!.value(pack.start(abanecIdx)), 'Hieron.');
      expect(pack.passageText(abanecIdx), isNot(contains('Hieron.')));
      expect(pack.passageText(abanecIdx), contains('prieſtes of Iewes'));

      // EOL hyphenation and <expan> rejoin without stray spaces.
      final abatisIdx = pack.find('Abatis').single;
      expect(pack.passageText(abatisIdx), contains('prepoſition'));
      expect(pack.passageText(abatisIdx), contains('utrinque'));

      // Cross-reference entry with empty body falls back to label text.
      final abortriumIdx = pack.find('Abortrium').single;
      expect(pack.passageText(abortriumIdx), contains('idem quod abortus'));

      // Addition section is imported and tagged separately.
      final addIdx = pack.find('Abalienatio').single;
      expect(pack.layer('section')!.value(pack.start(addIdx)), 'addition');
    },
  );

  test(
    'catalogue gates lewis-elementary as Tier B opt-in and elyot-1538 as Tier A store-safe',
    () async {
      final elyot = entryOf('elyot-1538');
      expect(elyot.info().licence.id, 'CC0-1.0');
      expect(elyot.info().licence.availableInCorpus(forStore: true), isTrue);
      expect(elyot.info().references, 'lexicon');
      await expectLater(
        elyot.build((uri, {range}) async => Uint8List(4289921)),
        throwsFormatException,
      );

      if (!storeBuild) {
        final lewis = entryOf('lewis-elementary');
        expect(lewis.info().licence.id, 'CC-BY-SA-4.0');
        expect(lewis.info().licence.availableInCorpus(forStore: true), isFalse);
        expect(lewis.info().licence.availableInCorpus(forStore: false), isTrue);
        expect(lewis.info().attribution, contains('PerseusDL/lexica'));
        await expectLater(
          lewis.build((uri, {range}) async => Uint8List(14537285)),
          throwsFormatException,
        );
      }
    },
  );
}
