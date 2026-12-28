import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

String get digest => List.filled(64, 'a').join();

PackInfo info(
  String licence, {
  String source = 'https://example.test/edition',
  String credit = 'Editor',
}) => PackInfo(
  id: 'test-edition',
  title: 'Test',
  language: 'en',
  licence: Licence.parse(licence),
  attribution: credit,
  source: source,
  references: 'bible',
);

Pack fixture([List<String> refs = const ['GEN.1.1', 'GEN.1.3', 'GEN.3.2', 'EXO.2.1', 'EXO.2.2']]) {
  final b = PackBuilder(info('CC0-1.0'));
  for (final (i, ref) in refs.indexed) {
    b.passage(ref);
    for (var n = 0; n <= i; n++) {
      b.token('word');
    }
  }
  return Pack.open(b.build());
}

void main() {
  test('plan preserves chapter groups, native order, explicit gaps and counts', () {
    final pack = fixture();
    final plan = ReadingPlan.forPack(pack, 2, digest);
    expect(plan.days.map((d) => (d.first, d.last, d.words)), [
      ('GEN.1.1', 'GEN.1.3', 3),
      ('GEN.3.2', 'EXO.2.2', 12),
    ]);
    expect(plan.days.fold(0, (n, d) => n + d.words), pack.tokenCount);
    expect(ReadingPlan.forPack(pack, 365, digest).days.length, 3);
    expect(() => ReadingPlan.forPack(pack, 0, digest), throwsArgumentError);
    expect(() => ReadingPlan.forPack(pack, 7, 'none'), throwsArgumentError);
  });

  test(
    'section position uses actual words, resets at the next chapter and estimates remaining time',
    () {
      final positions = ReadingSectionIndex(fixture());
      expect(positions.at(0).fraction, 0);
      expect(positions.at(1).fraction, closeTo(1 / 3, 0.0001));
      expect(positions.at(2).fraction, 0);
      expect(positions.at(4).sectionWords, 9);
      expect(positions.at(4).estimatedMinutesLeft, 1);
    },
  );

  test('single chapter and days longer than the available text', () {
    final plan = ReadingPlan.forPack(fixture(['GEN.1.1', 'GEN.1.3']), 30, digest);
    expect(plan.days.map((d) => d.first), ['GEN.1.1', 'GEN.1.3']);
    expect(plan.days.first.minutes(), 1);
    expect(() => plan.days.first.minutes(wordsPerMinute: 0), throwsArgumentError);
  });

  test('progress round trips, supports re-reading and rejects changed identity', () {
    final pack = fixture();
    final plan = ReadingPlan.forPack(pack, 3, digest);
    final original = ReadingProgress(plan, DateTime(2026, 3, 28)).mark(0).mark(0).mark(2);
    final restored = ReadingProgress.restore(plan, jsonDecode(jsonEncode(original.toJson())))!;
    expect(restored.completed, 2);
    expect(restored.next, 1);
    expect(restored.completions, {0: 2, 2: 1});
    expect(restored.scheduledDay(DateTime(2026, 3, 30)), 2);
    expect(restored.clear(0).next, 0);
    expect(
      ReadingProgress.restore(ReadingPlan.forPack(pack, 2, digest), original.toJson()),
      isNull,
    );
    expect(
      ReadingProgress.restore(
        ReadingPlan.forPack(pack, 3, List.filled(64, 'b').join()),
        original.toJson(),
      ),
      isNull,
    );
    expect(ReadingProgress.restore(plan, {'days': 3}), isNull);
    expect(() => restored.mark(3), throwsRangeError);
  });

  test('portable reading progress checks every endpoint and rejects partial corruption', () {
    final pack = fixture();
    final plan = ReadingPlan.forPack(pack, 2, digest);
    final original = ReadingProgress(plan, DateTime(2026, 12, 28)).mark(1).mark(1);
    final data = {'plan': plan.toJson(), 'progress': original.toJson()};
    ReadingProgress? load() =>
        ReadingProgress.fromExport(pack, digest, jsonDecode(jsonEncode(data)));
    expect(load()!.completions, {1: 2});
    expect(ReadingProgress.fromExport(pack, '0' * 64, data), isNull);
    final progress = data['progress']!;
    for (final invalid in [
      {'0': 1, '2': 1},
      {'00': 1},
      {'0': -1},
      {'0': '1'},
    ]) {
      progress['completed'] = invalid;
      expect(load(), isNull);
    }
    progress['completed'] = {'1': 2};
    progress['start'] = '2026-02-31T00:00:00.000Z';
    expect(load(), isNull);
    progress['start'] = original.start.toIso8601String();
    expect(load(), isNotNull);
    (data['plan']!['days'] as List).first['first'] = 'EXO.99.99';
    expect(load(), isNull);
  });

  test('rights keep corpus tier, conditions and AI separately', () {
    UsageStatus status(String licence, UsagePurpose purpose) =>
        UsageReport(info(licence)).decisions[purpose]!.status;
    expect(status('CC0-1.0', UsagePurpose.offline), UsageStatus.allowed);
    expect(status('CC-BY-4.0', UsagePurpose.redistribution), UsageStatus.conditional);
    expect(status('CC-BY-SA-4.0', UsagePurpose.redistribution), UsageStatus.conditional);
    expect(status('CC-BY-NC-4.0', UsagePurpose.commercial), UsageStatus.prohibited);
    expect(status('CC-BY-NC-4.0', UsagePurpose.offline), UsageStatus.conditional);
    expect(status('LicenseRef-Tanzil-Verbatim', UsagePurpose.redistribution), UsageStatus.unknown);
    expect(status('LicenseRef-Unknown', UsagePurpose.offline), UsageStatus.unknown);
    expect(status('LicenseRef-Public-Domain', UsagePurpose.aiTraining), UsageStatus.unknown);
    expect(
      UsageReport(
        info('CC0-1.0', source: ''),
      ).decisions.values.every((d) => d.status == UsageStatus.unknown),
      isTrue,
    );
    expect(
      UsageReport(
        info('CC0-1.0', credit: ''),
      ).decisions.values.every((d) => d.status == UsageStatus.unknown),
      isTrue,
    );
  });

  test(
    'local provider keeps source coverage and rejects missing endpoints and oversized ranges',
    () async {
      final pack = fixture();
      final provider = LocalPassageProvider(
        list: () => [pack.info],
        open: (_) async => pack,
        maxPassages: 3,
      );
      expect((await provider.editions()).single.provider, 'local');
      expect((await provider.usage(pack.info.id)).info.id, pack.info.id);
      final result = await provider.passage(pack.info.id, 'GEN.1.1', last: 'GEN.3.2');
      expect(result.passages.map((p) => p.reference), ['GEN.1.1', 'GEN.1.3', 'GEN.3.2']);
      expect(result.toJson()['coverage'], 'edition-local');
      await expectLater(provider.passage(pack.info.id, 'GEN.1.2'), throwsArgumentError);
      await expectLater(
        provider.passage(pack.info.id, 'GEN.1.1', last: 'EXO.2.2'),
        throwsRangeError,
      );
      await expectLater(provider.passage('not-installed', 'GEN.1.1'), throwsArgumentError);
    },
  );

  test('audio anchors, timestamps, silent gaps and recording identity', () {
    final pack = fixture();
    ReadAlongManifest manifest(List<AudioCue> cues) => ReadAlongManifest(
      edition: pack.info.id,
      editionSha256: digest,
      recordingSha256: digest,
      narrator: 'Fixture narrator',
      credit: 'Fixture credit',
      source: 'local fixture',
      recordingLicence: 'CC0-1.0',
      durationMs: 2000,
      cues: cues,
    );
    final audio = manifest(const [
      AudioCue('GEN.1.1', 100, 500),
      AudioCue('GEN.1.3', 700, 900, token: 0),
    ]);
    expect(audio.matches(pack, digest, digest), isTrue);
    expect(audio.matches(pack, digest, 'wrong'), isFalse);
    expect(audio.at(99), isNull);
    expect(audio.at(100)?.ref, 'GEN.1.1');
    expect(audio.at(500), isNull);
    expect(audio.at(701)?.token, 0);
    expect(audio.at(900), isNull);
    expect(manifest(const [AudioCue('GEN.1.2', 0, 100)]).matches(pack, digest, digest), isFalse);
    expect(
      manifest(const [AudioCue('GEN.1.1', 0, 100, token: 9)]).matches(pack, digest, digest),
      isFalse,
    );
    expect(
      () => manifest(const [AudioCue('GEN.1.1', 0, 800), AudioCue('GEN.1.3', 700, 900)]),
      throwsFormatException,
    );
  });

  test('themes preserve citation, edition, rationale and explicitly provisional relation', () {
    expect(thematicDossiers.map((d) => d.id).toSet().length, thematicDossiers.length);
    for (final topic in thematicDossiers) {
      expect(topic.anchors.map((a) => a.context).toSet().length, 3);
      for (final anchor in topic.anchors) {
        expect(anchor.rationale, isNotEmpty);
        expect(anchor.toJson()['review'], 'editorialCandidate');
        expect(anchor.toJson()['relation'], 'sharedTopic');
      }
    }
  });
}
