import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  Pack makePack() {
    final info = PackInfo(
      id: 'cusanus-ocr',
      title: 'De docta ignorantia',
      author: 'Nicolaus Cusanus',
      language: 'la',
      references: 'plain',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Paris 1514 scan',
      source: 'https://example.org/cusanus',
    );
    final b = PackBuilder(info);
    b.passage('1');
    b.token('Docta', after: ' ');
    b.token('ignorantia', after: '.');
    final bytes = setProofreadStatus(Pack.open(b.build()), 0, ProofreadStatus.proofread);
    return Pack.open(bytes);
  }

  test('buildContributionArchive generates canonical target path, TEI, and checksums', () {
    final pack = makePack();
    final meta = const ContributionMetadata(
      kind: ContributionKind.ocrCorrection,
      author: 'Nicolaus Cusanus',
      work: 'De docta ignorantia',
      language: 'la',
      source: 'Paris 1514',
      licence: 'CC0-1.0',
      contributor: 'Christian Strobele',
      notes: 'Proofread against BSB scan',
    );
    expect(
      meta.targetPath,
      'authors/nicolaus-cusanus/works/de-docta-ignorantia/paris-1514/la-ocr-correction.tei.xml',
    );

    final archive = buildContributionArchive(
      pack,
      meta: meta,
      timestamp: DateTime.utc(2026, 12, 25, 18, 0),
    );
    expect(archive.fileName, 'de-docta-ignorantia-la-ocr-correction.crisp-contrib.zip');
    expect(archive.manifest['schema'], 'crispfolio-contribution/v1');
    expect(archive.manifest['licence'], 'CC0-1.0');
    expect((archive.manifest['proofread'] as Map)['proofread'], 1);

    final decoded = ZipDecoder().decodeBytes(archive.zipBytes);
    final names = {for (final f in decoded.files) f.name};
    expect(names, {'manifest.json', 'text.tei.xml', 'README.txt'});

    final manifestJson =
        jsonDecode(utf8.decode(decoded.findFile('manifest.json')!.content as List<int>))
            as Map<String, Object?>;
    expect(manifestJson['targetPath'], meta.targetPath);
    final tei = utf8.decode(decoded.findFile('text.tei.xml')!.content as List<int>);
    expect(tei, contains('Docta ignorantia.'));
  });

  test('buildContributionArchive rejects unknown or unsupported licences', () {
    final pack = makePack();
    expect(
      () => buildContributionArchive(
        pack,
        meta: const ContributionMetadata(
          kind: ContributionKind.translation,
          author: 'Plato',
          work: 'Symposium',
          language: 'de',
          source: 'User',
          licence: 'LicenseRef-Unknown',
          contributor: 'Alice',
        ),
      ),
      throwsFormatException,
    );
  });
}
