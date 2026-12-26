import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../words/words.dart';
import 'common.dart';

/// A temporary reading aid. Native offsets refer to the displayed passage,
/// while the edition's checked word layers keep their own tokenization.
class PassageNlp extends StatefulWidget {
  const PassageNlp(this.pack, this.passage, {super.key});

  final Pack pack;
  final int passage;

  @override
  State<PassageNlp> createState() => _PassageNlpState();
}

class _PassageNlpState extends State<PassageNlp> {
  CancellationToken? _active;
  Object? _error;
  List<Json>? _tokens;

  @override
  void dispose() {
    _active?.cancel();
    super.dispose();
  }

  Future<void> _run(Shelf shelf, CrispNlpModel model, {bool remove = false}) async {
    final cancel = CancellationToken();
    setState(() {
      _error = null;
      _tokens = null;
      _active = cancel;
    });
    try {
      if (remove) {
        await shelf.removeModel(model.id);
        return;
      }
      final text = widget.pack.passageText(widget.passage);
      if (!shelf.installedModels.contains(model.id)) {
        await shelf.getModel(model, cancel: cancel);
      }
      cancel.throwIfCancelled();
      final result = await shelf.predictPassage(model, text, cancel);
      cancel.throwIfCancelled();
      _tokens = (result['tokens']! as List<Object?>).cast<Json>();
    } on CancelledException {
      // The reader moved to a different passage or cancelled the action.
    } on Object catch (error) {
      _error = error;
    } finally {
      if (mounted) setState(() => _active = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final model = crispNlpFor(widget.pack.info.language);
    if (model == null || !shelf.canHold(model)) return const SizedBox.shrink();
    final ready = shelf.installedModels.contains(model.id);
    final tokens = _tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (_active case final task?) ...[
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              TextButton(onPressed: task.cancel, child: Text(tr('Cancel'))),
            ] else ...[
              TextButton.icon(
                icon: const Icon(Icons.account_tree_outlined, size: 18),
                label: Text(
                  tokens != null
                      ? tr('Hide word classes')
                      : ready
                      ? tr('Predict word classes with CrispNLP')
                      : tr('Download {0} ({1} MB) and predict word classes', [
                          trMessage(model.title),
                          model.megabytes,
                        ]),
                ),
                onPressed: tokens == null
                    ? () => _run(shelf, model)
                    : () => setState(() => _tokens = null),
              ),
              if (ready && (tokens != null || _error != null))
                TextButton(
                  onPressed: () => _run(shelf, model, remove: true),
                  child: Text(tr('Remove {0}', [trMessage(model.title)])),
                ),
            ],
          ],
        ),
        if (_error case final problem?) Message(explain(problem), icon: Icons.error_outline),
        if (tokens != null) ...[
          Text(
            tr('Experimental predictions for this passage. The edition stays unchanged.'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          SelectableText(
            [
              for (final (index, token) in tokens.indexed) _describe(index, token, tokens),
            ].join('\n'),
          ),
        ],
      ],
    );
  }

  String _describe(int index, Json token, List<Json> tokens) {
    final parts = (token['segments']! as List<Object?>).cast<String>();
    final head = token['head']! as int;
    return [
      '${index + 1}. ${token['text']}',
      if (parts.length > 1) parts.join(' + '),
      '${token['pos']}',
      '${token['dep']}',
      if (head != index) '→ ${head + 1}. ${tokens[head]['text']}',
    ].join('   ');
  }
}
