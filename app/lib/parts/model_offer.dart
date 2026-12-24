import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';
import 'common.dart';

/// Offers to download a model, and shows how far that is.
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
        Text(
          tr('This needs a model: {0}, a download of {1} MB.', [
            trMessage(model.title),
            model.megabytes,
          ]),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        if (progress == null)
          FilledButton.tonal(onPressed: onGet, child: Text(tr('Download the model')))
        else ...[
          LinearProgressIndicator(value: progress),
          if (onCancel != null) TextButton(onPressed: onCancel, child: Text(tr('Cancel'))),
        ],
        Credit(model.credit),
      ],
    ),
  );
}
