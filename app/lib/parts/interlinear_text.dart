import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart'
    show
        BoxHitTestResult,
        ContainerBoxParentData,
        ContainerRenderObjectMixin,
        RenderBoxContainerDefaultsMixin,
        RenderWrap,
        SemanticsBinding,
        WrapParentData;
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'word_score.dart';
import 'token_reveal.dart';
import '../words/words.dart';

/// Words with their transliteration, their gloss and the words of [translation]
/// that render them, one below the other.
class InterlinearText extends StatefulWidget {
  const InterlinearText({
    super.key,
    required this.pack,
    required this.units,
    required this.size,
    required this.onWord,
    this.translation,
    this.originals,
    this.transliteration = true,
    this.glosses = true,
    this.scoreLimits = const (mt: .5, al: .5),
    this.scoreColors = false,
    this.scoreLabels = false,
    this.points = false,
    this.caseEndings = true,
    this.marked = const [],
    this.reveal,
    this.selected,
    this.counterparts = const {},
    this.cursor = true,
    this.colors,
    this.markedColor,
    this.textScaler,
    this.sourceStyle,
    this.mutedSourceStyle,
    this.smallStyle,
    this.belowStyle,
    this.mutedBelowStyle,
    this.learningProfile,
  });

  final Pack pack;

  /// The words, from [interlinear].
  final List<InterlinearUnit> units;

  /// A text whose words are linked to those of [pack].
  final Pack? translation;

  /// If [pack] is a translation of that text instead: its words, for a reverse
  /// interlinear text.
  final OriginalWords? originals;
  final double size;
  final bool transliteration, glosses;

  /// Whether words stand with the points or accents that a program added.
  final ScoreLimits scoreLimits;
  final bool scoreColors, scoreLabels;
  final bool points;

  /// Whether Arabic words keep their final case and mood vowels.
  final bool caseEndings;
  final List<Span> marked;
  final TokenReveal? reveal;
  final (int, int)? selected;
  final Set<int> counterparts;
  final void Function(int token) onWord;

  /// Whether to wrap the interlinear grid in a [MouseRegion] with a click cursor.
  /// Callers that already provide a row-level [MouseRegion] can set this false.
  final bool cursor;
  final LearningProfile? learningProfile;

  /// Optional precomputed theme/text styles from a shared row style so scrolling
  /// interlinear rows do not repeat [Theme.of] or [readingStyle] lookups.
  final ColorScheme? colors;
  final Color? markedColor;
  final TextScaler? textScaler;
  final TextStyle? sourceStyle, mutedSourceStyle, smallStyle, belowStyle, mutedBelowStyle;

  @override
  State<InterlinearText> createState() => _InterlinearTextState();
}

typedef _CachedUnit = ({
  String sourceWord,
  String? latin,
  String? gloss,
  String rendered,
  String sounds,
  bool doubtfulMarks,
});

typedef _UnitEntry = ({List<InterlinearUnit> units, List<_CachedUnit> strings});

// A long-lived source must not retain entire translations after a switch.
final _translationKeys = Expando<Object>();

/// Persistent per-pack cache of precomputed interlinear unit strings so
/// scrolling back through previously visited verses avoids recomputing
/// transliterations, glosses, and translation text.
final _interlinearUnitCaches = Expando<Map<Object, _UnitEntry>>();
const _interlinearUnitCacheMax = 512;

class _InterlinearTextState extends State<InterlinearText> {
  static const _unitPadding = EdgeInsets.symmetric(horizontal: 5, vertical: 2);
  static const _highlightRadius = BorderRadius.all(Radius.circular(6));

  Pack? _cachedPack;
  List<InterlinearUnit>? _cachedUnitsInput;
  Pack? _cachedTranslation;
  OriginalWords? _cachedOriginals;
  bool _cachedTransliteration = false,
      _cachedGlosses = false,
      _cachedPoints = false,
      _cachedCaseEndings = true,
      _cachedHasSourceScores = false;
  List<_CachedUnit> _cachedUnits = const [];

  static bool _sameUnits(List<InterlinearUnit>? a, List<InterlinearUnit> b) {
    if (identical(a, b)) return true;
    if (a == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final left = a[i], right = b[i];
      if (left.from != right.from ||
          left.to != right.to ||
          left.sure != right.sure ||
          !listEquals(left.words, right.words) ||
          !listEquals(left.again, right.again)) {
        return false;
      }
    }
    return true;
  }

  void _ensureCachedUnits(bool hasSourceScores) {
    final pack = widget.pack;
    final units = widget.units;
    final other = widget.translation;
    final originals = widget.originals;
    if (identical(_cachedPack, pack) &&
        _sameUnits(_cachedUnitsInput, units) &&
        identical(_cachedTranslation, other) &&
        identical(_cachedOriginals, originals) &&
        _cachedTransliteration == widget.transliteration &&
        _cachedGlosses == widget.glosses &&
        _cachedPoints == widget.points &&
        _cachedCaseEndings == widget.caseEndings &&
        _cachedHasSourceScores == hasSourceScores) {
      return;
    }
    final points = widget.points, caseEndings = widget.caseEndings;
    final packCache = _interlinearUnitCaches[pack] ??= <Object, _UnitEntry>{};
    final cacheKey = (
      units.isEmpty ? -1 : units.first.from,
      units.isEmpty ? -1 : units.last.to,
      units.length,
      other == null ? null : (_translationKeys[other] ??= Object()),
      originals == null ? null : (_translationKeys[originals.original] ??= Object()),
      widget.transliteration,
      widget.glosses,
      points,
      caseEndings,
      hasSourceScores,
    );
    // Equal span and column count do not imply equal alignment. A reader
    // can move a link without changing the source or translated edition.
    final hit = packCache[cacheKey];
    var out = hit != null && _sameUnits(hit.units, units) ? hit.strings : null;
    if (out == null) {
      final sourceText = pack.layer('text')!;
      final sourceAfter = pack.layer('after')!;
      final otherText = other?.layer('text');
      final otherStripCase = other != null && !caseEndings && hasCaseEndings(other.info.language);
      final hasMarksLayer = points && pack.hasLayer(marksLayer);
      final built = <_CachedUnit>[];
      for (final u in units) {
        final latin = widget.transliteration
            ? u.transliteration(pack, marks: points, caseEndings: caseEndings)
            : null;
        final gloss = widget.glosses ? u.gloss(pack)?.replaceAll('.', ' ') : null;
        final String rendered;
        if (other == null) {
          rendered = '';
        } else if (originals != null) {
          rendered = originals.text(u, caseEndings: caseEndings);
        } else if (u.words.isEmpty) {
          rendered = '';
        } else if (u.words.length == 1 && !otherStripCase) {
          rendered = otherText!.value(u.words.first);
        } else {
          rendered = u.translationText(other, caseEndings: caseEndings);
        }
        final sounds = widget.transliteration
            ? originals?.line(u, OriginalLine.transliteration, caseEndings: caseEndings) ?? ''
            : '';
        var doubtfulMarks = false;
        if (hasMarksLayer && !hasSourceScores) {
          for (var t = u.from; t < u.to; t++) {
            if (AddedMarks.of(pack, t, caseEndings: caseEndings)?.doubtful ?? false) {
              doubtfulMarks = true;
              break;
            }
          }
        }
        final String sourceWord;
        if (hasSourceScores) {
          sourceWord = '';
        } else if (points || !caseEndings) {
          sourceWord = markedText(
            pack,
            u.from,
            u.to,
            marks: points,
            caseEndings: caseEndings,
          ).trim();
        } else if (u.to == u.from + 1) {
          final w = sourceText.value(u.from), g = sourceAfter.value(u.from).trimRight();
          sourceWord = (g.isEmpty ? w : '$w$g').trim();
        } else {
          sourceWord = u.text(pack).trim();
        }
        built.add((
          sourceWord: sourceWord,
          latin: latin,
          gloss: gloss,
          rendered: rendered,
          sounds: sounds,
          doubtfulMarks: doubtfulMarks,
        ));
      }
      if (packCache.length >= _interlinearUnitCacheMax) {
        packCache.remove(packCache.keys.first);
      }
      packCache[cacheKey] = (units: units, strings: built);
      out = built;
    }
    _cachedPack = pack;
    _cachedUnitsInput = units;
    _cachedTranslation = other;
    _cachedOriginals = originals;
    _cachedTransliteration = widget.transliteration;
    _cachedGlosses = widget.glosses;
    _cachedPoints = points;
    _cachedCaseEndings = caseEndings;
    _cachedHasSourceScores = hasSourceScores;
    _cachedUnits = out;
  }

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack;
    final units = widget.units;
    final other = widget.translation;
    final size = widget.size;
    final colors = widget.colors ?? Theme.of(context).colorScheme;
    final scaler = widget.textScaler ?? MediaQuery.textScalerOf(context);
    final source = widget.sourceStyle ?? readingStyle(context, pack.info.language, size);
    final mutedSource = widget.mutedSourceStyle ?? source.copyWith(color: colors.onSurfaceVariant);
    final small =
        widget.smallStyle ??
        Theme.of(context).textTheme.bodySmall!.copyWith(fontSize: size * 0.72, height: 1.35);
    final below = other == null
        ? null
        : widget.belowStyle ??
              readingStyle(context, other.info.language, size * 0.84).copyWith(height: 1.35);
    final mutedBelow = other == null
        ? null
        : widget.mutedBelowStyle ?? below!.copyWith(color: colors.onSurfaceVariant);
    final direction = pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;
    final otherDirection = other != null && other.info.rightToLeft
        ? TextDirection.rtl
        : TextDirection.ltr;
    final checkScores = widget.scoreColors || widget.scoreLabels;
    final sourceScoreReader =
        checkScores &&
            (pack.hasLayer('mt-score') ||
                (widget.originals != null &&
                    other != null &&
                    pack.hasLayer(linkLayer(other.info.id))))
        ? WordScoreReader.of(pack, other?.info.id)
        : null;
    final hasSourceScores = sourceScoreReader != null;
    final otherScoreReader = other != null && checkScores
        ? WordScoreReader.of(other, pack.info.id)
        : null;
    final sourceAfter = pack.layer('after')!;
    final otherAfter = other?.layer('after');
    final hasMarksLayer = widget.points && pack.hasLayer(marksLayer);
    final hasCounterparts = widget.counterparts.isNotEmpty;
    final hasMarked = widget.marked.isNotEmpty;
    final markedBg = hasMarked ? (widget.markedColor ?? markColor(context)) : null;
    final sel = widget.selected;
    _ensureCachedUnits(hasSourceScores);

    bool isChosen(InterlinearUnit u) {
      if (sel != null && u.from < sel.$2 && u.to > sel.$1) return true;
      if (hasCounterparts) {
        for (var t = u.from; t < u.to; t++) {
          if (widget.counterparts.contains(t)) return true;
        }
      }
      return false;
    }

    bool isMarked(InterlinearUnit u) {
      if (!hasMarked) return false;
      for (final m in widget.marked) {
        if (u.from < m.end && u.to > m.start) return true;
      }
      return false;
    }

    void addUnitLines(int index, List<Widget> target) {
      final u = units[index];
      final cached = _cachedUnits[index];
      target.add(
        hasSourceScores
            ? _sourceScored(
                pack,
                u,
                source,
                direction,
                sourceScoreReader,
                sourceAfter,
                hasMarksLayer,
                colors,
                scaler,
              )
            : Text(
                cached.sourceWord,
                style: cached.doubtfulMarks ? mutedSource : source,
                textDirection: direction,
                textScaler: scaler,
              ),
      );
      if (cached.latin != null) {
        target.add(
          Text(cached.latin!, style: small, textDirection: TextDirection.ltr, textScaler: scaler),
        );
      }
      if (cached.gloss != null) {
        target.add(
          Text(cached.gloss!, style: small, textDirection: TextDirection.ltr, textScaler: scaler),
        );
      }
      if (other != null) {
        target.add(
          _translation(
            other,
            u,
            cached.rendered,
            below!,
            mutedBelow!,
            otherDirection,
            otherScoreReader,
            otherAfter,
            colors,
            scaler,
          ),
        );
      }
      if (cached.sounds.isNotEmpty) {
        target.add(
          Text(cached.sounds, style: small, textDirection: TextDirection.ltr, textScaler: scaler),
        );
      }
    }

    // Fast path: when neither the learning overlay nor screen-reader semantics
    // are active, lay out all unit lines inside a single custom RenderBox
    // (_InterlinearGrid), avoiding ~120 Column/Padding/DecoratedBox/Semantics
    // RenderObjects per verse while preserving every Text widget child.
    final useFlatGrid =
        widget.learningProfile == null && !SemanticsBinding.instance.semanticsEnabled;
    if (useFlatGrid) {
      final children = <Widget>[];
      final lineCounts = List<int>.filled(units.length, 0);
      final highlightColors = List<Color?>.filled(units.length, null);
      int? revealIndex;
      final request = widget.reveal;
      for (var i = 0; i < units.length; i++) {
        final u = units[i];
        final startLen = children.length;
        addUnitLines(i, children);
        lineCounts[i] = children.length - startLen;
        if (isChosen(u)) {
          highlightColors[i] = colors.primaryContainer;
        } else if (isMarked(u)) {
          highlightColors[i] = markedBg;
        }
        if (request != null && request.pending && request.token >= u.from && request.token < u.to) {
          revealIndex = i;
        }
      }
      final columnDirection = Directionality.of(context);
      BuildContext? gridContext;
      final grid = GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.translucent,
        onTapUp: (details) {
          final ctx = gridContext;
          if (ctx == null || !ctx.mounted) return;
          final ro = ctx.findRenderObject();
          if (ro is! _RenderInterlinearGrid || !ro.hasSize) return;
          final idx = ro.unitIndexAt(details.localPosition);
          if (idx != null) widget.onWord(units[idx].from);
        },
        child: Builder(
          builder: (ctx) {
            gridContext = ctx;
            if (revealIndex case final rIdx?) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!ctx.mounted || !request!.pending) return;
                final ro = ctx.findRenderObject();
                if (ro is _RenderInterlinearGrid && ro.hasSize) {
                  if (ro.rectOfUnit(rIdx) case final rect?) {
                    request.show(ctx, ro, rect);
                  }
                }
              });
            }
            return _InterlinearGrid(
              lineCounts: lineCounts,
              highlightColors: highlightColors,
              direction: direction,
              columnDirection: columnDirection,
              children: children,
            );
          },
        ),
      );
      final wrapped = widget.cursor
          ? MouseRegion(cursor: SystemMouseCursors.click, child: grid)
          : grid;
      return wrapped;
    }

    Widget unit(int index) {
      final u = units[index];
      final chosen = isChosen(u);
      final found = !chosen && isMarked(u);

      // In an interlinear unit containing multiple written tokens, use the
      // least certain status; selection/search retain their own priority.
      LearningStatus? learning;
      if (widget.learningProfile case final profile?) {
        const severity = {
          LearningStatus.mastered: 0,
          LearningStatus.declared: 1,
          LearningStatus.learning: 2,
          LearningStatus.unknown: 3,
          LearningStatus.unanalysed: 4,
        };
        for (var t = u.from; t < u.to; t++) {
          final status = profile.status(LearningKey.at(pack, t));
          if (learning == null || severity[status]! > severity[learning]!) learning = status;
        }
      }
      final learningColor = switch (learning) {
        LearningStatus.mastered => Colors.green.withValues(alpha: .18),
        LearningStatus.declared => Colors.blue.withValues(alpha: .18),
        LearningStatus.learning => Colors.amber.withValues(alpha: .25),
        LearningStatus.unknown => Colors.red.withValues(alpha: .15),
        LearningStatus.unanalysed => colors.onSurfaceVariant.withValues(alpha: .09),
        null => null,
      };
      final learningLabel = switch (learning) {
        LearningStatus.mastered => tr('mastered'),
        LearningStatus.declared => tr('declared'),
        LearningStatus.learning => tr('learning'),
        LearningStatus.unknown => tr('unknown'),
        LearningStatus.unanalysed => tr('unanalysed'),
        null => null,
      };
      final lines = <Widget>[];
      addUnitLines(index, lines);
      final Widget column = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines,
      );
      final Widget padded = Padding(padding: _unitPadding, child: column);
      final Widget box = chosen || found || learningColor != null
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: chosen ? colors.primaryContainer : (found ? markedBg : learningColor),
                borderRadius: _highlightRadius,
              ),
              child: padded,
            )
          : padded;
      final child = Semantics(
        button: true,
        label: learningLabel,
        onTap: () => widget.onWord(u.from),
        child: box,
      );
      final request = widget.reveal;
      if (request == null || !request.pending || request.token < u.from || request.token >= u.to) {
        return child;
      }
      return Builder(
        builder: (unitContext) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!unitContext.mounted || !request.pending) return;
            final box = unitContext.findRenderObject();
            if (box is RenderBox && box.hasSize) {
              request.show(unitContext, box, Offset.zero & box.size);
            }
          });
          return child;
        },
      );
    }

    // One GestureDetector for the whole Wrap instead of one per word: hit-test
    // RenderWrap's direct children only on tap, avoiding ~25 TapGestureRecognizers
    // and RenderPointerListeners per interlinear verse.
    BuildContext? wrapContext;
    final grid = GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.translucent,
      onTapUp: (details) {
        final ctx = wrapContext;
        if (ctx == null || !ctx.mounted) return;
        final wrap = ctx.findRenderObject();
        if (wrap is! RenderWrap || !wrap.hasSize) return;
        final pos = details.localPosition;
        var child = wrap.firstChild;
        for (var i = 0; child != null && i < units.length; i++) {
          final data = child.parentData! as WrapParentData;
          if (child.hasSize && (data.offset & child.size).contains(pos)) {
            widget.onWord(units[i].from);
            return;
          }
          child = data.nextSibling;
        }
      },
      child: Builder(
        builder: (ctx) {
          wrapContext = ctx;
          return Wrap(
            textDirection: direction,
            spacing: 6,
            runSpacing: 10,
            children: [for (var i = 0; i < units.length; i++) unit(i)],
          );
        },
      ),
    );
    final wrapped = widget.cursor
        ? MouseRegion(cursor: SystemMouseCursors.click, child: grid)
        : grid;
    return wrapped;
  }

  Widget _sourceScored(
    Pack pack,
    InterlinearUnit unit,
    TextStyle source,
    TextDirection direction,
    WordScoreReader scoreReader,
    Layer after,
    bool hasMarksLayer,
    ColorScheme colors,
    TextScaler scaler,
  ) {
    final spans = <TextSpan>[];
    final ranges = <(int, int, WordScore)>[];
    final fontSize = source.fontSize ?? 16;
    var length = 0;
    void append(TextSpan span) {
      spans.add(span);
      length += span.text!.length;
    }

    for (var t = unit.from; t < unit.to; t++) {
      final score = scoreReader.read(t);
      final doubtful =
          hasMarksLayer &&
          (AddedMarks.of(pack, t, caseEndings: widget.caseEndings)?.doubtful ?? false);
      final start = length;
      final color = score != null && widget.scoreColors
          ? score.color(colors, widget.scoreLimits)
          : (doubtful ? colors.onSurfaceVariant : null);
      append(
        TextSpan(
          text: shownWord(pack, t, marks: widget.points, caseEndings: widget.caseEndings),
          style: color == null ? null : TextStyle(color: color),
        ),
      );
      if (score != null) {
        if (widget.scoreLabels) append(score.tag(fontSize, colors));
        ranges.add((start, length, score));
      }
      var gap = after.value(t);
      if (t + 1 == unit.to) gap = gap.trimRight();
      if (gap.isNotEmpty) append(TextSpan(text: gap == ' / ' ? '\n' : gap));
    }
    final text = Text.rich(
      TextSpan(children: spans),
      style: source,
      textDirection: direction,
      textScaler: scaler,
    );
    return ranges.isEmpty ? text : ScoreHints(ranges: ranges, child: text);
  }

  Widget _translation(
    Pack other,
    InterlinearUnit unit,
    String rendered,
    TextStyle below,
    TextStyle mutedBelow,
    TextDirection otherDirection,
    WordScoreReader? scoreReader,
    Layer? after,
    ColorScheme colors,
    TextScaler scaler,
  ) {
    // Fast path: no word scores and link is certain — reuse [rendered] directly.
    if (scoreReader == null && (rendered.isEmpty || unit.sure)) {
      return Text(
        rendered.isEmpty ? '–' : rendered,
        style: rendered.isEmpty ? mutedBelow : below,
        textDirection: otherDirection,
        textScaler: scaler,
      );
    }
    final spans = <TextSpan>[];
    final ranges = <(int, int, WordScore)>[];
    var length = 0;
    void append(TextSpan span) {
      spans.add(span);
      length += span.text!.length;
    }

    if (widget.originals != null || rendered.isEmpty) {
      append(TextSpan(text: rendered.isEmpty ? '–' : rendered));
    } else {
      for (final (i, token) in unit.words.indexed) {
        if (i > 0) {
          final prev = unit.words[i - 1];
          append(
            TextSpan(
              text: token != prev + 1
                  ? ' … '
                  : after!.value(prev).isEmpty
                  ? ''
                  : ' ',
            ),
          );
        }
        final score = scoreReader?.read(token);
        final start = length;
        append(
          TextSpan(
            text: shownWord(other, token, marks: false, caseEndings: widget.caseEndings),
            style: widget.scoreColors && score != null
                ? TextStyle(color: score.color(colors, widget.scoreLimits))
                : null,
          ),
        );
        if (score != null) {
          if (widget.scoreLabels) append(score.tag(below.fontSize ?? 14, colors));
          ranges.add((start, length, score));
        }
      }
    }
    if (rendered.isNotEmpty && !unit.sure) {
      append(
        TextSpan(
          text: ' ?',
          semanticsLabel: tr(', doubtful'),
          style: TextStyle(color: colors.tertiary),
        ),
      );
    }
    final text = Text.rich(
      TextSpan(children: spans),
      style: rendered.isEmpty ? mutedBelow : below,
      textDirection: otherDirection,
      textScaler: scaler,
    );
    return ranges.isEmpty ? text : ScoreHints(ranges: ranges, child: text);
  }
}

class _InterlinearGrid extends MultiChildRenderObjectWidget {
  const _InterlinearGrid({
    required this.lineCounts,
    required this.highlightColors,
    required this.direction,
    required this.columnDirection,
    required super.children,
  });

  final List<int> lineCounts;
  final List<Color?> highlightColors;
  final TextDirection direction;
  final TextDirection columnDirection;

  @override
  _RenderInterlinearGrid createRenderObject(BuildContext context) => _RenderInterlinearGrid(
    lineCounts: lineCounts,
    highlightColors: highlightColors,
    direction: direction,
    columnDirection: columnDirection,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderInterlinearGrid renderObject) {
    renderObject
      ..lineCounts = lineCounts
      ..highlightColors = highlightColors
      ..direction = direction
      ..columnDirection = columnDirection;
  }
}

class _InterlinearGridParentData extends ContainerBoxParentData<RenderBox> {}

/// Lays out grouped interlinear word lines into wrapped runs with padded
/// highlight boxes inside one RenderObject, avoiding per-word Column, Padding,
/// DecoratedBox, and Semantics subtrees.
class _RenderInterlinearGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _InterlinearGridParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _InterlinearGridParentData> {
  _RenderInterlinearGrid({
    required List<int> lineCounts,
    required List<Color?> highlightColors,
    required TextDirection direction,
    required TextDirection columnDirection,
  }) : _lineCounts = lineCounts,
       _highlightColors = highlightColors,
       _direction = direction,
       _columnDirection = columnDirection;

  static const _spacing = 6.0;
  static const _runSpacing = 10.0;
  static const _padH = 5.0;
  static const _padV = 2.0;
  static const _radius = Radius.circular(6);

  List<int> _lineCounts;
  List<Color?> _highlightColors;
  TextDirection _direction;
  TextDirection _columnDirection;
  List<Rect> _unitRects = const [];

  static bool _sameInts(List<int> a, List<int> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameColors(List<Color?> a, List<Color?> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  set lineCounts(List<int> value) {
    if (_sameInts(_lineCounts, value)) return;
    _lineCounts = value;
    markNeedsLayout();
  }

  set highlightColors(List<Color?> value) {
    if (_sameColors(_highlightColors, value)) return;
    _highlightColors = value;
    markNeedsPaint();
  }

  set direction(TextDirection value) {
    if (_direction == value) return;
    _direction = value;
    markNeedsLayout();
  }

  set columnDirection(TextDirection value) {
    if (_columnDirection == value) return;
    _columnDirection = value;
    markNeedsLayout();
  }

  int? unitIndexAt(Offset pos) {
    for (var i = 0; i < _unitRects.length; i++) {
      if (_unitRects[i].contains(pos)) return i;
    }
    return null;
  }

  Rect? rectOfUnit(int index) => index >= 0 && index < _unitRects.length ? _unitRects[index] : null;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _InterlinearGridParentData) {
      child.parentData = _InterlinearGridParentData();
    }
  }

  @override
  void performLayout() {
    final unitCount = _lineCounts.length;
    if (unitCount == 0) {
      _unitRects = const [];
      size = constraints.constrain(Size.zero);
      return;
    }
    final maxW = constraints.maxWidth;
    final childMaxW = maxW.isFinite ? math.max(0.0, maxW - _padH * 2) : double.infinity;
    final childConstraints = BoxConstraints(maxWidth: childMaxW);

    final contentW = List<double>.filled(unitCount, 0);
    final unitW = List<double>.filled(unitCount, 0);
    final unitH = List<double>.filled(unitCount, 0);

    var child = firstChild;
    for (var u = 0; u < unitCount; u++) {
      final lines = _lineCounts[u];
      var cw = 0.0;
      var ch = 0.0;
      for (var k = 0; k < lines && child != null; k++) {
        child.layout(childConstraints, parentUsesSize: true);
        final cs = child.size;
        if (cs.width > cw) cw = cs.width;
        ch += cs.height;
        child = childAfter(child);
      }
      contentW[u] = cw;
      unitW[u] = cw + _padH * 2;
      unitH[u] = ch + _padV * 2;
    }

    final runStarts = <int>[];
    final runEnds = <int>[];
    final runHeights = <double>[];
    var runStart = 0;
    var runW = 0.0;
    var runH = 0.0;
    var maxRunW = 0.0;
    for (var u = 0; u < unitCount; u++) {
      final w = unitW[u], h = unitH[u];
      if (u > runStart && maxW.isFinite && runW + _spacing + w > maxW) {
        runStarts.add(runStart);
        runEnds.add(u);
        runHeights.add(runH);
        if (runW > maxRunW) maxRunW = runW;
        runStart = u;
        runW = w;
        runH = h;
      } else {
        if (u > runStart) runW += _spacing;
        runW += w;
        if (h > runH) runH = h;
      }
    }
    runStarts.add(runStart);
    runEnds.add(unitCount);
    runHeights.add(runH);
    if (runW > maxRunW) maxRunW = runW;

    var totalH = 0.0;
    for (var r = 0; r < runHeights.length; r++) {
      if (r > 0) totalH += _runSpacing;
      totalH += runHeights[r];
    }
    final width = maxW.isFinite ? maxW : maxRunW;
    size = constraints.constrain(Size(width, totalH));

    final rects = List<Rect>.filled(unitCount, Rect.zero);
    child = firstChild;
    var y = 0.0;
    final rtlRun = _direction == TextDirection.rtl;
    final rtlCol = _columnDirection == TextDirection.rtl;
    for (var r = 0; r < runStarts.length; r++) {
      if (r > 0) y += _runSpacing;
      final start = runStarts[r], end = runEnds[r];
      var x = rtlRun ? size.width : 0.0;
      for (var u = start; u < end; u++) {
        final uw = unitW[u], uh = unitH[u], cw = contentW[u];
        final left = rtlRun ? (x -= uw) : x;
        if (rtlRun) {
          x -= _spacing;
        } else {
          x += uw + _spacing;
        }
        rects[u] = Rect.fromLTWH(left, y, uw, uh);
        var cy = y + _padV;
        final lines = _lineCounts[u];
        for (var k = 0; k < lines && child != null; k++) {
          final cs = child.size;
          final cx = rtlCol ? left + _padH + (cw - cs.width) : left + _padH;
          (child.parentData! as _InterlinearGridParentData).offset = Offset(cx, cy);
          cy += cs.height;
          child = childAfter(child);
        }
      }
      y += runHeights[r];
    }
    _unitRects = rects;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    Paint? paint;
    for (var i = 0; i < _unitRects.length && i < _highlightColors.length; i++) {
      final color = _highlightColors[i];
      if (color == null) continue;
      (paint ??= Paint()).color = color;
      context.canvas.drawRRect(
        RRect.fromRectAndRadius(_unitRects[i].shift(offset), _radius),
        paint,
      );
    }
    defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);
}
