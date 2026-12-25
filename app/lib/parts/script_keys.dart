import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../words/words.dart';

/// The letters of a script, where they are on the usual keyboards. Those other
/// than Greek are the layouts of crisp-diacritics. They have no marks, because
/// the search ignores points and vowel signs.
enum _Keys {
  greek('grc', ['ςερτυθιοπ', 'ασδφγηξκλ', 'ζχψωβνμ']),
  hebrew('hbo', ['קראטוןםפ', 'שדגכעיחלךף', 'זסבהנמצתץ']),
  arabic('ar', ['ضصثقفغعهخحجد', 'شسيبلاتنمكط', 'ئءؤرىةوزظذ', 'أإآٱ']),
  persian('fa', ['ضصثقفغعهخحجچ', 'شسیبلاتنمکگ', 'ظطژزرذدپوئ', 'آأؤةء']),
  urdu('ur', ['قوعرتےءیہپ', 'اسدفگحجکل', 'زشچطبنمھئژ', 'ٹڈڑںآصضثخذغظ']),
  ottoman('ota', ['قذهرتیصعطپغح', 'اسدفگژکلشض', 'زخجوبنمثچڭ', 'ظءأؤآةئ']),
  syriac('syc', ['ܨܩܦܥܗܚܓܕܪܘܙ', 'ܫܣܝܒܠܐܬܢܡܟܛ']),
  coptic('cop', ['ⲑⲱⲉⲣⲧⲯⲩⲓⲟⲡϣ', 'ⲁⲥⲇϥⲅϩϫⲕⲗϧ', 'ⲍⲝⲭⲫⲃⲛⲙϭϯⲏ']);

  const _Keys(this.language, this.rows);

  final String language;
  final List<String> rows;

  String get title => trLanguage(switch (this) {
    greek => 'el',
    hebrew => 'he',
    syriac => 'syr',
    _ => language,
  });

  static _Keys? of(String language) => switch (language.split('-').first) {
    'grc' || 'el' => greek,
    'hbo' || 'he' || 'arc' || 'yi' => hebrew,
    'ar' => arabic,
    'fa' => persian,
    'ur' => urdu,
    'ota' => ottoman,
    'syc' || 'syr' => syriac,
    'cop' => coptic,
    _ => null,
  };
}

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

/// Opens keys for scripts that the user's own keyboard may lack.
class ScriptKeysButton extends StatelessWidget {
  const ScriptKeysButton._(this.controller, this._scripts);

  /// The button, if one of [languages] is written in such a script.
  static Widget? forLanguages(TextEditingController controller, Iterable<String> languages) {
    final scripts = {for (final l in languages) ?_Keys.of(l)};
    return scripts.isEmpty ? null : ScriptKeysButton._(controller, scripts.toList());
  }

  final TextEditingController controller;
  final List<_Keys> _scripts;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr('Screen keyboard'),
    icon: const Icon(Icons.keyboard_outlined),
    onPressed: () => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ScriptKeysSheet(controller: controller, scripts: _scripts),
    ),
  );
}

class _ScriptKeysSheet extends StatefulWidget {
  const _ScriptKeysSheet({required this.controller, required this.scripts});

  final TextEditingController controller;
  final List<_Keys> scripts;

  @override
  State<_ScriptKeysSheet> createState() => _ScriptKeysSheetState();
}

class _ScriptKeysSheetState extends State<_ScriptKeysSheet> {
  final _beta = TextEditingController();
  late _Keys _keys = widget.scripts.first;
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
          padding: const EdgeInsets.symmetric(vertical: 10),
          minimumSize: const Size(0, 44),
        ),
        onPressed: onTap,
        child: Text(
          label,
          semanticsLabel: name,
          style: readingStyle(context, _keys.language, size, typed: true).copyWith(height: 1),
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
            Wrap(
              spacing: 8,
              children: [
                for (final keys in widget.scripts) ...[
                  ChoiceChip(
                    label: Text(keys.title),
                    selected: keys == _keys && !_betaMode,
                    onSelected: (_) => setState(() {
                      _keys = keys;
                      _betaMode = false;
                    }),
                  ),
                  if (keys == _Keys.greek)
                    ChoiceChip(
                      label: Text(tr('Beta Code')),
                      selected: _betaMode,
                      onSelected: (_) => setState(() {
                        _keys = keys;
                        _betaMode = true;
                      }),
                    ),
                ],
              ],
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
              for (final row in _keys.rows)
                Row(
                  // As on a real keyboard, also for scripts written from the right.
                  textDirection: TextDirection.ltr,
                  children: [for (final ch in row.split('')) _key(ch, () => _insert(ch))],
                ),
              if (_keys == _Keys.greek) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    for (final (mark, face, name) in _marks)
                      _key(face, () => _addMark(mark), size: 20, name: name),
                  ],
                ),
              ],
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
