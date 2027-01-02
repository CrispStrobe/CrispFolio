import 'package:folio_core/folio_core.dart';

import '../data/shelf.dart';
import '../words/words.dart';

String collationBaseLanguage(String language) {
  final dash = language.indexOf('-');
  return dash < 0 ? language : language.substring(0, dash);
}

bool isCollationWitness(PackInfo p, PackInfo pack, String packLanguage) =>
    p.id != pack.id &&
    p.references != 'lexicon' &&
    p.references != 'forms' &&
    p.references != crossReferences &&
    (p.references == 'commentary') == (pack.references == 'commentary') &&
    collationBaseLanguage(p.language) == packLanguage &&
    !Shelf.isMachine(p.id);

/// The texts on [shelf] that can be another witness of the work in [pack]: those
/// in its language. A translation has other words everywhere.
List<PackInfo> collationWitnesses(Shelf shelf, PackInfo pack) {
  final packLanguage = collationBaseLanguage(pack.language);
  // The likeliest first, since the first is compared at once.
  int distance(PackInfo p) =>
      (p.author == pack.author ? 0 : 2) + (p.references == pack.references ? 0 : 1);
  return [
    for (final p in shelf.packs)
      if (isCollationWitness(p, pack, packLanguage)) p,
  ]..sort((a, b) {
    final d = distance(a) - distance(b);
    return d != 0 ? d : a.shownTitle.compareTo(b.shownTitle);
  });
}

/// Whether [pack] can be collated either against its own `edition` layer, against a manuscript or a
/// stage of which it tells, or against another installed literary text on [shelf].
bool canCollate(Shelf shelf, Pack pack) {
  if (pack.layerNames.contains(editionLayer) || TextStates.mayBeIn(pack)) return true;
  final info = pack.info, packLanguage = collationBaseLanguage(info.language);
  return shelf.packs.any((p) => isCollationWitness(p, info, packLanguage));
}
