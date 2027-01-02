import 'package:folio_core/folio_core.dart' show Pack;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'names_page.dart' deferred as names_page;

/// Keep named-entity explorer out of the initial web bundle while keeping
/// native/VM navigation synchronous.
class NamesPage extends StatelessWidget {
  const NamesPage({super.key, required this.pack});

  final Pack pack;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: names_page.loadLibrary,
    builder: (_) => names_page.NamesPage(pack: pack),
  );
}
