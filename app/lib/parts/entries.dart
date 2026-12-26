import 'package:flutter/gestures.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'cited_place.dart';
import 'offers.dart';

/// Runs one of the commands that the command line and assistants use too.
Future<Json> runCommand(Shelf shelf, String name, Json arguments) =>
    commands.firstWhere((c) => c.name == name)(shelf, arguments);

/// A place in the text of an article: the id of the dictionary, the article, and
/// where the citation begins.
typedef ArticlePlace = ({String dictionary, String ref, int start});

/// Dictionary articles; long ones open on request.
class Entries extends StatelessWidget {
  const Entries(this.entries, {super.key, this.place});

  final List<Json> entries;

  /// The citation to begin at. Its article is shown as a whole.
  final ArticlePlace? place;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Json>>{};
    for (final entry in entries) {
      (groups[entry['dictionary'] as String] ??= []).add(entry);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : 640.0;
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final minimum = scale > 1 ? 320 * scale : 320.0;
        final paired = groups.length > 1 && width >= 2 * minimum + 20;
        return Wrap(
          spacing: 20,
          children: [
            for (final group in groups.values)
              SizedBox(
                width: paired ? (width - 20) / 2 : width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final e in group)
                      _Entry(
                        e,
                        key: ObjectKey(e),
                        at: e['dictionary'] == place?.dictionary && e['ref'] == place?.ref
                            ? place?.start
                            : null,
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Entry extends StatefulWidget {
  const _Entry(this.entry, {super.key, this.at});

  final Json entry;

  /// Where the citation begins that this article was opened for.
  final int? at;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  late bool _open = widget.at != null;
  final _article = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.at case final at?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(at));
    }
  }

  /// An article may be longer than many screens. Its text is drawn like a field,
  /// which knows where each letter stands.
  void _scrollTo(int at) {
    void look(Element e) {
      if (e case StatefulElement(state: final EditableTextState field)) {
        final line = field.renderEditable.getLocalRectForCaret(TextPosition(offset: at));
        // The lines before it say what the citation is for.
        field.renderEditable.showOnScreen(rect: line.inflate(line.height * 4));
      } else {
        e.visitChildren(look);
      }
    }

    _article.currentContext?.visitChildElements(look);
  }

  /// One for each place that the article cites.
  late final _taps = [
    for (final p in _places)
      TapGestureRecognizer()
        ..onTap = () => showCitedPlace(
          context,
          work: p['work'] as String,
          ref: p['ref'] as String,
          printed: _text.substring(p['start'] as int, p['end'] as int),
          language: ShelfScope.of(context).packs
              .firstWhere((d) => d.id == widget.entry['dictionary'])
              .language,
        ),
  ];

  String get _text => widget.entry['text'] as String;
  List<Json> get _places => (widget.entry['places'] as List? ?? const []).cast();

  @override
  void dispose() {
    for (final t in _taps) {
      t.dispose();
    }
    super.dispose();
  }

  /// The text up to [end], with links to the places that it cites.
  TextSpan _linked(int end, TextStyle style) {
    final color = Theme.of(context).colorScheme.primary;
    final spans = <TextSpan>[];
    var at = 0;
    for (final (i, p) in _places.indexed) {
      final from = p['start'] as int, to = p['end'] as int;
      if (to > end) break;
      spans
        ..add(TextSpan(text: _text.substring(at, from)))
        ..add(
          TextSpan(
            text: _text.substring(from, to),
            style: TextStyle(
              color: color,
              backgroundColor: from == widget.at
                  ? Theme.of(context).colorScheme.secondaryContainer
                  : null,
            ),
            recognizer: _taps[i],
          ),
        );
      at = to;
    }
    spans.add(TextSpan(text: '${_text.substring(at, end)}${end < _text.length ? ' …' : ''}'));
    return TextSpan(style: style, children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final e = widget.entry;
    final id = e['dictionary'] as String;
    final info = shelf.packs.firstWhere((p) => p.id == id);
    final text = _text;
    final long = text.length > 420;
    final arabicBody = id == 'lisan-ar';
    final style = readingStyle(context, arabicBody ? 'ar' : 'en', shelf.textSize * 0.88);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            e['headword'] as String,
            style: readingStyle(context, info.language, shelf.textSize * 1.15),
            textDirection: info.rightToLeft ? TextDirection.rtl : null,
          ),
          Text(
            e['possibleMatch'] == true
                ? tr('Possible match · {0}', [info.shownTitle])
                : info.shownTitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          SourceCredit(info),
          // A long article begins with forms and places. This says first what the word means.
          if (long && e['gloss'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SelectableText(
                e['gloss'] as String,
                style: style.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(height: 6),
          SelectableText.rich(
            key: _article,
            _linked(long && !_open ? cutAt(text, 380) : text.length, style),
            textDirection: arabicBody ? TextDirection.rtl : null,
          ),
          if (long)
            TextButton(
              onPressed: () => setState(() => _open = !_open),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(_open ? tr('Show less') : tr('Show the whole article')),
            ),
        ],
      ),
    );
  }
}

/// The end of the last whole word before [near].
int cutAt(String text, int near) {
  final space = text.lastIndexOf(RegExp(r'\s'), near);
  return space < near ~/ 2 ? near : space;
}
