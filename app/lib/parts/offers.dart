import 'package:folio_import/folio_import.dart';

import '../data/notices.dart';
import '../data/shelf.dart';

/// Downloads [entry] and says how it went. The user can go on meanwhile.
Future<void> getEntry(Shelf shelf, CatalogueEntry entry) async {
  final info = entry.info();
  try {
    await shelf.notices.during(
      'Downloading ${info.title}',
      shelf.install(entry),
      progress: () {
        // The size is approximate, so the end of it is left open.
        final share = (shelf.downloads[info.id] ?? 0) / 1e6 / entry.megabytes;
        return share < 0.98 ? share : null;
      },
    );
    shelf.notices.say('${info.title} is ready');
  } catch (e) {
    shelf.notices.say(
      '${info.title} could not be downloaded. ${explain(e)}',
      kind: NoticeKind.error,
    );
  }
}
