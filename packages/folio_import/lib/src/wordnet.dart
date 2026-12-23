import 'package:folio_core/folio_core.dart';
import 'package:xml/xml_events.dart';

import 'report.dart';

class _Synset {
  _Synset(this.number);

  /// Its number in the Collaborative Interlingual Index, which wordnets of all
  /// languages share. May be empty.
  final String number;
  String definition = '';
  final relations = <(String, String)>[];
}

/// A wordnet in the format WN-LMF of the Global WordNet Association.
class Wordnet {
  Wordnet(String source) {
    String? word, lemma;
    _Synset? synset;
    var inDefinition = false;
    final text = StringBuffer();
    for (final e in parseEvents(source)) {
      switch (e) {
        case XmlStartElementEvent(:final name):
          String? value(String key) => e.attributes.where((a) => a.name == key).firstOrNull?.value;
          switch (name) {
            case 'LexicalEntry':
              lemma = null;
            case 'Lemma':
              word = value('writtenForm')!.trim();
              lemma = '$word\t${value('partOfSpeech')}';
            case 'Sense' when lemma != null:
              final id = value('synset')!;
              (_senses[lemma] ??= []).add(id);
              final members = _members[id] ??= [];
              if (!members.contains(word)) members.add(word!);
            case 'Synset':
              synset = _synsets[value('id')!] = _Synset(value('ili') ?? '');
            case 'SynsetRelation' when synset != null:
              synset.relations.add((value('relType')!, value('target')!));
            case 'Definition' when !e.isSelfClosing:
              inDefinition = true;
              text.clear();
          }
        case XmlTextEvent(:final value) when inDefinition:
          text.write(value);
        case XmlEndElementEvent(name: 'Definition'):
          inDefinition = false;
          if (synset != null && synset.definition.isEmpty) {
            synset.definition = text.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
          }
      }
    }
  }

  /// Meanings by word and part of speech.
  final _senses = <String, List<String>>{};
  final _synsets = <String, _Synset>{};
  final _members = <String, List<String>>{};

  /// The words for a number of the shared index.
  late final Map<String, List<String>> _byNumber = {
    for (final MapEntry(key: id, value: s) in _synsets.entries)
      if (s.number.isNotEmpty) s.number: _members[id] ?? const [],
  };

  List<String> wordsFor(String number) => _byNumber[number] ?? const [];
}

/// Makes a dictionary of [net]: the meanings of each word, with its synonyms,
/// wider and narrower terms. [other], a wordnet in another language, adds the
/// words of that language with the same meaning. One token is one line.
ImportResult importWordnet(Wordnet net, PackInfo info, {Wordnet? other}) {
  final result = ImportResult(PackBuilder(info)), pack = result.pack;
  final german = info.language == 'de';
  final names = german ? _german : _english;
  for (final MapEntry(key: entry, value: ids) in net._senses.entries) {
    final [word, kind] = entry.split('\t');
    final body = <String>[names[kind] ?? kind];
    for (final (i, id) in ids.indexed) {
      final s = net._synsets[id];
      if (s == null) {
        result.warn('meaning without a synset');
        continue;
      }
      final parts = <String>[if (s.definition.isNotEmpty) s.definition];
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
      if (other != null && s.number.isNotEmpty) {
        list(german ? 'Englisch' : 'German', other.wordsFor(s.number));
      }
      if (parts.isEmpty) continue;
      body.add('${ids.length > 1 ? '${i + 1}. ' : ''}${parts.join('\n')}');
    }
    if (body.length == 1) continue;
    pack.passage(word.replaceAll(' ', '_'));
    pack.annotations.add(Annotation('head', pack.tokenCount, pack.tokenCount, {'text': word}));
    pack.token(word, after: '\n', layers: {'lemma': word});
    for (final line in body.expand((b) => b.split('\n'))) {
      pack.token(line, after: '\n');
    }
  }
  return result;
}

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
