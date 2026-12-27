part of '../details.dart';

/// The optional auxiliary pack comes from the already pinned source archive.
class _WrootSources extends StatefulWidget {
  const _WrootSources({super.key, required this.chunk, required this.language});

  final String chunk, language;

  @override
  State<_WrootSources> createState() => _WrootSourcesState();
}

class _WrootSourcesState extends State<_WrootSources> {
  Future<Pack>? _index;
  var _limit = 12;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    if (shelf.forStore || storeBuild) return const SizedBox.shrink();
    final entry = catalogue.where((e) => e.info().id == wrootEvidenceId).firstOrNull;
    if (entry == null) return const SizedBox.shrink();
    if (!shelf.has(wrootEvidenceId)) {
      _index = null;
      return TextButton.icon(
        icon: const Icon(Icons.download_outlined),
        label: Text(tr('Download source index ({0})', [entry.size])),
        onPressed: shelf.downloads.containsKey(wrootEvidenceId)
            ? null
            : () async {
                await getEntry(shelf, entry);
                if (mounted) setState(() {});
              },
      );
    }
    return FutureBuilder<Pack>(
      future: _index ??= shelf.open(wrootEvidenceId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton(
            onPressed: () => setState(() => _index = null),
            child: Text(tr('Could not open source index. Try again')),
          );
        }
        final pack = snapshot.data;
        if (pack == null) return const LinearProgressIndicator();
        final evidence = WrootEvidence.of(pack);
        final outgoing = evidence.outgoing(widget.chunk),
            incoming = evidence.incoming(widget.chunk);
        Widget row(Annotation a, {required bool destination}) {
          final data = a.data;
          final place = WrootEvidence.place(a, destination: destination, language: widget.language);
          return ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(data['raw_text'] ?? data['raw'] ?? ''),
            subtitle: Text(
              [
                ?data['class'],
                ?data['author'],
                ?data['work'],
                ?data['normalized_target'],
                ?data['locus'],
                ?data['resolution'],
                if (!destination) ?data['chunk_id'],
                if ((data['anchor_label'] ?? data['note']) case final label?) 'note $label',
              ].join(' · '),
            ),
            trailing: place == null ? null : const Icon(Icons.chevron_right),
            onTap: place == null ? null : () => openReader(context, place.id, ref: place.ref),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('Source index suggestions, not independently verified citations.')),
            TextButton.icon(
              icon: const Icon(Icons.search),
              label: Text(tr('Search source index')),
              onPressed: () async {
                final location = await showDialog<({String id, String ref})>(
                  context: context,
                  builder: (_) => _WrootIndexSearch(evidence: evidence, language: widget.language),
                );
                if (location != null && context.mounted) {
                  await openReader(context, location.id, ref: location.ref);
                }
              },
            ),
            TextButton(
              onPressed: () => openReader(context, wrootEvidenceId, ref: widget.chunk),
              child: Text(tr('Open searchable index')),
            ),
            if (outgoing.isNotEmpty)
              SectionTitle(tr('Outgoing references ({0})', [outgoing.length])),
            for (final a in outgoing.take(_limit)) row(a, destination: true),
            if (incoming.isNotEmpty) SectionTitle(tr('Source backlinks ({0})', [incoming.length])),
            for (final a in incoming.take(_limit)) row(a, destination: false),
            if (incoming.length > _limit || outgoing.length > _limit)
              TextButton(
                onPressed: () => setState(() => _limit += 24),
                child: Text(tr('Show more')),
              ),
            if (incoming.isEmpty && outgoing.isEmpty)
              Text(tr('No source index rows for this chunk.')),
          ],
        );
      },
    );
  }
}

/// Searches the offline evidence ledger without changing or interpreting its
/// source resolutions. Returning a row opens the admitted source chunk.
class _WrootIndexSearch extends StatefulWidget {
  const _WrootIndexSearch({required this.evidence, required this.language});

  final WrootEvidence evidence;
  final String language;

  @override
  State<_WrootIndexSearch> createState() => _WrootIndexSearchState();
}

class _WrootIndexSearchState extends State<_WrootIndexSearch> {
  static const _pageSize = 50;
  var _query = '', _author = '', _work = '', _table = '';
  var _appliedQuery = '', _appliedAuthor = '', _appliedWork = '', _appliedTable = '';
  var _offset = 0;
  late var _result = widget.evidence.search(limit: _pageSize);

  var _busy = false;

  Future<void> _search({int? offset}) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      if (offset == null) {
        _appliedQuery = _query;
        _appliedAuthor = _author;
        _appliedWork = _work;
        _appliedTable = _table;
      }
    });
    final next = offset ?? 0;
    try {
      final result = await widget.evidence.searchAsync(
        query: _appliedQuery,
        author: _appliedAuthor,
        work: _appliedWork,
        table: _appliedTable.isEmpty ? null : _appliedTable,
        offset: next,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _offset = next;
        _result = result;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: SizedBox(
      width: 640,
      height: 640,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('Search source index'), style: Theme.of(context).textTheme.titleLarge),
            Expanded(
              child: ListView(
                children: [
                  TextField(
                    decoration: InputDecoration(labelText: tr('Search')),
                    onChanged: (value) => _query = value,
                    onSubmitted: (_) => _search(),
                  ),
                  TextField(
                    decoration: InputDecoration(labelText: tr('Author')),
                    onChanged: (value) => _author = value,
                    onSubmitted: (_) => _search(),
                  ),
                  TextField(
                    decoration: InputDecoration(labelText: tr('Work')),
                    onChanged: (value) => _work = value,
                    onSubmitted: (_) => _search(),
                  ),
                  DropdownButton<String>(
                    value: _table,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(value: '', child: Text(tr('All'))),
                      DropdownMenuItem(value: 'citation', child: Text(tr('Citations'))),
                      DropdownMenuItem(value: 'authority', child: Text(tr('Authorities'))),
                    ],
                    onChanged: (value) => setState(() => _table = value ?? ''),
                  ),
                  FilledButton(
                    onPressed: _busy ? null : () => _search(),
                    child: Text(tr('Search')),
                  ),
                  if (_busy) const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  Text(tr('Source index suggestions, not independently verified citations.')),
                  Text(tr('{0} source index matches', [_result.total])),
                  for (final a in _result.rows)
                    ListTile(
                      dense: true,
                      title: Text(a.data['raw_text'] ?? a.data['raw'] ?? ''),
                      subtitle: Text(
                        [
                          ?a.data['chunk_id'],
                          ?a.data['class'],
                          ?a.data['author'],
                          ?a.data['work'],
                          ?a.data['locus'],
                          ?a.data['normalized_target'],
                          ?a.data['resolution'],
                        ].join(' · '),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        final place = WrootEvidence.place(
                          a,
                          destination: false,
                          language: widget.language,
                        );
                        if (place != null) Navigator.pop(context, place);
                      },
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: tr('Previous results'),
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _busy || _offset == 0
                      ? null
                      : () => _search(offset: _offset - _pageSize),
                ),
                Text(_result.total == 0 ? '0' : '${_offset + 1}–${_offset + _result.rows.length}'),
                IconButton(
                  tooltip: tr('Next results'),
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _busy || _offset + _result.rows.length >= _result.total
                      ? null
                      : () => _search(offset: _offset + _pageSize),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
