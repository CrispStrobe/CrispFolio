part of '../details.dart';

/// The summary needs only a handful of examples. Materialise all hits only
/// when this route opens, then filter without scanning the edition again.
class _Concordance extends StatefulWidget {
  const _Concordance(
    this.pack,
    this.target,
    this.byForm,
    this.token,
    this.parallel, {
    this.arabic,
    this.arabicReadings = const {},
    this.meaning,
    this.sameParse,
    this.candidates,
    this.multipleLemmas = false,
  });
  final List<StudySample>? sameParse;
  final WordStudy? candidates;
  final bool multipleLemmas;
  final ({ArabicKey key, bool camel, String label, bool estimated, List<StudySample> hits})? arabic;
  final Map<int, List<Json>> arabicReadings;
  final String? Function(int)? meaning;
  final Pack pack;
  final String target;
  final bool byForm;
  final int token;
  final String? Function(int) parallel;
  @override
  State<_Concordance> createState() => _ConcordanceState();
}

class _ConcordanceState extends State<_Concordance> {
  late final pack = widget.pack;
  late final study =
      widget.candidates ??
      studyWord(pack, widget.target, byForm: widget.byForm, maxSamples: pack.tokenCount);
  late final samples = widget.sameParse ?? widget.arabic?.hits ?? study.samples;
  late final anchor = samples.where((h) => h.token == widget.token).firstOrNull;
  bool ranked = true, form = false, morph = false;
  String? section;
  ArabicHeadword? branch;
  late final branches = arabicFamilyBranches(widget.arabicReadings);
  Map<String, int> grammar = const {};
  late final sections = _counts();

  Map<String, int> _counts() {
    final counts = <String, int>{};
    for (final hit in samples) {
      counts.update(studySection(hit.ref), (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  String _sectionTitle(String code) {
    final s = int.tryParse(code);
    if (isQuran(pack) && s != null && s > 0 && s <= suras.length) {
      return '$s ${suras[s - 1].name}';
    }
    return shownRef(code, pack.info.references);
  }

  late List<StudySample> hits = _filtered();
  List<StudySample> _filtered() {
    final members = branches[branch];
    final result = concordance(
      members == null ? samples : samples.where((h) => members.contains(h.token)),
      anchor: ranked ? anchor : null,
      section: section,
      form: form ? anchor!.form : null,
      morph: morph ? anchor!.morph : null,
    );
    if (widget.arabicReadings.isNotEmpty) {
      grammar = arabicFamilyGrammar(
        result.map((h) => widget.arabicReadings[h.token]!),
        headword: branch,
      );
    }
    return result;
  }

  Widget _family(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (branches.isNotEmpty)
        ChoiceMenu<ArabicHeadword?>(
          label: tr('Possible headwords'),
          value: branch,
          options: [
            (null, '${tr('Possible headwords')} · ${grouped(branches.length)}'),
            for (final e in branches.entries)
              (
                e.key,
                '${e.key.lemma} · ${trGrammar(explainWordClass(e.key.pos))} · ${grouped(e.value.length)}',
              ),
          ],
          onChanged: (key) => setState(() {
            branch = key;
            hits = _filtered();
          }),
        ),
      if (grammar.isNotEmpty)
        Text(grammar.entries.map((e) => '${trGrammar(e.key)} (${grouped(e.value)})').join(' · ')),
      Text(
        tr(
          'Headword totals can overlap. Grammar counts only features shared by all matching readings of each word in the filtered passages.',
        ),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );

  Widget _filter(String label, bool value, ValueChanged<bool> change) => FilterChip(
    label: Text(label, overflow: TextOverflow.ellipsis),
    selected: value,
    onSelected: (v) => setState(() {
      change(v);
      hits = _filtered();
    }),
  );

  Future<void> _export() async {
    final shelf = ShelfScope.of(context);
    final box = context.findRenderObject() as RenderBox?;
    try {
      await saveFile(
        'concordance.json',
        utf8.encode(
          jsonEncode({
            'edition': pack.info.toJson(),
            'query': widget.target,
            if (widget.sameParse != null) ...{
              'layer': 'morph',
              'method': 'sameParse',
              'pos': anchor?.pos,
              'morph': anchor?.morph,
            } else if (widget.arabic case final match?) ...{
              'layer': match.camel ? 'camelCandidates' : match.key.layer,
              'method': match.key.name,
              'estimated': match.estimated,
            } else
              'layer': widget.byForm
                  ? 'text'
                  : study.byStrong
                  ? 'strong'
                  : 'lemma',
            if (widget.candidates != null) ...{'method': 'latinReadings', 'estimated': true},
            'anchor': widget.token,
            'ranked': ranked,
            'total': samples.length,
            'filters': {
              if (widget.candidates != null) 'multipleLemmas': widget.multipleLemmas,
              if (section != null) 'section': section,
              if (branch case final key?) ...{'lemma': key.lemma, 'pos': key.pos},
              if (form) 'form': anchor!.form,
              if (morph) 'morph': anchor!.morph,
            },
            'hits': [for (final hit in hits) studyContext(pack, hit)],
          }),
        ),
        from: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final besideId = shelf.beside[pack.info.id];
    final besideLang = besideId == null ? null : shelf.packById(besideId)?.language;
    final query = widget.sameParse != null ? widget.target : widget.arabic?.label ?? study.target;
    return Scaffold(
      appBar: AppBar(
        title: Text(query),
        actions: [
          if (widget.sameParse == null)
            IconButton(
              tooltip: tr('Cross-edition concordance'),
              icon: const Icon(Icons.compare_arrows),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LibraryConcordancePage(
                    sourceLanguage: pack.info.language,
                    targetLanguage: besideLang == pack.info.language ? null : besideLang,
                    initialQuery: widget.arabic == null ? query : widget.target,
                    autoSearch: true,
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: tr('Export concordance (JSON)'),
            icon: const Icon(Icons.save_alt),
            onPressed: _export,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView.builder(
          key: ValueKey((ranked, section, form, morph, branch)),
          padding: const EdgeInsets.all(16),
          itemCount: hits.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.candidates != null)
                    Text(tr(widget.multipleLemmas ? 'Several possible lemmas' : 'Possible forms')),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pack.info.shownTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (widget.arabic?.estimated == true ||
                          widget.arabic?.key == ArabicKey.possibleRoot)
                        analysisInfo(
                          context,
                          [
                            if (widget.arabic?.camel == true)
                              tr(
                                'CAMeL Morph matches the selected root or lemma in spelling-compatible readings. Each word counts once. Saved vowel choices take priority.',
                              )
                            else
                              tr('Found by a program, not checked'),
                            if (widget.arabic?.key == ArabicKey.possibleRoot)
                              tr(
                                'Root estimates often miss weak letters and attached particles. Check each occurrence against an annotated edition.',
                              ),
                          ].join('\n'),
                        ),
                    ],
                  ),
                  Text(
                    tr('{0} of {1} occurrences', [grouped(hits.length), grouped(samples.length)]),
                  ),
                  if (widget.arabicReadings.isNotEmpty) _family(context),
                  if (anchor case final a?)
                    Wrap(
                      spacing: 8,
                      children: [
                        if (widget.sameParse == null)
                          _filter(tr('Rank by parsing and form'), ranked, (v) => ranked = v),
                        _filter(
                          isQuran(pack)
                              ? suraOf(pack, pack.passageOf(a.token)).name
                              : studySection(a.ref),
                          section == studySection(a.ref),
                          (v) => section = v ? studySection(a.ref) : null,
                        ),
                        _filter(a.form, form, (v) => form = v),
                        if (a.morph.isNotEmpty && widget.sameParse == null)
                          _filter(a.morph, morph, (v) => morph = v),
                      ],
                    ),
                  if (sections.length > 1 && (isQuran(pack) || pack.info.references == 'bible'))
                    ChoiceMenu<String>(
                      label: tr('Occurrences by section'),
                      value: section ?? '',
                      options: [
                        ('', isQuran(pack) ? tr('All suras') : tr('All books')),
                        for (final e in sections.entries)
                          (e.key, '${_sectionTitle(e.key)} · ${grouped(e.value)}'),
                      ],
                      onChanged: (v) => setState(() {
                        section = v.isEmpty ? null : v;
                        hits = _filtered();
                      }),
                    ),
                  const Divider(),
                ],
              );
            }
            final hit = hits[i - 1], t = hit.token, p = pack.passageOf(t);
            final start = math.max(pack.start(p), t - 5), end = math.min(pack.end(p), t + 6);
            final lang = pack.layer('lang')?.value(t) ?? '';
            final analysis = readingGrammar(
              lang.isEmpty ? pack.info.language : lang,
              hit.pos,
              hit.morph,
            );
            final latin = hit.morph.isEmpty ? _latinPreview(pack, t) : null;
            final address = pack.layer('location')?.value(t);
            final gaps = pack.layer('after')!;
            String space(int at) => gaps.value(at).isEmpty ? '' : ' ';
            return ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => Navigator.pop(context, t),
              trailing: latin == null
                  ? null
                  : analysisInfo(context, tr('Suggested analyses for this form')),
              title: Text(
                [
                  shownRef(hit.ref, pack.info.references),
                  address ?? '#${t - pack.start(p) + 1}',
                  if (analysis.isNotEmpty && latin == null) analysis,
                  ?latin,
                ].join(' · '),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        if (start < t) TextSpan(text: '${pack.text(start, t)}${space(t - 1)}'),
                        TextSpan(
                          text: hit.form,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        if (t + 1 < end) TextSpan(text: '${space(t)}${pack.text(t + 1, end)}'),
                      ],
                    ),
                    textDirection: pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                    style: readingStyle(context, pack.info.language, 19),
                  ),
                  if (widget.meaning?.call(t) case final meaning?) Text(meaning),
                  if (widget.parallel(t) case final line?)
                    Text(line, textDirection: directionOf(line)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
