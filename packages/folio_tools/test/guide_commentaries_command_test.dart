import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Command _cmd(String name) => commands.firstWhere((c) => c.name == name);

Pack _hebrewPack(String id, String title, Map<String, String> passages) {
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
  test(
    'SCH-01: folio guide-links resolves forward & reverse with gaps and review labels',
    () async {
      final cmd = _cmd('guide-links');
      expect(cmd.tool, 'guide_commentary_links');

      final guidePack = _hebrewPack(
        'sefaria-classics.guide-for-the-perplexed',
        'Guide for the Perplexed',
        {'Part 2.1.1': 'ההקדמות הצריכות לבאר מציאות האל ואחדותו'},
      );
      final efodiPack = _hebrewPack(
        'hq-hebrew.efodi-on-guide-for-the-perplexed',
        'Efodi on Guide',
        {'Part 2.1.1': 'אמר האפודי ההקדמות הצריכות לבאר מציאות האל'},
      );
      final lib = MemoryLibrary([guidePack, efodiPack]);

      // Forward resolution with explicit Abarbanel gap and live attestation.
      final fwd = await cmd.run(lib, {'ref': 'Part 2.1.1', 'from': 'guide', 'format': 'text'});
      final fwdText = cmd.show(fwd);
      expect(fwd['mode'], 'chapter');
      expect(fwd['populated_count'], 4);
      expect(fwd['gap_count'], 1);
      expect(fwd['unreviewed_count'], 4);
      expect(fwdText, contains('[GAP]'));
      expect(fwdText, contains('Unreviewed positional candidate'));
      expect(fwdText, contains('Heuristic Hebrew overlap'));

      // Reverse resolution from commentary -> Guide + 4 siblings with review overlay.
      final rev = await cmd.run(lib, {
        'ref': 'II.19',
        'from': 'abarbanel',
        'reviews': jsonEncode([
          {
            'guide_ref': 'Part 2.19.1',
            'commentary': 'abarbanel',
            'status': 'verified',
            'reviewer': 'ScholarA',
            'note': 'Confirmed Part II ch. 19 opening lemma',
          },
        ]),
        'format': 'markdown',
      });
      final revMd = cmd.show(rev);
      expect(rev['from_key'], 'abarbanel');
      expect(rev['reviewed_count'], 1);
      expect(revMd, contains('commentary_to_guide'));
      expect(revMd, contains('Human-reviewed (verified)'));
    },
  );

  test('SCH-01: folio guide-links coverage & gaps_only mode across formats', () async {
    final cmd = _cmd('guide-links');
    final lib = MemoryLibrary(const []);

    final cov = await cmd.run(lib, {'format': 'text'});
    expect(cov['mode'], 'coverage');
    expect(cov['total_chapters'], 178);
    expect(cov['total_candidate_links'], 726);
    expect(cov['total_gaps'], 164);
    expect(cmd.show(cov), contains('Candidate links: 726'));

    final tsvRes = await cmd.run(lib, {'part': 2, 'gaps_only': 'yes', 'format': 'tsv'});
    final tsv = cmd.show(tsvRes);
    expect(tsv, contains('guide\tefodi\tcrescas\tabarbanel\tshem-tov\tnarboni'));
    expect(tsv, contains('(gap)'));
    expect(tsv, contains('unreviewed_positional_candidate'));
  });
}
