import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'asset_manager_page.dart' deferred as asset_manager_page;

/// Keep the asset manager out of the initial web bundle.
class AssetManagerPage extends StatelessWidget {
  const AssetManagerPage({super.key, this.language, this.readerOnly = false});

  final String? language;
  final bool readerOnly;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: asset_manager_page.loadLibrary,
    builder: (_) => asset_manager_page.AssetManagerPage(language: language, readerOnly: readerOnly),
  );
}
