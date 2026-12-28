import 'package:flutter/rendering.dart' show RenderWrap, WrapParentData;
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
  final TextStyle? sourceStyle,
      mutedSourceStyle,
      smallStyle,
      belowStyle,
      mutedBelowStyle;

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
      if (a[i].from != b[i].from ||
          a[i].to != b[i].to ||
          a[i].sure != b[i].sure)
        return false;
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
    final sourceText = pack.layer('text')!;
    final sourceAfter = pack.layer('after')!;
    final otherText = other?.layer('text');
    final otherStripCase =
        other != null &&
        !widget.caseEndings &&
        hasCaseEndings(other.info.language);
    final hasMarksLayer = widget.points && pack.hasLayer(marksLayer);
    final points = widget.points, caseEndings = widget.caseEndings;
    final out = <_CachedUnit>[];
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
          ? originals?.line(
                  u,
                  OriginalLine.transliteration,
                  caseEndings: caseEndings,
                ) ??
                ''
          : '';
      var doubtfulMarks = false;
      if (hasMarksLayer && !hasSourceScores) {
        for (var t = u.from; t < u.to; t++) {
          if (AddedMarks.of(pack, t, caseEndings: caseEndings)?.doubtful ??
              false) {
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
        final w = sourceText.value(u.from),
            g = sourceAfter.value(u.from).trimRight();
        sourceWord = (g.isEmpty ? w : '$w$g').trim();
      } else {
        sourceWord = u.text(pack).trim();
      }
      out.add((
        sourceWord: sourceWord,
        latin: latin,
        gloss: gloss,
        rendered: rendered,
        sounds: sounds,
        doubtfulMarks: doubtfulMarks,
      ));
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
    final source =
        widget.sourceStyle ?? readingStyle(context, pack.info.language, size);
    final mutedSource =
        widget.mutedSourceStyle ??
        source.copyWith(color: colors.onSurfaceVariant);
    final small =
        widget.smallStyle ??
        Theme.of(
          context,
        ).textTheme.bodySmall!.copyWith(fontSize: size * 0.72, height: 1.35);
    final below = other == null
        ? null
        : widget.belowStyle ??
              readingStyle(
                context,
                other.info.language,
                size * 0.84,
              ).copyWith(height: 1.35);
    final mutedBelow = other == null
        ? null
        : widget.mutedBelowStyle ??
              below!.copyWith(color: colors.onSurfaceVariant);
    final direction = pack.info.rightToLeft
        ? TextDirection.rtl
        : TextDirection.ltr;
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
    final markedBg = hasMarked
        ? (widget.markedColor ?? markColor(context))
        : null;
    final sel = widget.selected;
    _ensureCachedUnits(hasSourceScores);

    Widget unit(int index) {
      final u = units[index];
      final cached = _cachedUnits[index];
      var chosen = sel != null && u.from < sel.$2 && u.to > sel.$1;
      if (!chosen && hasCounterparts) {
        for (var t = u.from; t < u.to; t++) {
          if (widget.counterparts.contains(t)) {
            chosen = true;
            break;
          }
        }
      }
      var found = false;
      if (hasMarked) {
        for (final m in widget.marked) {
          if (u.from < m.end && u.to > m.start) {
            found = true;
            break;
          }
        }
      }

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
          if (learning == null || severity[status]! > severity[learning]!)
            learning = status;
        }
      }
      final learningColor = switch (learning) {
        LearningStatus.mastered => Colors.green.withValues(alpha: .18),
        LearningStatus.declared => Colors.blue.withValues(alpha: .18),
        LearningStatus.learning => Colors.amber.withValues(alpha: .25),
        LearningStatus.unknown => Colors.red.withValues(alpha: .15),
        LearningStatus.unanalysed => colors.onSurfaceVariant.withValues(
          alpha: .09,
        ),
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
      final Widget column = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasSourceScores)
            _sourceScored(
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
          else
            Text(
              cached.sourceWord,
              style: cached.doubtfulMarks ? mutedSource : source,
              textDirection: direction,
              textScaler: scaler,
            ),
          if (cached.latin != null)
            Text(
              cached.latin!,
              style: small,
              textDirection: TextDirection.ltr,
              textScaler: scaler,
            ),
          if (cached.gloss != null)
            Text(
              cached.gloss!,
              style: small,
              textDirection: TextDirection.ltr,
              textScaler: scaler,
            ),
          if (other != null)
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
          if (cached.sounds.isNotEmpty)
            Text(
              cached.sounds,
              style: small,
              textDirection: TextDirection.ltr,
              textScaler: scaler,
            ),
        ],
      );
      final Widget padded = Padding(padding: _unitPadding, child: column);
      final Widget box = chosen || found || learningColor != null
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: chosen
                    ? colors.primaryContainer
                    : (found ? markedBg : learningColor),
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
      if (request == null ||
          !request.pending ||
          request.token < u.from ||
          request.token >= u.to) {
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
    return widget.cursor
        ? MouseRegion(cursor: SystemMouseCursors.click, child: grid)
        : grid;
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
          (AddedMarks.of(pack, t, caseEndings: widget.caseEndings)?.doubtful ??
              false);
      final start = length;
      final color = score != null && widget.scoreColors
          ? score.color(colors, widget.scoreLimits)
          : (doubtful ? colors.onSurfaceVariant : null);
      append(
        TextSpan(
          text: shownWord(
            pack,
            t,
            marks: widget.points,
            caseEndings: widget.caseEndings,
          ),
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
            text: shownWord(
              other,
              token,
              marks: false,
              caseEndings: widget.caseEndings,
            ),
            style: widget.scoreColors && score != null
                ? TextStyle(color: score.color(colors, widget.scoreLimits))
                : null,
          ),
        );
        if (score != null) {
          if (widget.scoreLabels)
            append(score.tag(below.fontSize ?? 14, colors));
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
