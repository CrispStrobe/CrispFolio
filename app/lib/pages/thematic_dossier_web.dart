import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'thematic_dossier_page.dart' deferred as thematic_dossier_page;

/// Keep comparative thematic dossiers out of the initial web bundle.
class ThematicDossierPage extends StatelessWidget {
  const ThematicDossierPage({super.key});

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: thematic_dossier_page.loadLibrary,
    builder: (_) => const thematic_dossier_page.ThematicDossierPage(),
  );
}
