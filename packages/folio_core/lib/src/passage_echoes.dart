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
      if (_content(_sourceWords.skip(i).take(6)).length >= 3)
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
    if (lemma == null) return _content(words);
    final text = pack.layer('text')!;
    return _content([
      for (var i = pack.start(p); i < pack.end(p); i++)
        ..._words(lemma.value(i).isEmpty ? text.value(i) : lemma.value(i), pack.info.language),
    ]);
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
  };

  late final _lang = _language.split('-').first;
  late final _ignored = _words(_common[_lang] ?? '', _language).toSet();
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
      if (_content(_sourceWords.sublist(i, i + 10)).length >= 3)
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
      preview: String.fromCharCodes(body.runes.take(220)),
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
