import 'package:folio_core/folio_core.dart' show Pack;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'screen_page.dart' deferred as screen_page;

/// Keep orthography screening out of the initial web bundle while keeping
/// native/VM navigation synchronous.
class ScreenPage extends StatelessWidget {
  const ScreenPage({super.key, required this.pack, this.onJump});

  final Pack pack;
  final void Function(int passage)? onJump;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: screen_page.loadLibrary,
    builder: (_) => screen_page.ScreenPage(pack: pack, onJump: onJump),
  );
}
