part of 'learning.dart';

enum LexicalRelation { derivative, compound, cognate }

/// An entry-specific reading suggestion, never a vocabulary identity.
/// The arrow runs from the cited entry to its base, component or cognate.
class LearningLink {
  const LearningLink(
    this.language,
    this.lemma,
    this.relation,
    this.relatedLanguage,
    this.related,
    this.source, {
    this.entryId,
    this.relatedId,
  });
  final String language, lemma, relatedLanguage, related, source;
  final LexicalRelation relation;
  final String? entryId, relatedId;

  Map<String, String> toJson() => {
    'language': language,
    'lemma': lemma,
    'relation': relation.name,
    'related_language': relatedLanguage,
    'related': related,
    'source': source,
    'entry_id': ?entryId,
    'related_id': ?relatedId,
  };
}

final Map<(String, String), List<LearningLink>> _learningLinksIndex = () {
  final index = <(String, String), List<LearningLink>>{};
  for (final link in learningLinks) {
    final left = (link.language, compose(link.lemma));
    final right = (link.relatedLanguage, compose(link.related));
    (index[left] ??= []).add(link);
    if (right != left) (index[right] ??= []).add(link);
  }
  return {
    for (final entry in index.entries) entry.key: List<LearningLink>.unmodifiable(entry.value),
  };
}();

// Separate index so a bare lemma, edition-local key or reviewed sense cannot
// inadvertently receive a numbered dictionary relation.
final Map<(String, String), List<LearningLink>> _numberedLinks = () {
  const source =
      'https://github.com/morphgnt/strongs-dictionary-xml/blob/'
      'dd6758b82f46b620804a8ea677d715844679eea1/strongsgreek.xml';
  final index = <(String, String), List<LearningLink>>{};
  for (final row in const LineSplitter().convert(_greekDerivations)) {
    final parts = row.split(' ');
    final link = LearningLink(
      'grc',
      parts[1],
      LexicalRelation.derivative,
      'grc',
      parts[3],
      '$source#L${parts[4]}',
      entryId: parts[0],
      relatedId: parts[2],
    );
    (index[(parts[0], compose(parts[1]))] ??= []).add(link);
    (index[(parts[2], compose(parts[3]))] ??= []).add(link);
  }
  return index;
}();

extension LearningLinks on LearningKey {
  Iterable<LearningLink> get lexicalLinks sync* {
    final name = compose(lemma);
    yield* _learningLinksIndex[(language, name)] ?? const <LearningLink>[];
    if (language == 'grc' && lexicalId.startsWith('G')) {
      yield* _numberedLinks[(lexicalId, name)] ?? const <LearningLink>[];
    }
  }
}

// Independently selected facts only. See the exact entry for the analysis.
// No dictionary prose, word lists or third-party lexical data dumps.
const learningLinks = <LearningLink>[
  LearningLink(
    'grc',
    'ἀγαπητός',
    LexicalRelation.derivative,
    'grc',
    'ἀγαπάω',
    'https://biblehub.com/greek/27.htm',
  ),
  LearningLink(
    'grc',
    'βασιλεία',
    LexicalRelation.derivative,
    'grc',
    'βασιλεύς',
    'https://biblehub.com/greek/932.htm',
  ),
  LearningLink(
    'grc',
    'διδάσκαλος',
    LexicalRelation.derivative,
    'grc',
    'διδάσκω',
    'https://biblehub.com/greek/1320.htm',
  ),
  LearningLink(
    'grc',
    'ἀρχιερεύς',
    LexicalRelation.compound,
    'grc',
    'ἱερεύς',
    'https://biblehub.com/greek/749.htm',
  ),
  LearningLink(
    'grc',
    'ἀρχάγγελος',
    LexicalRelation.compound,
    'grc',
    'ἄγγελος',
    'https://biblehub.com/greek/743.htm',
  ),
  LearningLink(
    'la',
    'amātor',
    LexicalRelation.derivative,
    'la',
    'amō',
    'https://en.wiktionary.org/w/index.php?oldid=96343692&title=amator#Latin',
  ),
  LearningLink(
    'la',
    'scrīptor',
    LexicalRelation.derivative,
    'la',
    'scrībō',
    'https://en.wiktionary.org/w/index.php?oldid=90062375&title=scriptor#Latin',
  ),
  LearningLink(
    'la',
    'agricola',
    LexicalRelation.compound,
    'la',
    'ager',
    'https://en.wiktionary.org/w/index.php?oldid=96319680&title=agricola#Latin',
  ),
  LearningLink(
    'la',
    'signifer',
    LexicalRelation.compound,
    'la',
    'signum',
    'https://en.wiktionary.org/w/index.php?oldid=95925958&title=signifer#Latin',
  ),
  LearningLink(
    'hbo',
    'מִשְׁפָּט',
    LexicalRelation.derivative,
    'hbo',
    'שָׁפַט',
    'https://biblehub.com/hebrew/4941.htm',
  ),
  LearningLink(
    'hbo',
    'מִכְתָּב',
    LexicalRelation.derivative,
    'hbo',
    'כָּתַב',
    'https://biblehub.com/hebrew/4385.htm',
  ),
  LearningLink(
    'hbo',
    'מַמְלָכָה',
    LexicalRelation.derivative,
    'hbo',
    'מָלַךְ',
    'https://biblehub.com/hebrew/4467.htm',
  ),
  LearningLink(
    'hbo',
    'בֵּית לֶחֶם',
    LexicalRelation.compound,
    'hbo',
    'בַּיִת',
    'https://biblehub.com/hebrew/1035.htm',
  ),
  LearningLink(
    'hbo',
    'בֵּית לֶחֶם',
    LexicalRelation.compound,
    'hbo',
    'לֶחֶם',
    'https://biblehub.com/hebrew/1035.htm',
  ),
  LearningLink(
    'ar',
    'كَاتِب',
    LexicalRelation.derivative,
    'ar',
    'كَتَبَ',
    'https://en.wiktionary.org/w/index.php?oldid=95942465&title=%D9%83%D8%A7%D8%AA%D8%A8#Arabic',
  ),
  LearningLink(
    'ar',
    'مَكْتُوب',
    LexicalRelation.derivative,
    'ar',
    'كَتَبَ',
    'https://en.wiktionary.org/w/index.php?oldid=96326727&title=%D9%85%D9%83%D8%AA%D9%88%D8%A8#Arabic',
  ),
  LearningLink(
    'ar',
    'مَدْرَسَة',
    LexicalRelation.derivative,
    'ar',
    'دَرَسَ',
    'https://en.wiktionary.org/w/index.php?oldid=96663548&title=%D9%85%D8%AF%D8%B1%D8%B3%D8%A9#Arabic',
  ),
  LearningLink(
    'ar',
    'مُعَلِّم',
    LexicalRelation.derivative,
    'ar',
    'عَلَّمَ',
    'https://en.wiktionary.org/w/index.php?oldid=96574949&title=%D9%85%D8%B9%D9%84%D9%85#Arabic',
  ),
  LearningLink(
    'grc',
    'πατήρ',
    LexicalRelation.cognate,
    'la',
    'pater',
    'https://en.wiktionary.org/w/index.php?oldid=95922630&title=%CF%80%CE%B1%CF%84%CE%AE%CF%81#Ancient_Greek',
  ),
  LearningLink(
    'grc',
    'δέκα',
    LexicalRelation.cognate,
    'la',
    'decem',
    'https://en.wiktionary.org/w/index.php?oldid=96376730&title=%CE%B4%CE%AD%CE%BA%CE%B1#Ancient_Greek',
  ),
  LearningLink(
    'ar',
    'أَب',
    LexicalRelation.cognate,
    'hbo',
    'אָב',
    'https://en.wiktionary.org/w/index.php?oldid=96638550&title=%D8%A3%D8%A8#Arabic',
  ),
  LearningLink(
    'hbo',
    'יוֹם',
    LexicalRelation.cognate,
    'ar',
    'يَوْم',
    'https://en.wiktionary.org/w/index.php?oldid=93733861&title=%D7%99%D7%95%D7%9D#Hebrew',
  ),
  LearningLink(
    'grc',
    'ἀπόστολος',
    LexicalRelation.derivative,
    'grc',
    'ἀποστέλλω',
    'https://biblehub.com/greek/652.htm',
  ),
  LearningLink(
    'grc',
    'ἀποστέλλω',
    LexicalRelation.compound,
    'grc',
    'στέλλω',
    'https://biblehub.com/greek/649.htm',
  ),
  LearningLink(
    'grc',
    'Βαπτιστής',
    LexicalRelation.derivative,
    'grc',
    'βαπτίζω',
    'https://biblehub.com/greek/910.htm',
  ),
  LearningLink(
    'grc',
    'γραφή',
    LexicalRelation.derivative,
    'grc',
    'γράφω',
    'https://biblehub.com/greek/1124.htm',
  ),
  LearningLink(
    'grc',
    'διδαχή',
    LexicalRelation.derivative,
    'grc',
    'διδάσκω',
    'https://biblehub.com/greek/1322.htm',
  ),
  LearningLink(
    'grc',
    'μήτηρ',
    LexicalRelation.cognate,
    'la',
    'mater',
    'https://en.wiktionary.org/wiki/%CE%BC%CE%AE%CF%84%CE%B7%CF%81#Ancient_Greek',
  ),
  LearningLink(
    'grc',
    'τρεῖς',
    LexicalRelation.cognate,
    'la',
    'tres',
    'https://en.wiktionary.org/wiki/%CF%84%CF%81%CE%B5%E1%BF%96%CF%82#Ancient_Greek',
  ),
  LearningLink(
    'grc',
    'ἑπτά',
    LexicalRelation.cognate,
    'la',
    'septem',
    'https://en.wiktionary.org/wiki/%E1%BC%91%CF%80%CF%84%CE%AC#Ancient_Greek',
  ),
  LearningLink(
    'grc',
    'ὀκτώ',
    LexicalRelation.cognate,
    'la',
    'octo',
    'https://en.wiktionary.org/wiki/%E1%BD%80%CE%BA%CF%84%CF%8E#Ancient_Greek',
  ),
];
