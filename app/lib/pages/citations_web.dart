import 'package:folio_core/folio_core.dart' show Pack;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'citations_page.dart' deferred as citations_page;

/// Keep the citation explorer out of the initial web bundle.
class CitationsPage extends StatelessWidget {
  const CitationsPage({super.key, required this.pack, this.onJump});

  final Pack pack;
  final void Function(int passage)? onJump;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: citations_page.loadLibrary,
    builder: (_) => citations_page.CitationsPage(pack: pack, onJump: onJump),
  );
}
