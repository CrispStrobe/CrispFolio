import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _earlyPrintPack() {
  final info = PackInfo(
    id: 'early-print-demo',
    title: 'Commentarius in Metaphysicam (Venice 1495)',
    language: 'la',
    references: 'plain',
    edition: 'Venice 1495 (GW M12345)',
    attribution: 'Venice 1495 incunable transcription',
    source: 'https://example.org/venice1495',
    licence: Licence.parse('CC0-1.0'),
  );
  final builder = PackBuilder(info);
  // Page 1 (fol. 12r): two lines with ALTO bounding boxes and medieval abbreviations.
  builder
    ..passage('12r.1')
    ..token('In')
    ..token('pͥn')
    ..token('erat')
    ..token('uerbū', after: '')
    ..passage('12r.2')
    ..token('et')
    ..token('dꝫ')
    ..token('intelligi', after: '')
    // Page 2 (fol. 12v): one line with polygon-only geometry and TEI <expan>.
    ..passage('12v.1')
    ..token('qd̓')
    ..token('patet', after: '');

  // Editorial layer for token 3 (`uerbū` -> `uerbum`) and token 7 (`qd̓` -> `quod`).
  builder.layer(editionLayer, [
    'In',
    'pͥn',
    'erat',
    'uerbum',
    'et',
    'dꝫ',
    'intelligi',
    'quod',
    'patet',
  ]);

  builder.annotations.addAll([
    Annotation('page', 0, 7, const {
      'n': '12r',
      'scan': '27',
      'printed_folio': 'XIIr',
      'canvas': 'https://example.org/iiif/canvas/27',
      'image': 'venice1495_012r.jpg',
      'width': '1200',
      'height': '1800',
    }),
    Annotation('line', 0, 4, const {'region': 'MainZone_1', 'bbox': '100,120,800,60'}),
    Annotation('line', 4, 7, const {'region': 'MainZone_1', 'bbox': '100,200,800,60'}),
    Annotation('page', 7, 9, const {
      'n': '12v',
      'scan': '28',
      'image': 'venice1495_012v.jpg',
      'width': '1200',
      'height': '1800',
    }),
    Annotation('line', 7, 9, const {
      'region': 'MainZone_2',
      'polygon': '120,140 720,140 720,210 120,210',
    }),
    Annotation('alternative', 7, 8, const {
      'kind': 'expansion',
      'text': 'quod',
      'status': 'reviewed',
      'source': 'Venice 1495 editorial table',
    }),
  ]);

  return Pack.open(builder.build());
}

void main() {
  test('physical page filters use scan and printed folio evidence', () {
    final pack = _earlyPrintPack();
    final found = synchronizeDiplomaticPages(pack, folio: 'xiir', scanNumber: 27).single;
    expect(found.folio, '12r');
    expect(found.toJson(), containsPair('printedFolio', 'XIIr'));
    expect(found.toJson(), containsPair('scanNumber', 27));
    expect(found.toJson(), containsPair('canvas', 'https://example.org/iiif/canvas/27'));
    expect(synchronizeDiplomaticPages(pack, folio: 'XIIr', scanNumber: 28), isEmpty);
    expect(synchronizeDiplomaticPages(pack, folio: '12v').single.scanNumber, 28);
  });

  test('SCH-07: synchronizes diplomatic and normalized offsets reversibly across ALTO pages', () {
    final pack = _earlyPrintPack();
    final reviewedRules = parseAbbreviationTable('''
pattern\texpansion\tkind\tnote
pͥn\tprincipio\ttoken\tmedieval raised-i contraction
dꝫ\tdebet\ttoken\tenclitic -et glyph
''');

    final pages = synchronizeDiplomaticPages(
      pack,
      reviewedRules: reviewedRules,
      expansionSource: 'CrispFolio Venice 1495 reviewed table',
    );
    expect(pages, hasLength(2));

    final p1 = pages[0];
    expect(p1.folio, '12r');
    expect(p1.image, 'venice1495_012r.jpg');
    expect(p1.width, 1200);
    expect(p1.height, 1800);
    expect(p1.diplomaticText, 'In pͥn erat uerbū\net dꝫ intelligi');
    expect(p1.normalizedText, 'In principio erat uerbum\net debet intelligi');
    expect(p1.expandedCount, 3);
    expect(p1.reviewedExpansionCount, 2);

    // Exact UTF-16 slice alignment for every token in both views.
    for (final t in p1.tokens) {
      expect(p1.diplomaticText.substring(t.diplomaticStart, t.diplomaticEnd), t.diplomatic);
      expect(p1.normalizedText.substring(t.normalizedStart, t.normalizedEnd), t.normalized);
    }

    // Provenance distinguishes reviewed rules from edition-layer expansions.
    final pinTok = p1.tokens[1];
    expect(pinTok.diplomatic, 'pͥn');
    expect(pinTok.normalized, 'principio');
    expect(pinTok.provenance, ExpansionProvenance.reviewed);
    expect(pinTok.expansionSource, 'CrispFolio Venice 1495 reviewed table');
    expect(pinTok.expansionReason, contains('raised-i contraction'));
    expect(pinTok.altoRegionId, 'MainZone_1');
    expect(pinTok.scanRegion, (x: 100.0, y: 120.0, width: 800.0, height: 60.0));

    final verbumTok = p1.tokens[3];
    expect(verbumTok.diplomatic, 'uerbū');
    expect(verbumTok.normalized, 'uerbum');
    expect(verbumTok.provenance, ExpansionProvenance.editorial);

    // Reversible offset lookup: diplomatic -> normalized -> diplomatic.
    final dipStart = p1.diplomaticText.indexOf('pͥn');
    final dipEnd = dipStart + 'pͥn'.length;
    final normRange = p1.mapDiplomaticRangeToNormalized(dipStart, dipEnd)!;
    expect(p1.normalizedText.substring(normRange.start, normRange.end), 'principio');

    final backToDip = p1.mapNormalizedRangeToDiplomatic(normRange.start, normRange.end)!;
    expect(p1.diplomaticText.substring(backToDip.start, backToDip.end), 'pͥn');
    expect(p1.diplomaticOffsetToToken(dipStart)?.normalized, 'principio');
    expect(p1.normalizedOffsetToToken(normRange.start)?.diplomatic, 'pͥn');

    // Multi-line range computes the exact union ALTO bounding box.
    final multiDipStart = p1.diplomaticText.indexOf('uerbū');
    final multiDipEnd = p1.diplomaticText.indexOf('dꝫ') + 'dꝫ'.length;
    final unionBox = p1.scanRegionForDiplomatic(multiDipStart, multiDipEnd);
    expect(unionBox, (x: 100.0, y: 120.0, width: 800.0, height: 140.0));

    // Scan point hit-testing maps pixel coordinates back to diplomatic & normalized tokens.
    final hitLine2 = p1.tokensAtScanPoint(250, 230);
    expect(hitLine2.map((t) => t.normalized), ['et', 'debet', 'intelligi']);
    expect(p1.tokensAtScanPoint(950, 500), isEmpty);

    // Page 2 polygon geometry & reviewed TEI <expan> provenance.
    final p2 = pages[1];
    expect(p2.folio, '12v');
    expect(p2.diplomaticText, 'qd̓ patet');
    expect(p2.normalizedText, 'quod patet');
    expect(p2.tokens.first.provenance, ExpansionProvenance.reviewed);
    expect(p2.tokens.first.expansionSource, 'Venice 1495 editorial table');
    expect(p2.tokens.first.scanRegion, (x: 120.0, y: 140.0, width: 600.0, height: 70.0));

    // JSON export stays structured and complete.
    final json = p1.toJson();
    expect(json['folio'], '12r');
    expect(json['expandedCount'], 3);
    expect((json['tokens'] as List).length, 7);
  });

  test(
    'SCH-07: reviewedMedievalExpansionRules expand scholastic contractions and summarizeDiplomaticSync verifies offsets',
    () {
      final b = PackBuilder(
        PackInfo(
          id: 'incun-1485',
          title: 'Quaestiones',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      b
        ..passage('1')
        ..token('ſcientia', after: ' ')
        ..token('ē', after: ' ')
        ..token('ꝑfectio', after: ' ')
        ..token('ꝙ', after: ' ')
        ..token('dñs', after: ' ')
        ..token('verū', after: '.');
      b.annotations.addAll([
        Annotation('page', 0, 6, const {'n': '1r', 'image': '1r.png'}),
        Annotation('line', 0, 6, const {'bbox': '50,80,700,40', 'region': 'TextLine_1'}),
      ]);
      final pack = Pack.open(b.build());

      final pages = synchronizeDiplomaticPages(
        pack,
        reviewedRules: reviewedMedievalExpansionRules(),
        expansionSource: 'CrispFolio reviewed medieval Latin register',
      );
      expect(pages, hasLength(1));
      final page = pages.single;
      expect(page.diplomaticText, 'ſcientia ē ꝑfectio ꝙ dñs verū.');
      expect(page.normalizedText, 'scientia est perfectio quod dominus verum.');
      expect(verifyDiplomaticOffsets(page), isEmpty);

      final summary = summarizeDiplomaticSync(pages);
      expect(summary.pageCount, 1);
      expect(summary.tokenCount, 6);
      expect(summary.expandedCount, 6);
      expect(summary.offsetsVerified, isTrue);
      expect(summary.scanGeometryCoverage, 1.0);
      expect(summary.countsByProvenance[ExpansionProvenance.reviewed], 6);

      final tsv = exportDiplomaticSyncTsv(pages);
      expect(
        tsv,
        startsWith(
          'edition_id\tfolio\tscan_number\tfirst_passage\tlast_passage\ttoken_count\t'
          'expanded_count\treviewed_expansion_count\toffsets_verified\tdiplomatic_text\t'
          'normalized_text\n',
        ),
      );
      expect(
        tsv,
        contains(
          '\tyes\tſcientia ē ꝑfectio ꝙ dñs verū.\tscientia est perfectio quod dominus verum.',
        ),
      );

      final md = exportDiplomaticSyncMarkdown(pages);
      expect(md, contains('# Diplomatic / Normalized Synchronization Report'));
      expect(md, contains('| Folio / Scan | Expanded | Verified | Diplomatic | Normalized |'));
      expect(md, contains('scientia est perfectio quod dominus verum.'));
    },
  );

  test(
    'SCH-07: expands early-print German superscript-e umlauts and extended Cappelli contractions with verified offsets',
    () {
      final deBuilder = PackBuilder(
        PackInfo(
          id: 'fraktur-1580',
          title: 'Tractat (1580)',
          language: 'de',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      deBuilder
        ..passage('1')
        ..token('koͤnnen', after: ' ')
        ..token('uͤber', after: ' ')
        ..token('waͤre', after: ' ')
        ..token('ﬆehen', after: '.');
      deBuilder.annotations.add(Annotation('page', 0, 4, const {'n': '1r', 'image': '1r.png'}));
      final dePages = synchronizeDiplomaticPages(
        Pack.open(deBuilder.build()),
        reviewedRules: reviewedEarlyPrintExpansionRules(),
        expansionSource: 'CrispFolio reviewed early-print register',
      );
      expect(dePages.single.normalizedText, 'können über wäre stehen.');
      expect(verifyDiplomaticOffsets(dePages.single), isEmpty);

      final laBuilder = PackBuilder(
        PackInfo(
          id: 'schol-1490',
          title: 'Quaestiones disputatae',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      laBuilder
        ..passage('1')
        ..token('ꝯclusio', after: ' ')
        ..token('ñ', after: ' ')
        ..token('ēē', after: ' ')
        ..token('eoꝝ', after: ' ')
        ..token('sʒ', after: ' ')
        ..token('g°', after: ' ')
        ..token('naturā', after: '.');
      laBuilder.annotations.add(Annotation('page', 0, 7, const {'n': '2r', 'image': '2r.png'}));
      final laPages = synchronizeDiplomaticPages(
        Pack.open(laBuilder.build()),
        reviewedRules: reviewedMedievalExpansionRules(),
        expansionSource: 'CrispFolio reviewed medieval Latin register',
      );
      expect(laPages.single.normalizedText, 'conclusio non esse eorum sed ergo naturam.');
      expect(verifyDiplomaticOffsets(laPages.single), isEmpty);
    },
  );
}
