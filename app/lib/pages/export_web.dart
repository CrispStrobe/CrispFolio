import 'dart:typed_data';

import 'package:folio_core/folio_core.dart' show PackInfo;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'export_page.dart' deferred as export_page;

/// Keep exporters out of the initial web bundle while preserving synchronous
/// native/VM navigation.
class ExportPage extends StatelessWidget {
  const ExportPage(
    this.info, {
    super.key,
    this.initialFormat,
    this.pickAlignmentJson,
    this.onSaveFile,
  });

  final PackInfo info;
  final String? initialFormat;
  final Future<String?> Function()? pickAlignmentJson;
  final Future<bool> Function(String name, Uint8List bytes, {Rect? from})? onSaveFile;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: export_page.loadLibrary,
    builder: (_) => export_page.ExportPage(
      info,
      initialFormat: initialFormat,
      pickAlignmentJson: pickAlignmentJson,
      onSaveFile: onSaveFile,
    ),
  );
}
