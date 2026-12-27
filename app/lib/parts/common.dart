import 'dart:math';

import 'package:folio_core/folio_core.dart' show TextStates;
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';
import 'status_bar.dart';

/// A page with a readable width and a heading.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.title, required this.children, this.actions});

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      // The main pages stand inside another scaffold, which has the bar.
      bottomNavigationBar: Scaffold.maybeOf(context) == null ? const StatusBar() : null,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 48), children: children),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 6),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ),
  );
}

/// A message in place of a result.
class Message extends StatelessWidget {
  const Message(this.text, {super.key, this.icon = Icons.info_outline});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

/// Edition and licence below something quoted from a text.
class Credit extends StatelessWidget {
  const Credit(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

/// Name and licence in one line, and a button for everything else that is to be
/// said about the source. A licence such as CC BY allows that: the credit may
/// stand where a link leads, as long as it is plain whose work this is.
class ShortCredit extends StatelessWidget {
  const ShortCredit(this.text, {super.key, required this.onMore});

  final String text;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
      IconButton(
        tooltip: tr('Credit and licence'),
        icon: const Icon(Icons.copyright, size: 15),
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        visualDensity: VisualDensity.compact,
        onPressed: onMore,
      ),
    ],
  );
}

/// Shows [future] with waiting and failure handled.
class Later<T> extends StatelessWidget {
  const Later(this.future, this.builder, {super.key, required this.explain});

  final Future<T> future;
  final Widget Function(T value) builder;
  final String Function(Object error) explain;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, s) {
      if (s.hasError) return Message(explain(s.error!), icon: Icons.error_outline);
      if (!s.hasData) {
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      return builder(s.data as T);
    },
  );
}

/// One of several, in little space: a button with the choice, which opens the
/// list. For more than a few, or where a row of buttons would push the text away.
class ChoiceMenu<T> extends StatelessWidget {
  const ChoiceMenu({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.icon,
    this.hint,
  });

  /// What is chosen here, for the tooltip and screen readers.
  final String label;
  final List<(T, String)> options;
  final T value;

  /// Null while nothing can be chosen.
  final ValueChanged<T>? onChanged;
  final IconData? icon;

  /// Stands on the button while [value] is none of the [options].
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final chosen = options.where((o) => o.$1 == value).firstOrNull?.$2 ?? hint ?? label;
    return MenuAnchor(
      style: MenuStyle(
        maximumSize: WidgetStatePropertyAll(Size(360, MediaQuery.sizeOf(context).height * 0.6)),
      ),
      menuChildren: [
        for (final (option, name) in options)
          MenuItemButton(
            leadingIcon: Icon(
              Icons.check,
              size: 18,
              color: option == value ? null : Colors.transparent,
            ),
            onPressed: onChanged == null ? null : () => onChanged!(option),
            child: MenuText(name),
          ),
      ],
      builder: (context, menu, _) => Tooltip(
        message: label,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsetsDirectional.only(start: 12, end: 6),
            minimumSize: const Size(0, 40),
          ),
          onPressed: onChanged == null ? null : () => menu.isOpen ? menu.close() : menu.open(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon case final icon?) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
              Flexible(child: Text(chosen, overflow: TextOverflow.ellipsis)),
              const Icon(Icons.arrow_drop_down, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// A switch between two or three views of a page. Large letters on a phone would
/// break its words, so that it is a menu there.
class ViewSwitch<T extends Object> extends StatelessWidget {
  const ViewSwitch({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Every part is as wide as the widest one.
      final style = Theme.of(context).textTheme.labelLarge;
      var widest = 0.0;
      for (final (_, name) in options) {
        final painter = TextPainter(
          text: TextSpan(text: name, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        widest = max(widest, painter.width);
        painter.dispose();
      }
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: (widest + 26) * options.length > box.maxWidth
            ? ChoiceMenu<T>(label: label, options: options, value: value, onChanged: onChanged)
            : SegmentedButton<T>(
                showSelectedIcon: false,
                segments: [
                  for (final (option, name) in options)
                    ButtonSegment(value: option, label: Text(name)),
                ],
                selected: {value},
                onSelectionChanged: (chosen) => onChanged(chosen.single),
              ),
      );
    },
  );
}

/// The name of an entry of a menu. A long one goes on in the next line, and is
/// not cut off by the menu.
class MenuText extends StatelessWidget {
  const MenuText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: min(290, MediaQuery.sizeOf(context).width - 90)),
    child: Text(text),
  );
}

/// A button in the bar of a page: with its name where there is room, and only
/// its sign on a phone.
class BarAction extends StatelessWidget {
  const BarAction({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.room = 600,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// The width of the window from which on the name is shown, in letters of the
  /// usual size. Larger letters need more.
  final double room;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.sizeOf(context).width < MediaQuery.textScalerOf(context).scale(room)
      ? IconButton(tooltip: label, icon: Icon(icon), onPressed: onPressed)
      : TextButton.icon(onPressed: onPressed, icon: Icon(icon, size: 18), label: Text(label));
}

/// What to call the state [id], whose own name is [label].
String stateLabel(String id, String label) => switch (id) {
  TextStates.first => tr('Before all changes'),
  TextStates.last => tr('After all changes'),
  _ => label,
};
