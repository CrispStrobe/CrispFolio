import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../words/words.dart';

/// The same browser works offline before installation and within any edition.
/// The reader can also handle ranges, which the home page does not need.
class QuranBrowser extends StatefulWidget {
  const QuranBrowser({
    super.key,
    required this.open,
    this.current,
    this.header,
    this.autofocus = false,
  });

  final bool Function(String ref) open;
  final String? current;
  final Widget? header;
  final bool autofocus;

  @override
  State<QuranBrowser> createState() => _QuranBrowserState();
}

String divisionLabel(QuranDivision division) => switch (division) {
  QuranDivision.juz => tr('Juz'),
  QuranDivision.hizb => tr('Hizb'),
  QuranDivision.page => tr('Medina page'),
};

class _QuranBrowserState extends State<QuranBrowser> {
  final _field = TextEditingController();
  final _scroll = ScrollController(keepScrollOffset: false);
  bool _revelation = false;
  QuranDivision? _division;
  Sura? _selected;
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String get _query => quranDigits(_field.text.trim());

  void _switch({QuranDivision? division, bool revelation = false}) {
    FocusScope.of(context).unfocus();
    if (division != _division) _field.clear();
    setState(() {
      _error = null;
      _division = division;
      _revelation = revelation;
    });
  }

  void _choose(Sura? s) {
    FocusScope.of(context).unfocus();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _error = null;
      _selected = s;
    });
  }

  void _open(String ref) {
    if (ref.isEmpty) return;
    if (!widget.open(ref)) {
      setState(() => _error = tr('"{0}" is not in this text', [ref]));
    }
  }

  void _submit(String _) {
    final division = _division;
    final n = int.tryParse(_query);
    _open(division != null && n != null ? '${division.name} $n' : _query);
  }

  @override
  Widget build(BuildContext context) {
    final current = quranDestination(widget.current ?? '');
    final query = _query;
    final selected = _selected;
    final division = _division;
    final listed = filterSuras(_revelation ? surasByRevelation : suras, query).toList();
    final target = division == null && listed.isEmpty ? quranDestination(query) : null;
    final numbers = <int>[
      if (division != null)
        for (var n = 1; n <= division.starts.length; n++)
          if (query.isEmpty || n == int.tryParse(query)) n,
    ];
    Widget chip(String name, bool active, VoidCallback action) => ChoiceChip(
      label: Text(name),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selected: active,
      onSelected: (_) => action(),
    );
    Widget number(int n) => SizedBox(
      width: 30,
      child: Text('$n', textAlign: TextAlign.end, style: Theme.of(context).textTheme.bodyMedium),
    );
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        if (selected == null && widget.header != null) SliverToBoxAdapter(child: widget.header),
        SliverToBoxAdapter(
          child: TextField(
            controller: _field,
            autofocus: widget.autofocus,
            textInputAction: TextInputAction.go,
            onSubmitted: _submit,
            onChanged: (value) => setState(() {
              _selected = null;
              _error = null;
              if (value.isNotEmpty && int.tryParse(_query) == null) _division = null;
            }),
            decoration: InputDecoration(
              labelText: division == null ? tr('Go to') : divisionLabel(division),
              hintText: division == null
                  ? tr('2:255, Al-Baqara 255 or Juz 30')
                  : '1–${division.starts.length}',
              errorText: _error,
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: tr('Clear'),
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _field.clear();
                        _choose(null);
                      },
                    ),
            ),
          ),
        ),
        if (selected != null) ...[
          SliverToBoxAdapter(
            child: Row(
              children: [
                IconButton(
                  tooltip: tr('Suras'),
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => _choose(null),
                ),
                Expanded(child: Text('${selected.number}  ${selected.name} · ${selected.arabic}')),
              ],
            ),
          ),
          SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 76,
              mainAxisExtent: 48,
            ),
            itemCount: selected.verses,
            itemBuilder: (_, i) {
              final ref = '${selected.number}.${i + 1}';
              return TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: widget.current == ref
                      ? Theme.of(context).colorScheme.secondaryContainer
                      : null,
                ),
                onPressed: () => _open(ref),
                child: Text('${i + 1}'),
              );
            },
          ),
        ] else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  chip(tr('Suras'), division == null && !_revelation, () => _switch()),
                  chip(tr('Revelation'), _revelation, () => _switch(revelation: true)),
                  for (final d in QuranDivision.values)
                    chip(divisionLabel(d), d == division, () => _switch(division: d)),
                ],
              ),
            ),
          ),
          if (division != null && numbers.isNotEmpty)
            SliverList.builder(
              itemCount: numbers.length,
              itemBuilder: (_, i) {
                final n = numbers[i];
                final (sura, ayah) = division.starts[n - 1];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  selected: current != null && division.numberAt(current.$1, current.$2) == n,
                  leading: number(n),
                  title: Text(tr('Begins at {0}', ['${suras[sura - 1].name} $sura.$ayah'])),
                  onTap: () => _open('$sura.$ayah'),
                );
              },
            )
          else if (target case (final sura, final ayah))
            SliverToBoxAdapter(
              child: ListTile(
                title: Text(tr('Begins at {0}', ['${suras[sura - 1].name} $sura.$ayah'])),
                onTap: () => _open(query),
              ),
            )
          else if (division != null || listed.isEmpty)
            SliverToBoxAdapter(
              child: Center(
                child: Text(division != null ? tr('Nothing found') : tr('No matching sura')),
              ),
            )
          else
            SliverList.builder(
              itemCount: listed.length,
              itemBuilder: (_, i) {
                final s = listed[i];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  selected: s.number == current?.$1,
                  leading: number(_revelation ? s.revealed : s.number),
                  title: Wrap(
                    spacing: 10,
                    children: [
                      Text(_revelation ? '${s.name} (${s.number})' : s.name),
                      Text(
                        s.arabic,
                        locale: const Locale('ar'),
                        textDirection: TextDirection.rtl,
                        style: readingStyle(context, 'ar', 20),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    [
                      s.meccan ? tr('Mecca') : tr('Medina'),
                      tr('{0} verses', [s.verses]),
                    ].join(' · '),
                  ),
                  trailing: IconButton(
                    tooltip: tr('Choose an ayah'),
                    onPressed: () => _choose(s),
                    icon: const Icon(Icons.grid_view),
                  ),
                  onTap: () => _open(RegExp(r'\d').hasMatch(query) ? query : '${s.number}'),
                );
              },
            ),
        ],
      ],
    );
  }
}
