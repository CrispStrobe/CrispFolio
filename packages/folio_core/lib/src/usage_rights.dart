import 'licence.dart';
import 'pack.dart';

/// Copyright/terms screening for the identified edition, not a legal grant.
enum UsagePurpose { commercial, offline, redistribution, aiPrompt, aiTraining }

enum UsageStatus { allowed, conditional, prohibited, unknown }

class UsageDecision {
  const UsageDecision(this.status, this.reason);

  final UsageStatus status;
  final String reason;

  Map<String, Object?> toJson() => {'status': status.name, 'reason': reason};
}

/// A metadata-only report. Corpus distribution and the upstream service's
/// terms are different questions. Unknown decisions must not authorize use.
class UsageReport {
  UsageReport(this.info)
    : decisions = Map.unmodifiable({
        for (final purpose in UsagePurpose.values) purpose: _decision(info, purpose),
      });

  final PackInfo info;
  final Map<UsagePurpose, UsageDecision> decisions;

  Map<String, Object?> toJson() => {
    'id': info.id,
    'licence': info.licence.id,
    'source': info.source,
    'revision': ?info.revision,
    'attribution': info.attribution,
    'tier': info.licence.corpusTier.name,
    'decisions': {for (final entry in decisions.entries) entry.key.name: entry.value.toJson()},
    'notice': 'Licence metadata only; check edition, territory and provider terms separately.',
  };
}

UsageDecision _decision(PackInfo info, UsagePurpose purpose) {
  final licence = info.licence;
  if (info.source.trim().isEmpty ||
      info.attribution.trim().isEmpty ||
      licence.distribution == Distribution.live) {
    return const UsageDecision(
      UsageStatus.unknown,
      'Source, credit or applicable licence is unresolved.',
    );
  }
  if (purpose == UsagePurpose.commercial && licence.nonCommercial) {
    return const UsageDecision(
      UsageStatus.prohibited,
      'The recorded licence excludes commercial use.',
    );
  }
  if (licence.noDerivatives) {
    return const UsageDecision(
      UsageStatus.unknown,
      'Check the exact unchanged-text grant and provider terms; no adaptation is implied.',
    );
  }
  if (purpose == UsagePurpose.aiPrompt || purpose == UsagePurpose.aiTraining) {
    return const UsageDecision(
      UsageStatus.unknown,
      'AI use requires separate review of text, annotation, provider and data terms.',
    );
  }
  if (licence.distribution == Distribution.bundle) {
    return const UsageDecision(
      UsageStatus.allowed,
      'Recorded public-domain or CC0 status; retain provenance and verify territory and provider terms.',
    );
  }
  if (licence.nonCommercial) {
    return const UsageDecision(
      UsageStatus.conditional,
      'Only qualifying noncommercial use; retain notices and meet any share-alike obligations.',
    );
  }
  if (licence.shareAlike) {
    return const UsageDecision(
      UsageStatus.conditional,
      'Retain credit and licence; meet applicable share-alike or copyleft obligations.',
    );
  }
  return const UsageDecision(
    UsageStatus.conditional,
    'Retain required credit, notices and licence; verify edition and provider terms.',
  );
}
