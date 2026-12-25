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
            // Long names go on in the next line, and are not cut off by the menu.
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 290),
              child: Text(name),
            ),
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

/// A button in the bar of a page: with its name where there is room, and only
/// its sign on a phone.
class BarAction extends StatelessWidget {
  const BarAction({super.key, required this.icon, required this.label, this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => MediaQuery.sizeOf(context).width < 600
      ? IconButton(tooltip: label, icon: Icon(icon), onPressed: onPressed)
      : TextButton.icon(onPressed: onPressed, icon: Icon(icon, size: 18), label: Text(label));
}
