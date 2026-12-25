import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

/// Asks for a place in the text and returns its passage.
Future<int?> showGoTo(BuildContext context, Pack pack, int current) async =>
    (await showGoToRange(context, pack, current))?.start;

/// Asks for a place or range (e.g. `Ps 51:3-5`) in the text and returns its
/// inclusive `(start, end)` passage indices.
Future<({int start, int end})?> showGoToRange(BuildContext context, Pack pack, int current) =>
    showDialog<({int start, int end})>(
      context: context,
      builder: (_) => _GoTo(pack: pack, current: current),
    );

class _GoTo extends StatefulWidget {
  const _GoTo({required this.pack, required this.current});

  final Pack pack;
  final int current;

  @override
  State<_GoTo> createState() => _GoToState();
}

class _GoToState extends State<_GoTo> {
  late Section? _open = () {
    final outline = widget.pack.outline;
    final here = outline.where((s) => s.first <= widget.current).lastOrNull;
    return here == null || here.sections.isEmpty ? null : here;
  }();
  String? _error;

  void _submit(String ref) {
    if (ref.trim().isEmpty) return;
    final found = widget.pack.resolve(ref);
    if (found.isEmpty) {
      setState(() => _error = tr('"{0}" is not in this text', [ref]));
    } else {
      final explicitRange = ref.contains('-') || ref.contains('–');
      Navigator.pop(context, (
        start: found.first,
        end: explicitRange && found.length > 1 ? found.last : found.first,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.pack.info;
    final bible = info.references == 'bible';
    final outline = widget.pack.outline;
    final open = _open;
    final sections = open?.sections ?? outline;
    return AlertDialog(
      title: open == null
          ? Text(info.shownTitle)
          : Row(
              children: [
                IconButton(
                  tooltip: bible ? tr('All books') : tr('All parts'),
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => setState(() => _open = null),
                ),
                Expanded(child: Text(shownRef(open.name, info.references))),
              ],
            ),
      content: SizedBox(
        width: 520,
        height: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              autofocus: MediaQuery.sizeOf(context).width >= 720,
              textInputAction: TextInputAction.go,
              onSubmitted: _submit,
              decoration: InputDecoration(
                labelText: tr('Go to'),
                hintText: bible ? tr('Mk 1,1 or John 3:16') : widget.pack.refs[widget.current],
                errorText: _error,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in sections)
                      ActionChip(
                        label: Text(open == null ? shownRef(s.name, info.references) : s.name),
                        onPressed: () => s.sections.isEmpty
                            ? Navigator.pop(context, (start: s.first, end: s.first))
                            : setState(() => _open = s),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
