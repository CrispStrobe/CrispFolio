import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

enum AlignmentSource { none, supplied, strong, statistical, model, other }

/// What the reader actually displays. An installed model or an available
/// translation alone says nothing about which links were used.
class ActiveAlignment {
  const ActiveAlignment(
    this.source, {
    this.model,
    this.method,
    this.credit,
    this.corrected = false,
  });

  final AlignmentSource source;
  final WordLinkModel? model;
  final WordMatching? method;
  final String? credit;
  final bool corrected;

  /// Keep model notes compatible with workspaces from earlier releases.
  String? get saved => credit ?? (source == AlignmentSource.none ? null : source.name);

  factory ActiveAlignment.of(Pack text, Pack translation) {
    // Match linksOf's precedence, including reverse and language-wide links.
    for (final (a, b) in [(text, translation), (translation, text)]) {
      final layer = linkLayerBetween(a, b);
      if (layer == null) continue;
      final corrected = b.hasLayer(correctedLinkLayer(a.info.id));
      if (layer == 'strong') return ActiveAlignment(AlignmentSource.strong, corrected: corrected);
      if (layer != linkLayer(a.info.id)) {
        return ActiveAlignment(AlignmentSource.supplied, corrected: corrected);
      }
      final prefix = linkNote(a.info.id);
      final note = b.info.notes.where((n) => n.startsWith(prefix)).firstOrNull;
      if (note != null) {
        final credit = note.substring(prefix.length);
        return ActiveAlignment(
          AlignmentSource.model,
          credit: credit,
          model: linkModels.where((m) => isLinkedBy(m, a.info, b.info)).firstOrNull,
          method: WordMatching.values.where((m) => credit.endsWith(' · ${m.name}')).firstOrNull,
          corrected: corrected,
        );
      }
      // Older and imported pack-specific links may have no provenance.
      if (!b.hasLayer('alignment-score:${a.info.id}')) {
        return ActiveAlignment(AlignmentSource.other, corrected: corrected);
      }
      final numbered = a.hasLayer('strong') && b.hasLayer('strong');
      return ActiveAlignment(
        numbered ? AlignmentSource.strong : AlignmentSource.statistical,
        corrected: corrected,
      );
    }
    return ActiveAlignment(
      linked(text, translation) ? AlignmentSource.supplied : AlignmentSource.none,
    );
  }
}

/// Explicit choices may use multilingual mBERT experimentally. Automatic
/// linking still considers only the pairs documented by the model.
enum AlignerSupport { supported, experimental, unsupported, unavailable }

AlignerSupport alignerSupport(WordLinkModel model, PackInfo a, PackInfo b, {required bool canRun}) {
  if (!canRun) return AlignerSupport.unavailable;
  if (model.supportsPair(a, b)) return AlignerSupport.supported;
  return model.id == 'links-awesome' ? AlignerSupport.experimental : AlignerSupport.unsupported;
}
