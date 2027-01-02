import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show addPassage;

const sourceId = 'maimonides-dux-1520-munich';
const editionId = 'maimonides-dux-1520-munich-layout-repaired';

typedef Json = Map<String, dynamic>;

void main(List<String> args) {
  if (args.length != 3) {
    stderr.writeln('Usage: restore_volume.dart MUNICH.folio.gz RESTORATIONS.json OUT.folio');
    exitCode = 64;
    return;
  }
  final bytes = Uint8List.fromList(gzip.decode(File(args[0]).readAsBytesSync()));
  final digest = sha256.convert(bytes).toString();
  final manifest = jsonDecode(File(args[1]).readAsStringSync()) as Json;
  if (digest != manifest['sourcePackSha256']) {
    throw StateError('Restorations belong to a different source pack');
  }
  final source = Pack.open(bytes);
  final repairs = (manifest['restorations'] as List).cast<Json>();
  final restored = restoreVolume(source, repairs);
  File(args[2]).writeAsBytesSync(restored.$1);
  stdout.writeln(
    jsonEncode({
      'editionId': editionId,
      'sourcePackSha256': digest,
      'derivedPackSha256': sha256.convert(restored.$1).toString(),
      'sourcePassagesVerified': source.passageCount,
      'sourceTokensVerified': source.tokenCount,
      'sourceAnnotationsVerified': source.annotations.length,
      'restoredPassages': repairs.length,
      'adjustedRunningTitleNotes': restored.$2,
      'pageMarkersVerified': restored.$3,
    }),
  );
}

/// Insert reviewed lines using the original token and passage data verbatim.
/// This volume has no independent text states, graph or custom token layers.
(Uint8List, int, int) restoreVolume(Pack source, List<Json> repairs) {
  if (source.info.id != sourceId ||
      source.states.isNotEmpty ||
      source.sectionNames.any((name) => name.startsWith('graph.')) ||
      source.layerNames.any((name) => !{'text', 'after', 'form'}.contains(name))) {
    throw StateError('Expected the original Munich OCR pack without extra layers');
  }
  final info = PackInfo.fromJson({
    ...source.info.toJson(),
    'id': editionId,
    'edition': '${source.info.edition} Layout repair review.',
    'notes': [
      ...source.info.notes,
      'Provisional layout repairs transcribed against the Munich print. '
          'Original OCR lines retain their reference and wording.',
    ],
  });
  final refs = {for (var p = 0; p < source.passageCount; p++) source.refs[p]};
  final byAnchor = <String, List<Json>>{};
  final movedNoteText = <String, List<String>>{};
  final repairRefs = <String>{};
  for (final repair in repairs) {
    final scan = repair['scan'] as int;
    final anchor = repair['beforeSourceRef'] as String;
    final ref = repair['ref'] as String;
    if (anchor != '$scan.1' ||
        !refs.contains(anchor) ||
        !ref.startsWith('$scan.') ||
        refs.contains(ref) ||
        !repairRefs.add(ref)) {
      throw StateError('Invalid or occupied restoration reference $ref before $anchor');
    }
    byAnchor.putIfAbsent(anchor, () => []).add(repair);
    movedNoteText
        .putIfAbsent('$scan', () => [])
        .addAll((repair['oldNoteLines'] as List).cast<String>());
  }

  final builder = PackBuilder(info);
  final mappedTokens = List.filled(source.tokenCount + 1, 0);
  final mappedEnd = List.filled(source.tokenCount + 1, 0);
  final pageStarts = <(int, String), int>{};
  final insertionStarts = <int, int>{};
  final firstRestoredByScan = <String, int>{};
  final copiedPassages = <int>[];
  final sourceText = source.layer('text')!, sourceAfter = source.layer('after')!;
  for (var p = 0; p < source.passageCount; p++) {
    final ref = source.refs[p], oldStart = source.start(p), oldEnd = source.end(p);
    for (final repair in byAnchor[ref] ?? const <Json>[]) {
      final start = builder.tokenCount;
      final scan = repair['scan'] as int;
      pageStarts.putIfAbsent((oldStart, '$scan'), () => start);
      insertionStarts.putIfAbsent(oldStart, () => start);
      firstRestoredByScan.putIfAbsent('$scan', () => start);
      final newRef = repair['ref'] as String;
      addPassage(builder, newRef, repair['text'] as String);
      if (builder.tokenCount == start) throw StateError('Empty restoration at $newRef');
      final data = <String, String>{
        'id': repair['sourceLine'] as String,
        'region': 'MainZone',
        'bbox': repair['bbox'] as String,
      };
      if (repair['number'] case final int number) {
        data['number'] = '$number';
        data['citation'] = repair['citation'] as String? ?? '';
      }
      builder.annotations.add(Annotation('line', start, builder.tokenCount, data));
      builder.annotations.add(
        Annotation('note', start, start, {
          'kind': 'layout-restoration',
          'at': 'start',
          'text': repair['reviewNote'] as String,
          'source': repair['sourceUrl'] as String,
          'imageSha256': repair['cropSha256'] as String,
          'sourceLine': data['id']!,
          'certainty': repair['unclear'] == true ? 'low' : 'provisional',
        }),
      );
    }
    copiedPassages.add(builder.passageCount);
    builder.passage(ref, lead: source.lead(p));
    for (var token = oldStart; token < oldEnd; token++) {
      mappedTokens[token] = builder.tokenCount;
      builder.token(sourceText.value(token), after: sourceAfter.value(token));
      mappedEnd[token + 1] = builder.tokenCount;
    }
  }
  mappedTokens[source.tokenCount] = builder.tokenCount;
  final expectedNoteLines = movedNoteText.values.fold(0, (int sum, lines) => sum + lines.length);
  var removedLines = 0, adjustedNotes = 0, pageCount = 0;
  final expectedOriginalAnnotations = <Annotation>[];
  for (final annotation in source.annotations) {
    final data = {...annotation.data};
    var start = mappedTokens[annotation.start];
    var end = annotation.start == annotation.end ? start : mappedEnd[annotation.end];
    final insertionStart = insertionStarts[annotation.start];
    if (insertionStart != null &&
        annotation.start == annotation.end &&
        !{'page', 'head', 'milestone'}.contains(annotation.type) &&
        data['at'] == null) {
      start = end = insertionStart;
    }
    if (annotation.type == 'page') {
      pageCount++;
      final scan = data['scan'];
      final anchor = scan == null ? null : pageStarts.remove((annotation.start, scan));
      if (anchor != null) start = end = anchor;
    }
    final noteLines = movedNoteText[data['folio']];
    if (annotation.type == 'note' && data['kind'] == 'RunningTitle' && noteLines != null) {
      final original = data['text']!;
      final kept = original.split('\n');
      final countBefore = removedLines;
      for (final line in [...noteLines]) {
        if (kept.remove(line)) {
          noteLines.remove(line);
          removedLines++;
        }
      }
      if (removedLines != countBefore) {
        adjustedNotes++;
        data['text'] = kept.isEmpty
            ? 'Running-title OCR moved to the reviewed reading.'
            : kept.join('\n');
        data['layoutOriginalText'] = original;
        data['at'] = 'start';
        start = end = firstRestoredByScan[data['folio']]!;
        if (data.remove('bbox') case final oldBox?) data['layoutOriginalBbox'] = oldBox;
      }
    }
    final mapped = Annotation(annotation.type, start, end, data);
    builder.annotations.add(mapped);
    expectedOriginalAnnotations.add(mapped);
  }
  if (removedLines != expectedNoteLines || pageStarts.isNotEmpty) {
    throw StateError('Missing source note or page anchors for the reviewed layout repairs');
  }

  final bytes = builder.build();
  final verified = Pack.open(bytes);
  if (verified.passageCount != source.passageCount + repairs.length) {
    throw StateError('Unexpected derived passage count');
  }
  for (var p = 0; p < source.passageCount; p++) {
    final target = copiedPassages[p];
    if (verified.refs[target] != source.refs[p] ||
        verified.passageText(target) != source.passageText(p)) {
      throw StateError('Original passage changed at ${source.refs[p]}');
    }
  }
  for (final name in source.layerNames) {
    final oldLayer = source.layer(name)!, newLayer = verified.layer(name)!;
    for (var i = 0; i < source.tokenCount; i++) {
      if (oldLayer.value(i) != newLayer.value(mappedTokens[i])) {
        throw StateError('Source layer $name changed at token $i');
      }
    }
  }
  for (final repair in repairs) {
    final ref = repair['ref'] as String;
    final resolved = verified.resolve(ref);
    if (resolved.length != 1 ||
        verified.refs[resolved.single] != ref ||
        verified.passageText(resolved.single) != repair['text'] ||
        verified.page(verified.start(resolved.single)) != '${repair['scan']}' ||
        !verified
            .annotationsOf(resolved.single)
            .any(
              (a) =>
                  a.type == 'note' &&
                  a.data['kind'] == 'layout-restoration' &&
                  a.data['sourceLine'] == repair['sourceLine'],
            )) {
      throw StateError('Restored passage changed at $ref');
    }
  }
  final inherited = verified.annotations.skip(repairs.length * 2);
  if (jsonEncode(inherited.toList()) != jsonEncode(expectedOriginalAnnotations)) {
    throw StateError('Source annotation data changed during serialization');
  }
  return (bytes, adjustedNotes, pageCount);
}
