import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'common.dart';
import 'model_offer.dart';

/// Reconstruct only a complete reading of the same words. Punctuation, spaces
/// and non-target words stay in place even if the model abstains on a word.
String? vowelPreview(String input, String language, List<Reading> readings) {
  final matches = wordPattern.allMatches(input);
  if (matches.length != readings.length || readings.isEmpty) return null;
  final output = StringBuffer();
  var start = 0;
  for (final (i, match) in matches.indexed) {
    final original = match[0]!;
    final prediction = readings[i].text;
    if (prediction.isNotEmpty &&
        withoutMarks(prediction, language) != withoutMarks(original, language)) {
      return null;
    }
    output
      ..write(input.substring(start, match.start))
      ..write(prediction.isEmpty ? original : prediction);
    start = match.end;
  }
  return (output..write(input.substring(start))).toString();
}

class CompareVowels extends StatelessWidget {
  const CompareVowels(this.pack, this.passage, {super.key});
  final Pack pack;
  final int passage;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final language = pack.info.language;
    final models = [
      for (final model in markModelsFor(language))
        if (shelf.installedModels.contains(model.id)) model,
    ];
    if (models.length < 2) return const SizedBox.shrink();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        icon: const Icon(Icons.compare_arrows, size: 18),
        label: Text(tr('Compare vowel marks')),
        onPressed: () {
          final source = pack.text(pack.start(passage), pack.end(passage));
          showDialog<void>(
            context: context,
            builder: (_) =>
                _Comparison(shelf, language, source, models, rightToLeft: pack.info.rightToLeft),
          );
        },
      ),
    );
  }
}

/// One explicit request at a time, including for experimental models. Never
/// call the pack-writing API or merge the output with saved word choices.
class _Comparison extends StatefulWidget {
  const _Comparison(
    this.shelf,
    this.language,
    this.source,
    this.models, {
    required this.rightToLeft,
  });
  final Shelf shelf;
  final String language;
  final String source;
  final List<MarkModel> models;
  final bool rightToLeft;

  @override
  State<_Comparison> createState() => _ComparisonState();
}

class _ComparisonState extends State<_Comparison> {
  late final _input = withoutMarks(widget.source, widget.language);
  final _readings = <String, String>{};
  final _errors = <String, String>{};
  MarkModel? _busy;

  Future<void> _read(MarkModel model) async {
    if (_busy != null) return;
    setState(() {
      _busy = model;
      _errors.remove(model.id);
    });
    try {
      final rows = await readMarks(widget.shelf, model, [_input]);
      if (!mounted) return;
      final result = rows.length == 1 ? vowelPreview(_input, widget.language, rows.single) : null;
      if (result == null) {
        _errors[model.id] = tr('The result could not be matched to the words of this passage.');
      } else {
        _readings[model.id] = result;
      }
    } on Object catch (error) {
      if (mounted) _errors[model.id] = explain(error);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    // Use typed: true so an active OpenType auto-diacritizing font never alters
    // the exact Unicode marks predicted by each compared model.
    final scriptStyle = readingStyle(context, widget.language, 20, typed: true);
    final direction = widget.rightToLeft ? TextDirection.rtl : TextDirection.ltr;
    return AlertDialog(
      title: Text(tr('Compare vowel marks')),
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('Compare predictions without changing the text or your corrections.')),
              const SizedBox(height: 12),
              Text(tr('Input without vowel marks'), style: theme.labelLarge),
              SelectableText(_input, textDirection: direction, style: scriptStyle),
              for (final model in widget.models) ...[
                const Divider(),
                Row(
                  children: [
                    Expanded(child: Text(trMessage(model.title), style: theme.titleSmall)),
                    IconButton(
                      tooltip: tr('Technical metadata'),
                      onPressed: () => showModelAbout(context, model),
                      icon: const Icon(Icons.info_outline),
                    ),
                  ],
                ),
                if (_errors[model.id] case final message?)
                  Message(message, icon: Icons.error_outline),
                if (_readings[model.id] case final text?)
                  SelectableText(
                    text,
                    key: ValueKey(model.id),
                    textDirection: direction,
                    style: scriptStyle,
                  )
                else if (_busy == model)
                  const LinearProgressIndicator()
                else
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton(
                      key: ValueKey(model.id),
                      onPressed: _busy == null ? () => _read(model) : null,
                      child: Text(
                        model.experimental ? tr('Preview experimental model') : tr('Preview'),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
    );
  }
}
