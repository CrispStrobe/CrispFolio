import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

String? arabicMarkLabel(String language, String id) {
  if (language.split('-').first != 'ar') return null;
  final value = arabicMarkedPercent(id);
  final percent = value == null
      ? tr('Not measured')
      : value > 0 && value < 0.1
      ? '<0.1%'
      : value > 99.9 && value < 100
      ? '>99.9%'
      : '${value.toStringAsFixed(1)}%';
  return '${tr('Marked Arabic words')} · $percent';
}

class ArabicFilterButton extends StatelessWidget {
  const ArabicFilterButton(this.filter, this.changed, {super.key});
  final ArabicCoverageFilter? filter;
  final ValueChanged<ArabicCoverageFilter?> changed;

  @override
  Widget build(BuildContext context) {
    final current = filter;
    final label = tr('Marked Arabic words');
    return FilterChip(
      label: Text(
        current == null
            ? label
            : current.unknown
            ? '$label · ${tr('Not measured')}'
            : '$label · ${current.min}–${current.max}%',
      ),
      selected: current != null,
      onSelected: (_) async {
        var low = current?.min ?? 0;
        var high = current?.max ?? 100;
        final result = await showDialog<ArabicCoverageFilter>(
          context: context,
          builder: (context) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
              title: Text(label),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr(
                        'Share of Arabic words with at least one diacritic. This does not measure accuracy.',
                      ),
                    ),
                    Text('${tr('Minimum')} · $low%'),
                    Slider(
                      value: low.toDouble(),
                      max: 100,
                      divisions: 100,
                      label: '$low%',
                      onChanged: (v) => update(() {
                        low = v.round();
                        if (high < low) high = low;
                      }),
                    ),
                    Text('${tr('Maximum')} · $high%'),
                    Slider(
                      value: high.toDouble(),
                      max: 100,
                      divisions: 100,
                      label: '$high%',
                      onChanged: (v) => update(() {
                        high = v.round();
                        if (low > high) low = high;
                      }),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    changed(null);
                  },
                  child: Text(tr('Reset')),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context, const ArabicCoverageFilter(unknown: true)),
                  child: Text(tr('Not measured')),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, const ArabicCoverageFilter(max: 0)),
                  child: Text(tr('Unvocalized')),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, ArabicCoverageFilter(min: low, max: high)),
                  child: Text(tr('Apply range')),
                ),
              ],
            ),
          ),
        );
        if (result != null && context.mounted) changed(result);
      },
    );
  }
}
