import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/arabic_letters.dart';
import '../data/shelf.dart';
import '../words/words.dart';

final _letter = RegExp(r'\p{L}', unicode: true);
final _rightToLeft = RegExp('[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]');

/// The first letter decides, as on web pages.
TextDirection directionOf(String text) => switch (_letter.firstMatch(text)?[0]) {
  final first? when _rightToLeft.hasMatch(first) => TextDirection.rtl,
  _ => TextDirection.ltr,
};

/// A field for words in any language, which runs the way they are written.
///
/// With Arabic among the [languages] of the words, they can be typed in Latin
/// letters: always if there is no other language, else if the reader wants it.
class Typed extends StatelessWidget {
  const Typed(this.controller, this.field, {super.key, this.languages = const []});

  final TextEditingController controller;
  final Widget Function(TextDirection direction) field;
  final Iterable<String> languages;

  @override
  Widget build(BuildContext context) {
    final widget = ListenableBuilder(
      listenable: controller,
      builder: (_, _) => field(directionOf(controller.text)),
    );
    if (!languages.any(isArabic)) return widget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget,
        ArabicTyping(controller, only: languages.every(isArabic)),
      ],
    );
  }
}

/// Turns Latin letters in a field into Arabic: `mar7aba` into مرحبا. A space
/// takes the likeliest spelling. The others are offered below the field, and
/// what was typed too.
class ArabicTyping extends StatefulWidget {
  const ArabicTyping(this.controller, {super.key, required this.only});

  final TextEditingController controller;

  /// Whether nothing but Arabic can be meant.
  final bool only;

  static final _fields = Expando<_ArabicTypingState>();

  /// Takes the likeliest spelling of a word that still stands in Latin letters
  /// at the end of the field, for when typing ends with something else than a
  /// space.
  static void finish(TextEditingController controller) => _fields[controller]?._finish();

  @override
  State<ArabicTyping> createState() => _ArabicTypingState();
}

/// A word in the field, with the other ways to write it.
typedef _Word = ({int start, String text, String latin, List<String> spellings});

class _ArabicTypingState extends State<ArabicTyping> {
  LatinToArabic? _reader;
  bool _loading = false, _writing = false;
  late TextEditingValue _before = widget.controller.value;
  _Word? _word;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  @override
  void didUpdateWidget(ArabicTyping old) {
    super.didUpdateWidget(old);
    if (old.controller == widget.controller) return;
    old.controller.removeListener(_typed);
    if (ArabicTyping._fields[old.controller] == this) {
      ArabicTyping._fields[old.controller] = null;
    }
    _attach();
  }

  void _attach() {
    ArabicTyping._fields[widget.controller] = this;
    widget.controller.addListener(_typed);
    _before = widget.controller.value;
    _word = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isOn) _load();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_typed);
    if (ArabicTyping._fields[widget.controller] == this) {
      ArabicTyping._fields[widget.controller] = null;
    }
    super.dispose();
  }

  bool get _isOn => widget.only || ShelfScope.of(context).typesArabic;

  Future<void> _load() async {
    if (_loading || _reader != null) return;
    _loading = true;
    try {
      final reader = await ShelfScope.read(context).arabicReader;
      if (!mounted) return;
      _reader = reader;
      _typed();
    } catch (error) {
      if (mounted) ShelfScope.read(context).notices.say(explain(error));
    } finally {
      _loading = false;
    }
  }

  void _typed() {
    final reader = _reader, now = widget.controller.value, before = _before;
    _before = now;
    if (reader == null || _writing || !_isOn) return;
    final caret = now.selection.baseOffset, text = now.text;
    if (!now.selection.isCollapsed || caret < 0) return;

    // One space more, right behind a word
    if (text.length == before.text.length + 1 && caret > 0 && text[caret - 1] == ' ') {
      final word = _latinAt(text, caret - 1);
      if (word != null && before.text == text.replaceRange(caret - 1, caret, '')) {
        // The article and "and" wait for the word that they belong to.
        if (LatinToArabic.joinsNext(word.spellings.first)) {
          _writing = true;
          widget.controller.value = _before = TextEditingValue(
            text: text.replaceRange(caret - 1, caret, ''),
            selection: TextSelection.collapsed(offset: caret - 1),
          );
          _writing = false;
        }
        _write(word, word.spellings.first);
        return;
      }
    }
    final word = _latinAt(text, caret);
    if (word != null) {
      setState(() => _word = word);
    } else if (_word case final last?
        when last.start > text.length || !text.startsWith(last.text, last.start)) {
      setState(() => _word = null);
    }
  }

  /// The word in Latin letters that ends at [end].
  _Word? _latinAt(String text, int end) {
    if (end < text.length && _letter.hasMatch(text[end])) return null;
    final latin = LatinToArabic.wordAtEnd(text.substring(0, end));
    if (latin == null) return null;
    final spellings = [for (final s in _reader!.suggest(latin, limit: 6)) s.text];
    if (spellings.isEmpty) return null;
    return (start: end - latin.length, text: latin, latin: latin, spellings: spellings);
  }

  /// Puts [spelling] in the place of [word] and keeps the others in sight.
  void _write(_Word word, String spelling) {
    final value = widget.controller.value;
    final end = word.start + word.text.length, longer = spelling.length - word.text.length;
    if (word.start < 0 ||
        word.start > value.text.length ||
        !value.text.startsWith(word.text, word.start)) {
      return;
    }
    final caret = value.selection.baseOffset;
    _writing = true;
    widget.controller.value = TextEditingValue(
      text: value.text.replaceRange(word.start, end, spelling),
      selection: TextSelection.collapsed(
        offset: caret >= end ? caret + longer : word.start + spelling.length,
      ),
    );
    _before = widget.controller.value;
    _writing = false;
    setState(
      () =>
          _word = (start: word.start, text: spelling, latin: word.latin, spellings: word.spellings),
    );
  }

  void _finish() {
    final reader = _reader;
    if (reader == null || !_isOn) return;
    final text = widget.controller.text;
    if (_latinAt(text, text.length) case final word?) _write(word, word.spellings.first);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context), word = _isOn ? _word : null;
    if (widget.only && word == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          if (!widget.only)
            FilterChip(
              label: Text(tr('Arabic in Latin letters')),
              tooltip: tr('Type mar7aba or marhaba for مرحبا'),
              selected: shelf.typesArabic,
              onSelected: (v) {
                shelf.typesArabic = v;
                shelf.saveSettings();
              },
            ),
          if (word != null)
            for (final spelling in {...word.spellings, word.latin})
              if (spelling != word.text)
                ActionChip(
                  label: Text(
                    spelling,
                    style: spelling == word.latin ? null : const TextStyle(fontSize: 19),
                  ),
                  onPressed: () => _write(word, spelling),
                ),
        ],
      ),
    );
  }
}
