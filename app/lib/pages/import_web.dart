import 'package:folio_tools/folio_tools.dart' show UserFile;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'import_page.dart' deferred as import_page;

/// Keep document importers out of the initial web bundle while keeping
/// native/VM navigation synchronous.
class ImportPage extends StatelessWidget {
  const ImportPage({
    super.key,
    this.format = 'auto',
    this.ayah,
    this.parallel,
    this.initialFiles = const [],
  });

  final String format;
  final String? ayah, parallel;
  final List<UserFile> initialFiles;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: import_page.loadLibrary,
    builder: (_) => import_page.ImportPage(
      format: format,
      ayah: ayah,
      parallel: parallel,
      initialFiles: initialFiles,
    ),
  );
}
