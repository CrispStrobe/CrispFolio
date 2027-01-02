import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show translatorOfPack;

import 'version.dart';

/// Source and byte-digest metadata for one [Pack] recorded inside a
/// `folio.statistics-receipt` provenance envelope.
Map<String, Object?> packStatisticsInput(Pack pack) {
  final info = pack.info;
  return {
    'id': info.id,
    'title': info.title,
    if (info.edition case final String edition) 'edition': edition,
    if (translatorOfPack(info) case final String translator) 'translator': translator,
    'licence': info.licence.id,
    'attribution': info.attribution,
    'sha256': sha256.convert(pack.bytes).toString(),
    'tokens': pack.tokenCount,
    'passages': pack.passageCount,
    'layers': pack.layerNames.toList()..sort(),
  };
}

/// Builds a shared `folio.statistics-receipt` v1 provenance envelope used by
/// both CLI/MCP statistical commands and Reader GUI exports.
///
/// Binds the exact engine version, normalization and selection policies,
/// effective scoped token counts, input pack SHA-256 byte digests, settings,
/// and (when [output] is supplied) the SHA-256 digest of the exported payload.
Map<String, Object?> buildStatisticsReceipt(
  String operation,
  Map<String, Object?> settings,
  Map<String, List<Pack>> roles, {
  required String normalization,
  required String selection,
  List<String> excludeTerms = const [],
  Object? effectiveSelection,
  String? output,
  String? surface,
}) => {
  'schema': 'folio.statistics-receipt',
  'version': 1,
  'engine': folioVersionLabel,
  'surface': ?surface,
  'operation': operation,
  'normalization': normalization,
  'selection': selection,
  'exclude_terms': excludeTerms,
  'effective_selection': ?effectiveSelection,
  if (output != null) 'output_sha256': sha256.convert(utf8.encode(output)).toString(),
  'settings': {
    for (final entry in settings.entries)
      if (entry.key != 'format' && entry.key != 'exclude_terms') entry.key: entry.value,
  },
  'inputs': {
    for (final role in roles.entries)
      role.key: [for (final pack in role.value) packStatisticsInput(pack)],
  },
};
