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

/// Links the words of a translation to its source.
class TranslationLinks {
  TranslationLinks(Pack source, Pack translation, {List<TextPair> helpers = const []})
    : _aligner = TextAligner(source, translation, helpers: helpers);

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

  final TextAligner _aligner;

  /// Does the work in small steps. Each gives the share that is done.
  Iterable<double> run() => _aligner.run();

  /// The translation with the links, once [run] has come to its end.
  Uint8List get pack => (PackBuilder.from(
    _aligner.translation,
  )..layer(linkLayer(_aligner.source.info.id), _aligner.links)).build();
}
