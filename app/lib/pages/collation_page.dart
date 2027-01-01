import 'dart:async';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show stateId, stateMark;
import 'package:folio_tools/folio_tools.dart' show UserError;
import 'package:material_ui/material_ui.dart';

import '../data/notices.dart' show NoticeKind;
import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/edit_reading.dart';
import '../parts/folio_scan.dart';
import '../parts/slices.dart';
import '../parts/status_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'reader_page.dart';

/// Special choice ID for collating a pack's diplomatic `text` layer against
/// its own `edition` layer.
const _selfEditionChoice = ':edition';

String _baseLanguage(String language) {
  final dash = language.indexOf('-');
  return dash < 0 ? language : language.substring(0, dash);
}

bool _isWitness(PackInfo p, PackInfo pack, String packLanguage) =>
    p.id != pack.id &&
    p.references != 'lexicon' &&
    p.references != 'forms' &&
    p.references != crossReferences &&
    (p.references == 'commentary') == (pack.references == 'commentary') &&
    _baseLanguage(p.language) == packLanguage &&
    !Shelf.isMachine(p.id);

/// The texts on [shelf] that can be another witness of the work in [pack]: those
/// in its language. A translation has other words everywhere.
List<PackInfo> _witnesses(Shelf shelf, PackInfo pack) {
  final packLanguage = _baseLanguage(pack.language);
  // The likeliest first, since the first is compared at once.
  int distance(PackInfo p) =>
      (p.author == pack.author ? 0 : 2) + (p.references == pack.references ? 0 : 1);
  return [
    for (final p in shelf.packs)
      if (_isWitness(p, pack, packLanguage)) p,
  ]..sort((a, b) {
    final d = distance(a) - distance(b);
    return d != 0 ? d : a.shownTitle.compareTo(b.shownTitle);
  });
}

/// Whether [pack] can be collated either against its own `edition` layer, against a manuscript or a
/// stage of which it tells, or against another installed literary text on [shelf].
bool canCollate(Shelf shelf, Pack pack) {
  if (pack.layerNames.contains(editionLayer) || TextStates.mayBeIn(pack)) return true;
  final info = pack.info, packLanguage = _baseLanguage(info.language);
  return shelf.packs.any((p) => _isWitness(p, info, packLanguage));
}

/// Compares two witnesses or editions of a work (or a pack's diplomatic text
/// against its `edition` layer) word by word using [collateWitnesses].
class CollationPage extends StatefulWidget {
  const CollationPage({super.key, required this.pack, this.initialWitnessId, this.onJump});

  final Pack pack;

  /// Witness pack ID preselected when opened (for example the text currently
  /// shown beside [pack]).
  final String? initialWitnessId;

  /// Jumps to a passage inside [pack] and closes this page, if given.
  final void Function(int passage)? onJump;

  @override
  State<CollationPage> createState() => _CollationPageState();
}

enum _CollationMode { diff, apparatus }

class _CollationPageState extends State<CollationPage> {
  String? _choice;
  CollationKind? _kind;
  _CollationMode _mode = _CollationMode.diff;
  bool _checkPunctuation = true;
  bool _showSpelling = true;
  bool _expandAbbreviations = false;
  bool _onlyOverlapping = false;
  VariantKind? _variantKind;
  bool _multiMode = false;
  String? _multiRef;
  final _multiRanges = <String, String>{};
  VariantCategory? _multiCategory;
  bool _multiVariantsOnly = false;
  bool _showMultiStemma = false;
  MultiCollation? _importedGraphMl;
  final Map<int, VariantCategory> _multiCategoryOverrides = {};
  final Map<String, Pack> _extraWitnesses = {};
  int _extraVersion = 0;

  /// The result, once there is one, or why there is none.
  ({CollationReport report, Pack witness, List<FolioPage> witnessPages, int unrecorded, int lost})?
  _result;
  late final _pages = folioPagesOf(widget.pack);
  Object? _error;

  /// How much of the comparison is done.
  double _done = 0;

  /// Counts the comparisons, so that one that was left stops.
  int _turn = 0;

  (Pack, List<PackInfo>, String, List<({String id, String label})>)? _optionsCache;
  (CollationReport?, bool, CollationKind?, List<CollationFlag>, List<CollationKind>)? _viewCache;
  (
    Object?,
    int,
    List<String>,
    Map<String, WitnessParallelView>,
    Set<VariantKind>,
    Map<WitnessSnapshot, Set<ApparatusEntry>>,
  )?
  _apparatusCache;
  (Map<String, WitnessParallelView>, VariantKind?, bool, List<String>)? _apparatusFilterCache;

  List<({String id, String label})> _choices(Shelf shelf) {
    final pack = widget.pack, packs = shelf.packs, language = appLanguage;
    if (_optionsCache case (final cachedPack, final cachedPacks, final cachedLanguage, final cached)
        when identical(cachedPack, pack) &&
            identical(cachedPacks, packs) &&
            cachedLanguage == language) {
      return cached;
    }
    final options = [
      if (pack.layerNames.contains(editionLayer))
        (id: _selfEditionChoice, label: tr('Diplomatic → Edition')),
      for (final p in _witnesses(shelf, pack.info))
        (id: p.id, label: p.title == pack.info.title ? p.edition ?? p.id : p.shownTitle),
      for (final s in TextStates.of(pack).states.values)
        (id: stateId(pack.info.id, s.id), label: stateLabel(s.id, s.label)),
    ];
    _optionsCache = (pack, packs, language, options);
    return options;
  }

  ({List<CollationFlag> visible, List<CollationKind> activeKinds}) _viewFor(
    CollationReport? report,
  ) {
    final cached = _viewCache;
    if (cached != null &&
        identical(cached.$1, report) &&
        cached.$2 == _showSpelling &&
        cached.$3 == _kind) {
      return (visible: cached.$4, activeKinds: cached.$5);
    }
    final visible = report == null
        ? const <CollationFlag>[]
        : _showSpelling && _kind == null
        ? report.flags
        : [
            for (final f in report.flags)
              if ((_showSpelling || f.kind != CollationKind.spelling) &&
                  (_kind == null || f.kind == _kind))
                f,
          ];
    final activeKinds = report == null
        ? const <CollationKind>[]
        : [
            for (final k in CollationKind.values)
              if ((report.counts[k] ?? 0) > 0 && (_showSpelling || k != CollationKind.spelling)) k,
          ];
    _viewCache = (report, _showSpelling, _kind, visible, activeKinds);
    return (visible: visible, activeKinds: activeKinds);
  }

  ({
    List<String> refs,
    Map<String, WitnessParallelView> views,
    Set<VariantKind> presentVariantKinds,
    Map<WitnessSnapshot, Set<ApparatusEntry>> overlaps,
  })
  _apparatusViews() {
    final data = _result;
    if (data == null) {
      return (refs: const [], views: const {}, presentVariantKinds: const {}, overlaps: const {});
    }
    final cached = _apparatusCache;
    if (cached != null && identical(cached.$1, data) && cached.$2 == _extraVersion) {
      return (
        refs: cached.$3,
        views: cached.$4,
        presentVariantKinds: cached.$5,
        overlaps: cached.$6,
      );
    }
    final isSelf = _choice == _selfEditionChoice;
    final packs = <Pack>[widget.pack, if (!isSelf) data.witness, ..._extraWitnesses.values];
    final seen = <String>{};
    final refs = <String>[];
    for (final f in data.report.flags) {
      if (f.baseRef.isNotEmpty && seen.add(f.baseRef)) refs.add(f.baseRef);
    }
    // Also include passages carrying structured TEI apparatus entries even when
    // base and witness diplomatic texts agree.
    for (var p = 0; p < widget.pack.passageCount && refs.length < 200; p++) {
      final r = widget.pack.refs[p];
      if (seen.contains(r)) continue;
      if (hasApparatus(widget.pack, p) && seen.add(r)) refs.add(r);
    }
    if (refs.isEmpty && widget.pack.passageCount > 0) {
      for (var p = 0; p < widget.pack.passageCount && p < 25; p++) {
        final r = widget.pack.refs[p];
        if (seen.add(r)) refs.add(r);
      }
    }
    final views = <String, WitnessParallelView>{
      for (final r in refs) r: compareWitnessPassages(packs, r),
    };
    final presentVariantKinds = <VariantKind>{};
    final overlaps = Map<WitnessSnapshot, Set<ApparatusEntry>>.identity();
    for (final v in views.values) {
      for (final d in v.divergences) {
        presentVariantKinds.add(d.kind);
      }
      for (final s in v.witnesses) {
        for (final a in s.apparatus) {
          presentVariantKinds.add(a.kind);
        }
        final ov = overlappingApparatus(s.apparatus);
        overlaps[s] = ov.isEmpty ? const <ApparatusEntry>{} : ov.toSet();
      }
    }
    _apparatusCache = (data, _extraVersion, refs, views, presentVariantKinds, overlaps);
    return (refs: refs, views: views, presentVariantKinds: presentVariantKinds, overlaps: overlaps);
  }

  List<String> _visibleApparatusRefs(
    List<String> refs,
    Map<String, WitnessParallelView> views,
    Map<WitnessSnapshot, Set<ApparatusEntry>> overlaps,
  ) {
    final cached = _apparatusFilterCache;
    if (cached != null &&
        identical(cached.$1, views) &&
        cached.$2 == _variantKind &&
        cached.$3 == _onlyOverlapping) {
      return cached.$4;
    }
    final visible = [
      for (final r in refs)
        if (views[r] case final view?)
          if ((_variantKind == null ||
                  view.divergences.any((d) => d.kind == _variantKind) ||
                  view.witnesses.any((s) => s.apparatus.any((a) => a.kind == _variantKind))) &&
              (!_onlyOverlapping || view.witnesses.any((s) => overlaps[s]?.isNotEmpty ?? false)))
            r,
    ];
    _apparatusFilterCache = (views, _variantKind, _onlyOverlapping, visible);
    return visible;
  }

  Future<void> _toggleExtraWitness(Shelf shelf, String id) async {
    if (_extraWitnesses.containsKey(id)) {
      setState(() {
        _extraWitnesses.remove(id);
        _extraVersion++;
      });
      return;
    }
    final choiceAtStart = _choice;
    try {
      final pack = await shelf.open(id);
      if (!mounted || _choice != choiceAtStart) return;
      setState(() {
        _extraWitnesses[id] = pack;
        _extraVersion++;
      });
    } catch (e) {
      if (mounted) shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_choice != null) return;
    final shelf = ShelfScope.of(context);
    final options = _choices(shelf);
    if (options.isEmpty) return;
    final initial = widget.initialWitnessId;
    final chosen = initial != null && options.any((o) => o.id == initial)
        ? initial
        : options.first.id;
    _select(shelf, chosen);
  }

  @override
  void dispose() {
    _turn++;
    super.dispose();
  }

  void _select(Shelf shelf, String choice) {
    _choice = choice;
    _kind = null;
    _variantKind = null;
    _extraWitnesses.remove(choice);
    _extraVersion++;
    _apparatusCache = null;
    _apparatusFilterCache = null;
    unawaited(_run(shelf, choice));
  }

  /// Compares chapter by chapter, and lets the app draw in between.
  Future<void> _run(Shelf shelf, String choice) async {
    final turn = ++_turn, base = widget.pack, self = choice == _selfEditionChoice;
    final punctuation = _checkPunctuation;
    _result = _error = null;
    _done = 0;
    // Not before the page has been built.
    await null;
    try {
      final witness = self ? base : await shelf.open(choice);
      if (turn != _turn) return;
      final parts = collationParts(base, witness);
      if (parts.length == 1 &&
          base.tokenCount + witness.tokenCount > 50000 &&
          !sharesText(base, witness)) {
        throw UserError(tr('These texts do not seem to be the same work.'));
      }
      final reports = <CollationReport>[], slices = Slices();
      for (final part in parts) {
        reports.add(
          collateWitnesses(
            base,
            witness,
            witnessLayer: self ? editionLayer : 'text',
            basePassages: part.base,
            witnessPassages: part.witness,
            checkPunctuation: punctuation,
          ),
        );
        if (slices.next() case final pause?) {
          await pause;
          if (turn != _turn) return;
          setState(() => _done = reports.length / parts.length);
        }
      }
      if (turn != _turn) return;
      // What an edition does not say of a manuscript, and what is lost in it, are no readings.
      int count(StateBasis basis) => witness.annotations
          .where((a) => a.type == stateMark && a.data['basis'] == basis.name)
          .length;
      final result = (
        report: CollationReport.of(reports),
        witness: witness,
        witnessPages: self ? _pages : folioPagesOf(witness),
        unrecorded: count(StateBasis.unrecorded),
        lost: count(StateBasis.lacking),
      );
      setState(() => _result = result);
    } catch (e) {
      if (turn == _turn) setState(() => _error = e);
    }
  }

  String _kindLabel(CollationKind kind) => switch (kind) {
    CollationKind.omission => tr('Omission'),
    CollationKind.insertion => tr('Insertion'),
    CollationKind.substitution => tr('Substitution'),
    CollationKind.spelling => tr('Spelling'),
    CollationKind.punctuation => tr('Punctuation'),
  };

  /// The beginning of a long difference, such as a chapter that one lacks.
  static String _short(String text) {
    const most = 400;
    if (text.length <= most) return text;
    final end = text.lastIndexOf(' ', most);
    return '${text.substring(0, end < 1 ? most : end)} …';
  }

  Color _kindColor(BuildContext context, CollationKind kind) {
    final colors = Theme.of(context).colorScheme;
    return switch (kind) {
      CollationKind.omission => colors.error,
      CollationKind.insertion => colors.primary,
      CollationKind.substitution => colors.tertiary,
      CollationKind.spelling => colors.secondary,
      CollationKind.punctuation => colors.onSurfaceVariant,
    };
  }

  /// Writes what the text that is compared has otherwise into the apparatus of this one.
  Future<void> _takeOver(Shelf shelf) async {
    final witnessInfo = _result!.witness.info;
    final report = _result!.report;
    final state = await askWitness(context, widget.pack, witnessInfo.shownTitle);
    if (state == null || !mounted) return;
    final readings = ownReadingsIn(widget.pack, report, state.id, spelling: _showSpelling);
    try {
      await shelf.changeReadings(
        widget.pack,
        // What was compared before does not count any more.
        (text) =>
            withReadings(Pack.open(withoutReadings(text, [state.id])), readings, states: [state]),
      );
      shelf.notices.say(
        tr('{0} is a witness of "{1}" now, with {2} readings.', [
          state.label,
          widget.pack.info.shownTitle,
          '${readings.length}',
        ]),
      );
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  void _jumpToBase(String ref) {
    final onJump = widget.onJump;
    if (onJump == null) return;
    final passage = _passageForRef(widget.pack, ref);
    if (passage == null) return;
    Navigator.of(context).pop();
    onJump(passage);
  }

  int? _passageForRef(Pack pack, String ref) =>
      ref.isEmpty ? null : pack.find(ref).firstOrNull ?? pack.resolve(ref).firstOrNull;

  void _compareScans(
    Pack witness,
    List<FolioPage> witnessPages,
    String baseRef,
    String witnessRef,
  ) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => FolioComparisonPage(
            pack: widget.pack,
            pages: _pages,
            passage: _passageForRef(widget.pack, baseRef),
            witness: witness,
            witnessPages: witnessPages,
            witnessPassage: _passageForRef(witness, witnessRef),
          ),
        ),
      ),
    );
  }

  String _variantKindLabel(VariantKind kind) => switch (kind) {
    VariantKind.omission => tr('Omission'),
    VariantKind.addition => tr('Addition'),
    VariantKind.substitution => tr('Substitution'),
    VariantKind.transposition => tr('Transposition'),
    VariantKind.orthography => tr('Orthography'),
    VariantKind.expansion => tr('Expansion'),
    VariantKind.correction => tr('Correction'),
    VariantKind.lacuna => tr('Lacuna'),
    VariantKind.unclear => tr('Uncertain'),
  };

  Color _variantKindColor(BuildContext context, VariantKind kind) {
    final colors = Theme.of(context).colorScheme;
    return switch (kind) {
      VariantKind.omission || VariantKind.lacuna => colors.error,
      VariantKind.addition || VariantKind.expansion => colors.primary,
      VariantKind.substitution || VariantKind.transposition => colors.tertiary,
      VariantKind.orthography || VariantKind.correction => colors.secondary,
      VariantKind.unclear => colors.onSurfaceVariant,
    };
  }

  Widget _buildApparatusCard(
    BuildContext context, {
    required Shelf shelf,
    required PackInfo info,
    required WitnessParallelView view,
    required Map<WitnessSnapshot, Set<ApparatusEntry>> overlapsBySnapshot,
    required Pack witness,
    required List<FolioPage> witnessPages,
    required bool isSelf,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final refLabel = shownRef(view.ref, info.references);
    final divergenceKinds = <VariantKind>{for (final d in view.divergences) d.kind};

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(refLabel, style: theme.textTheme.titleSmall),
                      for (final kind in divergenceKinds)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _variantKindColor(context, kind).withValues(alpha: 0.14),
                            borderRadius: const BorderRadius.all(Radius.circular(12)),
                          ),
                          child: Text(
                            _variantKindLabel(kind),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: _variantKindColor(context, kind),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.onJump != null)
                  IconButton(
                    tooltip: refLabel,
                    icon: const Icon(Icons.my_location, size: 18),
                    onPressed: () => _jumpToBase(view.ref),
                  ),
                if (!isSelf && (_pages.isNotEmpty || witnessPages.isNotEmpty))
                  IconButton(
                    tooltip: tr('Compare folio scans'),
                    icon: const Icon(Icons.compare_outlined, size: 18),
                    onPressed: () => _compareScans(witness, witnessPages, view.ref, view.ref),
                  ),
                if (!isSelf)
                  IconButton(
                    tooltip: tr('Open witness'),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    onPressed: () => openReader(context, witness.info.id, ref: view.ref),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            for (final (idx, snap) in view.witnesses.indexed) ...[
              if (idx > 0) const Divider(height: 18),
              _buildWitnessSnapshot(
                context,
                shelf,
                snap,
                overlapsBySnapshot[snap] ?? const <ApparatusEntry>{},
                colors,
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openIiifRegion(WitnessSnapshot snap) {
    final pack = snap.editionId == widget.pack.info.id
        ? widget.pack
        : snap.editionId == _result?.witness.info.id
        ? _result!.witness
        : _extraWitnesses[snap.editionId];
    if (pack == null) return;
    final passage = _passageForRef(pack, snap.ref) ?? 0;
    final region = snap.anchor.iiifRegion;
    final rect = region == null
        ? null
        : Rect.fromLTWH(region.x, region.y, region.width, region.height);
    var pages = snap.editionId == widget.pack.info.id ? _pages : folioPagesOf(pack);
    if (pages.isEmpty) {
      final w = rect == null ? 1000.0 : (rect.right + 100).clamp(1000.0, 20000.0);
      final h = rect == null ? 1400.0 : (rect.bottom + 100).clamp(1400.0, 20000.0);
      pages = [
        FolioPage(
          folio: snap.anchor.folio.isNotEmpty ? snap.anchor.folio : snap.ref,
          image: snap.anchor.canvas,
          width: w,
          height: h,
          firstPassage: passage,
          lastPassage: passage,
          lines: const [],
          margins: const [],
        ),
      ];
    }
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(
              title: Text(
                [snap.title, if (snap.anchor.citation.isNotEmpty) snap.anchor.citation].join(' · '),
              ),
            ),
            body: FolioScanView(
              pack: pack,
              pages: pages,
              currentPassage: passage,
              highlightRegion: rect,
              expanded: true,
              onSelectPassage: (_) {},
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWitnessSnapshot(
    BuildContext context,
    Shelf shelf,
    WitnessSnapshot snap,
    Set<ApparatusEntry> overlaps,
    ColorScheme colors,
  ) {
    final theme = Theme.of(context);
    final shownText = _expandAbbreviations ? snap.expandedText : snap.diplomaticText;
    final expandedDiffers = _expandAbbreviations && snap.expandedText != snap.diplomaticText;
    final filtered = _variantKind == null && !_onlyOverlapping
        ? snap.apparatus
        : [
            for (final entry in snap.apparatus)
              if ((_variantKind == null || entry.kind == _variantKind) &&
                  (!_onlyOverlapping || overlaps.contains(entry)))
                entry,
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(snap.title, style: theme.textTheme.labelMedium),
            Text(
              expandedDiffers ? tr('Expanded') : tr('Diplomatic'),
              style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (snap.anchor.citation.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                ),
                child: Text(snap.anchor.citation, style: theme.textTheme.labelSmall),
              ),
            if (snap.anchor.canvas.isNotEmpty || snap.anchor.region.isNotEmpty)
              Tooltip(
                message: snap.anchor.canvas.isNotEmpty
                    ? snap.anchor.canvas
                    : tr('Open scan region'),
                child: InkWell(
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                  onTap: () => _openIiifRegion(snap),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                    ),
                    child: Text(
                      'IIIF',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        SelectableText(
          shownText,
          style: readingStyle(context, snap.language, shelf.textSize * 0.94, typed: true),
        ),
        if (filtered.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (final entry in filtered)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _variantKindLabel(entry.kind),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: _variantKindColor(context, entry.kind),
                    ),
                  ),
                  Text(
                    entry.reading.isEmpty
                        ? '− ${entry.lemma}'
                        : entry.lemma.isEmpty
                        ? '+ ${entry.reading}'
                        : '${entry.lemma} ] ${entry.reading}',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (entry.witnesses.isNotEmpty)
                    Text(
                      entry.witnesses.join(' '),
                      style: theme.textTheme.labelSmall?.copyWith(color: colors.primary),
                    ),
                  if (overlaps.contains(entry))
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: colors.tertiaryContainer,
                        borderRadius: const BorderRadius.all(Radius.circular(8)),
                      ),
                      child: Text(
                        tr('Overlapping'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onTertiaryContainer,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  MultiCollation? _computeMultiCollation(bool isSelf) {
    final base = _importedGraphMl ?? _collateSelectedWitnesses(isSelf);
    if (base == null) return null;
    MultiCollation result = base;
    for (final MapEntry(key: segIdx, value: cat) in _multiCategoryOverrides.entries) {
      if (segIdx >= 0 && segIdx < result.segments.length) {
        result = result.withSegmentCategory(segIdx, cat);
      }
    }
    return result;
  }

  MultiCollation? _collateSelectedWitnesses(bool isSelf) {
    final data = _result;
    if (data == null || widget.pack.passageCount == 0) return null;
    final ref = _multiRef ?? widget.pack.refs[0];
    final packs = <Pack>[widget.pack, if (!isSelf) data.witness, ..._extraWitnesses.values];
    final inputs = <WitnessInput>[];
    final selected = _passageForRef(widget.pack, ref);
    String? printedFolio;
    if (selected != null) {
      final start = widget.pack.start(selected);
      for (final mark in widget.pack.annotations) {
        if (mark.type == 'page' && mark.start <= start) printedFolio = mark.data['printed_folio'];
      }
    }
    for (final p in packs) {
      if (_multiRanges[p.info.id] case final range?) {
        final passages = p.resolve(range);
        if (passages.isNotEmpty) {
          inputs.add(WitnessInput.fromPassages(p.info.id, p, passages));
        }
        continue;
      }
      if (printedFolio != null) {
        final marks = p.annotations.where((a) => a.type == 'page').toList();
        final page = marks.indexWhere((a) => a.data['printed_folio'] == printedFolio);
        if (page < 0) continue;
        final first = p.passageOf(marks[page].start);
        final last = page + 1 == marks.length ? p.passageCount : p.passageOf(marks[page + 1].start);
        if (last > first) {
          inputs.add(
            WitnessInput.fromPassages(
              p.info.id,
              p,
              Iterable<int>.generate(last - first, (offset) => first + offset),
            ),
          );
        }
        continue;
      }
      final idx = _passageForRef(p, ref);
      if (idx == null) continue;
      inputs.add(WitnessInput.fromPack(p.info.id, p, passage: idx));
    }
    if (inputs.length < 2) return null;
    return collateMultipleWitnesses(inputs, language: widget.pack.info.language);
  }

  Future<void> _openGraphMlImport(BuildContext context, Shelf shelf) async {
    final xml = await showDialog<String>(
      context: context,
      builder: (_) => const _GraphMlImportDialog(),
    );
    if (xml == null || xml.trim().isEmpty || !mounted) return;
    try {
      final parsed = parseCollateGraphMl(xml, language: widget.pack.info.language);
      setState(() {
        _importedGraphMl = parsed;
        _multiCategoryOverrides.clear();
      });
      shelf.notices.say(
        'Imported GraphML (${parsed.witnesses.length} witnesses · ${parsed.segments.length} segments)',
      );
    } catch (e) {
      shelf.notices.say(explain(e), kind: NoticeKind.error);
    }
  }

  Widget _buildMultiStemmaCard(BuildContext context, Shelf shelf, MultiCollation multi) {
    final theme = Theme.of(context);
    final mat = CharacterMatrix.fromCollation(multi, ignoreOrthographic: true);
    if (mat.sites.isEmpty || mat.witnesses.length < 3) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Need at least 3 witnesses and 1 non-orthographic variant site to build a stemma.',
          ),
        ),
      );
    }
    final nj = neighborJoining(mat);
    final parsimony = fitchParsimonyScore(nj, mat);
    final splits = splitDecomposition(mat);
    final newick = nj.toNewick();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Multi-witness Stemma (${mat.witnesses.length} witnesses · ${mat.sites.length} non-orthographic sites)',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Fitch parsimony: $parsimony · '
              'Incompatible split pairs: ${splits.incompatiblePairs} '
              '(reticulation ${(splits.reticulationRatio * 100).toStringAsFixed(0)}%)',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            SelectableText(
              newick,
              style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy Newick'),
                  onPressed: () {
                    unawaited(Clipboard.setData(ClipboardData(text: newick)));
                    shelf.notices.say('Copied Newick tree');
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.account_tree_outlined, size: 16),
                  label: const Text('Copy NEXUS'),
                  onPressed: () {
                    unawaited(Clipboard.setData(ClipboardData(text: mat.toNexus())));
                    shelf.notices.say('Copied NEXUS matrix');
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultiSegmentCard(
    BuildContext context,
    Shelf shelf,
    CollationSegment seg,
    String language,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final grouped = seg.groupedReadings;
    final overridden = _multiCategoryOverrides.containsKey(seg.index);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('#${seg.index + 1}', style: theme.textTheme.labelMedium),
                PopupMenuButton<VariantCategory>(
                  tooltip: 'Classify variant category',
                  initialValue: seg.category,
                  onSelected: (cat) => setState(() => _multiCategoryOverrides[seg.index] = cat),
                  itemBuilder: (_) => [
                    for (final c in VariantCategory.values)
                      PopupMenuItem(value: c, child: Text(c.name)),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: (seg.isVariant ? colors.primary : colors.outline).withValues(
                        alpha: overridden ? 0.24 : 0.14,
                      ),
                      borderRadius: const BorderRadius.all(Radius.circular(10)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          overridden ? '${seg.category.name} *' : seg.category.name,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: seg.isVariant ? colors.primary : colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.arrow_drop_down,
                          size: 14,
                          color: seg.isVariant ? colors.primary : colors.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final MapEntry(key: reading, value: wits) in grouped.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      reading.isEmpty ? '∅ (omission)' : reading,
                      style: readingStyle(context, language, shelf.textSize * 0.92, typed: true),
                    ),
                    Text(
                      wits
                          .map((id) {
                            final info = shelf.packs.where((pack) => pack.id == id).firstOrNull;
                            return info?.edition ?? id;
                          })
                          .join(', '),
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.primary),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final info = widget.pack.info;
    final theme = Theme.of(context);
    final options = _choices(shelf);

    return Scaffold(
      appBar: AppBar(title: Text(tr('Collate'))),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: options.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Message(tr('No other witness available to collate.')),
                )
              : Builder(
                  builder: (context) {
                    final data = _result, report = data?.report;
                    final isSelf = _choice == _selfEditionChoice;
                    final (:visible, :activeKinds) = _viewFor(report);
                    final apparatus = !_multiMode && _mode == _CollationMode.apparatus
                        ? _apparatusViews()
                        : (
                            refs: const <String>[],
                            views: const <String, WitnessParallelView>{},
                            presentVariantKinds: const <VariantKind>{},
                            overlaps: const <WitnessSnapshot, Set<ApparatusEntry>>{},
                          );
                    final presentVariantKinds = apparatus.presentVariantKinds;
                    final visibleApparatusRefs = _multiMode || _mode != _CollationMode.apparatus
                        ? const <String>[]
                        : _visibleApparatusRefs(
                            apparatus.refs,
                            apparatus.views,
                            apparatus.overlaps,
                          );
                    final multi = _multiMode && !isSelf ? _computeMultiCollation(isSelf) : null;
                    final multiSegments = multi == null
                        ? const <CollationSegment>[]
                        : [
                            for (final s in multi.segments)
                              if ((!_multiVariantsOnly || s.isVariant) &&
                                  (_multiCategory == null || s.category == _multiCategory))
                                s,
                          ];

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                      itemCount:
                          (_multiMode
                              ? multiSegments.length
                              : _mode == _CollationMode.diff
                              ? visible.length
                              : visibleApparatusRefs.length) +
                          1,
                      itemBuilder: (context, i) {
                        if (i == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(info.shownTitle, style: theme.textTheme.titleMedium),
                                const SizedBox(height: 10),
                                if (options.length > 1)
                                  DropdownMenu<String>(
                                    initialSelection: _choice,
                                    label: Text(tr('Witness')),
                                    expandedInsets: EdgeInsets.zero,
                                    dropdownMenuEntries: [
                                      for (final o in options)
                                        DropdownMenuEntry(value: o.id, label: o.label),
                                    ],
                                    onSelected: (v) {
                                      if (v != null && v != _choice) {
                                        setState(() => _select(shelf, v));
                                      }
                                    },
                                  )
                                else
                                  Text(options.single.label, style: theme.textTheme.bodyMedium),
                                const SizedBox(height: 12),
                                if (_error case final e?)
                                  Message(explain(e), icon: Icons.error_outline)
                                else if (report == null)
                                  LinearProgressIndicator(value: _done == 0 ? null : _done)
                                else ...[
                                  Text(
                                    tr('{0} % agreement · {1} differences', [
                                      (report.agreementRate * 100).toStringAsFixed(1),
                                      visible.length,
                                    ]),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      SegmentedButton<_CollationMode>(
                                        segments: [
                                          ButtonSegment(
                                            value: _CollationMode.diff,
                                            label: Text(tr('Word diff')),
                                            icon: const Icon(Icons.difference_outlined, size: 18),
                                          ),
                                          ButtonSegment(
                                            value: _CollationMode.apparatus,
                                            label: Text(tr('Witness apparatus')),
                                            icon: const Icon(Icons.menu_book_outlined, size: 18),
                                          ),
                                        ],
                                        selected: {_mode},
                                        onSelectionChanged: (s) => setState(() {
                                          _multiMode = false;
                                          _mode = s.first;
                                        }),
                                      ),
                                      if (!isSelf)
                                        FilterChip(
                                          label: const Text('Multi-witness'),
                                          selected: _multiMode,
                                          onSelected: (v) => setState(() => _multiMode = v),
                                        ),
                                    ],
                                  ),
                                ],
                                if (data != null && data.unrecorded > 0)
                                  Text(
                                    tr(
                                      'The edition does not say what it has at {0} places. They count as the same here.',
                                      ['${data.unrecorded}'],
                                    ),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                if (data != null && data.lost > 0)
                                  Text(
                                    tr(
                                      'It is lost or illegible at {0} places. They count as omissions here.',
                                      ['${data.lost}'],
                                    ),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                if (report != null &&
                                    shelf.packs.any((p) => p.id == _choice) &&
                                    canEditReadings(shelf, widget.pack))
                                  Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: TextButton.icon(
                                      icon: const Icon(Icons.playlist_add, size: 18),
                                      label: Text(tr('Take over as a witness…')),
                                      onPressed: () => _takeOver(shelf),
                                    ),
                                  ),
                                const SizedBox(height: 10),
                                if (_multiMode && report != null)
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      if (options.any(
                                        (o) => o.id != _choice && o.id != _selfEditionChoice,
                                      )) ...[
                                        Text(
                                          tr('Additional witnesses'),
                                          style: theme.textTheme.labelSmall,
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            for (final o in options)
                                              if (o.id != _choice && o.id != _selfEditionChoice)
                                                FilterChip(
                                                  label: Text(o.label),
                                                  selected: _extraWitnesses.containsKey(o.id),
                                                  onSelected: (_) =>
                                                      unawaited(_toggleExtraWitness(shelf, o.id)),
                                                ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                      ],
                                      if (widget.pack.passageCount > 1) ...[
                                        DropdownMenu<String>(
                                          initialSelection: _multiRef ?? widget.pack.refs[0],
                                          label: const Text('Passage'),
                                          requestFocusOnTap: false,
                                          dropdownMenuEntries: [
                                            for (
                                              var p = 0;
                                              p < widget.pack.passageCount && p < 200;
                                              p++
                                            )
                                              DropdownMenuEntry(
                                                value: widget.pack.refs[p],
                                                label: shownRef(
                                                  widget.pack.refs[p],
                                                  info.references,
                                                ),
                                              ),
                                          ],
                                          onSelected: (v) {
                                            if (v != null) {
                                              setState(() {
                                                _multiRef = v;
                                                _multiCategoryOverrides.clear();
                                              });
                                            }
                                          },
                                        ),
                                        const SizedBox(height: 10),
                                      ],
                                      if (data != null)
                                        ExpansionTile(
                                          tilePadding: EdgeInsets.zero,
                                          title: Text(tr('Witness ranges')),
                                          children: [
                                            for (final pack in [
                                              widget.pack,
                                              if (!isSelf) data.witness,
                                              ..._extraWitnesses.values,
                                            ])
                                              TextFormField(
                                                key: ValueKey(pack.info.id),
                                                initialValue: _multiRanges[pack.info.id],
                                                decoration: InputDecoration(
                                                  labelText:
                                                      pack.info.edition ?? pack.info.shownTitle,
                                                  errorText: switch (_multiRanges[pack.info.id]) {
                                                    final String range
                                                        when pack.resolve(range).isEmpty =>
                                                      tr('No passage at this reference'),
                                                    _ => null,
                                                  },
                                                ),
                                                textInputAction: TextInputAction.done,
                                                onFieldSubmitted: (value) => setState(() {
                                                  final ref = value.trim();
                                                  if (ref.isEmpty) {
                                                    _multiRanges.remove(pack.info.id);
                                                  } else {
                                                    _multiRanges[pack.info.id] = ref;
                                                  }
                                                }),
                                              ),
                                          ],
                                        ),
                                      if (multi != null) ...[
                                        Text(
                                          '${multi.witnesses.length} witnesses · '
                                          '${multi.segments.length} segments · '
                                          '${multi.variantCount} variants · '
                                          '${multi.transpositions.length} transpositions',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            FilterChip(
                                              label: const Text('Variants only'),
                                              selected: _multiVariantsOnly,
                                              onSelected: (v) =>
                                                  setState(() => _multiVariantsOnly = v),
                                            ),
                                            if (multi.witnesses.length >= 3)
                                              FilterChip(
                                                label: const Text('Run stemma'),
                                                selected: _showMultiStemma,
                                                onSelected: (v) =>
                                                    setState(() => _showMultiStemma = v),
                                              ),
                                            ChoiceChip(
                                              label: const Text('All'),
                                              selected: _multiCategory == null,
                                              onSelected: (_) =>
                                                  setState(() => _multiCategory = null),
                                            ),
                                            for (final c in const [
                                              VariantCategory.substantive,
                                              VariantCategory.orthographic,
                                              VariantCategory.omission,
                                              VariantCategory.addition,
                                              VariantCategory.transposition,
                                            ])
                                              ChoiceChip(
                                                label: Text(c.name),
                                                selected: _multiCategory == c,
                                                onSelected: (_) => setState(
                                                  () => _multiCategory = _multiCategory == c
                                                      ? null
                                                      : c,
                                                ),
                                              ),
                                          ],
                                        ),
                                        if (_showMultiStemma) ...[
                                          const SizedBox(height: 8),
                                          _buildMultiStemmaCard(context, shelf, multi),
                                        ],
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            OutlinedButton.icon(
                                              icon: const Icon(Icons.code, size: 16),
                                              label: const Text('Copy TEI'),
                                              onPressed: () {
                                                unawaited(
                                                  Clipboard.setData(
                                                    ClipboardData(
                                                      text: multi.toTeiParallelSegmentation(
                                                        ref: _multiRef ?? widget.pack.refs[0],
                                                        title: info.shownTitle,
                                                      ),
                                                    ),
                                                  ),
                                                );
                                                shelf.notices.say(
                                                  'Copied TEI parallel-segmentation',
                                                );
                                              },
                                            ),
                                            OutlinedButton.icon(
                                              icon: const Icon(Icons.hub_outlined, size: 16),
                                              label: const Text('Copy GraphML'),
                                              onPressed: () {
                                                unawaited(
                                                  Clipboard.setData(
                                                    ClipboardData(text: multi.toGraphMl()),
                                                  ),
                                                );
                                                shelf.notices.say('Copied variant graph GraphML');
                                              },
                                            ),
                                            OutlinedButton.icon(
                                              key: const ValueKey('import-graphml-button'),
                                              icon: const Icon(Icons.upload_file, size: 16),
                                              label: const Text('Import GraphML'),
                                              onPressed: () =>
                                                  unawaited(_openGraphMlImport(context, shelf)),
                                            ),
                                            if (_importedGraphMl != null)
                                              ActionChip(
                                                avatar: const Icon(Icons.close, size: 16),
                                                label: const Text('Clear imported GraphML'),
                                                onPressed: () => setState(() {
                                                  _importedGraphMl = null;
                                                  _multiCategoryOverrides.clear();
                                                }),
                                              ),
                                            OutlinedButton.icon(
                                              icon: const Icon(
                                                Icons.table_chart_outlined,
                                                size: 16,
                                              ),
                                              label: const Text('Copy CSV'),
                                              onPressed: () {
                                                unawaited(
                                                  Clipboard.setData(
                                                    ClipboardData(text: multi.toCsv()),
                                                  ),
                                                );
                                                shelf.notices.say('Copied alignment table CSV');
                                              },
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  )
                                else if (_mode == _CollationMode.diff)
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      if (activeKinds.length > 1)
                                        ChoiceMenu<CollationKind?>(
                                          label: tr('Kinds of differences'),
                                          icon: Icons.filter_list,
                                          value: _kind,
                                          onChanged: (kind) => setState(() => _kind = kind),
                                          options: [
                                            (null, tr('All')),
                                            for (final k in activeKinds)
                                              (k, '${_kindLabel(k)} (${report!.counts[k]})'),
                                          ],
                                        ),
                                      FilterChip(
                                        label: Text(tr('Spelling variants')),
                                        selected: _showSpelling,
                                        onSelected: (v) => setState(() {
                                          _showSpelling = v;
                                          if (!v && _kind == CollationKind.spelling) _kind = null;
                                        }),
                                      ),
                                      FilterChip(
                                        label: Text(tr('Quotation marks and brackets')),
                                        selected: _checkPunctuation,
                                        onSelected: (v) => setState(() {
                                          _checkPunctuation = v;
                                          unawaited(_run(shelf, _choice!));
                                        }),
                                      ),
                                    ],
                                  )
                                else if (report != null)
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      if (options.any(
                                        (o) => o.id != _choice && o.id != _selfEditionChoice,
                                      )) ...[
                                        Text(
                                          tr('Additional witnesses'),
                                          style: theme.textTheme.labelSmall,
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            for (final o in options)
                                              if (o.id != _choice && o.id != _selfEditionChoice)
                                                FilterChip(
                                                  label: Text(o.label),
                                                  selected: _extraWitnesses.containsKey(o.id),
                                                  onSelected: (_) =>
                                                      unawaited(_toggleExtraWitness(shelf, o.id)),
                                                ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                      ],
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          FilterChip(
                                            label: Text(tr('Expand abbreviations')),
                                            selected: _expandAbbreviations,
                                            onSelected: (v) =>
                                                setState(() => _expandAbbreviations = v),
                                          ),
                                          FilterChip(
                                            label: Text(tr('Overlapping only')),
                                            selected: _onlyOverlapping,
                                            onSelected: (v) => setState(() => _onlyOverlapping = v),
                                          ),
                                          if (presentVariantKinds.length > 1) ...[
                                            ChoiceChip(
                                              label: Text(tr('All variants')),
                                              selected: _variantKind == null,
                                              onSelected: (_) =>
                                                  setState(() => _variantKind = null),
                                            ),
                                            for (final k in VariantKind.values)
                                              if (presentVariantKinds.contains(k))
                                                ChoiceChip(
                                                  label: Text(_variantKindLabel(k)),
                                                  selected: _variantKind == k,
                                                  onSelected: (_) => setState(
                                                    () =>
                                                        _variantKind = _variantKind == k ? null : k,
                                                  ),
                                                ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                if (!_multiMode &&
                                    _mode == _CollationMode.diff &&
                                    report != null &&
                                    visible.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 24),
                                    child: Text(
                                      tr('No differences found between these two texts.'),
                                    ),
                                  ),
                                if (!_multiMode &&
                                    _mode == _CollationMode.apparatus &&
                                    report != null &&
                                    visibleApparatusRefs.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 24),
                                    child: Text(tr('No matching apparatus entries.')),
                                  ),
                              ],
                            ),
                          );
                        }

                        if (_multiMode) {
                          return _buildMultiSegmentCard(
                            context,
                            shelf,
                            multiSegments[i - 1],
                            info.language,
                          );
                        }

                        if (_mode == _CollationMode.apparatus) {
                          final r = visibleApparatusRefs[i - 1];
                          return _buildApparatusCard(
                            context,
                            shelf: shelf,
                            info: info,
                            view: apparatus.views[r]!,
                            overlapsBySnapshot: apparatus.overlaps,
                            witness: data!.witness,
                            witnessPages: data.witnessPages,
                            isSelf: isSelf,
                          );
                        }

                        final flag = visible[i - 1];
                        final accent = _kindColor(context, flag.kind);
                        final baseRefLabel = shownRef(flag.baseRef, info.references);
                        final witnessRefLabel = shownRef(
                          flag.witnessRef,
                          data!.witness.info.references,
                        );
                        final refHeader = baseRefLabel == witnessRefLabel
                            ? baseRefLabel
                            : '$baseRefLabel · $witnessRefLabel';
                        final diffText = switch (flag.kind) {
                          CollationKind.omission => '− ${_short(flag.baseText)}',
                          CollationKind.insertion => '+ ${_short(flag.witnessText)}',
                          CollationKind.punctuation =>
                            flag.detail != null && flag.detail!.isNotEmpty
                                ? '${flag.baseText} (${flag.detail})'
                                : '${flag.baseText} → ${flag.witnessText}',
                          CollationKind.substitution || CollationKind.spelling =>
                            '${_short(flag.baseText)} → ${_short(flag.witnessText)}',
                        };

                        return InkWell(
                          onTap: widget.onJump == null ? null : () => _jumpToBase(flag.baseRef),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Text(refHeader, style: theme.textTheme.bodySmall),
                                          const SizedBox(width: 8),
                                          Text(
                                            _kindLabel(flag.kind),
                                            style: theme.textTheme.labelSmall?.copyWith(
                                              color: accent,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        diffText,
                                        style: readingStyle(
                                          context,
                                          info.language,
                                          shelf.textSize * 0.92,
                                          typed: true,
                                        ),
                                      ),
                                      if (flag.context.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 2),
                                          child: Text(
                                            flag.context,
                                            style: theme.textTheme.bodySmall,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (!isSelf && (_pages.isNotEmpty || data.witnessPages.isNotEmpty))
                                  IconButton(
                                    tooltip: tr('Compare folio scans'),
                                    icon: const Icon(Icons.compare_outlined, size: 18),
                                    onPressed: () => _compareScans(
                                      data.witness,
                                      data.witnessPages,
                                      flag.baseRef,
                                      flag.witnessRef,
                                    ),
                                  ),
                                if (!isSelf)
                                  IconButton(
                                    tooltip: tr('Open witness'),
                                    icon: const Icon(Icons.open_in_new, size: 18),
                                    onPressed: () => openReader(
                                      context,
                                      data.witness.info.id,
                                      ref: flag.witnessRef,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _GraphMlImportDialog extends StatefulWidget {
  const _GraphMlImportDialog();

  @override
  State<_GraphMlImportDialog> createState() => _GraphMlImportDialogState();
}

class _GraphMlImportDialogState extends State<_GraphMlImportDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Import CollateX / Stemmaweb GraphML'),
    content: SizedBox(
      width: 440,
      child: TextField(
        key: const ValueKey('graphml-import-field'),
        controller: _ctrl,
        maxLines: 8,
        decoration: const InputDecoration(labelText: 'Paste GraphML XML', alignLabelWithHint: true),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(tr('Cancel'))),
      FilledButton(
        key: const ValueKey('graphml-import-confirm'),
        onPressed: () => Navigator.of(context).pop(_ctrl.text),
        child: const Text('Import'),
      ),
    ],
  );
}
