import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

const _canvas = 'https://library.example/iiif/canvas/15';
const _image = 'https://library.example/iiif/image/15/full/max/0/default.jpg';
const _xml = '''<alto><Layout><Page PHYSICAL_IMG_NR="15" WIDTH="1000" HEIGHT="1200">
  <PrintSpace><TextBlock ID="body">
    <TextLine ID="l1" HPOS="1" VPOS="7" WIDTH="60" HEIGHT="10"><String CONTENT="ergo"/></TextLine>
    <TextLine ID="l2" HPOS="1" VPOS="17" WIDTH="60" HEIGHT="10"><String CONTENT="scias"/></TextLine>
  </TextBlock></PrintSpace>
</Page></Layout></alto>''';

String _sha(String value) => sha256.convert(utf8.encode(value)).toString();

void main() {
  final info = PackInfo(
    id: 'dux-test-copy',
    title: 'Dux neutrorum',
    author: 'Moses Maimonides',
    edition: 'Test specimen',
    language: 'la',
    licence: Licence.parse('LicenseRef-Unknown'),
    attribution: 'Holding library',
    source: 'https://library.example/copy',
  );
  final plan = {
    'schema': witnessOcrSchema,
    'witness': info.toJson(),
    'work': 'work:maimonides/guide-for-the-perplexed',
    'expression': 'medieval-latin',
    'shelfmark': 'Test MS 1',
    'coverage': 'Printed VIIIr',
    'manifest': {
      'url': 'https://library.example/manifest',
      'sha256': _sha('manifest'),
      'rights': 'https://rightsstatements.org/vocab/NoC-NC/1.0/',
    },
    'recipe': {
      'id': 'mdz-dux-print',
      'layout': 'MDZ hOCR',
      'recognizer': {'name': 'small.safetensors', 'sha256': _sha('model')},
    },
    'pages': [
      {
        'id': 'canvas-00015',
        'scan': 15,
        'reference': '15',
        'printed_folio': 'VIIIr',
        'canvas': _canvas,
        'image': _image,
      },
    ],
  };
  final sealed = {
    ...plan,
    'result': {
      'plan_sha256': _sha(jsonEncode(plan)),
      'artifacts': [
        {
          'format': 'alto',
          'pages': ['canvas-00015'],
          'xml': _xml,
          'sha256': _sha(_xml),
        },
      ],
    },
  };

  test('sealed OCR imports offline and preserves canvas, scan and printed folio through TEI', () {
    final job = WitnessOcrJob.parse(jsonEncode(sealed));
    expect(job.completes(jsonEncode(plan)), isTrue);
    expect(job.completes(jsonEncode({...plan, 'coverage': 'Different coverage'})), isFalse);
    final file = (name: 'sample$witnessOcrSuffix', bytes: utf8.encode(jsonEncode(sealed)));
    final added = CorpusImport(MemoryLibrary([])).add(file);
    expect(added.problem, isNull);
    final pack = Pack.open(added.packs.single);
    expect(pack.info.id, info.id);
    expect([for (var p = 0; p < pack.passageCount; p++) pack.refs[p]], ['15.1', '15.2']);
    final citation = EditionCitation.passages(pack, 1, 1);
    expect(citation.pageEvidence.labels, ['VIIIr']);
    final tei = utf8.decode(exportText(pack, 'tei-ms'));
    final restored = Pack.open(importTei(tei, info).pack.build());
    final page = restored.annotations.singleWhere((a) => a.type == 'page');
    expect(page.data, containsPair('canvas', _canvas));
    expect(page.data, containsPair('image', _image));
    expect(page.data, containsPair('scan', '15'));
    expect(page.data, containsPair('printed_folio', 'VIIIr'));
  });

  test('a repaired PAGE artifact records its physical scan for review', () {
    const pageXml =
        '<PcGts><Page imageWidth="100" imageHeight="200">'
        '<TextRegion id="r"><TextLine id="l">'
        '<Coords points="1,1 70,1 70,20 1,20"/>'
        '<TextEquiv><Unicode>scias</Unicode></TextEquiv>'
        '</TextLine></TextRegion></Page></PcGts>';
    final job = WitnessOcrJob.parse(
      jsonEncode({
        ...plan,
        'result': {
          'plan_sha256': _sha(jsonEncode(plan)),
          'artifacts': [
            {
              'format': 'page',
              'pages': ['canvas-00015'],
              'xml': pageXml,
              'sha256': _sha(pageXml),
              'layout_repair': true,
            },
          ],
        },
      }),
    );
    final pack = Pack.open(job.toPack().pack.build());
    final page = pack.annotations.singleWhere((a) => a.type == 'page');
    expect(page.data, containsPair('layout_repair', 'kraken-line-envelopes'));
    expect(pack.info.notes, contains('Review automatic line-envelope repair on scans 15.'));
  });

  test('a plan and an artifact with a mismatched checksum cannot produce a pack', () {
    expect(() => WitnessOcrJob.parse(jsonEncode(plan)).toPack(), throwsFormatException);
    final job = WitnessOcrJob.parse(
      jsonEncode({
        ...sealed,
        'result': {
          'plan_sha256': _sha(jsonEncode(plan)),
          'artifacts': [
            {
              'format': 'alto',
              'pages': ['canvas-00015'],
              'xml': _xml,
              'sha256': _sha('other'),
            },
          ],
        },
      }),
    );
    expect(job.toPack, throwsFormatException);
  });
}
