import 'fold.dart';

/// Candidate filtering, not token deletion. Keep original frequencies, lengths,
/// positions and denominators; match complete words using the pack's folding.
class LexicalExclusions {
  LexicalExclusions(Iterable<String> terms, this.language)
    : _terms = {
        for (final term in terms)
          if (term.trim().isNotEmpty) fold(term.trim(), language),
      }..remove('');

  /// A pooled comparison must have one folding convention when filtering.
  factory LexicalExclusions.forLanguages(Iterable<String> terms, Iterable<String> languages) {
    final lang = languages.isEmpty ? '' : languages.first;
    if (terms.isNotEmpty && languages.any((l) => familyOf(l) != familyOf(lang))) {
      throw const FormatException('Lexical exclusions require a shared folding convention');
    }
    return LexicalExclusions(terms, lang);
  }

  final String language;
  final Set<String> _terms;

  bool get isEmpty => _terms.isEmpty;

  bool matches(String term) => _terms.isNotEmpty && _terms.contains(fold(term.trim(), language));
}

/// Conservative, editable starting lists for exploratory lexical reports.
/// Version 1 intentionally retains negation and does not infer a list from
/// the text. Recipes save the actual words, not just a preset identifier.
List<String> commonFunctionWordsV1(String language) {
  final lang = language.toLowerCase().split('-').first;
  final words = switch (lang) {
    'en' ||
    'eng' => 'a an the and or of to in on at for by with from as is are be was were that which',
    'la' ||
    'lat' => 'et in ad ab a de ex e per cum ut ac atque aut vel sed qui quae quod est esse sunt',
    'grc' || 'el' =>
      'ὁ ἡ τό τοῦ τῆς τῷ τῇ τόν τήν οἱ αἱ τά τῶν τοῖς ταῖς τούς τάς καί δέ τε μέν γάρ ἐν εἰς ἐκ ἐξ ἀπό πρός διά',
    'de' ||
    'deu' => 'der die das den dem des ein eine einer eines und oder von zu mit in auf für ist sind',
    'fr' ||
    'fra' ||
    'fre' => 'le la les un une des du de et ou à au aux en dans par pour avec que qui',
    'ar' || 'ara' => 'في من على إلى عن مع بين الذي التي',
    'he' || 'heb' || 'hbo' => 'את של על אל מן עם בין אשר',
    _ => '',
  };
  return words.isEmpty ? const [] : words.split(' ');
}

/// Parses editable comma-separated, individual lexical terms.
/// Accepts literal spellings (including diacritics); never interprets patterns.
List<String> parseLexicalExclusionTerms(String text) {
  final terms = {
    for (final term in text.split(','))
      if (term.trim().isNotEmpty) term.trim(),
  }.toList()..sort();
  if (terms.length > 1000 || terms.any((term) => RegExp(r'\s').hasMatch(term))) {
    throw const FormatException('Use up to 1000 comma-separated individual words or lemmas');
  }
  return terms;
}

/// Expanded, opt-in function-word starter lists. Existing v1 languages retain
/// their exact terms; topic-model defaults using v1 are deliberately unchanged.
/// These are conservative surface/lemma candidates, not POS rules, stemming,
/// authoritative linguistic stoplists or a reason to remove corpus tokens.
List<String> commonFunctionWordsV2(String language) {
  final prior = commonFunctionWordsV1(language);
  if (prior.isNotEmpty) return prior;
  final lang = language.toLowerCase().split('-').first;
  final words = switch (lang) {
    'it' ||
    'ita' => 'il lo la i gli le un uno una di del della dei delle a da in con per su e o che',
    'es' || 'spa' => 'el la los las un una unos unas de del al a en por para con y e o u que',
    'pt' ||
    'por' => 'o a os as um uma uns umas de do da dos das em no na nos nas por para com e ou que',
    'nl' || 'nld' || 'dut' => 'de het een en of van in op te met voor door dat die',
    'fa' || 'fas' || 'per' => 'و از به در با برای که را',
    'sa' || 'san' => 'च वा एव अपि तु अथ',
    'pi' || 'pli' => 'ca vā eva api pana atha',
    'pl' || 'pol' => 'i oraz lub albo w we z ze do od na po przy przez dla o',
    'ru' || 'rus' => 'и или в во на с со к ко из от до по для о об',
    'tr' || 'tur' => 've veya ile bir için de da ki',
    _ => '',
  };
  return words.isEmpty ? const [] : words.split(' ');
}
