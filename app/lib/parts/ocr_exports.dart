import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/notices.dart';
import '../data/shelf.dart';
import '../words/words.dart';
import 'save_file.dart';

/// Downloads the last saved line edition without embedding the private scans.
class OcrExports extends StatefulWidget {
  const OcrExports({super.key, required this.pack});
  final Pack pack;
  @override
  State<OcrExports> createState() => _OcrExportsState();
}

class _OcrExportsState extends State<OcrExports> {
  bool saving = false;
  Future<void> _save(OcrExport format) async {
    if (saving) return;
    final pack = widget.pack;
    final notices = ShelfScope.of(context).notices;
    final box = context.findRenderObject() as RenderBox?;
    final from = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() => saving = true);
    try {
      final name = '${pack.info.id}.${format.suffix}';
      if (await saveFile(name, exportOcr(pack, format), from: from) && mounted) {
        notices.say(tr('{0} is ready', [name]));
      }
    } catch (error) {
      if (mounted) notices.say(explain(error), kind: NoticeKind.error);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final f in OcrExport.values)
        MenuItemButton(onPressed: () => _save(f), child: Text(f.label)),
    ],
    builder: (_, menu, _) => IconButton(
      icon: const Icon(Icons.download_outlined),
      tooltip: tr('Export saved transcription'),
      onPressed: saving ? null : () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );
}
