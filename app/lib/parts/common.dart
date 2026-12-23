import 'package:material_ui/material_ui.dart';

import 'status_bar.dart';

/// A page with a readable width and a heading.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.title, required this.children, this.actions});

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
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

/// [n] with its thousands set apart.
String grouped(int n) => '$n'.replaceAllMapped(RegExp(r'\d(?=(\d{3})+$)'), (m) => '${m[0]},');
