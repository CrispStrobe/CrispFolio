import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

void main() {
  test(
    'DID-04: EpiDoc fixture round-trips through TEI import and export without losing source',
    () {
      final fixture = File('../folio_import/test/fixtures/p_oxy_1_119_epidoc.xml').existsSync()
          ? File('../folio_import/test/fixtures/p_oxy_1_119_epidoc.xml')
          : File('packages/folio_import/test/fixtures/p_oxy_1_119_epidoc.xml');
      final sourceXml = fixture.readAsStringSync();

      final meta = describeTei(sourceXml);
      expect(licenceIn(meta['licence'] ?? '')?.id, 'CC-BY-3.0');

      final info = PackInfo(
        id: 'p-oxy-119',
        title: 'P.Oxy. I 119',
        language: 'grc',
        licence: Licence.parse('CC-BY-3.0'),
        attribution: 'Duke Databank of Documentary Papyri / Papyri.info (CC BY 3.0)',
        source: 'https://papyri.info/ddbdp/p.oxy;1;119',
      );

      final first = Pack.open(
        importEpidoc([
          (ref: '119', source: sourceXml, heading: 'Oxyrhynchus · II–III CE'),
        ], info).pack.build(),
      );

      void verifyPack(Pack p, {required String label}) {
        expect(p.passageCount, 1, reason: label);
        expect(p.refs[0], '119', reason: label);

        // Diplomatic text stays strictly diplomatic (orig spellings preserved).
        final diplomatic = p.passageText(0);
        expect(diplomatic, contains('ἐποίησες'), reason: label);
        expect(diplomatic, contains('ἀπενήνοχές'), reason: label);
        expect(diplomatic, contains('πέμψις'), reason: label);
        expect(diplomatic, contains('ἔρρωσο'), reason: label);

        // Normalised edition layer holds <choice><reg> readings without modifying text.
        final ed = p.layer(editionLayer);
        expect(ed, isNotNull, reason: label);
        final normalised = [
          for (var t = p.start(0); t < p.end(0); t++)
            '${ed!.value(t)}${p.layer('after')!.value(t)}',
        ].join().trim();
        expect(normalised, contains('ἐποίησας'), reason: label);
        expect(normalised, contains('πέμψῃς'), reason: label);
        expect(normalised, isNot(contains('ἐποίησες')), reason: label);

        final notes = p.annotationsOf(0);

        // 1. Line numbers 119.1..119.5 preserved, including mid-word break="no".
        final lines = [
          for (final a in notes)
            if (a.type == 'milestone' && a.data['unit'] == 'line') a,
        ];
        expect(
          [for (final l in lines) l.data['n']],
          ['119.1', '119.2', '119.3', '119.4', '119.5'],
          reason: label,
        );
        final line3 = lines.singleWhere((l) => l.data['n'] == '119.3');
        expect(line3.data['break'], 'no', reason: label);
        expect(line3.data['at'], '8', reason: label);
        expect(p.layer('text')!.value(line3.start), 'ἀπενήνοχές', reason: label);

        // 2. Gaps preserved with attributes and positions (start of line 4 + trailing).
        final gaps = [
          for (final a in notes)
            if (a.type == 'gap') a,
        ];
        expect(gaps, hasLength(2), reason: label);
        expect(gaps[0].data, containsPair('reason', 'lost'), reason: label);
        expect(gaps[0].data, containsPair('quantity', '3'), reason: label);
        expect(gaps[0].data, containsPair('unit', 'character'), reason: label);
        expect(gaps[1].data, containsPair('reason', 'illegible'), reason: label);
        expect(gaps[1].data, containsPair('extent', 'unknown'), reason: label);
        expect(gaps[1].start, p.end(0), reason: label);

        // 3. Uncertain letters preserved at full-word and sub-word precision.
        final unclear = [
          for (final a in notes)
            if (a.type == 'unclear') a,
        ];
        expect(unclear, hasLength(3), reason: label);
        expect(p.text(unclear[0].start, unclear[0].end).trim(), 'πόλιν.', reason: label);
        expect(p.layer('text')!.value(unclear[1].start), 'εἰ', reason: label);
        expect(p.layer('text')!.value(unclear[2].start), 'πέμψις', reason: label);
        expect(unclear[2].data['from'], '3', reason: label);
        expect(unclear[2].data['to'], '4', reason: label);

        // 4. Supplied text preserved (sub-word lost, full-word lost, and abbreviation <ex>).
        final supplied = [
          for (final a in notes)
            if (a.type == 'supplied') a,
        ];
        expect(supplied, hasLength(3), reason: label);
        expect(p.layer('text')!.value(supplied[0].start), 'ἀπενήνοχές', reason: label);
        expect(supplied[0].data['reason'], 'lost', reason: label);
        expect(supplied[0].data['from'], '5', reason: label);
        expect(supplied[0].data['to'], '7', reason: label);
        expect(p.layer('text')!.value(supplied[1].start), 'πέμψαι', reason: label);
        expect(supplied[1].data['reason'], 'lost', reason: label);
        expect(supplied[1].data.containsKey('from'), isFalse, reason: label);
        expect(p.layer('text')!.value(supplied[2].start), 'ἔρρωσο', reason: label);
        expect(supplied[2].data['reason'], 'abbreviation', reason: label);
        expect(supplied[2].data['from'], '4', reason: label);
        expect(supplied[2].data['to'], '6', reason: label);

        // 5. Diplomatic/normalised <choice> alternatives preserved.
        final alts = [
          for (final a in notes)
            if (a.type == 'alternative') a,
        ];
        expect(
          [for (final a in alts) (a.data['kind'], a.data['text'])],
          [('reg', 'ἐποίησας'), ('reg', 'πέμψῃς')],
          reason: label,
        );

        // 6. Pure-Dart Leiden formatting renders sub-word brackets, underdots, and mid-word breaks.
        final splitWord = formatLeidenToken(
          p,
          0,
          supplied[0].start,
          p.layer('text')!.value(supplied[0].start),
          notes,
        );
        expect(splitWord, 'ἀπενή[νο]χ-\n3 ές', reason: label);
        final dottedWord = formatLeidenToken(
          p,
          0,
          unclear[2].start,
          p.layer('text')!.value(unclear[2].start),
          notes,
        );
        expect(dottedWord, 'πέμψ\u0323ις', reason: label);
        final abbrevWord = formatLeidenToken(
          p,
          0,
          supplied[2].start,
          p.layer('text')!.value(supplied[2].start),
          notes,
        );
        expect(abbrevWord, 'ἔρρω(σο)', reason: label);
        expect(formatLeidenGap(gaps[0].data), '[...]', reason: label);
        expect(formatLeidenGap(gaps[1].data), '[…]', reason: label);
      }

      verifyPack(first, label: 'initial importEpidoc');

      // Export to TEI XML and verify well-formed EpiDoc markup.
      final exported1 = utf8.decode(exportText(first, 'tei'));
      XmlDocument.parse(exported1);
      expect(exported1, contains('<div type="edition" xml:lang="grc">'));
      expect(exported1, contains('<lb n="1"/>'));
      expect(exported1, contains('<lb n="3" break="no"/>'));
      expect(exported1, contains('<gap reason="lost" quantity="3" unit="character"/>'));
      expect(exported1, contains('<gap reason="illegible" extent="unknown" unit="character"/>'));
      expect(
        exported1,
        contains('ἀπενή<supplied reason="lost">νο</supplied>χ<lb n="3" break="no"/>ές'),
      );
      expect(exported1, contains('<supplied reason="lost">πέμψαι</supplied>'));
      expect(exported1, contains('<choice><orig>ἐποίησες</orig><reg>ἐποίησας</reg></choice>'));
      expect(
        exported1,
        contains('<choice><orig>πέμ<unclear>ψ</unclear>ις</orig><reg>πέμψῃς</reg></choice>'),
      );
      expect(exported1, contains('ἔρρω<ex>σο</ex>'));

      // Round-trip back through both importTei(..., lines: true) and importEpidoc.
      final viaTei = Pack.open(importTei(exported1, info, lines: true).pack.build());
      verifyPack(viaTei, label: 're-imported via importTei');

      final viaEpidoc = Pack.open(
        importEpidoc([(ref: '', source: exported1, heading: '')], info).pack.build(),
      );
      verifyPack(viaEpidoc, label: 're-imported via importEpidoc');

      // Second export is byte-for-byte stable.
      final exported2 = utf8.decode(exportText(viaTei, 'tei'));
      expect(exported2, exported1);

      // Exporting with edition: true emits the normalised reading cleanly.
      final exportedNorm = utf8.decode(exportText(first, 'tei', edition: true));
      XmlDocument.parse(exportedNorm);
      expect(exportedNorm, contains('ἐποίησας'));
      expect(exportedNorm, contains('πέμψῃς'));
      expect(exportedNorm, isNot(contains('<choice>')));
    },
  );
}
