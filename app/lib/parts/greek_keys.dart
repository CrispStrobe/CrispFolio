import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../words/words.dart';

const _rows = ['ςερτυθιοπ', 'ασδφγηξκλ', 'ζχψωβνμ'];

/// Each mark, how it looks alone, and its name for screen readers.
List<(String, String, String)> get _marks => [
  ('\u0313', '\u1FBF', tr('Smooth breathing')),
  ('\u0314', '\u1FFE', tr('Rough breathing')),
  ('\u0301', '\u1FFD', tr('Acute')),
  ('\u0300', '\u1FEF', tr('Grave')),
  ('\u0342', '\u1FC0', tr('Circumflex')),
  ('\u0308', '\u00A8', tr('Diaeresis')),
  ('\u0345', '\u037A', tr('Iota subscript')),
];

/// Of each group a letter has only one. They are written in this order: a
/// breathing before the accent, whichever was typed first.
const _markGroups = [
  {'\u0313', '\u0314', '\u0308'},
  {'\u0301', '\u0300', '\u0342'},
  {'\u0345'},
];

bool _isMark(String ch) => RegExp(r'\p{M}', unicode: true).hasMatch(ch);

int _place(String mark) => _markGroups.indexWhere((g) => g.contains(mark));

class GreekKeysButton extends StatelessWidget {
  const GreekKeysButton({super.key, required this.controller});

  /// The button, if one of [languages] is Greek.
  static Widget? unlessForeign(TextEditingController controller, Iterable<String> languages) =>
      languages.any((l) => const {'grc', 'el'}.contains(l.split('-').first))
      ? GreekKeysButton(controller: controller)
      : null;

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr('Greek keyboard'),
    icon: const Icon(Icons.keyboard_outlined),
    onPressed: () => showGreekKeys(context, controller),
  );
}

Future<void> showGreekKeys(BuildContext context, TextEditingController controller) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _GreekKeysSheet(controller: controller),
    );

class _GreekKeysSheet extends StatefulWidget {
  const _GreekKeysSheet({required this.controller});

  final TextEditingController controller;

  @override
  State<_GreekKeysSheet> createState() => _GreekKeysSheetState();
}

class _GreekKeysSheetState extends State<_GreekKeysSheet> {
  final _beta = TextEditingController();
  bool _betaMode = false;
  String _preview = '';

  @override
  void dispose() {
    _beta.dispose();
    super.dispose();
  }

  TextEditingValue get _value {
    final value = widget.controller.value;
    final selection = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    return value.copyWith(selection: selection);
  }

  void _insert(String text) {
    if (text.isEmpty) return;
    final value = _value;
    final selection = value.selection;
    final start = selection.start < 0 ? value.text.length : selection.start;
    final end = selection.end < 0 ? value.text.length : selection.end;
    final next = value.text.replaceRange(start, end, text);
    widget.controller.value = value.copyWith(
      text: next,
      selection: TextSelection.collapsed(offset: start + text.length),
      composing: TextRange.empty,
    );
  }

  void _addMark(String mark) {
    final value = _value;
    final selection = value.selection;
    if (!selection.isCollapsed || selection.start <= 0) {
      _insert(mark);
      return;
    }
    final text = value.text;
    var start = selection.start;
    var i = start;
    while (i > 0 && _isMark(text.substring(i - 1, i))) {
      i--;
    }
    if (i == 0) return;
    final baseStart = i - 1;
    final segment = text.substring(baseStart, start);
    final runes = decompose(segment);
    if (runes.isEmpty) return;
    final base = runes.first;
    final marks = [
      for (final rune in runes.skip(1))
        if (_place(String.fromCharCode(rune)) != _place(mark)) String.fromCharCode(rune),
      mark,
    ]..sort((a, b) => _place(a).compareTo(_place(b)));
    final letter = compose('${String.fromCharCode(base)}${marks.join()}');
    final next = text.replaceRange(baseStart, start, letter);
    widget.controller.value = value.copyWith(
      text: next,
      selection: TextSelection.collapsed(offset: baseStart + letter.length),
      composing: TextRange.empty,
    );
  }

  void _backspace() {
    final value = _value;
    final selection = value.selection;
    if (!selection.isCollapsed) {
      final start = selection.start.clamp(0, value.text.length);
      final end = selection.end.clamp(0, value.text.length);
      final next = value.text.replaceRange(start, end, '');
      widget.controller.value = value.copyWith(
        text: next,
        selection: TextSelection.collapsed(offset: start),
        composing: TextRange.empty,
      );
      return;
    }
    if (selection.start <= 0) return;
    var i = selection.start;
    while (i > 0 && _isMark(value.text.substring(i - 1, i))) {
      i--;
    }
    final from = i > 0 ? i - 1 : 0;
    final next = value.text.replaceRange(from, selection.start, '');
    widget.controller.value = value.copyWith(
      text: next,
      selection: TextSelection.collapsed(offset: from),
      composing: TextRange.empty,
    );
  }

  Widget _key(String label, VoidCallback onTap, {double size = 18, String? name}) => Expanded(
    child: Padding(
      padding: const EdgeInsets.all(2),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          minimumSize: const Size(0, 44),
        ),
        onPressed: onTap,
        child: Text(
          label,
          semanticsLabel: name,
          style: readingStyle(context, 'grc', size).copyWith(height: 1),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(tr('Greek keyboard'))),
                ButtonSegment(value: true, label: Text(tr('Beta Code'))),
              ],
              selected: {_betaMode},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _betaMode = s.single),
            ),
            const SizedBox(height: 12),
            if (_betaMode) ...[
              TextField(
                controller: _beta,
                autofocus: true,
                onChanged: (text) => setState(() => _preview = betaCodeToGreek(text)),
                style: readingStyle(context, 'grc', 19),
                decoration: InputDecoration(
                  labelText: tr('Beta Code'),
                  hintText: 'a)/nqrwpos',
                  suffixIcon: IconButton(
                    tooltip: tr('Insert'),
                    icon: const Icon(Icons.keyboard_return),
                    onPressed: () => _insert(_preview),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _preview.isEmpty ? tr('Beta Code to Greek') : _preview,
                style: readingStyle(context, 'grc', 22),
              ),
            ] else ...[
              for (final row in _rows)
                Row(children: [for (final ch in row.split('')) _key(ch, () => _insert(ch))]),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final (mark, face, name) in _marks)
                    _key(face, () => _addMark(mark), size: 20, name: name),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  _key('␣', () => _insert(' '), name: tr('Space')),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                        onPressed: _backspace,
                        icon: const Icon(Icons.backspace_outlined, size: 20),
                        label: Text(tr('Delete'), style: theme.textTheme.labelLarge),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
