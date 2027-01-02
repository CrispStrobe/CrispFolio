import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _makePack(String id, String title, String language, Map<String, String> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: language,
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
  test(
    'CommentaryMapDocument supports arbitrary traditions (Aristotle/Averroes/Proclus/Avicenna)',
    () {
      // Declarative v1 map for Avicenna's Isharat + Razi & Tusi (Arabic) with supercommentary role.
      final doc = parseCommentaryMapJson(
        jsonEncode({
          'version': 1,
          'id': 'avicenna-isharat-commentaries',
          'title': 'Avicenna — al-Ishārāt wa-l-tanbīhāt & Commentaries',
          'base_key': 'avicenna',
          'base_work_id': 'work:ibn-sina/al-isharat-wa-l-tanbihat',
          'basis': 'Positional namat/fasl candidate map.',
          'licence': 'CC0-1.0',
          'editions': [
            {
              'key': 'avicenna',
              'pack_id': 'ar.ibn-sina.isharat',
              'author': 'Ibn Sīnā',
              'title': 'al-Ishārāt wa-l-tanbīhāt',
              'language': 'ar',
              'canonical_work_id': 'work:ibn-sina/al-isharat-wa-l-tanbihat',
              'role': 'base',
              'aliases': ['sina', 'ibn-sina'],
            },
            {
              'key': 'razi',
              'pack_id': 'ar.razi.sharh-isharat',
              'author': 'Fakhr al-Dīn al-Rāzī',
              'title': 'Sharḥ al-Ishārāt',
              'language': 'ar',
              'role': 'commentary',
              'aliases': ['fakhr-al-din'],
            },
            {
              'key': 'tusi',
              'pack_id': 'ar.tusi.hall-mushkilat',
              'author': 'Naṣīr al-Dīn al-Ṭūsī',
              'title': 'Ḥall mushkilāt al-Ishārāt',
              'language': 'ar',
              'role': 'supercommentary',
              'aliases': ['nasir-al-din'],
            },
          ],
          'units': [
            {
              'id': 'Namat 4.1',
              'group': 'Namat 4',
              'number': 1,
              'label': 'Namat 4.1',
              'aliases': ['IV.1'],
              'refs': {'avicenna': 'Namat 4.1', 'razi': 'Namat 4.1', 'tusi': 'Namat 4.1'},
            },
            {
              'id': 'Namat 4.2',
              'group': 'Namat 4',
              'number': 2,
              'label': 'Namat 4.2',
              'refs': {'avicenna': 'Namat 4.2', 'tusi': 'Namat 4.2'},
              'notes': {'razi': 'Omitted in this partial export of Rāzī.'},
            },
          ],
        }),
      );

      expect(doc.id, 'avicenna-isharat-commentaries');
      expect(doc.matchesWork(workId: 'work:ibn-sina/al-isharat-wa-l-tanbihat'), isTrue);
      expect(doc.matchesWork(packId: 'ar.tusi.hall-mushkilat'), isTrue);
      expect(doc.editionKeyForWork(packId: 'ar.tusi.hall-mushkilat'), 'tusi');

      // Script-agnostic live Arabic attestation without auto-promoting unreviewed status.
      final basePack = _makePack('ar.ibn-sina.isharat', 'Isharat', 'ar', {
        'Namat 4.1': 'في الوجود وعلله الموجود الواجب الوجود بذاته',
      });
      final tusiPack = _makePack('ar.tusi.hall-mushkilat', 'Tusi', 'ar', {
        'Namat 4.1': 'قال الشيخ في الوجود وعلله الواجب بذاته',
      });

      final fwd = doc.resolve(
        'IV.1',
        from: 'sina',
        installedPacks: {basePack.info.id: basePack, tusiPack.info.id: tusiPack},
      )!;
      expect(fwd.populatedCount, 2);
      expect(fwd.gapCount, 0);
      expect(fwd.unreviewedCount, 2);
      final tusiLink = fwd.links.firstWhere((l) => l.targetKey == 'tusi');
      expect(tusiLink.targetRole, CommentaryEditionRole.supercommentary);
      expect(tusiLink.packInstalled, isTrue);
      expect(tusiLink.lexicalOverlapTokens, contains('وجود'));
      expect(tusiLink.reviewStatus, CommentaryLinkReviewStatus.unreviewedCandidate);

      // Reverse lookup from Razi on a unit where Razi has an export gap.
      final revGap = doc.resolve('Namat 4.2', from: 'razi')!;
      expect(revGap.sourceHasGap, isTrue);
      expect(revGap.sourceGapNotice, contains('pinned export'));
      expect(revGap.links.first.targetKey, 'avicenna');
      expect(revGap.links.first.direction, 'commentary_to_base');
      expect(revGap.links[1].direction, 'edition_to_sibling');

      // Round-trip JSON serialization preserves all structure.
      final roundTrip = parseCommentaryMapJson(doc.encodeJson());
      expect(roundTrip.id, doc.id);
      expect(roundTrip.editions.length, 3);
      expect(roundTrip.units.length, 2);
    },
  );

  test('CommentaryMapDocument transparently parses compact chapter-index JSON (legacy format)', () {
    final compact = parseCommentaryMapJson(
      jsonEncode({
        'basis': 'Positional chapter candidates.',
        'sources': {
          'guide': {
            'id': 'sefaria-classics.guide-for-the-perplexed',
            'revision': 'rev1',
            'path': 'guide.json',
            'sha256': 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            'slots': [2],
            'populated': [2],
          },
          'efodi': {
            'id': 'hq-hebrew.efodi-on-guide-for-the-perplexed',
            'revision': 'rev2',
            'path': 'efodi.json',
            'sha256': 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
            'slots': [2],
            'populated': [2],
          },
          'abarbanel': {
            'id': 'hq-hebrew.abarbanel-on-guide-for-the-perplexed',
            'revision': 'rev2',
            'path': 'abarbanel.json',
            'sha256': 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
            'slots': [2],
            'populated': [1],
          },
        },
        'chapters': [
          {'guide': 'Part 2.1.1', 'efodi': 'Part 2.1.1'},
          {'guide': 'Part 2.2.1', 'efodi': 'Part 2.2.1', 'abarbanel': 'Part 2.2.1'},
        ],
      }),
    );

    expect(compact.baseKey, 'guide');
    expect(compact.editions.length, 3);
    expect(compact.units.length, 2);

    final res = compact.resolve('II.1', from: 'guide')!;
    expect(res.populatedCount, 1);
    expect(res.gapCount, 1);
    expect(res.links.firstWhere((l) => l.targetKey == 'abarbanel').isGap, isTrue);

    final reviews = parseCommentaryLinkReviews('''
unit_id\tedition_key\tstatus\treviewed_ref\treviewer\tnote
Part 2.2.1\tabarbanel\tverified\tPart 2.2.1\tR1\tChecked opening lemma
''');
    final reviewed = compact.resolve('Part 2.2.1', from: 'abarbanel', reviews: reviews)!;
    expect(reviewed.reviewedCount, 1);
    expect(reviewed.toMarkdown(), contains('Human-reviewed (verified)'));
    expect(reviewed.toTsv(), contains('commentary_to_base'));

    final cov = compact.coverageReport(group: '2', gapsOnly: true, reviews: reviews);
    expect(cov.totalUnits, 2);
    expect(cov.units.length, 1);
    expect(cov.totalCandidateLinks, 3);
    expect(cov.totalGaps, 1);
    expect(cov.reviewedLinks, 1);
    expect(cov.toTsv(), contains('(gap)'));
    expect(cov.toMarkdown(), contains('Units with Export Gaps'));
  });
}
