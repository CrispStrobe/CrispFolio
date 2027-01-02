import 'dart:convert';

import 'package:archive/archive.dart' show GZipDecoder;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show landmarkQuranCodicesFor;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/shelf.dart';
import '../words/words.dart' show tr, grouped;

class EiwWitnessPage extends StatefulWidget {
  const EiwWitnessPage({super.key, required this.reference});
  final String reference;

  @override
  State<EiwWitnessPage> createState() => _EiwWitnessPageState();
}

class _EiwWitnessPageState extends State<EiwWitnessPage> {
  late final Future<QuranWitnessIndex> data = _load();
  late final TextEditingController reference = TextEditingController(text: widget.reference);
  final year = TextEditingController();
  late final Future<List<QuranMaterialParallel>> evidence = rootBundle
      .loadString('assets/eiw_evidence_links.json')
      .then(QuranMaterialParallel.parse);
  String script = '', material = '', region = '', preservation = '';
  bool earliest = false,
      showCoverage = false,
      showTimeline = false,
      useAhYear = false,
      excludeUncertainDates = false;

  static Future<QuranWitnessIndex> _load() async {
    final raw = await rootBundle.load('assets/eiw_quran_coverage.json.gz');
    final bytes = GZipDecoder().decodeBytes(
      raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes),
    );
    return QuranWitnessIndex.parse(utf8.decode(bytes));
  }

  @override
  void dispose() {
    reference.dispose();
    year.dispose();
    super.dispose();
  }

  String _preservationLabel(String value) => switch (value) {
    'complete' => tr('Complete'),
    'substantial' => tr('Substantial'),
    'fragment' => tr('Fragment'),
    'exercise' => tr('Writing exercise'),
    _ => value,
  };

  Widget filter(
    String label,
    String current,
    Iterable<String> values,
    ValueChanged<String> change, {
    String Function(String)? display,
  }) {
    final options = values.where((v) => v.isNotEmpty).toSet().toList()..sort();
    return DropdownButton<String>(
      value: current,
      isExpanded: true,
      items: [
        DropdownMenuItem(value: '', child: Text(label)),
        for (final v in options)
          DropdownMenuItem(
            value: v,
            child: Text(display == null ? v : display(v), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (v) {
        if (v != null) setState(() => change(v));
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Quran manuscript witnesses'))),
    body: FutureBuilder<QuranWitnessIndex>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(tr('Catalogue unavailable.')));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final index = snapshot.data!;
        final parsedYear = QuranWitnessIndex.parseNumber(year.text);
        final by = parsedYear == null ? null : (useAhYear ? ahToCeYear(parsedYear) : parsedYear);
        final selected = index.select(
          byYear: by,
          earliest: earliest,
          script: script,
          material: material,
          region: region,
          preservation: preservation,
          excludeUncertainDates: excludeUncertainDates,
        );
        List<QuranWitness>? rows;
        try {
          rows = index.forVerse(reference.text.trim(), selected);
        } on FormatException {
          rows = null;
        }
        final counts = showCoverage ? index.coverage(selected) : const <int>[];
        final bins = showTimeline
            ? index.timeline(selected, earliest: earliest)
            : const <WitnessTimelineBin>[];
        final regions = showTimeline
            ? index.regionCounts(selected)
            : const <({String region, int count})>[];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              tr(
                'Coverage follows the catalogue. It does not establish a reading. Radiocarbon can date the material. The writing may be later. Counts include partial and conservative ranges and exclude outer bounds and writing exercises.',
              ),
            ),
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse('https://islamicworks.vercel.app/about#licence'),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text('Early Islamic Works · CC BY 4.0 · snapshot 2026-12-29'),
            ),
            Builder(
              builder: (context) {
                final shelf = ShelfScope.maybeOf(context);
                final forStore = storeBuild || (shelf?.forStore ?? false);
                final codices = landmarkQuranCodicesFor(forStore: forStore);
                return ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('${tr('Landmark digitized codices (IIIF)')} (${codices.length})'),
                  subtitle: Text(
                    forStore
                        ? tr('Tier A store-safe providers (BnF Gallica, QDL/BL, Corpus Coranicum)')
                        : tr('Tier A & B providers (BnF Gallica, QDL/BL, Corpus Coranicum, CUDL)'),
                  ),
                  children: [
                    for (final c in codices)
                      ListTile(
                        dense: true,
                        title: Text(c.title),
                        subtitle: Text(
                          '${c.shelfmark} · ${c.script} · ${c.dating} · '
                          '${c.ref.licenceId} (Tier ${c.ref.tier.name.toUpperCase()})',
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            if (c.ref.manifestUrl != null)
                              TextButton(
                                onPressed: () => launchUrl(
                                  c.ref.manifestUrl!,
                                  mode: LaunchMode.externalApplication,
                                ),
                                child: const Text('IIIF'),
                              ),
                            IconButton(
                              tooltip: tr('Open record'),
                              icon: const Icon(Icons.open_in_new),
                              onPressed: () => launchUrl(
                                c.ref.recordUrl,
                                mode: LaunchMode.externalApplication,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
            TextField(
              controller: reference,
              decoration: InputDecoration(
                labelText: tr('Sūra and verse'),
                errorText: rows == null ? tr('Enter a valid verse, for example 1:3.') : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: year,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: useAhYear
                          ? tr('Dated by year AH (optional)')
                          : tr('Dated by year CE (optional)'),
                      helperText: parsedYear == null
                          ? null
                          : useAhYear
                          ? '≈ $by CE'
                          : '≈ ${ceToAhYear(parsedYear)} AH',
                      errorText: year.text.trim().isNotEmpty && parsedYear == null
                          ? tr('Enter a year')
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('CE'),
                  selected: !useAhYear,
                  onSelected: (_) => setState(() => useAhYear = false),
                ),
                const SizedBox(width: 4),
                ChoiceChip(
                  label: const Text('AH'),
                  selected: useAhYear,
                  onSelected: (_) => setState(() => useAhYear = true),
                ),
              ],
            ),
            SwitchListTile(
              title: Text(tr('Use earliest possible dating')),
              value: earliest,
              onChanged: (v) => setState(() => earliest = v),
            ),
            SwitchListTile(
              title: Text(tr('Exclude uncertain dates')),
              value: excludeUncertainDates,
              onChanged: (v) => setState(() => excludeUncertainDates = v),
            ),
            filter(
              tr('All scripts'),
              script,
              index.witnesses.expand((m) => m.script),
              (v) => script = v,
            ),
            filter(
              tr('All materials'),
              material,
              index.witnesses.map((m) => m.material),
              (v) => material = v,
            ),
            filter(
              tr('All holding regions'),
              region,
              index.witnesses.map((m) => m.region),
              (v) => region = v,
            ),
            filter(
              tr('All preservation'),
              preservation,
              const ['complete', 'substantial', 'fragment', 'exercise'],
              (v) => preservation = v,
              display: _preservationLabel,
            ),
            SwitchListTile(
              title: Text(tr('Show timeline and regions')),
              value: showTimeline,
              onChanged: (v) => setState(() {
                showTimeline = v;
                if (v) showCoverage = false;
              }),
            ),
            SwitchListTile(
              title: Text(tr('Show coverage by sūra')),
              value: showCoverage,
              onChanged: (v) => setState(() {
                showCoverage = v;
                if (v) showTimeline = false;
              }),
            ),
            if (year.text.trim().isNotEmpty && parsedYear == null)
              const SizedBox.shrink()
            else if (showTimeline) ...[
              Text(tr('Timeline (CE / AH)'), style: Theme.of(context).textTheme.titleMedium),
              if (bins.isEmpty)
                Text(tr('No matching witnesses'))
              else
                for (final bin in bins)
                  Builder(
                    builder: (_) {
                      final maxCount = bins
                          .map((b) => b.count)
                          .reduce((a, b) => a > b ? a : b)
                          .clamp(1, 100000);
                      return ListTile(
                        title: Text(
                          '${bin.startCe}–${bin.endCe} CE (${bin.startAh}–${bin.endAh} AH) — ${grouped(bin.count)}',
                        ),
                        subtitle: LinearProgressIndicator(value: bin.count / maxCount),
                        onTap: () => setState(() {
                          year.text = '${useAhYear ? bin.endAh : bin.endCe}';
                          showTimeline = false;
                        }),
                      );
                    },
                  ),
              const SizedBox(height: 12),
              Text(tr('Holding regions'), style: Theme.of(context).textTheme.titleMedium),
              for (final r in regions)
                Builder(
                  builder: (_) {
                    final maxCount = regions
                        .map((e) => e.count)
                        .reduce((a, b) => a > b ? a : b)
                        .clamp(1, 100000);
                    return ListTile(
                      title: Text('${r.region} — ${grouped(r.count)}'),
                      subtitle: LinearProgressIndicator(value: r.count / maxCount),
                      onTap: () => setState(() {
                        region = r.region == 'Unknown' ? '' : r.region;
                        showTimeline = false;
                      }),
                    );
                  },
                ),
            ] else if (showCoverage) ...[
              Text(
                tr('Verses covered · {0} / {1} · Manuscripts in filter · {2}', [
                  grouped(counts.where((n) => n > 0).length),
                  grouped(counts.length),
                  grouped(selected.length),
                ]),
              ),
              for (final s in suras)
                Builder(
                  builder: (context) {
                    final start = index.ordinal('${s.number}:1');
                    final group = counts.skip(start).take(s.verses).toList();
                    final covered = group.where((n) => n > 0).length;
                    return ListTile(
                      title: Text('${s.number}. ${s.name} — $covered/${s.verses}'),
                      subtitle: LinearProgressIndicator(value: covered / s.verses),
                      onTap: () => setState(() {
                        final first = group.indexWhere((value) => value > 0);
                        reference.text = '${s.number}:${first < 0 ? 1 : first + 1}';
                        showCoverage = false;
                      }),
                    );
                  },
                ),
            ] else if (rows != null) ...[
              Text(
                tr('Manuscripts covering {0} · {1}', [reference.text, grouped(rows.length)]),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              FutureBuilder<List<QuranMaterialParallel>>(
                future: evidence,
                builder: (context, snap) {
                  final matches = QuranMaterialParallel.forVerse(
                    index,
                    reference.text.trim(),
                    snap.data ?? const <QuranMaterialParallel>[],
                  );
                  if (matches.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Inscriptions and other parallels · excluded from the manuscript count'),
                      ),
                      for (final citations in matches)
                        ListTile(
                          title: Text(citations.first.title),
                          subtitle: Text(
                            [
                              citations.map((m) => m.target).toSet().join(', '),
                              citations.first.date,
                              citations.first.region,
                            ].where((value) => value.isNotEmpty).join(' · '),
                          ),
                          trailing: const Icon(Icons.open_in_new),
                          onTap: () => launchUrl(
                            citations.first.source,
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                    ],
                  );
                },
              ),
              for (final m in rows)
                ListTile(
                  title: Text(m.name),
                  subtitle: Text(
                    [
                      m.date.isNotEmpty ? '${m.date} (${m.ahCeLabel})' : m.ahCeLabel,
                      _preservationLabel(m.preservation),
                      switch (m.precision) {
                        'exact' => tr('Exact range'),
                        'partial' => tr('Partial range'),
                        'conservative' => tr('Conservative range'),
                        _ => m.precision,
                      },
                      m.script.join(', '),
                      m.material,
                      m.region,
                    ].where((value) => value.isNotEmpty).join(' · '),
                  ),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => launchUrl(m.source, mode: LaunchMode.externalApplication),
                ),
            ],
          ],
        );
      },
    ),
  );
}
