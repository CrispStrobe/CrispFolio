import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'package:url_launcher/url_launcher.dart' show launchUrl;

import '../words/words.dart';
import 'common.dart';

/// Shows full technical identifiers (model ID, basis, SHA-256, source URI,
/// licence) for a [LocalModel] behind an `(i)` button.
Future<void> showModelAbout(BuildContext context, LocalModel model, {String? details}) =>
    showDialog<void>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context).textTheme;
        Widget line(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.bodySmall),
              SelectableText(value, style: theme.bodyMedium),
            ],
          ),
        );
        return AlertDialog(
          title: Text(trMessage(model.title)),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (details != null) Text(details),
                  line(tr('Identifier'), model.id),
                  line(tr('Size'), '${model.megabytes} MB'),
                  line(tr('Licence'), model.licence),
                  line(tr('Credit'), model.credit),
                  ModelSource(model.address),
                  if (model.sha256 case final sha? when sha.isNotEmpty) line('SHA-256', sha),
                ],
              ),
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
        );
      },
    );

/// Offers to download a model, with technical basis and an `(i)` metadata button.
class ModelOffer extends StatelessWidget {
  const ModelOffer(this.model, this.progress, this.onGet, {super.key, this.onCancel});

  final LocalModel model;
  final double? progress;
  final VoidCallback onGet;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                tr('Model: {0} ({1} MB)', [trMessage(model.title), model.megabytes]),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            IconButton(
              tooltip: tr('Technical metadata'),
              icon: const Icon(Icons.info_outline, size: 18),
              visualDensity: VisualDensity.compact,
              onPressed: () => showModelAbout(context, model),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (progress == null)
          FilledButton.tonal(onPressed: onGet, child: Text(tr('Download the model')))
        else ...[
          LinearProgressIndicator(value: progress),
          if (onCancel != null) TextButton(onPressed: onCancel, child: Text(tr('Cancel'))),
        ],
        Credit(model.credit),
        ModelSource(model.address),
      ],
    ),
  );
}

class ModelSource extends StatelessWidget {
  const ModelSource(this.address, {super.key});
  final String address;

  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(address);
    return Row(
      children: [
        Expanded(child: SelectableText(address, style: Theme.of(context).textTheme.bodySmall)),
        if (url != null && url.hasAuthority && {'https', 'http'}.contains(url.scheme))
          IconButton(
            tooltip: tr('Source'),
            icon: const Icon(Icons.open_in_new, size: 18),
            onPressed: () => launchUrl(url),
          ),
      ],
    );
  }
}
