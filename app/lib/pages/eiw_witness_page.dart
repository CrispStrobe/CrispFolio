import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:url_launcher/url_launcher.dart';

class EiwWitnessPage extends StatefulWidget {
  const EiwWitnessPage({super.key, required this.reference});
  final String reference;

  @override
  State<EiwWitnessPage> createState() => _EiwWitnessPageState();
}

class _EiwWitnessPageState extends State<EiwWitnessPage> {
  late final Future<QuranWitnessIndex> data = _load();
  late final TextEditingController reference = TextEditingController(
    text: widget.reference,
  );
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
        DropdownMenuItem(value: '', child: Text('All $label')),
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
    appBar: AppBar(title: const Text('Quran manuscript witnesses')),
    body: FutureBuilder<QuranWitnessIndex>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return Center(
            child: Text('Could not load catalogue: ${snapshot.error}'),
          );
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final index = snapshot.data!;
        final by = int.tryParse(year.text.trim());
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
            const Text(
              'Catalogue coverage, not collated readings. Dates are catalogue estimates; radiocarbon may date material rather than writing. Partial and conservative ranges are retained; outer limits and writing exercises are excluded from counts.',
            ),
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse('https://islamicworks.vercel.app/about#licence'),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text(
                'Early Islamic Works · CC BY 4.0 · snapshot 2026-12-29',
              ),
            ),
            TextField(
              controller: reference,
              decoration: InputDecoration(
                labelText: 'Sūra:āya',
                errorText: rows == null ? 'Invalid reference' : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: year,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Written by CE year (optional)',
                errorText: year.text.isNotEmpty && by == null
                    ? 'Enter a year'
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
            SwitchListTile(
              title: const Text('Use earliest possible dating'),
              value: earliest,
              onChanged: (v) => setState(() => earliest = v),
            ),
            filter(
              'scripts',
              script,
              index.witnesses.expand((m) => m.script),
              (v) => script = v,
            ),
            filter(
              'materials',
              material,
              index.witnesses.map((m) => m.material),
              (v) => material = v,
            ),
            filter(
              'holding regions',
              region,
              index.witnesses.map((m) => m.region),
              (v) => region = v,
            ),
            SwitchListTile(
              title: const Text('Show coverage by sūra'),
              value: showCoverage,
              onChanged: (v) => setState(() => showCoverage = v),
            ),
            if (showCoverage) ...[
              Text(
                '${counts.where((n) => n > 0).length} of 6,236 verses covered by ${selected.length} catalogued witnesses',
              ),
              for (final s in suras)
                Builder(
                  builder: (context) {
                    final start = index.ordinal('${s.number}:1');
                    final group = counts.skip(start).take(s.verses).toList();
                    final covered = group.where((n) => n > 0).length;
                    return ListTile(
                      title: Text(
                        '${s.number}. ${s.name} — $covered/${s.verses}',
                      ),
                      subtitle: LinearProgressIndicator(
                        value: covered / s.verses,
                      ),
                      onTap: () => setState(() {
                        reference.text = '${s.number}:1';
                        showCoverage = false;
                      }),
                    );
                  },
                ),
            ] else ...[
              Text(
                '${rows?.length ?? 0} counted witnesses for ${reference.text}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              FutureBuilder<List<QuranMaterialParallel>>(
                future: evidence,
                builder: (context, snap) {
                  final matches = (snap.data ?? const <QuranMaterialParallel>[])
                      .where((m) => m.covers(index, reference.text.trim()))
                      .toList();
                  if (matches.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Material evidence and inscription parallels (not counted as manuscripts)',
                      ),
                      for (final m in matches)
                        ListTile(
                          title: Text(m.title),
                          subtitle: Text(
                            '${m.target} · ${m.date} · ${m.region}',
                          ),
                          trailing: const Icon(Icons.open_in_new),
                          onTap: () => launchUrl(
                            m.source,
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                    ],
                  );
                },
              ),
              for (final m in rows ?? const <QuranWitness>[])
                ListTile(
                  title: Text(m.name),
                  subtitle: Text(
                    '${m.date} · ${m.precision} · ${m.script.join(", ")} · ${m.material} · ${m.region}',
                  ),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () =>
                      launchUrl(m.source, mode: LaunchMode.externalApplication),
                ),
            ],
          ],
        );
      },
    ),
  );
}
