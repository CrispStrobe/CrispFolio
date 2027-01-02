import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'model_catalogue_page.dart' deferred as model_catalogue_page;

/// Keep the model catalogue out of the initial web bundle.
class ModelCataloguePage extends StatelessWidget {
  const ModelCataloguePage({super.key, this.pickOcr = false, this.protectedOcrPaths = const {}});

  final bool pickOcr;
  final Set<String> protectedOcrPaths;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: model_catalogue_page.loadLibrary,
    builder: (_) => model_catalogue_page.ModelCataloguePage(
      pickOcr: pickOcr,
      protectedOcrPaths: protectedOcrPaths,
    ),
  );
}
