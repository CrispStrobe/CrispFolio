/// Propose translation line positions without modifying either pack.
///
/// dart run packages/folio_tools/tool/project_lines.dart [--learn] source.folio translation.folio
///
/// --learn trains the existing local word aligner only when links are absent.
/// The JSON output contains suggestions for review, not new source milestones.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

void main(List<String> args) {
  final files = args.where((a) => a != '--learn').toList();
  if (files.length != 2 || files.any((a) => a.startsWith('--'))) {
    stderr.writeln('Usage: project_lines.dart [--learn] source.folio translation.folio');
    exitCode = 64;
    return;
  }
  Pack open(String file) => Pack.open(File(file).readAsBytesSync());
  final source = open(files[0]);
  var target = open(files[1]);
  final hasLinks = linked(source, target);
  if (!hasLinks && args.contains('--learn')) {
    final aligner = TextAligner(source, target);
    aligner.learn().forEach((_) {});
    aligner.link();
    target = Pack.open(
      (PackBuilder.from(target)..layer(linkLayer(source.info.id), aligner.links)).build(),
    );
  }
  final rows = <Map<String, Object>>[];
  for (var p = 0; p < source.passageCount; p++) {
    for (final m in projectLineMarkers(source, p, target)) {
      rows.add({
        'ref': m.ref,
        'column': source.refs[p],
        'sourceToken': m.sourceToken,
        'targetToken': m.targetToken,
        'sourceWord': source.layer('text')!.value(m.sourceToken),
        'targetWord': target.layer('text')!.value(m.targetToken),
        'beforeLinks': m.beforeLinks,
        'afterLinks': m.afterLinks,
        'crossingWeight': m.crossingWeight,
        'placement': 'approximate',
      });
    }
  }
  stdout.writeln(
    jsonEncode({
      'source': source.info.toJson(),
      'translation': target.info.toJson(),
      'links': hasLinks
          ? 'stored'
          : args.contains('--learn')
          ? 'local-model'
          : 'absent',
      'suggestions': rows,
    }),
  );
}
