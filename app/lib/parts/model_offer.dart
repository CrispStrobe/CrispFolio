import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';

/// Offers to download a model, and shows how far that is.
class ModelOffer extends StatelessWidget {
  const ModelOffer(this.model, this.progress, this.onGet, {super.key});

  final LocalModel model;
  final double? progress;
  final VoidCallback onGet;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'This needs a model: ${model.title}, a download of ${model.megabytes} MB.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        progress == null
            ? FilledButton.tonal(onPressed: onGet, child: const Text('Download the model'))
            : LinearProgressIndicator(value: progress),
        Credit(model.credit),
      ],
    ),
  );
}
