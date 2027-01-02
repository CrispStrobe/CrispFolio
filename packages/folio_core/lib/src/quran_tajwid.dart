/// Classical Ḥafṣ ʿan ʿĀṣim *taǧwīd* rule categories.
enum TajwidRuleKind {
  ghunna('Ġunna (nasalization on نّ / مّ)', 'غنة'),
  qalqala('Qalqala (echoing stop on ق ط ب ج د with sukūn)', 'قلقلة'),
  idghamGhunna('Idġām bi-ġunna (assimilation with nasalization)', 'إدغام بغنة'),
  idghamNoGhunna('Idġām bi-lā ġunna (assimilation without nasalization)', 'إدغام بلا غنة'),
  iqlab('Iqlāb (conversion of nūn/tanwīn before ب)', 'إقلاب'),
  izhar('Iẓhār ḥalqī (clear pronunciation before throat letters)', 'إظهار حلقي'),
  ikhfa('Iḫfāʾ ḥaqīqī (concealment of nūn/tanwīn)', 'إخفاء حقيقي'),
  maddMuttasil('Madd wāǧib muttaṣil (connected prolongation before ء)', 'مد واجب متصل'),
  lamShamsiyya('Lām šamsiyya (assimilated definite article)', 'لام شمسية');

  const TajwidRuleKind(this.english, this.arabic);
  final String english;
  final String arabic;
}

/// One detected *taǧwīd* phonetic rule locus in a vocalized Arabic Quran verse.
class TajwidAnnotation {
  const TajwidAnnotation({
    required this.rule,
    required this.start,
    required this.end,
    required this.excerpt,
  });

  final TajwidRuleKind rule;
  final int start;
  final int end;
  final String excerpt;

  Map<String, Object?> toJson() => {
    'rule': rule.name,
    'english': rule.english,
    'arabic': rule.arabic,
    'start': start,
    'end': end,
    'excerpt': excerpt,
  };
}

const _shadda = '\u0651';
const _sukunChars = '\u0652\u06E1'; // sukun + Quranic small high dotless head of khah
const _tanwinChars = '\u064B\u064C\u064D';
const _qalqalaLetters = 'قطبجد';
const _throatLetters = 'ءأإؤئاهعحغخ';
const _idghamGhunnaLetters = 'ينمو';
const _idghamNoGhunnaLetters = 'لر';
const _sunLetters = 'تثدذرزسشصضطظلن';

bool _isDiac(String ch) {
  final c = ch.codeUnitAt(0);
  return (c >= 0x064B && c <= 0x065F) || c == 0x0670 || (c >= 0x06D6 && c <= 0x06ED);
}

/// Returns the index and character of the next base Arabic letter after [from].
(int, String)? _nextBaseLetter(String s, int from) {
  for (var i = from; i < s.length; i++) {
    final ch = s[i];
    if (ch == ' ' || _isDiac(ch) || ch == '\u0640') continue;
    final c = ch.codeUnitAt(0);
    if ((c >= 0x0621 && c <= 0x064A) || c == 0x0671) return (i, ch);
  }
  return null;
}

/// Deterministic classical Ḥafṣ *taǧwīd* rule analyzer operating on vocalized
/// Arabic Quran text. Produces inspectable spans for study and QUL parity.
List<TajwidAnnotation> analyzeQuranTajwid(String vocalizedArabic) {
  final out = <TajwidAnnotation>[];
  final s = vocalizedArabic;
  final n = s.length;

  for (var i = 0; i < n; i++) {
    final ch = s[i];

    // 1. Ghunna: نّ or مّ
    if ((ch == 'ن' || ch == 'م') && i + 1 < n) {
      var j = i + 1;
      var hasShadda = false;
      while (j < n && _isDiac(s[j])) {
        if (s[j] == _shadda) hasShadda = true;
        j++;
      }
      if (hasShadda) {
        out.add(
          TajwidAnnotation(
            rule: TajwidRuleKind.ghunna,
            start: i,
            end: j,
            excerpt: s.substring(i, j),
          ),
        );
      }
    }

    // 2. Qalqala: ق ط ب ج د carrying sukūn
    if (_qalqalaLetters.contains(ch) && i + 1 < n && _sukunChars.contains(s[i + 1])) {
      out.add(
        TajwidAnnotation(
          rule: TajwidRuleKind.qalqala,
          start: i,
          end: i + 2,
          excerpt: s.substring(i, i + 2),
        ),
      );
    }

    // 3. Nūn sākina or tanwīn rules (iẓhār, idġām, iqlāb, iḫfāʾ)
    final isNunSakina = ch == 'ن' && i + 1 < n && _sukunChars.contains(s[i + 1]);
    final isTanwin = _tanwinChars.contains(ch);
    if (isNunSakina || isTanwin) {
      final startIdx = isTanwin && i > 0 ? i - 1 : i;
      final after = isNunSakina ? i + 2 : i + 1;
      final next = _nextBaseLetter(s, after);
      if (next != null) {
        final (nextIdx, nextLetter) = next;
        final endIdx = (nextIdx + 1).clamp(startIdx + 1, n);
        TajwidRuleKind rule;
        if (nextLetter == 'ب') {
          rule = TajwidRuleKind.iqlab;
        } else if (_idghamGhunnaLetters.contains(nextLetter)) {
          rule = TajwidRuleKind.idghamGhunna;
        } else if (_idghamNoGhunnaLetters.contains(nextLetter)) {
          rule = TajwidRuleKind.idghamNoGhunna;
        } else if (_throatLetters.contains(nextLetter)) {
          rule = TajwidRuleKind.izhar;
        } else {
          rule = TajwidRuleKind.ikhfa;
        }
        out.add(
          TajwidAnnotation(
            rule: rule,
            start: startIdx,
            end: endIdx,
            excerpt: s.substring(startIdx, endIdx).trim(),
          ),
        );
      }
    }

    // 4. Madd muttaṣil: maddah (\u0653) or vowel letter followed by ء in same word
    if (ch == '\u0653') {
      final startIdx = i > 0 ? i - 1 : i;
      final endIdx = (i + 2).clamp(startIdx + 1, n);
      out.add(
        TajwidAnnotation(
          rule: TajwidRuleKind.maddMuttasil,
          start: startIdx,
          end: endIdx,
          excerpt: s.substring(startIdx, endIdx).trim(),
        ),
      );
    }

    // 5. Lām šamsiyya: ال / ٱل followed by a sun letter with shadda
    if ((ch == 'ا' || ch == 'ٱ') && i + 2 < n && s[i + 1] == 'ل') {
      final next = _nextBaseLetter(s, i + 2);
      if (next != null && next.$1 <= i + 3 && _sunLetters.contains(next.$2)) {
        var j = next.$1 + 1;
        var hasShadda = false;
        while (j < n && _isDiac(s[j])) {
          if (s[j] == _shadda) hasShadda = true;
          j++;
        }
        if (hasShadda) {
          out.add(
            TajwidAnnotation(
              rule: TajwidRuleKind.lamShamsiyya,
              start: i,
              end: j,
              excerpt: s.substring(i, j),
            ),
          );
        }
      }
    }
  }
  return List.unmodifiable(out);
}
