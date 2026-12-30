part of '../reader_page.dart';

/// The range is reviewed. Positions within it are only suggestions.
Future<void> _showCounterpart(
  BuildContext context,
  Shelf shelf,
  Pack source,
  int passage,
  String id,
) async {
  final Pack target;
  try {
    target = await shelf.openTransient(id);
  } catch (_) {
    if (context.mounted) {
      shelf.notices.say(tr('Could not open the parallel edition.'), kind: NoticeKind.warning);
    }
    return;
  }
  if (!context.mounted) return;
  final matches = counterpartPassages(source, passage, target);
  if (matches.isEmpty) {
    shelf.notices.say(tr('No reviewed chapter link for this passage.'));
    return;
  }
  final cues = counterpartCues(source, passage);
  int? selected;
  final ref = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final hits = <int, int>{};
        final candidates = selected == null
            ? matches
            : counterpartPassages(source, passage, target, cueToken: selected, cueHits: hits);
        String preview(int p) {
          final hit = hits[p];
          if (hit == null) return target.passageText(p);
          final start = math.max(target.start(p), hit - 6);
          final end = math.min(target.end(p), hit + 16);
          return [
            if (start > target.start(p)) '…',
            target.text(start, end).trim(),
            if (end < target.end(p)) '…',
          ].join(' ');
        }

        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(target.info.shownTitle),
                subtitle: Text(
                  tr(
                    cues.isEmpty
                        ? 'Possible matches by position in the linked chapter. Select a passage to open it.'
                        : 'Select a word to refine suggestions, or a passage to open it. Numbers indicate token positions.',
                  ),
                ),
              ),
              if (cues.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(tr('Position only')),
                        selected: selected == null,
                        onSelected: (_) => update(() => selected = null),
                      ),
                      for (final cue in cues)
                        ChoiceChip(
                          label: Text('${cue.text} · ${cue.token - source.start(passage) + 1}'),
                          selected: selected == cue.token,
                          onSelected: (active) =>
                              update(() => selected = active ? cue.token : null),
                        ),
                    ],
                  ),
                ),
              for (final p in candidates)
                ListTile(
                  title: Text(target.refs[p]),
                  subtitle: Text(
                    preview(p),
                    textDirection: target.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.pop(context, target.refs[p]),
                ),
            ],
          ),
        );
      },
    ),
  );
  if (ref != null && context.mounted) await openReader(context, id, ref: ref);
}

/// Exact edition-specific editorial references, never semantic word links.
Future<void> _showCitedCounterpart(
  BuildContext context,
  Shelf shelf,
  Pack source,
  int passage,
  String id,
) async {
  final Pack target;
  try {
    target = await shelf.openTransient(id);
  } catch (_) {
    if (context.mounted) {
      shelf.notices.say(tr('Could not open the parallel edition.'), kind: NoticeKind.warning);
    }
    return;
  }
  if (!context.mounted) return;
  final matches = citedCounterpartRanges(source, passage, target);
  if (matches.isEmpty) {
    shelf.notices.say(tr('No verified source-cited range for this passage and edition.'));
    return;
  }
  String excerpt(Pack pack, int from, int to) {
    final end = math.min(to, from + 45);
    return '${pack.text(from, end).trim()}${end < to ? " …" : ""}';
  }

  String refs(CitedCounterpartRange hit) {
    final first = target.refs[target.passageOf(hit.targetFrom)];
    final last = target.refs[target.passageOf(hit.targetTo - 1)];
    return first == last ? first : '$first – $last';
  }

  final hit = await showModalBottomSheet<CitedCounterpartRange>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(target.info.shownTitle),
            subtitle: Text(
              tr(
                'Source-cited editorial ranges, not word alignment. Select a range to open its containing passages.',
              ),
            ),
          ),
          for (final match in matches)
            ListTile(
              title: Text(refs(match)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Citation: {0} → {1} (end exclusive)', [
                      match.citationStart,
                      match.citationEndExclusive,
                    ]),
                  ),
                  Text(
                    excerpt(source, match.sourceFrom, match.sourceTo),
                    textDirection: source.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                  ),
                  Text(
                    excerpt(target, match.targetFrom, match.targetTo),
                    textDirection: target.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                  ),
                ],
              ),
              onTap: () => Navigator.pop(context, match),
            ),
        ],
      ),
    ),
  );
  if (hit == null || !context.mounted) return;
  final first = target.refs[target.passageOf(hit.targetFrom)];
  final last = target.refs[target.passageOf(hit.targetTo - 1)];
  await openReader(
    context,
    id,
    ref: first,
    endRef: first == last ? null : last,
    word: PassageTokenAnchor.capture(target, hit.targetFrom),
  );
}

/// Explicitly separate automatic guesses from reviewed edition links.
Future<void> _chooseParallelText(
  BuildContext context,
  Shelf shelf,
  Pack source,
  int passage,
) async {
  final history = shelf.parallelHistory;
  final partners = history.partners(source.info.id);
  Future<void> persist() async {
    try {
      await shelf.saveSettings(quiet: true);
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.warning);
    }
  }

  final texts = [
    for (final p in shelf.packs)
      if (p.id != source.info.id) p,
  ];
  texts.sort((a, b) {
    final i = partners.indexOf(a.id), j = partners.indexOf(b.id);
    if (i != j) {
      return i < 0
          ? 1
          : j < 0
          ? -1
          : i.compareTo(j);
    }
    final x =
        hasBibleStudyEvidence(source.info, a) ||
        teachingReaderPair(source.info, a) ||
        sharesJudaicaWork(source.info, a) ||
        sameWork(source.info, a);
    final y =
        hasBibleStudyEvidence(source.info, b) ||
        teachingReaderPair(source.info, b) ||
        sharesJudaicaWork(source.info, b) ||
        sameWork(source.info, b);
    return x == y
        ? a.shownTitle.compareTo(b.shownTitle)
        : x
        ? -1
        : 1;
  });
  var filter = '';
  final id = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final visible = [
          for (final p in texts)
            if ('${p.shownTitle} ${p.id} ${p.language}'.toLowerCase().contains(filter)) p,
        ];
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
            child: FractionallySizedBox(
              heightFactor: .7,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      decoration: InputDecoration(
                        labelText: tr('Choose another edition or translation'),
                      ),
                      onChanged: (s) => update(() => filter = s.toLowerCase().trim()),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, i) {
                        final p = visible[i];
                        return ListTile(
                          title: Text(p.shownTitle),
                          subtitle: Text('${p.language} · ${p.id}'),
                          trailing: partners.contains(p.id)
                              ? IconButton(
                                  tooltip: tr('Remove from recent comparisons'),
                                  icon: const Icon(Icons.history),
                                  onPressed: () {
                                    unawaited(shelf.forgetComparison(source.info.id, p.id));
                                    update(() => partners.remove(p.id));
                                    unawaited(persist());
                                  },
                                )
                              : null,
                          onTap: () => Navigator.pop(context, p.id),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
  if (id == null || !context.mounted) return;
  final Pack target;
  try {
    target = await shelf.openTransient(id);
  } catch (_) {
    if (context.mounted) {
      shelf.notices.say(tr('Could not open the parallel edition.'), kind: NoticeKind.warning);
    }
    return;
  }
  if (!context.mounted) return;
  final ParallelSuggestions result;
  try {
    final comparison = shelf.comparePassages(source, passage, target);
    final automatic = source.tokenCount + target.tokenCount < 2000
        ? await comparison
        : await shelf.notices.during(tr('Comparing passages…'), comparison);
    result = history.refine(source, passage, target, automatic);
  } catch (e) {
    if (context.mounted) shelf.notices.say(explain(e), kind: NoticeKind.warning);
    return;
  }
  if (!context.mounted) return;
  final saved = history.saved(source, passage, target);
  if (result.choices.isEmpty && saved.isEmpty) {
    shelf.notices.say(
      tr(
        isSourceRecensionPair(source.info, target.info)
            ? 'No source-paired line in this recension.'
            : 'No automatic match for this passage.',
      ),
    );
  }
  history.remember(source.info.id, id);
  await persist();
  if (!context.mounted) return;
  final model = meaningModels
      .where((m) => m.languages.isEmpty && shelf.installedModels.contains(m.id))
      .firstOrNull;
  List<ParallelPreview>? ranked;
  ParallelRefinement? refinement;
  ParallelPreview? refined;
  var byMeaning = false, busy = false, triedRefinement = false, openPanes = false;
  final hit = await showModalBottomSheet<ParallelPreview>(
    context: context,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        Future<void> toggle(MeaningSearchModel reader) async {
          if (ranked != null) {
            update(() => byMeaning = !byMeaning);
            return;
          }
          update(() => busy = true);
          try {
            final encoder = await shelf.encoder(reader);
            if (!context.mounted) return;
            final hits = await rankParallel(source, passage, result.choices, encoder, reader);
            if (context.mounted) {
              update(() {
                ranked = hits;
                byMeaning = true;
              });
            }
          } catch (e) {
            if (context.mounted) shelf.notices.say(explain(e), kind: NoticeKind.warning);
          } finally {
            if (context.mounted) update(() => busy = false);
          }
        }

        Future<void> refine() async {
          update(() => busy = true);
          try {
            final map = await shelf.refineParallel(source, passage, target, model: model);
            final token = (source.start(passage) + source.end(passage)) ~/ 2;
            if (context.mounted) {
              update(() {
                refinement = map;
                refined = map?.preview(target, token);
                triedRefinement = true;
              });
            }
          } catch (e) {
            if (context.mounted) shelf.notices.say(explain(e), kind: NoticeKind.warning);
          } finally {
            if (context.mounted) update(() => busy = false);
          }
        }

        final options = byMeaning ? ranked! : result.choices;
        final choices = <ParallelPreview>[
          for (final p in saved)
            if (!options.any((h) => h.passage == p))
              (
                passage: p,
                token: target.start(p),
                text: target.text(target.start(p), math.min(target.end(p), target.start(p) + 45)),
              ),
          for (final hit in options)
            if (saved.contains(hit.passage)) hit,
          for (final hit in options)
            if (!saved.contains(hit.passage)) hit,
        ];
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(target.info.shownTitle),
                subtitle: Text(switch (result.method) {
                  'anchors' => tr('Unverified suggestions between two saved passage links.'),
                  'sequence' => tr('Unverified suggestions from nearby passage lengths.'),
                  'reference' => tr('Matched by verse numbering.'),
                  'source-ref' => tr('Same source reference. The wording may differ.'),
                  'recension-ref' => tr('Source-paired lines from different recensions.'),
                  'lexical-ref' => tr(
                    'Same reference and similar Hebrew wording. Please check the passage.',
                  ),
                  'review-candidate' => tr('Possible parallel passage from a limited review.'),
                  'verse-commentary' => tr('Commentary on this verse or range.'),
                  'verse-via-note' => tr(
                    'A linked note cites this verse. The paragraph match is provisional.',
                  ),
                  'verse-citation' => tr(
                    'Explicit Bible citation. The passage may discuss another subject.',
                  ),
                  'commentary-quote' => tr(
                    'Possible commentary link from a matching Hebrew quotation.',
                  ),
                  'lexical-group' => tr(
                    'Similar Hebrew wording across different paragraph divisions.',
                  ),
                  'none' => tr('Saved passage links'),
                  'lexical' => tr(
                    'Unverified suggestions from division lengths and recurring words.',
                  ),
                  'chapter' => tr(
                    'Shared book and chapter; estimated position within the chapter.',
                  ),
                  'structure' => tr('Unverified suggestions from division lengths.'),
                  'address' => tr('Same editorial address; estimated position within it.'),
                  'sentence' => tr('Same editorial address; approximate sentence match.'),
                  _ => tr('Unverified suggestions by relative position in the whole text.'),
                }),
              ),
              ListTile(
                title: Text(tr('Saved passage links')),
                subtitle: Text(tr('Exchange references and hashes for these two editions.')),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.copy),
                      tooltip: tr('Copy saved links'),
                      onPressed: () async {
                        try {
                          await Clipboard.setData(
                            ClipboardData(text: history.exportLinks(source, target)),
                          );
                          shelf.notices.say(tr('Saved links copied.'));
                        } catch (e) {
                          shelf.notices.say(explain(e), kind: NoticeKind.warning);
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.content_paste),
                      tooltip: tr('Merge links from clipboard'),
                      onPressed: () async {
                        try {
                          final raw = await Clipboard.getData(Clipboard.kTextPlain);
                          if (!context.mounted) return;
                          final added = history.importLinks(source, target, raw?.text ?? '');
                          update(() => saved.addAll(history.saved(source, passage, target)));
                          if (added > 0) await shelf.saveSettings(quiet: true);
                          shelf.notices.say(tr('New passage links saved: {0}', [added]));
                        } on FormatException {
                          shelf.notices.say(
                            tr('Invalid links or changed passages.'),
                            kind: NoticeKind.warning,
                          );
                        } catch (e) {
                          shelf.notices.say(explain(e), kind: NoticeKind.warning);
                        }
                      },
                    ),
                  ],
                ),
              ),
              if (!bibleStudyPair(source.info, target.info) &&
                  !teachingReaderPair(source.info, target.info) &&
                  !isSourceRecensionPair(source.info, target.info) &&
                  result.method != 'commentary-quote' &&
                  result.method != 'lexical-group')
                ListTile(
                  title: Text(tr('Refine sentence suggestions')),
                  subtitle: Text(
                    model == null ? tr('Statistical matching') : trMessage(model.title),
                  ),
                  onTap: busy || triedRefinement ? null : () => unawaited(refine()),
                ),
              if (triedRefinement)
                if (refined case final proposal?)
                  ListTile(
                    title: Text(
                      '${target.refs[proposal.passage]} · ${tr('Proposed sentence match')}',
                    ),
                    subtitle: Text(proposal.text),
                    onTap: () => Navigator.pop(context, proposal),
                  )
                else
                  ListTile(title: Text(tr('No sufficiently supported sentence match.'))),
              if (target.passageCount > 0)
                ListTile(
                  title: Text(tr('Independent parallel panes')),
                  onTap: () {
                    openPanes = true;
                    Navigator.pop(context, refined ?? result.choices.firstOrNull);
                  },
                ),
              if (model != null && result.choices.length > 1)
                ListTile(
                  title: Text(
                    byMeaning ? tr('Restore original order') : tr('Rank previews by meaning'),
                  ),
                  subtitle: Text(trMessage(model.title)),
                  onTap: busy ? null : () => unawaited(toggle(model)),
                ),
              if (busy) const LinearProgressIndicator(),
              for (final hit in choices)
                ListTile(
                  title: Text(
                    '${target.refs[hit.passage]} · ${tr('Word {0}', [hit.token - target.start(hit.passage) + 1])}',
                  ),
                  subtitle: Text(
                    hit.text,
                    textDirection: target.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    tooltip: saved.contains(hit.passage)
                        ? tr('Remove saved passage link')
                        : tr('Save passage link'),
                    icon: Icon(
                      saved.contains(hit.passage) ? Icons.bookmark : Icons.bookmark_border,
                    ),
                    onPressed: () {
                      final p = hit.passage, save = !saved.contains(p);
                      history.setSaved(source, passage, target, p, save);
                      update(() {
                        if (save) {
                          saved.add(p);
                        } else {
                          saved.remove(p);
                        }
                      });
                      unawaited(persist());
                    },
                  ),
                  onTap: () => Navigator.pop(context, hit),
                ),
            ],
          ),
        );
      },
    ),
  );
  if (openPanes && context.mounted) {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ParallelPanesPage(
          source: source,
          target: target,
          sourcePassage: passage,
          targetPassage: hit?.passage ?? 0,
          refinement: refinement,
        ),
      ),
    );
  } else if (hit != null && context.mounted) {
    await openReader(
      context,
      id,
      ref: target.refs[hit.passage],
      word: PassageTokenAnchor.capture(target, hit.token),
    );
  }
}

/// Compare only locally installed witnesses. Each excerpt and its notes come
/// from its own pack, including when a whole chapter replaces one section.
Future<void> _switchEdition(BuildContext context, Shelf shelf, Pack source, int passage) async {
  final editions = shelf.packs.where((p) => canSwitchEdition(source.info, p)).toList();
  final id = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(tr('Switch edition at this passage')),
            subtitle: Text('${source.info.shownTitle} · ${source.refs[passage]}'),
          ),
          for (final edition in editions)
            ListTile(
              title: Text('${edition.shownTitle} · ${edition.language}'),
              subtitle: Text(edition.translator ?? edition.edition ?? edition.id),
              trailing: const Icon(Icons.compare_arrows),
              onTap: () => Navigator.pop(context, edition.id),
            ),
        ],
      ),
    ),
  );
  if (id == null || !context.mounted) return;
  final Pack target;
  try {
    target = await shelf.openTransient(id);
  } catch (_) {
    if (context.mounted) {
      shelf.notices.say(tr('Could not open the parallel edition.'), kind: NoticeKind.warning);
    }
    return;
  }
  if (!context.mounted) return;
  final match = editionPassages(source, passage, target);
  if (match == null) {
    shelf.notices.say(tr('No unique corresponding passage in this edition.'));
    return;
  }
  final parts = match.passages;
  final renumbered =
      !match.exact && editionRenumbered(source.info, source.refs[passage], target.info);
  final first = target.refs[parts.first];
  final last = parts.length > 1 ? target.refs[parts.last] : null;
  final original = match.exact
      ? [passage]
      : editionPassages(target, parts.first, source)?.passages ?? [passage];
  final open = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      Widget excerpt(Pack pack, List<int> positions) {
        final words = positions.fold<int>(0, (n, p) => n + pack.end(p) - pack.start(p));
        final minutes = ReadingDay(
          pack.refs[positions.first],
          pack.refs[positions.last],
          words,
        ).minutes();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${pack.info.shownTitle} · ${pack.info.language}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(pack.info.translator ?? pack.info.edition ?? pack.info.id),
            Text(tr('About {0} min at 180 words per minute', [minutes])),
            for (final p in positions) ...[
              const SizedBox(height: 12),
              SelectableText('${pack.refs[p]}  ${pack.passageText(p)}'),
              PassagePlaces(pack, p, p),
              for (final note in pack.annotationsOf(p))
                if (note.type == 'note' && note.data['text']?.isNotEmpty == true)
                  ExpansionTile(
                    title: Text(tr('Edition note {0}', [note.data['n'] ?? ''])),
                    children: [SelectableText(note.data['text']!)],
                  ),
            ],
          ],
        );
      }

      final left = excerpt(source, original);
      final right = excerpt(target, parts);
      return SafeArea(
        child: FractionallySizedBox(
          heightFactor: .85,
          child: Column(
            children: [
              ListTile(
                title: Text(
                  match.exact
                      ? tr('Same reference · unreviewed')
                      : renumbered
                      ? tr('Different numbering · unreviewed')
                      : tr('Same chapter · unreviewed'),
                ),
                subtitle: Text(renumbered ? '${source.refs[passage]} → $first' : match.reference),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, bounds) => ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      if (bounds.maxWidth < 640) ...[
                        left,
                        const Divider(height: 32),
                        right,
                      ] else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: left),
                            const SizedBox(width: 24),
                            Expanded(child: right),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr('Open at {0}', [last == null ? first : '$first–$last'])),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (open == true && context.mounted) {
    await openReader(context, id, ref: first, endRef: last);
  }
}
