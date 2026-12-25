import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/offers.dart';
import '../parts/status_bar.dart';
import '../words/words.dart';

/// The collections whose servers this app can reach.
final List<Collection> collectionsHere = [
  for (final c in collections)
    if (!kIsWeb || !c.closedToBrowsers || c.alsoMade) c,
];

/// Leads to the works of all collections.
class CollectionsTile extends StatelessWidget {
  const CollectionsTile({super.key});

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.search),
      title: Text(tr('Find a work in the collections')),
      subtitle: Text(
        tr(
          'Perseus, GLAUx, church fathers, papyri, inscriptions and more: '
          'thousands of works, each to be downloaded alone',
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const CollectionsPage())),
    );
  }
}

/// The works of a collection, or of all of them, to search and to download.
class CollectionsPage extends StatefulWidget {
  const CollectionsPage({super.key, this.collection});

  /// Null for all.
  final Collection? collection;

  @override
  State<CollectionsPage> createState() => _CollectionsPageState();
}

typedef _Listed = List<(Collection, List<Work>)>;

class _CollectionsPageState extends State<CollectionsPage> {
  late final Future<_Listed> _all = _load();
  final _field = TextEditingController();
  Timer? _pause;
  String _query = '';

  /// Each index is a file of its own on the web, so they come side by side.
  Future<_Listed> _load() async {
    final loaded = await Future.wait([
      for (final c in widget.collection == null ? collectionsHere : [widget.collection!])
        worksOf(c).then(
          (works) => (
            c,
            storeBuild
                ? [
                    for (final w in works)
                      if (c.entry(w).info().licence.storeSafe) w,
                  ]
                : works,
          ),
        ),
    ]);
    return [
      for (final item in loaded)
        if (item.$2.isNotEmpty) item,
    ];
  }

  @override
  void dispose() {
    _pause?.cancel();
    _field.dispose();
    super.dispose();
  }

  /// Waits for the end of a word, because there are many works to look through.
  void _changed(String text) {
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 250), () => setState(() => _query = text));
  }

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.collection == null ? tr('Collections') : trMessage(widget.collection!.title),
        ),
      ),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: TextField(
                  controller: _field,
                  onChanged: _changed,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: tr('Author, title or edition'),
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: FutureBuilder(
                  future: _all,
                  builder: (context, s) => switch (s) {
                    AsyncSnapshot(:final error?) => Message(
                      explain(error),
                      icon: Icons.error_outline,
                    ),
                    AsyncSnapshot(:final data?) => _list(context, data),
                    _ => const Center(child: CircularProgressIndicator()),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, _Listed all) {
    const sides = EdgeInsets.symmetric(horizontal: 20);
    if (widget.collection == null && _query.trim().isEmpty) {
      return ListView(
        padding: sides,
        children: [
          for (final (c, works) in all)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(trMessage(c.title)),
              subtitle: Text(tr('{0}. {1} works', [trMessage(c.about), grouped(works.length)])),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => CollectionsPage(collection: c))),
            ),
        ],
      );
    }
    final found = [
      for (final (c, works) in all)
        for (final w in worksWith(works, _query)) (c, w),
    ];
    if (widget.collection != null &&
        _query.trim().isEmpty &&
        found.any((item) => item.$2.group != null)) {
      final groups = <String, List<(Collection, Work)>>{};
      for (final item in found) {
        groups.putIfAbsent(item.$2.group ?? '', () => []).add(item);
      }
      final theme = Theme.of(context).textTheme;
      final words = FolioWords.of(context);
      final c = widget.collection!;
      return ListView(
        padding: sides,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              [
                words.plural(found.length, '1 work', '{0} works'),
                words.message(c.about),
                c.credit,
              ].join(' · '),
              style: theme.bodySmall,
            ),
          ),
          for (final MapEntry(key: group, value: works) in groups.entries) ...[
            if (group.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 2),
                child: Text(group, style: theme.titleMedium),
              ),
            for (final (c, w) in works)
              OfferTile(c.entry(w), key: ValueKey(w.id), language: true, note: w.description),
          ],
        ],
      );
    }
    return ListView.builder(
      padding: sides,
      itemCount: found.length + 1,
      itemBuilder: (context, i) {
        if (i > 0) {
          final (c, w) = found[i - 1];
          return OfferTile(
            c.entry(w),
            key: ValueKey(w.id),
            language: true,
            note: w.description,
            from: widget.collection == null ? trMessage(c.title) : null,
          );
        }
        if (found.isEmpty) return Message(tr('Nothing found'), icon: Icons.search_off);
        final words = FolioWords.of(context);
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            [
              words.plural(found.length, '1 work', '{0} works'),
              if (widget.collection case final c?) ...[words.message(c.about), c.credit],
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        );
      },
    );
  }
}
