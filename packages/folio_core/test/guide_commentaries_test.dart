@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _makeHebrewPack(String id, String title, Map<String, String> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: 'he',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test fixture',
      source: 'test://fixture',
    ),
  );
  for (final e in passages.entries) {
    b.passage(e.key);
    final words = e.value.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  return Pack.open(b.build());
}

void main() {
  test('SCH-01: embedded Guide chapter index matches docs/guide-chapters.json exactly', () {
    final jsonFile = File('docs/guide-chapters.json').existsSync()
        ? File('docs/guide-chapters.json')
        : File('../../docs/guide-chapters.json');
    expect(jsonFile.existsSync(), isTrue);
    final raw = jsonDecode(jsonFile.readAsStringSync()) as Map<String, Object?>;
    final jsonChapters = raw['chapters'] as List<Object?>;
    final jsonSources = raw['sources'] as Map<String, Object?>;

    final idx = GuideChapterIndex.canonical;
    expect(idx.basis, raw['basis']);
    expect(idx.chapters.length, 178);
    expect(idx.chapters.length, jsonChapters.length);
    expect(idx.editions.length, 6);

    for (final ed in idx.editions) {
      final src = jsonSources[ed.key] as Map<String, Object?>;
      expect(ed.packId, src['id']);
      expect(ed.revision, src['revision']);
      expect(ed.path, src['path']);
      expect(ed.sha256, src['sha256']);
      expect(ed.partSlots, src['slots']);
      expect(ed.partPopulated, src['populated']);
    }

    final report = idx.coverageReport();
    expect(report.totalChapters, 178);
    expect(report.totalCandidateLinks, 726);
    expect(report.totalGaps, 178 * 5 - 726);
    expect(report.reviewedLinks, 0);
    expect(report.unreviewedLinks, 726);
  });

  test('SCH-01: bidirectional resolution shows explicit gaps and unreviewed labels', () {
    final idx = GuideChapterIndex.canonical;

    // Forward: Guide Part 2.1.1 has 4 commentaries and an Abarbanel gap.
    final fwd = idx.resolve('Part 2.1.1', from: 'guide')!;
    expect(fwd.part, 2);
    expect(fwd.chapter, 1);
    expect(fwd.guideRef, 'Part 2.1.1');
    expect(fwd.sourceHasGap, isFalse);
    expect(fwd.populatedCount, 4);
    expect(fwd.gapCount, 1);
    expect(fwd.unreviewedCount, 4);
    expect(fwd.reviewedCount, 0);
    final abarbanelGap = fwd.links.firstWhere((l) => l.targetKey == 'abarbanel');
    expect(abarbanelGap.isGap, isTrue);
    expect(abarbanelGap.targetRef, isNull);
    expect(abarbanelGap.gapNotice, contains('Part II begins at ch. 19'));
    expect(abarbanelGap.reviewLabel, contains('gap'));

    // Forward: Guide Part 2.19.1 is Abarbanel's first Part II commentary chapter.
    final ch19 = idx.resolve('II.19', from: 'guide')!;
    expect(ch19.guideRef, 'Part 2.19.1');
    final ab19 = ch19.links.firstWhere((l) => l.targetKey == 'abarbanel');
    expect(ab19.isGap, isFalse);
    expect(ab19.targetRef, 'Part 2.19.1');
    expect(ab19.reviewStatus, GuideLinkReviewStatus.unreviewedCandidate);
    expect(ab19.reviewLabel, 'Unreviewed positional candidate');

    // Reverse: Commentary -> Guide + 4 siblings (using full pack ID & flexible ref).
    final rev = idx.resolve('2:19', from: 'hq-hebrew.abarbanel-on-guide-for-the-perplexed')!;
    expect(rev.fromEdition.key, 'abarbanel');
    expect(rev.sourceHasGap, isFalse);
    expect(rev.sourceRef, 'Part 2.19.1');
    expect(rev.links.first.targetKey, 'guide');
    expect(rev.links.first.direction, 'commentary_to_guide');
    expect(rev.links.first.targetRef, 'Part 2.19.1');
    expect(rev.links.skip(1).every((l) => l.direction == 'commentary_to_sibling'), isTrue);

    // Reverse on a commentary gap (Crescas has no Part 1.4.1).
    final revGap = idx.resolve('1.4', from: 'crescas')!;
    expect(revGap.sourceHasGap, isTrue);
    expect(revGap.sourceRef, isNull);
    expect(revGap.sourceGapNotice, contains('Sefaria export'));
    expect(revGap.links.first.targetKey, 'guide');
    expect(revGap.links.first.targetRef, 'Part 1.4.1');
  });

  test(
    'SCH-01: human review overlay & live pack attestation never auto-promote unreviewed links',
    () {
      final idx = GuideChapterIndex.canonical;
      final reviews = parseGuideLinkReviews('''
guide_ref\tcommentary\tstatus\treviewed_ref\treviewer\tnote
Part 1.1.1\tefodi\tverified\tPart 1.1.1\tR1\tIncipit matches צלם ודמות
Part 1.1.1\tnarboni\tdisputed\tPart 1.1.2\tR1\tIntroductory paragraph precedes lemma
''');
      expect(reviews.length, 2);

      final guidePack = _makeHebrewPack('sefaria-classics.guide-for-the-perplexed', 'Guide', {
        'Part 1.1.1': 'צלם ודמות חשבו בני אדם כי צלם בלשון העברי יורה על תמונת הדבר',
      });
      final efodiPack = _makeHebrewPack('hq-hebrew.efodi-on-guide-for-the-perplexed', 'Efodi', {
        'Part 1.1.1': 'אמר האפודי צלם ודמות יורה על הצורה המינית ולא על תמונת הדבר',
      });
      final shemTovPack = _makeHebrewPack(
        'hq-hebrew.shem-tov-on-guide-for-the-perplexed',
        'Shem Tov',
        {'Part 1.1.1': 'צלם ודמות חשבו בני אדם להורות על תמונת הגוף'},
      );

      final res = idx.resolve(
        'Part 1.1.1',
        from: 'guide',
        reviews: reviews,
        installedPacks: {
          guidePack.info.id: guidePack,
          efodiPack.info.id: efodiPack,
          shemTovPack.info.id: shemTovPack,
        },
      )!;

      final efodi = res.links.firstWhere((l) => l.targetKey == 'efodi');
      expect(efodi.reviewStatus, GuideLinkReviewStatus.verified);
      expect(efodi.reviewer, 'R1');
      expect(efodi.packInstalled, isTrue);
      expect(efodi.targetIncipit, contains('צלם ודמות'));
      expect(efodi.lexicalOverlapTokens, contains('צלם'));
      expect(efodi.lexicalOverlapRatio, greaterThan(0.0));

      // Shem Tov has strong live Hebrew overlap, yet stays unreviewedCandidate!
      final shemTov = res.links.firstWhere((l) => l.targetKey == 'shem-tov');
      expect(shemTov.packInstalled, isTrue);
      expect(shemTov.lexicalOverlapTokens, contains('צלם'));
      expect(shemTov.reviewStatus, GuideLinkReviewStatus.unreviewedCandidate);
      expect(shemTov.reviewLabel, 'Unreviewed positional candidate');

      final narboni = res.links.firstWhere((l) => l.targetKey == 'narboni');
      expect(narboni.reviewStatus, GuideLinkReviewStatus.disputed);
      expect(narboni.reviewedRef, 'Part 1.1.2');

      // Exports include status & gap metadata cleanly.
      final tsv = res.toTsv();
      expect(tsv, contains('unreviewed_candidate'));
      expect(tsv, contains('verified'));
      final md = res.toMarkdown();
      expect(md, contains('Evidence notice'));
      expect(md, contains('Unreviewed positional candidate'));
    },
  );

  test('SCH-01: part-filtered and gapsOnly coverage report & TSV/Markdown exports', () {
    final idx = GuideChapterIndex.canonical;
    final p3Gaps = idx.coverageReport(part: 3, gapsOnly: true);
    expect(p3Gaps.totalChapters, 54);
    expect(p3Gaps.rows.every((r) => r.part == 3 && r.hasGaps), isTrue);
    // In Part 3, Abarbanel only populates chapter 1, so 53 chapters have gaps.
    expect(p3Gaps.rows.length, 53);
    final tsv = p3Gaps.toTsv();
    expect(tsv, contains('(gap)'));
    expect(tsv, contains('unreviewed_positional_candidate'));
    final md = p3Gaps.toMarkdown();
    expect(md, contains('Chapters with Export Gaps'));
    expect(md, contains('abarbanel'));
  });
}
