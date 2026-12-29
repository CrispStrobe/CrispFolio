import 'dart:convert';

import 'package:archive/archive.dart' show GZipDecoder;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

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
  String script = '', material = '', region = '';
  bool earliest = false, showCoverage = false;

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

  Widget filter(
    String label,
    String current,
    Iterable<String> values,
    ValueChanged<String> change,
  ) {
    final options = values.where((v) => v.isNotEmpty).toSet().toList()..sort();
    return DropdownButton<String>(
      value: current,
      isExpanded: true,
      items: [
        DropdownMenuItem(value: '', child: Text(label)),
        for (final v in options)
          DropdownMenuItem(
            value: v,
            child: Text(v, overflow: TextOverflow.ellipsis),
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
        final by = QuranWitnessIndex.parseNumber(year.text);
        final selected = index.select(
          byYear: by,
          earliest: earliest,
          script: script,
          material: material,
          region: region,
        );
        List<QuranWitness>? rows;
        try {
          rows = index.forVerse(reference.text.trim(), selected);
        } on FormatException {
          rows = null;
        }
        final counts = showCoverage ? index.coverage(selected) : const <int>[];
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
            TextField(
              controller: reference,
              decoration: InputDecoration(
                labelText: tr('Sūra and verse'),
                errorText: rows == null ? tr('Enter a valid verse, for example 1:3.') : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: year,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('Dated by year CE (optional)'),
                errorText: year.text.trim().isNotEmpty && by == null ? tr('Enter a year') : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
            SwitchListTile(
              title: Text(tr('Use earliest possible dating')),
              value: earliest,
              onChanged: (v) => setState(() => earliest = v),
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
            SwitchListTile(
              title: Text(tr('Show coverage by sūra')),
              value: showCoverage,
              onChanged: (v) => setState(() => showCoverage = v),
            ),
            if (year.text.trim().isNotEmpty && by == null)
              const SizedBox.shrink()
            else if (showCoverage) ...[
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
                      m.date,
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
