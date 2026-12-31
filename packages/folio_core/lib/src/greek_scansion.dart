part of 'scansion.dart';

class _Vowel {
  _Vowel(this.text, this.word, this.natural);

  final String text;
  final int word;
  final int natural; // 1 long, -1 short, 0 ambiguous
  String following = '';
  bool initialCluster = false;

  bool get position => following.length >= 2;

  bool get flexible => position && (initialCluster || _mutaCumLiquida.hasMatch(following));
}

final _mutaCumLiquida = RegExp(r'^[πβφτδθκγχ][λρμν]$');
final _greekLetter = RegExp(r'^[α-ωϝ]$');
final _lineBreak = RegExp(r'[\r\n]');
final _pair = RegExp(r'^(αι|ει|οι|υι|αυ|ευ|ου|ηυ|ωυ)$');
final _accent = RegExp(r'[\u0300\u0301\u0313\u0314\u0342\u0345]');
final _longMark = RegExp(r'[ηω\u0304\u0342\u0345]');

List<_Vowel> _nuclei(List<String> words, bool contract) {
  final out = <_Vowel>[];
  for (var w = 0; w < words.length; w++) {
    final letters = <String>[];
    for (final rune in decompose(words[w].toLowerCase())) {
      final c = String.fromCharCode(rune);
      if (rune >= 0x300 && rune <= 0x36f && letters.isNotEmpty) {
        letters[letters.length - 1] += c;
      } else if (_greekLetter.hasMatch(c)) {
        letters.add(c);
      } else {
        throw const FormatException('Expected ancient Greek letters');
      }
    }
    for (var i = 0; i < letters.length; i++) {
      var text = letters[i];
      final c = text[0];
      if (!'αεηιουω'.contains(c)) {
        if (out.isNotEmpty) {
          final last = out.last;
          if (last.following.isEmpty && last.word != w) last.initialCluster = true;
          last.following += 'ζξψ'.contains(c) ? c + c : c;
        }
        continue;
      }
      var quantity = _longMark.hasMatch(text) ? 1 : 0;
      if ('εο'.contains(c) || text.contains('\u0306')) quantity = -1;
      if (i + 1 < letters.length) {
        final next = letters[i + 1];
        final pair = c + next[0];
        if ((_pair.hasMatch(pair) || (contract && pair == 'εω')) &&
            !_accent.hasMatch(text) &&
            !next.contains('\u0308')) {
          text += next;
          quantity = 1;
          i++;
        }
      }
      out.add(_Vowel(compose(text), w, quantity));
    }
  }
  return out;
}

// Enumerate only 32 layouts per reading. Penalise exceptional lengthening
// more than correption and a missing third-foot break. Never shorten an
// unambiguously closed syllable or an internal long vowel.
int _cost(List<_Vowel> vowels, String pattern) {
  var score = 0;
  for (var i = 0; i < pattern.length - 1; i++) {
    final v = vowels[i];
    if (pattern[i] == 'u') {
      if (v.position) {
        if (!v.flexible || 'ζξψ'.contains(v.following[0])) return 100;
        score += 2;
      }
      if (v.natural == 1) {
        if (v.following.isNotEmpty || v.word == vowels[i + 1].word) return 100;
        score++;
      }
    } else if (!v.position && v.natural == -1) {
      score += 6;
    }
  }
  return score;
}

// Screen the winning ordinary scan so abstention never changes its feet.
// A 12-syllable line is all spondees. With only one dactyl, require it
// in the fifth foot as well as a central break and a non-isolated ending.
bool _mixedGreek(List<_Vowel> vowels, String layout, int cost, bool cut) {
  final n = vowels.length;
  if (n == 12) return false;
  final cadence = layout.endsWith('-uu|-x');
  if (n == 13 && (!cadence || !cut || vowels.last.word != vowels[n - 2].word)) {
    return false;
  }
  if (cost < 6) return true;
  // Three or more dactyls can support one exceptional lengthening at
  // a word boundary. Two lengthenings alone would already cost twelve.
  if (cost >= 12 || n < 15 || !cut || !cadence) return false;
  final pattern = layout.replaceAll('|', '');
  for (var i = 0; i < n - 1; i++) {
    final v = vowels[i];
    if (pattern[i] == '-' && !v.position && v.natural == -1) {
      return v.word != vowels[i + 1].word;
    }
  }
  return false;
}

typedef _GreekHexameterTemplate = ({
  String pattern,
  String layout,
  String scheme,
  int thirdStart,
  int thirdEnd,
  int fifthPenalty,
});

// Precompute all 32 static six-foot hexameter layouts grouped by syllable count (12..17).
final List<List<_GreekHexameterTemplate>> _greekHexameterTemplates = () {
  final buckets = List<List<_GreekHexameterTemplate>>.generate(6, (_) => []);
  for (var mask = 0; mask < 32; mask++) {
    final feet = <String>[for (var f = 0; f < 5; f++) (mask & (1 << f)) == 0 ? '-uu' : '--', '-x'];
    final pattern = feet.join();
    final thirdStart = feet[0].length + feet[1].length;
    buckets[pattern.length - 12].add((
      pattern: pattern,
      layout: feet.join('|'),
      scheme: [for (var f = 0; f < 5; f++) (mask & (1 << f)) == 0 ? 'D' : 'S'].join(),
      thirdStart: thirdStart,
      thirdEnd: thirdStart + feet[2].length,
      fifthPenalty: feet[4] == '--' ? 3 : 0,
    ));
  }
  return List<List<_GreekHexameterTemplate>>.unmodifiable([
    for (final bucket in buckets) List<_GreekHexameterTemplate>.unmodifiable(bucket),
  ]);
}();

/// Experimental epic hexameter. Written elisions are already truncated.
/// Output links each NFC nucleus to its word, preserving the original line.
/// Set [mixedText] to screen the winning layout for prose-like readings.
/// [schemePrior] optionally breaks exact cost ties using five-foot D/S counts.
HexameterLineScan scanGreekHexameter(
  String line, {
  String ref = '',
  bool mixedText = false,
  Map<String, int>? schemePrior,
}) {
  var bestPrior = 0;
  var best = 15;
  var centralBreak = false;
  var layout = '';
  var chosen = <_Vowel>[];
  if (line.length <= 300 && !line.contains(_lineBreak)) {
    final input = line.replaceAll('ʼ', '’');
    final words = [for (final m in _wordSplitRe.allMatches(input)) m[0]!];
    for (final contract in const [false, true]) {
      final vowels = _nuclei(words, contract);
      if (vowels.length < 12 || vowels.length > 17) continue;
      for (final template in _greekHexameterTemplates[vowels.length - 12]) {
        var cut = false;
        for (var j = template.thirdStart + 1; j < template.thirdEnd; j++) {
          if (vowels[j - 1].word != vowels[j].word) {
            cut = true;
            break;
          }
        }
        var cost = _cost(vowels, template.pattern) + template.fifthPenalty;
        if (!cut) cost += 2;
        if (contract) cost++;
        if (cost > best || cost >= 15) continue;
        final prior = schemePrior?[template.scheme] ?? 0;
        if (cost < best || prior > bestPrior) {
          bestPrior = prior;
          best = cost;
          centralBreak = cut;
          layout = template.layout;
          chosen = vowels;
        }
      }
    }
  }

  final all = <SyllableScan>[];
  final result = <MetricalFoot>[];
  if (layout.isNotEmpty && (!mixedText || _mixedGreek(chosen, layout, best, centralBreak))) {
    for (final foot in layout.split('|')) {
      final group = <SyllableScan>[];
      for (final symbol in foot.split('')) {
        final v = chosen[all.length];
        final syllable = SyllableScan(
          text: v.text,
          wordIndex: v.word,
          byPosition: symbol == '-' && v.position,
          quantity: switch (symbol) {
            '-' => SyllableQuantity.long,
            'u' => SyllableQuantity.short,
            _ => SyllableQuantity.anceps,
          },
        );
        all.add(syllable);
        group.add(syllable);
      }
      result.add(
        MetricalFoot(
          number: result.length + 1,
          kind: foot.length == 3 ? FootKind.dactyl : FootKind.spondee,
          syllables: List.unmodifiable(group),
        ),
      );
    }
  }
  return HexameterLineScan(
    ref: ref,
    sourceText: line,
    language: 'grc',
    provenance: ScanProvenance.automatic,
    syllables: List.unmodifiable(all),
    feet: List.unmodifiable(result),
    elisions: const [],
    resolved: result.isNotEmpty,
    unresolvedReason: result.isEmpty ? 'No supported Greek hexameter reading' : '',
  );
}
