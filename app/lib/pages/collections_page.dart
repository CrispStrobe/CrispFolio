import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/offers.dart';
import '../parts/status_bar.dart';

/// The collections whose servers this app can reach.
final List<Collection> collectionsHere = [
  for (final c in collections)
    if (!kIsWeb || !c.closedToBrowsers) c,
];

/// Leads to the works of a collection, or of all.
class CollectionTile extends StatelessWidget {
  const CollectionTile(this.collection, {super.key});

  final Collection? collection;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: collection == null ? const Icon(Icons.search) : null,
    title: Text(collection?.title ?? 'Search in all collections'),
    subtitle: Text(collection?.about ?? 'Thousands of works, each to be downloaded alone'),
    trailing: const Icon(Icons.chevron_right),
    onTap: () =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => CollectionsPage(collection: collection))),
  );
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

  Future<_Listed> _load() async => [
    for (final c in widget.collection == null ? collectionsHere : [widget.collection!])
      (c, await worksOf(c)),
  ];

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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.collection?.title ?? 'Collections')),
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
                decoration: const InputDecoration(
                  labelText: 'Author, title or edition',
                  prefixIcon: Icon(Icons.search),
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

  Widget _list(BuildContext context, _Listed all) {
    const sides = EdgeInsets.symmetric(horizontal: 20);
    if (widget.collection == null && _query.trim().isEmpty) {
      return ListView(
        padding: sides,
        children: [
          for (final (c, works) in all)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(c.title),
              subtitle: Text('${c.about}. ${grouped(works.length)} works'),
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
            from: widget.collection == null ? c.title : null,
          );
        }
        if (found.isEmpty) return const Message('Nothing found', icon: Icons.search_off);
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            [
              '${grouped(found.length)} ${found.length == 1 ? 'work' : 'works'}',
              if (widget.collection case final c?) ...[c.about, c.credit],
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        );
      },
    );
  }
}
