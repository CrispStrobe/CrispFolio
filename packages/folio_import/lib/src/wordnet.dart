import 'package:folio_core/folio_core.dart';
import 'package:xml/xml_events.dart';

import 'report.dart';

class _Sense {
  _Sense(
    this.id,
    this.synsetId, {
    this.entryId = '',
    this.source = '',
    this.note = '',
    this.confidence = '',
  });

  final String id;
  final String synsetId;
  final String entryId;
  final String source;
  final String note;
  final String confidence;
}

class _Synset {
  _Synset(this.number, {this.source = '', this.note = '', this.confidence = '', this.status = ''});

  /// Its number in the Collaborative Interlingual Index, which wordnets of all
  /// languages share. Empty when unmapped or marked `ili="in"`.
  final String number;
  final String source;
  final String note;
  final String confidence;
  final String status;
  String definition = '';
  String definitionSource = '';
  String definitionNote = '';
  String definitionStatus = '';
  String definitionLanguage = '';
  final relations = <(String, String)>[];

  bool get unreviewedDefinition =>
      _isUnreviewed(definitionStatus, definitionNote, definitionSource) ||
      _isUnreviewed(status, note, source);
}

bool _isUnreviewed(String status, String note, String source) {
  final combined = '$status $note $source'.toLowerCase();
  if (combined.trim().isEmpty) return false;
  return _unreviewedPattern.hasMatch(combined);
}

final _unreviewedPattern = RegExp(
  r'\b(?:unreviewed|ai[- ]?assisted|ai[- ]?generated|machine[- ]?generated|machine[- ]?translated|auto[- ]?generated|llm|gpt|claude|gemini)\b',
);

/// Normalises a WN-LMF `ili` attribute: empty values and the WN-LMF placeholder
/// `in` (proposed new ILI without a shared identifier) do not link across
/// wordnets.
String _normaliseIli(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty || value == 'in') return '';
  return value;
}

String _attr(XmlStartElementEvent e, String key) {
  for (final a in e.attributes) {
    if (a.name == key) return a.value.trim();
  }
  final colon = key.indexOf(':');
  if (colon != -1) {
    final local = key.substring(colon + 1);
    for (final a in e.attributes) {
      if (a.localName == local) return a.value.trim();
    }
  }
  return '';
}

/// A wordnet in the format WN-LMF of the Global WordNet Association.
class Wordnet {
  Wordnet(String source) {
    String? word, lemma;
    var entryId = '';
    _Synset? synset;
    var inDefinition = false;
    var defSource = '', defNote = '', defStatus = '', defLanguage = '';
    final text = StringBuffer();
    for (final e in parseEvents(source)) {
      switch (e) {
        case XmlStartElementEvent(:final name):
          switch (name) {
            case 'Lexicon':
              if (lexiconId.isEmpty) lexiconId = _attr(e, 'id');
              if (label.isEmpty) label = _attr(e, 'label');
              if (language.isEmpty) language = _attr(e, 'language');
              if (version.isEmpty) version = _attr(e, 'version');
              if (license.isEmpty) license = _attr(e, 'license');
              if (url.isEmpty) url = _attr(e, 'url');
              if (citation.isEmpty) citation = _attr(e, 'citation');
              if (dcSource.isEmpty) dcSource = _attr(e, 'dc:source');
              if (dcDescription.isEmpty) dcDescription = _attr(e, 'dc:description');
              if (dcRights.isEmpty) dcRights = _attr(e, 'dc:rights');
            case 'LexicalEntry':
              lemma = null;
              entryId = _attr(e, 'id');
            case 'Lemma':
              word = _attr(e, 'writtenForm');
              lemma = '$word\t${_attr(e, 'partOfSpeech')}';
            case 'Sense' when lemma != null:
              final synsetId = _attr(e, 'synset');
              if (synsetId.isEmpty) continue;
              (_senses[lemma] ??= []).add(
                _Sense(
                  _attr(e, 'id'),
                  synsetId,
                  entryId: entryId,
                  source: _attr(e, 'dc:source'),
                  note: _attr(e, 'note'),
                  confidence: _attr(e, 'confidenceScore'),
                ),
              );
              final members = _members[synsetId] ??= [];
              if (word != null && word.isNotEmpty && !members.contains(word)) {
                members.add(word);
              }
            case 'Synset':
              final id = _attr(e, 'id');
              if (id.isEmpty) continue;
              synset = _synsets[id] = _Synset(
                _normaliseIli(_attr(e, 'ili')),
                source: _attr(e, 'dc:source'),
                note: _attr(e, 'note'),
                confidence: _attr(e, 'confidenceScore'),
                status: _attr(e, 'status'),
              );
            case 'SynsetRelation' when synset != null:
              final relType = _attr(e, 'relType'), target = _attr(e, 'target');
              if (relType.isNotEmpty && target.isNotEmpty) {
                synset.relations.add((relType, target));
              }
            case 'Definition' when !e.isSelfClosing:
              inDefinition = true;
              defSource = _attr(e, 'dc:source');
              defNote = _attr(e, 'note');
              defStatus = _attr(e, 'status');
              defLanguage = _attr(e, 'language');
              text.clear();
          }
        case XmlTextEvent(:final value) when inDefinition:
          text.write(value);
        case XmlEndElementEvent(name: 'Definition'):
          inDefinition = false;
          if (synset != null && synset.definition.isEmpty) {
            final clean = text.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
            if (clean.isNotEmpty) {
              synset.definition = clean;
              synset.definitionSource = defSource;
              synset.definitionNote = defNote;
              synset.definitionStatus = defStatus;
              synset.definitionLanguage = defLanguage;
            }
          }
      }
    }
  }

  /// Header metadata from the WN-LMF `<Lexicon>` element, when supplied.
  String lexiconId = '';
  String label = '';
  String language = '';
  String version = '';
  String license = '';
  String url = '';
  String citation = '';
  String dcSource = '';
  String dcDescription = '';
  String dcRights = '';

  /// Whether the lexicon-level metadata discloses AI-assisted/unreviewed
  /// translations (as in Arabic WordNet 4.0/4.1's `dc:description`).
  bool get lexiconUnreviewed => _isUnreviewed(dcDescription, dcSource, citation);

  /// Meanings by word and part of speech.
  final _senses = <String, List<_Sense>>{};
  final _synsets = <String, _Synset>{};
  final _members = <String, List<String>>{};

  /// The words for a number of the shared index, aggregated across all synsets
  /// carrying that ILI.
  late final Map<String, List<String>> _byNumber = () {
    final out = <String, List<String>>{};
    for (final MapEntry(key: id, value: s) in _synsets.entries) {
      if (s.number.isEmpty) continue;
      final list = out[s.number] ??= [];
      for (final m in _members[id] ?? const <String>[]) {
        if (!list.contains(m)) list.add(m);
      }
    }
    return out;
  }();

  /// The synset IDs carrying a given Collaborative Interlingual Index number.
  late final Map<String, List<String>> _synsetsByNumber = () {
    final out = <String, List<String>>{};
    for (final MapEntry(key: id, value: s) in _synsets.entries) {
      if (s.number.isEmpty) continue;
      (out[s.number] ??= []).add(id);
    }
    return out;
  }();

  List<String> wordsFor(String number) =>
      _normaliseIli(number).isEmpty ? const [] : (_byNumber[number] ?? const []);

  List<String> synsetsFor(String number) =>
      _normaliseIli(number).isEmpty ? const [] : (_synsetsByNumber[number] ?? const []);
}

/// Makes a dictionary of [net]: the meanings of each word, with its synonyms,
/// wider and narrower terms, and structured `wordnet` annotations preserving
/// source sense IDs, synset IDs, Collaborative Interlingual Index (`ili`)
/// identifiers, lexicon provenance/licence, and unreviewed AI-assisted
/// definition status. [other], a wordnet in another language, adds the words of
/// that language with the same meaning. One token is one line.
ImportResult importWordnet(
  Wordnet net,
  PackInfo info, {
  Wordnet? other,
  String? otherLanguage,
  String? otherLabel,
}) {
  final result = ImportResult(PackBuilder(info)), pack = result.pack;
  final german = info.language == 'de';
  final names = german ? _german : _english;
  final targetLang = _normaliseLanguageCode(
    otherLanguage ?? (other?.language ?? ''),
    fallback: german ? 'en' : 'de',
  );
  final resolvedOtherLabel = otherLabel ?? _languageLabel(targetLang, german: german);

  for (final MapEntry(key: entry, value: senses) in net._senses.entries) {
    final [word, kind] = entry.split('\t');
    final body = <(List<String> lines, Map<String, String> meta)>[];
    for (final (i, sense) in senses.indexed) {
      final id = sense.synsetId;
      final s = net._synsets[id];
      if (s == null) {
        result.warn('meaning without a synset');
        continue;
      }
      final parts = <String>[];
      final unreviewed = s.unreviewedDefinition || net.lexiconUnreviewed;
      if (s.definition.isNotEmpty) {
        final suffix = unreviewed ? (german ? ' [ungeprüft]' : ' [unreviewed]') : '';
        parts.add('${s.definition}$suffix');
      }
      void list(String name, Iterable<String> words) {
        final some = {...words}..remove(word);
        if (some.isNotEmpty) parts.add('$name: ${some.take(16).join(', ')}');
      }

      list(names['synonyms']!, net._members[id] ?? const []);
      for (final relation in ['hypernym', 'hyponym', 'antonym']) {
        list(names[relation]!, [
          for (final (type, target) in s.relations)
            if (type == relation || type == 'instance_$relation')
              ?net._members[target]?.firstOrNull,
        ]);
      }
      var otherMatched = false;
      final otherSynsets = other != null && s.number.isNotEmpty
          ? other.synsetsFor(s.number)
          : const <String>[];
      if (other != null && s.number.isNotEmpty) {
        final foreign = {...other.wordsFor(s.number)}..remove(word);
        if (foreign.isNotEmpty) {
          otherMatched = true;
          parts.add('$resolvedOtherLabel: ${foreign.take(16).join(', ')}');
        }
      }
      if (parts.isEmpty) continue;
      final prefix = senses.length > 1 ? '${i + 1}. ' : '';
      final lines = [for (final (j, p) in parts.indexed) '${j == 0 ? prefix : ''}$p'];
      final source = _firstNonEmpty([sense.source, s.definitionSource, s.source, net.dcSource]);
      final note = _firstNonEmpty([sense.note, s.definitionNote, s.note]);
      final confidence = _firstNonEmpty([sense.confidence, s.confidence]);
      final meta = <String, String>{
        if (sense.id.isNotEmpty) 'sense': sense.id,
        'synset': id,
        if (s.number.isNotEmpty) 'ili': s.number,
        if (sense.entryId.isNotEmpty) 'entry': sense.entryId,
        if (kind.isNotEmpty) 'pos': kind,
        if (net.lexiconId.isNotEmpty) 'lexicon': net.lexiconId,
        if (net.version.isNotEmpty) 'version': net.version,
        if (net.license.isNotEmpty) 'licence': net.license,
        if (net.dcRights.isNotEmpty) 'rights': net.dcRights,
        if (source.isNotEmpty) 'source': source,
        if (note.isNotEmpty) 'note': note,
        if (confidence.isNotEmpty) 'confidence': confidence,
        if (s.definitionLanguage.isNotEmpty) 'definition_language': s.definitionLanguage,
        if (unreviewed) 'definition_status': 'unreviewed',
        if (otherMatched) 'other_language': targetLang,
        if (otherMatched && other != null && other.lexiconId.isNotEmpty)
          'other_lexicon': other.lexiconId,
        if (otherMatched && other != null && other.license.isNotEmpty)
          'other_licence': other.license,
        if (otherMatched && otherSynsets.isNotEmpty) 'other_synsets': otherSynsets.join(' '),
      };
      body.add((lines, meta));
    }
    if (body.isEmpty) continue;
    pack.passage(word.replaceAll(' ', '_'));
    pack.annotations.add(Annotation('head', pack.tokenCount, pack.tokenCount, {'text': word}));
    final normPos = normalizeLexiconPos(kind);
    pack.token(word, after: '\n', layers: {'lemma': word, if (normPos.isNotEmpty) 'pos': normPos});
    pack.token(names[kind] ?? kind, after: '\n');
    for (final (lines, meta) in body) {
      final start = pack.tokenCount;
      for (final line in lines.expand((l) => l.split('\n'))) {
        // One posting per sense lets a reverse ILI lookup read just its
        // annotation, even in a multilingual dictionary with 200k senses.
        pack.token(
          line,
          after: '\n',
          layers: {
            if (pack.tokenCount == start && meta.containsKey('ili')) 'ili': meta['ili']!,
          },
        );
      }
      pack.annotations.add(Annotation('wordnet', start, pack.tokenCount, meta));
    }
  }
  return result;
}

String _firstNonEmpty(List<String> values) {
  for (final v in values) {
    if (v.isNotEmpty) return v;
  }
  return '';
}

String _normaliseLanguageCode(String raw, {required String fallback}) {
  final code = raw.trim().toLowerCase().split(RegExp(r'[-_]')).first;
  if (code.isEmpty) return fallback;
  return _iso3To2[code] ?? code;
}

String _languageLabel(String code, {required bool german}) {
  final table = german ? _germanLanguages : _englishLanguages;
  return table[code] ?? code;
}

const _iso3To2 = {
  'eng': 'en',
  'deu': 'de',
  'ger': 'de',
  'ara': 'ar',
  'arb': 'ar',
  'fra': 'fr',
  'fre': 'fr',
  'lat': 'la',
  'heb': 'he',
  'fas': 'fa',
  'per': 'fa',
  'ell': 'el',
  'gre': 'el',
};

const _englishLanguages = {
  'en': 'English',
  'de': 'German',
  'ar': 'Arabic',
  'fr': 'French',
  'la': 'Latin',
  'grc': 'Ancient Greek',
  'el': 'Greek',
  'he': 'Hebrew',
  'fa': 'Persian',
};

const _germanLanguages = {
  'en': 'Englisch',
  'de': 'Deutsch',
  'ar': 'Arabisch',
  'fr': 'Französisch',
  'la': 'Latein',
  'grc': 'Altgriechisch',
  'el': 'Griechisch',
  'he': 'Hebräisch',
  'fa': 'Persisch',
};

const _english = {
  'n': 'noun', 'v': 'verb', 'a': 'adjective', 's': 'adjective', 'r': 'adverb', //
  'synonyms': 'Synonyms', 'hypernym': 'Wider terms', 'hyponym': 'Narrower terms',
  'antonym': 'Opposites',
};
const _german = {
  'n': 'Substantiv', 'v': 'Verb', 'a': 'Adjektiv', 's': 'Adjektiv', 'r': 'Adverb', //
  'p': 'Präposition',
  'synonyms': 'Synonyme', 'hypernym': 'Oberbegriffe', 'hyponym': 'Unterbegriffe',
  'antonym': 'Gegenwörter',
};
