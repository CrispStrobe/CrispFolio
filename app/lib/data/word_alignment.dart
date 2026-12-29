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

  /// Interpret old credit-only notes as well as explicitly saved built-in methods.
  factory ActiveAlignment.fromSaved(String? value, {bool corrected = false}) {
    if (value == null) return const ActiveAlignment(AlignmentSource.other);
    final kind = AlignmentSource.values.asNameMap()[value];
    if (kind != null && kind != AlignmentSource.model) {
      return ActiveAlignment(kind, corrected: corrected);
    }
    return ActiveAlignment(
      AlignmentSource.model,
      credit: value,
      model: linkModels.where((m) => value.startsWith('${m.credit.split(',').first},')).firstOrNull,
      method: WordMatching.values.where((m) => value.endsWith(' · ${m.name}')).firstOrNull,
      corrected: corrected,
    );
  }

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
        return ActiveAlignment.fromSaved(note.substring(prefix.length), corrected: corrected);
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

/// Directional counts for the built-in statistical option only. The reader
/// ships aggregate results, never the paired texts or individual annotations.
const statisticalEvidence =
    <(String, String), ({int pairs, int accepted, int proposed, int found, int requiredLinks})>{
      ('grc', 'en'): (pairs: 274, accepted: 2629, proposed: 7434, found: 2359, requiredLinks: 6036),
      ('en', 'grc'): (pairs: 274, accepted: 2115, proposed: 5761, found: 1925, requiredLinks: 6036),
      ('grc', 'la'): (pairs: 100, accepted: 830, proposed: 1855, found: 779, requiredLinks: 1380),
      ('la', 'grc'): (pairs: 100, accepted: 827, proposed: 1980, found: 779, requiredLinks: 1380),
      ('grc', 'pt'): (pairs: 183, accepted: 1376, proposed: 4145, found: 1188, requiredLinks: 3028),
      ('pt', 'grc'): (pairs: 183, accepted: 1176, proposed: 3595, found: 1034, requiredLinks: 3028),
    };
