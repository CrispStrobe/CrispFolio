import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

String _label(ArabicMetric metric) => switch (metric) {
  ArabicMetric.words => tr('Marked Arabic words'),
  ArabicMetric.letters => tr('Marked Arabic letters'),
  ArabicMetric.finalMarks => tr('Words with a final mark'),
  ArabicMetric.everyLetter => tr('Vowel or sukun on every letter'),
};

String? arabicMarkLabel(String language, String id, [ArabicCoverageFilter? filter]) {
  if (language.split('-').first != 'ar') return null;
  final metric = filter?.metric ?? ArabicMetric.words;
  final value = metric.percent(id);
  final percent = value == null
      ? tr('Not measured')
      : value > 0 && value < 0.1
      ? '<0.1%'
      : value > 99.9 && value < 100
      ? '>99.9%'
      : '${value.toStringAsFixed(1)}%';
  return ['${_label(metric)} · $percent', if (rawArabicOcr(id)) tr('Raw OCR')].join(' · ');
}

class ArabicFilterButton extends StatelessWidget {
  const ArabicFilterButton(this.filter, this.changed, {super.key});
  final ArabicCoverageFilter? filter;
  final ValueChanged<ArabicCoverageFilter?> changed;

  @override
  Widget build(BuildContext context) {
    final current = filter;
    final label = [
      _label(current?.metric ?? ArabicMetric.words),
      if (current?.tierA ?? false) tr('Tier A only'),
      if (current?.excludeOcr ?? false) tr('Exclude raw OCR'),
    ].join(' · ');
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
        var metric = current?.metric ?? ArabicMetric.words;
        var tierA = current?.tierA ?? false, exclude = current?.excludeOcr ?? false;
        var low = current?.min ?? 0;
        var high = current?.max ?? 100;
        final result = await showDialog<ArabicCoverageFilter>(
          context: context,
          builder: (context) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
              title: Text(tr('Arabic coverage')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButton<ArabicMetric>(
                      isExpanded: true,
                      value: metric,
                      items: [
                        for (final m in ArabicMetric.values)
                          DropdownMenuItem(
                            value: m,
                            child: Text(_label(m), overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (v) => update(() => metric = v ?? metric),
                    ),
                    Text(switch (metric) {
                      ArabicMetric.words => tr(
                        'Share of Arabic words with at least one diacritic. This does not measure accuracy.',
                      ),
                      ArabicMetric.letters => tr(
                        'Each Arabic letter counts once, including letters with multiple marks.',
                      ),
                      ArabicMetric.finalMarks => tr(
                        'Final marks include shadda and do not establish grammatical case.',
                      ),
                      ArabicMetric.everyLetter => tr(
                        'Strict spelling test including long vowels. Shadda alone does not count.',
                      ),
                    }),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(tr('Exclude raw OCR')),
                      value: exclude,
                      onChanged: (v) => update(() => exclude = v ?? false),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(tr('Tier A only')),
                      value: tierA,
                      onChanged: (v) => update(() => tierA = v ?? false),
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
                  onPressed: () => Navigator.pop(
                    context,
                    ArabicCoverageFilter(
                      metric: metric,
                      tierA: tierA,
                      excludeOcr: exclude,
                      unknown: true,
                    ),
                  ),
                  child: Text(tr('Not measured')),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(
                    context,
                    ArabicCoverageFilter(tierA: tierA, excludeOcr: exclude, max: 0),
                  ),
                  child: Text(tr('Unvocalized')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    ArabicCoverageFilter(
                      metric: metric,
                      tierA: tierA,
                      excludeOcr: exclude,
                      min: low,
                      max: high,
                    ),
                  ),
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
