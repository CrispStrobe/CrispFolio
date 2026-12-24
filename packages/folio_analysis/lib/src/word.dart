import 'dart:typed_data';

import 'features.dart';

/// A word while the parts of a pipeline work on it.
class Word {
  Word(this.text, this.space);

  final String text;

  /// Whether a space follows.
  final bool space;

  String tag = '', pos = '', morph = '', lemma = '', dep = '', name = '';

  /// Number of the head, the word's own number for a root, -1 if unknown.
  int head = -1;

  /// Whether the word begins a sentence, if that is known.
  bool? starts;

  /// Whether this is an ending cut off from the word before, as -que in Latin.
  bool isEnclitic = false;
}

/// A text that goes through a pipeline.
class Document {
  Document(this.words);

  final List<Word> words;
  late List<WordFeatures> features;

  /// The vectors that several parts of a pipeline share.
  Float32List? shared;

  /// Heads and relations that rules replaced later on.
  final Map<int, (int, String)> beforeFixes = {};
}

/// A part of a pipeline.
abstract interface class Component {
  /// Works on [document] in small steps.
  Iterable<void> run(Document document);
}

/// Takes features apart: `Case=Nom|Number=Sing`.
Map<String, String> featuresOf(String morph) => {
  for (final feature in morph.split('|'))
    if (feature.indexOf('=') case final at when at > 0)
      feature.substring(0, at): feature.substring(at + 1),
};
