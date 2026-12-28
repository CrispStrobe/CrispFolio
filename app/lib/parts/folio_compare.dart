part of 'folio_scan.dart';

/// Compares two folios of one witness or folios from two installed witnesses.
class FolioComparisonPage extends StatefulWidget {
  const FolioComparisonPage({
    super.key,
    required this.pack,
    required this.passage,
    this.pages,
    this.witness,
    this.witnessPages,
    this.witnessPassage,
    this.localImages = const {},
    this.imageProviderBuilder,
  });

  final Pack pack;
  final int? passage;
  final List<FolioPage>? pages;
  final Pack? witness;
  final List<FolioPage>? witnessPages;
  final int? witnessPassage;
  final Map<String, Uint8List> localImages;
  final ImageProvider? Function(FolioPage page, Uint8List? localBytes)? imageProviderBuilder;

  @override
  State<FolioComparisonPage> createState() => _FolioComparisonPageState();
}

class _FolioComparisonPageState extends State<FolioComparisonPage> {
  final _primary = GlobalKey<_FolioScanViewState>();
  var _secondary = GlobalKey<_FolioScanViewState>();
  late final _pages = widget.pages ?? folioPagesOf(widget.pack);
  late int _passage = widget.passage ?? -1;
  late String _witnessId = widget.witness?.info.id ?? widget.pack.info.id;
  late int? _otherPassage =
      widget.witnessPassage ?? (widget.witness == null ? _neighbouringPassage : -1);
  Future<({Pack pack, List<FolioPage> pages, int passage})>? _loading;
  bool _linked = true;
  bool _hasChangedWitness = false;

  int get _neighbouringPassage {
    if (_pages.isEmpty) return 0;
    final current = folioIndexForPassage(_pages, _passage);
    final next = current < _pages.length - 1 ? current + 1 : math.max(0, current - 1);
    return _pages[next].firstPassage;
  }

  List<PackInfo> _witnesses(Shelf? shelf) {
    final base = widget.pack.info;
    final available = <String, PackInfo>{
      if (widget.witness case final witness? when witness.info.id != base.id)
        witness.info.id: witness.info,
      for (final info in shelf?.packs ?? const <PackInfo>[])
        if (info.id != base.id &&
            info.language.split('-').first == base.language.split('-').first &&
            !Shelf.isMachine(info.id) &&
            isSameWork(base, info))
          info.id: info,
    };
    return available.values.toList()..sort((a, b) => a.shownTitle.compareTo(b.shownTitle));
  }

  void _chooseWitness(Shelf? shelf, String id) {
    if (id == _witnessId) return;
    setState(() {
      _witnessId = id;
      _secondary = GlobalKey<_FolioScanViewState>();
      _hasChangedWitness = true;
      _otherPassage = id == widget.pack.info.id ? _neighbouringPassage : null;
      _loading = id == widget.pack.info.id || id == widget.witness?.info.id
          ? null
          : () async {
              final pack = await shelf!.openTransient(id);
              final pages = folioPagesOf(pack);
              return (pack: pack, pages: pages, passage: pages.firstOrNull?.firstPassage ?? 0);
            }();
    });
  }

  void _linkFrom(GlobalKey<_FolioScanViewState> destination, _ScanPosition position) {
    if (_linked) destination.currentState?._setPosition(position, notify: false);
  }

  void _toggleLinked() {
    setState(() => _linked = !_linked);
    if (_primary.currentState case final primary? when _linked) {
      _linkFrom(_secondary, primary._position);
    }
  }

  Widget _pane({
    required Pack pack,
    required List<FolioPage> pages,
    required int passage,
    required bool primary,
  }) {
    final sameWitness = pack.info.id == widget.pack.info.id;
    final focus = primary
        ? widget.passage
        : _hasChangedWitness
        ? null
        : widget.witnessPassage;
    final title = Theme.of(context).textTheme.labelLarge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            pack.info.shownTitle,
            style: title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: FolioScanView._comparison(
            key: primary ? _primary : _secondary,
            pack: pack,
            pages: pages,
            currentPassage: passage,
            localImages: sameWitness ? widget.localImages : const {},
            imageProviderBuilder: widget.imageProviderBuilder,
            focusOnOpen: widget.witness != null && focus != null,
            initialPosition: !primary && _hasChangedWitness
                ? () => _linked ? _primary.currentState?._position : null
                : null,
            onViewChange: (position) => _linkFrom(primary ? _secondary : _primary, position),
            onSelectPassage: (passage) => setState(() {
              if (primary) {
                _passage = passage;
              } else {
                _otherPassage = passage;
              }
            }),
          ),
        ),
      ],
    );
  }

  Widget _otherPane() {
    if (_loading case final loading?) {
      return FutureBuilder(
        key: ValueKey(loading),
        future: loading,
        builder: (_, snapshot) {
          if (snapshot.hasError) return Center(child: Text(explain(snapshot.error!)));
          final data = snapshot.data;
          if (data == null) return const Center(child: CircularProgressIndicator());
          return _pane(
            pack: data.pack,
            pages: data.pages,
            passage: _otherPassage ?? data.passage,
            primary: false,
          );
        },
      );
    }
    final witness = widget.witness;
    final other = _witnessId == witness?.info.id ? witness! : widget.pack;
    return _pane(
      pack: other,
      pages: other == widget.pack ? _pages : _witnessPages,
      passage: _otherPassage ?? _witnessPages.firstOrNull?.firstPassage ?? 0,
      primary: false,
    );
  }

  late final _witnessPages =
      widget.witnessPages ??
      (widget.witness == null ? const <FolioPage>[] : folioPagesOf(widget.witness!));

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    final shelf = ShelfScope.maybeOf(context);
    final witnesses = _witnesses(shelf);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Compare folio scans')),
        actions: [
          IconButton(
            tooltip: tr('Link zoom and pan'),
            isSelected: _linked,
            icon: const Icon(Icons.link_off),
            selectedIcon: const Icon(Icons.link),
            onPressed: _toggleLinked,
          ),
          if (witnesses.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: tr('Choose comparison witness'),
              icon: const Icon(Icons.swap_horiz),
              initialValue: _witnessId,
              onSelected: (id) => _chooseWitness(shelf, id),
              itemBuilder: (_) => [
                PopupMenuItem(value: widget.pack.info.id, child: Text(tr('Same witness'))),
                for (final witness in witnesses)
                  PopupMenuItem(value: witness.id, child: Text(witness.shownTitle)),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (_, constraints) {
            final wide = constraints.maxWidth >= 600;
            return Flex(
              direction: wide ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _pane(pack: widget.pack, pages: _pages, passage: _passage, primary: true),
                ),
                if (wide) const VerticalDivider(width: 1) else const Divider(height: 1),
                Expanded(child: _otherPane()),
              ],
            );
          },
        ),
      ),
    );
  }
}
