import 'package:folio_translate/folio_translate.dart' show missingOcrGates;
import 'package:material_ui/material_ui.dart';

import '../data/ocr_weights.dart';
import '../words/words.dart';

class OcrManager extends StatefulWidget {
  const OcrManager(this.folder, this.inUse, {super.key});
  final String folder;
  final Set<String> inUse;
  @override
  State<OcrManager> createState() => _OcrManagerState();
}

class _OcrManagerState extends State<OcrManager> {
  OcrWeight? busy;
  bool stop = false;
  double progress = 0;
  String? error;
  final ready = <OcrWeight>{};
  @override
  void initState() {
    super.initState();
    for (final m in ocrWeights) {
      installed(m.path(widget.folder)).then((yes) {
        if (mounted && yes) setState(() => ready.add(m));
      });
    }
  }

  Future<void> change(OcrWeight m) async {
    if (busy != null) return;
    setState(() {
      busy = m;
      stop = false;
      progress = 0;
      error = null;
    });
    try {
      if (ready.contains(m)) {
        await removeWeight(m.path(widget.folder));
        ready.remove(m);
      } else {
        await installWeight(m, widget.folder, (v) {
          if (!mounted || stop) return false;
          if (v == 1 || v - progress > 0.005) setState(() => progress = v);
          return true;
        });
        ready.add(m);
      }
    } catch (e) {
      if (!stop) error = e.toString();
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('OCR models'))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr(
            'Downloads from Hugging Face are checked before use. Allow extra memory for inference. Start with a smaller model on low-memory devices.',
          ),
        ),
        if (error != null) Text(error!),
        for (final m in ocrWeights)
          ExpansionTile(
            title: Text(m.file.alias),
            subtitle: Text(
              '${(m.file.bytes / 1e9).toStringAsFixed(2)} GB · Apache-2.0 · ${m.kind?.name ?? "Layout"}',
            ),
            children: [
              SelectableText('${m.uri}\nSHA-256 ${m.file.sha256}'),
              if (m.kind != null)
                if (missingOcrGates(m.kind!, ocrEnvironment, model: m.filename) case final gates
                    when gates.isNotEmpty)
                  SelectableText(tr('Restart with {0}', [gates.map((g) => '$g=1').join(' ')])),
              if (busy == m) ...[
                LinearProgressIndicator(value: progress),
                TextButton(onPressed: () => stop = true, child: Text(tr('Stop'))),
              ] else if (ready.contains(m))
                Wrap(
                  children: [
                    FilledButton(
                      onPressed: busy == null ? () => Navigator.pop(context, (m, false)) : null,
                      child: Text(m.kind == null ? tr('Use for layout') : tr('Use for OCR')),
                    ),
                    if (m.kind != null)
                      TextButton(
                        onPressed: busy == null ? () => Navigator.pop(context, (m, true)) : null,
                        child: Text(tr('Use for comparison')),
                      ),
                    if (!widget.inUse.contains(m.path(widget.folder)))
                      TextButton(
                        onPressed: busy == null ? () => change(m) : null,
                        child: Text(tr('Remove')),
                      ),
                  ],
                )
              else
                OutlinedButton(
                  onPressed: busy == null ? () => change(m) : null,
                  child: Text(tr('Download')),
                ),
            ],
          ),
      ],
    ),
  );
}
