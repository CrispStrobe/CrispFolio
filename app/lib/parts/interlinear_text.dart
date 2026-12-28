import 'package:flutter/rendering.dart' show RenderWrap, WrapParentData;
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'word_score.dart';
import 'passage_text.dart';
import 'token_reveal.dart';
import '../words/words.dart';

/// Words with their transliteration, their gloss and the words of [translation]
/// that render them, one below the other.
class InterlinearText extends StatelessWidget {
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

  /// Optional precomputed theme/text styles from a shared row style so scrolling
  /// interlinear rows do not repeat [Theme.of] or [readingStyle] lookups.
  final ColorScheme? colors;
  final Color? markedColor;
  final TextScaler? textScaler;
  final TextStyle? sourceStyle, mutedSourceStyle, smallStyle, belowStyle, mutedBelowStyle;

  static const _unitPadding = EdgeInsets.symmetric(horizontal: 5, vertical: 2);
  static const _highlightRadius = BorderRadius.all(Radius.circular(6));

  @override
  Widget build(BuildContext context) {
    final other = translation;
    final colors = this.colors ?? Theme.of(context).colorScheme;
    final scaler = textScaler ?? MediaQuery.textScalerOf(context);
    final source = sourceStyle ?? readingStyle(context, pack.info.language, size);
    final mutedSource = mutedSourceStyle ?? source.copyWith(color: colors.onSurfaceVariant);
    final small =
        smallStyle ??
        Theme.of(context).textTheme.bodySmall!.copyWith(fontSize: size * 0.72, height: 1.35);
    final below = other == null
        ? null
        : belowStyle ??
              readingStyle(context, other.info.language, size * 0.84).copyWith(height: 1.35);
    final mutedBelow = other == null
        ? null
        : mutedBelowStyle ?? below!.copyWith(color: colors.onSurfaceVariant);
    final direction = pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;
    final otherDirection = other != null && other.info.rightToLeft
        ? TextDirection.rtl
        : TextDirection.ltr;
    final checkScores = scoreColors || scoreLabels;
    final hasSourceScores =
        checkScores &&
        (pack.hasLayer('mt-score') ||
            (originals != null && other != null && pack.hasLayer(linkLayer(other.info.id))));
    final otherScoreReader = other != null && checkScores
        ? WordScoreReader.of(other, pack.info.id)
        : null;
    final sourceText = pack.layer('text')!;
    final sourceAfter = pack.layer('after')!;
    final otherText = other?.layer('text');
    final otherAfter = other?.layer('after');
    final otherStripCase = other != null && !caseEndings && hasCaseEndings(other.info.language);
    final hasMarksLayer = points && pack.hasLayer(marksLayer);
    final hasCounterparts = counterparts.isNotEmpty;
    final hasMarked = marked.isNotEmpty;
    final markedBg = hasMarked ? (markedColor ?? markColor(context)) : null;
    final sel = selected;

    Widget unit(InterlinearUnit u) {
      final latin = transliteration
          ? u.transliteration(pack, marks: points, caseEndings: caseEndings)
          : null;
      final gloss = glosses ? u.gloss(pack)?.replaceAll('.', ' ') : null;
      final String rendered;
      if (other == null) {
        rendered = '';
      } else if (originals != null) {
        rendered = originals!.text(u, caseEndings: caseEndings);
      } else if (u.words.isEmpty) {
        rendered = '';
      } else if (u.words.length == 1 && !otherStripCase) {
        rendered = otherText!.value(u.words.first);
      } else {
        rendered = u.translationText(other, caseEndings: caseEndings);
      }
      final sounds = transliteration
          ? originals?.line(u, OriginalLine.transliteration, caseEndings: caseEndings) ?? ''
          : '';
      var chosen = sel != null && u.from < sel.$2 && u.to > sel.$1;
      if (!chosen && hasCounterparts) {
        for (var t = u.from; t < u.to; t++) {
          if (counterparts.contains(t)) {
            chosen = true;
            break;
          }
        }
      }
      var found = false;
      if (hasMarked) {
        for (final m in marked) {
          if (u.from < m.end && u.to > m.start) {
            found = true;
            break;
          }
        }
      }
      var doubtfulMarks = false;
      if (hasMarksLayer && !hasSourceScores) {
        for (var t = u.from; t < u.to; t++) {
          if (AddedMarks.of(pack, t, caseEndings: caseEndings)?.doubtful ?? false) {
            doubtfulMarks = true;
            break;
          }
        }
      }
      String sourceWord() {
        if (points || !caseEndings) {
          return markedText(pack, u.from, u.to, marks: points, caseEndings: caseEndings).trim();
        }
        if (u.to == u.from + 1) {
          final w = sourceText.value(u.from), g = sourceAfter.value(u.from).trimRight();
          return (g.isEmpty ? w : '$w$g').trim();
        }
        return u.text(pack).trim();
      }

      final Widget column = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasSourceScores)
            PassageText(
              pack: pack,
              from: u.from,
              to: u.to,
              style: source,
              textScaler: scaler,
              points: points,
              caseEndings: caseEndings,
              scoreSource: other?.info.id,
              scoreLimits: scoreLimits,
              scoreColors: scoreColors,
              scoreLabels: scoreLabels,
              cursor: false,
            )
          else
            Text(
              sourceWord(),
              style: doubtfulMarks ? mutedSource : source,
              textDirection: direction,
              textScaler: scaler,
            ),
          if (latin != null)
            Text(latin, style: small, textDirection: TextDirection.ltr, textScaler: scaler),
          if (gloss != null)
            Text(gloss, style: small, textDirection: TextDirection.ltr, textScaler: scaler),
          if (other != null)
            _translation(
              other,
              u,
              rendered,
              below!,
              mutedBelow!,
              otherDirection,
              otherScoreReader,
              otherAfter,
              colors,
              scaler,
            ),
          if (sounds.isNotEmpty)
            Text(sounds, style: small, textDirection: TextDirection.ltr, textScaler: scaler),
        ],
      );
      final Widget padded = Padding(padding: _unitPadding, child: column);
      final Widget box = chosen || found
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: chosen ? colors.primaryContainer : markedBg,
                borderRadius: _highlightRadius,
              ),
              child: padded,
            )
          : padded;
      final child = Semantics(button: true, onTap: () => onWord(u.from), child: box);
      final request = reveal;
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
            onWord(units[i].from);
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
            children: [for (final u in units) unit(u)],
          );
        },
      ),
    );
    return cursor ? MouseRegion(cursor: SystemMouseCursors.click, child: grid) : grid;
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

    if (originals != null || rendered.isEmpty) {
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
            text: shownWord(other, token, marks: false, caseEndings: caseEndings),
            style: scoreColors && score != null
                ? TextStyle(color: score.color(colors, scoreLimits))
                : null,
          ),
        );
        if (score != null) {
          if (scoreLabels) append(score.tag(below.fontSize ?? 14, colors));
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
