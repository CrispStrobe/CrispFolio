import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Installed Bibles in the languages of [source] and [translation]. They teach
/// the aligner the vocabulary when the texts themselves are short.
Future<List<TextPair>> alignmentHelpers(Library library, Pack source, Pack translation) async {
  if (source.tokenCount > 150000) return const [];
  Future<List<Pack>> bibles(String language) async => [
    for (final p in library.packs)
      if (p.references == 'bible' &&
          p.id != source.info.id &&
          p.id != translation.info.id &&
          _sameLanguage(p.language, language))
        await library.open(p.id),
  ];
  final sources = await bibles(source.info.language);
  final translations = await bibles(translation.info.language);
  if (sources.isEmpty || translations.isEmpty) return const [];
  return [(source: sources.first, translation: translations.first)];
}

bool _sameLanguage(String a, String b) {
  String plain(String l) => const {'he': 'hbo', 'heb': 'hbo'}[l] ?? l.split('-').first;
  return plain(a) == plain(b);
}

/// Links the words of a translation to its source. A translation that is divided
/// differently is first matched sentence by sentence.
class TranslationLinks {
  TranslationLinks(this._source, this._translation, {this._helpers = const []});

  /// Takes files, so that it can be made in an isolate.
  TranslationLinks.ofFiles(
    Uint8List source,
    Uint8List translation, {
    List<(Uint8List, Uint8List)> helpers = const [],
  }) : this(
         Pack.open(source),
         Pack.open(translation),
         helpers: [for (final (s, t) in helpers) (source: Pack.open(s), translation: Pack.open(t))],
       );

  final Pack _source;
  Pack _translation;
  final List<TextPair> _helpers;

  /// Whether the translation had to be matched, and how sure that is. Null if
  /// both texts are divided alike.
  bool? get matchReliable => _reliable;
  bool? _reliable;

  /// Does the work in small steps. Each gives the share that is done.
  Iterable<double> run() sync* {
    final match = !dividedAlike(_source, _translation);
    if (match) {
      final matcher = TextMatcher(_source, _translation, helpers: _helpers);
      yield* matcher.run().map((v) => v / 2);
      if (matcher.matched == 0) {
        throw FormatException(
          '"${_source.info.id}" and "${_translation.info.id}" have nothing in common',
        );
      }
      _reliable = matcher.reliable;
      _translation = Pack.open(matcher.build(id: matchedId(_source.info.id, _translation.info.id)));
    }
    final aligner = TextAligner(_source, _translation, helpers: _helpers);
    yield* aligner.run().map((v) => match ? (1 + v) / 2 : v);
    pack = (PackBuilder.from(
      _translation,
    )..layer(linkLayer(_source.info.id), aligner.links)).build();
  }

  /// The translation with the links, once [run] has come to its end.
  late final Uint8List pack;
}

/// Id of the copy of [translation] that is divided like [source].
String matchedId(String source, String translation) => '$translation-as-$source';
