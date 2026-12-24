import 'hash.dart';
import 'msgpack.dart';
import 'text.dart';

/// What a model can look at in a word.
enum Feature { orth, lower, norm, prefix, suffix, shape, spacy, isSpace }

Feature featureOf(Object? name) => switch (name) {
  'ORTH' || 65 => Feature.orth,
  'LOWER' || 66 => Feature.lower,
  'NORM' || 67 => Feature.norm,
  'SHAPE' || 68 => Feature.shape,
  'PREFIX' || 69 => Feature.prefix,
  'SUFFIX' || 70 => Feature.suffix,
  'SPACY' || 81 => Feature.spacy,
  'IS_SPACE' || 6 => Feature.isSpace,
  _ => throw FormatException('The pipeline looks at $name, which is not supported'),
};

/// The features of a word, as numbers.
class WordFeatures {
  WordFeatures(this.text, this.lowered, this.norm, bool space)
    : _ids = [
        idOf(text),
        idOf(lowered),
        idOf(norm),
        idOf(slice(text, 0, text.isEmpty ? 0 : 1)),
        idOf(slice(text, lengthOf(text) > 3 ? lengthOf(text) - 3 : 0, lengthOf(text))),
        idOf(shape(text)),
        Hash64(0, space ? 1 : 0),
        Hash64(0, isSpace(text) ? 1 : 0),
      ];

  /// The same word with another [norm].
  WordFeatures withNorm(String norm) => norm == this.norm
      ? this
      : WordFeatures._(text, lowered, norm, [..._ids]..[Feature.norm.index] = idOf(norm));

  WordFeatures._(this.text, this.lowered, this.norm, this._ids);

  final String text, lowered, norm;
  final List<Hash64> _ids;

  Hash64 operator [](Feature feature) => _ids[feature.index];

  WordFeatures _spaced(bool space) {
    if ((_ids[Feature.spacy.index].low == 1) == space) return this;
    return WordFeatures._(
      text,
      lowered,
      norm,
      [..._ids]..[Feature.spacy.index] = Hash64(0, space ? 1 : 0),
    );
  }
}

/// Finds the features of words, and remembers those of frequent ones.
class Lexicon {
  Lexicon(this._norms);

  /// Spellings that the pipeline takes for others, such as `daß` for `dass`.
  final MsgpackTable? _norms;
  final Map<String, WordFeatures> _known = {};

  WordFeatures of(String text, bool space) {
    if (_known.length > 20000) _known.clear();
    return (_known[text] ??= () {
      final lowered = lower(text);
      final norm = _norms?[text] as String? ?? commonNorms[text] ?? lowered;
      return WordFeatures(text, lowered, norm, space);
    }())._spaced(space);
  }
}
