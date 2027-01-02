import 'package:folio_core/folio_core.dart' show Pack;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'collation_page.dart' deferred as collation;

/// Keep the collation engine out of the web entry point. Native readers
/// construct the page synchronously so navigation never waits on the loader.
class CollationPage extends StatelessWidget {
  const CollationPage({super.key, required this.pack, this.initialWitnessId, this.onJump});

  final Pack pack;
  final String? initialWitnessId;
  final void Function(int passage)? onJump;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: collation.loadLibrary,
    builder: (_) =>
        collation.CollationPage(pack: pack, initialWitnessId: initialWitnessId, onJump: onJump),
  );
}
