import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'corpus_doc.dart' show CorpusDocLlmCall, aiUnreviewedProvenance, forbidsAiDocumentation;
import 'services.dart';

/// Result of an opt-in LLM verification check on a single candidate [ReuseMatch] (`DH-42`).
///
/// Every non-blocked verdict is tagged with [provenance] = [aiUnreviewedProvenance]
/// and never overwrites deterministic alignment scores or persisted `fontes`.
class ReuseAiVerification {
  const ReuseAiVerification({
    required this.match,
    required this.provenance,
    this.verdict,
    this.confidence = 0.0,
    this.rationale = '',
    this.blocked = false,
    this.blockedReason,
    this.model,
  });

  final ReuseMatch match;
  final String provenance;
  final ReuseVerdict? verdict;
  final double confidence;
  final String rationale;
  final bool blocked;
  final String? blockedReason;
  final String? model;

  Map<String, Object?> toJson() => {
    'source': {'text': match.sourceId, 'ref': match.sourceRef},
    'target': {'text': match.targetId, 'ref': match.targetRef},
    'tier': match.tier,
    'provenance': provenance,
    'blocked': blocked,
    if (blockedReason != null) 'blocked_reason': blockedReason,
    if (verdict != null) 'verdict': verdict!.name,
    if (!blocked) 'confidence': double.parse(confidence.toStringAsFixed(3)),
    if (rationale.isNotEmpty) 'rationale': rationale,
    if (model != null) 'model': model,
  };
}

const _triageSystemPrompt =
    'You are a philological textual-reuse reviewer. Evaluate whether two passages '
    'represent a genuine quotation, paraphrase, allusion, shared canonical source, '
    'or false positive. Reply ONLY with compact JSON: '
    '{"verdict":"confirmed|paraphrase|sharedSource|allusion|falsePositive",'
    '"confidence":0.0..1.0,"rationale":"brief explanation"}.';

/// Evaluates paraphrase or cross-lingual candidate [matches] using an optional
/// LLM call (`DH-42`).
///
/// Safety & licence invariants:
/// 1. Requires explicit user opt-in (`allowAi: true`); otherwise returns blocked
///    entries without making any model call.
/// 2. Enforces [forbidsAiDocumentation] on BOTH source and target [PackInfo]s;
///    any match touching a no-AI source (e.g. SuttaCentral / Bilara) is blocked
///    fail-closed without transmitting passage text.
/// 3. Tags all outputs with [aiUnreviewedProvenance].
Future<List<ReuseAiVerification>> verifyReuseCandidatesWithAi(
  List<ReuseMatch> matches,
  Map<String, PackInfo> packInfoById, {
  required bool allowAi,
  CorpusDocLlmCall? llmCall,
  TranslationService? service,
  int maxCandidates = 20,
}) async {
  if (matches.isEmpty) return const [];
  final capped = matches.take(maxCandidates).toList();

  if (!allowAi) {
    return [
      for (final m in capped)
        ReuseAiVerification(
          match: m,
          provenance: aiUnreviewedProvenance,
          blocked: true,
          blockedReason: 'AI reuse triage requires explicit user opt-in (allowAi=true).',
        ),
    ];
  }

  final call =
      llmCall ??
      (service == null ? null : (String sys, String user) => service.completePrompt(sys, user));
  if (call == null) {
    return [
      for (final m in capped)
        ReuseAiVerification(
          match: m,
          provenance: aiUnreviewedProvenance,
          blocked: true,
          blockedReason: 'No LLM service or completion callback configured for AI triage.',
        ),
    ];
  }

  final results = <ReuseAiVerification>[];
  for (final m in capped) {
    final sInfo = packInfoById[m.sourceId];
    final tInfo = packInfoById[m.targetId];
    if (sInfo == null || tInfo == null) {
      results.add(
        ReuseAiVerification(
          match: m,
          provenance: aiUnreviewedProvenance,
          blocked: true,
          blockedReason: 'Missing pack metadata for AI-rights screening (fail-closed).',
        ),
      );
      continue;
    }
    if (forbidsAiDocumentation(sInfo) || forbidsAiDocumentation(tInfo)) {
      final offending = forbidsAiDocumentation(sInfo) ? sInfo.id : tInfo.id;
      results.add(
        ReuseAiVerification(
          match: m,
          provenance: aiUnreviewedProvenance,
          blocked: true,
          blockedReason:
              'Blocked by forbidsAiDocumentation on "$offending" (source forbids generative AI).',
        ),
      );
      continue;
    }

    final userPrompt = jsonEncode({
      'source': {
        'id': sInfo.id,
        'language': sInfo.language,
        'ref': m.sourceRef,
        'text': m.sourceText,
      },
      'target': {
        'id': tInfo.id,
        'language': tInfo.language,
        'ref': m.targetRef,
        'text': m.targetText,
      },
      'tier': m.tier,
      'score': m.score,
      'identity': m.identity,
      if (m.commonSource != null) 'common_source': m.commonSource,
    });

    try {
      final raw = await call(_triageSystemPrompt, userPrompt);
      final parsed = _parseAiVerdict(raw);
      results.add(
        ReuseAiVerification(
          match: m,
          provenance: aiUnreviewedProvenance,
          verdict: parsed.verdict,
          confidence: parsed.confidence,
          rationale: parsed.rationale,
          model: service?.title,
        ),
      );
    } catch (e) {
      results.add(
        ReuseAiVerification(
          match: m,
          provenance: aiUnreviewedProvenance,
          blocked: true,
          blockedReason: 'AI triage request failed: $e',
          model: service?.title,
        ),
      );
    }
  }
  return results;
}

({ReuseVerdict verdict, double confidence, String rationale}) _parseAiVerdict(String raw) {
  final trimmed = raw.trim();
  final start = trimmed.indexOf('{');
  final end = trimmed.lastIndexOf('}');
  if (start >= 0 && end > start) {
    try {
      final obj = jsonDecode(trimmed.substring(start, end + 1));
      if (obj is Map<String, Object?>) {
        final vRaw = (obj['verdict'] as String? ?? '').trim().toLowerCase();
        final verdict = switch (vRaw) {
          'confirmed' || 'quote' || 'quotation' => ReuseVerdict.confirmed,
          'paraphrase' => ReuseVerdict.paraphrase,
          'sharedsource' || 'shared_source' || 'common_source' => ReuseVerdict.sharedSource,
          'allusion' => ReuseVerdict.allusion,
          'falsepositive' || 'false_positive' || 'none' => ReuseVerdict.falsePositive,
          _ => ReuseVerdict.allusion,
        };
        final confNum = obj['confidence'];
        final conf = confNum is num ? confNum.toDouble().clamp(0.0, 1.0) : 0.5;
        final rationale = (obj['rationale'] as String? ?? '').trim();
        return (verdict: verdict, confidence: conf, rationale: rationale);
      }
    } catch (_) {
      // Fall through to keyword fallback.
    }
  }
  final lower = trimmed.toLowerCase();
  final verdict = lower.contains('false')
      ? ReuseVerdict.falsePositive
      : lower.contains('shared')
      ? ReuseVerdict.sharedSource
      : lower.contains('paraphrase')
      ? ReuseVerdict.paraphrase
      : lower.contains('confirm')
      ? ReuseVerdict.confirmed
      : ReuseVerdict.allusion;
  return (verdict: verdict, confidence: 0.5, rationale: trimmed);
}
