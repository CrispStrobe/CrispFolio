part of '../details.dart';

/// The summary needs only a handful of examples. Materialise all hits only
/// when this route opens, then filter without scanning the edition again.
class _Concordance extends StatefulWidget {
  const _Concordance(this.pack, this.target, this.byForm, this.token, this.parallel);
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
  late final study = studyWord(
    pack,
    widget.target,
    byForm: widget.byForm,
    maxSamples: pack.tokenCount,
  );
  late final anchor = study.samples.where((h) => h.token == widget.token).firstOrNull;
  bool ranked = true, section = false, form = false, morph = false;
  late List<StudySample> hits = _filtered();
  List<StudySample> _filtered() => concordance(
    study.samples,
    anchor: ranked ? anchor : null,
    section: section ? studySection(anchor!.ref) : null,
    form: form ? anchor!.form : null,
    morph: morph ? anchor!.morph : null,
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
            'layer': widget.byForm
                ? 'text'
                : study.byStrong
                ? 'strong'
                : 'lemma',
            'anchor': widget.token,
            'ranked': ranked,
            'total': study.total,
            'filters': {
              if (section) 'section': studySection(anchor!.ref),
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(study.target),
      actions: [
        IconButton(
          tooltip: tr('Export concordance (JSON)'),
          icon: const Icon(Icons.save_alt),
          onPressed: _export,
        ),
      ],
    ),
    body: SafeArea(
      child: ListView.builder(
        key: ValueKey((ranked, section, form, morph)),
        padding: const EdgeInsets.all(16),
        itemCount: hits.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pack.info.shownTitle, style: Theme.of(context).textTheme.titleMedium),
                Text(tr('{0} of {1} occurrences', [grouped(hits.length), grouped(study.total)])),
                if (anchor case final a?)
                  Wrap(
                    spacing: 8,
                    children: [
                      _filter(tr('Rank by parsing and form'), ranked, (v) => ranked = v),
                      _filter(studySection(a.ref), section, (v) => section = v),
                      _filter(a.form, form, (v) => form = v),
                      if (a.morph.isNotEmpty) _filter(a.morph, morph, (v) => morph = v),
                    ],
                  ),
                const Divider(),
              ],
            );
          }
          final hit = hits[i - 1], t = hit.token, p = pack.passageOf(t);
          final start = math.max(pack.start(p), t - 5), end = math.min(pack.end(p), t + 6);
          final analysis = explainMorphology(hit.morph, pack.info.language);
          return ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: () => Navigator.pop(context, t),
            title: Text(
              [
                shownRef(hit.ref, pack.info.references),
                '#${t - pack.start(p) + 1}',
                if (hit.morph.isNotEmpty) analysis == null ? hit.morph : trGrammar(analysis),
              ].join(' · '),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      if (start < t) TextSpan(text: '${pack.text(start, t)} '),
                      TextSpan(
                        text: hit.form,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      if (t + 1 < end) TextSpan(text: ' ${pack.text(t + 1, end)}'),
                    ],
                  ),
                  textDirection: pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                  style: readingStyle(context, pack.info.language, 19),
                ),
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
