import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  if (args.length != 5) {
    stderr.writeln(
      'Usage: normalize_volume.dart SOURCE.folio SHA256 RULES.tsv OUTPUT.folio CHANGES.jsonl',
    );
    exitCode = 64;
    return;
  }
  final bytes = File(args[0]).readAsBytesSync();
  final sourceDigest = sha256.convert(bytes).toString();
  if (sourceDigest != args[1]) throw StateError('Diplomatic source digest changed');
  final rules = File(args[2]).readAsBytesSync();
  final pack = Pack.open(bytes);
  final result = normalizeVolume(pack, rules);
  final changes = File(args[4]).openSync(mode: FileMode.writeOnly);
  try {
    for (final change in result.changes) {
      changes.writeStringSync(
        '${jsonEncode({'ref': change.ref, 'token': change.token, 'diplomatic': change.before, 'normalized': change.after, 'reason': change.reason})}\n',
      );
    }
  } finally {
    changes.closeSync();
  }
  File(args[3]).writeAsBytesSync(result.bytes);
  final types = screenPack(result.pack, layer: editionLayer, kinds: {ScreenKind.abbrevMark});
  stdout.writeln(
    jsonEncode({
      'editionId': result.pack.info.id,
      'diplomaticSha256': sourceDigest,
      'layeredSha256': sha256.convert(result.bytes).toString(),
      'rulesSha256': sha256.convert(rules).toString(),
      'passagesVerified': pack.passageCount,
      'diplomaticTokensVerified': pack.tokenCount,
      'annotationsVerified': pack.annotations.length,
      'tokensChanged': result.changes.length,
      'abbreviationMarkFindingsRemaining': types.findings.length,
      'changeCounts': result.countsByReason,
    }),
  );
}

/// Apply the volume's conservative register while retaining its scan-level anchors.
ExpansionResult normalizeVolume(Pack source, Uint8List table) {
  if (source.info.id != 'maimonides-dux-1520-munich-layout-repaired' ||
      source.info.language != 'la' ||
      source.hasLayer(editionLayer)) {
    throw StateError('Expected the diplomatic Munich layout repair');
  }
  final rules = parseAbbreviationTable(utf8.decode(table));
  final result = expandDiplomatic(
    source,
    abbreviations: rules,
    provenance:
        'Edition layer expanded deterministically with the 1520 Dux register. '
        'Conservative typographic and lexical normalization. Consult the witness for ambiguous readings.',
  );
  final made = result.pack;
  if (made.passageCount != source.passageCount ||
      made.tokenCount != source.tokenCount ||
      jsonEncode(made.annotations) != jsonEncode(source.annotations)) {
    throw StateError('Normalization changed the physical text structure');
  }
  for (var p = 0; p < source.passageCount; p++) {
    if (made.refs[p] != source.refs[p] || made.passageText(p) != source.passageText(p)) {
      throw StateError('Normalization changed diplomatic passage ${source.refs[p]}');
    }
  }
  return result;
}
