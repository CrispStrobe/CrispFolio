import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show stateOfId;
import 'package:material_ui/material_ui.dart';

import '../data/notices.dart' show NoticeKind;
import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'typed.dart';

/// Whether the reader can write into [pack] what manuscripts have. The text of a manuscript that was
/// made from an edition is no file of its own.
bool canEditReadings(Shelf shelf, Pack pack) =>
    shelf.has(pack.info.id) &&
    stateOfId(pack.info.id) == null &&
    !const {'lexicon', 'forms', crossReferences}.contains(pack.info.references);

/// Lets the reader write down what witnesses have instead of [words], or change a [reading] that was
/// added.
Future<void> editReading(
  BuildContext context,
  Pack pack, {
  (int start, int end)? words,
  Annotation? reading,
}) async {
  final shelf = ShelfScope.read(context);
  final change = await showDialog<Uint8List Function(Pack text)>(
    context: context,
    builder: (_) => _ReadingDialog(pack, words, reading),
  );
  if (change == null) return;
  try {
    await shelf.changeReadings(pack, change);
  } catch (e) {
    shelf.notices.say(explain(e), kind: NoticeKind.error);
  }
}

/// What the witnesses do with the words of the edition.
enum _Has { words, nothing, gap }

enum _Where { instead, before, after }

class _ReadingDialog extends StatefulWidget {
  const _ReadingDialog(this.pack, this.words, this.reading);

  final Pack pack;
  final (int start, int end)? words;
  final Annotation? reading;

  @override
  State<_ReadingDialog> createState() => _ReadingDialogState();
}

class _ReadingDialogState extends State<_ReadingDialog> {
  Pack get _pack => widget.pack;
  late final Map<String, String> _old = widget.reading?.data ?? const {};
  late final _oldStates = signsIn('${_old['wit'] ?? ''} ${_old['source'] ?? ''}');
  late final _signs = TextEditingController(text: _oldStates.join(' '));
  late final _text = TextEditingController(text: _old['text']);
  late final _note = TextEditingController(text: _old['note']);
  late var _has = switch (_old) {
    {'kind': NoReading.missing} => _Has.gap,
    {'text': ''} => _Has.nothing,
    _ => _Has.words,
  };
  var _where = _Where.instead;

  /// The words of the edition, which can become more than the one that was tapped.
  late final _start = widget.words?.$1 ?? widget.reading!.start;
  late var _end = widget.words?.$2 ?? widget.reading!.end;

  @override
  void initState() {
    super.initState();
    _signs.addListener(_changed);
    _text.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _signs.dispose();
    _text.dispose();
    _note.dispose();
    super.dispose();
  }

  bool get _between => _start == _end || _where != _Where.instead;

  int get _limit => _pack.end(_pack.passageOf(_start));

  ReadingPlace get _place => switch (widget.reading) {
    final a? => ReadingPlace.at(a),
    _ => switch (_where) {
      _Where.instead => ReadingPlace.of(_start, _end),
      _Where.after => ReadingPlace.behind(_pack, _end - 1),
      _ when _start == _pack.start(_pack.passageOf(_start)) => ReadingPlace.before(_start),
      _ => ReadingPlace.behind(_pack, _start - 1),
    },
  };

  /// What is still missing or wrong.
  String? get _signProblem => signsIn(_signs.text).any((s) => problemOfSign(s) != null)
      ? tr('A sign can have letters and numbers, such as M or P66')
      : null;

  bool get _complete =>
      signsIn(_signs.text).isNotEmpty &&
      _signProblem == null &&
      (_text.text.trim().isNotEmpty || !_between && _has != _Has.words);

  void _save() {
    final place = _place, states = signsIn(_signs.text), gone = _oldStates;
    final has = _between ? _Has.words : _has;
    final kind = _old['kind'];
    final reading = OwnReading(
      place,
      has == _Has.words ? _text.text : '',
      states,
      kind: switch (has) {
        _Has.gap => NoReading.missing,
        // Another reading may be of another kind.
        _ when kind != NoReading.missing && _text.text == _old['text'] => kind,
        _ => null,
      },
      note: _note.text,
      by: _old['by'] ?? '',
    );
    Navigator.pop(context, (Pack text) {
      final left = gone.isEmpty ? text : Pack.open(withoutReadings(text, gone, place: place));
      return withReadings(left, [reading]);
    });
  }

  void _remove() {
    final place = _place, states = _oldStates;
    Navigator.pop(context, (Pack text) => withoutReadings(text, states, place: place));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), language = _pack.info.language;
    final fresh = widget.reading == null;
    final known = [
      for (final id in TextStates.of(_pack).states.keys)
        if (!id.contains(' ') && !signsIn(_signs.text).contains(id)) id,
    ];
    return AlertDialog(
      // On the usual one, the fields cannot be seen.
      backgroundColor: Theme.of(context).colorScheme.surface,
      title: Text(fresh ? tr('Add a reading') : tr('Change this reading')),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_end > _start)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _pack.text(_start, _end).trim(),
                      style: readingStyle(context, language, 20, typed: true),
                      textDirection: _pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
                    ),
                  ),
                  if (fresh) ...[
                    IconButton(
                      tooltip: tr('One word less'),
                      icon: const Icon(Icons.remove),
                      onPressed: _pack.writtenWord(_start).$2 >= _end
                          ? null
                          : () => setState(() => _end = _pack.writtenWord(_end - 1).$1),
                    ),
                    IconButton(
                      tooltip: tr('One word more'),
                      icon: const Icon(Icons.add),
                      onPressed: _end >= _limit
                          ? null
                          : () => setState(() => _end = _pack.writtenWord(_end).$2),
                    ),
                  ],
                ],
              ),
            if (fresh) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (final (where, label) in [
                    (_Where.instead, tr('Instead')),
                    (_Where.before, tr('Before')),
                    (_Where.after, tr('After')),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _where == where,
                      onSelected: (_) => setState(() => _where = where),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _signs,
              autofocus: fresh,
              decoration: InputDecoration(
                labelText: tr('Witnesses'),
                helperText: tr('Their signs, with spaces between them'),
                errorText: _signProblem,
              ),
            ),
            if (known.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 6,
                  children: [
                    // The apparatus of a New Testament has hundreds.
                    for (final sign in known.take(12))
                      ActionChip(
                        label: Text(sign),
                        onPressed: () => _signs.text = [...signsIn(_signs.text), sign].join(' '),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            if (!_between) ...[
              Wrap(
                spacing: 6,
                children: [
                  for (final (has, label) in [
                    (_Has.words, tr('Other words')),
                    (_Has.nothing, tr('left out')),
                    (_Has.gap, tr('Lost or illegible')),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _has == has,
                      onSelected: (_) => setState(() => _has = has),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (_between || _has == _Has.words)
              Typed(
                _text,
                languages: [language],
                (direction) => TextField(
                  controller: _text,
                  textDirection: direction,
                  style: readingStyle(context, language, 18, typed: true),
                  decoration: InputDecoration(labelText: tr('What they have')),
                ),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: tr('Note')),
            ),
            const SizedBox(height: 12),
            Text(
              tr(
                'What the edition says stays as it is. Your reading counts where both tell of a witness.',
              ),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        if (!fresh) TextButton(onPressed: _remove, child: Text(tr('Remove'))),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
        FilledButton(onPressed: _complete ? _save : null, child: Text(tr('Save'))),
      ],
    );
  }
}

/// Asks under which sign the transcript called [title] shall stand in the apparatus of [pack]. Null if
/// it shall not.
Future<TextState?> askWitness(BuildContext context, Pack pack, String title) =>
    showDialog(context: context, builder: (_) => _WitnessDialog(pack, title));

class _WitnessDialog extends StatefulWidget {
  const _WitnessDialog(this.pack, this.title);

  final Pack pack;
  final String title;

  @override
  State<_WitnessDialog> createState() => _WitnessDialogState();
}

class _WitnessDialogState extends State<_WitnessDialog> {
  /// The one that was compared before stands under the sign that it got then.
  late final _before = widget.pack.states
      .where((s) => s.collated && s.name == widget.title)
      .firstOrNull;
  late final _sign = TextEditingController(text: _before?.id);
  late final _name = TextEditingController(text: widget.title);

  @override
  void initState() {
    super.initState();
    _sign.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _sign.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sign = _sign.text.trim();
    final known = widget.pack.states.where((s) => s.id == sign).firstOrNull;
    return AlertDialog(
      // On the usual one, the fields cannot be seen.
      backgroundColor: Theme.of(context).colorScheme.surface,
      title: Text(tr('Take over as a witness')),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(
                'All that this text has otherwise is written into the apparatus of "{0}", which can be saved as a TEI file.',
                [widget.pack.info.shownTitle],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sign,
              autofocus: true,
              decoration: InputDecoration(
                labelText: tr('Sign'),
                errorText: sign.isEmpty || problemOfSign(sign) == null
                    ? null
                    : tr('A sign can have letters and numbers, such as M or P66'),
                helperText: known == null ? null : tr('Known already: {0}', [known.label]),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              decoration: InputDecoration(labelText: tr('Name')),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
        FilledButton(
          onPressed: problemOfSign(sign) != null
              ? null
              : () => Navigator.pop(
                  context,
                  TextState(
                    sign,
                    kind: known?.kind ?? StateKind.witness,
                    name: _name.text.trim().isEmpty ? null : _name.text.trim(),
                    siglum: known?.siglum,
                    base: known?.base,
                    collated: true,
                    sourceLinks: known?.sourceLinks ?? const [],
                  ),
                ),
          child: Text(tr('Take over')),
        ),
      ],
    );
  }
}
