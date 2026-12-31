import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart' show Json;

import 'reading_view.dart';
import 'study_preset.dart';
import 'word_alignment.dart';

/// A local reference to a reading layout. Texts, corrections and links stay in
/// their packs. Remember the method so a new alignment never passes as the old one.
class ReadingWorkspace {
  ReadingWorkspace({
    required this.name,
    required this.source,
    required this.ref,
    required this.editions,
    required this.view,
    required this.preset,
    required this.bySentence,
    required this.alignments,
    this.start,
    this.end,
  });

  final String name, source, ref;
  final String? start, end;
  final List<String> editions;
  final ReadingView view;
  final StudyPreset preset;
  final bool bySentence;
  final Map<String, String> alignments;

  static String alignment(Pack source, Pack other) =>
      ActiveAlignment.of(source, other).saved ?? AlignmentSource.none.name;

  /// Old workspaces only recorded model credits. An absent key in such a
  /// workspace is not evidence that a supplied or statistical link changed.
  bool hasChanged(Pack text, Pack edition) {
    final recorded = alignments[edition.info.id];
    final current = ActiveAlignment.of(text, edition);
    if (recorded == null) return current.source == AlignmentSource.model;
    return recorded != (current.saved ?? AlignmentSource.none.name);
  }

  Json toJson() => {
    'name': name,
    'source': source,
    'ref': ref,
    'editions': editions,
    'view': view.name,
    'preset': preset.name,
    'bySentence': bySentence,
    'alignments': alignments,
    if (start != null) 'start': start,
    if (end != null) 'end': end,
  };

  static ReadingWorkspace? parse(Object? value) {
    if (value case {
      'name': final String name,
      'source': final String source,
      'ref': final String ref,
      'editions': final List<Object?> ids,
      'view': final String view,
      'preset': final String preset,
      'bySentence': final bool bySentence,
      'alignments': final Json alignments,
    }) {
      if (name.trim().isEmpty || source.isEmpty || ref.isEmpty) return null;
      final editions = ids.whereType<String>().where((s) => s.isNotEmpty && s != source).toSet();
      return ReadingWorkspace(
        name: name,
        source: source,
        ref: ref,
        editions: editions.toList(),
        view: ReadingView.values.asNameMap()[view] ?? ReadingView.text,
        preset: StudyPreset.values.asNameMap()[preset] ?? StudyPreset.automatic,
        bySentence: bySentence,
        alignments: {
          for (final id in editions)
            if (alignments[id] case final String note) id: note,
        },
        start: value['start'] is String ? value['start'] as String : null,
        end: value['end'] is String ? value['end'] as String : null,
      );
    }
    return null;
  }
}
