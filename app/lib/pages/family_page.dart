import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/edit_reading.dart' show canEditReadings;
import '../parts/status_bar.dart';
import '../words/words.dart';
import 'export_page.dart';
import 'order_page.dart';

enum _View { tree, changes }

/// How the witnesses of a text are related: a tree of all, the kin of each, and the changes that were made
/// more than once.
class FamilyPage extends StatefulWidget {
  const FamilyPage({super.key, required this.pack, this.onJump});

  final Pack pack;

  /// Jumps to a passage inside [pack] and closes this page, if given.
  final void Function(int passage)? onJump;

  @override
  State<FamilyPage> createState() => _FamilyPageState();
}

class _FamilyPageState extends State<FamilyPage> {
  late Pack _pack = widget.pack;
  late TextStates _states = TextStates.of(_pack);
  late bool _hasAnyOrder = _states.places.any(hasOrder);
  late final _parts = _pack.outline;
  late final _hasHands = _states.states.values.any((s) => s.kind == StateKind.hand);

  var _view = _View.tree;
  var _showSplits = false;

  /// Whether the text of the edition counts as the oldest where it says nothing.
  var _suppose = false;
  var _hands = false;

  /// The number of the part that is looked at, or null for the whole text.
  int? _part;

  late Genealogy _family;
  late List<(int, Branch)> _tree;
  int _deepest = 1;
  late List<({int passage, VariationPlace place, Origins origins})> _changes;
  late CharacterMatrix _matrix;
  late PhyloNode _njTree;
  late PhyloNode _rootedTree;
  late String _njNewick;
  late int _parsimony;
  late ParsimonyDiagnostics _diagnostics;
  late RobinsonFouldsResult _rfNjUpgma;
  late SplitNetwork _splitNetwork;
  late BootstrapResult _bootstrap;

  /// Rooting mode for the NJ phylogram: 'midpoint', 'none', or a witness ID.
  var _rootMode = 'midpoint';

  @override
  void initState() {
    super.initState();
    _compare();
  }

  void _applyRoot() {
    if (_rootMode == 'none') {
      _rootedTree = _njTree;
    } else if (_rootMode == 'midpoint') {
      _rootedTree = midpointRoot(_njTree);
    } else if (_matrix.witnesses.contains(_rootMode)) {
      _rootedTree = rootTreeAtOutgroup(_njTree, _rootMode);
    } else {
      _rootMode = 'midpoint';
      _rootedTree = midpointRoot(_njTree);
    }
    _njNewick = _rootedTree.toNewick();
    _parsimony = _matrix.sites.isEmpty ? 0 : fitchParsimonyScore(_rootedTree, _matrix);
    _diagnostics = evaluateSiteDiagnostics(_rootedTree, _matrix);
  }

  void _compare() {
    final pack = _pack, part = _part;
    final from = part == null ? 0 : pack.start(_parts[part].first);
    final to = part == null || part + 1 == _parts.length
        ? pack.tokenCount + 1
        : pack.start(_parts[part + 1].first);
    _family = Genealogy.of(
      _states,
      priority: _suppose ? Priority.edition : Priority.stated,
      hands: _hands,
      where: part == null ? null : (p) => p.start >= from && p.start < to,
    );
    _tree = [
      if (_family.hasDirection)
        for (final top in Genealogy.treeOf(_family.witnesses.map(_family.descentOf))) ...top.walk(),
    ];
    _deepest = _tree.fold(1, (d, b) => max(d, b.$1));
    _changes = [
      if (_family.hasDirection)
        for (final (i, place) in _family.places.indexed)
          for (final o in _family.originsAt(i))
            if (o.first.length > 1)
              (passage: passageOfPlace(pack, place), place: place, origins: o),
    ];
    final order = {for (final (i, c) in _changes.indexed) c: i};
    _changes.sort((a, b) {
      final more = b.origins.first.length - a.origins.first.length;
      return more != 0 ? more : order[a]! - order[b]!;
    });
    _matrix = CharacterMatrix.fromTextStates(_states, hands: _hands);
    _njTree = neighborJoining(_matrix);
    _applyRoot();
    _rfNjUpgma = robinsonFouldsDistance(_rootedTree, upgma(_matrix));
    _splitNetwork = splitDecomposition(_matrix);
    _bootstrap = bootstrapSupport(_matrix, replicates: 50);
  }

  void _set(VoidCallback change) => setState(() {
    change();
    _compare();
  });

  void _open(String witness) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => _KinPage(family: _family, states: _states, witness: witness),
    ),
  );

  Future<void> _judge(Shelf shelf) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => OrderPage(pack: _pack)));
    if (!mounted || !canEditReadings(shelf, _pack)) return;
    final now = await shelf.open(_pack.info.id);
    if (!mounted || identical(now, _pack)) return;
    _set(() {
      _pack = now;
      _states = TextStates.of(now);
      _hasAnyOrder = _states.places.any(hasOrder);
    });
  }

  void _jump(int passage) {
    Navigator.of(context).pop();
    widget.onJump!(passage);
  }

  @override
  Widget build(BuildContext context) {
    final info = _pack.info, theme = Theme.of(context), small = theme.textTheme.bodySmall;
    final enough = _family.witnesses.length > 1 && _family.places.isNotEmpty;
    final known = _family.hasDirection;
    final nonTrivialSplits = _splitNetwork.splits.where((s) => !s.isTrivial).toList();
    final rows = !enough
        ? 0
        : _showSplits
        ? nonTrivialSplits.length + 1
        : !known
        ? _family.witnesses.length
        : _view == _View.tree
        ? _tree.length
        : _changes.length;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Family of the witnesses'))),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            itemCount: rows + 2,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(info.shownTitle, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (_parts.length > 1)
                          ChoiceMenu<int?>(
                            label: tr('Part of the text'),
                            value: _part,
                            options: [
                              (null, tr('Whole text')),
                              for (final (i, s) in _parts.indexed)
                                (i, shownRef(s.name, info.references)),
                            ],
                            onChanged: (part) => _set(() => _part = part),
                          ),
                        if (_hasHands)
                          FilterChip(
                            label: Text(tr('Correctors too')),
                            selected: _hands,
                            onSelected: (v) => _set(() => _hands = v),
                          ),
                        if (enough && (!known || _suppose))
                          FilterChip(
                            label: Text(tr('Take the text of the edition as the oldest')),
                            selected: _suppose,
                            onSelected: (v) => _set(() => _suppose = v),
                          ),
                        if (enough)
                          FilterChip(
                            label: const Text('Phylogeny & splits'),
                            selected: _showSplits,
                            onSelected: (v) => setState(() => _showSplits = v),
                          ),
                      ],
                    ),
                    if (_hasAnyOrder)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          icon: const Icon(Icons.low_priority, size: 18),
                          label: Text(tr('Order of the readings…')),
                          onPressed: () => unawaited(_judge(ShelfScope.read(context))),
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (!enough)
                      Message(
                        tr('The edition does not tell of two witnesses here that can be compared.'),
                      )
                    else ...[
                      if (known && !_showSplits) ...[
                        ViewSwitch<_View>(
                          label: tr('What is shown'),
                          value: _view,
                          options: [
                            (_View.tree, tr('Tree')),
                            (_View.changes, tr('Repeated changes')),
                          ],
                          onChanged: (v) => setState(() => _view = v),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        _showSplits
                            ? 'Unrooted Neighbor-Joining tree, Fitch parsimony, and Split Decomposition '
                                  'for detecting manuscript contamination.'
                            : !known
                            ? tr(
                                'The edition does not say which reading arose from which. So only agreements are counted, '
                                'and nobody stands above another.',
                              )
                            : _view == _View.tree
                            ? tr(
                                'Each text stands below the older one with which it agrees most. This is said of the '
                                'texts, not of the manuscripts: a late copy can have an old text.',
                              )
                            : _changes.isEmpty
                            ? tr('No change was made more than once.')
                            : tr(
                                'Readings that several witnesses do not have from their nearest ancestors. Either the '
                                'same change was made more than once, or a scribe used another copy too.',
                              ),
                        style: small,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr('{0} places are compared.', [grouped(_family.places.length)]),
                        style: small,
                      ),
                    ],
                    const SizedBox(height: 12),
                  ],
                );
              }
              if (i == rows + 1) {
                final out = _family.leftOut.keys;
                if (!enough || out.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Text(
                    tr('Too little is known of: {0}', [
                      out.map((w) => _name(_states, w)).join(', '),
                    ]),
                    style: small,
                  ),
                );
              }
              if (_showSplits) {
                if (i == 1) {
                  final shelf = ShelfScope.read(context);
                  final colors = theme.colorScheme;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Neighbor-Joining · Fitch parsimony: $_parsimony changes',
                                style: theme.textTheme.titleSmall,
                              ),
                              if (_matrix.witnesses.length >= 2)
                                ChoiceMenu<String>(
                                  label: 'Root',
                                  value: _rootMode,
                                  options: [
                                    const ('midpoint', 'Midpoint'),
                                    const ('none', 'Unrooted'),
                                    for (final w in _matrix.witnesses)
                                      (w, 'Outgroup: ${_name(_states, w)}'),
                                  ],
                                  onChanged: (mode) => setState(() {
                                    _rootMode = mode;
                                    _applyRoot();
                                  }),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (_matrix.witnesses.length >= 2)
                            SizedBox(
                              height: (_matrix.witnesses.length * 28.0).clamp(140.0, 320.0),
                              child: CustomPaint(
                                painter: _PhylogenyTreePainter(
                                  root: _rootedTree,
                                  labelOf: (id) => _name(_states, id),
                                  lineColor: colors.primary,
                                  nodeColor: colors.secondary,
                                  textColor: colors.onSurface,
                                ),
                              ),
                            ),
                          const SizedBox(height: 6),
                          SelectableText(_njNewick, style: small),
                          const SizedBox(height: 6),
                          Text(
                            'PAUP* diagnostics: CI=${_diagnostics.ensembleCi.toStringAsFixed(2)} · '
                            'RI=${_diagnostics.ensembleRi.toStringAsFixed(2)} · '
                            'homoplastic sites: ${_diagnostics.homoplasticSites}/${_diagnostics.sites.length} · '
                            'NJ↔UPGMA RF=${_rfNjUpgma.distance}/${_rfNjUpgma.maxDistance}',
                            style: small,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Contamination: ${_splitNetwork.incompatiblePairs} incompatible split pairs '
                            '(reticulation ${(_splitNetwork.reticulationRatio * 100).toStringAsFixed(1)}%)',
                            style: small,
                          ),
                          if (_bootstrap.clades.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Bootstrap (${_bootstrap.replicates}×): mean clade support '
                              '${(_bootstrap.meanSupport * 100).toStringAsFixed(0)}% · '
                              'top clade {${_bootstrap.clades.first.sideA.map((w) => _name(_states, w)).join(', ')}} '
                              '(${(_bootstrap.clades.first.support * 100).round()}%)',
                              style: small,
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                key: const ValueKey('copy-stemma-svg'),
                                icon: const Icon(Icons.polyline_outlined, size: 16),
                                label: const Text('Copy Stemma SVG'),
                                onPressed: () {
                                  final svg = renderTreeSvg(
                                    _rootedTree,
                                    bootstrap: _bootstrap,
                                    diagnostics: _diagnostics,
                                    title: _pack.info.shownTitle,
                                  );
                                  unawaited(Clipboard.setData(ClipboardData(text: svg)));
                                  shelf.notices.say('Copied stemma SVG');
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.account_tree_outlined, size: 16),
                                label: const Text('Copy Newick'),
                                onPressed: () {
                                  unawaited(
                                    Clipboard.setData(
                                      ClipboardData(text: _bootstrap.annotatedNewick),
                                    ),
                                  );
                                  shelf.notices.say('Copied Newick tree');
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.code, size: 16),
                                label: const Text('Copy NEXUS'),
                                onPressed: () {
                                  unawaited(
                                    Clipboard.setData(ClipboardData(text: _matrix.toNexus())),
                                  );
                                  shelf.notices.say('Copied NEXUS character matrix');
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.hub_outlined, size: 16),
                                label: const Text('Copy SplitsTree'),
                                onPressed: () {
                                  unawaited(
                                    Clipboard.setData(
                                      ClipboardData(text: _splitNetwork.toNexusSplits()),
                                    ),
                                  );
                                  shelf.notices.say('Copied SplitsTree NEXUS splits');
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.table_chart_outlined, size: 16),
                                label: const Text('Copy Agreement CSV'),
                                onPressed: () {
                                  unawaited(
                                    Clipboard.setData(
                                      ClipboardData(text: witnessAgreementCsv(_matrix)),
                                    ),
                                  );
                                  shelf.notices.say('Copied witness agreement matrix CSV');
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.publish_outlined, size: 16),
                                label: const Text('Publish edition'),
                                onPressed: () => unawaited(
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          ExportPage(_pack.info, initialFormat: 'web-edition'),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final split = nonTrivialSplits[i - 2];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '{${split.sideA.map((w) => _name(_states, w)).join(', ')}}  |  '
                    '{${split.sideB.map((w) => _name(_states, w)).join(', ')}}',
                  ),
                  subtitle: Text('Split weight ${split.weight.toStringAsFixed(4)}'),
                );
              }
              if (!known) return _nearest(_family.witnesses[i - 1]);
              return _view == _View.tree ? _branch(theme, i - 1) : _change(theme, i - 1);
            },
          ),
        ),
      ),
    );
  }

  Widget _nearest(String witness) {
    final kin = _family.kinOf(witness).reduce((a, b) => b.agreement > a.agreement ? b : a);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(_name(_states, witness)),
      subtitle: Text(
        tr('nearest to {0}, {1} % the same', [_name(_states, kin.other), _percent(kin)]),
      ),
      onTap: () => _open(witness),
    );
  }

  Widget _branch(ThemeData theme, int i) {
    final (depth, branch) = _tree[i];
    final Descent(:steps, :parents) = branch.descent;
    final mixed = [for (final k in branch.mixedWith) _name(_states, k.other)];
    return LayoutBuilder(
      builder: (context, box) {
        // Even a deep tree leaves half the width for the names.
        final step = min(22.0, box.maxWidth * 0.5 / _deepest);
        return InkWell(
          onTap: () => _open(branch.witness),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var d = 0; d < depth; d++)
                  Container(
                    width: step,
                    decoration: BoxDecoration(
                      border: BorderDirectional(
                        start: BorderSide(color: theme.colorScheme.outlineVariant),
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Text.rich(
                      TextSpan(
                        text: _name(_states, branch.witness),
                        style: theme.textTheme.titleSmall,
                        children: [
                          if (parents.isNotEmpty)
                            TextSpan(
                              text: [
                                '   ${steps == 1 ? tr('1 change') : tr('{0} changes', [grouped(steps)])}',
                                if (mixed.isNotEmpty) tr('also from {0}', [mixed.join(', ')]),
                              ].join(' · '),
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _change(ThemeData theme, int i) {
    final (:passage, :place, :origins) = _changes[i];
    final info = _pack.info;
    String words(String text) => text.isEmpty ? '–' : text;
    final edition = place.readings.where((r) => r.shown).firstOrNull?.text;
    return InkWell(
      onTap: widget.onJump == null ? null : () => _jump(passage),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              shownRef(_pack.refs[passage], info.references),
              style: theme.textTheme.labelMedium,
            ),
            Text(
              origins.reading.shown
                  ? words(origins.reading.text)
                  : '${words(edition ?? place.lemmaOf(_pack))} → ${words(origins.reading.text)}',
              textDirection: info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
              style: theme.textTheme.bodyLarge,
            ),
            Text(
              tr('{0} times: {1}', [
                origins.first.length,
                origins.first.map((w) => _name(_states, w)).join(', '),
              ]),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

String _name(TextStates states, String id) =>
    id == Genealogy.edition ? tr('Text of the edition') : stateLabel(id, states.states[id]!.label);

String _percent(Kinship k) => (k.agreement * 100).toStringAsFixed(1);

/// One witness and all others, the most similar ones first.
class _KinPage extends StatelessWidget {
  const _KinPage({required this.family, required this.states, required this.witness});

  final Genealogy family;
  final TextStates states;
  final String witness;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), name = _name(states, witness);
    final kin = [...family.kinOf(witness)]..sort((a, b) => b.agreement.compareTo(a.agreement));
    final descent = family.descentOf(witness);
    final parents = descent.parents.map((k) => _name(states, k.other)).join(', ');
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      bottomNavigationBar: const StatusBar(),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            itemCount: kin.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (family.hasDirection) ...[
                      Text(
                        descent.parents.isEmpty
                            ? tr('No other text is older on the whole.')
                            : descent.steps == 1
                            ? tr('From {0}, with 1 change', [parents])
                            : tr('From {0}, with {1} changes', [parents, grouped(descent.steps)]),
                        style: theme.textTheme.titleMedium,
                      ),
                      if (descent.parents.isNotEmpty)
                        Text(
                          [
                            tr(
                              'These are the fewest older texts from which all its readings can be explained.',
                            ),
                            if (descent.unexplained > 0)
                              tr('At {0} places no older text explains it.', [
                                grouped(descent.unexplained),
                              ]),
                            if (!descent.isExact)
                              tr('There may be a shorter explanation: not all were tried.'),
                          ].join(' '),
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                    SectionTitle(tr('Most similar texts')),
                  ],
                );
              }
              final k = kin[i - 1];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_name(states, k.other)),
                subtitle: Text(
                  [
                    tr('the same at {0} of {1} places', [grouped(k.agreeing), grouped(k.shared)]),
                    if (family.hasDirection)
                      tr('older at {0}, younger at {1}', [grouped(k.younger), grouped(k.older)]),
                  ].join(' · '),
                ),
                trailing: Text('${_percent(k)} %', style: theme.textTheme.titleSmall),
                onTap: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => _KinPage(family: family, states: states, witness: k.other),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PhylogenyTreePainter extends CustomPainter {
  _PhylogenyTreePainter({
    required this.root,
    required this.labelOf,
    required this.lineColor,
    required this.nodeColor,
    required this.textColor,
  });

  final PhyloNode root;
  final String Function(String id) labelOf;
  final Color lineColor, nodeColor, textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final leaves = <PhyloNode>[];
    void collect(PhyloNode n) {
      if (n.isLeaf) {
        leaves.add(n);
      } else {
        for (final c in n.children) {
          collect(c);
        }
      }
    }

    collect(root);
    if (leaves.isEmpty) return;

    final depth = <PhyloNode, double>{};
    var maxDepth = 0.0;
    void measure(PhyloNode n, double d) {
      depth[n] = d;
      if (d > maxDepth) maxDepth = d;
      for (final c in n.children) {
        measure(c, d + max(0.05, c.branchLength));
      }
    }

    measure(root, 0.0);
    if (maxDepth <= 0) maxDepth = 1.0;

    const leftPad = 14.0;
    const rightReserve = 120.0;
    const topPad = 14.0;
    const bottomPad = 14.0;
    final usableW = max(40.0, size.width - leftPad - rightReserve);
    final usableH = max(20.0, size.height - topPad - bottomPad);

    final yPos = <PhyloNode, double>{};
    for (var i = 0; i < leaves.length; i++) {
      yPos[leaves[i]] = leaves.length == 1
          ? topPad + usableH / 2
          : topPad + (usableH * i) / (leaves.length - 1);
    }

    double assignY(PhyloNode n) {
      if (yPos.containsKey(n)) return yPos[n]!;
      var sum = 0.0;
      for (final c in n.children) {
        sum += assignY(c);
      }
      final y = n.children.isEmpty ? topPad + usableH / 2 : sum / n.children.length;
      yPos[n] = y;
      return y;
    }

    assignY(root);

    double xOf(PhyloNode n) => leftPad + (depth[n]! / maxDepth) * usableW;

    final stroke = Paint()
      ..color = lineColor
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final dot = Paint()
      ..color = nodeColor
      ..style = PaintingStyle.fill;

    void drawNode(PhyloNode n) {
      final x = xOf(n), y = yPos[n]!;
      if (n.isLeaf) {
        canvas.drawCircle(Offset(x, y), 3.5, dot);
        final text = n.label == null ? '?' : labelOf(n.label!);
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w500),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: max(40.0, size.width - x - 10));
        tp.paint(canvas, Offset(x + 7, y - tp.height / 2));
        return;
      }
      var minY = double.infinity, maxY = -double.infinity;
      for (final c in n.children) {
        final cy = yPos[c]!;
        if (cy < minY) minY = cy;
        if (cy > maxY) maxY = cy;
        canvas.drawLine(Offset(x, cy), Offset(xOf(c), cy), stroke);
        drawNode(c);
      }
      if (n.children.length >= 2) {
        canvas.drawLine(Offset(x, minY), Offset(x, maxY), stroke);
      }
      canvas.drawCircle(Offset(x, y), 2.5, dot);
    }

    drawNode(root);
  }

  @override
  bool shouldRepaint(covariant _PhylogenyTreePainter oldDelegate) => oldDelegate.root != root;
}
