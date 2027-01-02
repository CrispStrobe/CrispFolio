import 'package:folio_core/folio_core.dart' show CommentaryMapDocument;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'commentary_map_page.dart' deferred as commentary_map_page;

/// Keep the commentary alignment map out of the initial web bundle while
/// keeping native/VM navigation synchronous.
class CommentaryMapPage extends StatelessWidget {
  const CommentaryMapPage({
    super.key,
    required this.document,
    this.initialFromKey,
    this.initialRef,
  });

  final CommentaryMapDocument document;
  final String? initialFromKey;
  final String? initialRef;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: commentary_map_page.loadLibrary,
    builder: (_) => commentary_map_page.CommentaryMapPage(
      document: document,
      initialFromKey: initialFromKey,
      initialRef: initialRef,
    ),
  );
}
