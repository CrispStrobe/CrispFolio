import 'dart:async';
import 'dart:math';

import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/notices.dart' show NoticeKind;
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/edit_reading.dart' show canEditReadings;
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';

/// Whether one reading can have arisen from another at [place].
bool hasOrder(VariationPlace place) =>
    place.group != null &&
    !place.loose &&
    {
          for (final r in place.readings)
            if (r.isText) r.text,
        }.length >
        1;

/// The passage in which [place] stands.
int passageOfPlace(Pack pack, VariationPlace place) =>
    place.passage ?? pack.passageOf(min(place.start, max(0, pack.tokenCount - 1)));

/// Which readings arose from which, at all places of a text or those of one [passage]. The reader can judge
/// otherwise than the edition.
class OrderPage extends StatefulWidget {
  const OrderPage({super.key, required this.pack, this.passage});

  final Pack pack;
  final int? passage;

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  late Pack _pack = widget.pack;
  late List<VariationPlace> _places = _find();

  List<VariationPlace> _find() => [
    for (final p in TextStates.of(_pack).places)
      if (hasOrder(p) && (widget.passage == null || passageOfPlace(_pack, p) == widget.passage)) p,
  ];

  Future<void> _judge(Shelf shelf, VariationPlace place) async {
    final choice = await showDialog<({List<(String, String)>? order})>(
      context: context,
      builder: (_) => _OrderDialog(_pack, place),
    );
    if (choice == null) return;
    try {
      await shelf.changeReadings(_pack, (text) {
        final now = TextStates.of(text).places.firstWhere((p) => p.group == place.group);
        return withDescent(text, now, choice.order);
      });
      final next = await shelf.open(_pack.info.id);
      if (!mounted) return;
      setState(() {
        _pack = next;
        _places = _find();
      });
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context), theme = Theme.of(context), info = _pack.info;
    final own = canEditReadings(shelf, _pack), direction = _directionOf(_pack);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Order of the readings'))),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            itemCount: _places.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(info.shownTitle, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      _places.isEmpty
                          ? tr('The edition gives only one reading here.')
                          : own
                          ? tr(
                              'Touch a place to say which reading arose from which. The family of the witnesses follows your judgement.',
                            )
                          : tr('An arrow leads from a reading to the one that arose from it.'),
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                  ],
                );
              }
              final place = _places[i - 1], order = place.order;
              final arisen = {for (final (young, _) in order) young};
              return InkWell(
                onTap: own ? () => unawaited(_judge(shelf, place)) : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        [
                          shownRef(_pack.refs[passageOfPlace(_pack, place)], info.references),
                          if (ownDescent(_pack, place) != null) tr('your judgement'),
                        ].join(' · '),
                        style: theme.textTheme.labelMedium,
                      ),
                      for (final (young, old) in order)
                        Text(
                          '${_words(old)} → ${_words(young)}',
                          textDirection: direction,
                          style: readingStyle(context, info.language, 17),
                        ),
                      // Those of which nobody says it, and that are not at the beginning of an arrow.
                      if ({
                            for (final r in place.readings)
                              if (r.isText &&
                                  !arisen.contains(r.text) &&
                                  !order.any((o) => o.$2 == r.text))
                                _words(r.text),
                          }
                          case final open when open.isNotEmpty)
                        Text(
                          open.join(' · '),
                          textDirection: direction,
                          style: readingStyle(
                            context,
                            info.language,
                            17,
                          ).copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

String _words(String text) => text.isEmpty ? '–' : text;

TextDirection _directionOf(Pack pack) =>
    pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;

/// Asks for each reading of a place from which other one it arose.
class _OrderDialog extends StatefulWidget {
  const _OrderDialog(this.pack, this.place);

  final Pack pack;
  final VariationPlace place;

  @override
  State<_OrderDialog> createState() => _OrderDialogState();
}

class _OrderDialogState extends State<_OrderDialog> {
  late final _states = TextStates.of(widget.pack);

  /// The readings with different words, that of the edition first.
  late final List<VariantReading> _readings = () {
    final out = <String, VariantReading>{};
    for (final r in [
      ...widget.place.readings,
    ]..sort((a, b) => (a.shown ? 0 : 1) - (b.shown ? 0 : 1))) {
      if (r.isText) out.putIfAbsent(r.text, () => r);
    }
    return out.values.toList();
  }();

  /// From which others each one arose. An edition can name several.
  late final _from = <String, Set<String>>{
    for (final r in _readings)
      r.text: {
        for (final (young, old) in widget.place.order)
          if (young == r.text) old,
      },
  };

  bool _leadsTo(String from, String to) =>
      from == to || _from[from]!.any((older) => _leadsTo(older, to));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), language = widget.pack.info.language;
    final shown = _readings.first;
    return AlertDialog(
      // On the usual one, the fields cannot be seen.
      backgroundColor: theme.colorScheme.surface,
      title: Text(tr('Which reading arose from which?')),
      scrollable: true,
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in _readings) ...[
              Text(
                _words(r.text),
                textDirection: _directionOf(widget.pack),
                style: readingStyle(context, language, 19),
              ),
              if (_who(r) case final who when who.isNotEmpty)
                Text(
                  who,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ChoiceMenu<String?>(
                  label: tr('It arose from'),
                  hint: _from[r.text]!.map(_words).join(' · '),
                  value: switch (_from[r.text]!.toList()) {
                    [] => null,
                    [final one] => one,
                    // None of the choices.
                    _ => '\u0000',
                  },
                  options: [
                    (null, tr('the oldest, or unknown')),
                    for (final o in _readings)
                      if (!_leadsTo(o.text, r.text))
                        (o.text, tr('arose from {0}', [_words(o.text)])),
                  ],
                  onChanged: (from) => setState(() => _from[r.text] = {?from}),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (shown.shown && _readings.skip(1).any((r) => _from[r.text]!.isEmpty))
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => setState(() {
                    for (final r in _readings) {
                      _from[r.text] = {if (r != shown) shown.text};
                    }
                  }),
                  child: Text(tr('All from the text of the edition')),
                ),
              ),
          ],
        ),
      ),
      actions: [
        if (ownDescent(widget.pack, widget.place) != null)
          TextButton(
            onPressed: () => Navigator.pop(context, (order: null)),
            child: Text(tr('As in the edition')),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
        FilledButton(
          onPressed: () => Navigator.pop(context, (
            order: [
              for (final MapEntry(key: young, value: from) in _from.entries)
                for (final old in from) (young, old),
            ],
          )),
          child: Text(tr('Save')),
        ),
      ],
    );
  }

  String _who(VariantReading r) => [
    for (final id in {
      for (final o in widget.place.readings)
        if (o.isText && o.text == r.text) ...o.states,
      if (r.shown) ..._states.silentAt(widget.place),
    })
      if (_states.states[id] case final s?) stateLabel(id, s.sign),
  ].join(' ');
}
