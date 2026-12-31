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
    final small = theme.textTheme.bodySmall!.copyWith(fontSize: size * 0.72, height: 1.35);
    final other = translation;
    final below = other == null
        ? null
        : readingStyle(context, other.info.language, size * 0.84).copyWith(height: 1.35);
    final direction = pack.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr;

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
      bool within((int, int) range) => u.from < range.$2 && u.to > range.$1;
      final chosen =
          (selected != null && within(selected!)) ||
          [for (var t = u.from; t < u.to; t++) t].any(counterparts.contains);
      final found = marked.any((m) => within((m.start, m.end)));
      final child = Semantics(
        button: true,
        child: InkWell(
          onTap: () => onWord(u.from),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: chosen
                  ? colors.primaryContainer
                  : found
                  ? markColor(context)
                  : null,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (pack.layerNames.contains('mt-score') ||
                    originals != null &&
                        other != null &&
                        pack.layerNames.contains(linkLayer(other.info.id)))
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
                  )
                else
                  Text(
                    points || !caseEndings
                        ? markedText(
                            pack,
                            u.from,
                            u.to,
                            marks: points,
                            caseEndings: caseEndings,
                          ).trim()
                        : u.text(pack).trim(),
                    style:
                        points &&
                            [
                              for (var t = u.from; t < u.to; t++)
                                AddedMarks.of(pack, t, caseEndings: caseEndings),
                            ].any((m) => m?.doubtful ?? false)
                        ? source.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)
                        : source,
                    textDirection: direction,
                  ),
                if (latin != null) Text(latin, style: small, textDirection: TextDirection.ltr),
                if (gloss != null) Text(gloss, style: small, textDirection: TextDirection.ltr),
                if (other != null) _translation(other, u, rendered, below!, colors),
                if (sounds.isNotEmpty) Text(sounds, style: small, textDirection: TextDirection.ltr),
              ],
            ),
          ),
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

    return Wrap(
      textDirection: direction,
      spacing: 6,
      runSpacing: 10,
      children: [for (final u in units) unit(u)],
    );
  }

  Widget _translation(
    Pack other,
    InterlinearUnit unit,
    String rendered,
    TextStyle below,
    ColorScheme colors,
  ) {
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
      final after = other.layer('after')!;
      final scoreReader = (scoreColors || scoreLabels)
          ? WordScoreReader.of(other, pack.info.id)
          : null;
      for (final (i, token) in unit.words.indexed) {
        if (i > 0) {
          final prev = unit.words[i - 1];
          append(
            TextSpan(
              text: token != prev + 1
                  ? ' … '
                  : after.value(prev).isEmpty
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
      style: rendered.isEmpty ? below.copyWith(color: colors.onSurfaceVariant) : below,
      textDirection: other.info.rightToLeft ? TextDirection.rtl : TextDirection.ltr,
    );
    return ranges.isEmpty ? text : ScoreHints(ranges: ranges, child: text);
  }
}
