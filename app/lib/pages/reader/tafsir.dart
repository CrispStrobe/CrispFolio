part of '../reader_page.dart';

class _TafsirPage extends StatefulWidget {
  const _TafsirPage(this.keys, this.source);
  final List<String> keys;
  final Pack source;
  @override
  State<_TafsirPage> createState() => _TafsirState();
}

class _TafsirState extends State<_TafsirPage> {
  // The web release leaves this face out of Flutter's eager font manifest.
  // Native builds and flutter run already register it with the regular face.
  static Future<void>? _italic;

  @override
  void initState() {
    super.initState();
    if (const bool.fromEnvironment('FOLIO_DEFER_ITALIC')) {
      _italic ??=
          (FontLoader('Gentium Plus')
                ..addFont(rootBundle.load('assets/fonts/GentiumPlus-Italic.ttf')))
              .load()
              .catchError((Object error) {
                // Keep the commentary readable with fallback styling and retry
                // on the next visit after a failed download.
                _italic = null;
              });
    }
  }

  late String verse = widget.keys.first;
  final _parallels = <String, List<MutashabihaMatch>>{};
  String filter = '';
  String selectedTradition = '';
  bool showRasm = false;
  final selected = <String, Future<Pack>>{};

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final available = shelf.packs.where(
      (p) => p.licence.availableInCorpus(forStore: shelf.forStore || storeBuild),
    );
    // A privately imported commentary may only exist on this shelf.
    // Keep store restrictions and the corpus filter for Bible links.
    final books = (shelf.forStore || storeBuild ? available : shelf.packs).where(isTafsirInfo);
    final facets = {for (final b in books) b.id: parseTafsirFacet(b)};
    final traditions = {for (final f in facets.values) f.tradition}.toList()..sort();
    final loci = comparativeLociFor(verse);
    final span = ayahSpan(verse);
    final suraMeta = span == null ? null : suras[span.sura - 1];
    final sajdah = sajdahAt(verse);
    final fluegelNotes = fluegelCoreCrosswalk.fromKufan(verse);
    final bibles = available.where((p) => p.references == 'bible').toList(growable: false);
    final verseText = isQuran(widget.source)
        ? [for (final i in widget.source.find(verse)) widget.source.passageText(i)].join(' ')
        : '';
    final tajwidRules =
        (isQuran(widget.source) && widget.source.info.language == 'ar' && verseText.isNotEmpty)
        ? analyzeQuranTajwid(verseText)
        : const <TajwidAnnotation>[];
    final parallels = (widget.source.info.language == 'ar' && verseText.isNotEmpty)
        ? _parallels.putIfAbsent(verse, () => findQuranMutashabihat(widget.source, verse, limit: 8))
        : const <MutashabihaMatch>[];
    final receptionGraph = canonicalCrossTraditionGraph.subgraphForQuran(verse, hops: 2);
    final receptionEdges = receptionGraph.edges;
    final receptionChains = receptionGraph.traceReceptionChains(maxDepth: 4);
    final receptionGuardrails = receptionGraph.auditGuardrails();
    final verseCognates =
        (isQuran(widget.source) && widget.source.info.language == 'ar' && verseText.isNotEmpty)
        ? [
            for (final entry in semiticCognateLexicon)
              if (entry.arabic.any(
                (form) => stripSemiticMarks(verseText).contains(stripSemiticMarks(form)),
              ))
                entry,
          ]
        : const <SemiticCognateEntry>[];

    return Scaffold(
      appBar: AppBar(
        title: Text('${tr('Compare tafsīr')} · $verse'),
        actions: [
          IconButton(
            tooltip: tr('Copy audited research dossier (Markdown)'),
            icon: const Icon(Icons.assignment_outlined),
            onPressed: () {
              final md = StringBuffer('# Quranic Study Dossier · Q $verse\n\n');
              if (suraMeta != null) {
                md.writeln(
                  '- Sura ${suraMeta.number}. ${suraMeta.name} (${suraMeta.arabic}) · '
                  '${trMessage(suraMeta.meccan ? 'Meccan' : 'Medinan')} · rev. #${suraMeta.revealed}',
                );
              }
              if (verseText.isNotEmpty) {
                md.writeln(
                  '- Text (${widget.source.info.id}, ${widget.source.info.licence.id}): $verseText',
                );
                if (widget.source.info.language == 'ar') {
                  md.writeln('- Rasm: ${toArabicRasm(verseText)}');
                }
              }
              if (tajwidRules.isNotEmpty) {
                md.writeln(
                  '- Taǧwīd (${tajwidRules.length}): ${tajwidRules.map((r) => r.rule.arabic).toSet().join(', ')}',
                );
              }
              if (parallels.isNotEmpty) {
                md.writeln('- Mutašābihāt: ${parallels.map((m) => 'Q ${m.ref}').join(', ')}');
              }
              if (loci.isNotEmpty) {
                md.writeln(
                  '- Comparative loci (non-dependence): ${loci.map((l) => l.targetRef).join('; ')}',
                );
              }
              if (receptionEdges.isNotEmpty) {
                md.writeln(
                  '- Cross-tradition reception graph (${receptionEdges.length} typed edges): '
                  '${receptionEdges.map((e) => '${e.sourceId} --[${e.kind.id}]--> ${e.targetId}').join('; ')}',
                );
              }
              if (verseCognates.isNotEmpty) {
                md.writeln(
                  '- Semitic cognates: '
                  '${verseCognates.map((c) => '${c.protoRoot} (${c.gloss})').join('; ')}',
                );
              }
              unawaited(Clipboard.setData(ClipboardData(text: md.toString())));
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(tr('Copied audited research dossier'))));
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.keys.length > 1)
            Wrap(
              spacing: 8,
              children: [
                for (final k in widget.keys)
                  ChoiceChip(
                    label: Text(k),
                    selected: verse == k,
                    onSelected: (_) => setState(() => verse = k),
                  ),
              ],
            ),
          if (suraMeta != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${suraMeta.number}. ${suraMeta.name} (${suraMeta.arabic}) · '
                    '${trMessage(suraMeta.meccan ? 'Meccan' : 'Medinan')} · rev. #${suraMeta.revealed}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (muqattaatSuras[suraMeta.number] case final m?)
                    Chip(label: Text('Muqaṭṭaʿāt: ${m.arabic}')),
                  if (sajdah != null)
                    Chip(label: Text('Sajdah #${sajdah.index} (${sajdah.schools})')),
                  for (final f in fluegelNotes) Chip(label: Text('Flügel 1834: ${f.alternate}')),
                  if (isQuran(widget.source) && widget.source.info.language == 'ar')
                    FilterChip(
                      label: Text(tr('Show rasm')),
                      selected: showRasm,
                      onSelected: (v) => setState(() => showRasm = v),
                    ),
                ],
              ),
            ),
          if (isQuran(widget.source))
            for (final i in widget.source.find(verse)) ...[
              SelectableText(
                widget.source.passageText(i),
                textDirection: widget.source.info.rightToLeft
                    ? TextDirection.rtl
                    : TextDirection.ltr,
              ),
              if (showRasm && widget.source.info.language == 'ar')
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: SelectableText(
                    'Rasm: ${toArabicRasm(widget.source.passageText(i))}',
                    textDirection: TextDirection.rtl,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontStyle: FontStyle.italic),
                  ),
                ),
            ],
          TextButton.icon(
            icon: const Icon(Icons.library_books),
            label: Text(tr('Browse tafsīr')),
            onPressed: () => unawaited(
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => CollectionsPage(
                    collection: collectionsHere.firstWhere((c) => c.id == 'tafsir'),
                  ),
                ),
              ),
            ),
          ),
          if (books.isNotEmpty) ...[
            TextField(
              decoration: InputDecoration(labelText: tr('Author, century or tradition')),
              onChanged: (s) => setState(() => filter = fold(s.trim(), 'en')),
            ),
            if (traditions.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      label: Text(tr('All traditions')),
                      selected: selectedTradition.isEmpty,
                      onSelected: (_) => setState(() => selectedTradition = ''),
                    ),
                    for (final t in traditions)
                      ChoiceChip(
                        label: Text(t),
                        selected: selectedTradition == t,
                        onSelected: (_) => setState(() => selectedTradition = t),
                      ),
                  ],
                ),
              ),
          ],
          Wrap(
            spacing: 8,
            children: [
              for (final p in books)
                if (selected.containsKey(p.id) ||
                    ((selectedTradition.isEmpty || facets[p.id]?.tradition == selectedTradition) &&
                        fold('${p.author} ${p.title} ${p.edition}', 'en').contains(filter)))
                  FilterChip(
                    label: Text(p.author == null ? p.title : '${p.author} · ${p.title}'),
                    selected: selected.containsKey(p.id),
                    onSelected: (on) => setState(() {
                      if (on) {
                        selected[p.id] = shelf.open(p.id);
                      } else {
                        selected.remove(p.id);
                      }
                    }),
                  ),
            ],
          ),
          if (loci.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('${tr('Comparative loci')} (${loci.length})'),
              subtitle: Text(
                tr('Thematic and narrative pointers only; no textual dependence is implied.'),
              ),
              children: [
                for (final locus in loci)
                  ListTile(
                    dense: true,
                    title: Text('${locus.targetRef} · ${locus.theme}'),
                    subtitle: Text('Q ${locus.quranSpan} · ${locus.tradition}'),
                    trailing: locus.bibleRef != null && bibles.isNotEmpty
                        ? PopupMenuButton<PackInfo>(
                            tooltip: tr('Bible'),
                            icon: const Icon(Icons.menu_book),
                            itemBuilder: (_) => [
                              for (final bible in bibles)
                                PopupMenuItem(value: bible, child: Text(bible.title)),
                            ],
                            onSelected: (bible) async {
                              final ref = locus.bibleRef!;
                              final book = await shelf.open(bible.id);
                              if (!context.mounted) return;
                              if (book.resolve(ref).isEmpty) {
                                shelf.notices.say(tr('"{0}" is not in this text', [ref]));
                                return;
                              }
                              await openReader(context, bible.id, ref: ref);
                            },
                          )
                        : null,
                  ),
              ],
            ),
          if (receptionEdges.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('${tr('Cross-tradition reception graph')} (${receptionEdges.length})'),
              subtitle: Text(
                tr(
                  'Typed intertexts, dating strata, multi-hop chains & methodological guardrails.',
                ),
              ),
              children: [
                for (final edge in receptionEdges)
                  Builder(
                    builder: (context) {
                      final src = receptionGraph.nodes[edge.sourceId];
                      final dst = receptionGraph.nodes[edge.targetId];
                      return ListTile(
                        dense: true,
                        title: Text(
                          '${src?.label ?? edge.sourceId} → ${dst?.label ?? edge.targetId}',
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(edge.motif),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                Chip(label: Text(edge.kind.label)),
                                Chip(label: Text('rarity ${edge.rarityScore.toStringAsFixed(2)}')),
                                if (src != null)
                                  Chip(
                                    label: Text('${src.dateRangeLabel} · ${src.datingStratum.id}'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                if (receptionChains.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Multi-hop reception chains'),
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        for (final chain in receptionChains)
                          Text(
                            chain.nodeIds
                                .map((id) => receptionGraph.nodes[id]?.label ?? id)
                                .join(' → '),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                for (final g in receptionGuardrails)
                  ListTile(
                    dense: true,
                    leading: Icon(
                      g.severity == GuardrailSeverity.critical
                          ? Icons.warning_amber_rounded
                          : Icons.info_outline,
                    ),
                    title: Text('${g.kind.name} (${g.severity.name})'),
                    subtitle: Text(g.message),
                  ),
              ],
            ),
          if (verseCognates.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('${tr('Semitic cognates & loanwords')} (${verseCognates.length})'),
              subtitle: Text(
                tr(
                  'Comparative Arabic / Hebrew / Syriac / Geʿez lexical echoes (rarity-weighted).',
                ),
              ),
              children: [
                for (final c in verseCognates)
                  ListTile(
                    dense: true,
                    title: Text(
                      '${c.protoRoot} · ${c.gloss}'
                      '${c.isCommonTrope ? ' [common trope]' : ''}',
                    ),
                    subtitle: Text(
                      [
                        if (c.hebrew.isNotEmpty) 'Heb: ${c.hebrew.first}',
                        if (c.syriac.isNotEmpty) 'Syr: ${c.syriac.first}',
                        if (c.geez.isNotEmpty) 'Geʿez: ${c.geez.first}',
                        if (c.phonologicalNote.isNotEmpty) c.phonologicalNote,
                      ].join(' · '),
                    ),
                    trailing: Text('w=${c.rarityWeight.toStringAsFixed(2)}'),
                  ),
              ],
            ),
          if (tajwidRules.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('${tr('Taǧwīd rules')} (${tajwidRules.length})'),
              children: [
                for (final rule in tajwidRules)
                  ListTile(
                    dense: true,
                    title: Text('${rule.rule.arabic} · ${rule.rule.english}'),
                    trailing: Text(rule.excerpt, textDirection: TextDirection.rtl),
                  ),
              ],
            ),
          if (parallels.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('${tr('Internal parallels (Mutašābihāt)')} (${parallels.length})'),
              children: [
                for (final m in parallels)
                  ListTile(
                    dense: true,
                    title: Text('Q ${m.ref} · ${trMessage(m.meccan ? 'Meccan' : 'Medinan')}'),
                    subtitle: Text(
                      m.text,
                      textDirection: widget.source.info.rightToLeft
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                    ),
                    onTap: () => unawaited(openReader(context, widget.source.info.id, ref: m.ref)),
                  ),
              ],
            ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(tr('Canonical qirāʾāt readers (7 / 10 / 14)')),
            children: [
              for (final r in canonicalQiraatReaders)
                ListTile(
                  dense: true,
                  title: Text('${r.name} (${r.arabicName})'),
                  subtitle: Text(
                    '${r.city} · d. ${r.deathAh} AH / ${r.deathCe} CE · ${r.rank.name}'
                    '${r.rawis.isEmpty ? '' : ' · ${r.rawis.map((w) => w.name).join(', ')}'}',
                  ),
                ),
            ],
          ),
          LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final entry in selected.entries)
                  SizedBox(
                    key: ValueKey(entry.key),
                    width: box.maxWidth >= 760 && selected.length > 1
                        ? (box.maxWidth - 12) / 2
                        : box.maxWidth,
                    child: FutureBuilder<Pack>(
                      future: entry.value,
                      builder: (context, result) {
                        if (result.hasError) return Text(explain(result.error!));
                        final pack = result.data;
                        if (pack == null) return const LinearProgressIndicator();
                        final hits = pack.resolve(verse);
                        final facet = facets[entry.key];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  pack.info.title,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  '${pack.info.author ?? ''} · ${pack.info.edition ?? ''}'
                                  '${facet == null ? '' : ' · Tier ${facet.tier.name.toUpperCase()}'}',
                                ),
                                if (hits.isEmpty) Text(tr('No passage for this verse')),
                                for (final i in hits) ...[
                                  Builder(
                                    builder: (context) {
                                      final body = pack.passageText(i);
                                      final analysis = analyzeTafsirPassage(body);
                                      final qiraatHits = QiraatApparatus.mentionedWitnesses(body);
                                      final isnads = parseIsnadChains(
                                        body,
                                        ref: pack.refs[i],
                                        editionId: entry.key,
                                      );
                                      return Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          TextButton(
                                            onPressed: () => unawaited(
                                              openReader(context, entry.key, ref: pack.refs[i]),
                                            ),
                                            child: Text(pack.refs[i]),
                                          ),
                                          if (analysis.authorities.isNotEmpty ||
                                              analysis.hasPoetryWitness ||
                                              qiraatHits.isNotEmpty ||
                                              isnads.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(bottom: 6),
                                              child: Wrap(
                                                spacing: 6,
                                                runSpacing: 4,
                                                children: [
                                                  for (final auth in analysis.authorities)
                                                    Chip(label: Text(auth)),
                                                  if (analysis.hasPoetryWitness)
                                                    Chip(label: Text(tr('Šāhid (poetry)'))),
                                                  if (qiraatHits.isNotEmpty)
                                                    Chip(
                                                      label: Text(
                                                        'Qirāʾāt: ${qiraatHits.join(', ')}',
                                                      ),
                                                    ),
                                                  if (isnads.isNotEmpty)
                                                    Chip(
                                                      label: Text(
                                                        'Isnād: ${isnads.length} ${isnads.length == 1 ? 'chain' : 'chains'}',
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          SelectableText.rich(
                                            TextSpan(
                                              children: [
                                                for (final part in tafsirSegments(body))
                                                  TextSpan(
                                                    text: part.$2,
                                                    style: switch (part.$1) {
                                                      'note' => const TextStyle(
                                                        fontStyle: FontStyle.italic,
                                                        fontSize: 13,
                                                      ),
                                                      'quote' => const TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                      'report' => const TextStyle(
                                                        decoration: TextDecoration.underline,
                                                      ),
                                                      _ => null,
                                                    },
                                                  ),
                                              ],
                                            ),
                                            textDirection: pack.info.rightToLeft
                                                ? TextDirection.rtl
                                                : TextDirection.ltr,
                                          ),
                                          QuickTranslation.note(
                                            pack.info,
                                            body,
                                            key: ValueKey((pack.info.id, pack.refs[i], verse)),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
