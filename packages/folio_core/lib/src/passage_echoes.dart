part of 'historical_dictionary.dart';

/// Ranking classes are hypotheses, never verified citation edges.
enum EchoKind { wording, paraphrase, theme }

typedef PassageEcho = ({
  EchoKind kind,
  String edition,
  String ref,
  String preview,
  String evidence,
  int strength,
});

final _breaks = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);
List<String> _words(String text, String lang) =>
    fold(text, lang).split(_breaks).where((w) => w.isNotEmpty).toList();

/// Query for a single displayed passage. Keep the whole shelf out of memory.
class PassageEchoQuery {
  PassageEchoQuery(this.source, this.passage, {TerminologyConcordance? registry})
    : terms = registry ?? TerminologyConcordance();

  final Pack source;
  final int passage;
  final TerminologyConcordance terms;
  late final _language = source.info.language;
  late final _sourceWords = _words(source.passageText(passage), _language);
  late final _sourceKeys = _keys(source, passage, _sourceWords);
  late final _themes = {for (final hit in terms.conceptsInPassage(source, passage)) hit.concept.id};
  late final _focus = TerminologyConcordance(
    concepts: terms.concepts.where((c) => _themes.contains(c.id)).toList(),
  );
  late final _phrases = {
    for (var i = 0; i + 6 <= _sourceWords.length; i++)
      if (_contentFor(_sourceWords.skip(i).take(6), _language).length >= 3)
        _sourceWords.sublist(i, i + 6).join(' '),
  };

  static Set<String> _content(Iterable<String> words) => {
    for (final word in words)
      if (word.length >= 4 &&
          !const {
            'that',
            'this',
            'with',
            'from',
            'have',
            'were',
            'they',
            'their',
            'which',
            'what',
            'there',
            'will',
            'shall',
            'your',
            'them',
            'into',
            'when',
            'then',
            'also',
          }.contains(word))
        word,
  };

  static Set<String> _keys(Pack pack, int p, List<String> words) {
    final lemma = pack.layer('lemma');
    if (lemma == null) return _contentFor(words, pack.info.language);
    final text = pack.layer('text')!;
    return _contentFor([
      for (var i = pack.start(p); i < pack.end(p); i++)
        ..._words(lemma.value(i).isEmpty ? text.value(i) : lemma.value(i), pack.info.language),
    ], pack.info.language);
  }

  // Sets preserve first-occurrence order. Require three terms in the same
  // relative order even if words between them were moved or replaced.
  late final _positions = {for (final (i, key) in _sourceKeys.indexed) key: i};

  bool _ordered(Set<String> keys, [Map<String, int>? positions]) {
    final order = positions ?? _positions;
    var first = order.length, second = first;
    for (final key in keys) {
      final i = order[key];
      if (i == null) continue;
      if (i <= first) {
        first = i;
      } else if (i <= second) {
        second = i;
      } else {
        return true;
      }
    }
    return false;
  }

  // Short sayings can share fewer than five terms. For supported languages,
  // require three ordered anchors, high containment and a compact span.
  static const _common = {
    'fr':
        'vous dans mais pour leur point avec était nous comme celui cette tous sont tout dit alors aussi votre sera ceux fait peut être',
    'de':
        'aber sprach nicht sich euch wird ihnen denn auch werden wenn sein eine dass oder seid eure soll sollt waren haben dieser wie mich dich eurem',
    'la':
        'autem dixit quia ejus vobis illi quod illis illum sunt erat fuit enim quis quae eius ipse mihi vestri ergo dicit dico dicens sicut',
    'grc':
        'αυτου αυτω προς ειπε αυτον τους αυτων υμιν ειπεν αυτοις αυτος αυτοι τοις εγενετο υμων λεγω λεγει υμας τουτο αλλα τοτε εκεινος καθως αυτην',
    'es':
        'para como pero sobre porque cuando donde entonces todos todas esto esta estos estas ellos ellas somos eres estan habia dijo dijeron tambien',
    'ar':
        'الذي التي الذين اللاتي كانت كانوا يكون تكون عليكم اليهم منهم فيها عليها عنها ذلك تلك اولئك هؤلاء ولكن ولكنهم عندما حيثما انما قالوا يقولون',
    'he':
        'אשר הנה אתה אתם אנחנו היה היו יהיה ויאמר וידבר לאמר אליו עליו ממנו בתוך לפני אחרי תחת כלם אלה האלה זאת',
    'hbo':
        'אשר הנה אתה אתם אנחנו היה היו יהיה ויאמר וידבר לאמר אליו עליו ממנו בתוך לפני אחרי תחת כלם אלה האלה זאת',
  };

  late final _lang = _language.split('-').first;
  late final _ignored = _words(_common[_lang] ?? '', _language).toSet();

  static Set<String> _contentFor(Iterable<String> words, String lang) {
    final base = _content(words);
    final stopText = _common[lang.split('-').first];
    if (stopText == null) return base;
    final stops = _words(stopText, lang).toSet();
    return base.difference(stops);
  }

  /// Centers a bounded [maxRunes] preview window around [evidence] in [body] so
  /// late matches inside long paragraphs remain visible.
  static String _centeredPreview(String body, String evidence, String lang, {int maxRunes = 220}) {
    final runes = body.runes.toList();
    if (runes.length <= maxRunes) return body;
    final needles = <String>[
      for (final part in evidence.split(' · '))
        if (part.trim().isNotEmpty) part.trim(),
    ];
    final foldedBody = fold(body, lang);
    var matchRune = -1;
    for (final needle in needles) {
      final idx = body.toLowerCase().indexOf(needle.toLowerCase());
      if (idx >= 0) {
        matchRune = body.substring(0, idx).runes.length;
        break;
      }
      final fNeedle = fold(needle, lang);
      if (fNeedle.length >= 3) {
        final fIdx = foldedBody.indexOf(fNeedle);
        if (fIdx >= 0) {
          final ratio = fIdx / (foldedBody.isEmpty ? 1 : foldedBody.length);
          matchRune = (ratio * runes.length).round().clamp(0, runes.length - 1);
          break;
        }
      }
    }
    if (matchRune < 0 || matchRune < maxRunes ~/ 2) {
      return '${String.fromCharCodes(runes.take(maxRunes))}…';
    }
    final start = (matchRune - maxRunes ~/ 3).clamp(0, runes.length - maxRunes);
    final end = (start + maxRunes).clamp(start, runes.length);
    final prefix = start > 0 ? '…' : '';
    final suffix = end < runes.length ? '…' : '';
    return '$prefix${String.fromCharCodes(runes.sublist(start, end))}$suffix';
  }

  Set<String> _anchors(List<String> words) => _lang != 'en'
      ? {
          for (final w in words)
            if (w.length >= 4 && !_ignored.contains(w)) w,
        }
      : _content(words).difference(const {
          'unto',
          'thee',
          'thou',
          'thine',
          'said',
          'saith',
          'hath',
          'doth',
          'whom',
          'these',
          'those',
          'yours',
          'theirs',
          'other',
          'would',
          'should',
          'could',
          'must',
          'come',
          'came',
          'went',
          'saying',
          'where',
          'because',
          'therefore',
          'before',
          'after',
          'again',
          'upon',
          'even',
        });
  late final _anchorsHere = _anchors(_sourceWords);

  late final _anchorOrder = {for (final (i, key) in _anchorsHere.indexed) key: i};

  String? _shortEcho(List<String> words) {
    if ((_lang != 'en' && !_common.containsKey(_lang)) ||
        _sourceWords.length > 40 ||
        words.length > 40 ||
        _anchorsHere.length < 3 ||
        _anchorsHere.length > 10) {
      return null;
    }
    final there = _anchors(words);
    if (there.length < 3 || there.length > 10) return null;
    final shared = _anchorsHere.intersection(there);
    final shorter = _anchorsHere.length < there.length ? _anchorsHere.length : there.length;
    if (shared.length < 3 || shared.length * 5 < 3 * shorter || !_ordered(there, _anchorOrder)) {
      return null;
    }
    return shared.join(' · ');
  }

  // A run can contain enough significant words overall but fewer than
  // three in any six-word window, particularly in polytonic Greek.
  late final _longPhrases = {
    for (var i = 0; i + 10 <= _sourceWords.length; i++)
      if (_contentFor(_sourceWords.sublist(i, i + 10), _language).length >= 3)
        _sourceWords.sublist(i, i + 10).join(' '),
  };

  late final _starts = _sourceWords.toSet();

  String? _phrase(List<String> words) {
    if (words.length >= 10 && _longPhrases.isNotEmpty) {
      for (var i = 0; i + 10 <= words.length; i++) {
        if (!_starts.contains(words[i])) continue;
        final key = words.sublist(i, i + 10).join(' ');
        if (_longPhrases.contains(key)) return key;
      }
    }
    if (_phrases.isEmpty) return null;
    for (var i = 0; i + 6 <= words.length; i++) {
      if (!_starts.contains(words[i])) continue;
      final key = words.sublist(i, i + 6).join(' ');
      if (_phrases.contains(key)) return key;
    }
    return null;
  }

  PassageEcho? match(Pack target, int p) {
    if (target.info.id == source.info.id && p == passage) return null;
    final ref = target.refs[p];
    PassageEcho result(EchoKind kind, String evidence, int strength, String body) => (
      kind: kind,
      edition: target.info.id,
      ref: ref,
      evidence: evidence,
      strength: strength,
      preview: _centeredPreview(body, evidence, target.info.language),
    );
    if (target.info.references == 'lexicon') {
      for (final ann in target.annotationsOf(p)) {
        if (ann.type != 'sense') continue;
        final raw = ann.data['citation'] ?? ann.data['citations'] ?? '';
        for (final cite in parseHistoricalDictionaryCitations(raw, edition: target.info.id)) {
          if (cite.quote.isEmpty) continue;
          final phrase = _phrase(_words(cite.quote, _language));
          if (phrase != null) {
            return result(
              EchoKind.wording,
              '${cite.work} ${cite.ref} · $phrase',
              phrase.split(' ').length,
              cite.quote,
            );
          }
        }
      }
      return null;
    }
    final body = target.passageText(p);
    if (_language == target.info.language) {
      final words = _words(body, _language);
      final phrase = _phrase(words);
      if (phrase != null) return result(EchoKind.wording, phrase, phrase.split(' ').length, body);
      if (_sourceKeys.length >= 5) {
        final keys = _keys(target, p, words);
        final overlap = keys.intersection(_sourceKeys);
        final dice = 200 * overlap.length ~/ (keys.length + _sourceKeys.length);
        if (overlap.length >= 5 && dice >= 60 && _ordered(keys)) {
          return result(EchoKind.paraphrase, overlap.take(8).join(' · '), dice, body);
        }
      }
      if (_shortEcho(words) case final evidence?) {
        return result(EchoKind.paraphrase, evidence, 55, body);
      }
    }
    if (_themes.length >= 2) {
      final shared = {
        for (final hit in _focus.conceptsInPassage(target, p))
          if (_themes.contains(hit.concept.id)) hit.concept.label,
      };
      if (shared.length >= 2 &&
          shared.length * 2 >= _themes.length &&
          (_themes.length <= 3 || shared.length >= 3)) {
        return result(EchoKind.theme, shared.join(' · '), shared.length, body);
      }
    }
    return null;
  }
}

/// Sorts [hits] by kind then descending strength and trims to [totalCap]
/// without letting one category starve another: each kind keeps up to its
/// reserved quota first, and any unused slots are filled by the strongest
/// remaining hits across categories.
List<PassageEcho> trimPassageEchoes(
  Iterable<PassageEcho> hits, {
  int totalCap = 60,
  int wordingCap = 25,
  int paraphraseCap = 25,
  int themeCap = 20,
}) {
  int compareHits(PassageEcho a, PassageEcho b) {
    final kind = a.kind.index.compareTo(b.kind.index);
    if (kind != 0) return kind;
    final score = b.strength.compareTo(a.strength);
    if (score != 0) return score;
    final edition = a.edition.compareTo(b.edition);
    return edition == 0 ? a.ref.compareTo(b.ref) : edition;
  }

  final buckets = {for (final k in EchoKind.values) k: <PassageEcho>[]};
  for (final h in hits) {
    buckets[h.kind]!.add(h);
  }
  for (final list in buckets.values) {
    list.sort(compareHits);
  }

  final quotas = {
    EchoKind.wording: wordingCap,
    EchoKind.paraphrase: paraphraseCap,
    EchoKind.theme: themeCap,
  };
  final kept = <PassageEcho>[];
  final overflow = <PassageEcho>[];
  for (final k in EchoKind.values) {
    final list = buckets[k]!;
    final q = quotas[k]!;
    kept.addAll(list.take(q));
    if (list.length > q) overflow.addAll(list.skip(q));
  }
  if (kept.length > totalCap) {
    // Trim proportionally from the lowest-priority buckets while keeping
    // at least min(bucket.len, totalCap ~/ 3) per non-empty category.
    final floor = totalCap ~/ 3;
    final byKind = {for (final k in EchoKind.values) k: buckets[k]!.take(quotas[k]!).toList()};
    while (byKind.values.fold<int>(0, (s, l) => s + l.length) > totalCap) {
      var trimmed = false;
      for (final k in [EchoKind.theme, EchoKind.paraphrase, EchoKind.wording]) {
        if (byKind[k]!.length > floor) {
          byKind[k]!.removeLast();
          trimmed = true;
          break;
        }
      }
      if (!trimmed) {
        for (final k in [EchoKind.theme, EchoKind.paraphrase, EchoKind.wording]) {
          if (byKind[k]!.isNotEmpty) {
            byKind[k]!.removeLast();
            break;
          }
        }
      }
    }
    return [for (final k in EchoKind.values) ...byKind[k]!]..sort(compareHits);
  }
  if (kept.length < totalCap && overflow.isNotEmpty) {
    overflow.sort(compareHits);
    kept.addAll(overflow.take(totalCap - kept.length));
  }
  kept.sort(compareHits);
  return kept;
}
