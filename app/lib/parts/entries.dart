import 'package:flutter/gestures.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'cited_place.dart';
import 'common.dart';

/// Runs one of the commands that the command line and assistants use too.
Future<Json> runCommand(Shelf shelf, String name, Json arguments) =>
    commands.firstWhere((c) => c.name == name)(shelf, arguments);

/// Dictionary articles; long ones open on request.
class Entries extends StatelessWidget {
  const Entries(this.entries, {super.key});

  final List<Json> entries;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Json>>{};
    for (final entry in entries) {
      (groups[entry['dictionary'] as String] ??= []).add(entry);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : 640.0;
        final paired = groups.length > 1 && width >= 660;
        return Wrap(
          spacing: 20,
          children: [
            for (final group in groups.values)
              SizedBox(
                width: paired ? (width - 20) / 2 : width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final e in group) _Entry(e, key: ObjectKey(e))],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Entry extends StatefulWidget {
  const _Entry(this.entry, {super.key});

  final Json entry;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  bool _open = false;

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
            style: TextStyle(color: color),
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
    final style = readingStyle(context, 'en', shelf.textSize * 0.88);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            e['headword'] as String,
            style: readingStyle(context, info.language, shelf.textSize * 1.15),
          ),
          Text(info.shownTitle, style: Theme.of(context).textTheme.bodySmall),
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
          SelectableText.rich(_linked(long && !_open ? _cut(text, 380) : text.length, style)),
          if (long)
            TextButton(
              onPressed: () => setState(() => _open = !_open),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(_open ? tr('Show less') : tr('Show the whole article')),
            ),
          if (_open || !long) Credit('${e['attribution']}'),
        ],
      ),
    );
  }

  static int _cut(String text, int near) {
    final space = text.lastIndexOf(RegExp(r'\s'), near);
    return space < near ~/ 2 ? near : space;
  }
}
