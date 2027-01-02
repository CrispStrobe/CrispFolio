import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart' show RenderWrap, SemanticsBinding, WrapParentData;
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
    this.lemmas = false,
    this.morphology = false,
    this.syntax = false,
    this.estimated = false,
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
  final bool transliteration, glosses, lemmas, morphology, syntax, estimated;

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

  /// Returns global screen rectangles of painted interlinear lines equal to
  /// [text] under [root], for widget tests inspecting the canvas-painted grid.
  static List<Rect> lineRectsOf(Element root, String text) {
    final out = <Rect>[];
    void visit(Element e) {
      final ro = e.renderObject;
      if (ro is _RenderInterlinearGrid && ro.attached && ro.hasSize) {
        ro.collectLineRects(text, out);
        return;
      }
      e.visitChildren(visit);
    }

    visit(root);
    return out;
  }
}

typedef _CachedUnit = ({
  String sourceWord,
  String? latin,
  String? lemma,
  String? form,
  String? syntax,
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

  @override
  void initState() {
    super.initState();
    SemanticsBinding.instance.addSemanticsEnabledListener(_semanticsChanged);
  }

  // Web accessibility can be enabled after the first canvas frame. Rebuild
  // mounted rows so each word immediately exposes its own tap action.
  void _semanticsChanged() => setState(() {});

  @override
  void dispose() {
    SemanticsBinding.instance.removeSemanticsEnabledListener(_semanticsChanged);
    super.dispose();
  }

  Pack? _cachedPack;
  List<InterlinearUnit>? _cachedUnitsInput;
  Pack? _cachedTranslation;
  OriginalWords? _cachedOriginals;
  (bool, bool, bool, bool, String)? _grammar;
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
    final grammar = (
      widget.lemmas,
      widget.morphology,
      widget.syntax,
      widget.estimated,
      widget.glosses ? appLanguage : '',
    );
    if (_grammar == grammar &&
        identical(_cachedPack, pack) &&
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
      grammar,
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
        String line(String Function(int) read) {
          final labels = [for (var i = u.from; i < u.to; i++) read(i)];
          return labels.map((label) => label.isEmpty ? '–' : label).join(' + ');
        }

        built.add((
          sourceWord: sourceWord,
          latin: latin,
          lemma: widget.lemmas
              ? line((i) => inlineLemma(pack, i, estimated: widget.estimated))
              : null,
          form: widget.morphology
              ? line((i) => inlineForm(pack, i, estimated: widget.estimated))
              : null,
          syntax: widget.syntax
              ? line((i) => inlineSyntax(pack, i, estimated: widget.estimated))
              : null,
          gloss:
              gloss ??
              (widget.glosses && !pack.hasLayer('gloss') && familyOf(pack.info.language) == 'latin'
                  ? line((i) => inlineLatinGloss(pack, i, appLanguage))
                  : null),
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
    _grammar = grammar;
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
    final dependency = widget.syntax && sel != null && sel.$2 == sel.$1 + 1
        ? inlineHead(pack, sel.$1)
        : null;
    _ensureCachedUnits(hasSourceScores);

    bool isChosen(InterlinearUnit u) {
      if (sel != null && u.from < sel.$2 && u.to > sel.$1) return true;
      if (dependency != null && dependency >= u.from && dependency < u.to) return true;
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
      if (cached.lemma case final lemma?) {
        target.add(Text(lemma, style: small, textDirection: direction, textScaler: scaler));
      }
      for (final tag in [?cached.form, ?cached.syntax]) {
        target.add(Text(tag, style: small, textDirection: TextDirection.ltr, textScaler: scaler));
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

    // Fast path: when neither the learning overlay, screen-reader semantics,
    // nor per-word confidence scores are active, paint all interlinear lines
    // directly inside a single LeafRenderObjectWidget backed by a shared LRU
    // TextPainter cache (eliminating ~90 Text/RichText/RenderParagraph subtrees
    // and SelectionArea registrations per verse).
    final useCanvasGrid =
        widget.learningProfile == null &&
        !SemanticsBinding.instance.semanticsEnabled &&
        !hasSourceScores &&
        otherScoreReader == null;
    if (useCanvasGrid) {
      List<bool>? unsureFlags;
      List<Color?>? highlightColors;
      int? revealIndex;
      final request = widget.reveal;
      final hasTranslation = other != null;
      for (var i = 0; i < units.length; i++) {
        final u = units[i];
        if (hasTranslation && !u.sure && _cachedUnits[i].rendered.isNotEmpty) {
          (unsureFlags ??= List<bool>.filled(units.length, false))[i] = true;
        }
        if (isChosen(u)) {
          (highlightColors ??= List<Color?>.filled(units.length, null))[i] =
              colors.primaryContainer;
        } else if (isMarked(u)) {
          (highlightColors ??= List<Color?>.filled(units.length, null))[i] = markedBg;
        }
        if (request != null && request.pending && request.token >= u.from && request.token < u.to) {
          revealIndex = i;
        }
      }
      final columnDirection = Directionality.of(context);
      BuildContext? gridContext;
      final grid = SelectionContainer.disabled(
        child: GestureDetector(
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
                units: _cachedUnits,
                unsureFlags: unsureFlags,
                highlightColors: highlightColors,
                hasTranslation: hasTranslation,
                sourceStyle: source,
                mutedSourceStyle: mutedSource,
                smallStyle: small,
                belowStyle: below,
                mutedBelowStyle: mutedBelow,
                unsureColor: colors.tertiary,
                direction: direction,
                otherDirection: otherDirection,
                columnDirection: columnDirection,
                textScaler: scaler,
              );
            },
          ),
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
        LearningStatus.unknown => Colors.grey.withValues(alpha: .20),
        LearningStatus.unanalysed => null,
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
    final grid = SelectionContainer.disabled(
      child: GestureDetector(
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

typedef _PainterKey = (String, TextStyle, TextDirection, TextScaler, double, Color?);

/// Shared bounded LRU cache of laid-out [TextPainter]s for interlinear word
/// lines. Reuses shaped paragraphs across verses (stopwords, transliterations,
/// punctuation) and disposes evicted native paragraphs to bound memory.
class _InterlinearPainterCache {
  static const _maxEntries = 2048;
  static final _entries = <_PainterKey, TextPainter>{};

  static TextPainter obtain(
    String text,
    TextStyle style,
    TextDirection dir,
    TextScaler scaler,
    double maxWidth,
    Color? unsureColor,
  ) {
    // A fractional width change can wrap a line and move the hit targets.
    final key = (text, style, dir, scaler, maxWidth, unsureColor);
    final hit = _entries.remove(key);
    if (hit != null) {
      _entries[key] = hit;
      return hit;
    }
    final span = unsureColor == null
        ? TextSpan(text: text, style: style)
        : TextSpan(
            style: style,
            children: [
              TextSpan(text: text),
              TextSpan(
                text: ' ?',
                style: TextStyle(color: unsureColor),
              ),
            ],
          );
    final painter = TextPainter(text: span, textDirection: dir, textScaler: scaler)
      ..layout(maxWidth: maxWidth);
    if (_entries.length >= _maxEntries) {
      final oldestKey = _entries.keys.first;
      _entries.remove(oldestKey)?.dispose();
    }
    _entries[key] = painter;
    return painter;
  }
}

typedef _RawLine = ({
  String text,
  TextStyle style,
  TextDirection dir,
  Color? unsureColor,
  double w,
  double h,
});

typedef _LaidOutLine = ({
  String text,
  TextStyle style,
  TextDirection dir,
  Color? unsureColor,
  Offset offset,
  double width,
  double height,
});

class _InterlinearGrid extends LeafRenderObjectWidget {
  const _InterlinearGrid({
    required this.units,
    required this.unsureFlags,
    required this.highlightColors,
    required this.hasTranslation,
    required this.sourceStyle,
    required this.mutedSourceStyle,
    required this.smallStyle,
    required this.belowStyle,
    required this.mutedBelowStyle,
    required this.unsureColor,
    required this.direction,
    required this.otherDirection,
    required this.columnDirection,
    required this.textScaler,
  });

  final List<_CachedUnit> units;
  final List<bool>? unsureFlags;
  final List<Color?>? highlightColors;
  final bool hasTranslation;
  final TextStyle sourceStyle, mutedSourceStyle, smallStyle;
  final TextStyle? belowStyle, mutedBelowStyle;
  final Color unsureColor;
  final TextDirection direction, otherDirection, columnDirection;
  final TextScaler textScaler;

  @override
  _RenderInterlinearGrid createRenderObject(BuildContext context) => _RenderInterlinearGrid(
    units: units,
    unsureFlags: unsureFlags,
    highlightColors: highlightColors,
    hasTranslation: hasTranslation,
    sourceStyle: sourceStyle,
    mutedSourceStyle: mutedSourceStyle,
    smallStyle: smallStyle,
    belowStyle: belowStyle,
    mutedBelowStyle: mutedBelowStyle,
    unsureColor: unsureColor,
    direction: direction,
    otherDirection: otherDirection,
    columnDirection: columnDirection,
    textScaler: textScaler,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderInterlinearGrid renderObject) {
    renderObject.update(
      units: units,
      unsureFlags: unsureFlags,
      highlightColors: highlightColors,
      hasTranslation: hasTranslation,
      sourceStyle: sourceStyle,
      mutedSourceStyle: mutedSourceStyle,
      smallStyle: smallStyle,
      belowStyle: belowStyle,
      mutedBelowStyle: mutedBelowStyle,
      unsureColor: unsureColor,
      direction: direction,
      otherDirection: otherDirection,
      columnDirection: columnDirection,
      textScaler: textScaler,
    );
  }
}

/// Lays out and paints grouped interlinear word lines directly on [Canvas]
/// inside a single leaf RenderObject, using [_InterlinearPainterCache] so
/// warm scrolling performs zero paragraph shaping and zero child widget mounts.
class _RenderInterlinearGrid extends RenderBox {
  _RenderInterlinearGrid({
    required this._units,
    required this._unsureFlags,
    required this._highlightColors,
    required this._hasTranslation,
    required this._sourceStyle,
    required this._mutedSourceStyle,
    required this._smallStyle,
    required this._belowStyle,
    required this._mutedBelowStyle,
    required this._unsureColor,
    required this._direction,
    required this._otherDirection,
    required this._columnDirection,
    required this._textScaler,
  });

  static const _spacing = 6.0;
  static const _runSpacing = 10.0;
  static const _padH = 5.0;
  static const _padV = 2.0;
  static const _radius = Radius.circular(6);

  List<_CachedUnit> _units;
  List<bool>? _unsureFlags;
  List<Color?>? _highlightColors;
  bool _hasTranslation;
  TextStyle _sourceStyle, _mutedSourceStyle, _smallStyle;
  TextStyle? _belowStyle, _mutedBelowStyle;
  Color _unsureColor;
  TextDirection _direction, _otherDirection, _columnDirection;
  TextScaler _textScaler;

  double _childMaxW = double.infinity;
  List<Rect> _unitRects = const [];
  List<_LaidOutLine> _lines = const [];
  double? _firstBaseline;

  void update({
    required List<_CachedUnit> units,
    required List<bool>? unsureFlags,
    required List<Color?>? highlightColors,
    required bool hasTranslation,
    required TextStyle sourceStyle,
    required TextStyle mutedSourceStyle,
    required TextStyle smallStyle,
    required TextStyle? belowStyle,
    required TextStyle? mutedBelowStyle,
    required Color unsureColor,
    required TextDirection direction,
    required TextDirection otherDirection,
    required TextDirection columnDirection,
    required TextScaler textScaler,
  }) {
    final layoutChanged =
        !listEquals(_units, units) ||
        !listEquals(_unsureFlags, unsureFlags) ||
        _hasTranslation != hasTranslation ||
        _sourceStyle != sourceStyle ||
        _mutedSourceStyle != mutedSourceStyle ||
        _smallStyle != smallStyle ||
        _belowStyle != belowStyle ||
        _mutedBelowStyle != mutedBelowStyle ||
        _unsureColor != unsureColor ||
        _direction != direction ||
        _otherDirection != otherDirection ||
        _columnDirection != columnDirection ||
        _textScaler != textScaler;
    final paintChanged = !listEquals(_highlightColors, highlightColors);
    _units = units;
    _unsureFlags = unsureFlags;
    _highlightColors = highlightColors;
    _hasTranslation = hasTranslation;
    _sourceStyle = sourceStyle;
    _mutedSourceStyle = mutedSourceStyle;
    _smallStyle = smallStyle;
    _belowStyle = belowStyle;
    _mutedBelowStyle = mutedBelowStyle;
    _unsureColor = unsureColor;
    _direction = direction;
    _otherDirection = otherDirection;
    _columnDirection = columnDirection;
    _textScaler = textScaler;
    if (layoutChanged) {
      markNeedsLayout();
    } else if (paintChanged) {
      markNeedsPaint();
    }
  }

  int? unitIndexAt(Offset pos) {
    for (var i = 0; i < _unitRects.length; i++) {
      if (_unitRects[i].contains(pos)) return i;
    }
    return null;
  }

  Rect? rectOfUnit(int index) => index >= 0 && index < _unitRects.length ? _unitRects[index] : null;

  void collectLineRects(String query, List<Rect> out) {
    final transform = getTransformTo(null);
    for (final line in _lines) {
      final matches = line.text == query || (line.unsureColor != null && '${line.text} ?' == query);
      if (matches) {
        final local = Rect.fromLTWH(line.offset.dx, line.offset.dy, line.width, line.height);
        out.add(MatrixUtils.transformRect(transform, local));
      }
    }
  }

  @override
  void performLayout() {
    final unitCount = _units.length;
    if (unitCount == 0) {
      _unitRects = const [];
      _lines = const [];
      _firstBaseline = null;
      size = constraints.constrain(Size.zero);
      return;
    }
    final maxW = constraints.maxWidth;
    final childMaxW = maxW.isFinite ? math.max(0.0, maxW - _padH * 2) : double.infinity;
    _childMaxW = childMaxW;

    final contentW = List<double>.filled(unitCount, 0);
    final unitW = List<double>.filled(unitCount, 0);
    final unitH = List<double>.filled(unitCount, 0);
    final lineStarts = List<int>.filled(unitCount + 1, 0);
    final rawLines = <_RawLine>[];
    double? firstBaseline;

    void addLine(String text, TextStyle style, TextDirection dir, Color? unsure) {
      final painter = _InterlinearPainterCache.obtain(
        text,
        style,
        dir,
        _textScaler,
        childMaxW,
        unsure,
      );
      firstBaseline ??= _padV + painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      rawLines.add((
        text: text,
        style: style,
        dir: dir,
        unsureColor: unsure,
        w: painter.width,
        h: painter.height,
      ));
    }

    for (var u = 0; u < unitCount; u++) {
      final cached = _units[u];
      final startIdx = rawLines.length;
      lineStarts[u] = startIdx;
      addLine(
        cached.sourceWord,
        cached.doubtfulMarks ? _mutedSourceStyle : _sourceStyle,
        _direction,
        null,
      );
      if (cached.latin case final latin?) {
        addLine(latin, _smallStyle, TextDirection.ltr, null);
      }
      if (cached.lemma case final lemma?) addLine(lemma, _smallStyle, _direction, null);
      if (cached.form case final form?) addLine(form, _smallStyle, TextDirection.ltr, null);
      if (cached.syntax case final syntax?) addLine(syntax, _smallStyle, TextDirection.ltr, null);
      if (cached.gloss case final gloss?) {
        addLine(gloss, _smallStyle, TextDirection.ltr, null);
      }
      if (_hasTranslation) {
        final rendered = cached.rendered;
        final unsure = _unsureFlags != null && _unsureFlags![u];
        addLine(
          rendered.isEmpty ? '–' : rendered,
          rendered.isEmpty ? _mutedBelowStyle! : _belowStyle!,
          _otherDirection,
          unsure ? _unsureColor : null,
        );
      }
      if (cached.sounds.isNotEmpty) {
        addLine(cached.sounds, _smallStyle, TextDirection.ltr, null);
      }
      var cw = 0.0;
      var ch = 0.0;
      for (var k = startIdx; k < rawLines.length; k++) {
        final l = rawLines[k];
        if (l.w > cw) cw = l.w;
        ch += l.h;
      }
      contentW[u] = cw;
      unitW[u] = cw + _padH * 2;
      unitH[u] = ch + _padV * 2;
    }
    lineStarts[unitCount] = rawLines.length;
    _firstBaseline = firstBaseline;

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
    final laidOut = <_LaidOutLine>[];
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
        final fromLine = lineStarts[u], toLine = lineStarts[u + 1];
        for (var k = fromLine; k < toLine; k++) {
          final l = rawLines[k];
          final cx = rtlCol ? left + _padH + (cw - l.w) : left + _padH;
          laidOut.add((
            text: l.text,
            style: l.style,
            dir: l.dir,
            unsureColor: l.unsureColor,
            offset: Offset(cx, cy),
            width: l.w,
            height: l.h,
          ));
          cy += l.h;
        }
      }
      y += runHeights[r];
    }
    _unitRects = rects;
    _lines = laidOut;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    if (_highlightColors case final highlights?) {
      Paint? paint;
      for (var i = 0; i < _unitRects.length && i < highlights.length; i++) {
        final color = highlights[i];
        if (color == null) continue;
        (paint ??= Paint()).color = color;
        canvas.drawRRect(RRect.fromRectAndRadius(_unitRects[i].shift(offset), _radius), paint);
      }
    }
    for (final line in _lines) {
      final painter = _InterlinearPainterCache.obtain(
        line.text,
        line.style,
        line.dir,
        _textScaler,
        _childMaxW,
        line.unsureColor,
      );
      painter.paint(canvas, offset + line.offset);
    }
  }

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) => _firstBaseline;
}
