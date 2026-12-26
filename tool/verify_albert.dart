import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

/// Offline check against a local copy of the two HF files. No downloads.
void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Expected HF dataset directory');
  for (final (work, witness, expectedPassages, sections, count) in [
    ('in-dionysium-compendium', 'bub_gb_Cgsyeo2oVmAC', 13014, 9, 7),
    ('sentences-commentary-book-1', 'bub_gb_r8nJpc49KY8C', 15103, 54, 10),
  ]) {
    final source = 'ia-${witness.toLowerCase().replaceAll('_', '-')}';
    final file = File('${args.single}/authors/albert-the-great/works/$work/$source/la-ocr.txt');
    final text = file.readAsStringSync();
    Pack read(String suffix) {
      final info = PackInfo(
        id: 'medieval-ocr.$source$suffix',
        language: 'la',
        title: work,
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'National Central Library of Rome',
        source: 'https://archive.org/details/$witness',
      );
      return Pack.open(importOcr(text, info).pack.build());
    }

    final raw = read('');
    final reviewed = read('-headings');
    final edits = {
      for (final a in reviewed.annotations.where((a) => a.type == 'ocr-correction'))
        int.parse(a.data['passage']!) - 1: a,
    };
    if (raw.passageCount != expectedPassages ||
        reviewed.passageCount != expectedPassages ||
        reviewed.outline.length != sections ||
        edits.length != count) {
      throw StateError('Unexpected counts for $work');
    }
    for (var i = 0; i < expectedPassages; i++) {
      final edit = edits[i];
      final after = reviewed.passageText(i);
      if (edit != null &&
          (edit.data['after'] != after ||
              edit.start != reviewed.start(i) ||
              edit.end != reviewed.end(i) ||
              !edit.data['scan']!.startsWith('${raw.info.source}/page/n'))) {
        throw StateError('Invalid annotation in $work at ${i + 1}');
      }
      if ((edit?.data['before'] ?? after) != raw.passageText(i)) {
        throw StateError('Cannot reverse $work at ${i + 1}');
      }
    }
    stdout.writeln('$work passed ($expectedPassages passages, $sections sections, $count edits)');
  }
}
