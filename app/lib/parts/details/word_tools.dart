part of '../details.dart';

Future<void> _copyReading(BuildContext context, String text) async {
  final notices = ShelfScope.read(context).notices;
  try {
    await Clipboard.setData(ClipboardData(text: text));
    notices.say(tr('Copied'));
  } catch (e) {
    notices.say(explain(e), kind: NoticeKind.error);
  }
}

/// Preserve internal punctuation, but leave the following separator out.
String _readingRange(Pack pack, Shelf shelf, int from, int to) {
  final after = pack.layer('after')!;
  final edition = shelf.showEdition ? pack.layer(editionLayer) : null;
  final result = StringBuffer();
  for (int t = from; t < to; t++) {
    final edited = edition?.value(t) ?? '';
    result.write(
      edited.isNotEmpty
          ? edited
          : shownWord(pack, t, marks: shelf.showPoints, caseEndings: shelf.showCaseEndings),
    );
    if (t + 1 < to) result.write(after.value(t));
  }
  return result.toString();
}

Future<void> _copyPhrase(BuildContext context, Pack pack, int from, int to) async {
  final shelf = ShelfScope.read(context);
  final passage = pack.passageOf(from);
  var start = from, end = to;
  await showDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, update) {
        final phrase = _readingRange(pack, shelf, start, end);
        Widget edge(String title, bool before) => Row(
          children: [
            Expanded(child: Text(title)),
            IconButton(
              icon: const Icon(Icons.remove),
              tooltip: tr('Shorten'),
              onPressed: (before ? start == from : end == to)
                  ? null
                  : () => update(() {
                      if (before) {
                        start = pack.writtenWord(start).$2;
                      } else {
                        end = pack.writtenWord(end - 1).$1;
                      }
                    }),
            ),
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: tr('Extend'),
              onPressed: (before ? start <= pack.start(passage) : end >= pack.end(passage))
                  ? null
                  : () => update(() {
                      if (before) {
                        start = pack.writtenWord(start - 1).$1;
                      } else {
                        end = pack.writtenWord(end).$2;
                      }
                    }),
            ),
          ],
        );
        return AlertDialog(
          scrollable: true,
          title: Text(tr('Copy phrase')),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SelectableText(
                  phrase,
                  textDirection: directionOf(phrase),
                  style: readingStyle(context, pack.info.language, 21),
                ),
                edge(tr('Preceding words'), true),
                edge(tr('Following words'), false),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog), child: Text(tr('Cancel'))),
            FilledButton.icon(
              icon: const Icon(Icons.copy),
              label: Text(tr('Copy')),
              onPressed: () {
                _copyReading(context, phrase);
                Navigator.pop(dialog);
              },
            ),
          ],
        );
      },
    ),
  );
}

const _inflectionNumbers = {'s': 'singular', 'd': 'dual', 'p': 'plural'};

/// A generated table is independent of the edition scan, which can run
/// noticeably longer than a tap on a book with many candidate analyses.
Widget _referenceTable(ArabicReference reference, Json example) {
  final verb = example['pos'] == 'verb';
  final tabs = reference.tables;
  final initial = !verb
      ? (example['gen'] == 'f' ? 'feminine' : 'masculine')
      : switch (example['asp']) {
          'i' => 'imperfective, indicative',
          'c' => 'imperative',
          _ => 'perfective',
        };
  var selected = tabs.firstWhere((t) => t.title == initial, orElse: () => tabs.first);
  return StatefulBuilder(
    builder: (context, update) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(child: Text(verb ? tr('Active · generated') : tr('Indefinite · generated'))),
            analysisInfo(context, reference.evidence, title: tr('Source evidence')),
          ],
        ),
        if (tabs.length > 1)
          Wrap(
            spacing: 6,
            children: [
              for (final section in tabs)
                ChoiceChip(
                  label: Text(trGrammar(section.title)),
                  selected: selected == section,
                  onSelected: (_) => update(() => selected = section),
                ),
            ],
          )
        else if (verb)
          Text(trGrammar(selected.title)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 16,
            horizontalMargin: 4,
            dataRowMaxHeight: double.infinity,
            columns: [
              const DataColumn(label: SizedBox.shrink()),
              for (final n in _inflectionNumbers.values) DataColumn(label: Text(trGrammar(n))),
            ],
            rows: [
              for (final row in selected.rows.entries)
                DataRow(
                  cells: [
                    DataCell(Text(trGrammar(row.key))),
                    for (final form in row.value)
                      DataCell(
                        form.isEmpty
                            ? const Text('—')
                            : ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 140),
                                child: SelectableText(
                                  form,
                                  style: readingStyle(context, 'ar', 17, typed: true),
                                  textDirection: TextDirection.rtl,
                                ),
                              ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Keep generated reference forms separate from the edition's analyses,
/// which can include attached pronouns and conjunctions.
Future<void> _inflectionDialog(
  BuildContext context,
  Pack pack,
  Json example,
  String root,
  String lemma,
) {
  final pos = example['pos'] as String?;
  final verb = pos == 'verb';
  final study = ShelfScope.read(context).arabicStudy;
  final chain = arabicStudyAssets.firstWhere((a) => a.id == chainBankId);
  Future<List<ArabicReading>> principal() async {
    await study.load();
    if (!study.has(chain)) return const [];
    final page = await study.lookup(chain, lemma);
    return [
      for (final r in page.readings)
        if (r.entry['root'] == root &&
            r.entry['pos'] == pos &&
            arabicDisplayLemma(r.entry) == lemma &&
            (r.entry['definitions'] as List?)?.isNotEmpty == true &&
            r.forms.isNotEmpty)
          r,
    ];
  }

  final reference = loadArabicReference(root, lemma, pos);
  final Future<List<ArabicReading>> parts = reference.then(
    (r) async => r == null ? await principal() : const <ArabicReading>[],
  );
  final matches = arabicFormMatches(pack, root: root, lemma: lemma, pos: pos);
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('$lemma · ${tr(verb ? 'Conjugation' : 'Declension')}'),
      scrollable: true,
      content: SizedBox(
        width: 620,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FutureBuilder<ArabicReference?>(
              future: reference,
              builder: (context, refSnap) {
                if (refSnap.hasError) return Message(explain(refSnap.error!));
                if (!refSnap.hasData) return const SizedBox.shrink();
                return _referenceTable(refSnap.requireData!, example);
              },
            ),
            FutureBuilder(
              future: matches,
              builder: (context, result) {
                if (result.hasError) return Message(explain(result.error!));
                if (!result.hasData) return const LinearProgressIndicator();
                final forms = distinctArabicForms(result.requireData.expand((m) => m.readings));
                final rows = <String, Map<String, Set<String>>>{};
                const numbers = _inflectionNumbers;
                for (final c in forms) {
                  final row = camelFeatures({...c, 'num': null});
                  final col = numbers[c['num']] ?? '—';
                  ((rows[row] ??= {})[col] ??= {}).add(c['diac'] as String);
                }
                final columns = [
                  ...numbers.values,
                  '—',
                ].where((n) => rows.values.any((r) => r.containsKey(n)));
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FutureBuilder<List<ArabicReading>>(
                      future: parts,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) return Message(explain(snapshot.error!));
                        if (!snapshot.hasData) return const LinearProgressIndicator();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final reading in snapshot.requireData) ...[
                              Row(
                                children: [
                                  const Flexible(child: Text('ChainBank · CAMeL Morph')),
                                  analysisInfo(
                                    context,
                                    [
                                      'Arabic ChainBank 1.3 · CAMeL Morph 1.0 · CrispEmbed · CC BY 4.0',
                                      reading.entry['reference'],
                                      reading.entry['id'],
                                      for (final d
                                          in (reading.entry['definitions'] as List)
                                              .whereType<CompactLexicalJson>())
                                        d['text'],
                                    ].whereType<String>().join('\n'),
                                    title: tr('Source evidence'),
                                  ),
                                ],
                              ),
                              for (final (key, label) in [
                                ('past', tr('Past')),
                                ('present', tr('Present')),
                                ('imperative', tr('Imperative')),
                                ('plural', tr('Plural')),
                              ])
                                if (reading.forms[key] case final forms? when forms.isNotEmpty)
                                  Row(
                                    children: [
                                      Expanded(child: Text(label)),
                                      Expanded(
                                        child: SelectableText(
                                          forms.join('، '),
                                          textDirection: TextDirection.rtl,
                                          style: readingStyle(context, 'ar', 17, typed: true),
                                        ),
                                      ),
                                    ],
                                  ),
                            ],
                          ],
                        );
                      },
                    ),
                    Row(
                      children: [
                        Flexible(child: Text(tr('CAMeL Morph · forms in this edition'))),
                        analysisInfo(
                          context,
                          tr(
                            'Forms include attached particles and pronouns. Each compatible analysis has its own cell.',
                          ),
                          title: tr('Morphology'),
                        ),
                      ],
                    ),
                    if (rows.isEmpty) Text(tr('No matches')),
                    if (rows.isNotEmpty)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columnSpacing: 16,
                          horizontalMargin: 4,
                          dataRowMaxHeight: double.infinity,
                          columns: [
                            DataColumn(label: Text(tr('Morphology'))),
                            for (final n in columns)
                              DataColumn(label: Text(n == '—' ? n : trGrammar(n))),
                          ],
                          rows: [
                            for (final entry in rows.entries)
                              DataRow(
                                cells: [
                                  DataCell(SizedBox(width: 155, child: Text(entry.key))),
                                  for (final n in columns)
                                    DataCell(
                                      entry.value[n] == null
                                          ? const Text('—')
                                          : SizedBox(
                                              width: 120,
                                              child: SelectableText(
                                                entry.value[n]!.join('، '),
                                                style: readingStyle(context, 'ar', 17, typed: true),
                                                textDirection: TextDirection.rtl,
                                              ),
                                            ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
    ),
  );
}
