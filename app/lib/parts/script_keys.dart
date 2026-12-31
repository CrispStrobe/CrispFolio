import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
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
    'hbo' || 'he' || 'arc' || 'yi' || 'jrb' => hebrew,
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
  Widget build(BuildContext context) {
    // Where nothing but Arabic is meant, Latin letters are always read as such.
    final shelf = _scripts.contains(_Keys.arabic) && _scripts.length > 1
        ? context.dependOnInheritedWidgetOfExactType<ShelfScope>()?.notifier
        : null;
    return IconButton(
      tooltip: tr('Screen keyboard'),
      isSelected: shelf?.typesArabic ?? false,
      icon: const Icon(Icons.keyboard_outlined),
      selectedIcon: const Icon(Icons.keyboard),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) =>
            _ScriptKeysSheet(controller: controller, scripts: _scripts, latinArabic: shelf),
      ),
    );
  }
}

class _ScriptKeysSheet extends StatefulWidget {
  const _ScriptKeysSheet({required this.controller, required this.scripts, this.latinArabic});

  final TextEditingController controller;
  final List<_Keys> scripts;

  /// Keeps whether Latin letters are read as Arabic, if that can be chosen.
  final Shelf? latinArabic;

  @override
  State<_ScriptKeysSheet> createState() => _ScriptKeysSheetState();
}

const _keyShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8)));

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

  /// What the keyboard can be. No choice, no button.
  List<Widget> _languages() {
    final beta = widget.scripts.contains(_Keys.greek), shelf = widget.latinArabic;
    if (widget.scripts.length < 2 && !beta) return const [];
    MenuItemButton item(String title, _Keys keys, {bool beta = false}) => MenuItemButton(
      leadingIcon: Icon(
        Icons.check,
        size: 18,
        color: keys == _keys && beta == _betaMode ? null : Colors.transparent,
      ),
      onPressed: () => setState(() {
        _keys = keys;
        _betaMode = beta;
      }),
      child: Text(title),
    );
    return [
      MenuAnchor(
        menuChildren: [
          for (final keys in widget.scripts) ...[
            item(keys.title, keys),
            if (keys == _Keys.greek) item('${keys.title}, ${tr('Beta Code')}', keys, beta: true),
          ],
          if (shelf != null) ...[
            const Divider(height: 9),
            CheckboxMenuButton(
              value: shelf.typesArabic,
              onChanged: (on) {
                shelf
                  ..typesArabic = on!
                  ..saveSettings();
                Navigator.pop(context);
              },
              child: Tooltip(
                message: tr('Type mar7aba or marhaba for مرحبا'),
                child: Text(tr('Arabic in Latin letters')),
              ),
            ),
          ],
        ],
        builder: (context, menu, _) => IconButton(
          tooltip: tr('Choose a keyboard'),
          icon: const Icon(Icons.language),
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      ),
      const SizedBox(width: 4),
    ];
  }

  /// The row with the space bar, which names the keyboard as on phones.
  Widget _bottomRow() => Row(
    children: [
      ..._languages(),
      Expanded(
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), shape: _keyShape),
          onPressed: () => _insert(' '),
          child: Text(
            _betaMode ? tr('Beta Code') : _keys.title,
            semanticsLabel: tr('Space'),
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
      ),
      const SizedBox(width: 4),
      IconButton(
        tooltip: tr('Delete'),
        icon: const Icon(Icons.backspace_outlined),
        onPressed: _backspace,
      ),
    ],
  );

  Widget _key(String label, VoidCallback onTap, {double size = 18, String? name}) => Expanded(
    child: Padding(
      padding: const EdgeInsets.all(2),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 10),
          minimumSize: const Size(0, 44),
          shape: _keyShape,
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
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_betaMode) ...[
              TextField(
                controller: _beta,
                autofocus: true,
                onChanged: (text) => setState(() => _preview = betaCodeToGreek(text)),
                onSubmitted: (_) => _insert(_preview),
                style: readingStyle(context, 'grc', 19, typed: true),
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
                style: readingStyle(context, 'grc', 22, typed: true),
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
            ],
            const SizedBox(height: 4),
            _bottomRow(),
          ],
        ),
      ),
    );
  }
}
