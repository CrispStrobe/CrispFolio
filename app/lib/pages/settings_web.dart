import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'settings_page.dart' deferred as settings_page;

/// Keep the settings UI out of the initial web bundle while keeping native/VM
/// navigation synchronous.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: settings_page.loadLibrary,
    builder: (_) => const settings_page.SettingsPage(),
  );
}
