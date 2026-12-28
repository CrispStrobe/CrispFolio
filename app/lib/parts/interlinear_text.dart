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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final source = readingStyle(context, pack.info.language, size);
    final mutedSource = source.copyWith(color: colors.onSurfaceVariant);
    final small = theme.textTheme.bodySmall!.copyWith(fontSize: size * 0.72, height: 1.35);
    final other = translation;
    final below = other == null
        ? null
        : readingStyle(context, other.info.language, size * 0.84).copyWith(height: 1.35);
    final mutedBelow = below?.copyWith(color: colors.onSurfaceVariant);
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
    final otherAfter = other?.layer('after');
    final hasMarksLayer = points && pack.hasLayer(marksLayer);
    final hasCounterparts = counterparts.isNotEmpty;
    final hasMarked = marked.isNotEmpty;
    final markedBg = hasMarked ? markColor(context) : null;
    final sel = selected;

    Widget unit(InterlinearUnit u) {
      final latin = transliteration
          ? u.transliteration(pack, marks: points, caseEndings: caseEndings)
          : null;
      final gloss = glosses ? u.gloss(pack)?.replaceAll('.', ' ') : null;
      final rendered = other == null
          ? ''
          : originals?.text(u, caseEndings: caseEndings) ??
                u.translationText(other, caseEndings: caseEndings);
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
              points || !caseEndings
                  ? markedText(pack, u.from, u.to, marks: points, caseEndings: caseEndings).trim()
                  : u.text(pack).trim(),
              style: doubtfulMarks ? mutedSource : source,
              textDirection: direction,
            ),
          if (latin != null) Text(latin, style: small, textDirection: TextDirection.ltr),
          if (gloss != null) Text(gloss, style: small, textDirection: TextDirection.ltr),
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
            ),
          if (sounds.isNotEmpty) Text(sounds, style: small, textDirection: TextDirection.ltr),
        ],
      );
      final Widget padded = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        child: column,
      );
      final Widget box = chosen || found
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: chosen ? colors.primaryContainer : markedBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: padded,
            )
          : padded;
      final child = Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onWord(u.from),
          child: box,
        ),
      );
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

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Wrap(
        textDirection: direction,
        spacing: 6,
        runSpacing: 10,
        children: [for (final u in units) unit(u)],
      ),
    );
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
  ) {
    // Fast path: no word scores and link is certain — reuse [rendered] directly.
    if (scoreReader == null && (rendered.isEmpty || unit.sure)) {
      return Text(
        rendered.isEmpty ? '–' : rendered,
        style: rendered.isEmpty ? mutedBelow : below,
        textDirection: otherDirection,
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
    );
    return ranges.isEmpty ? text : ScoreHints(ranges: ranges, child: text);
  }
}
