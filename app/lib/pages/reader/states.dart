part of '../reader_page.dart';

/// Lists the manuscripts, hands, stages and scholars whose text an edition gives. Closes with the
/// id of the text of the one that is chosen.
class _StateChoice extends StatelessWidget {
  const _StateChoice({required this.pack, required this.shown, required this.controller});

  final Pack pack;

  /// The ids of the texts that stand beside it already.
  final Set<String> shown;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final all = TextStates.of(pack), mentions = all.mentions.entries.toList();
    final theme = Theme.of(context);
    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 0, 16, 40),
      itemCount: mentions.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(tr('Whose text shall stand beside it?')),
              Text(
                tr(
                  'The text of each is made from what this edition notes. Colour shows where it differs, '
                  'grey where the edition does not say what it has.',
                ),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
            ],
          );
        }
        final MapEntry(key: id, value: places) = mentions[i - 1];
        final state = all.states[id]!, own = stateId(pack.info.id, id);
        return ListTile(
          contentPadding: EdgeInsets.zero,
          selected: shown.contains(own),
          title: Text(stateLabel(id, state.label)),
          subtitle: Text(
            [
              switch (state.kind) {
                StateKind.witness => tr('Witness'),
                StateKind.hand => tr('Hand'),
                StateKind.stage => tr('Stage of the text'),
                StateKind.editor => tr('Editor'),
              },
              tr('{0} places', [grouped(places)]),
            ].join(' · '),
          ),
          trailing: shown.contains(own) ? const Icon(Icons.check) : null,
          onTap: () => Navigator.pop(context, own),
        );
      },
    );
  }
}
